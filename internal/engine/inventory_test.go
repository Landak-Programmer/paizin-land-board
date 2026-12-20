package engine_test

import (
	"encoding/json"
	"testing"

	"paizin.land/board/internal/engine"
)

func TestInventoryEffectsAndIsolation(t *testing.T) {
	rules := gameRules()
	card := reward("action", "Supplies")
	card.Effects = []engine.Effect{{Type: "inventory", Item: "key", Amount: 3}, {Type: "inventory", Item: "key", Amount: -1}}
	rules.Cards = map[string]engine.Event{"supplies": card}
	original := start(t, rules)
	next := act(t, original, "roll")
	if next.View(0).Inventory["key"] != 2 || len(next.View(1).Inventory) != 0 || len(original.Inventory) != 0 {
		t.Fatal("inventory is not isolated")
	}
	view := next.View(0)
	view.Inventory["key"] = 99
	if next.View(0).Inventory["key"] != 2 {
		t.Fatal("view changed inventory")
	}
	raw, err := json.Marshal(next)
	if err != nil {
		t.Fatal(err)
	}
	var restored engine.State
	if err := json.Unmarshal(raw, &restored); err != nil {
		t.Fatal(err)
	}
	if restored.View(0).Inventory["key"] != 2 || len(restored.View(1).Inventory) != 0 {
		t.Fatal("inventory did not persist privately")
	}
	card.Effects = append(card.Effects, engine.Effect{Type: "inventory"})
	original.Catalog["supplies"] = card
	if _, err := engine.Execute(original, 0, 0, "roll"); err == nil || len(original.Inventory) != 0 {
		t.Fatal("failed command changed inventory")
	}
	card.Effects = []engine.Effect{{Type: "inventory", Item: "key", Amount: -9}}
	next.Catalog["supplies"] = card
	next.Phase = "roll"
	removed := act(t, next, "roll")
	if len(removed.View(0).Inventory) != 0 || next.View(0).Inventory["key"] != 2 {
		t.Fatal("removal changed source or left items")
	}
}

func TestSummonKamalSavedInventory(t *testing.T) {
	r := gameRules()
	r.Board = []engine.Space{{ID: "bilik-saka", Price: 5}}
	s := start(t, r)
	s.Inventory = make([]map[string]int, len(s.Players))
	s.Inventory[0] = map[string]int{"summon-khalid": 2}
	s = act(t, s, "roll")
	v := s.View(0)
	if v.Inventory["summon-kamal"] != 3 || v.Inventory["summon-khalid"] != 0 || v.InventoryNames["summon-kamal"] != "Summon Kamal" {
		t.Fatalf("unexpected inventory %v, names %v", v.Inventory, v.InventoryNames)
	}
	if s.Inventory[0]["summon-khalid"] != 2 || s.Inventory[0]["summon-kamal"] != 1 {
		t.Fatal("view changed saved holdings")
	}
}
