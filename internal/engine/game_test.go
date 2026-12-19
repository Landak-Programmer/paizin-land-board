package engine_test

import (
	"encoding/json"
	"reflect"
	"testing"

	"paizin.land/board/internal/engine"
)

func start(t *testing.T, r engine.Rules) engine.State {
	t.Helper()
	s, err := engine.New(r, []string{"Ada", "Lin", "Mo", "Sam"}, 1)
	if err != nil {
		t.Fatal(err)
	}
	return s
}

func act(t *testing.T, s engine.State, id string) engine.State {
	t.Helper()
	n, err := engine.Execute(s, s.Active, s.Version, id)
	if err != nil {
		t.Fatal(err)
	}
	return n
}

func gameRules() engine.Rules {
	r := engine.Rules{Rounds: 4, StartingReputation: 5}
	for _, name := range []string{"North", "East", "South", "West", "Center"} {
		r.Board = append(r.Board, engine.Space{Name: name, Kind: "neutral", Price: 5})
	}
	return r
}

func reward(category, title string) engine.Event {
	card := engine.Event{Category: category, Title: title, Target: "self",
		Effects: []engine.Effect{{Type: "reputation", Amount: 1}}}
	if category == "global" {
		card.Target = "all"
	}
	return card
}

func choiceCard() engine.Event {
	return engine.Event{Category: "action", Title: "Choose a reward", Target: "self",
		Choices: []engine.Choice{
			{ID: "accept", Label: "Accept", Effects: []engine.Effect{{Type: "reputation", Amount: 1}}},
			{ID: "costly", Label: "Costly", Requires: engine.Requirement{Reputation: 30}},
		}}
}

func TestSeededTurn(t *testing.T) {
	r := gameRules()
	s := start(t, r)
	if s.Active != 0 || s.Phase != "roll" || s.Players[0].Reputation != 5 {
		t.Fatal(s)
	}
	n := act(t, s, "roll")
	if !reflect.DeepEqual(n, act(t, start(t, r), "roll")) || n.Roll.Distance != 5 || n.Players[0].Position != 0 || n.Players[0].Reputation != 25 || n.Players[1].Reputation != 5 {
		t.Fatal(n)
	}
	if !reflect.DeepEqual(s, start(t, r)) || n.Phase != "location" || len(n.DrawCounts) != 0 || act(t, act(t, n, "skip-location"), "end").Active != 1 {
		t.Fatal("turn ownership or mutation")
	}
}

func TestStartingStats(t *testing.T) {
	s := start(t, gameRules())
	for _, p := range s.View(0).Players {
		if p.Strength != 10 || p.Intelligent != 10 {
			t.Fatalf("unexpected starting stats for %s: %+v", p.Name, p)
		}
	}
	raw, err := json.Marshal(s)
	if err != nil {
		t.Fatal(err)
	}
	var restored engine.State
	if err := json.Unmarshal(raw, &restored); err != nil {
		t.Fatal(err)
	}
	if !reflect.DeepEqual(s.Players, restored.Players) {
		t.Fatal("player stats did not survive snapshot serialization")
	}
}

func TestRejectAndRollback(t *testing.T) {
	r := gameRules()
	bad := reward("global", "Invalid reward")
	bad.Effects = append(bad.Effects, engine.Effect{Type: "inventory"})
	r.Cards = map[string]engine.Event{"bad": bad}
	s := start(t, r)
	for _, x := range []struct {
		actor, version int
		id             string
	}{{1, 0, "roll"}, {0, 1, "roll"}, {0, 0, "end"}, {0, 0, "roll:6"}} {
		if _, err := engine.Execute(s, x.actor, x.version, x.id); err != engine.ErrInvalid {
			t.Fatal(x)
		}
	}
	if _, err := engine.Execute(s, 0, 0, "roll"); err == nil || !reflect.DeepEqual(s, start(t, r)) {
		t.Fatal("partial transaction")
	}
}

func TestDecisionAndEligibility(t *testing.T) {
	r := gameRules()
	r.Cards = map[string]engine.Event{"decision": choiceCard()}
	s := act(t, start(t, r), "roll")
	raw, err := json.Marshal(s)
	if err != nil {
		t.Fatal(err)
	}
	if err := json.Unmarshal(raw, &s); err != nil {
		t.Fatal(err)
	}
	if s.Phase != "choose" || len(s.View(0).Actions) != 1 || len(s.View(1).Actions) != 0 {
		t.Fatal(s)
	}
	if _, err := engine.Execute(s, 0, s.Version, "choose:costly"); err != engine.ErrInvalid {
		t.Fatal(err)
	}
	s = act(t, s, "choose:accept")
	if s.Players[0].Reputation != 26 || s.Owners[4] != -1 {
		t.Fatal(s)
	}
}

func TestScoreAfterLastRound(t *testing.T) {
	r := gameRules()
	r.Rounds = 1
	s := start(t, r)
	for _, cmd := range []string{"roll", "skip-location", "end", "roll", "skip-location", "end", "roll", "skip-location", "end", "roll", "skip-location", "end"} {
		s = act(t, s, cmd)
	}
	if s.Phase != "finished" || !reflect.DeepEqual(s.Winners, []int{0, 1, 2, 3}) {
		t.Fatal(s)
	}
}

func TestNonUsableReputationCountsForScore(t *testing.T) {
	r := gameRules()
	r.Rounds = 1
	s := start(t, r)
	s.Players[0].NonUsableReputation = 100
	for _, cmd := range []string{"roll", "skip-location", "end", "roll", "skip-location", "end", "roll", "skip-location", "end", "roll", "skip-location", "end"} {
		s = act(t, s, cmd)
	}
	if !reflect.DeepEqual(s.Winners, []int{0}) {
		t.Fatal(s.Winners)
	}
}
