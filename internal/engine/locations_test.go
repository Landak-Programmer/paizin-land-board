package engine_test

import (
	"encoding/json"
	"testing"

	"paizin.land/board/internal/engine"
)

func TestLocationConquestAndVisits(t *testing.T) {
	r := gameRules()
	s := start(t, r)
	s = act(t, s, "roll")
	pos := s.Players[0].Position
	if s.Phase != "location" || s.Owners[pos] != -1 {
		t.Fatal(s)
	}
	if _, err := engine.Execute(s, 1, s.Version, "conquer"); err != engine.ErrInvalid {
		t.Fatal(err)
	}
	old := s
	s = act(t, s, "conquer")
	if s.Owners[pos] != 0 || s.Players[0].Reputation != 20 || s.View(0).ClaimableReputation[0] != 5 || old.Owners[pos] != -1 || s.View(0).TotalReputation[0] != old.View(0).TotalReputation[0] {
		t.Fatal(s)
	}
	if _, err := engine.Execute(s, 0, old.Version, "conquer"); err != engine.ErrInvalid {
		t.Fatal(err)
	}
	if s.View(0).ProjectedPropertyIncome != 5 || s.View(1).ProjectedPropertyIncome != 0 {
		t.Fatal("only the new owner should expect income")
	}
	s = act(t, s, "end")
	if s.Active != 1 || s.Players[0].Reputation != 25 || s.Players[1].Reputation != 5 ||
		s.PropertyIncomeResult == nil || s.PropertyIncomeResult.Amount != 5 || s.PropertyIncomeResult.RozeBonus != 0 {
		t.Fatal("expected five usable reputation on the conquest turn", s.PropertyIncomeResult)
	}
	s.Players[1].Position = pos
	s.Phase = "location"
	raw, err := json.Marshal(s)
	if err != nil {
		t.Fatal(err)
	}
	var restored engine.State
	if err := json.Unmarshal(raw, &restored); err != nil {
		t.Fatal(err)
	}
	restored = act(t, restored, "pay")
	if restored.Players[0].Reputation != 26 || restored.Players[1].Reputation != 4 || restored.Owners[pos] != 0 || restored.View(0).ClaimableReputation[0] != 5 {
		t.Fatal(restored)
	}
	s.Players[1].Reputation = 0
	s = act(t, s, "pay")
	if s.Phase != "end" || s.Players[0].Reputation != 26 || s.Players[1].Reputation != -1 {
		t.Fatal(s)
	}
}

func TestLocationAfterCardChoice(t *testing.T) {
	r := gameRules()
	r.Cards = map[string]engine.Event{"decision": choiceCard()}
	s := act(t, start(t, r), "roll")
	if s.Phase != "choose" {
		t.Fatal(s)
	}
	s = act(t, s, "choose:accept")
	if s.Phase != "location" || s.Players[0].Reputation != 26 {
		t.Fatal(s)
	}
	s = act(t, s, "skip-location")
	if s.Phase != "end" {
		t.Fatal(s)
	}
}

func TestUnaffordableConquestAndFight(t *testing.T) {
	r := gameRules()
	for i := range r.Board {
		r.Board[i].Price = 30
	}
	s := act(t, start(t, r), "roll")
	s.Players[0].NonUsableReputation = 1000
	pos := s.Players[0].Position
	if len(s.View(0).Actions) != 1 || s.View(0).Actions[0].ID != "skip-location" {
		t.Fatal(s.View(0).Actions)
	}
	if _, err := engine.Execute(s, 0, s.Version, "conquer"); err != engine.ErrInvalid {
		t.Fatal(err)
	}
	s.Owners[pos], s.ClaimValues[pos] = 1, 30
	s.Players[0].Strength += 5
	s = act(t, s, "fight")
	if s.Phase != "end" || s.Owners[pos] != 0 || s.Players[0].Reputation != 10 || s.View(0).ClaimableReputation[0] != 30 {
		t.Fatal(s)
	}
}

func TestLocationCatalogIsSaved(t *testing.T) {
	r := gameRules()
	s := start(t, r)
	r.Board[4].Price = 99
	r.Board[4].Name = "Changed"
	s = act(t, s, "roll")
	v := s.View(0)
	if v.Locations[4].Price != 5 || v.Locations[4].Name == "Changed" {
		t.Fatal(v)
	}
}

func TestSpecialLocationConquest(t *testing.T) {
	r := gameRules()
	r.Board = []engine.Space{
		{ID: "gate", Price: 0}, {ID: "dm", Price: 0}, {ID: "grand-stand", Price: 0},
		{ID: "bilik-disiplin", Price: 0}, {ID: "blok-c", Price: 1000},
		{ID: "rumah-paizin", Price: 500}, {ID: "bilik-paizin", Price: 2000},
	}
	s := start(t, r)
	s.Phase = "location"
	s.Players[0].Reputation = 3000
	for _, pos := range []int{0, 1, 2, 3, 4, 6} {
		s.Players[0].Position = pos
		if _, err := engine.Execute(s, 0, s.Version, "conquer"); err != engine.ErrInvalid {
			t.Fatalf("position %d: %v", pos, err)
		}
	}
	s.Players[0].Position = 4
	s.Players[0].Hearts = map[string]int{"one": 2, "two": 2}
	conquered := act(t, s, "conquer")
	if conquered.Owners[4] != 0 || conquered.Players[0].Reputation != 2000 {
		t.Fatal(conquered)
	}
	s.Players[0].Position = 6
	s.Owners[5] = 1
	if _, err := engine.Execute(s, 0, s.Version, "conquer"); err != engine.ErrInvalid {
		t.Fatal(err)
	}
	s.Owners[5] = 0
	s = act(t, s, "conquer")
	if s.Owners[6] != 0 || s.Players[0].Reputation != 1000 {
		t.Fatal(s)
	}
}

