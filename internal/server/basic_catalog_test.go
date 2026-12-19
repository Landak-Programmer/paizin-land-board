package server

import (
	"encoding/json"
	"paizin.land/board/internal/engine"
	"paizin.land/board/internal/store"
	"testing"
)

func TestDefaultBasicCatalogIsSupported(t *testing.T) {
	for _, card := range store.DefaultActionCards() {
		var event engine.Event
		if err := json.Unmarshal([]byte(card.Definition), &event); err != nil {
			t.Fatal(err)
		}
		if !supportedCard(event, card.Definition) || (event.ActionMode != "" && !engine.SupportedBasicCard(card.ID, event.ActionMode)) {
			t.Errorf("unsupported card %s", card.ID)
		}
	}
}
