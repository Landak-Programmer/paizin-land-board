// Package engine owns all transitions. It has no transport or storage dependencies.
package engine

import (
	"encoding/json"
	"errors"
	"fmt"
	"maps"
	"slices"
	"sort"
	"strconv"
	"strings"
)

type Player struct {
	Name                  string
	Ability, House, Class string
	PreferredHeroine      string
	ComebackCount         int
	LastActivityGlobal    int
	Position, Reputation  int
	NonUsableReputation   int
	Strength, Intelligent int
	Hearts                map[string]int
	SchoolAwards          []SchoolAward `json:",omitempty"`
}

type Decision struct {
	Card    string
	Targets []int
}

type Reconciliation struct {
	Player      int
	ResumePhase string
}

type SurrenderOffer struct {
	Position, Claim int
}

// DebtResult names only the public consequence of the last decision.
type DebtResult struct {
	Player, Position, Amount int
	Kind                     string
}

// EncounterResult records a public relationship outcome for the settlement version.
type EncounterResult struct {
	Player, Position, Amount     int
	Heroine, Mode, Title, Reward string
}

// FightResult is public for the settlement version only.
type FightResult struct {
	Attacker, Defender              int
	AttackerWon                     bool
	Position, Roll, Chance, Payment int
	FirstRoll, ReducedFrom          int
	Comeback                        bool
}

type PendingFight struct {
	Attacker, Owner, Position, Roll int
	Preview                         FightPreview
}

func (p FightPreview) reducedCost() int { return (p.LossCost + 1) / 2 }

type InventoryInspection struct {
	Viewer, Target int
	Cards          map[string]int
}

// TargetResult contains only public effects of a resolved card. A successful
// inspection stays in the viewer's private InventoryInspection instead.
type TargetResult struct {
	Source, Target              int
	Kind, Card, Effect, Blocker string
}

type CardPass struct {
	From, To int
}

// GlobalReaction preserves the public relationship at resolution, even after later turns.
type GlobalReaction struct {
	Player, Hearts int
	Heroine, Kind  string
	Item           string `json:",omitempty"`
	Amount         int    `json:",omitempty"`
}

type PropertyIncomeResult struct {
	Player, Amount int
	RozeBonus      int // Included in Amount.
}

type GlobalEventResult struct {
	Reactions          []GlobalReaction `json:",omitempty"`
	Transfers          []CardPass       `json:",omitempty"`
	Number             int
	Title, Description string
	PrivateDetail      string
	Details            []string
}

type State struct {
	reactions              []GlobalReaction
	PropertyIncomeResult   *PropertyIncomeResult `json:",omitempty"`
	passes                 []CardPass
	Locations              []Space
	PlayerChoices          []PlayerChoice
	LandingPosition        int
	Catalog                map[string]Event
	DrawCounts             map[string]int
	GlobalHistory          []string
	GlobalEvents           []GlobalEventResult
	GlobalEffects          []Effect
	GlobalPrivateResults   []string
	GlobalPrivateHistory   [][]string
	PendingSingleDie       []bool
	Seed                   uint32
	Version, Active, Round int
	Roll                   MovementRoll
	Phase                  string
	UsedActionCard         bool
	ReverseMovement        bool
	ProtectedLocations     []int
	ArmedKeys              []bool
	Players                []Player
	Inventory              []map[string]int
	Owners                 []int // -1 is unowned
	ClaimValues            []int
	Log                    []string
	PendingDebts           []int
	DebtAppealed           []bool
	Reconciliation         *Reconciliation
	Pending                *Decision
	PendingFight           *PendingFight
	DebtResult             *DebtResult      `json:",omitempty"`
	EncounterResult        *EncounterResult `json:",omitempty"`
	TargetResult           *TargetResult    `json:",omitempty"`
	FightResult            *FightResult     `json:",omitempty"`
	BlockedFight           *FightResult     `json:",omitempty"`
	PendingReveal          string
	ReservedAction         string
	BonusDraw              bool
	PendingCardChoices     []string
	Inspection             *InventoryInspection
	Winners                []int
}

type Action struct{ ID, Label string }

var ErrInvalid = errors.New("stale or unavailable command")
var ErrGlobalCatalog = errors.New("invalid Global calendar")

// ValidateRules checks a new room's configuration without creating a game.
func ValidateRules(r Rules) error {
	if len(r.Board) == 0 || r.StartingReputation < 0 {
		return errors.New("invalid setup")
	}
	if err := validateHeroineCatalog(r.Cards, r.RequireGlobalCalendar); err != nil {
		return err
	}
	if err := validateGlobalCalendar(r.Cards, r.RequireGlobalCalendar); err != nil {
		return fmt.Errorf("%w: %v", ErrGlobalCatalog, err)
	}
	for id, card := range r.Cards {
		if card.Category != "global" {
			continue
		}
		for _, effect := range card.Effects {
			if effect.Type == "global-friendship" || effect.Type == "global-relationship-items" || effect.Type == "global-romantic-card" || effect.Type == "global-final-exam" {
				found := false
				for _, candidate := range r.Cards {
					if candidate.Category == "heroine" && candidate.HeroineConfig != nil {
						found = true
						break
					}
				}
				if !found {
					return fmt.Errorf("%w: card %s requires configured heroines", ErrGlobalCatalog, id)
				}
			}
			if effect.Type == "global-romantic-card" || effect.Type == "global-final-exam" {
				required := []string{effect.Item}
				if effect.Type == "global-final-exam" {
					required = []string{DateInvitation, Confession}
				}
				for _, item := range required {
					found := false
					for _, candidate := range r.Cards {
						if candidate.Category == "heroine" && candidate.RomanticCard == item {
							found = true
							break
						}
					}
					if !found {
						return fmt.Errorf("%w: card %s requires romantic card %s", ErrGlobalCatalog, id, item)
					}
				}
			}
			if effect.Type == "global-raffle" {
				modes := map[string]bool{}
				for actionID, action := range r.Cards {
					if action.Category == "action" && SupportedBasicCard(actionID, action.ActionMode) {
						modes[action.ActionMode] = true
					}
				}
				if !modes["usable"] || !modes["passive"] {
					return fmt.Errorf("%w: card %s requires usable and passive Action cards", ErrGlobalCatalog, id)
				}
			}
			if effect.Type == "global-exam-mid" || effect.Type == "global-final-exam" {
				required := "action-nota-bocor"
				if effect.Type == "global-final-exam" {
					required = "action-kad-kebal"
				}
				action, ok := r.Cards[required]
				if !ok || !SupportedBasicCard(required, action.ActionMode) {
					return fmt.Errorf("%w: card %s requires action card %s", ErrGlobalCatalog, id, required)
				}
			}
			if effect.Type == "inventory" && strings.HasPrefix(effect.Item, "action-") {
				action, ok := r.Cards[effect.Item]
				if !ok || !SupportedBasicCard(effect.Item, action.ActionMode) {
					return fmt.Errorf("%w: card %s requires action card %s", ErrGlobalCatalog, id, effect.Item)
				}
			}
			if effect.Type == "global-flood" {
				count := 0
				for _, space := range r.Board {
					if space.Kind != "special" {
						count++
					}
				}
				if count < 3 {
					return fmt.Errorf("%w: card %s requires three conquerable locations", ErrGlobalCatalog, id)
				}
			}
			if effect.Type == "global-random-card" {
				found := false
				for actionID, action := range r.Cards {
					if action.Category == "action" && action.ActionMode == effect.Item && SupportedBasicCard(actionID, effect.Item) {
						found = true
						break
					}
				}
				if !found {
					return fmt.Errorf("%w: card %s requires %s Action cards", ErrGlobalCatalog, id, effect.Item)
				}
			}
			if effect.Type == "global-relocate" {
				found := false
				for _, space := range r.Board {
					if space.ID == effect.Item || (effect.Item == "academic" && space.Kind == "academic") {
						found = true
						break
					}
				}
				if !found {
					return fmt.Errorf("%w: card %s requires location %s", ErrGlobalCatalog, id, effect.Item)
				}
			}
		}
	}
	for _, space := range r.Board {
		if space.Price < 0 {
			return errors.New("invalid location price")
		}
	}
	return nil
}

