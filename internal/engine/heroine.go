package engine

import (
	"cmp"
	"errors"
	"fmt"
	"maps"
	"slices"
	"strings"
)

const DateInvitation = "date-invitation"
const Confession = "confession"

type HeroineView struct {
	ID                      string
	Config                  HeroineConfig
	Hearts                  []int
	Partner                 int
	NextReason              string
	DateReason              string
	ConfessionReason        string
	Heart5ItemCount         int
	MiniActive, MajorActive bool
}

// Only Meet cards carry the heroine's configuration and selection weight.
func validateHeroineCatalog(cards map[string]Event, shipped bool) error {
	roles := map[string]map[string]bool{}
	romance := map[string]bool{}
	var maxHeroineWeight, maxActionWeight uint64
	for id, c := range cards {
		if c.Category == "heroine" && c.HeroineMode == "" {
			return fmt.Errorf("missing heroine mode on %s", id)
		}
		if c.HeroineMode != "" && (id == "" || c.Title == "" || c.Category != "heroine" || c.Target != "self" || c.ActionMode != "" || c.Requires.Reputation != 0) {
			return fmt.Errorf("invalid heroine card %s", id)
		}
		if c.RomanticCard != "" || c.HeroineMode == "romantic" {
			if c.HeroineMode != "romantic" || id != c.RomanticCard || (c.RomanticCard != DateInvitation && c.RomanticCard != Confession) || romance[c.RomanticCard] || c.Heroine != "" || c.HeroineConfig != nil || len(c.Effects)+len(c.Choices) != 0 {
				return fmt.Errorf("invalid or duplicate romantic card %s", id)
			}
			romance[c.RomanticCard] = true
		} else if c.HeroineMode != "" {
			if c.Heroine == "" || (c.HeroineMode == "meet") != (c.HeroineConfig != nil) {
				return fmt.Errorf("invalid heroine configuration on %s", id)
			}
			switch c.HeroineMode {
			case "meet", "ordinary", "special":
				if len(c.Choices) != 2 || len(c.Effects) != 0 || (c.Choices[0].Requires.Reputation > 0 && c.Choices[1].Requires.Reputation > 0) {
					return fmt.Errorf("invalid encounter choices on %s", id)
				}
			case "item":
				if len(c.Effects) == 0 || len(c.Choices) != 0 {
					return fmt.Errorf("invalid item encounter %s", id)
				}
			default:
				return fmt.Errorf("unknown heroine mode on %s", id)
			}
			if !validHeroineItems(c.Effects) {
				return fmt.Errorf("invalid item reward on %s", id)
			}
			for _, option := range c.Choices {
				if len(option.Effects) == 0 || !validHeroineItems(option.Effects) {
					return fmt.Errorf("invalid encounter reward on %s", id)
				}
			}
			if roles[c.Heroine] == nil {
				roles[c.Heroine] = map[string]bool{}
			}
			if roles[c.Heroine][c.HeroineMode] {
				return fmt.Errorf("duplicate %s for %s", c.HeroineMode, c.Heroine)
			}
			roles[c.Heroine][c.HeroineMode] = true
		}
		if c.DrawWeight < 0 || uint64(c.DrawWeight) > 1<<32 {
			return errors.New("invalid card weight")
		}
		weight := uint64(max(1, c.DrawWeight))
		if c.Category == "action" {
			maxActionWeight += weight
		}
		if c.HeroineConfig != nil {
			h := *c.HeroineConfig
			if c.HeroineMode != "meet" || c.Heroine == "" || strings.Contains(c.Heroine, ":") || h.Name == "" || h.Strength < 0 || h.Intelligence < 0 || h.Heart4ItemCount < 0 || h.Heart5Strength < 0 || h.Heart5Intelligence < 0 || (h.Heart4ItemCount > 0 && h.Heart4Item == "") {
				return errors.New("invalid heroine configuration")
			}
			for _, modifiers := range []map[string]int{h.HouseModifiers, h.ClassModifiers, h.LocationModifiers} {
				largest := 0
				for key, v := range modifiers {
					if key == "" || v < 0 || uint64(v) > 1<<32 {
						return errors.New("invalid heroine modifier")
					}
					largest = max(largest, v)
				}
				weight += uint64(largest)
			}
			weight += 10 // Compatible Heart 2 location.
		}
		if c.HeroineMode == "meet" {
			maxHeroineWeight += weight
		}
		if maxHeroineWeight > 1<<32 || maxActionWeight > 1<<32 {
			return errors.New("total card weight exceeds random draw range")
		}
	}
	if shipped {
		for _, id := range []string{"yaz", "alyaa", "roze", "honey"} {
			if roles[id] == nil {
				return fmt.Errorf("missing heroine encounters for %s", id)
			}
		}
	}
	if len(roles)+len(romance) > 0 {
		if len(romance) != 2 || len(roles) == 0 {
			return errors.New("incomplete heroine or romantic deck")
		}
		for heroine, modes := range roles {
			if len(modes) != 4 {
				return fmt.Errorf("incomplete encounters for %s", heroine)
			}
		}
	}
	return nil
}

