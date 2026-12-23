package engine

import "testing"

func TestFightPreview(t *testing.T) {
	s := State{Players: []Player{{Strength: 20, Intelligent: 10}, {Strength: 10, Intelligent: 20}, {}, {}}, Locations: []Space{{Price: 51}}}
	for _, tc := range []struct {
		kind         string
		a, d, chance int
	}{
		{"academic", 40, 50, 25}, {"sports", 50, 40, 65}, {"neutral", 30, 30, 45},
	} {
		s.Locations[0].Kind = tc.kind
		p := s.fightPreview(0, 0, 1)
		if p.AttackerPower != tc.a || p.DefenderPower != tc.d || p.Chance != tc.chance || p.LossCost != 11 {
			t.Fatalf("%s: %+v", tc.kind, p)
		}
	}
	s.Players[0].Strength = 100
	if s.fightPreview(0, 0, 1).Chance != 85 || s.fightPreview(1, 0, 0).Chance != 15 {
		t.Fatal("chance limits")
	}
}

func TestFightAffordabilityAndPayment(t *testing.T) {
	s := State{Locations: []Space{{Name: "Arena", Kind: "sports", Price: 51}}, Players: []Player{{Name: "A", Position: 0, Reputation: 25, NonUsableReputation: 100}, {Name: "B"}, {}, {}}, Owners: []int{1}, ClaimValues: []int{26}, Phase: "location"}
	if _, err := Execute(s, 0, 0, "fight"); err != ErrInvalid || s.View(0).FightPreview != nil {
		t.Fatal("fight must require 26 usable reputation")
	}
	s.Players[0].Reputation = 26
	var roll int
	for seed := uint32(1); ; seed++ {
		s.Seed = seed
		draft := s
		roll = draft.draw(100) + 1
		if roll <= 45 {
			break
		}
	}
	result, err := Execute(s, 0, 0, "fight")
	if err != nil || result.Owners[0] != 0 || result.Players[0].Reputation != 0 || result.Players[1].Reputation != 26 || result.View(0).ClaimableReputation[0] != 26 || result.View(0).TotalReputation[0] != 126 || result.View(0).TotalReputation[1] != 26 {
		t.Fatalf("win: %+v %v", result, err)
	}
	if cue := result.View(1).FightResult; cue == nil || !cue.AttackerWon || cue.Attacker != 0 || cue.Defender != 1 || cue.Position != 0 || cue.Roll != roll || cue.Chance != 45 || cue.Payment != 26 {
		t.Fatalf("defender sees wrong result: %+v", cue)
	}
	protected := s
	protected.ArmedKeys = []bool{false, true}
	blocked, err := Execute(protected, 0, 0, "fight")
	if err != nil || blocked.View(0).FightResult != nil {
		t.Fatal("protected property must not signal a takeover", err)
	}
	if cue := blocked.View(1).BlockedFight; cue == nil || cue.AttackerWon || cue.Roll != roll || cue.Payment != 0 || blocked.Owners[0] != 1 || blocked.Players[0].Reputation != 26 || blocked.Players[1].Reputation != 0 {
		t.Fatalf("wrong blocked result: %+v", cue)
	}
	result.Players[0].Reputation = -10
	result.reconcile(nil)
	result, err = Execute(result, 0, result.Version, "surrender:0")
	if err != nil || result.View(0).FightResult != nil || result.Players[0].Reputation != 16 || result.View(0).TotalReputation[0] != 116 {
		t.Fatalf("surrender: %+v %v", result, err)
	}
	for seed := uint32(1); ; seed++ {
		s.Seed = seed
		draft := s
		if draft.draw(100)+1 > 45 {
			break
		}
	}
	result, err = Execute(s, 0, 0, "fight")
	if err != nil || result.Owners[0] != 1 || result.Players[0].Reputation != 15 || result.Players[1].Reputation != 11 {
		t.Fatalf("loss: %+v %v", result, err)
	}
	if cue := result.View(0).FightResult; cue == nil || cue.AttackerWon {
		t.Fatalf("attacker sees wrong result: %+v", cue)
	}
	paid, err := Execute(s, 0, 0, "pay")
	if err != nil || paid.View(0).FightResult != nil {
		t.Fatal("visit must not signal a fight", err)
	}
}