func New(r Rules, names []string, seed uint32) (State, error) {
	if len(names) != PlayerCount {
		return State{}, errors.New("invalid setup")
	}
	if err := ValidateRules(r); err != nil {
		return State{}, err
	}
	s := State{
		Locations: slices.Clone(r.Board), PlayerChoices: slices.Clone(r.PlayerChoices), Catalog: maps.Clone(r.Cards), DrawCounts: map[string]int{},
		Seed: seed, Round: 1, Phase: "roll", Owners: make([]int, len(r.Board)), ClaimValues: make([]int, len(r.Board)),
	}
	if len(r.PlayerChoices) > 0 {
		s.Phase = "setup"
	}
	for i := range s.Owners {
		s.Owners[i] = -1
	}
	s.ProtectedLocations = make([]int, len(s.Owners))
	for i := range s.ProtectedLocations {
		s.ProtectedLocations[i] = -1
	}
	s.ArmedKeys = make([]bool, len(names))
	for _, name := range names {
		s.Players = append(s.Players, Player{Name: name, Reputation: r.StartingReputation, Strength: 10, Intelligent: 10})
	}
	return s, nil
}

// DecisionMakers identifies seats with legal input without disclosing their choices.
func (s State) DecisionMakers() []int {
	var seats []int
	for seat := range s.Players {
		if len(s.actions(seat)) > 0 {
			seats = append(seats, seat)
		}
	}
	return seats
}

func (s State) actions(actor int) []Action {
	return s.actionsWithClaims(actor, nil)
}

func (s State) actionsWithClaims(actor int, offers map[string]SurrenderOffer) []Action {
	if actor < 0 || actor >= len(s.Players) {
		return nil
	}
	if s.Phase == "reconcile" {
		if s.Reconciliation == nil || actor != s.Reconciliation.Player {
			return nil
		}
		var actions []Action
		if s.canAppeal(actor) {
			actions = append(actions, Action{"reconcile:appeal", "Use Surat Rayuan to reduce debt by up to 100"})
		}
		for i, owner := range s.Owners {
			if owner == actor && s.ClaimValues[i] > 0 {
				id := fmt.Sprintf("surrender:%d", i)
				claim := s.ClaimValues[i]
				actions = append(actions, Action{id, fmt.Sprintf("Surrender %s (+%d reputation)", s.Locations[i].Name, claim)})
				if offers != nil {
					offers[id] = SurrenderOffer{Position: i, Claim: claim}
				}
			}
		}
		if len(actions) > 0 && len(actions) == 1 && actions[0].ID == "reconcile:appeal" {
			actions = append(actions, Action{"reconcile:accept", "Accept the remaining debt"})
		}
		return actions
	}
	if s.Phase == "setup" {
		p := s.Players[actor]
		category := ""
		if p.Ability == "" {
			category = "ability"
		} else if p.Ability == "one-and-only" && p.PreferredHeroine == "" {
			var actions []Action
			for _, id := range slices.Sorted(maps.Keys(s.configs())) {
				actions = append(actions, Action{"select:heroine:" + id, "Choose heroine: " + s.configs()[id].Name})
			}
			return actions
		} else if p.House == "" {
			category = "house"
		} else if p.Class == "" {
			category = "class"
		}
		var actions []Action
		for _, choice := range s.PlayerChoices {
			if choice.Category == category {
				actions = append(actions, Action{"select:" + category + ":" + choice.ID, "Choose " + category + ": " + choice.Name})
			}
		}
		return actions
	}
	if actor != s.Active {
		return nil
	}
	if (s.Phase == "location" || s.Phase == "end") && !s.Roll.Jailed {
		return append(append(s.locationActions(actor), s.romanticActions(actor)...), s.basicActions(actor)...)
	}
	return append(s.locationActions(actor), s.basicActions(actor)...)
}

func (s State) locationActions(actor int) []Action {
	switch s.Phase {
	case "adjust":
		return s.adjustmentActions(actor)
	case "first-throw":
		return []Action{{"roll:keep", "Keep the first throw"}, {"roll:reroll", "Use Second Chance to reroll"}}
	case "inspection":
		return []Action{{"inspection:done", "Close inventory inspection"}}
	case "card-reveal":
		return []Action{{"card:accept", "Resolve the revealed card"}, {"card:reject", "Use Buang Sial to discard it"}}
	case "card-select":
		var actions []Action
		for _, id := range s.PendingCardChoices {
			card := s.Catalog[id]
			actions = append(actions, Action{"card:pick:" + id, "Choose " + card.Title + " — " + card.Description})
		}
		return actions
	case "movement":
		actions := []Action{{"move:continue", "Continue movement"}}
		if actor < len(s.Inventory) {
			if s.Inventory[actor]["action-kasut-sukan"] > 0 {
				actions = append(actions, Action{"move:kasut-sukan", "Use Kasut Sukan (+3 spaces)"})
			}
			if s.Inventory[actor]["action-beg-berat"] > 0 && s.Roll.Distance > 1 {
				actions = append(actions, Action{"move:beg-berat", "Use Beg Berat (−3 spaces, minimum 1)"})
			}
			if s.Inventory[actor]["action-double-ticket"] > 0 && s.crossesGate(actor) {
				actions = append(actions, Action{"move:double-ticket", "Use Double Ticket (+200 Gate reputation)"})
			}
		}
		return actions
	case "fight-loss":
		actions := []Action{{"fight:accept-loss", "Accept fight loss"}}
		if actor < len(s.Inventory) {
			if s.Inventory[actor]["action-semangat-membara"] > 0 {
				actions = append(actions, Action{"fight:retry", "Use Semangat Membara to retry"})
			}
			if s.Inventory[actor]["action-bendera-putih"] > 0 {
				actions = append(actions, Action{"fight:reduce-loss", "Use Bendera Putih to halve the loss payment"})
			}
		}
		return actions
	case "location":
		pos := s.Players[actor].Position
		owner := s.Owners[pos]
		if owner < 0 {
			actions := []Action{{"skip-location", "End turn"}}
			cost := s.conquestCost(actor, pos)
			if s.conquestReason(actor, pos, cost) == "" {
				actions = append([]Action{{"conquer", fmt.Sprintf("Conquer (%d reputation)", cost)}}, actions...)
			}
			return actions
		}
		actions := []Action{{"pay", fmt.Sprintf("Pay (%d reputation)", s.visitCost(pos))}}
		if s.canConquer(actor, pos) && s.Locations[pos].Kind != "special" && !s.locationProtected(pos) {
			preview := s.fightPreview(actor, pos, owner)
			if s.Players[actor].Reputation >= preview.WinCost {
				actions = append(actions, Action{"fight", fmt.Sprintf("Fight (%d%% chance, %d reputation on victory)", preview.Chance, preview.WinCost)})
			}
		}
		return actions
	case "roll":
		rollLabel := "Roll"
		if actor < len(s.PendingSingleDie) && s.PendingSingleDie[actor] {
			rollLabel = "Roll 1d6"
		}
		actions := []Action{{"roll", rollLabel}}
		for _, choice := range s.PlayerChoices {
			if choice.Category == "house" && choice.ID != s.Players[actor].House || choice.Category == "class" && choice.ID != s.Players[actor].Class {
				actions = append(actions, Action{"select:" + choice.Category + ":" + choice.ID, "Change " + choice.Category + ": " + choice.Name})
			}
		}
		return actions
	case "activity":
		return s.activityActions()
	case "end":
		if s.activityDue(actor) {
			return []Action{{"activity", "Aktiviti Masa Lapang"}}
		}
		return []Action{{"end", "End turn"}}
	case "choose":
		var a []Action
		for _, c := range s.Catalog[s.Pending.Card].Choices {
			if s.Players[actor].eligible(c.Requires) {
				a = append(a, Action{"choose:" + c.ID, c.Label})
			}
		}
		return a
	}
	return nil
}

