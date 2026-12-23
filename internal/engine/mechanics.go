package engine

import (
	"errors"
	"fmt"
	"maps"
	"slices"
	"sort"
)

// Mulberry32 uses one serializable cursor.
func (s *State) draw(n int) int {
	s.Seed += 0x6D2B79F5
	x := s.Seed
	x = (x ^ (x >> 15)) * (x | 1)
	x ^= x + (x^(x>>7))*(x|61)
	return int(uint64(x^(x>>14)) * uint64(n) >> 32)
}

func (p Player) eligible(q Requirement) bool {
	return q.Reputation <= 0 || p.Reputation >= q.Reputation
}

func (p Player) canDraw(card Event) bool {
	return p.eligible(card.Requires) && (len(card.Choices) == 0 || slices.ContainsFunc(card.Choices, func(c Choice) bool { return p.eligible(c.Requires) }))
}

func reputationChange(reputation int, effect Effect) int {
	amount := min(max(0, reputation)/5, effect.Cap)
	if effect.Amount < 0 {
		return -amount
	}
	return amount
}

func (s *State) apply(i int, effects []Effect) error {
	p := &s.Players[i]
	log := func(format string, args ...any) { s.Log = append(s.Log, p.Name+" "+fmt.Sprintf(format, args...)) }
	for _, e := range effects {
		switch e.Type {
		case "reputation":
			p.Reputation += e.Amount
			log("%+d reputation", e.Amount)
		case "reputation-percent":
			if e.Amount != 20 && e.Amount != -20 || e.Cap <= 0 {
				return errors.New("invalid reputation percentage")
			}
			amount := reputationChange(p.Reputation, e)
			p.Reputation += amount
			log("%+d reputation", amount)
		case "strength":
			p.Strength += e.Amount
			log("%+d Strength", e.Amount)
		case "intelligence":
			p.Intelligent += e.Amount
			log("%+d Intelligence", e.Amount)
		case "inventory":
			if e.Item == "" || e.Amount == 0 {
				return errors.New("invalid inventory effect")
			}
			if s.Inventory == nil {
				s.Inventory = make([]map[string]int, len(s.Players))
			}
			if s.Inventory[i] == nil {
				s.Inventory[i] = make(map[string]int)
			}
			count := s.Inventory[i][e.Item]
			if e.Amount < 0 && e.Amount <= -count {
				delete(s.Inventory[i], e.Item)
			} else if e.Amount > 0 && count > int(^uint(0)>>1)-e.Amount {
				return errors.New("inventory count overflow")
			} else {
				s.Inventory[i][e.Item] = count + e.Amount
			}
		case "global-random-card":
			var candidates []string
			for id, card := range s.Catalog {
				if card.Category == "action" && card.ActionMode == e.Item && SupportedBasicCard(id, e.Item) {
					candidates = append(candidates, id)
				}
			}
			sort.Strings(candidates)
			if len(candidates) == 0 {
				return fmt.Errorf("no %s action cards", e.Item)
			}
			for n := 0; n < e.Amount; n++ {
				id := s.weightedCard(candidates)
				if err := s.apply(i, []Effect{{Type: "inventory", Item: id, Amount: 1}}); err != nil {
					return err
				}
				if i < len(s.GlobalPrivateResults) {
					s.GlobalPrivateResults[i] += " Received " + s.Catalog[id].Title
				}
				if e.Item == "passive" {
					log("received %s", s.Catalog[id].Title)
				} else {
					log("received an Action card")
				}
			}
		case "global-relocate":
			var destinations []int
			for n, location := range s.Locations {
				if location.ID == e.Item || (e.Item == "academic" && location.Kind == "academic") {
					destinations = append(destinations, n)
				}
			}
			if len(destinations) == 0 {
				return fmt.Errorf("missing destination %s", e.Item)
			}
			p.Position = destinations[s.draw(len(destinations))]
			if i == s.Active {
				s.LandingPosition = -1
			}
			log("moved to %s", s.Locations[p.Position].Name)
		case "global-random-stat":
			stat := "strength"
			if s.draw(2) == 1 {
				stat = "intelligence"
			}
			if err := s.apply(i, []Effect{{Type: stat, Amount: e.Amount}}); err != nil {
				return err
			}
		case "global-friendship":
			configs := s.configs()
			var ids []string
			for id, config := range configs {
				stage := p.Hearts[id] + 1
				if stage <= 3 && s.reason(i, id, config, stage) == "" {
					ids = append(ids, id)
				}
			}
			sort.Strings(ids)
			if len(ids) > 0 {
				id := ids[s.draw(len(ids))]
				config := configs[id]
				if s.encounter(i, Event{Heroine: id, HeroineConfig: &config}) {
					s.reactions = append(s.reactions, GlobalReaction{Player: i, Heroine: id, Hearts: p.Hearts[id], Kind: "friendship"})
				}
			}
		case "global-farewell":
			awards := [...]int{0, 10, 25, 50, 75, 100}
			total := 0
			for _, hearts := range p.Hearts {
				if hearts > 0 && hearts < len(awards) {
					total += awards[hearts]
				}
			}
			for _, id := range slices.Sorted(maps.Keys(s.configs())) {
				hearts := p.Hearts[id]
				if hearts >= 0 && hearts < len(awards) {
					s.reactions = append(s.reactions, GlobalReaction{Player: i, Heroine: id, Hearts: hearts, Kind: "farewell", Amount: awards[hearts]})
				}
			}
			p.NonUsableReputation += total
			log("gained %d non-usable reputation from farewell", total)
		case "global-romantic-card":
			if s.canReceiveRomance(i, e.Item) {
				if err := s.apply(i, []Effect{{Type: "inventory", Item: e.Item, Amount: 1}}); err != nil {
					return err
				}
				if i < len(s.GlobalPrivateResults) {
					s.GlobalPrivateResults[i] += " Received " + e.Item
				}
			}
		case "global-book-reward":
			if i < len(s.Inventory) {
				amount := min(e.Cap, e.Amount*s.Inventory[i]["buku-nota"])
				p.Reputation += amount
				log("gained %d reputation", amount)
			}
		case "global-property-reward":
			count := 0
			for _, owner := range s.Owners {
				if owner == i {
					count++
				}
			}
			amount := min(e.Cap, e.Amount*count)
			p.Reputation += amount
			log("gained %d reputation", amount)
		case "global-study-group":
			count := 0
			for other, player := range s.Players {
				if other != i && player.Class == p.Class {
					count++
				}
			}
			amount := min(2, count)
			p.Intelligent += amount
			log("gained %d Intelligence", amount)
		case "global-exam-mid":
			switch {
			case p.Intelligent >= 18:
				p.Reputation += 200
				log("gained 200 reputation and received an Action card")
				if err := s.apply(i, []Effect{{Type: "inventory", Item: "action-nota-bocor", Amount: 1}}); err != nil {
					return err
				}
				if i < len(s.GlobalPrivateResults) {
					s.GlobalPrivateResults[i] += " Received Nota Bocor"
				}
			case p.Intelligent >= 15:
				p.Reputation += 100
				log("gained 100 reputation")
			default:
				if err := s.apply(i, []Effect{{Type: "inventory", Item: "buku-nota", Amount: 1}}); err != nil {
					return err
				}
				log("received one Buku Nota")
			}
		case "global-exam-final":
			if p.Intelligent >= 20 {
				p.Reputation += 250
				log("gained 250 reputation")
			} else if p.Intelligent >= 15 {
				p.Reputation += 100
				log("gained 100 reputation")
			}
		case "global-raffle":
			switch s.draw(3) {
			case 0:
				if err := s.apply(i, []Effect{{Type: "global-random-card", Item: "passive", Amount: 1}}); err != nil {
					return err
				}
			case 1:
				if err := s.apply(i, []Effect{{Type: "global-random-card", Item: "usable", Amount: 2}}); err != nil {
					return err
				}
			case 2:
				p.Reputation += 200
				log("gained 200 reputation")
			}
		case "global-relationship-items":
			configs := s.configs()
			ids := make([]string, 0, len(configs))
			for id := range configs {
				ids = append(ids, id)
			}
			sort.Strings(ids)
			for _, id := range ids {
				if p.Hearts[id] >= 3 && configs[id].Heart4Item != "" {
					if err := s.apply(i, []Effect{{Type: "inventory", Item: configs[id].Heart4Item, Amount: 1}}); err != nil {
						return err
					}
					s.reactions = append(s.reactions, GlobalReaction{Player: i, Heroine: id, Hearts: p.Hearts[id], Kind: "item", Item: configs[id].Heart4Item})
					log("received one %s", configs[id].Heart4Item)
				}
			}
		case "move":
			n := len(s.Locations)
			if e.Amount != 0 {
				p.Reputation += 20
				log("gained 20 usable reputation for moving")
			}
			for position, location := range s.Locations {
				if location.ID != "gate" || e.Amount == 0 {
					continue
				}
				if award := gateReward(p.Position, position, e.Amount, n); award > 0 {
					p.Reputation += award
					log("gained %d reputation at Gate", award)
				}
			}
			p.Position = movementDestination(p.Position, e.Amount, n)
			log("arrived at %s", s.Locations[p.Position].Name)
		default:
			return fmt.Errorf("unknown effect %q", e.Type)
		}
	}
	return nil
}

func gateReward(start, gate, steps, size int) int {
	distance := (gate - start + size) % size
	if steps < 0 {
		distance, steps = (start-gate+size)%size, -steps
	}
	if distance == 0 {
		distance = size
	}
	if steps < distance {
		return 0
	}
	return (1 + (steps-distance)/size) * 200
}

func movementDestination(position, distance, boardSize int) int {
	return ((position+distance)%boardSize + boardSize) % boardSize
}

// applyGlobal awards the ability bonus only for direct usable reputation effects.
func (s *State) applyGlobal(i int, effects []Effect) error {
	for _, e := range effects {
		before := s.Players[i].Reputation
		if err := s.apply(i, []Effect{e}); err != nil {
			return err
		}
		switch e.Type {
		case "reputation", "global-book-reward", "global-property-reward", "global-exam-mid", "global-exam-final", "global-raffle":
			gained := s.Players[i].Reputation - before
			if gained > 0 && s.Players[i].Ability == "teachers-pet" {
				bonus := gained / 2
				s.Players[i].Reputation += bonus
				s.Log = append(s.Log, fmt.Sprintf("%s gained %d reputation from Teacher's Pet", s.Players[i].Name, bonus))
			}
		}
	}
	return nil
}
