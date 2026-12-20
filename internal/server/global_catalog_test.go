package server

import (
	"encoding/json"
	"testing"

	"paizin.land/board/internal/engine"
	"paizin.land/board/internal/store"
)

func TestShippedGlobalCatalog(t *testing.T) {
	global := store.DefaultGlobalCards()
	if len(global) != 56 {
		t.Fatalf("got %d global cards", len(global))
	}
	cards := map[string]engine.Event{}
	for _, row := range append(append(global, store.DefaultActionCards()...), store.DefaultHeroineCards()...) {
		if _, exists := cards[row.ID]; exists {
			t.Fatalf("duplicate card %s", row.ID)
		}
		var card engine.Event
		if err := json.Unmarshal([]byte(row.Definition), &card); err != nil {
			t.Fatal(err)
		}
		if !supportedCard(card, row.Definition) {
			t.Fatalf("unsupported card %s", row.ID)
		}
		if card.Category == "global" && card.Description == "" {
			t.Fatalf("missing description on %s", row.ID)
		}
		cards[row.ID] = card
	}
	rules := engine.Rules{Rounds: 25, RequireGlobalCalendar: true, Cards: cards}
	for _, loc := range store.DefaultLocations() {
		rules.Board = append(rules.Board, engine.Space{ID: loc.ID, Name: loc.Name, Kind: loc.Kind, Price: loc.Price})
	}
	if _, err := engine.New(rules, []string{"a", "b", "c", "d"}, 1); err != nil {
		t.Fatal(err)
	}
}
