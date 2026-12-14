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

func (p Player) focus() int {
	f := p.BaseFocus
	for _, m := range p.Modifiers {
		f += m.Amount
	}
	return f
}

func (p Player) eligible(q Requirement) bool {
	return p.Reputation >= q.Reputation && (q.House == "" || q.House == p.House) && (q.Class == "" || q.Class == p.Class) && (q.Stat == "" || q.Stat == "focus" && p.focus() >= q.Minimum)
}

func (p *Player) expire() {
	kept := p.Modifiers[:0]
	for _, m := range p.Modifiers {
		if m.Remaining > 0 {
			m.Remaining--
		}
		if m.Remaining != 0 {
			kept = append(kept, m)
		}
	}
	p.Modifiers = kept
}

func (s *State) apply(r Rules, i int, effects []Effect) error {
	p := &s.Players[i]
	log := func(format string, args ...any) { s.Log = append(s.Log, p.Name+" "+fmt.Sprintf(format, args...)) }
	for _, e := range effects {
		if (e.Type == "stat" || e.Type == "modifier" || e.Type == "contest") && e.Stat != "focus" {
			return errors.New("unknown stat")
		}
		switch e.Type {
		case "reputation":
			if p.Reputation+e.Amount < 0 {
				return errors.New("invalid balance")
			}
			p.Reputation += e.Amount
			log("%+d reputation", e.Amount)
		case "stat":
			p.BaseFocus += e.Amount
			log("%+d focus", e.Amount)
		case "modifier":
			turns := -1
			if e.Turns != nil {
				turns = *e.Turns
				if turns < 1 {
					return errors.New("invalid duration")
				}
			}
			p.Modifiers = append(p.Modifiers, Modifier{e.Amount, turns})
			log("%+d focus", e.Amount)
		case "move":
			n := len(r.Board)
			p.Position = ((p.Position+e.Amount)%n + n) % n
			log("arrived at %s", r.Board[p.Position].Name)
		case "claim":
			s.Owners[p.Position] = i
			log("claimed %s", r.Board[p.Position].Name)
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
		case "contest":
			chance := max(0, min(100, e.Base+p.focus()*e.PerPoint))
			branch, outcome := e.Lose, "lost"
			if s.draw(100) < chance {
				branch, outcome = e.Win, "won"
			}
			log("%s (%d%% chance)", outcome, chance)
			if err := s.apply(r, i, branch); err != nil {
				return err
			}
		default:
			return fmt.Errorf("unknown effect %q", e.Type)
		}
	}
	return nil
}
