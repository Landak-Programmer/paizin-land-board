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
		"action": reward("Action reward"),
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

	bad := s.Catalog["action"]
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

func TestActionCardsCanRepeat(t *testing.T) {
	rules := gameRules()
	rules.Cards = map[string]engine.Event{"reward": reward("Action reward")}
	s := start(t, rules)
	for i := 0; i < 2; i++ {
		s = act(t, s, "roll")
		s = act(t, act(t, s, "skip-location"), "end")
	}
	if s.DrawCounts["action"] != 2 {
		t.Fatal(s.DrawCounts)
	}
}

func TestGlobalCardsRequireCalendarType(t *testing.T) {
	r := gameRules()
	r.Cards = map[string]engine.Event{"event": {Category: "global", Target: "all", Title: "Event"}}
	if engine.ValidateRules(r) == nil {
		t.Fatal("accepted untyped global event")
	}
}
