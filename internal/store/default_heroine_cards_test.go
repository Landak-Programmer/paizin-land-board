package store

import (
	"encoding/json"
	"slices"
	"strings"
	"testing"

	"paizin.land/board/internal/engine"
)

func TestDefaultHeroineCards(t *testing.T) {
	want := map[string]struct {
		class, house, item                                         string
		strength, intelligence, heart5Strength, heart5Intelligence int
	}{
		"yaz":   {"Budi", "Pahlawan", "pensil", 0, 15, 0, 20},
		"alyaa": {"Usaha", "Panglima", "bola", 15, 0, 20, 0},
		"roze":  {"Jaya", "Pendekar", "buku-nota", 0, 15, 0, 20},
		"honey": {"Maju", "Pewira", "nasi-goreng", 15, 0, 20, 0},
	}
	locations := map[string][]string{"yaz": {"sports", "bilik-kaunseling"}, "alyaa": {"academic", "dobi"}, "roze": {"sports", "dataran-perhimpunan"}, "honey": {"academic", "bilik-band"}}
	cards := DefaultHeroineCards()
	if len(cards) != 18 {
		t.Fatal(len(cards))
	}
	for _, card := range cards {
		var event engine.Event
		if err := json.Unmarshal([]byte(card.Definition), &event); err != nil {
			t.Fatal(err)
		}
		if event.Category != card.Type {
			t.Fatalf("%s category mismatch", card.ID)
		}
		if card.Type != "heroine" {
			t.Fatal(card.ID)
		}
		if event.HeroineMode != "meet" {
			continue
		}
		w, ok := want[event.Heroine]
		if !ok || event.HeroineConfig == nil {
			t.Fatalf("unexpected heroine %s", event.Heroine)
		}
		h := event.HeroineConfig
		for _, got := range [][]string{h.Heart3Locations, h.Heart4Locations, h.Heart5Locations} {
			if !slices.Equal(got, locations[event.Heroine]) {
				t.Errorf("incorrect locations for %s: %v", event.Heroine, got)
			}
		}
		if event.DrawWeight != 2 || h.HouseModifiers[strings.ToLower(w.house)] != 1 || h.ClassModifiers[strings.ToLower(w.class)] != 1 {
			t.Errorf("incorrect draw weights for %s", event.Heroine)
		}
		if h.Class != w.class || h.House != w.house || h.Heart4Item != w.item || h.Heart4ItemCount != 2 || h.Strength != w.strength || h.Intelligence != w.intelligence || h.Heart5Strength != w.heart5Strength || h.Heart5Intelligence != w.heart5Intelligence {
			t.Errorf("incorrect requirements for %s: %+v", event.Heroine, h)
		}
		delete(want, event.Heroine)
	}
	if len(want) != 0 {
		t.Fatalf("missing heroines: %v", want)
	}
}
