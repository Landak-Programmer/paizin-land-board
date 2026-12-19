package store_test

import (
	"errors"
	"path/filepath"
	"testing"

	"paizin.land/board/internal/store"
)

func TestPlayerChoicesRequireAllCategories(t *testing.T) {
	db, err := store.Open(filepath.Join(t.TempDir(), "game.sqlite"))
	if err != nil {
		t.Fatal(err)
	}
	defer db.Close()
	if _, err := db.PlayerChoices(); !errors.Is(err, store.ErrEmptyPlayerChoices) {
		t.Fatal(err)
	}
	choices := []store.PlayerChoice{{Category: "ability", ID: "a", Name: "Ability"}, {Category: "house", ID: "h", Name: "House"}, {Category: "class", ID: "c", Name: "Class"}}
	if err := db.ProvisionPlayerChoices(choices); err != nil {
		t.Fatal(err)
	}
	got, err := db.PlayerChoices()
	if err != nil || len(got) != 3 {
		t.Fatal(got, err)
	}
}
