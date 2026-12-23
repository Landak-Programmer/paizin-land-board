package store

import (
	"path/filepath"
	"testing"
)

func TestLocationKinds(t *testing.T) {
	s, err := Open(filepath.Join(t.TempDir(), "test.sqlite"))
	if err != nil {
		t.Fatal(err)
	}
	defer s.Close()
	if err := s.ProvisionLocationKinds(); err != nil {
		t.Fatal(err)
	}
	for code, label := range map[string]string{"academic": "Academic", "sports": "Sports", "neutral": "Neutral", "special": "Special"} {
		var got string
		if err := s.db.QueryRow("SELECT label FROM location_kinds WHERE code=?", code).Scan(&got); err != nil || got != label {
			t.Fatalf("kind %s: %q, %v", code, got, err)
		}
	}
	if _, err := s.db.Exec("UPDATE location_kinds SET label = 'Study' WHERE code = 'academic'"); err != nil {
		t.Fatal(err)
	}
	if err := s.ProvisionLocationKinds(); err != nil {
		t.Fatal(err)
	}
	var label string
	if err := s.db.QueryRow("SELECT label FROM location_kinds WHERE code='academic'").Scan(&label); err != nil || label != "Study" {
		t.Fatalf("preserving label: %q, %v", label, err)
	}
	var count int
	if err := s.db.QueryRow("SELECT COUNT(*) FROM location_kinds").Scan(&count); err != nil || count != 4 {
		t.Fatalf("count %d: %v", count, err)
	}
}