func validHeroineItems(effects []Effect) bool {
	granted := false
	for _, e := range effects {
		if e.Type != "inventory" {
			continue
		}
		if granted || e.Amount != 1 || e.Item == "" || e.Item == DateInvitation || e.Item == Confession {
			return false
		}
		granted = true
	}
	return true
}

func (s State) configs() map[string]HeroineConfig {
	result := map[string]HeroineConfig{}
	for _, c := range s.Catalog {
		if c.Category == "heroine" && c.HeroineConfig != nil {
			result[c.Heroine] = *c.HeroineConfig
		}
	}
	return result
}
func (s State) heroineWeight(actor int, c Event) int {
	weight := max(1, c.DrawWeight)
	if c.HeroineConfig != nil {
		p := s.Players[actor]
		h := c.HeroineConfig
		if p.Hearts[c.Heroine] == 2 && s.reason(actor, c.Heroine, *h, 3) == "" {
			weight += 10
		}
		weight += h.HouseModifiers[p.House] + h.ClassModifiers[p.Class] + h.LocationModifiers[s.Locations[p.Position].Kind]
	}
	if s.Players[actor].Ability == "one-and-only" && s.Players[actor].PreferredHeroine == c.Heroine {
		weight *= 3
	}
	return weight
}

// Sort by heroine, independent of encounter IDs and catalog iteration order.
func (s *State) drawHeroine(ids []string) string {
	slices.SortFunc(ids, func(a, b string) int {
		return cmp.Or(cmp.Compare(s.Catalog[a].Heroine, s.Catalog[b].Heroine), cmp.Compare(a, b))
	})
	total := 0
	for _, id := range ids {
		total += s.heroineWeight(s.Active, s.Catalog[id])
	}
	roll := s.draw(total)
	for _, id := range ids {
		c := s.Catalog[id]
		roll -= s.heroineWeight(s.Active, c)
		if roll >= 0 {
			continue
		}
		return s.drawEncounter(id, c)
	}
	panic("empty heroine draw")
}

func (s *State) drawEncounter(meet string, c Event) string {
	a := s.Active
	heart := s.Players[a].Hearts[c.Heroine]
	if heart == 2 && s.reason(a, c.Heroine, *c.HeroineConfig, 3) == "" {
		return meet
	}
	// Fixed order keeps the seeded roll independent of map iteration.
	ids := [5]string{meet}
	for id, card := range s.Catalog {
		if card.HeroineMode == "romantic" {
			if s.romanceEligibleFor(a, c.Heroine, card.RomanticCard) {
				ids[4] = id
			}
			continue
		}
		if card.Heroine != c.Heroine {
			continue
		}
		switch card.HeroineMode {
		case "ordinary":
			ids[1] = id
		case "item":
			ids[2] = id
		case "special":
			ids[3] = id
		}
	}
	weights := encounterWeights(heart, ids[4] != "")
	total := 0
	for _, w := range weights {
		total += w
	}
	roll := s.draw(total)
	for i, w := range weights {
		roll -= w
		if roll < 0 {
			return ids[i]
		}
	}
	panic("empty encounter draw")
}

func encounterWeights(heart int, romantic bool) [5]int {
	switch heart {
	case 3, 4:
		if romantic {
			return [5]int{10, 6, 6, 6, 42}
		}
		return [5]int{10, 6, 6, 6, 0}
	case 5:
		return [5]int{25, 25, 25, 25, 0}
	default:
		return [5]int{70, 10, 10, 10, 0}
	}
}

func (s State) partner(id string) int {
	for i, p := range s.Players {
		if p.Hearts[id] >= 4 {
			return i
		}
	}
	return -1
}
func (s State) committed(actor int) bool {
	for _, hearts := range s.Players[actor].Hearts {
		if hearts >= 4 {
			return true
		}
	}
	return false
}

func (p Player) romanceCost(id string, h HeroineConfig, stage int) int {
	if h.Heart4Item == "" || stage < 4 {
		return 0
	}
	cost := h.Heart4ItemCount
	if stage == 5 {
		cost = 3
	}
	if p.Ability == "one-and-only" && p.PreferredHeroine == id {
		return max(0, cost-1)
	}
	return cost
}

