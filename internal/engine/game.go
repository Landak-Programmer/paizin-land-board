// Package engine owns all transitions. It has no transport or storage dependencies.
package engine

import (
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
	Position, Reputation  int
	NonUsableReputation   int
	Strength, Intelligent int
	Hearts                map[string]int
}

type Decision struct {
	Card    string
	Targets []int
}

type Reconciliation struct {
	Player      int
	ResumePhase string
}

type State struct {
	Locations                                    []Space
	PlayerChoices                                []PlayerChoice
	LandingPosition                              int
	Catalog                                      map[string]Event
	DrawCounts                                   map[string]int
	Seed                                         uint32
	Version, Active, Round, Rounds, RulesVersion int
	Roll                                         MovementRoll
	Phase                                        string
	Players                                      []Player
	Inventory                                    []map[string]int
	Owners                                       []int // -1 is unowned
	FreeLocations                                []bool
	ClaimValues                                  []int
	Log                                          []string
	PendingDebts                                 []int
	Reconciliation                               *Reconciliation
	Pending                                      *Decision
	Winners                                      []int
}

type Action struct{ ID, Label string }

var ErrInvalid = errors.New("stale or unavailable command")

func New(r Rules, names []string, seed uint32) (State, error) {
	if len(names) != PlayerCount || len(r.Board) == 0 || r.Rounds < 1 || r.StartingReputation < 0 {
		return State{}, errors.New("invalid setup")
	}
	if err := validateHeroineCatalog(r.Cards); err != nil {
		return State{}, err
	}
	for _, space := range r.Board {
		if space.Price < 0 {
			return State{}, errors.New("invalid location price")
		}
	}
	s := State{
		Locations: slices.Clone(r.Board), PlayerChoices: slices.Clone(r.PlayerChoices), Catalog: maps.Clone(r.Cards), DrawCounts: map[string]int{},
		Seed: seed, RulesVersion: GameplayVersion, Round: 1, Rounds: r.Rounds, Phase: "roll", Owners: make([]int, len(r.Board)),
	}
	if len(r.PlayerChoices) > 0 {
		s.Phase = "setup"
	}
	for i := range s.Owners {
		s.Owners[i] = -1
	}
	for _, name := range names {
		s.Players = append(s.Players, Player{Name: name, Reputation: r.StartingReputation, Strength: 10, Intelligent: 10})
	}
	return s, nil
}

