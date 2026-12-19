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

func TestGlobalSequenceAndExhaustion(t *testing.T) {
	rules := content.Campus()
	rules.Rounds = 10
	first := rules.Cards["assembly"]
	first.Title = "First"
	first.GlobalOrder = 1
	second := first
	second.Title = "Second"
	second.GlobalOrder = 2
	rules.SessionCatalog = map[string]engine.Event{"z": first, "a": second, "graduation": rules.Cards["graduation"]}
	s := start(t, rules)
	for _, title := range []string{"First", "Second"} {
		s = act(t, s, rules, "roll")
		if s.Log[len(s.Log)-3] != title {
			t.Fatalf("unexpected log: %v", s.Log)
		}
		raw, _ := json.Marshal(s)
		if err := json.Unmarshal(raw, &s); err != nil {
			t.Fatal(err)
		}
		s = act(t, s, rules, "end")
	}
	s = act(t, s, rules, "roll")
	if s.DrawCounts["global"] != 2 {
		t.Fatal(s.DrawCounts)
	}
}

func TestActionCardsCanRepeat(t *testing.T) {
	rules := content.Campus()
	rules.Rounds = 5
	card := rules.Cards["study"]
	card.Category = "action"
	rules.SessionCatalog = map[string]engine.Event{"study": card, "graduation": rules.Cards["graduation"]}
	s := start(t, rules)
	for i := 0; i < 2; i++ {
		s = act(t, s, rules, "roll")
		s = act(t, s, rules, "end")
	}
	if s.DrawCounts["action"] != 2 {
		t.Fatal(s.DrawCounts)
	}
}

func TestHeroineWeights(t *testing.T) {
	rules := content.Campus()
	light := rules.Cards["festival"]
	light.Title = "Light"
	light.DrawWeight = 1
	heavy := light
	heavy.Title = "Heavy"
	heavy.DrawWeight = 3
	rules.SessionCatalog = map[string]engine.Event{"light": light, "heavy": heavy, "graduation": rules.Cards["graduation"]}
	counts := map[string]int{}
	for seed := uint32(1); seed <= 1000; seed++ {
		s, err := engine.New(rules, []string{"Ada", "Lin"}, seed)
		if err != nil {
			t.Fatal(err)
		}
		s = act(t, s, rules, "roll")
		counts[s.Log[len(s.Log)-2]]++
	}
	if counts["Heavy"] < 650 || counts["Heavy"] > 850 || counts["Light"]+counts["Heavy"] != 1000 {
		t.Fatal(counts)
	}
}

func TestIneligibleGlobalWaits(t *testing.T) {
	rules := content.Campus()
	first := rules.Cards["assembly"]
	first.Requires.Reputation = 100
	second := rules.Cards["assembly"]
	second.GlobalOrder = 1
	rules.SessionCatalog = map[string]engine.Event{"first": first, "second": second, "graduation": rules.Cards["graduation"]}
	s := act(t, start(t, rules), rules, "roll")
	if s.DrawCounts["global"] != 0 || s.Players[0].Reputation != 5 {
		t.Fatal(s)
	}
}