func ownsLocation(locations []Space, owners []int, actor int, id string) bool {
	for i, location := range locations {
		if location.ID == id && owners[i] == actor {
			return true
		}
	}
	return false
}

func (s State) canConquer(actor, pos int) bool {
	return s.conquestRequirement(actor, pos) == ""
}

func (s State) conquestReason(actor, pos, cost int) string {
	if reason := s.conquestRequirement(actor, pos); reason != "" {
		return reason
	}
	if s.Players[actor].Reputation < cost {
		return "Insufficient usable rep"
	}
	return ""
}

func (s State) conquestRequirement(actor, pos int) string {
	return conquestRequirement(s.Locations, s.Owners, s.Players, actor, pos)
}

func conquestRequirement(locations []Space, owners []int, players []Player, actor, pos int) string {
	switch locations[pos].ID {
	case "gate", "dm", "grand-stand", "bilik-disiplin":
		return "Cannot be conquered"
	case "bilik-paizin":
		if !ownsLocation(locations, owners, actor, "rumah-paizin") {
			return "Own Rumah Paizin first"
		}
	case "bilik-saka":
		if !ownsLocation(locations, owners, actor, "kolam-kura-kura") {
			return "Own Kolam Kura-kura first"
		}
	case "blok-c":
		count := 0
		for _, hearts := range players[actor].Hearts {
			if hearts >= 2 {
				count++
			}
		}
		if count < 2 {
			return "Need 2 heroines at Heart 2+"
		}
	}
	return ""
}

type FightPreview struct {
	AttackerPower, DefenderPower, Chance, LossCost, WinCost int
	StrengthMultiplier, IntelligenceMultiplier              int
}

type FightOffer struct {
	FightPreview
	Bonus int
}

// Apply temporary card power before computing the final, capped odds.
func (p FightPreview) offer(id string) FightOffer {
	bonus := 0
	switch id {
	case "basic:senior-backup":
		bonus = 8
	case "basic:energy-drink":
		bonus = 5 * p.StrengthMultiplier
	case "basic:nota-bocor":
		bonus = 5 * p.IntelligenceMultiplier
	}
	p.AttackerPower += bonus
	p.Chance = fightChance(p.AttackerPower, p.DefenderPower)
	return FightOffer{p, bonus}
}

func fightChance(attack, defense int) int { return max(15, min(85, 45+2*(attack-defense))) }

func fightWinCost(price int) int { return price/2 + price%2 }

func (s State) claimableReputation() []int {
	values := make([]int, len(s.Players))
	for i, owner := range s.Owners {
		if owner >= 0 && owner < len(values) {
			values[owner] += s.ClaimValues[i]
		}
	}
	return values
}

func (s State) gengDormBonus(owner int) int {
	if owner < len(s.Inventory) && s.Inventory[owner]["action-geng-dorm"] > 0 {
		return 8
	}
	return 0
}

func (s State) fightPreview(actor, pos, owner int) FightPreview {
	return previewFight(s.Players[actor], s.Players[owner], s.Locations[pos], s.GlobalEffects, s.completedBlock(pos), s.gengDormBonus(owner))
}

func previewFight(attacker, defender Player, loc Space, effects []Effect, block bool, defenseBonus int) FightPreview {
	str, intel := 1, 1
	switch loc.Kind {
	case "academic":
		intel = 2
	case "sports":
		str = 2
	}
	power := func(p Player) int { return p.Strength*str + p.Intelligent*intel }
	a, d := power(attacker), power(defender)
	if attacker.Ability == "school-bully" {
		a += 8
	}
	if defender.Ability == "king-of-the-hill" {
		d += 8
	}
	for _, effect := range effects {
		if effect.Type == "attack-power" {
			a += effect.Amount
		}
	}
	d += defenseBonus
	price := loc.Price
	winCost := fightWinCost(price)
	a += alyaaBonus(attacker, loc)
	if attacker.Hearts["alyaa"] >= 5 {
		winCost = max(percentCost(price, 35), winCost-100)
	}
	return FightPreview{a, d, fightChance(a, d), blockCharge(block, percentCost(price, 20)), winCost, str, intel}
}

func blockCharge(block bool, cost int) int {
	if block {
		return cost * 2
	}
	return cost
}

func (s State) completedBlock(pos int) bool {
	if pos >= len(s.Owners) {
		return false
	}
	switch s.Locations[pos].ID {
	case "blok-a", "blok-b", "blok-c", "blok-d":
		owner := s.Owners[pos]
		if owner < 0 {
			return false
		}
		for _, id := range []string{"blok-a", "blok-b", "blok-c", "blok-d"} {
			if !ownsLocation(s.Locations, s.Owners, owner, id) {
				return false
			}
		}
		return true
	}
	return false
}

func (s State) flooded(pos int) bool {
	for _, effect := range s.GlobalEffects {
		if effect.Type == "payment-suspension" && effect.Item == s.Locations[pos].ID {
			return true
		}
	}
	return false
}

func (s State) visitCost(pos int) int {
	if s.flooded(pos) {
		return 0
	}
	return visitPayment(s.Locations[pos].Price, s.completedBlock(pos), s.GlobalEffects)
}

func visitPayment(price int, block bool, effects []Effect) int {
	cost := blockCharge(block, (price+9)/10)
	for _, effect := range effects {
		if effect.Type == "visit-payment-multiplier" {
			cost *= effect.Amount
		}
	}
	return cost
}

const summonKamalName = "Summon Kamal"

func landingItem(id string) string {
	return map[string]string{"kantin": "nasi-goreng", "koperasi": "pensil", "court-basketball": "bola", "bilik-guru": "buku-nota", "bilik-saka": "summon-kamal"}[id]
}

func (s *State) locationReward(actor int) error {
	player := &s.Players[actor]
	switch s.Locations[player.Position].ID {
	case "bilik-gym":
		player.Strength++
		s.Log = append(s.Log, fmt.Sprintf("%s gained 1 Strength", player.Name))
	case "library":
		player.Intelligent++
		s.Log = append(s.Log, fmt.Sprintf("%s gained 1 Intelligent", player.Name))
	}
	item := landingItem(s.Locations[player.Position].ID)
	if item == "" {
		return nil
	}
	if err := s.apply(actor, []Effect{{Type: "inventory", Item: item, Amount: 1}}); err != nil {
		return err
	}
	if item == "summon-kamal" {
		item = summonKamalName
	}
	s.Log = append(s.Log, fmt.Sprintf("%s gained 1 %s", player.Name, item))
	return nil
}

func applyAbility(p *Player, ability string) {
	switch ability {
	case "the-scholar":
		p.Strength, p.Intelligent = 5, 15
	case "the-athlete":
		p.Strength, p.Intelligent = 15, 5
	case "rich-kid":
		p.Reputation += 300
	}
}

// Validate every selection against the same choices as a single step.
// Only publish the complete draft, with one version change.
func submitSetup(current State, actor, version int, raw string) (State, error) {
	var picks []string
	if current.Phase != "setup" || current.Version != version || actor < 0 || actor >= len(current.Players) || current.Players[actor].Ability != "" {
		return State{}, ErrInvalid
	}
	if json.Unmarshal([]byte(raw), &picks) != nil || len(picks) != 4 || (picks[0] == "one-and-only") != (picks[1] != "") {
		return State{}, ErrInvalid
	}
	draft := current
	for i, key := range []string{"ability", "heroine", "house", "class"} {
		if key == "heroine" && picks[i] == "" {
			continue
		}
		var err error
		draft, err = Execute(draft, actor, draft.Version, "select:"+key+":"+picks[i])
		if err != nil {
			return State{}, err
		}
	}
	draft.Version = version + 1
	return draft, nil
}

