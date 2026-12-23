package engine

import "testing"

func TestBotValuesClaimAndFinalStandings(t *testing.T) {
	// At equal power a fight has a 45% chance of winning. Paying costs
	// ten, a loss costs twenty and a win transfers the claim for fifty.
	s := State{Phase: "location", Players: []Player{{Reputation: 130}, {}, {}, {}},
		Locations: []Space{{ID: "arena", Price: 100}}, Owners: []int{1}, ClaimValues: []int{100}}
	if got := BotCommand(s.View(0)); got != "fight" {
		t.Fatalf("valuable takeover: %s", got)
	}
	s.ClaimValues[0] = 25
	if got := BotCommand(s.View(0)); got != "pay" {
		t.Fatalf("discounted claim: %s", got)
	}
	s.ClaimValues[0] = 100
	s.DrawCounts = map[string]int{"global": 24}
	if got := BotCommand(s.View(0)); got != "pay" {
		t.Fatalf("payment preserves lead: %s", got)
	}
	s.Players[0].Reputation = 80
	if got := BotCommand(s.View(0)); got != "fight" {
		t.Fatalf("trailing with a chance to win: %s", got)
	}
}

func TestBotPlansMovementWithoutSeeingDiceSeed(t *testing.T) {
	s := State{Phase: "movement", Players: []Player{{Position: 4}, {}, {}, {}},
		Locations: make([]Space, 10), Owners: make([]int, 10), ClaimValues: make([]int, 10),
		Inventory: []map[string]int{{"action-kasut-sukan": 1}}, Roll: MovementRoll{Distance: 2}}
	s.Locations[0].ID = "gate"
	for _, seed := range []uint32{1, 105, 21582} {
		s.Seed = seed
		s.ReverseMovement = false
		if got := BotCommand(s.View(0)); got != "move:continue" {
			t.Fatalf("saved shoes: %s", got)
		}
		s.ReverseMovement = true
		if got := BotCommand(s.View(0)); got != "move:kasut-sukan" {
			t.Fatalf("reverse across Gate: %s", got)
		}
	}
}

func TestBotChoosesTrainingBeforeExam(t *testing.T) {
	s := State{Phase: "choose", Players: []Player{{Intelligent: 18}, {}, {}, {}},
		Pending: &Decision{Card: "event"}, DrawCounts: map[string]int{"global": 20},
		Catalog: map[string]Event{"event": {Choices: []Choice{
			{ID: "cash", Effects: []Effect{{Type: "reputation", Amount: 50}}},
			{ID: "train", Effects: []Effect{{Type: "intelligence", Amount: 2}}},
			{ID: "locked", Requires: Requirement{Reputation: 100}, Effects: []Effect{{Type: "reputation", Amount: 500}}},
		}}}}
	v := s.View(0)
	if len(v.OfferedEffects) != 2 || len(s.View(1).OfferedEffects) != 0 {
		t.Fatal("exposed unavailable choices")
	}
	if got := BotCommand(v); got != "choose:train" {
		t.Fatal(got)
	}
	v.OfferedEffects["choose:cash"][0][0].Amount = 0
	s.DrawCounts["global"] = 24
	if got := BotCommand(s.View(0)); got != "choose:cash" {
		t.Fatal(got)
	}
}
