package engine_test

import (
	"encoding/json"
	"reflect"
	"testing"

	"paizin.land/board/internal/content"
	"paizin.land/board/internal/engine"
)

func TestSessionCardDrawsAndRollback(t *testing.T) {
	rules := content.Campus()
	s := start(t, rules)
	s.Catalog = map[string]engine.Event{}
	for _, id := range []string{"assembly", "festival", "study", "graduation"} {
		card := rules.Cards[id]
		if card.Category == "personal" {
			card.Category = "action"
		}
		s.Catalog[id] = card
	}
	s.DrawCounts = map[string]int{}
	first := act(t, s, rules, "roll")
	if !reflect.DeepEqual(first, act(t, s, rules, "roll")) {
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

	bad := s.Catalog["assembly"]
	bad.Effects = []engine.Effect{{Type: "invalid"}}
	s.Catalog = map[string]engine.Event{"assembly": bad, "graduation": s.Catalog["graduation"]}
	before, _ := json.Marshal(s)
	if _, err := engine.Execute(s, rules, 0, 0, "roll"); err == nil {
		t.Fatal("expected failed effect")
	}
	after, _ := json.Marshal(s)
	if string(before) != string(after) {
		t.Fatal("failed draw changed session")
	}
}