// Execute validates intent before touching a private draft. Pending targets are immutable.
func Execute(current State, actor, version int, command string) (State, error) {
	if raw, ok := strings.CutPrefix(command, "setup:"); ok {
		return submitSetup(current, actor, version, raw)
	}
	if current.Version != version || !slices.ContainsFunc(current.actions(actor), func(a Action) bool { return a.ID == command }) {
		return State{}, ErrInvalid
	}
	s := current
	s.PropertyIncomeResult = nil
	s.DebtResult = nil
	s.EncounterResult = nil
	s.FightResult = nil
	s.BlockedFight = nil
	s.TargetResult = nil
	s.Roll.Throws = slices.Clone(current.Roll.Throws)
	s.Roll.Candidates = slices.Clone(current.Roll.Candidates)
	s.DrawCounts = maps.Clone(current.DrawCounts)
	s.GlobalHistory = slices.Clone(current.GlobalHistory)
	s.GlobalEvents = slices.Clone(current.GlobalEvents)
	for i := range s.GlobalEvents {
		s.GlobalEvents[i].Reactions = slices.Clone(current.GlobalEvents[i].Reactions)
		s.GlobalEvents[i].Transfers = slices.Clone(current.GlobalEvents[i].Transfers)
		s.GlobalEvents[i].Details = slices.Clone(current.GlobalEvents[i].Details)
	}
	s.GlobalEffects = slices.Clone(current.GlobalEffects)
	s.GlobalPrivateResults = slices.Clone(current.GlobalPrivateResults)
	s.GlobalPrivateHistory = slices.Clone(current.GlobalPrivateHistory)
	for i := range s.GlobalPrivateHistory {
		s.GlobalPrivateHistory[i] = slices.Clone(current.GlobalPrivateHistory[i])
	}
	s.PendingSingleDie = slices.Clone(current.PendingSingleDie)
	s.Players = slices.Clone(current.Players)
	for i := range s.Players {
		s.Players[i].Hearts = maps.Clone(current.Players[i].Hearts)
		s.Players[i].SchoolAwards = slices.Clone(current.Players[i].SchoolAwards)
	}
	if current.Inventory != nil {
		s.Inventory = make([]map[string]int, len(s.Players))
		for i := range current.Inventory {
			if i < len(s.Inventory) {
				s.Inventory[i] = maps.Clone(current.Inventory[i])
			}
		}
	}
	s.ClaimValues = slices.Clone(current.ClaimValues)
	s.Owners = slices.Clone(current.Owners)
	s.ProtectedLocations = slices.Clone(current.ProtectedLocations)
	s.ArmedKeys = slices.Clone(current.ArmedKeys)
	s.PendingDebts = slices.Clone(current.PendingDebts)
	s.DebtAppealed = slices.Clone(current.DebtAppealed)
	s.Log = slices.Clone(current.Log)
	s.Version++
	if strings.HasPrefix(command, "select:") {
		parts := strings.SplitN(command, ":", 3)
		switch parts[1] {
		case "ability":
			s.Players[actor].Ability = parts[2]
			applyAbility(&s.Players[actor], parts[2])
		case "heroine":
			s.Players[actor].PreferredHeroine = parts[2]
		case "house":
			s.Players[actor].House = parts[2]
		case "class":
			s.Players[actor].Class = parts[2]
		}
		if s.Phase == "setup" {
			complete := true
			for _, player := range s.Players {
				if player.Ability == "" || (player.Ability == "one-and-only" && player.PreferredHeroine == "") || player.House == "" || player.Class == "" {
					complete = false
				}
			}
			if complete {
				s.Phase = "roll"
			}
		}
		return s, nil
	}
	if strings.HasPrefix(command, "romance:") {
		if err := s.activateRomance(actor, command); err != nil {
			return State{}, err
		}
		return s, nil
	}
	if strings.HasPrefix(command, "basic:") {
		if err := s.useBasicAction(actor, strings.TrimPrefix(command, "basic:")); err != nil {
			return State{}, err
		}
		s.reconcile(current.Players)
		return s, nil
	}
	switch s.Phase {
	case "roll":
		single := actor < len(s.PendingSingleDie) && s.PendingSingleDie[actor]
		if single {
			s.PendingSingleDie[actor] = false
		}
		err := s.rollMovement(actor, single)
		if err != nil {
			return State{}, err
		}
	case "adjust":
		if err := s.adjustMovement(actor, command); err != nil {
			return State{}, err
		}
	case "first-throw":
		if command == "roll:reroll" {
			if !s.consumePassive(actor, "action-second-chance") {
				return State{}, ErrInvalid
			}
			s.UsedActionCard = true
			s.firstThrow(s.Roll.SingleDie)
			s.Log = append(s.Log, s.Players[actor].Name+" used Second Chance")
		}
		if err := s.continueRoll(actor); err != nil {
			return State{}, err
		}
	case "inspection":
		s.Inspection = nil
		s.Phase = "roll"
	case "card-reveal":
		id := s.PendingReveal
		if id == "" {
			return State{}, ErrInvalid
		}
		s.PendingReveal = ""
		s.Phase = "end"
		if command == "card:reject" {
			if !s.consumePassive(actor, "action-buang-sial") {
				return State{}, ErrInvalid
			}
			s.UsedActionCard = true
			s.Log = append(s.Log, s.Players[actor].Name+" used Buang Sial")
		} else if err := s.resolveDrawn(id, false); err != nil {
			return State{}, err
		}
		if s.Phase == "end" && !s.BonusDraw {
			s.location()
		}
	case "card-select":
		id := strings.TrimPrefix(command, "card:pick:")
		s.PendingCardChoices = nil
		s.Phase = "end"
		if err := s.resolveDrawn(id, true); err != nil {
			return State{}, err
		}
		if s.Phase == "end" && !s.BonusDraw {
			s.location()
		}
	case "movement":
		if command != "move:continue" {
			name := strings.TrimPrefix(command, "move:")
			if !s.consumePassive(actor, "action-"+name) {
				return State{}, ErrInvalid
			}
			s.UsedActionCard = true
			switch name {
			case "kasut-sukan":
				s.Roll.Distance += 3
			case "beg-berat":
				s.Roll.Distance = max(1, s.Roll.Distance-3)
			case "double-ticket":
				s.Players[actor].Reputation += 200
			}
			s.Log = append(s.Log, s.Players[actor].Name+" used "+s.Catalog["action-"+name].Title)
		}
		if err := s.finishMovement(actor); err != nil {
			return State{}, err
		}
	case "location":
		pos := s.Players[actor].Position
		owner := s.Owners[pos]
		s.Phase = "end"
		switch command {
		case "conquer":
			cost := s.conquestCost(actor, pos)
			s.Players[actor].Reputation -= cost
			s.Owners[pos] = actor
			s.ClaimValues[pos] = cost
			s.Log = append(s.Log, fmt.Sprintf("%s conquered %s for %d reputation", s.Players[actor].Name, s.Locations[pos].Name, cost))
		case "pay":
			cost := s.visitCost(pos)
			s.Players[actor].Reputation -= cost
			s.Players[owner].Reputation += cost
			s.Log = append(s.Log, fmt.Sprintf("%s paid %d reputation", s.Players[actor].Name, cost))
		case "fight":
			s.fight(actor, "fight")
		}
	case "fight-loss":
		if s.PendingFight == nil {
			return State{}, ErrInvalid
		}
		pending := *s.PendingFight
		s.PendingFight = nil
		s.Phase = "end"
		switch command {
		case "fight:retry":
			if !s.consumePassive(actor, "action-semangat-membara") {
				return State{}, ErrInvalid
			}
			s.UsedActionCard = true
			roll := s.draw(100) + 1
			s.settleFight(pending, roll, pending.Preview.LossCost).FirstRoll = pending.Roll
		case "fight:reduce-loss":
			if !s.consumePassive(actor, "action-bendera-putih") {
				return State{}, ErrInvalid
			}
			s.UsedActionCard = true
			s.settleFight(pending, pending.Roll, pending.Preview.reducedCost()).ReducedFrom = pending.Preview.LossCost
		case "fight:accept-loss":
			s.settleFight(pending, pending.Roll, pending.Preview.LossCost)
		}
	case "reconcile":
		if command == "reconcile:appeal" {
			if !s.consumePassive(actor, "action-surat-rayuan") {
				return State{}, ErrInvalid
			}
			if len(s.DebtAppealed) < len(s.Players) {
				s.DebtAppealed = make([]bool, len(s.Players))
			}
			s.DebtAppealed[actor] = true
			if actor == s.Active {
				s.UsedActionCard = true
			}
			amount := min(100, s.PendingDebts[actor])
			s.DebtResult = &DebtResult{Player: actor, Kind: "appeal", Amount: amount}
			s.PendingDebts[actor] -= amount
			s.Log = append(s.Log, fmt.Sprintf("%s used Surat Rayuan to reduce debt by %d", s.Players[actor].Name, amount))
			s.Phase = s.Reconciliation.ResumePhase
			s.Reconciliation = nil
			break
		}
		if command == "reconcile:accept" {
			s.DebtResult = &DebtResult{Player: actor, Kind: "accept", Amount: s.PendingDebts[actor]}
			s.Players[actor].Reputation -= s.PendingDebts[actor]
			s.PendingDebts[actor] = 0
			s.Phase = s.Reconciliation.ResumePhase
			s.Reconciliation = nil
			break
		}
		pos, _ := strconv.Atoi(strings.TrimPrefix(command, "surrender:"))
		s.Owners[pos] = -1
		if pos < len(s.ProtectedLocations) {
			s.ProtectedLocations[pos] = -1
		}
		value := s.ClaimValues[pos]
		s.DebtResult = &DebtResult{Player: actor, Kind: "surrender", Position: pos, Amount: value}
		s.ClaimValues[pos] = 0
		if value >= s.PendingDebts[actor] {
			s.Players[actor].Reputation += value - s.PendingDebts[actor]
			s.PendingDebts[actor] = 0
		} else {
			s.PendingDebts[actor] -= value
		}
		s.Log = append(s.Log, fmt.Sprintf("%s surrendered %s and recovered %d reputation", s.Players[actor].Name, s.Locations[pos].Name, value))
		s.Phase = s.Reconciliation.ResumePhase
		s.Reconciliation = nil
	case "choose":
		for _, c := range s.Catalog[s.Pending.Card].Choices {
			if "choose:"+c.ID == command {
				card := s.Catalog[s.Pending.Card]
				if err := s.resolve(Event{Title: c.Label, Category: card.Category, Effects: c.Effects}, s.Pending.Targets); err != nil {
					return State{}, err
				}
				if card.Heroine != "" {
					s.EncounterResult = &EncounterResult{Player: actor, Heroine: card.Heroine, Mode: card.HeroineMode, Title: card.Title, Reward: c.Label}
				}
				s.Pending = nil
				s.Phase = "end"
				if !s.BonusDraw {
					s.location()
				}
				break
			}
		}
	case "activity":
		if err := s.takeActivity(command); err != nil {
			return State{}, err
		}
	case "end":
		if command == "activity" {
			s.Phase = "activity"
		} else {
			s.endTurn()
		}
	}
	if current.Phase == "reconcile" {
		// Settling a pending debt cannot create a new loss.
		s.reconcile(s.Players)
	} else {
		s.reconcile(current.Players)
	}
	if err := s.advanceBonus(); err != nil {
		return State{}, err
	}
	return s, nil
}