func (s State) reason(actor int, id string, h HeroineConfig, stage int) string {
	p := s.Players[actor]
	if stage >= 4 && (p.Ability == "social-butterfly" || (p.Ability == "one-and-only" && p.PreferredHeroine != id)) {
		return "Ability prevents this romance"
	}
	if p.Ability == "one-and-only" && p.PreferredHeroine == id {
		if h.Strength > 0 {
			h.Strength = max(0, h.Strength-3)
		}
		if h.Intelligence > 0 {
			h.Intelligence = max(0, h.Intelligence-3)
		}
		if h.Heart5Strength > 0 {
			h.Heart5Strength = max(0, h.Heart5Strength-3)
		}
		if h.Heart5Intelligence > 0 {
			h.Heart5Intelligence = max(0, h.Heart5Intelligence-3)
		}
	}
	if p.Hearts[id] != stage-1 {
		return fmt.Sprintf("Requires Heart %d", stage-1)
	}
	if stage == 2 && (p.Strength < h.Strength || p.Intelligent < h.Intelligence) {
		return "Stat requirements not met"
	}
	if cost := p.romanceCost(id, h, stage); cost > 0 && (actor >= len(s.Inventory) || s.Inventory[actor][h.Heart4Item] < cost) {
		return fmt.Sprintf("Requires %d %s", cost, h.Heart4Item)
	}
	if stage == 5 && (p.Strength < h.Heart5Strength || p.Intelligent < h.Heart5Intelligence) {
		return "Stat requirements not met"
	}
	var locations []string
	switch stage {
	case 3:
		locations = h.Heart3Locations
	case 4:
		locations = h.Heart4Locations
	case 5:
		locations = h.Heart5Locations
	}
	if stage >= 4 {
		partner := s.partner(id)
		if stage == 4 && partner >= 0 {
			return "Heroine is already committed"
		}
		if stage == 4 && s.committed(actor) {
			return "You already have a romantic partner"
		}
		if stage == 5 && partner != actor {
			return "Only the romantic partner can confess"
		}
	}
	if stage >= 3 && !(stage >= 4 && s.hasGlobalEffect("romance-location-exemption")) && !slices.Contains(locations, s.Locations[p.Position].Kind) && !slices.Contains(locations, s.Locations[p.Position].ID) {
		return "Incompatible location type"
	}
	return ""
}
func (s *State) encounter(actor int, c Event) bool {
	stage := s.Players[actor].Hearts[c.Heroine] + 1
	if stage > 3 || s.reason(actor, c.Heroine, *c.HeroineConfig, stage) != "" {
		return false
	}
	if s.Players[actor].Hearts == nil {
		s.Players[actor].Hearts = map[string]int{}
	}
	s.Players[actor].Hearts[c.Heroine] = stage
	s.rewardHeart(actor, stage, c.HeroineConfig.Name)
	return true
}

func (s *State) rewardHeart(actor, stage int, name string) {
	award := 100
	if stage == 5 {
		award = 600
		p := s.Players[actor]
		if p.Ability == "one-and-only" && s.configs()[p.PreferredHeroine].Name == name {
			award = 900
		}
	}
	s.Players[actor].NonUsableReputation += award
	s.Log = append(s.Log, fmt.Sprintf("%s reached Heart %d with %s and gained %d non-usable reputation", s.Players[actor].Name, stage, name, award))
}
func (s State) hasItem(actor int, item string) bool {
	return actor < len(s.Inventory) && s.Inventory[actor][item] > 0
}

// Deck draws check the selected heroine. Global awards can use any eligible friendship.
func (s State) romanceEligibleFor(actor int, id, item string) bool {
	if s.Players[actor].Ability == "social-butterfly" || (s.Players[actor].Ability == "one-and-only" && s.Players[actor].PreferredHeroine != id) {
		return false
	}
	if s.hasItem(actor, item) {
		return false
	}
	heart := s.Players[actor].Hearts[id]
	switch item {
	case DateInvitation:
		return heart == 3 && s.partner(id) < 0 && !s.committed(actor)
	case Confession:
		return heart == 4 && s.partner(id) == actor
	}
	return false
}

