package engine

import (
	"fmt"
	"slices"
)

const PlayerCount = 4
const GameplayVersion = 6

type MovementRoll struct {
	Candidates      [][2]int
	Throws          [][2]int
	Final           [2]int
	Distance        int
	Jailed          bool
	SingleDie       bool
	SuratDoktor     string `json:",omitempty"`
	HoneyReputation int    `json:",omitempty"`
	HoneyExtraThrow int    `json:",omitempty"` // One-based index of the extra throw, zero if absent.
}

func (s *State) firstThrow(single bool) {
	dice := [2]int{s.draw(6) + 1, 0}
	if !single {
		dice[1] = s.draw(6) + 1
	}
	s.Roll = MovementRoll{SingleDie: single, Throws: [][2]int{dice}, Final: dice}
}

func (s *State) rollMovement(actor int, single bool) error {
	s.Log = nil
	s.firstThrow(single)
	if s.Players[actor].Ability == "high-roller" {
		first := s.Roll.Final
		s.firstThrow(single)
		second := s.Roll.Final
		if first[0]+first[1] >= second[0]+second[1] {
			s.Roll.Final = first
			s.Roll.Throws[0] = first
		}
		s.Roll.Candidates = [][2]int{first, second}
	}
	if !s.UsedActionCard && actor < len(s.Inventory) && s.Inventory[actor]["action-second-chance"] > 0 {
		s.Phase = "first-throw"
		return nil
	}
	return s.continueRoll(actor)
}

func (s *State) continueRoll(actor int) error {
	p := &s.Players[actor]
	a, b := s.Roll.Final[0], s.Roll.Final[1]
	if s.Roll.SingleDie {
		s.Roll.Distance = a
		s.Log = append(s.Log, fmt.Sprintf("%s rolled %d", p.Name, a))
		return s.afterThrows(actor)
	}
	streak := 0
	honey := p.Hearts["honey"]
	bonusAvailable := honey >= 5
	for {
		s.Roll.Final = [2]int{a, b}
		s.Log = append(s.Log, fmt.Sprintf("%s rolled %d + %d", p.Name, a, b))
		if a == b {
			streak++
			if streak == 3 {
				if s.consumePassive(actor, "action-surat-doktor") {
					s.Roll.SuratDoktor = s.Catalog["action-surat-doktor"].Title
					s.Roll.Distance += a + b
					s.Log = append(s.Log, "Surat Doktor prevented disciplinary punishment")
					break
				}
				s.Roll.Jailed, s.Roll.Distance = true, 0
				if jail := slices.IndexFunc(s.Locations, func(space Space) bool { return space.ID == "bilik-disiplin" }); jail >= 0 {
					p.Position = jail
					s.Log = append(s.Log, "Three consecutive doubles sent "+p.Name+" to Bilik Disiplin")
				} else {
					s.Log = append(s.Log, "Three consecutive doubles canceled "+p.Name+"’s movement")
				}
				s.Phase = "end"
				if s.ReservedAction != "" {
					s.ReservedAction = ""
					s.UsedActionCard = false
				}
				return nil
			}
			if honey >= 3 {
				p.Reputation += 25
				s.Roll.HoneyReputation += 25
				s.Log = append(s.Log, "Full Stomach awarded 25 usable reputation")
			}
			s.Log = append(s.Log, "Doubles grant another throw")
		} else {
			streak = 0
		}
		s.Roll.Distance += a + b
		extra := a == b
		if !extra && bonusAvailable && (a-b == 1 || b-a == 1) {
			bonusAvailable = false
			s.Roll.HoneyExtraThrow = len(s.Roll.Throws) + 1
			s.Log = append(s.Log, "Unstoppable Energy grants another throw")
			extra = true
		}
		if !extra {
			break
		}
		a, b = s.draw(6)+1, s.draw(6)+1
		s.Roll.Throws = append(s.Roll.Throws, [2]int{a, b})
	}
	return s.afterThrows(actor)
}

func (s *State) afterThrows(actor int) error {
	if s.adjustmentLimit(actor) > 0 {
		s.Phase = "adjust"
		return nil
	}
	return s.movementReady(actor)
}

func (s State) directedDistance(distance int) int {
	if s.ReverseMovement != s.hasGlobalEffect("reverse-movement") {
		return -distance
	}
	return distance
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
		distance = s.directedDistance(distance)
		return s.Locations[movementDestination(s.Players[actor].Position, distance, len(s.Locations))].Name
	}
	actions := []Action{{"keep-roll", fmt.Sprintf("Keep roll (%d spaces to %s)", s.Roll.Distance, destination(s.Roll.Distance))}}
	limit := s.adjustmentLimit(actor)
	for die, current := range s.Roll.Final {
		if s.Roll.SingleDie && die == 1 {
			continue
		}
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
		if s.Roll.SingleDie {
			s.Log = append(s.Log, fmt.Sprintf("Yaz adjusted the die to %d", s.Roll.Final[0]))
		} else {
			s.Log = append(s.Log, fmt.Sprintf("Yaz adjusted the final throw to %d + %d", s.Roll.Final[0], s.Roll.Final[1]))
		}
	}
	return s.movementReady(actor)
}

func (s *State) movementReady(actor int) error {
	if !s.UsedActionCard && actor < len(s.Inventory) && (s.Inventory[actor]["action-kasut-sukan"] > 0 || (s.Roll.Distance > 1 && s.Inventory[actor]["action-beg-berat"] > 0) || (s.Inventory[actor]["action-double-ticket"] > 0 && s.crossesGate(actor))) {
		s.Phase = "movement"
		return nil
	}
	return s.finishMovement(actor)
}

func (s State) crossesGate(actor int) bool {
	n := len(s.Locations)
	if n == 0 || s.Roll.Distance <= 0 {
		return false
	}
	for i, loc := range s.Locations {
		if loc.ID != "gate" {
			continue
		}
		distance := (i - s.Players[actor].Position + n) % n
		if s.directedDistance(s.Roll.Distance) < 0 {
			distance = (s.Players[actor].Position - i + n) % n
		}
		if distance == 0 {
			distance = n
		}
		return s.Roll.Distance >= distance
	}
	return false
}

func (s *State) finishMovement(actor int) error {
	distance := s.directedDistance(s.Roll.Distance)
	s.ReverseMovement = false
	if err := s.apply(actor, []Effect{{Type: "move", Amount: distance}}); err != nil {
		return err
	}
	s.LandingPosition = s.Players[actor].Position
	if len(s.Roll.Throws) > 0 {
		if err := s.locationReward(actor); err != nil {
			return err
		}
	}
	if err := s.land(); err != nil {
		return err
	}
	if s.Phase == "end" && !s.BonusDraw {
		s.location()
	}
	return nil
}