// Reconcile after resolving the command, allowing each indebted player to choose
// which conquered locations to surrender. Uncovered debt remains negative.
func (s *State) reconcile(previous []Player) {
	if len(s.PendingDebts) == 0 {
		s.PendingDebts = make([]int, len(s.Players))
	}
	for player := range s.Players {
		hasClaim := false
		for i, owner := range s.Owners {
			if owner == player && s.ClaimValues[i] > 0 {
				hasClaim = true
				break
			}
		}
		// An uncovered negative balance is settled. Only a new shortfall can be appealed.
		baseline := 0
		if previous != nil && !hasClaim {
			baseline = min(0, previous[player].Reputation)
		}
		if (hasClaim || s.canAppeal(player)) && s.Players[player].Reputation < baseline {
			s.PendingDebts[player] += baseline - s.Players[player].Reputation
			s.Players[player].Reputation = baseline
		}
		if s.PendingDebts[player] > 0 && !hasClaim && !s.canAppeal(player) {
			s.Players[player].Reputation -= s.PendingDebts[player]
			s.PendingDebts[player] = 0
		}
	}
	for player, debt := range s.PendingDebts {
		if debt > 0 {
			s.Reconciliation = &Reconciliation{Player: player, ResumePhase: s.Phase}
			s.Phase = "reconcile"
			return
		}
		if player < len(s.DebtAppealed) {
			s.DebtAppealed[player] = false
		}
	}
}

func (s *State) location() {
	if s.Players[s.Active].Position != s.LandingPosition {
		return
	}
	pos := s.Players[s.Active].Position
	if s.Owners[pos] != s.Active {
		s.Phase = "location"
	}
}

// land chooses a type first, then applies that type's draw rules.
func (s *State) land() error {
	p := s.Players[s.Active]
	groups := map[string][]string{}
	next := s.DrawCounts["global"] + 1
	scheduled := ""
	for id, card := range s.Catalog {
		if card.Category == "global" {
			if card.GlobalType == "scheduled" && card.GlobalOrder == next {
				scheduled = id
			} else if card.GlobalType == "random" && card.MinGlobalOrder <= next && next <= card.MaxGlobalOrder && !slices.Contains(s.GlobalHistory, id) {
				groups["global"] = append(groups["global"], id)
			}
			continue
		}
		if card.Category == "heroine" && card.HeroineMode != "meet" {
			continue
		}
		if p.canDraw(card) {
			groups[card.Category] = append(groups[card.Category], id)
		}
	}
	if scheduled != "" {
		groups["global"] = []string{scheduled}
	}
	s.Phase = "end"
	kinds := []string{"action", "global", "heroine"}
	baseWeights := map[string]float64{"action": 64, "global": 25, "heroine": 81}
	total := 0.0
	for _, kind := range kinds {
		if len(groups[kind]) > 0 {
			total += baseWeights[kind] / float64(1+s.DrawCounts[kind])
		}
	}
	if total == 0 {
		if s.ReservedAction != "" {
			s.ReservedAction = ""
			s.UsedActionCard = false
		}
		return nil
	}
	roll := float64(s.draw(1000000000)) / 1000000000 * total
	chosen := ""
	for _, kind := range kinds {
		if len(groups[kind]) == 0 {
			continue
		}
		chosen = kind
		roll -= baseWeights[kind] / float64(1+s.DrawCounts[kind])
		if roll < 0 {
			break
		}
	}
	ids := groups[chosen]
	var id string
	if chosen == "heroine" {
		id = s.drawHeroine(ids)
	} else {
		slices.Sort(ids)
		id = s.weightedCard(ids)
	}
	globalLogStart := len(s.Log)
	s.DrawCounts[chosen]++
	if chosen == "global" {
		s.GlobalHistory = append(s.GlobalHistory, id)
		if scheduled != "" {
			s.awardStudents(next)
		}
		s.GlobalPrivateResults = make([]string, len(s.Players))
		s.GlobalEffects = slices.DeleteFunc(s.GlobalEffects, func(effect Effect) bool { return effect.ExpiresAtGlobal <= s.DrawCounts["global"] })
		if s.DrawCounts["global"] == 25 {
			s.Log = append(s.Log, s.Catalog[id].Title)
			s.recordGlobalResult(id, globalLogStart)
			s.finishGame()
			return nil
		}
	}
	if s.ReservedAction != "" {
		reserved := s.ReservedAction
		s.ReservedAction = ""
		if chosen != "action" || !strings.HasPrefix(id, "action-") {
			s.UsedActionCard = false
		} else {
			candidates := s.eligibleBasicDraws()
			if len(candidates) == 0 || (reserved == "peluang-kedua" && len(candidates) < 2) {
				s.UsedActionCard = false
			} else {
				if !s.consumePassive(s.Active, "action-"+reserved) {
					return ErrInvalid
				}
				if reserved == "peluang-kedua" {
					first := s.weightedCard(candidates)
					candidates = slices.DeleteFunc(candidates, func(candidate string) bool { return candidate == first })
					s.PendingCardChoices = []string{first, s.weightedCard(candidates)}
					s.Phase = "card-select"
					return nil
				}
				id = s.weightedCard(candidates)
				s.BonusDraw = true
			}
		}
	}
	if err := s.resolveDrawn(id, true); err != nil {
		return err
	}
	if chosen == "global" {
		s.recordGlobalResult(id, globalLogStart)
	}
	return nil
}

