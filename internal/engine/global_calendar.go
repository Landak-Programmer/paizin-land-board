package engine

import (
	"fmt"
	"maps"
	"slices"
)

func (s State) globalGroupName(category, id string) string {
	for _, choice := range s.PlayerChoices {
		if choice.Category == category && choice.ID == id {
			return choice.Name
		}
	}
	return id
}

func (s *State) globalGroupTargets(target string) []int {
	house := target == "random-house" || target == "strongest-house"
	performance := target == "strongest-house" || target == "smartest-class"
	groups := map[string][]int{}
	for i, p := range s.Players {
		key := p.Class
		if house {
			key = p.House
		}
		if key != "" {
			groups[key] = append(groups[key], i)
		}
	}
	keys := slices.Sorted(maps.Keys(groups))
	if len(keys) == 0 {
		return nil
	}
	if performance {
		var bestSum, bestCount int
		var leaders []string
		for _, key := range keys {
			sum := 0
			for _, i := range groups[key] {
				if house {
					sum += s.Players[i].Strength
				} else {
					sum += s.Players[i].Intelligent
				}
			}
			count := len(groups[key])
			if len(leaders) == 0 || sum*bestCount > bestSum*count {
				leaders, bestSum, bestCount = []string{key}, sum, count
			} else if sum*bestCount == bestSum*count {
				leaders = append(leaders, key)
			}
		}
		keys = leaders
	}
	return groups[keys[s.draw(len(keys))]]
}

// validateGlobalCalendar ensures that every random slot can be filled even
// when all earlier slots in the same interval have drawn distinct cards.
func validateGlobalCalendar(cards map[string]Event, required bool) error {
	orders := map[int]bool{}
	intervals := [][2]int{{2, 3}, {5, 6}, {8, 9}, {11, 12}, {14, 15}, {17, 20}, {22, 23}}
	counts := map[[2]int]int{}
	weights := map[[2]int]uint64{}
	configured := false
	for id, card := range cards {
		if card.Category != "global" {
			continue
		}
		configured = true
		if card.Requires != (Requirement{}) || len(card.Choices) != 0 {
			return fmt.Errorf("global card %s has draw requirements or choices", id)
		}
		if card.Target == "board" {
			for _, effect := range card.Effects {
				instant := false
				switch effect.Type {
				case "global-spot-check", "global-transfer-clockwise", "global-transfer-anticlockwise", "global-shuffle-positions", "global-one-die", "global-sports-camp", "global-flood", "global-final-exam":
					instant = true
				case "visit-payment-multiplier":
					if effect.Amount != 2 {
						return fmt.Errorf("invalid payment multiplier on %s", id)
					}
				case "conquest-discount":
					if effect.Amount != 30 && effect.Amount != 50 {
						return fmt.Errorf("invalid conquest discount on %s", id)
					}
				case "attack-power":
					if effect.Amount != 5 {
						return fmt.Errorf("invalid attack bonus on %s", id)
					}
				case "takeover-protection", "reverse-movement", "romance-location-exemption":
				default:
					return fmt.Errorf("unsupported board effect %s", effect.Type)
				}
				last := card.GlobalOrder
				if card.GlobalType == "random" {
					last = card.MaxGlobalOrder
				}
				if !instant && (effect.ExpiresAtGlobal <= last || effect.ExpiresAtGlobal > 25) {
					return fmt.Errorf("invalid expiration on %s", id)
				}
			}
		}
		switch card.GlobalType {
		case "scheduled":
			if card.GlobalOrder < 1 || card.GlobalOrder > 25 || orders[card.GlobalOrder] {
				return fmt.Errorf("invalid scheduled global card %s", id)
			}
			orders[card.GlobalOrder] = true
			if card.GlobalOrder == 25 && id != "global-habis-sekolah" {
				return fmt.Errorf("invalid terminal global card %s", id)
			}
		case "random":
			interval := [2]int{card.MinGlobalOrder, card.MaxGlobalOrder}
			valid := false
			for _, candidate := range intervals {
				if interval == candidate {
					valid = true
					break
				}
			}
			if !valid || card.DrawWeight < 0 || uint64(card.DrawWeight) > 1<<32 {
				return fmt.Errorf("invalid random global card %s", id)
			}
			counts[interval]++
			weights[interval] += uint64(max(1, card.DrawWeight))
			if weights[interval] > 1<<32 {
				return fmt.Errorf("global weights exceed random draw range")
			}
		default:
			return fmt.Errorf("invalid global type on %s", id)
		}
	}
	if !configured && !required {
		return nil
	}
	for _, n := range []int{1, 4, 7, 10, 13, 15, 16, 19, 21, 24, 25} {
		if !orders[n] {
			return fmt.Errorf("missing scheduled global event %d", n)
		}
	}
	if len(orders) != 11 {
		return fmt.Errorf("unexpected scheduled global event")
	}
	for _, interval := range intervals {
		slots := 0
		for n := interval[0]; n <= interval[1]; n++ {
			if !orders[n] {
				slots++
			}
		}
		if counts[interval] < slots {
			return fmt.Errorf("insufficient random global events for %d–%d", interval[0], interval[1])
		}
	}
	return nil
}

func (s State) hasGlobalEffect(kind string) bool {
	for _, effect := range s.GlobalEffects {
		if effect.Type == kind {
			return true
		}
	}
	return false
}