func TestGateMovementReward(t *testing.T) {
	r := gameRules()
	r.Board = []engine.Space{{ID: "gate", Price: 0}}
	s := act(t, start(t, r), "roll")
	if s.Players[0].Reputation != 25+200*s.Roll.Distance {
		t.Fatal(s.Players[0].Reputation, s.Roll.Distance)
	}
	if _, err := engine.Execute(s, 0, s.Version, "conquer"); err != engine.ErrInvalid {
		t.Fatal(err)
	}
}

func TestGatePassedOnRoll(t *testing.T) {
	r := gameRules()
	r.Board = []engine.Space{{ID: "gate", Price: 0}, {ID: "one", Price: 5}, {ID: "two", Price: 5}}
	s := start(t, r)
	s.Players[0].Position = 2
	s = act(t, s, "roll")
	want := 25 + 200*(1+(s.Roll.Distance-1)/len(r.Board))
	if s.Players[0].Reputation != want {
		t.Fatalf("rolled %d: got %d reputation, want %d", s.Roll.Distance, s.Players[0].Reputation, want)
	}
}

func TestBlokCAndBilikSakaRequirements(t *testing.T) {
	r := gameRules()
	r.Board = []engine.Space{{ID: "blok-c", Price: 5}, {ID: "bilik-saka", Price: 5}, {ID: "kolam-kura-kura", Price: 5}}
	s := start(t, r)
	s.Phase = "location"
	s.Players[0].Hearts = map[string]int{"first": 2, "second": 1}
	if _, err := engine.Execute(s, 0, s.Version, "conquer"); err != engine.ErrInvalid {
		t.Fatal(err)
	}
	s.Players[0].Hearts["second"] = 2
	if result := act(t, s, "conquer"); result.Owners[0] != 0 {
		t.Fatal(result)
	}
	s.Players[0].Position = 1
	s.Owners[2] = 1
	if _, err := engine.Execute(s, 0, s.Version, "conquer"); err != engine.ErrInvalid {
		t.Fatal(err)
	}
	s.Owners[2] = 0
	if result := act(t, s, "conquer"); result.Owners[1] != 0 {
		t.Fatal(result)
	}
}

func TestBlockPaymentRequiresCompleteSet(t *testing.T) {
	r := gameRules()
	r.Board = []engine.Space{{ID: "blok-a", Price: 301}, {ID: "blok-b", Price: 300}, {ID: "blok-c", Price: 1000}, {ID: "blok-d", Price: 300}}
	s := start(t, r)
	s.Active, s.Phase = 1, "location"
	s.Players[1].Reputation = 100
	s.Owners = []int{0, 0, 0, 1}
	if got := s.View(1).Actions[0].Label; got != "Pay (31 reputation)" {
		t.Fatal(got)
	}
	s.Owners[3] = 0
	if got := s.View(1).Actions[0].Label; got != "Pay (62 reputation)" {
		t.Fatal(got)
	}
	paid := act(t, s, "pay")
	if paid.Players[1].Reputation != 38 || paid.Players[0].Reputation != 67 {
		t.Fatal(paid.Players)
	}
}

func TestLandingItemRewards(t *testing.T) {
	for location, item := range map[string]string{"kantin": "nasi-goreng", "koperasi": "pensil", "court-basketball": "bola", "bilik-guru": "buku-nota", "bilik-saka": "summon-kamal"} {
		t.Run(location, func(t *testing.T) {
			r := gameRules()
			r.Board = []engine.Space{{ID: location, Price: 5}}
			s := start(t, r)
			s.Owners[0] = 1
			s = act(t, s, "roll")
			if s.View(0).Inventory[item] != 1 {
				t.Fatal(s.View(0).Inventory)
			}
		})
	}
}

func TestLandingStatRewards(t *testing.T) {
	for _, tc := range []struct {
		location              string
		strength, intelligent int
	}{
		{"bilik-gym", 11, 10},
		{"library", 10, 11},
	} {
		t.Run(tc.location, func(t *testing.T) {
			r := gameRules()
			r.Board = []engine.Space{{ID: tc.location, Price: 5}}
			s := start(t, r)
			s.Owners[0] = 1
			s = act(t, s, "roll")
			if s.Players[0].Strength != tc.strength || s.Players[0].Intelligent != tc.intelligent {
				t.Fatal(s.Players[0])
			}
		})
	}
}
