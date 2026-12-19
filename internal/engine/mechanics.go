package engine

import (
	"errors"
	"fmt"
)

// Mulberry32 keeps the existing playtest sequence and one serializable cursor.
func (s *State) draw(n int) int {
	s.Seed += 0x6D2B79F5
	x := s.Seed
	x = (x ^ (x >> 15)) * (x | 1)
	x ^= x + (x^(x>>7))*(x|61)
	return int(uint64(x^(x>>14)) * uint64(n) >> 32)
}

func (p Player) eligible(q Requirement) bool {
	return p.Reputation >= q.Reputation && (q.House == "" || q.House == p.House) && (q.Class == "" || q.Class == p.Class) && q.Stat == ""
}

func (s *State) apply(r Rules, i int, effects []Effect) error {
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
			n := len(r.Board)
			p.Position = ((p.Position+e.Amount)%n + n) % n
			log("arrived at %s", r.Board[p.Position].Name)
		case "house":
			if r.Houses[e.ID] == "" {
				return errors.New("unknown house")
			}
			p.House = e.ID
			log("joined %s", r.Houses[e.ID])
		case "class":
			if r.Classes[e.ID] == "" {
				return errors.New("unknown class")
			}
			p.Class = e.ID
			log("joined %s", r.Classes[e.ID])
		default:
			return fmt.Errorf("unknown effect %q", e.Type)
		}
	}
	return nil
}
