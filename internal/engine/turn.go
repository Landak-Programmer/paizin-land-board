package engine

import (
	"fmt"
	"slices"
)

const PlayerCount = 4
const GameplayVersion = 2

type MovementRoll struct {
	Throws   [][2]int
	Final    [2]int
	Distance int
	Jailed   bool
}

func (s *State) rollMovement(actor int) error {
	p := &s.Players[actor]
	s.Log = nil
	s.Roll = MovementRoll{}
	streak := 0
	honey := p.Hearts["honey"]
	bonusAvailable := honey >= 5
	for {
		a, b := s.draw(6)+1, s.draw(6)+1
		dice := [2]int{a, b}
		s.Roll.Throws = append(s.Roll.Throws, dice)
		s.Roll.Final = dice
		s.Log = append(s.Log, fmt.Sprintf("%s rolled %d + %d", p.Name, a, b))
		if a == b {
			streak++
			if streak == 3 {
				s.Roll.Jailed, s.Roll.Distance = true, 0
				if jail := slices.IndexFunc(s.Locations, func(space Space) bool { return space.ID == "bilik-disiplin" }); jail >= 0 {
					p.Position = jail
					s.Log = append(s.Log, "Three consecutive doubles sent "+p.Name+" to Bilik Disiplin")
				} else {
					s.Log = append(s.Log, "Three consecutive doubles canceled "+p.Name+"’s movement")
				}
				s.Phase = "end"
				return nil
			}
			if honey >= 3 {
				p.Reputation += 25
				s.Log = append(s.Log, "Full Stomach awarded 25 usable reputation")
			}
			s.Log = append(s.Log, "Doubles grant another throw")
		} else {
			streak = 0
		}
		s.Roll.Distance += a + b
		if a == b {
			continue
		}
		if bonusAvailable && (a-b == 1 || b-a == 1) {
			bonusAvailable = false
			s.Log = append(s.Log, "Unstoppable Energy grants another throw")
			continue
		}
		break
	}
	if s.adjustmentLimit(actor) > 0 {
		s.Phase = "adjust"
		return nil
	}
	return s.finishMovement(actor)
}

func (s State) adjustmentLimit(actor int) int {
	switch hearts := s.Players[actor].Hearts["yaz"]; {
	case hearts >= 5:
		return 2
	case hearts >= 3:
		return 1
	default:
		return 0
	}
}

func adjustmentID(die, value int) string {
	return fmt.Sprintf("adjust:%d:%d", die, value)
}

func (s State) adjustmentActions(actor int) []Action {
	destination := func(distance int) string {
		return s.Locations[(s.Players[actor].Position+distance)%len(s.Locations)].Name
	}
	actions := []Action{{"keep-roll", fmt.Sprintf("Keep roll (%d spaces to %s)", s.Roll.Distance, destination(s.Roll.Distance))}}
	limit := s.adjustmentLimit(actor)
	for die, current := range s.Roll.Final {
		for value := max(1, current-limit); value <= min(6, current+limit); value++ {
			if value != current {
				distance := s.Roll.Distance + value - current
				actions = append(actions, Action{adjustmentID(die, value), fmt.Sprintf("Set die %d to %d (%d spaces to %s)", die+1, value, distance, destination(distance))})
			}
		}
	}
	return actions
}

func (s *State) adjustMovement(actor int, command string) error {
	if command != "keep-roll" {
		var die, value int
		// Execute has already matched the command against the legal actions.
		if _, err := fmt.Sscanf(command, "adjust:%d:%d", &die, &value); err != nil {
			return err
		}
		s.Roll.Distance += value - s.Roll.Final[die]
		s.Roll.Final[die] = value
		s.Log = append(s.Log, fmt.Sprintf("Yaz adjusted the final throw to %d + %d", s.Roll.Final[0], s.Roll.Final[1]))
	}
	return s.finishMovement(actor)
}

func (s *State) finishMovement(actor int) error {
	if err := s.apply(actor, []Effect{{Type: "move", Amount: s.Roll.Distance}}); err != nil {
		return err
	}
	s.LandingPosition = s.Players[actor].Position
	if err := s.locationReward(actor); err != nil {
		return err
	}
	if err := s.land(); err != nil {
		return err
	}
	if s.Phase == "end" {
		s.location()
	}
	return nil
}