func (s *State) recordGlobalResult(id string, start int) {
	card := s.Catalog[id]
	s.GlobalEvents = append(s.GlobalEvents, GlobalEventResult{
		Reactions: s.reactions, Transfers: s.passes, Number: s.DrawCounts["global"],
		Title: card.Title, Description: scheduleDescription(card), Details: slices.Clone(s.Log[start:]),
	})
	s.reactions = nil
	s.passes = nil
	s.GlobalPrivateHistory = append(s.GlobalPrivateHistory, slices.Clone(s.GlobalPrivateResults))
}

func (s *State) resolveDrawn(id string, allowReveal bool) error {
	card := s.Catalog[id]
	if card.Category == "global" && card.Target == "board" {
		s.Log = append(s.Log, card.Title)
		return s.resolveGlobalBoard(card.Effects)
	}
	if card.RomanticCard != "" {
		return s.addRomanticCard(s.Active, card.RomanticCard)
	}
	if allowReveal && card.Category == "action" && isNegativeBasicCard(id) && s.consumePassive(s.Active, "action-kad-kebal") {
		s.TargetResult = &TargetResult{Source: s.Active, Target: s.Active, Kind: "draw", Card: card.Title, Blocker: "Kad Kebal"}
		s.Log = append(s.Log, s.Players[s.Active].Name+" blocked "+card.Title+" with Kad Kebal")
		return nil
	}
	if allowReveal && card.Category == "action" && strings.HasPrefix(id, "action-") && !s.UsedActionCard && s.Active < len(s.Inventory) && s.Inventory[s.Active]["action-buang-sial"] > 0 {
		s.PendingReveal = id
		s.Phase = "card-reveal"
		return nil
	}
	if card.ActionMode == "passive" || card.ActionMode == "usable" {
		if err := s.apply(s.Active, []Effect{{Type: "inventory", Item: id, Amount: 1}}); err != nil {
			return err
		}
		if card.ActionMode == "passive" {
			s.Log = append(s.Log, s.Players[s.Active].Name+" acquired "+card.Title)
		} else {
			s.Log = append(s.Log, s.Players[s.Active].Name+" acquired an Action card")
		}
		return nil
	}
	if card.HeroineMode == "meet" {
		s.Log = append(s.Log, card.Title)
		p := &s.Players[s.Active]
		before := p.NonUsableReputation
		advanced := p.Ability == "social-butterfly" && p.Hearts[card.Heroine] < 2
		if advanced {
			if p.Hearts == nil {
				p.Hearts = map[string]int{}
			}
			for p.Hearts[card.Heroine] < 2 {
				p.Hearts[card.Heroine]++
				s.rewardHeart(s.Active, p.Hearts[card.Heroine], card.HeroineConfig.Name)
			}
		} else {
			advanced = s.encounter(s.Active, card)
		}
		if advanced {
			s.EncounterResult = &EncounterResult{Player: s.Active, Position: p.Position, Heroine: card.Heroine,
				Mode: card.HeroineMode, Title: card.Title, Amount: p.NonUsableReputation - before}
			return nil
		}
	}
	if card.HeroineMode == "item" {
		s.EncounterResult = &EncounterResult{Player: s.Active, Heroine: card.Heroine, Mode: card.HeroineMode, Title: card.Title, Reward: card.Description}
	}
	if card.HeroineMode != "" && card.HeroineMode != "meet" {
		card.Title = s.configs()[card.Heroine].Name + " • " + card.Title
	}
	targets := []int{s.Active}
	if card.Target == "all" {
		targets = s.targets(card.Requires)
	} else if card.Category == "global" && card.Target == "lowest-score" {
		claimable := s.claimableReputation()
		lowest := 0
		targets = nil
		for i, player := range s.Players {
			score := player.Reputation + player.NonUsableReputation + claimable[i]
			if i == 0 || score < lowest {
				lowest = score
				targets = nil
			}
			if score == lowest {
				targets = append(targets, i)
			}
		}
	} else if card.Category == "global" && (card.Target == "random-house" || card.Target == "random-class" || card.Target == "strongest-house" || card.Target == "smartest-class") {
		targets = s.globalGroupTargets(card.Target)
		if len(targets) > 0 {
			group := s.Players[targets[0]].Class
			category := "class"
			if card.Target == "random-house" || card.Target == "strongest-house" {
				group = s.Players[targets[0]].House
				category = "house"
			}
			s.Log = append(s.Log, "Winning "+category+": "+s.globalGroupName(category, group))
		}
	} else if card.Target != "self" {
		return errors.New("unknown target")
	}
	if len(card.Choices) == 0 {
		return s.resolve(card, targets)
	}
	s.Pending = &Decision{id, targets}
	s.Phase = "choose"
	if card.HeroineMode != "meet" {
		s.Log = append(s.Log, card.Title)
	}
	return nil
}

func (s State) targets(req Requirement) []int {
	var ids []int
	for i, p := range s.Players {
		if p.eligible(req) {
			ids = append(ids, i)
		}
	}
	return ids
}

func (s *State) resolve(e Event, targets []int) error {
	s.Log = append(s.Log, e.Title)
	for _, i := range targets {
		if s.Players[i].eligible(e.Requires) {
			var err error
			if e.Category == "global" {
				err = s.applyGlobal(i, e.Effects)
			} else {
				err = s.apply(i, e.Effects)
			}
			if err != nil {
				return err
			}
			if e.HeroineMode == "item" || e.Category == "global" {
				for _, effect := range e.Effects {
					if effect.Type != "inventory" || effect.Amount <= 0 {
						continue
					}
					name := effect.Item
					if card, ok := s.Catalog[effect.Item]; ok {
						if card.ActionMode == "usable" {
							name = "Action card"
							if i < len(s.GlobalPrivateResults) {
								s.GlobalPrivateResults[i] += " Received " + card.Title
							}
						} else {
							name = card.Title
						}
					}
					s.Log = append(s.Log, fmt.Sprintf("%s received %d %s", s.Players[i].Name, effect.Amount, name))
				}
			}
		}
	}
	return nil
}

