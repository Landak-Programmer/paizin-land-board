package engine

import (
	"errors"
	"fmt"
	"maps"
	"reflect"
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
	MiniActive, MajorActive bool
}

// validateHeroineCatalog keeps incomplete content out of the progression path
// while allowing legacy heroine cards without progression configuration.
func validateHeroineCatalog(cards map[string]Event) error {
	configs := map[string]HeroineConfig{}
	var maxHeroineWeight, maxActionWeight uint64
	for _, c := range cards {
		if c.RomanticCard != "" && (c.Category != "action" || (c.RomanticCard != DateInvitation && c.RomanticCard != Confession) || len(c.Effects) != 0 || len(c.Choices) != 0) {
			return errors.New("invalid romantic card")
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
			if c.Category != "heroine" || c.Heroine == "" || strings.Contains(c.Heroine, ":") || h.Name == "" || h.Strength < 0 || h.Intelligence < 0 || h.Heart4ItemCount < 0 || h.Heart5Strength < 0 || h.Heart5Intelligence < 0 || (h.Heart4ItemCount > 0 && h.Heart4Item == "") {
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
			if previous, ok := configs[c.Heroine]; ok && !reflect.DeepEqual(previous, h) {
				return errors.New("conflicting heroine configuration")
			}
			configs[c.Heroine] = h
		}
		if c.Category == "heroine" {
			maxHeroineWeight += weight
		}
		if maxHeroineWeight > 1<<32 || maxActionWeight > 1<<32 {
			return errors.New("total card weight exceeds random draw range")
		}
	}
	return nil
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
		weight += h.HouseModifiers[p.House] + h.ClassModifiers[p.Class] + h.LocationModifiers[s.Locations[p.Position].Kind]
	}
	return weight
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
func (s State) reason(actor int, id string, h HeroineConfig, stage int) string {
	p := s.Players[actor]
	if p.Hearts[id] != stage-1 {
		return fmt.Sprintf("Requires Heart %d", stage-1)
	}
	if stage == 2 && (p.Strength < h.Strength || p.Intelligent < h.Intelligence) {
		return "Stat requirements not met"
	}
	if stage == 4 && h.Heart4ItemCount > 0 && (actor >= len(s.Inventory) || s.Inventory[actor][h.Heart4Item] < h.Heart4ItemCount) {
		return fmt.Sprintf("Requires %d %s", h.Heart4ItemCount, h.Heart4Item)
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
func (s *State) encounter(actor int, c Event) {
	stage := s.Players[actor].Hearts[c.Heroine] + 1
	if stage > 3 || s.reason(actor, c.Heroine, *c.HeroineConfig, stage) != "" {
		return
	}
	if s.Players[actor].Hearts == nil {
		s.Players[actor].Hearts = map[string]int{}
	}
	s.Players[actor].Hearts[c.Heroine] = stage
	s.rewardHeart(actor, stage, c.HeroineConfig.Name)
}

func (s *State) rewardHeart(actor, stage int, name string) {
	award := 100
	if stage == 5 {
		award = 1100
	}
	s.Players[actor].NonUsableReputation += award
	s.Log = append(s.Log, fmt.Sprintf("%s reached Heart %d with %s and gained %d non-usable reputation", s.Players[actor].Name, stage, name, award))
}
func (s State) hasItem(actor int, item string) bool {
	return actor < len(s.Inventory) && s.Inventory[actor][item] > 0
}
func (s State) cardEligible(actor int, c Event) bool {
	if c.RomanticCard == "" {
		return true
	}
	if s.hasItem(actor, c.RomanticCard) {
		return false
	}
	configs := s.configs()
	for id, heart := range s.Players[actor].Hearts {
		if _, ok := configs[id]; !ok {
			continue
		}
		if c.RomanticCard == DateInvitation && heart == 3 && s.partner(id) < 0 && !s.committed(actor) {
			return true
		}
		if c.RomanticCard == Confession && heart == 4 && s.partner(id) == actor {
			return true
		}
	}
	return false
}
func (s *State) addRomanticCard(actor int, c Event) error {
	if !s.cardEligible(actor, c) {
		return ErrInvalid
	}
	if s.Inventory == nil {
		s.Inventory = make([]map[string]int, len(s.Players))
	}
	if s.Inventory[actor] == nil {
		s.Inventory[actor] = map[string]int{}
	}
	s.Inventory[actor][c.RomanticCard] = 1
	s.Log = append(s.Log, c.Title)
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
	if stage == 4 && h.Heart4ItemCount > 0 {
		s.Inventory[actor][h.Heart4Item] -= h.Heart4ItemCount
		if s.Inventory[actor][h.Heart4Item] == 0 {
			delete(s.Inventory[actor], h.Heart4Item)
		}
	}
	s.Players[actor].Hearts[parts[2]] = stage
	s.rewardHeart(actor, stage, h.Name)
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
		result = append(result, v)
	}
	return result
}
