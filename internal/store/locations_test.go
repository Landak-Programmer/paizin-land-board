package store_test

import (
	"path/filepath"
	"testing"

	"paizin.land/board/internal/store"
)

func TestLocationProvisionPreservesExisting(t *testing.T) {
	db, err := store.Open(filepath.Join(t.TempDir(), "game.sqlite"))
	if err != nil {
		t.Fatal(err)
	}
	defer db.Close()
	first := []store.Location{{ID: "gate", Name: "Gate", Kind: "neutral", Position: 0, Price: 5}}
	if err := db.ProvisionLocations(first); err != nil {
		t.Fatal(err)
	}
	first[0].Price = 20
	if err := db.ProvisionLocations(first); err != nil {
		t.Fatal(err)
	}
	got, err := db.Locations()
	if err != nil || len(got) != 1 || got[0].Price != 5 {
		t.Fatal(got, err)
	}
}

func TestDefaultLocations(t *testing.T) {
	db, err := store.Open(filepath.Join(t.TempDir(), "game.sqlite"))
	if err != nil {
		t.Fatal(err)
	}
	defer db.Close()
	if err := db.ProvisionDefaultLocations(); err != nil {
		t.Fatal(err)
	}
	locations, err := db.Locations()
	if err != nil || len(locations) != 40 || locations[0].ID != "gate" || locations[0].Price != 0 || locations[39].Name != "Dewan" {
		t.Fatal(locations, err)
	}
	kinds := map[string]string{
		"gate": "special", "dm": "special", "grand-stand": "special", "bilik-disiplin": "special",
		"bilik-gym": "sports", "padang-sahara": "sports", "court-basketball": "sports", "padang-oasis": "sports",
		"blok-oren": "academic", "makmal-sains": "academic", "library": "academic", "bilik-robotik": "academic",
	}
	for _, location := range locations {
		want := kinds[location.ID]
		if want == "" {
			want = "neutral"
		}
		if location.Kind != want {
			t.Errorf("%s: kind = %q, want %q", location.ID, location.Kind, want)
		}
	}
	if err := db.ProvisionDefaultLocations(); err == nil {
		t.Fatal("expected nonempty catalog to be preserved")
	}
}
