package engine

import "testing"

func TestFightPreview(t *testing.T) {
	s := State{Players: []Player{{Strength: 20, Intelligent: 10}, {Strength: 10, Intelligent: 20}}, Locations: []Space{{Price: 51}}}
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
	s := State{Locations: []Space{{Name: "Arena", Kind: "sports", Price: 51}}, Players: []Player{{Name: "A", Position: 0, Reputation: 25, NonUsableReputation: 100}, {Name: "B"}}, Owners: []int{1}, Phase: "location"}
	if _, err := Execute(s, 0, 0, "fight"); err != ErrInvalid || s.View(0).FightPreview != nil {
		t.Fatal("fight must require 26 usable reputation")
	}
	s.Players[0].Reputation = 26
	for seed := uint32(1); ; seed++ {
		s.Seed = seed
		draft := s
		if draft.draw(100)+1 <= 45 {
			break
		}
	}
	result, err := Execute(s, 0, 0, "fight")
	if err != nil || result.Owners[0] != 0 || result.Players[0].Reputation != 0 || result.Players[1].Reputation != 26 || result.View(0).ClaimableReputation[0] != 26 || result.View(0).TotalReputation[0] != 126 || result.View(0).TotalReputation[1] != 26 {
		t.Fatalf("win: %+v %v", result, err)
	}
	result.Players[0].Reputation = -10
	result.reconcile()
	result, err = Execute(result, 0, result.Version, "surrender:0")
	if err != nil || result.Players[0].Reputation != 16 || result.View(0).TotalReputation[0] != 116 {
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
}

func TestOldFreeLocationRemainsUnclaimable(t *testing.T) {
	s := State{Locations: []Space{{Price: 51}}, Owners: []int{0}, FreeLocations: []bool{true}, Players: []Player{{}}, Phase: "end"}
	if s.View(0).ClaimableReputation[0] != 0 {
		t.Fatal("legacy free location has claim value")
	}
	result, err := Execute(s, 0, 0, "end")
	if err != nil || result.View(0).ClaimableReputation[0] != 0 {
		t.Fatal(result, err)
	}
}
