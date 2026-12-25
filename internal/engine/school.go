package engine

import (
	"fmt"
	"slices"
)

type SchoolAward struct {
	Title  string
	Points int
}

type achievement struct {
	minimum int
	title   string
	points  int
}

type competition struct {
	stat  string
	tiers []achievement
}

// Tiers are ordered from lowest to highest. A student earns only the best result.
var competitions = map[int]competition{
	4:  {"Strength", []achievement{{12, "Pelari Berpotensi", 50}, {15, "Atlet Harapan", 100}}},
	7:  {"Strength", []achievement{{13, "Atlet Rumah Sukan", 100}, {16, "Wakil Sekolah", 200}}},
	10: {"Intelligence", []achievement{{15, "Pelajar Rajin", 50}, {18, "Pelajar Harapan", 100}}},
	15: {"Intelligence", []achievement{{17, "Wakil Akademik Sekolah", 100}, {20, "Johan Pertandingan Akademik", 200}}},
	19: {"Strength", []achievement{{16, "Atlet Daerah", 150}, {18, "Wakil Daerah", 300}, {20, "Wakil Negeri", 500}}},
	21: {"Intelligence", []achievement{{20, "Pelajar Cemerlang", 150}, {22, "Pelajar Terbilang", 300}, {24, "Straight A", 500}}},
}

func scheduleDescription(card Event) string {
	description := card.Description
	if c, ok := competitions[card.GlobalOrder]; ok && card.GlobalType == "scheduled" {
		for _, tier := range c.tiers {
			description += fmt.Sprintf("\n%d+ %s · %s (+%d permanent)", tier.minimum, c.stat, tier.title, tier.points)
		}
	}
	return description
}

func (s *State) awardStudents(order int) {
	c, ok := competitions[order]
	if !ok {
		return
	}
	for i := range s.Players {
		p := &s.Players[i]
		stat := p.Strength
		if c.stat == "Intelligence" {
			stat = p.Intelligent
		}
		for _, tier := range slices.Backward(c.tiers) {
			if stat >= tier.minimum {
				p.NonUsableReputation += tier.points
				p.SchoolAwards = append(p.SchoolAwards, SchoolAward{tier.title, tier.points})
				s.Log = append(s.Log, fmt.Sprintf("%s earned %s (+%d permanent reputation)", p.Name, tier.title, tier.points))
				break
			}
		}
	}
}

type activity struct {
	destination, label string
	reward             Effect
}

var activities = []activity{
	{"library", "Library · +1 Intelligence", Effect{Type: "intelligence", Amount: 1}},
	{"bilik-gym", "Bilik Gym · +1 Strength", Effect{Type: "strength", Amount: 1}},
	{"bilik-kaunseling", "Yaz · Bilik Kaunseling · +1 Pensil", Effect{Type: "inventory", Item: "pensil", Amount: 1}},
	{"dobi", "Alyaa · Dobi · +1 Bola", Effect{Type: "inventory", Item: "bola", Amount: 1}},
	{"dataran-perhimpunan", "Roze · Dataran Perhimpunan · +1 Buku Nota", Effect{Type: "inventory", Item: "buku-nota", Amount: 1}},
	{"bilik-band", "Honey · Bilik Band · +1 Nasi Goreng", Effect{Type: "inventory", Item: "nasi-goreng", Amount: 1}},
}

// All seats get one choice per milestone, even if another Global is drawn
// before their turn. Draw 25 ends play without opening another choice.
func (s State) activityDue(actor int) bool {
	n := s.DrawCounts["global"]
	return n >= 5 && n < 25 && n/5 > s.Players[actor].LastActivityGlobal/5 && len(s.activityActions()) > 0
}

func (s State) activityActions() []Action {
	var actions []Action
	for _, a := range activities {
		if slices.ContainsFunc(s.Locations, func(l Space) bool { return l.ID == a.destination }) {
			actions = append(actions, Action{"activity:" + a.destination, a.label})
		}
	}
	return actions
}

func (s *State) takeActivity(command string) error {
	for _, a := range activities {
		if command == "activity:"+a.destination {
			s.Log = append(s.Log, s.Players[s.Active].Name+" · "+a.label)
			if err := s.apply(s.Active, []Effect{a.reward}); err != nil {
				return err
			}
			s.Players[s.Active].LastActivityGlobal = s.DrawCounts["global"]
			s.Phase = "end"
			return nil
		}
	}
	return ErrInvalid
}
