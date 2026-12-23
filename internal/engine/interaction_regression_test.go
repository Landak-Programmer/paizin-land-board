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
				s := State{Players: []Player{{Name: "A", Position: position, Hearts: map[string]int{"yaz": 5}}}, Locations: []Space{{ID: "gate", Name: "Gate"}, {ID: "a", Name: "A"}, {ID: "b", Name: "B"}, {ID: "c", Name: "C"}, {ID: "d", Name: "D"}}, Owners: []int{0, 0, 0, 0, 0}, ClaimValues: []int{0, 0, 0, 0, 0}, Phase: "adjust", ReverseMovement: reverse, Roll: MovementRoll{Throws: [][2]int{{1, 3}}, Final: [2]int{1, 3}, Distance: 4}, DrawCounts: map[string]int{}}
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
		{"kantin", "nasi-goreng", 0, 0}, {"koperasi", "pensil", 0, 0}, {"court-basketball", "bola", 0, 0}, {"bilik-guru", "buku-nota", 0, 0}, {"bilik-saka", "summon-kamal", 0, 0}, {"bilik-gym", "", 1, 0}, {"library", "", 0, 1},
	} {
		t.Run(tc.location, func(t *testing.T) {
			base := State{Players: []Player{{Name: "A", Position: 2, Reputation: 100, Strength: 10, Intelligent: 10}, {Name: "B"}}, Locations: []Space{{ID: "gate", Name: "Gate"}, {ID: tc.location, Name: "Destination", Kind: "academic", Price: 100}, {ID: "start", Name: "Start"}}, Owners: []int{-1, 1, -1}, ClaimValues: []int{0, 0, 0}, Inventory: []map[string]int{{"action-slow-and-steady": 1}}, Phase: "roll", DrawCounts: map[string]int{}, Catalog: map[string]Event{"event": {Category: "action", Title: "Event", Target: "self"}}}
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
	base := State{Players: []Player{{Name: "A"}}, Locations: []Space{{ID: "kantin", Name: "Kantin"}}, Owners: []int{0}, ClaimValues: []int{0}, Inventory: []map[string]int{{"action-langkah-terancang": 1, "action-kasut-sukan": 1}}, Phase: "roll", DrawCounts: map[string]int{}}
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
	s := State{Players: []Player{{Name: "A", Position: 1, Reputation: 100, Hearts: map[string]int{"yaz": 3}}}, Locations: []Space{{ID: "gate", Name: "Gate"}, {ID: "a", Name: "A"}, {ID: "b", Name: "B"}, {ID: "c", Name: "C"}, {ID: "d", Name: "D"}}, Owners: []int{0, 0, 0, 0, 0}, ClaimValues: []int{0, 0, 0, 0, 0}, Inventory: []map[string]int{{"action-peta-sekolah": 1}}, Phase: "roll", DrawCounts: map[string]int{}, Seed: 1}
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

func TestSettledDebtDoesNotReopen(t *testing.T) {
	for _, tc := range []struct {
		command         string
		balance, copies int
	}{
		{"reconcile:accept", -200, 2}, {"reconcile:appeal", -100, 1},
	} {
		t.Run(tc.command, func(t *testing.T) {
			s := State{Phase: "location", Players: []Player{{Name: "A"}, {Name: "B"}}, Locations: []Space{{ID: "bilik-paizin", Price: 2000}}, Owners: []int{1}, ClaimValues: []int{0}, Inventory: []map[string]int{{"action-surat-rayuan": 2}, {}}}
			for _, cmd := range []string{"pay", tc.command, "end"} {
				next, err := Execute(s, 0, s.Version, cmd)
				if err != nil {
					t.Fatalf("%s: %v", cmd, err)
				}
				s = next
			}
			if s.Phase != "roll" || s.Reconciliation != nil || s.Players[0].Reputation != tc.balance || s.Inventory[0]["action-surat-rayuan"] != tc.copies || s.Players[1].Reputation != 200 {
				t.Fatalf("after settlement: %s %+v %v", s.Phase, s.Players, s.Inventory)
			}
			// A new loss can be appealed independently of the old negative balance.
			previous := slices.Clone(s.Players)
			s.Players[0].Reputation -= 30
			s.reconcile(previous)
			if s.Phase != "reconcile" || s.PendingDebts[0] != 30 {
				t.Fatal(s.PendingDebts)
			}
		})
	}
}

func TestInjurySecondChance(t *testing.T) {
	s := State{Phase: "roll", Players: []Player{{Hearts: map[string]int{"yaz": 3, "honey": 5}}}, PendingSingleDie: []bool{true}, Inventory: []map[string]int{{"action-second-chance": 2}}, Locations: []Space{{Name: "Gate"}}, Owners: []int{-1}}
	pending, err := Execute(s, 0, 0, "roll")
	if err != nil || pending.Phase != "first-throw" || pending.PendingSingleDie[0] || !pending.Roll.SingleDie {
		t.Fatalf("missing single die choice: %v %+v", err, pending.Roll)
	}
	for _, cmd := range []string{"roll:keep", "roll:reroll"} {
		expected := pending
		die, copies := pending.Roll.Final[0], 2
		if cmd == "roll:reroll" {
			die = expected.draw(6) + 1
			copies--
		}
		next, err := Execute(pending, 0, pending.Version, cmd)
		if err != nil || next.Phase != "adjust" || next.Seed != expected.Seed || !next.Roll.SingleDie || next.Roll.Final != [2]int{die, 0} || next.Roll.Distance != die || next.Inventory[0]["action-second-chance"] != copies || next.UsedActionCard != (copies == 1) {
			t.Fatalf("%s: %v %+v", cmd, err, next.Roll)
		}
	}
}

func TestSlowAndSteadyReversedPreview(t *testing.T) {
	s := State{Phase: "roll", Players: []Player{{}}, Locations: []Space{{Name: "Gate"}, {Name: "Surau Lelaki"}, {Name: "Dewan"}}, Owners: []int{-1, -1, -1}, Inventory: []map[string]int{{"action-slow-and-steady": 1}}, GlobalEffects: []Effect{{Type: "reverse-movement"}}}
	const cmd = "basic:slow-and-steady:1"
	if !slices.ContainsFunc(s.actions(0), func(a Action) bool { return a.ID == cmd && strings.Contains(a.Label, "Dewan") }) {
		t.Fatal(s.actions(0))
	}
	next, err := Execute(s, 0, 0, cmd)
	if err != nil || next.Players[0].Position != 2 {
		t.Fatalf("landing: %v %v", next.Players, err)
	}
}

func TestSabotajTargetsOnlyPersonalProtection(t *testing.T) {
	s := State{Phase: "roll", Players: []Player{{}, {}}, Locations: []Space{{Name: "Dewan"}}, Owners: []int{1}, ClaimValues: []int{0}, ProtectedLocations: []int{-1}, Inventory: []map[string]int{{"action-sabotaj": 1}, {}}, GlobalEffects: []Effect{{Type: "takeover-protection"}}}
	const cmd = "basic:sabotaj:1:property-0"
	if _, err := Execute(s, 0, 0, cmd); err != ErrInvalid {
		t.Fatal("global protection was targetable")
	}
	s.ProtectedLocations[0] = 1
	next, err := Execute(s, 0, 0, cmd)
	if err != nil || next.personalProtection(0) || !next.locationProtected(0) || next.Inventory[0]["action-sabotaj"] != 0 {
		t.Fatalf("personal protection: %v %v", next.ProtectedLocations, err)
	}
}

func TestSparringUsesPermanentStatsOnly(t *testing.T) {
	s := State{Phase: "roll", Players: []Player{{Strength: 15, Intelligent: 5, Reputation: 100, Hearts: map[string]int{"alyaa": 5}}, {Strength: 10, Intelligent: 10, Reputation: 100}}, Locations: []Space{{Kind: "sports"}}, Owners: []int{1}, ClaimValues: []int{0}, Inventory: []map[string]int{{"action-ajak-sparring": 1}, {"action-geng-dorm": 1}}, GlobalEffects: []Effect{{Type: "attack-power", Amount: 5}}}
	next, err := Execute(s, 0, 0, "basic:ajak-sparring:1")
	if err != nil || !strings.Contains(strings.Join(next.Log, " "), "needed 45 or less") || next.Inventory[1]["action-geng-dorm"] != 1 || next.Players[0].Reputation+next.Players[1].Reputation != 200 || (next.Players[0].Reputation != 50 && next.Players[0].Reputation != 150) {
		t.Fatalf("sparring: %v %v %v", next.Log, next.Players, err)
	}
	if cue := next.FightResult; cue == nil || cue.Chance != 45 || cue.Payment != 50 || cue.AttackerWon != (next.Players[0].Reputation == 150) || next.Owners[0] != 1 {
		t.Fatalf("sparring result: %+v, owners %v", cue, next.Owners)
	}
}
