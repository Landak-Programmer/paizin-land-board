package store_test

import (
	"encoding/json"
	"errors"
	"path/filepath"
	"strings"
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

func TestDefaultPlayerChoicesMatchHeroines(t *testing.T) {
	db, err := store.Open(filepath.Join(t.TempDir(), "game.sqlite"))
	if err != nil {
		t.Fatal(err)
	}
	defer db.Close()
	if err := db.ProvisionPlayerChoices([]store.PlayerChoice{{Category: "ability", ID: "a", Name: "Ability"}, {Category: "house", ID: "pahlawan", Name: "Custom"}}); err != nil {
		t.Fatal(err)
	}
	for i := 0; i < 2; i++ {
		if err := db.ProvisionPlayerChoices(store.DefaultPlayerChoices()); err != nil {
			t.Fatal(err)
		}
	}
	choices, err := db.PlayerChoices()
	if err != nil {
		t.Fatal(err)
	}
	if len(choices) != 19 {
		t.Fatalf("got %d choices, want 19", len(choices))
	}
	byID := map[string]string{}
	for _, choice := range choices {
		byID[choice.Category+":"+choice.ID] = choice.Name
	}
	if byID["house:pahlawan"] != "Custom" {
		t.Fatal("provisioning overwrote an existing choice")
	}
	for _, card := range store.DefaultHeroineCards() {
		if card.Type != "heroine" {
			continue
		}
		var definition struct {
			HeroineConfig *struct{ House, Class string }
		}
		if err := json.Unmarshal([]byte(card.Definition), &definition); err != nil {
			t.Fatal(err)
		}
		if definition.HeroineConfig == nil {
			continue
		}
		for category, name := range map[string]string{"house": definition.HeroineConfig.House, "class": definition.HeroineConfig.Class} {
			if byID[category+":"+strings.ToLower(name)] == "" {
				t.Errorf("%s: missing %s %q", card.ID, category, name)
			}
		}
	}
}
