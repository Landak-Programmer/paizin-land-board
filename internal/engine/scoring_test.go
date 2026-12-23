package engine

import (
	"reflect"
	"testing"
)

func TestFinalScoreIncludesClaimableReputation(t *testing.T) {
	for _, tc := range []struct {
		name    string
		owners  []int
		claims  []int
		players []Player
		totals  []int
		winners []int
	}{
		{"non-usable determines winner", []int{-1}, []int{0}, []Player{{NonUsableReputation: 100}, {}}, []int{100, 0}, []int{0}},
		{"claim determines winner", []int{0}, []int{300}, []Player{{Reputation: 700}, {Reputation: 900}}, []int{1000, 900}, []int{0}},
		{"claim creates tie", []int{0}, []int{300}, []Player{{Reputation: 700}, {Reputation: 900, NonUsableReputation: 100}}, []int{1000, 1000}, []int{0, 1}},
		{"negative and non-usable", []int{0}, []int{20}, []Player{{Reputation: -30, NonUsableReputation: 5}, {Reputation: -10}}, []int{-5, -10}, []int{0}},
		{"free acquisition", []int{0}, []int{0}, []Player{{Reputation: 10}, {Reputation: 20}}, []int{10, 20}, []int{1}},
	} {
		t.Run(tc.name, func(t *testing.T) {
			s := State{Players: append(tc.players, Player{Reputation: -1000}, Player{Reputation: -1000}), Owners: tc.owners, Locations: []Space{{Price: 300}}, ClaimValues: tc.claims, Phase: "end", Round: 1, Active: 3}
			if got := s.View(0).TotalReputation; !reflect.DeepEqual(got, append(tc.totals, -1000, -1000)) {
				t.Fatalf("totals %v, want %v", got, append(tc.totals, -1000, -1000))
			}
			s.finishGame()
			if !reflect.DeepEqual(s.Winners, tc.winners) {
				t.Fatalf("winners %v, want %v", s.Winners, tc.winners)
			}
		})
	}
}
