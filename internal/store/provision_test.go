package store_test

import (
	"path/filepath"
	"testing"

	"paizin.land/board/internal/store"
)

func TestServerPreservesExistingCatalogs(t *testing.T) {
	path := filepath.Join(t.TempDir(), "game.sqlite")
	db, err := store.Open(path)
	if err != nil {
		t.Fatal(err)
	}
	custom := store.Card{ID: "custom", Type: "action", Definition: "{}"}
	if err := db.ProvisionActionCards([]store.Card{custom}); err != nil {
		t.Fatal(err)
	}
	if err := db.Close(); err != nil {
		t.Fatal(err)
	}

	db, err = store.OpenServer(path)
	if err != nil {
		t.Fatal(err)
	}
	defer db.Close()
	cards, err := db.ActionCards()
	if err != nil || len(cards) != 1 || cards[0] != custom {
		t.Fatalf("existing catalog changed: %v, %v", cards, err)
	}
}
