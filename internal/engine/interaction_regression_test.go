package engine

import (
	"fmt"
	"slices"
	"strings"
	"testing"
)

func TestSuratKebenaranEligibility(t *testing.T) {
	for _, tc := range []struct {
		name, location           string
		owner                    int
		protected, used, allowed bool
	}{
		{"blok-c", "blok-c", 1, false, false, true},
		{"bilik-paizin", "bilik-paizin", 1, false, false, true},
		{"bilik-saka", "bilik-saka", 1, false, false, true},
		{"protected", "yard", 1, true, false, true},
		{"unowned", "yard", -1, false, false, false},
		{"own", "yard", 0, false, false, false},
		{"already used", "yard", 1, false, true, false},
	} {
		t.Run(tc.name, func(t *testing.T) {
			s := State{Players: []Player{{Name: "A", Reputation: 100}, {Name: "B", Reputation: 50}}, Locations: []Space{{ID: tc.location, Kind: "academic", Price: 100}}, Owners: []int{tc.owner}, ClaimValues: []int{70}, Inventory: []map[string]int{{"action-surat-kebenaran": 2}}, Phase: "location", UsedActionCard: tc.used, DrawCounts: map[string]int{}}
			if tc.protected {
				s.ProtectedLocations = []int{1}
			}
			actions := s.View(0).Actions
			if tc.location != "yard" || tc.protected {
				if slices.ContainsFunc(actions, func(a Action) bool { return a.ID == "fight" || a.ID == "basic:senior-backup" }) {
					t.Fatal("fight must remain unavailable", actions)
				}
			}
			next, err := Execute(s, 0, s.Version, "basic:surat-kebenaran")
			if !tc.allowed {
				if err != ErrInvalid {
					t.Fatalf("expected rejection, got %v", err)
				}
				return
			}
			if err != nil {
				t.Fatal(err, actions)
			}
			if next.Inventory[0]["action-surat-kebenaran"] != 1 || !next.UsedActionCard || next.Phase != "end" || next.Owners[0] != 1 || next.ClaimValues[0] != 70 || next.Players[0].Reputation != 100 || next.Players[1].Reputation != 50 {
				t.Fatalf("unexpected outcome: %+v", next)
			}
		})
	}
}

func TestYazMovementPreviewsMatchLanding(t *testing.T) {
	for _, reverse := range []bool{false, true} {
		for _, position := range []int{0, 4} {
			t.Run(fmt.Sprintf("reverse=%v/start=%d", reverse, position), func(t *testing.T) {
				s := State{Players: []Player{{Name: "A", Position: position, Hearts: map[string]int{"yaz": 5}}}, Locations: []Space{{ID: "gate", Name: "Gate"}, {ID: "a", Name: "A"}, {ID: "b", Name: "B"}, {ID: "c", Name: "C"}, {ID: "d", Name: "D"}}, Owners: []int{0, 0, 0, 0, 0}, Phase: "adjust", ReverseMovement: reverse, Roll: MovementRoll{Throws: [][2]int{{1, 3}}, Final: [2]int{1, 3}, Distance: 4}, DrawCounts: map[string]int{}}
				for _, action := range s.View(0).Actions {
					if action.ID != "keep-roll" && !strings.HasPrefix(action.ID, "adjust:") {
						continue
					}
					next, err := Execute(s, 0, s.Version, action.ID)
					if err != nil {
						t.Fatal(action, err)
					}
					destination := next.Locations[next.Players[0].Position].Name
					if !strings.HasSuffix(action.Label, "to "+destination+")") {
						t.Errorf("%s landed at %s", action.Label, destination)
					}
				}
			})
		}
	}
}