func (s *State) endTurn() {
	if income := s.propertyIncome(s.Active); income.Amount > 0 {
		s.PropertyIncomeResult = &income
		s.Players[s.Active].Reputation += income.Amount
		s.Log = append(s.Log, fmt.Sprintf("%s earned %d reputation from owned locations", s.Players[s.Active].Name, income.Amount))
	}
	next := (s.Active + 1) % len(s.Players)
	if next == 0 {
		s.Round++
	}
	s.Active = next
	s.UsedActionCard = false
	s.ReverseMovement = false
	for pos, owner := range s.ProtectedLocations {
		if owner == next {
			s.ProtectedLocations[pos] = -1
		}
	}
	s.Phase = "roll"
}

func (s *State) finishGame() {
	high := 0
	claimable := s.claimableReputation()
	for i, p := range s.Players {
		score := p.Reputation + p.NonUsableReputation + claimable[i]
		if i == 0 || score > high {
			high = score
			s.Winners = nil
		}
		if score == high {
			s.Winners = append(s.Winners, i)
		}
	}
	s.Phase = "finished"
	s.Inventory = nil
}

type PropertyStatus struct {
	Protected, Flooded, CompletedBlock bool
}

type StartingStats struct{ Reputation, Strength, Intelligent int }
type View struct {
	SetupStats map[string]StartingStats `json:",omitempty"`
	// Only choices offered to this seat, with one effect list per alternative.
	OfferedEffects       map[string][][]Effect  `json:",omitempty"`
	Anticlockwise        bool                   `json:",omitempty"`
	PropertyIncomeResult *PropertyIncomeResult  `json:",omitempty"`
	AlyaaBonus           int                    `json:",omitempty"`
	RozeDiscount         bool                   `json:",omitempty"`
	PropertyStatus       map[int]PropertyStatus `json:",omitempty"`
	Discounted           bool                   `json:",omitempty"`
	ConquestReason       string                 `json:",omitempty"`
	VisitCost            *int                   `json:",omitempty"`

	Version, Actor, Round, Active            int
	GlobalProgress, GlobalTotal              int
	NextScheduledGlobal                      string
	NextScheduledOrder                       int
	ActiveGlobalEffects                      []Effect
	PrivateGlobalResult                      string
	PendingGlobalSingleDie                   bool
	GlobalEvents                             []GlobalEventResult
	GlobalSchedule                           []GlobalEventResult
	Roll                                     MovementRoll
	ProjectedPropertyIncome                  int
	ReconciliationPlayer, ReconciliationDebt int
	SurrenderOffers                          map[string]SurrenderOffer `json:",omitempty"`
	Phase, Prompt                            string
	Log                                      []string
	Locations                                []Space
	Owners, Winners                          []int
	ClaimableReputation, TotalReputation     []int
	Players                                  []Player
	PlayerChoices                            []PlayerChoice
	Inventory                                map[string]int
	InventoryNames                           map[string]string
	InventoryDescriptions                    map[string]string
	InventoryModes                           map[string]string
	ReservedAction                           string
	PromptCardID                             string `json:",omitempty"`
	PromptActionMode                         string
	PromptDescription                        string
	PromptCategory, PromptHeroine            string
	PromptHeroineMode                        string
	PublicPassives                           []map[string]int
	UsableCardCounts                         []int
	ProtectedLocations                       []int
	ArmedKeys                                []bool
	InspectedCards                           map[string]int
	InspectedPlayer                          string
	ActionCardUsed                           bool
	Heroines                                 []HeroineView
	Actions                                  []Action
	ConquestCosts                            map[string]int        `json:",omitempty"`
	GengDormBonus                            int                   `json:",omitempty"`
	FightOffers                              map[string]FightOffer `json:",omitempty"`
	FightEntryCosts                          map[string]int        `json:",omitempty"`
	PendingFight                             *PendingFight         `json:",omitempty"`
	ReducedLoss                              int                   `json:",omitempty"`
	FightPreview                             *FightPreview
	DebtResult                               *DebtResult      `json:",omitempty"`
	EncounterResult                          *EncounterResult `json:",omitempty"`
	TargetResult                             *TargetResult    `json:",omitempty"`
	FightResult                              *FightResult     `json:",omitempty"`
	BlockedFight                             *FightResult     `json:",omitempty"`
}

