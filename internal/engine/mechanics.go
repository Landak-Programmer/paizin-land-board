package engine

import (
	"errors"
	"fmt"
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
			amount := min(max(0, p.Reputation)/5, e.Cap)
			if e.Amount < 0 {
				amount = -amount
			}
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
				distance, steps := (position-p.Position+n)%n, e.Amount
				if steps < 0 {
					distance, steps = (p.Position-position+n)%n, -steps
				}
				if distance == 0 {
					distance = n
				}
				if steps >= distance {
					award := (1 + (steps-distance)/n) * 200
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

func movementDestination(position, distance, boardSize int) int {
	return ((position+distance)%boardSize + boardSize) % boardSize
}
