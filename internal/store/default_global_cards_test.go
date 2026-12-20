package store_test

import (
	"path/filepath"
	"testing"

	"paizin.land/board/internal/store"
)

func TestProvisionGlobalCardsPreservesEdits(t *testing.T) {
	db, err := store.Open(filepath.Join(t.TempDir(), "game.sqlite"))
	if err != nil {
		t.Fatal(err)
	}
	defer db.Close()
	custom := store.Card{ID: "global-r01", Type: "global", Definition: `{"Title":"Custom"}`}
	if err := db.ProvisionActionCards([]store.Card{custom}); err != nil {
		t.Fatal(err)
	}
	for range 2 {
		if err := db.ProvisionActionCards(store.DefaultGlobalCards()); err != nil {
			t.Fatal(err)
		}
	}
	cards, err := db.ActionCards()
	if err != nil {
		t.Fatal(err)
	}
	if len(cards) != 56 {
		t.Fatalf("got %d cards", len(cards))
	}
	for _, card := range cards {
		if card.ID == custom.ID && card.Definition != custom.Definition {
			t.Fatal("overwrote operator edit")
		}
	}
}
