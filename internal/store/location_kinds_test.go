package store

import (
	"database/sql"
	"errors"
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
		kind, err := s.LocationKind(code)
		if err != nil || kind.Code != code || kind.Label != label {
			t.Fatalf("kind %s: %+v, %v", code, kind, err)
		}
	}
	if _, err := s.LocationKind("unknown"); !errors.Is(err, sql.ErrNoRows) {
		t.Fatalf("missing kind: %v", err)
	}
	if _, err := s.db.Exec("UPDATE location_kinds SET label = 'Study' WHERE code = 'academic'"); err != nil {
		t.Fatal(err)
	}
	if err := s.ProvisionLocationKinds(); err != nil {
		t.Fatal(err)
	}
	kind, err := s.LocationKind("academic")
	if err != nil || kind.Label != "Study" {
		t.Fatalf("preserving label: %+v, %v", kind, err)
	}
	var count int
	if err := s.db.QueryRow("SELECT COUNT(*) FROM location_kinds").Scan(&count); err != nil || count != 4 {
		t.Fatalf("count %d: %v", count, err)
	}
}