func (s State) canReceiveRomance(actor int, item string) bool {
	for id := range s.configs() {
		if s.romanceEligibleFor(actor, id, item) {
			return true
		}
	}
	return false
}
func (s *State) addRomanticCard(actor int, item string) error {
	if !s.canReceiveRomance(actor, item) {
		return ErrInvalid
	}
	if s.Inventory == nil {
		s.Inventory = make([]map[string]int, len(s.Players))
	}
	if s.Inventory[actor] == nil {
		s.Inventory[actor] = map[string]int{}
	}
	s.Inventory[actor][item] = 1
	s.Log = append(s.Log, s.Players[actor].Name+" received a romantic card")
	return nil
}
func (s State) romanticActions(actor int) []Action {
	configs := s.configs()
	ids := slices.Sorted(maps.Keys(configs))
	var result []Action
	for _, id := range ids {
		h := configs[id]
		for _, card := range []struct {
			item  string
			stage int
			label string
		}{{DateInvitation, 4, "Invite on a date"}, {Confession, 5, "Confess"}} {
			if s.hasItem(actor, card.item) && s.reason(actor, id, h, card.stage) == "" {
				result = append(result, Action{"romance:" + card.item + ":" + id, card.label + ": " + h.Name})
			}
		}
	}
	return result
}
func (s *State) activateRomance(actor int, command string) error {
	parts := strings.SplitN(command, ":", 3)
	if len(parts) != 3 {
		return ErrInvalid
	}
	h, ok := s.configs()[parts[2]]
	stage := 4
	if parts[1] == Confession {
		stage = 5
	} else if parts[1] != DateInvitation {
		return ErrInvalid
	}
	if !ok || !s.hasItem(actor, parts[1]) || s.reason(actor, parts[2], h, stage) != "" {
		return ErrInvalid
	}
	delete(s.Inventory[actor], parts[1])
	if cost := s.Players[actor].romanceCost(parts[2], h, stage); cost > 0 {
		s.Inventory[actor][h.Heart4Item] -= cost
		if s.Inventory[actor][h.Heart4Item] == 0 {
			delete(s.Inventory[actor], h.Heart4Item)
		}
	}
	s.Players[actor].Hearts[parts[2]] = stage
	before := s.Players[actor].NonUsableReputation
	s.rewardHeart(actor, stage, h.Name)
	s.EncounterResult = &EncounterResult{Player: actor, Position: s.Players[actor].Position, Heroine: parts[2],
		Mode: "romantic", Amount: s.Players[actor].NonUsableReputation - before}
	return nil
}
func (s State) heroineViews(actor int) []HeroineView {
	if actor < 0 || actor >= len(s.Players) {
		return nil
	}
	configs := s.configs()
	ids := slices.Sorted(maps.Keys(configs))
	result := make([]HeroineView, 0, len(ids))
	for _, id := range ids {
		h := configs[id]
		switch id {
		case "yaz":
			h.MiniBuff, h.MajorBuff = YazMini, YazMajor
		case "alyaa":
			h.MiniBuff, h.MajorBuff = AlyaaMini, AlyaaMajor
		case "roze":
			h.MiniBuff, h.MajorBuff = RozeMini, RozeMajor
		case "honey":
			h.MiniBuff, h.MajorBuff = HoneyMini, HoneyMajor
		}
		h.HouseModifiers = maps.Clone(h.HouseModifiers)
		h.ClassModifiers = maps.Clone(h.ClassModifiers)
		h.LocationModifiers = maps.Clone(h.LocationModifiers)
		h.Heart3Locations = append([]string{}, h.Heart3Locations...)
		h.Heart4Locations = append([]string{}, h.Heart4Locations...)
		h.Heart5Locations = append([]string{}, h.Heart5Locations...)
		heart := s.Players[actor].Hearts[id]
		v := HeroineView{ID: id, Config: h, Partner: s.partner(id), MiniActive: heart >= 3, MajorActive: heart >= 5}
		for _, p := range s.Players {
			v.Hearts = append(v.Hearts, p.Hearts[id])
		}
		if heart < 3 {
			v.NextReason = s.reason(actor, id, h, heart+1)
		}
		v.DateReason = s.reason(actor, id, h, 4)
		v.ConfessionReason = s.reason(actor, id, h, 5)
		if v.DateReason == "" && !s.hasItem(actor, DateInvitation) {
			v.DateReason = "Requires Date Invitation"
		}
		if v.ConfessionReason == "" && !s.hasItem(actor, Confession) {
			v.ConfessionReason = "Requires Confession"
		}
		if s.Players[actor].Ability == "one-and-only" && s.Players[actor].PreferredHeroine == id {
			if v.Config.Strength > 0 {
				v.Config.Strength = max(0, v.Config.Strength-3)
			}
			if v.Config.Intelligence > 0 {
				v.Config.Intelligence = max(0, v.Config.Intelligence-3)
			}
			if v.Config.Heart5Strength > 0 {
				v.Config.Heart5Strength = max(0, v.Config.Heart5Strength-3)
			}
			if v.Config.Heart5Intelligence > 0 {
				v.Config.Heart5Intelligence = max(0, v.Config.Heart5Intelligence-3)
			}
		}
		v.Config.Heart4ItemCount = s.Players[actor].romanceCost(id, h, 4)
		v.Heart5ItemCount = s.Players[actor].romanceCost(id, h, 5)
		result = append(result, v)
	}
	return result
}
