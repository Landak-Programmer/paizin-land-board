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

func TestFightLossAndReconciliation(t *testing.T) {
	s := State{Locations: []Space{{Name: "Arena", Kind: "sports", Price: 51}, {Name: "Claim", Price: 20}}, Players: []Player{{Name: "A", Position: 0, Reputation: 0, Strength: -100}, {Name: "B"}}, Owners: []int{1, 0}, Phase: "location", Seed: 2}
	// Find a deterministic losing roll.
	for seed := uint32(1); ; seed++ {
		s.Seed = seed
		draft := s
		if draft.draw(100)+1 > 15 {
			break
		}
	}
	v := s.View(0)
	if v.FightPreview == nil || v.FightPreview.Chance != 15 {
		t.Fatal(v.FightPreview)
	}
	result, err := Execute(s, 0, s.Version, "fight")
	if err != nil || result.Phase != "reconcile" || result.PendingDebts[0] != 11 || result.Players[1].Reputation != 11 || result.Owners[0] != 1 {
		t.Fatalf("%+v %v", result, err)
	}
	result, err = Execute(result, 0, result.Version, "surrender:1")
	if err != nil || result.Players[0].Reputation != 9 || result.Phase != "end" {
		t.Fatalf("%+v %v", result, err)
	}
}
