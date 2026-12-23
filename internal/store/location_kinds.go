package store

// ProvisionLocationKinds installs the shipped defaults without changing existing labels.
func (s *Store) ProvisionLocationKinds() error {
	_, err := s.db.Exec(`INSERT INTO location_kinds (code, label) VALUES
		('academic', 'Academic'), ('sports', 'Sports'), ('neutral', 'Neutral'), ('special', 'Special')
		ON CONFLICT(code) DO NOTHING`)
	return err
}
