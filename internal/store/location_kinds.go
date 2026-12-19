package store

// LocationKind is a database-backed location classification.
type LocationKind struct {
	Code  string
	Label string
}

// ProvisionLocationKinds installs the shipped defaults without changing existing labels.
func (s *Store) ProvisionLocationKinds() error {
	_, err := s.db.Exec(`INSERT INTO location_kinds (code, label) VALUES
		('academic', 'Academic'), ('sports', 'Sports'), ('neutral', 'Neutral'), ('special', 'Special')
		ON CONFLICT(code) DO NOTHING`)
	return err
}

// LocationKind returns sql.ErrNoRows when the code is absent.
func (s *Store) LocationKind(code string) (LocationKind, error) {
	var kind LocationKind
	err := s.db.QueryRow("SELECT code, label FROM location_kinds WHERE code = ?", code).Scan(&kind.Code, &kind.Label)
	return kind, err
}
