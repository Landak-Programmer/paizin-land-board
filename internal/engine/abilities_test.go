package engine

import "testing"

func TestAbilityCombatAndGlobalRewards(t *testing.T) {
	s := State{Players: []Player{{Ability: "school-bully", Strength: 10, Intelligent: 10}, {Ability: "king-of-the-hill", Strength: 10, Intelligent: 10}}, Locations: []Space{{Kind: "neutral", Price: 100}}}
	p := s.fightPreview(0, 0, 1)
	if p.AttackerPower != 28 || p.DefenderPower != 28 || p.Chance != 45 {
		t.Fatalf("unexpected fight preview: %+v", p)
	}
	s.Players[0].Ability = "teachers-pet"
	if err := s.applyGlobal(0, []Effect{{Type: "reputation", Amount: 101}}); err != nil {
		t.Fatal(err)
	}
	if s.Players[0].Reputation != 151 {
		t.Fatalf("got %d reputation", s.Players[0].Reputation)
	}
}
func TestComebackKidCountsFinalLosses(t *testing.T) {
	s := State{Players: []Player{{Ability: "comeback-kid"}, {}}, Locations: []Space{{Name: "Gym"}}}
	fight := PendingFight{Attacker: 0, Owner: 1, Position: 0, Preview: FightPreview{Chance: 45}}
	for i := 0; i < 7; i++ {
		s.settleFight(fight, 100, 0)
	}
	if p := s.Players[0]; p.ComebackCount != 5 || p.Strength != 5 || p.Intelligent != 5 {
		t.Fatalf("unexpected player: %+v", p)
	}
}
func TestOneAndOnlyRomanceRestriction(t *testing.T) {
	s := State{Players: []Player{{Ability: "one-and-only", PreferredHeroine: "yaz", Hearts: map[string]int{"alyaa": 3}}}}
	if s.romanceEligibleFor(0, "alyaa", DateInvitation) {
		t.Fatal("nonpreferred heroine allowed")
	}
	s.Players[0].Ability = "social-butterfly"
	if s.romanceEligibleFor(0, "alyaa", DateInvitation) {
		t.Fatal("social butterfly allowed to date")
	}
}

func TestHighRollerKeepsHigherFirstThrow(t *testing.T) {
	for seed := uint32(0); seed < 100; seed++ {
		s := State{Seed: seed, Players: []Player{{Ability: "high-roller"}}, Inventory: []map[string]int{{"action-second-chance": 1}}}
		if err := s.rollMovement(0, false); err != nil {
			t.Fatal(err)
		}
		if len(s.Roll.Candidates) != 2 {
			t.Fatal("missing candidate throws")
		}
		a, b := s.Roll.Candidates[0], s.Roll.Candidates[1]
		want := a
		if b[0]+b[1] > a[0]+a[1] {
			want = b
		}
		if s.Roll.Final != want {
			t.Fatalf("got %v, want %v", s.Roll.Final, want)
		}
	}
}

func TestOneAndOnlyReducedRequirements(t *testing.T) {
	s := State{
		Players:   []Player{{Ability: "one-and-only", PreferredHeroine: "yaz", Intelligent: 12, Hearts: map[string]int{"yaz": 1}}},
		Locations: []Space{{Kind: "sports"}},
		Inventory: []map[string]int{{"pensil": 2}},
	}
	h := HeroineConfig{Intelligence: 15, Heart4Item: "pensil", Heart4ItemCount: 3, Heart3Locations: []string{"sports"}, Heart4Locations: []string{"sports"}, Heart5Locations: []string{"sports"}, Heart5Intelligence: 20}
	if reason := s.reason(0, "yaz", h, 2); reason != "" {
		t.Fatal(reason)
	}
	s.Players[0].Hearts["yaz"] = 3
	if reason := s.reason(0, "yaz", h, 4); reason != "" {
		t.Fatal(reason)
	}
	s.Players[0].Hearts["yaz"] = 4
	s.Players[0].Intelligent = 17
	if reason := s.reason(0, "yaz", h, 5); reason != "" {
		t.Fatal(reason)
	}
}

func TestSocialButterflyFirstMeetAwardsNewHearts(t *testing.T) {
	for _, startingHearts := range []int{0, 1} {
		t.Run(string(rune('0'+startingHearts)), func(t *testing.T) {
			h := HeroineConfig{Name: "Yaz", Intelligence: 15}
			s := State{
				Players: []Player{{Ability: "social-butterfly", Hearts: map[string]int{"yaz": startingHearts}}},
				Catalog: map[string]Event{"meet": {Category: "heroine", Heroine: "yaz", HeroineMode: "meet", HeroineConfig: &h}},
			}
			if err := s.resolveDrawn("meet", false); err != nil {
				t.Fatal(err)
			}
			if p := s.Players[0]; p.Hearts["yaz"] != 2 || p.NonUsableReputation != (2-startingHearts)*100 {
				t.Fatalf("unexpected player after Meet: %+v", p)
			}
		})
	}
}

func TestOneAndOnlyKeepsPerksAfterHeroineIsTaken(t *testing.T) {
	h := HeroineConfig{Name: "Yaz", Intelligence: 15}
	card := Event{Heroine: "yaz", DrawWeight: 2, HeroineConfig: &h}
	s := State{
		Players: []Player{
			{Ability: "one-and-only", PreferredHeroine: "yaz", Intelligent: 12, Hearts: map[string]int{"yaz": 1}},
			{Hearts: map[string]int{"yaz": 4}},
		},
		Locations: []Space{{Kind: "neutral"}},
	}
	if got := s.heroineWeight(0, card); got != 6 {
		t.Fatalf("weight %d, want 6", got)
	}
	if reason := s.reason(0, "yaz", h, 2); reason != "" {
		t.Fatal(reason)
	}
	s.Players[0].Hearts["yaz"] = 3
	if reason := s.reason(0, "yaz", h, 4); reason != "Heroine is already committed" {
		t.Fatalf("unexpected reason %q", reason)
	}
}

func TestTeachersPetAppliesToGlobalChoice(t *testing.T) {
	s := State{
		Players:         []Player{{Ability: "teachers-pet"}},
		Phase:           "choose",
		LandingPosition: -1,
		BonusDraw:       true,
		Pending:         &Decision{Card: "global-choice", Targets: []int{0}},
		Catalog: map[string]Event{"global-choice": {
			Category: "global", GlobalType: "scheduled",
			Choices: []Choice{{ID: "reward", Label: "Reward", Effects: []Effect{{Type: "reputation", Amount: 100}}}},
		}},
	}
	next, err := Execute(s, 0, s.Version, "choose:reward")
	if err != nil {
		t.Fatal(err)
	}
	if got := next.Players[0].Reputation; got != 150 {
		t.Fatalf("got %d reputation, want 150", got)
	}
}