func TestFixedMovementSkipsDiceLandingRewards(t *testing.T) {
	for _, tc := range []struct {
		location, item         string
		strength, intelligence int
	}{
		{"kantin", "nasi-goreng", 0, 0}, {"koperasi", "pensil", 0, 0}, {"court-basketball", "bola", 0, 0}, {"bilik-guru", "buku-nota", 0, 0}, {"bilik-saka", "summon-khalid", 0, 0}, {"bilik-gym", "", 1, 0}, {"library", "", 0, 1},
	} {
		t.Run(tc.location, func(t *testing.T) {
			base := State{Players: []Player{{Name: "A", Position: 2, Reputation: 100, Strength: 10, Intelligent: 10}, {Name: "B"}}, Locations: []Space{{ID: "gate", Name: "Gate"}, {ID: tc.location, Name: "Destination", Kind: "academic", Price: 100}, {ID: "start", Name: "Start"}}, Owners: []int{-1, 1, -1}, Inventory: []map[string]int{{"action-slow-and-steady": 1}}, Phase: "roll", DrawCounts: map[string]int{}, Catalog: map[string]Event{"event": {Category: "action", Title: "Event", Target: "self"}}}
			fixed, err := Execute(base, 0, 0, "basic:slow-and-steady:2")
			if err != nil {
				t.Fatal(err)
			}
			if fixed.Players[0].Reputation != 320 || fixed.DrawCounts["action"] != 1 || fixed.Phase != "location" || fixed.Players[0].Position != 1 {
				t.Fatalf("landing sequence: %+v", fixed)
			}
			if fixed.Players[0].Strength != 10 || fixed.Players[0].Intelligent != 10 || (tc.item != "" && fixed.Inventory[0][tc.item] != 0) {
				t.Errorf("fixed movement awarded location reward: %+v %v", fixed.Players[0], fixed.Inventory)
			}
			if !slices.ContainsFunc(fixed.View(0).Actions, func(a Action) bool { return a.ID == "pay" }) {
				t.Error("payment unavailable")
			}
			dice := base
			dice.Phase = "adjust"
			dice.Players = slices.Clone(base.Players)
			dice.Players[0].Hearts = map[string]int{"yaz": 3}
			dice.Roll = MovementRoll{Throws: [][2]int{{1, 1}}, Final: [2]int{1, 1}, Distance: 2}
			landed, err := Execute(dice, 0, 0, "keep-roll")
			if err != nil {
				t.Fatal(err)
			}
			if landed.Players[0].Strength != 10+tc.strength || landed.Players[0].Intelligent != 10+tc.intelligence || (tc.item != "" && landed.Inventory[0][tc.item] != 1) {
				t.Errorf("dice reward incorrect: %+v %v", landed.Players[0], landed.Inventory)
			}
		})
	}
}

func TestDiceVariantsStillAwardLocationRewards(t *testing.T) {
	base := State{Players: []Player{{Name: "A"}}, Locations: []Space{{ID: "kantin", Name: "Kantin"}}, Owners: []int{0}, Inventory: []map[string]int{{"action-langkah-terancang": 1, "action-kasut-sukan": 1}}, Phase: "roll", DrawCounts: map[string]int{}}
	single, err := Execute(base, 0, 0, "basic:langkah-terancang")
	if err != nil || len(single.Roll.Throws) != 1 || single.Inventory[0]["nasi-goreng"] != 1 {
		t.Fatalf("single die: %v %+v", err, single)
	}
	adjusted := base
	adjusted.Phase = "adjust"
	adjusted.Players = slices.Clone(base.Players)
	adjusted.Players[0].Hearts = map[string]int{"yaz": 3}
	adjusted.Roll = MovementRoll{Throws: [][2]int{{2, 0}}, Final: [2]int{2, 0}, Distance: 2, SingleDie: true}
	adjusted.UsedActionCard = true
	landed, err := Execute(adjusted, 0, 0, "adjust:0:3")
	if err != nil || landed.Inventory[0]["nasi-goreng"] != 1 {
		t.Fatalf("adjusted die: %v %+v", err, landed)
	}
	modified := base
	modified.Phase = "movement"
	modified.Roll = MovementRoll{Throws: [][2]int{{1, 2}}, Final: [2]int{1, 2}, Distance: 3}
	landed, err = Execute(modified, 0, 0, "move:kasut-sukan")
	if err != nil || landed.Roll.Distance != 6 || landed.Inventory[0]["nasi-goreng"] != 1 {
		t.Fatalf("modified distance: %v %+v", err, landed)
	}
}