func TestFightPreservesClaimableReputation(t *testing.T) {
	for _, claim := range []int{0, 50, 100} {
		s := State{Locations: []Space{{Name: "Arena", Kind: "sports", Price: 100}}, Players: []Player{{Name: "A", Reputation: 100, NonUsableReputation: 7}, {Name: "B", Reputation: 100}, {}, {}}, Owners: []int{1}, ClaimValues: []int{claim}, Phase: "location"}
		for turn := 0; turn < 2; turn++ {
			actor := turn % 2
			s.Active = actor
			s.Phase = "location"
			for seed := uint32(1); ; seed++ {
				s.Seed = seed
				draft := s
				if draft.draw(100)+1 <= 45 {
					break
				}
			}
			before := s.View(actor).TotalReputation
			result, err := Execute(s, actor, s.Version, "fight")
			if err != nil {
				t.Fatalf("claim %d, turn %d: %v", claim, turn, err)
			}
			after := result.View(actor).TotalReputation
			if result.Owners[0] != actor || result.View(actor).ClaimableReputation[actor] != claim || before[0]+before[1] != after[0]+after[1] || result.Players[actor].Reputation != s.Players[actor].Reputation-50 || result.Players[1-actor].Reputation != s.Players[1-actor].Reputation+50 {
				t.Fatalf("claim %d, turn %d: before %v, after %v, state %+v", claim, turn, before, after, result)
			}
			s = result
		}
	}
}

func TestOldFreeLocationRemainsUnclaimable(t *testing.T) {
	s := State{Locations: []Space{{Price: 51}}, Owners: []int{0}, FreeLocations: []bool{true}, Players: []Player{{}, {}, {}, {}}, Phase: "end"}
	if s.View(0).ClaimableReputation[0] != 0 {
		t.Fatal("legacy free location has claim value")
	}
	result, err := Execute(s, 0, 0, "end")
	if err != nil || result.View(0).ClaimableReputation[0] != 0 {
		t.Fatal(result, err)
	}
}

func TestCompleteBlockSetDoublesFightLoss(t *testing.T) {
	s := State{
		Locations: []Space{{ID: "blok-a", Price: 301}, {ID: "blok-b", Price: 300}, {ID: "blok-c", Price: 1000}, {ID: "blok-d", Price: 300}},
		Owners:    []int{1, 1, 1, 1}, Players: []Player{{Reputation: 200}, {Reputation: 0}}, Phase: "location",
	}
	if got := s.fightPreview(0, 0, 1).LossCost; got != 122 {
		t.Fatal(got)
	}
	for seed := uint32(1); ; seed++ {
		s.Seed = seed
		draft := s
		if draft.draw(100)+1 > 45 {
			break
		}
	}
	result, err := Execute(s, 0, 0, "fight")
	if err != nil || result.Players[0].Reputation != 78 || result.Players[1].Reputation != 122 {
		t.Fatal(result.Players, err)
	}
	s.Owners[3] = 0
	if got := s.fightPreview(0, 0, 1).LossCost; got != 61 {
		t.Fatal(got)
	}
}

func TestFightOffers(t *testing.T) {
	s := State{
		Players: []Player{{Reputation: 45, Strength: 5, Intelligent: 15}, {Strength: 5, Intelligent: 15}, {}, {}},
		Owners:  []int{1}, Locations: []Space{{Kind: "sports", Price: 150}}, Phase: "location",
		Inventory: []map[string]int{{"action-hak-istimewa": 1, "action-energy-drink": 1, "action-nota-bocor": 1}, {"action-geng-dorm": 1}, {}, {}},
	}
	v := s.View(0)
	hak := v.FightOffers["basic:hak-istimewa"]
	if len(v.FightOffers) != 1 || v.FightEntryCosts["fight"] != 75 || v.FightEntryCosts["basic:hak-istimewa"] != 45 || hak.WinCost != 75 || hak.Chance != 29 {
		t.Fatalf("Hak-only offer: %+v, costs %v", v.FightOffers, v.FightEntryCosts)
	}
	s.Players[0].Reputation = 75
	v = s.View(0)
	drink := v.FightOffers["basic:energy-drink"]
	if drink.AttackerPower != 35 || drink.DefenderPower != 33 || drink.Chance != 49 || v.FightOffers["basic:nota-bocor"].Bonus != 5 {
		t.Fatalf("sports offers: %+v", v.FightOffers)
	}
	if other := s.View(1); other.FightOffers != nil || other.FightEntryCosts != nil {
		t.Fatal("observer received attack choices")
	}
}
