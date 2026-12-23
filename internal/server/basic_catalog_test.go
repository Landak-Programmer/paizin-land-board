package server

import (
	"encoding/json"
	"strings"
	"testing"

	"paizin.land/board/internal/engine"
	"paizin.land/board/internal/store"
)

func TestDefaultBasicCatalogIsSupported(t *testing.T) {
	for _, card := range store.DefaultActionCards() {
		var event engine.Event
		if err := json.Unmarshal([]byte(card.Definition), &event); err != nil {
			t.Fatal(err)
		}
		if !supportedCard(event) || (event.ActionMode != "" && !engine.SupportedBasicCard(card.ID, event.ActionMode)) {
			t.Errorf("unsupported card %s", card.ID)
		}
	}
}

func TestRejectInvalidCardDefinitions(t *testing.T) {
	for _, definition := range []string{
		`{"Category":"action","Title":"Reward","Target":"self","Requires":{"House":"red"}}`,
		`{"Category":"action","Title":"Reward","Target":"self","Effects":[{"Type":"unknown"}]}`,
		`{"Category":"action","Title":"Reward","Target":"self"} {}`,
	} {
		db, err := store.Open(":memory:")
		if err != nil {
			t.Fatal(err)
		}
		t.Cleanup(func() { db.Close() })
		if err := db.ProvisionActionCards([]store.Card{{ID: "invalid-reward", Type: "action", Definition: definition}}); err != nil {
			t.Fatal(err)
		}
		srv := service{db: db}
		if _, err := srv.roomRules(); err == nil || !strings.Contains(err.Error(), "invalid-reward") {
			t.Fatalf("expected card error for %s, got %v", definition, err)
		}
	}
}