func TestFixedMovementRetainsLocationAndRomanceActions(t *testing.T) {
	s := State{Players: []Player{{Name: "A", Reputation: 100, Hearts: map[string]int{"heroine": 3}}, {Name: "B"}}, Locations: []Space{{ID: "start"}, {ID: "yard", Kind: "academic", Price: 100}}, Owners: []int{-1, -1}, ClaimValues: []int{0, 0}, Inventory: []map[string]int{{"action-slow-and-steady": 1, DateInvitation: 1}}, Phase: "roll", DrawCounts: map[string]int{}, Catalog: map[string]Event{"heroine": {Category: "heroine", Heroine: "heroine", HeroineConfig: &HeroineConfig{Name: "Heroine", Heart4Locations: []string{"academic"}}}}}
	// Exclude encounters while retaining the heroine configuration for romance eligibility.
	s.Catalog["heroine"] = Event{Category: "heroine", Heroine: "heroine", HeroineConfig: &HeroineConfig{Name: "Heroine", Heart4Locations: []string{"academic"}}, Requires: Requirement{Reputation: 10000}}
	for _, owner := range []int{-1, 1} {
		s.Owners[1] = owner
		next, err := Execute(s, 0, 0, "basic:slow-and-steady:1")
		if err != nil {
			t.Fatal(err)
		}
		actions := next.View(0).Actions
		ids := []string{"romance:date-invitation:heroine"}
		if owner < 0 {
			ids = append(ids, "conquer")
		} else {
			ids = append(ids, "pay", "fight")
		}
		for _, id := range ids {
			if !slices.ContainsFunc(actions, func(a Action) bool { return a.ID == id }) {
				t.Errorf("owner %d missing %s: %v", owner, id, actions)
			}
		}
	}
}

func TestPetaSekolahYazPreviewAndGateReward(t *testing.T) {
	s := State{Players: []Player{{Name: "A", Position: 1, Reputation: 100, Hearts: map[string]int{"yaz": 3}}}, Locations: []Space{{ID: "gate", Name: "Gate"}, {ID: "a", Name: "A"}, {ID: "b", Name: "B"}, {ID: "c", Name: "C"}, {ID: "d", Name: "D"}}, Owners: []int{0, 0, 0, 0, 0}, Inventory: []map[string]int{{"action-peta-sekolah": 1}}, Phase: "roll", DrawCounts: map[string]int{}, Seed: 1}
	mapped, err := Execute(s, 0, 0, "basic:peta-sekolah")
	if err != nil {
		t.Fatal(err)
	}
	pending, err := Execute(mapped, 0, mapped.Version, "roll")
	if err != nil || pending.Phase != "adjust" || !pending.ReverseMovement {
		t.Fatalf("roll: %v %+v", err, pending)
	}
	for _, action := range pending.View(0).Actions {
		if action.ID != "keep-roll" && !strings.HasPrefix(action.ID, "adjust:") {
			continue
		}
		next, err := Execute(pending, 0, pending.Version, action.ID)
		if err != nil {
			t.Fatal(err)
		}
		if !strings.HasSuffix(action.Label, "to "+next.Locations[next.Players[0].Position].Name+")") {
			t.Errorf("incorrect destination: %s", action.Label)
		}
		expected := 120 + 200*(1+(next.Roll.Distance-1)/len(s.Locations))
		if next.Players[0].Reputation != expected {
			t.Errorf("%s: reputation %d, want %d", action.ID, next.Players[0].Reputation, expected)
		}
	}
}
