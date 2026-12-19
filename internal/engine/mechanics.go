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
	return p.Reputation >= q.Reputation
}

func (s *State) apply(i int, effects []Effect) error {
	p := &s.Players[i]
	log := func(format string, args ...any) { s.Log = append(s.Log, p.Name+" "+fmt.Sprintf(format, args...)) }
	for _, e := range effects {
		switch e.Type {
		case "reputation":
			if p.Reputation+e.Amount < 0 {
				return errors.New("invalid balance")
			}
			p.Reputation += e.Amount
			log("%+d reputation", e.Amount)
		case "move":
			n := len(s.Locations)
			p.Position = ((p.Position+e.Amount)%n + n) % n
			log("arrived at %s", s.Locations[p.Position].Name)
		default:
			return fmt.Errorf("unknown effect %q", e.Type)
		}
	}
	return nil
}
