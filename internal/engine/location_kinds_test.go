package engine

import "testing"

func TestLocationKindsHaveNoPerks(t *testing.T) {
	for _, code := range []string{"academic", "sports", "neutral"} {
		if perks := LocationPerks(code); len(perks) != 0 {
			t.Fatalf("%s has perks: %v", code, perks)
		}
	}
}