func (s State) View(actor int) View {
	v := View{Anticlockwise: s.directedDistance(1) < 0, Version: s.Version, Actor: actor, Round: s.Round, Active: s.Active, Roll: s.Roll, Phase: s.Phase,
		Locations: slices.Clone(s.Locations), Log: slices.Clone(s.Log), Owners: slices.Clone(s.Owners), Winners: slices.Clone(s.Winners),
		Players: slices.Clone(s.Players), PlayerChoices: slices.Clone(s.PlayerChoices)}
	if s.Phase == "reconcile" && s.Reconciliation != nil && actor == s.Reconciliation.Player {
		v.SurrenderOffers = make(map[string]SurrenderOffer)
	}
	v.Actions = s.actionsWithClaims(actor, v.SurrenderOffers)
	if s.Phase == "setup" && actor >= 0 && actor < len(s.Players) && s.Players[actor].Ability == "" {
		v.SetupStats = make(map[string]StartingStats)
		for _, c := range s.PlayerChoices {
			if c.Category != "ability" {
				continue
			}
			p := s.Players[actor]
			applyAbility(&p, c.ID)
			v.SetupStats[c.ID] = StartingStats{p.Reputation, p.Strength, p.Intelligent}
		}
	}
	if len(v.Actions) > 0 && (s.Phase == "choose" || s.Phase == "card-select") {
		v.OfferedEffects = make(map[string][][]Effect)
		for _, a := range v.Actions {
			cardID, _ := strings.CutPrefix(a.ID, "card:pick:")
			if s.Phase == "choose" {
				cardID = s.Pending.Card
			}
			card := s.Catalog[cardID]
			if len(card.Effects) > 0 {
				v.OfferedEffects[a.ID] = [][]Effect{slices.Clone(card.Effects)}
			}
			for _, c := range card.Choices {
				if s.Phase == "choose" && a.ID != "choose:"+c.ID {
					continue
				}
				if s.Players[actor].eligible(c.Requires) {
					v.OfferedEffects[a.ID] = append(v.OfferedEffects[a.ID], slices.Clone(c.Effects))
				}
			}
		}
	}
	if s.PropertyIncomeResult != nil {
		result := *s.PropertyIncomeResult
		v.PropertyIncomeResult = &result
	}
	if s.EncounterResult != nil {
		result := *s.EncounterResult
		v.EncounterResult = &result
	}
	if s.DebtResult != nil {
		result := *s.DebtResult
		v.DebtResult = &result
	}
	if s.TargetResult != nil {
		result := *s.TargetResult
		v.TargetResult = &result
	}
	if s.BlockedFight != nil {
		result := *s.BlockedFight
		v.BlockedFight = &result
	}
	if s.PendingFight != nil && actor == s.PendingFight.Attacker {
		pending := *s.PendingFight
		v.PendingFight = &pending
		v.ReducedLoss = pending.Preview.reducedCost()
	}
	if s.FightResult != nil {
		result := *s.FightResult
		v.FightResult = &result
	}
	v.GlobalProgress, v.GlobalTotal = s.DrawCounts["global"], 25
	v.ActiveGlobalEffects = append([]Effect{}, s.GlobalEffects...)
	v.GlobalEvents = append([]GlobalEventResult{}, s.GlobalEvents...)
	for i := range v.GlobalEvents {
		v.GlobalEvents[i].Reactions = slices.Clone(s.GlobalEvents[i].Reactions)
		v.GlobalEvents[i].Transfers = slices.Clone(s.GlobalEvents[i].Transfers)
		v.GlobalEvents[i].Details = slices.Clone(s.GlobalEvents[i].Details)
		if i < len(s.GlobalPrivateHistory) && actor >= 0 && actor < len(s.GlobalPrivateHistory[i]) {
			v.GlobalEvents[i].PrivateDetail = s.GlobalPrivateHistory[i][actor]
		}
	}
	for _, card := range s.Catalog {
		if card.GlobalType == "scheduled" {
			v.GlobalSchedule = append(v.GlobalSchedule, GlobalEventResult{Number: card.GlobalOrder, Title: card.Title, Description: scheduleDescription(card)})
		}
		if card.GlobalType == "scheduled" && card.GlobalOrder > v.GlobalProgress && (v.NextScheduledOrder == 0 || card.GlobalOrder < v.NextScheduledOrder) {
			v.NextScheduledOrder, v.NextScheduledGlobal = card.GlobalOrder, card.Title
		}
	}
	sort.Slice(v.GlobalSchedule, func(i, j int) bool { return v.GlobalSchedule[i].Number < v.GlobalSchedule[j].Number })
	if actor >= 0 && actor < len(s.GlobalPrivateResults) {
		v.PrivateGlobalResult = s.GlobalPrivateResults[actor]
	}
	if actor >= 0 && actor < len(s.PendingSingleDie) {
		v.PendingGlobalSingleDie = s.PendingSingleDie[actor]
	}
	for i := range v.Players {
		v.Players[i].Hearts = maps.Clone(s.Players[i].Hearts)
		v.Players[i].SchoolAwards = slices.Clone(s.Players[i].SchoolAwards)
	}
	v.Roll.Throws = slices.Clone(s.Roll.Throws)
	if actor >= 0 && actor < len(s.Players) {
		v.ProjectedPropertyIncome = s.propertyIncome(actor).Amount
		if s.Phase == "location" && actor == s.Active {
			pos := s.Players[actor].Position
			if s.Owners[pos] < 0 {
				cost := s.conquestCost(actor, pos)
				v.Discounted = cost < s.Locations[pos].Price
				v.RozeDiscount = s.rozePrice(actor, pos) < s.Locations[pos].Price
				v.ConquestReason = s.conquestReason(actor, pos, cost)
				v.ConquestCosts = map[string]int{"conquer": cost}
				for _, a := range v.Actions {
					switch a.ID {
					case "basic:sijil-penyertaan":
						v.ConquestCosts[a.ID] = sijilCost(cost)
					case "basic:kabel-kuat":
						v.ConquestCosts[a.ID] = kabelCost(cost)
					}
				}
			} else {
				cost := s.visitCost(pos)
				v.VisitCost = &cost
				v.ConquestReason = s.conquestRequirement(actor, pos)
				if s.Owners[pos] != actor && v.ConquestReason == "" && s.Locations[pos].Kind != "special" && !s.locationProtected(pos) {
					preview := s.fightPreview(actor, pos, s.Owners[pos])
					v.FightEntryCosts = map[string]int{"fight": preview.WinCost}
					if s.canUseBasic(actor) && s.Inventory[actor]["action-hak-istimewa"] > 0 {
						v.FightEntryCosts["basic:hak-istimewa"] = hakEntryCost(s.Locations[pos].Price)
					}
					v.GengDormBonus = s.gengDormBonus(s.Owners[pos])
					v.AlyaaBonus = alyaaBonus(s.Players[actor], s.Locations[pos])
					v.FightOffers = map[string]FightOffer{}
					for _, a := range v.Actions {
						switch a.ID {
						case "fight":
							v.FightPreview = &preview
						case "basic:senior-backup", "basic:energy-drink", "basic:nota-bocor":
							v.FightEntryCosts[a.ID] = preview.WinCost
						case "basic:hak-istimewa":
						default:
							continue
						}
						v.FightOffers[a.ID] = preview.offer(a.ID)
					}
				}
			}
		}
		v.ActionCardUsed = s.UsedActionCard && actor == s.Active
		if actor == s.Active && s.ReservedAction != "" {
			v.ReservedAction = s.Catalog["action-"+s.ReservedAction].Title
		}
	}
	v.ClaimableReputation = s.claimableReputation()
	v.TotalReputation = make([]int, len(s.Players))
	for i, p := range s.Players {
		v.TotalReputation[i] = p.Reputation + p.NonUsableReputation + v.ClaimableReputation[i]
	}
	v.Heroines = s.heroineViews(actor)
	if actor >= 0 && actor < len(s.Inventory) {
		v.Inventory = maps.Clone(s.Inventory[actor])
	}
	if v.Inventory == nil {
		v.Inventory = map[string]int{}
	}
	v.InventoryNames = make(map[string]string)
	if v.Inventory["summon-kamal"] > 0 {
		v.InventoryNames["summon-kamal"] = summonKamalName
	}
	v.InventoryDescriptions = make(map[string]string)
	v.InventoryModes = make(map[string]string)
	if s.Inspection != nil && s.Inspection.Viewer == actor {
		v.InspectedCards = maps.Clone(s.Inspection.Cards)
		v.InspectedPlayer = s.Players[s.Inspection.Target].Name
	}
	for pos := range s.Locations {
		status := PropertyStatus{Protected: s.locationProtected(pos), Flooded: s.flooded(pos), CompletedBlock: s.completedBlock(pos)}
		if status != (PropertyStatus{}) {
			if v.PropertyStatus == nil {
				v.PropertyStatus = make(map[int]PropertyStatus)
			}
			v.PropertyStatus[pos] = status
		}
	}
	v.ProtectedLocations = slices.Clone(s.ProtectedLocations)
	v.ArmedKeys = slices.Clone(s.ArmedKeys)
	v.PublicPassives = make([]map[string]int, len(s.Players))
	v.UsableCardCounts = make([]int, len(s.Players))
	for seat := range s.Players {
		v.PublicPassives[seat] = make(map[string]int)
		if seat >= len(s.Inventory) {
			continue
		}
		for id, count := range s.Inventory[seat] {
			card, ok := s.Catalog[id]
			if !ok {
				continue
			}
			if seat == actor {
				v.InventoryNames[id] = card.Title
				v.InventoryDescriptions[id] = card.Description
				v.InventoryModes[id] = card.ActionMode
			}
			if card.ActionMode == "passive" {
				v.PublicPassives[seat][card.Title] += count
			}
			if card.ActionMode == "usable" {
				v.UsableCardCounts[seat] += count
			}
		}
	}
	if s.Reconciliation != nil {
		v.ReconciliationPlayer = s.Reconciliation.Player
		v.ReconciliationDebt = s.PendingDebts[s.Reconciliation.Player]
	}
	if s.Phase == "activity" {
		v.Prompt = "Aktiviti Masa Lapang"
		v.PromptDescription = "Choose one reward. Stay on your space."
	}
	if s.Pending != nil {
		v.PromptCardID = s.Pending.Card
		v.Prompt = s.Catalog[s.Pending.Card].Title
		pending := s.Catalog[s.Pending.Card]
		v.PromptCategory = pending.Category
		v.PromptActionMode = pending.ActionMode
		v.PromptHeroine = pending.Heroine
		v.PromptHeroineMode = pending.HeroineMode
		v.PromptDescription = pending.Description
		if pending.HeroineMode == "meet" {
			stage := s.Players[s.Active].Hearts[pending.Heroine] + 1
			reason := "Friendship already at Heart 3 or higher"
			if stage <= 3 {
				reason = s.reason(s.Active, pending.Heroine, *pending.HeroineConfig, stage)
			}
			v.PromptDescription = reason + ". Choose a reward."
		}
	}
	if s.PendingReveal != "" && actor == s.Active {
		v.PromptCardID = s.PendingReveal
		v.Prompt = s.Catalog[s.PendingReveal].Title
		v.PromptDescription = s.Catalog[s.PendingReveal].Description
		v.PromptCategory = s.Catalog[s.PendingReveal].Category
		v.PromptActionMode = s.Catalog[s.PendingReveal].ActionMode
		v.PromptHeroine = s.Catalog[s.PendingReveal].Heroine
	}
	return v
}
