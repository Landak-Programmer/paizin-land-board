package engine_test

import (
	"encoding/json"
	"reflect"
	"testing"

	"paizin.land/board/internal/engine"
)

func TestSessionCardDrawsAndRollback(t *testing.T) {
	rules := gameRules()
	rules.Cards = map[string]engine.Event{
		"global":  reward("global", "Global reward"),
		"heroine": reward("heroine", "Heroine reward"),
		"action":  reward("action", "Action reward"),
	}
	s := start(t, rules)
	first := act(t, s, "roll")
	if !reflect.DeepEqual(first, act(t, s, "roll")) {
		t.Fatal("draw is not deterministic")
	}
	total := 0
	for _, count := range first.DrawCounts {
		total += count
	}
	if total != 1 || len(s.DrawCounts) != 0 {
		t.Fatal("draw counts were not isolated")
	}
	raw, err := json.Marshal(first)
	if err != nil {
		t.Fatal(err)
	}
	var restored engine.State
	if err := json.Unmarshal(raw, &restored); err != nil {
		t.Fatal(err)
	}
	if !reflect.DeepEqual(first, restored) {
		t.Fatal("session snapshot changed")
	}

	bad := s.Catalog["global"]
	bad.Effects = []engine.Effect{{Type: "invalid"}}
	s.Catalog = map[string]engine.Event{"bad": bad}
	before, _ := json.Marshal(s)
	if _, err := engine.Execute(s, 0, 0, "roll"); err == nil {
		t.Fatal("expected failed effect")
	}
	after, _ := json.Marshal(s)
	if string(before) != string(after) {
		t.Fatal("failed draw changed session")
	}
}

func TestGlobalSequenceAndExhaustion(t *testing.T) {
	rules := gameRules()
	rules.Rounds = 10
	first := reward("global", "Global reward")
	first.Title = "First"
	first.GlobalOrder = 1
	second := first
	second.Title = "Second"
	second.GlobalOrder = 2
	rules.Cards = map[string]engine.Event{"z": first, "a": second}
	s := start(t, rules)
	for _, title := range []string{"First", "Second"} {
		s = act(t, s, "roll")
		if s.Log[len(s.Log)-5] != title {
			t.Fatalf("unexpected log: %v", s.Log)
		}
		raw, _ := json.Marshal(s)
		if err := json.Unmarshal(raw, &s); err != nil {
			t.Fatal(err)
		}
		s = act(t, act(t, s, "skip-location"), "end")
	}
	s = act(t, s, "roll")
	if s.DrawCounts["global"] != 2 {
		t.Fatal(s.DrawCounts)
	}
}

func TestActionCardsCanRepeat(t *testing.T) {
	rules := gameRules()
	rules.Rounds = 5
	rules.Cards = map[string]engine.Event{"reward": reward("action", "Action reward")}
	s := start(t, rules)
	for i := 0; i < 2; i++ {
		s = act(t, s, "roll")
		s = act(t, act(t, s, "skip-location"), "end")
	}
	if s.DrawCounts["action"] != 2 {
		t.Fatal(s.DrawCounts)
	}
}

func TestHeroineWeights(t *testing.T) {
	rules := gameRules()
	light := reward("heroine", "Heroine reward")
	light.Title = "Light"
	light.DrawWeight = 1
	heavy := light
	heavy.Title = "Heavy"
	heavy.DrawWeight = 3
	rules.Cards = map[string]engine.Event{"light": light, "heavy": heavy}
	counts := map[string]int{}
	for seed := uint32(1); seed <= 1000; seed++ {
		s, err := engine.New(rules, []string{"Ada", "Lin", "Mo", "Sam"}, seed)
		if err != nil {
			t.Fatal(err)
		}
		s = act(t, s, "roll")
		if s.Roll.Jailed {
			counts["jail"]++
			continue
		}
		counts[s.Log[len(s.Log)-2]]++
	}
	if counts["Heavy"] < 650 || counts["Heavy"] > 850 || counts["jail"]+counts["Light"]+counts["Heavy"] != 1000 {
		t.Fatal(counts)
	}
}

func TestIneligibleGlobalWaits(t *testing.T) {
	rules := gameRules()
	first := reward("global", "Global reward")
	first.Requires.Reputation = 100
	second := reward("global", "Global reward")
	second.GlobalOrder = 1
	rules.Cards = map[string]engine.Event{"first": first, "second": second}
	s := act(t, start(t, rules), "roll")
	if s.DrawCounts["global"] != 0 || s.Players[0].Reputation != 25 {
		t.Fatal(s)
	}
}