func (s State) actions(actor int) []Action {
	if actor < 0 || actor >= len(s.Players) {
		return nil
	}
	if s.Phase == "reconcile" {
		if s.Reconciliation == nil || actor != s.Reconciliation.Player {
			return nil
		}
		var actions []Action
		for i, owner := range s.Owners {
			if owner == actor && s.claimValue(i) > 0 {
				actions = append(actions, Action{fmt.Sprintf("surrender:%d", i), fmt.Sprintf("Surrender %s (+%d reputation)", s.Locations[i].Name, s.claimValue(i))})
			}
		}
		return actions
	}
	if s.Phase == "setup" {
		p := s.Players[actor]
		category := ""
		if p.Ability == "" {
			category = "ability"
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
		return append(s.locationActions(actor), s.romanticActions(actor)...)
	}
	return s.locationActions(actor)
}

func (s State) locationActions(actor int) []Action {
	switch s.Phase {
	case "adjust":
		return s.adjustmentActions(actor)
	case "location":
		pos := s.Players[actor].Position
		owner := s.Owners[pos]
		if owner < 0 {
			actions := []Action{{"skip-location", "End turn"}}
			cost := s.conquestCost(actor, pos)
			if s.Players[actor].Reputation >= cost && s.canConquer(actor, pos) {
				actions = append([]Action{{"conquer", fmt.Sprintf("Conquer (%d reputation)", cost)}}, actions...)
			}
			return actions
		}
		actions := []Action{{"pay", fmt.Sprintf("Pay (%d reputation)", s.visitCost(pos))}}
		if s.canConquer(actor, pos) && s.Locations[pos].Kind != "special" {
			preview := s.fightPreview(actor, pos, owner)
			if s.Players[actor].Reputation >= preview.WinCost {
				actions = append(actions, Action{"fight", fmt.Sprintf("Fight (%d%% chance, %d reputation on victory)", preview.Chance, preview.WinCost)})
			}
		}
		return actions
	case "roll":
		actions := []Action{{"roll", "Roll 2d6"}}
		for _, choice := range s.PlayerChoices {
			if choice.Category == "house" && choice.ID != s.Players[actor].House || choice.Category == "class" && choice.ID != s.Players[actor].Class {
				actions = append(actions, Action{"select:" + choice.Category + ":" + choice.ID, "Change " + choice.Category + ": " + choice.Name})
			}
		}
		return actions
	case "end":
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

func (s State) ownsLocation(actor int, id string) bool {
	for i, location := range s.Locations {
		if location.ID == id && s.Owners[i] == actor {
			return true
		}
	}
	return false
}

func (s State) canConquer(actor, pos int) bool {
	switch s.Locations[pos].ID {
	case "gate", "dm", "grand-stand", "bilik-disiplin":
		return false
	case "bilik-paizin":
		return s.ownsLocation(actor, "rumah-paizin")
	case "bilik-saka":
		return s.ownsLocation(actor, "kolam-kura-kura")
	case "blok-c":
		count := 0
		for _, hearts := range s.Players[actor].Hearts {
			if hearts >= 2 {
				count++
			}
		}
		return count >= 2
	default:
		return true
	}
}

type FightPreview struct {
	AttackerPower, DefenderPower, Chance, LossCost, WinCost int
	StrengthMultiplier, IntelligenceMultiplier              int
}

func fightWinCost(price int) int { return price/2 + price%2 }

func (s State) claimValue(pos int) int {
	if pos < len(s.ClaimValues) {
		return s.ClaimValues[pos]
	}
	if pos < len(s.FreeLocations) && s.FreeLocations[pos] {
		return 0
	}
	return s.Locations[pos].Price
}

func (s State) claimableReputation() []int {
	values := make([]int, len(s.Players))
	for i, owner := range s.Owners {
		if owner >= 0 && owner < len(values) {
			values[owner] += s.claimValue(i)
		}
	}
	return values
}

func (s State) fightPreview(actor, pos, owner int) FightPreview {
	str, intel := 1, 1
	switch s.Locations[pos].Kind {
	case "academic":
		intel = 2
	case "sports":
		str = 2
	}
	power := func(p Player) int { return p.Strength*str + p.Intelligent*intel }
	a, d := power(s.Players[actor]), power(s.Players[owner])
	price := s.Locations[pos].Price
	winCost := fightWinCost(price)
	hearts := s.Players[actor].Hearts["alyaa"]
	if hearts >= 5 {
		a += 15
		winCost = max(percentCost(price, 35), winCost-100)
	} else if hearts >= 3 {
		a += 5
	}
	if hearts >= 3 && str == 2 {
		a += 3
	}
	return FightPreview{a, d, max(15, min(85, 45+2*(a-d))), s.blockCharge(pos, percentCost(price, 20)), winCost, str, intel}
}

func (s State) blockCharge(pos, cost int) int {
	if pos >= len(s.Owners) {
		return cost
	}
	switch s.Locations[pos].ID {
	case "blok-a", "blok-b", "blok-c", "blok-d":
		owner := s.Owners[pos]
		if owner >= 0 && s.ownsLocation(owner, "blok-a") && s.ownsLocation(owner, "blok-b") && s.ownsLocation(owner, "blok-c") && s.ownsLocation(owner, "blok-d") {
			return cost * 2
		}
	}
	return cost
}

func (s State) visitCost(pos int) int {
	return s.blockCharge(pos, (s.Locations[pos].Price+9)/10)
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
	items := map[string]string{"kantin": "nasi-goreng", "koperasi": "pensil", "court-basketball": "bola", "bilik-guru": "buku-nota", "bilik-saka": "summon-khalid"}
	item := items[s.Locations[s.Players[actor].Position].ID]
	if item == "" {
		return nil
	}
	if err := s.apply(actor, []Effect{{Type: "inventory", Item: item, Amount: 1}}); err != nil {
		return err
	}
	s.Log = append(s.Log, fmt.Sprintf("%s gained 1 %s", s.Players[actor].Name, item))
	return nil
}

// Execute validates intent before touching a private draft. Pending targets are immutable.
func Execute(current State, actor, version int, command string) (State, error) {
	if current.Version != version || !slices.ContainsFunc(current.actions(actor), func(a Action) bool { return a.ID == command }) {
		return State{}, ErrInvalid
	}
	s := current
	s.DrawCounts = maps.Clone(current.DrawCounts)
	s.Players = slices.Clone(current.Players)
	for i := range s.Players {
		s.Players[i].Hearts = maps.Clone(current.Players[i].Hearts)
	}
	if current.Inventory != nil {
		s.Inventory = make([]map[string]int, len(s.Players))
		for i := range current.Inventory {
			if i < len(s.Inventory) {
				s.Inventory[i] = maps.Clone(current.Inventory[i])
			}
		}
	}
	s.ClaimValues = make([]int, len(current.Owners))
	for i := range s.ClaimValues {
		s.ClaimValues[i] = current.claimValue(i)
	}
	s.Owners = slices.Clone(current.Owners)
	s.FreeLocations = make([]bool, len(s.Owners))
	copy(s.FreeLocations, current.FreeLocations)
	s.PendingDebts = slices.Clone(current.PendingDebts)
	s.Log = slices.Clone(current.Log)
	s.Version++
	if strings.HasPrefix(command, "select:") {
		parts := strings.SplitN(command, ":", 3)
		switch parts[1] {
		case "ability":
			s.Players[actor].Ability = parts[2]
		case "house":
			s.Players[actor].House = parts[2]
		case "class":
			s.Players[actor].Class = parts[2]
		}
		if s.Phase == "setup" {
			complete := true
			for _, player := range s.Players {
				if player.Ability == "" || player.House == "" || player.Class == "" {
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
	switch s.Phase {
	case "roll":
		if err := s.rollMovement(actor); err != nil {
			return State{}, err
		}
	case "adjust":
		if err := s.adjustMovement(actor, command); err != nil {
			return State{}, err
		}
	case "location":
		pos := s.Players[actor].Position
		owner := s.Owners[pos]
		switch command {
		case "conquer":
			cost := s.conquestCost(actor, pos)
			s.Players[actor].Reputation -= cost
			s.Owners[pos] = actor
			s.FreeLocations[pos] = false
			s.ClaimValues[pos] = cost
			s.Log = append(s.Log, fmt.Sprintf("%s conquered %s for %d reputation", s.Players[actor].Name, s.Locations[pos].Name, cost))
		case "pay":
			cost := s.visitCost(pos)
			s.Players[actor].Reputation -= cost
			s.Players[owner].Reputation += cost
			s.Log = append(s.Log, fmt.Sprintf("%s paid %d reputation", s.Players[actor].Name, cost))
		case "fight":
			preview := s.fightPreview(actor, pos, owner)
			roll := s.draw(100) + 1
			if roll <= preview.Chance {
				s.Owners[pos] = actor
				s.FreeLocations[pos] = false
				s.Players[actor].Reputation -= preview.WinCost
				s.Players[owner].Reputation += preview.WinCost
				s.Log = append(s.Log, fmt.Sprintf("%s won the fight at %s (roll %d, needed %d or less), paid %d reputation to %s and took ownership", s.Players[actor].Name, s.Locations[pos].Name, roll, preview.Chance, preview.WinCost, s.Players[owner].Name))
			} else {
				s.Players[actor].Reputation -= preview.LossCost
				s.Players[owner].Reputation += preview.LossCost
				s.Log = append(s.Log, fmt.Sprintf("%s lost the fight at %s (roll %d, needed %d or less) and paid %d reputation to %s", s.Players[actor].Name, s.Locations[pos].Name, roll, preview.Chance, preview.LossCost, s.Players[owner].Name))
			}
		}
		s.Phase = "end"
	case "reconcile":
		pos, _ := strconv.Atoi(strings.TrimPrefix(command, "surrender:"))
		s.Owners[pos] = -1
		value := s.claimValue(pos)
		s.FreeLocations[pos] = false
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
				if err := s.resolve(Event{Title: c.Label, Effects: c.Effects}, s.Pending.Targets); err != nil {
					return State{}, err
				}
				s.Pending = nil
				s.Phase = "end"
				s.location()
				break
			}
		}
	case "end":
		s.endTurn()
	}
	s.reconcile()
	return s, nil
}

// Reconcile after resolving the command, allowing each indebted player to choose
// which conquered locations to surrender. Uncovered debt remains negative.
func (s *State) reconcile() {
	if len(s.PendingDebts) == 0 {
		s.PendingDebts = make([]int, len(s.Players))
	}
	for player := range s.Players {
		hasClaim := false
		for i, owner := range s.Owners {
			if owner == player && s.claimValue(i) > 0 {
				hasClaim = true
				break
			}
		}
		if hasClaim && s.Players[player].Reputation < 0 {
			s.PendingDebts[player] -= s.Players[player].Reputation
			s.Players[player].Reputation = 0
		}
		if s.PendingDebts[player] > 0 && !hasClaim {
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
	var globals []string
	for id, card := range s.Catalog {
		if card.Category == "global" {
			globals = append(globals, id)
			continue
		}
		if s.cardEligible(s.Active, card) && p.eligible(card.Requires) && (len(card.Choices) == 0 || slices.ContainsFunc(card.Choices, func(c Choice) bool { return p.eligible(c.Requires) })) {
			groups[card.Category] = append(groups[card.Category], id)
		}
	}
	sort.Slice(globals, func(i, j int) bool { return s.Catalog[globals[i]].GlobalOrder < s.Catalog[globals[j]].GlobalOrder })
	if index := s.DrawCounts["global"]; index < len(globals) {
		id := globals[index]
		card := s.Catalog[id]
		if p.eligible(card.Requires) && (len(card.Choices) == 0 || slices.ContainsFunc(card.Choices, func(c Choice) bool { return p.eligible(c.Requires) })) {
			groups["global"] = []string{id}
		}
	}
	s.Phase = "end"
	kinds := []string{"action", "global", "heroine"}
	total := 0.0
	for _, kind := range kinds {
		if len(groups[kind]) > 0 {
			total += 1.0 / float64(1+s.DrawCounts[kind])
		}
	}
	if total == 0 {
		return nil
	}
	roll := float64(s.draw(1000000000)) / 1000000000 * total
	chosen := ""
	for _, kind := range kinds {
		if len(groups[kind]) == 0 {
			continue
		}
		chosen = kind
		roll -= 1.0 / float64(1+s.DrawCounts[kind])
		if roll < 0 {
			break
		}
	}
	ids := groups[chosen]
	sort.Strings(ids)
	id := ids[0]
	if chosen == "heroine" {
		totalWeight := 0
		for _, candidate := range ids {
			totalWeight += s.heroineWeight(s.Active, s.Catalog[candidate])
		}
		roll := s.draw(totalWeight)
		for _, candidate := range ids {
			roll -= s.heroineWeight(s.Active, s.Catalog[candidate])
			if roll < 0 {
				id = candidate
				break
			}
		}
	} else if chosen == "action" {
		totalWeight := 0
		for _, candidate := range ids {
			totalWeight += max(1, s.Catalog[candidate].DrawWeight)
		}
		roll := s.draw(totalWeight)
		for _, candidate := range ids {
			roll -= max(1, s.Catalog[candidate].DrawWeight)
			if roll < 0 {
				id = candidate
				break
			}
		}
	}
	s.DrawCounts[chosen]++
	card := s.Catalog[id]
	if card.RomanticCard != "" {
		return s.addRomanticCard(s.Active, card)
	}
	if card.Category == "heroine" && card.HeroineConfig != nil {
		s.encounter(s.Active, card)
	}
	targets := []int{s.Active}
	if card.Target == "all" {
		targets = s.targets(card.Requires)
	} else if card.Target != "self" {
		return errors.New("unknown target")
	}
	if len(card.Choices) == 0 {
		return s.resolve(card, targets)
	}
	s.Pending = &Decision{id, targets}
	s.Phase = "choose"
	s.Log = append(s.Log, card.Title)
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
			if err := s.apply(i, e.Effects); err != nil {
				return err
			}
		}
	}
	return nil
}

func (s *State) endTurn() {
	if income := s.propertyIncome(s.Active); income > 0 {
		s.Players[s.Active].Reputation += income
		s.Log = append(s.Log, fmt.Sprintf("%s earned %d reputation from Property Empire", s.Players[s.Active].Name, income))
	}
	next := (s.Active + 1) % len(s.Players)
	if next == 0 && s.Round == s.Rounds {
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
		return
	}
	if next == 0 {
		s.Round++
	}
	s.Active = next
	s.Phase = "roll"
}

type View struct {
	Version, Actor, Round, Rounds, Active    int
	Roll                                     MovementRoll
	ProjectedPropertyIncome                  int
	ReconciliationPlayer, ReconciliationDebt int
	Phase, Prompt                            string
	Log                                      []string
	Locations                                []Space
	Owners, Winners                          []int
	ClaimableReputation, TotalReputation     []int
	Players                                  []Player
	PlayerChoices                            []PlayerChoice
	Inventory                                map[string]int
	Heroines                                 []HeroineView
	Actions                                  []Action
	FightPreview                             *FightPreview
}

func (s State) View(actor int) View {
	v := View{Version: s.Version, Actor: actor, Round: s.Round, Rounds: s.Rounds, Active: s.Active, Roll: s.Roll, Phase: s.Phase,
		Locations: slices.Clone(s.Locations), Log: slices.Clone(s.Log), Owners: slices.Clone(s.Owners), Winners: slices.Clone(s.Winners),
		Players: slices.Clone(s.Players), PlayerChoices: slices.Clone(s.PlayerChoices), Actions: s.actions(actor)}
	for i := range v.Players {
		v.Players[i].Hearts = maps.Clone(s.Players[i].Hearts)
	}
	v.Roll.Throws = slices.Clone(s.Roll.Throws)
	if actor >= 0 && actor < len(s.Players) {
		v.ProjectedPropertyIncome = s.propertyIncome(actor)
	}
	v.ClaimableReputation = s.claimableReputation()
	v.TotalReputation = make([]int, len(s.Players))
	for i, p := range s.Players {
		v.TotalReputation[i] = p.Reputation + p.NonUsableReputation + v.ClaimableReputation[i]
	}
	if slices.ContainsFunc(v.Actions, func(a Action) bool { return a.ID == "fight" }) {
		pos := s.Players[actor].Position
		preview := s.fightPreview(actor, pos, s.Owners[pos])
		v.FightPreview = &preview
	}
	v.Heroines = s.heroineViews(actor)
	if actor >= 0 && actor < len(s.Inventory) {
		v.Inventory = maps.Clone(s.Inventory[actor])
	}
	if v.Inventory == nil {
		v.Inventory = map[string]int{}
	}
	if s.Reconciliation != nil {
		v.ReconciliationPlayer = s.Reconciliation.Player
		v.ReconciliationDebt = s.PendingDebts[s.Reconciliation.Player]
	}
	if s.Pending != nil {
		v.Prompt = s.Catalog[s.Pending.Card].Title
	}
	return v
}
