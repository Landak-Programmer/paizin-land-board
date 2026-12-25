package engine

import (
	"slices"
	"strings"
	"testing"
)

func TestActivityKeepsPositionAndRomanceRequirements(t *testing.T) {
	h := &HeroineConfig{Name: "Yaz", Heart4Item: "pensil", Heart4ItemCount: 2, Heart5Locations: []string{"bilik-kaunseling"}, Heart5Intelligence: 20}
	s, err := New(Rules{Board: []Space{{ID: "gate"}, {ID: "library"}, {ID: "bilik-gym"}, {ID: "bilik-kaunseling", Price: 50}, {ID: "dobi"}, {ID: "dataran-perhimpunan"}, {ID: "bilik-band"}}, Cards: testHeroineDeck(Event{Title: "Meet Yaz", Category: "heroine", Heroine: "yaz", Target: "self", HeroineConfig: h})}, []string{"A", "B", "C", "D"}, 1)
	if err != nil {
		t.Fatal(err)
	}
	s.Phase = "end"
	s.Players[0].Hearts = map[string]int{"yaz": 4}
	s.Players[0].Intelligent = 20
	s.Inventory = []map[string]int{{"pensil": 2, Confession: 1}, nil, nil, nil}
	s.Owners[3] = 1
	s.Round = 3
	s.DrawCounts["global"] = 4
	if _, err = Execute(s, 0, s.Version, "activity"); err == nil {
		t.Fatal("activity before Global 5")
	}
	s.DrawCounts["global"] = 5
	do := func(state State, cmd string) State {
		t.Helper()
		next, err := Execute(state, 0, state.Version, cmd)
		if err != nil {
			t.Fatal(cmd, err)
		}
		return next
	}
	if _, err = Execute(s, 0, s.Version, "end"); err == nil {
		t.Fatal("skipped free time")
	}
	choice := do(s, "activity")
	if len(choice.View(0).Actions) != 6 || len(choice.View(1).Actions) != 0 {
		t.Fatal("incorrect activity choices")
	}
	for _, a := range choice.View(0).Actions {
		next := do(choice, a.ID)
		p := next.Players[0]
		if next.Phase != "end" || p.Position != 0 || next.Seed != choice.Seed || p.Reputation != 0 || next.DrawCounts["global"] != 5 || p.Hearts["yaz"] != 4 {
			t.Fatal(a.ID, p)
		}
		gain := p.Strength - 10 + p.Intelligent - 20
		for item, n := range next.Inventory[0] {
			gain += n - choice.Inventory[0][item]
		}
		if gain != 1 {
			t.Fatal(a.ID, gain)
		}
		if _, err = Execute(next, 0, next.Version, "activity"); err == nil {
			t.Fatal("repeated activity")
		}
	}
	visit := do(choice, "activity:bilik-kaunseling")
	if _, err = Execute(visit, 0, visit.Version, "romance:confession:yaz"); err == nil {
		t.Fatal("activity bypassed location requirement")
	}
	s.Players[0].Position = 3
	visit = do(do(s, "activity"), "activity:bilik-kaunseling")
	final := do(do(visit, "romance:confession:yaz"), "end")
	if final.Players[0].Position != 3 || final.Players[0].Hearts["yaz"] != 5 || final.hasItem(0, "pensil") || final.Active != 1 {
		t.Fatal("confession did not persist")
	}
}

func TestActivityMilestonesForEverySeat(t *testing.T) {
	s, err := New(Rules{Board: []Space{{ID: "library"}}}, []string{"A", "B", "C", "D"}, 1)
	if err != nil {
		t.Fatal(err)
	}
	for milestone := 5; milestone < 25; milestone += 5 {
		for seat := range s.Players {
			s.DrawCounts["global"] = milestone + seat
			s.Phase = "end"
			for _, cmd := range []string{"activity", "activity:library", "end"} {
				s, err = Execute(s, seat, s.Version, cmd)
				if err != nil {
					t.Fatal(milestone, seat, cmd, err)
				}
			}
			if s.activityDue(seat) || s.Players[seat].Intelligent != 10+milestone/5 {
				t.Fatal(milestone, seat)
			}
		}
	}
	s.DrawCounts["global"] = 25
	if s.activityDue(0) {
		t.Fatal("school has ended")
	}
}

func TestIndividualSchoolAwards(t *testing.T) {
	s := State{Players: []Player{{Strength: 20, Intelligent: 24, Ability: "teachers-pet"}, {Strength: 12, Intelligent: 15}, {Strength: 11, Intelligent: 14}}}
	for _, order := range []int{4, 7, 10, 15, 19, 21} {
		s.awardStudents(order)
	}
	for i, want := range []int{1600, 100, 0} {
		if p := s.Players[i]; p.Reputation != 0 || p.NonUsableReputation != want {
			t.Fatal(i, p)
		}
	}
}

func TestRoadRunUsesPreEventStrength(t *testing.T) {
	s := State{Players: []Player{{Name: "A", House: "red", Strength: 11}, {Name: "B", House: "red", Strength: 14}}, Catalog: map[string]Event{"run": {Category: "global", GlobalType: "scheduled", GlobalOrder: 4, Target: "random-house", Effects: []Effect{{Type: "strength", Amount: 1}}}}, DrawCounts: map[string]int{"global": 3}}
	if err := s.land(); err != nil {
		t.Fatal(err)
	}
	if s.Players[0].NonUsableReputation != 0 || s.Players[1].NonUsableReputation != 50 || s.Players[1].Strength != 15 || !slices.ContainsFunc(s.GlobalEvents[0].Details, func(line string) bool { return strings.Contains(line, "Pelari Berpotensi") }) {
		t.Fatal(s.Players, s.GlobalEvents)
	}
}
