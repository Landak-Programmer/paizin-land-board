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
	if err := db.ProvisionDefaultLocations(); err == nil {
		t.Fatal("expected nonempty catalog to be preserved")
	}
}