func (s *State) resolveGlobalBoard(effects []Effect) error {
	for _, effect := range effects {
		switch effect.Type {
		case "global-sports-camp":
			winners := s.globalGroupTargets("random-house")
			if len(winners) > 0 {
				s.Log = append(s.Log, "Winning house: "+s.globalGroupName("house", s.Players[winners[0]].House))
			}
			for i := range s.Players {
				amount := 1
				if slices.Contains(winners, i) {
					amount++
				}
				if err := s.applyGlobal(i, []Effect{{Type: "strength", Amount: amount}}); err != nil {
					return err
				}
			}
		case "global-one-die":
			s.PendingSingleDie = make([]bool, len(s.Players))
			for i := range s.PendingSingleDie {
				s.PendingSingleDie[i] = true
			}
		case "global-flood":
			var locations []int
			for i, location := range s.Locations {
				if location.Kind != "special" {
					locations = append(locations, i)
				}
			}
			if len(locations) < 3 {
				return fmt.Errorf("flood requires three conquerable locations")
			}
			for i := 0; i < 3; i++ {
				index := s.draw(len(locations))
				pos := locations[index]
				locations = slices.Delete(locations, index, index+1)
				s.GlobalEffects = append(s.GlobalEffects, Effect{Type: "payment-suspension", Item: s.Locations[pos].ID, ExpiresAtGlobal: 21})
				s.Log = append(s.Log, "Payments suspended at "+s.Locations[pos].Name)
			}
		case "global-final-exam":
			winners := s.globalGroupTargets("smartest-class")
			if len(winners) > 0 {
				s.Log = append(s.Log, "Winning class: "+s.globalGroupName("class", s.Players[winners[0]].Class))
			}
			for i := range s.Players {
				if err := s.applyGlobal(i, []Effect{{Type: "global-exam-final"}, {Type: "global-romantic-card", Item: DateInvitation}, {Type: "global-romantic-card", Item: Confession}}); err != nil {
					return err
				}
			}
			for _, i := range winners {
				if err := s.applyGlobal(i, []Effect{{Type: "reputation", Amount: 150}, {Type: "inventory", Item: "action-kad-kebal", Amount: 1}}); err != nil {
					return err
				}
			}
			s.GlobalEffects = append(s.GlobalEffects, Effect{Type: "romance-location-exemption", ExpiresAtGlobal: 25})
		case "global-spot-check", "global-transfer-clockwise", "global-transfer-anticlockwise":
			selected := make([]string, len(s.Players))
			for i := range s.Players {
				if i >= len(s.Inventory) {
					continue
				}
				var ids []string
				total := 0
				for id, count := range s.Inventory[i] {
					if count > 0 && s.Catalog[id].ActionMode == "usable" && SupportedBasicCard(id, "usable") {
						ids = append(ids, id)
						total += count
					}
				}
				slices.Sort(ids)
				if total == 0 {
					continue
				}
				roll := s.draw(total)
				for _, id := range ids {
					roll -= s.Inventory[i][id]
					if roll < 0 {
						selected[i] = id
						break
					}
				}
			}
			for i, id := range selected {
				if id != "" {
					if err := s.apply(i, []Effect{{Type: "inventory", Item: id, Amount: -1}}); err != nil {
						return err
					}
					verb := "Gave away "
					if effect.Type == "global-spot-check" {
						verb = "Lost "
						s.Log = append(s.Log, s.Players[i].Name+" lost an Action card")
					}
					s.GlobalPrivateResults[i] = verb + s.Catalog[id].Title
				}
			}
			if effect.Type != "global-spot-check" {
				for i, id := range selected {
					if id == "" {
						continue
					}
					delta := 1
					if effect.Type == "global-transfer-anticlockwise" {
						delta = -1
					}
					recipient := (i + delta + len(selected)) % len(selected)
					if err := s.apply(recipient, []Effect{{Type: "inventory", Item: id, Amount: 1}}); err != nil {
						return err
					}
					s.passes = append(s.passes, CardPass{From: i, To: recipient})
					s.GlobalPrivateResults[recipient] += " Received " + s.Catalog[id].Title
					s.Log = append(s.Log, fmt.Sprintf("%s passed an Action card to %s", s.Players[i].Name, s.Players[recipient].Name))
				}
			}
		case "global-shuffle-positions":
			var permutations [][4]int
			for a := 0; a < 4; a++ {
				for b := 0; b < 4; b++ {
					for c := 0; c < 4; c++ {
						for d := 0; d < 4; d++ {
							if a != 0 && b != 1 && c != 2 && d != 3 && a != b && a != c && a != d && b != c && b != d && c != d {
								permutations = append(permutations, [4]int{a, b, c, d})
							}
						}
					}
				}
			}
			if len(s.Players) != 4 {
				return fmt.Errorf("position shuffle requires four players")
			}
			var positions [4]int
			for i := range positions {
				positions[i] = s.Players[i].Position
			}
			permutation := permutations[s.draw(len(permutations))]
			for i := range positions {
				s.Players[i].Position = positions[permutation[i]]
			}
			s.LandingPosition = -1
		default:
			s.GlobalEffects = append(s.GlobalEffects, effect)
		}
	}
	return nil
}
