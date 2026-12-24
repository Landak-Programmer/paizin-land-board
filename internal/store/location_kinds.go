package store

import "database/sql"

// ProvisionLocationKinds installs the shipped defaults without changing existing labels.
func (s *Store) ProvisionLocationKinds() error {
	return s.provision(provisionLocationKinds)
}

func provisionLocationKinds(tx *sql.Tx) error {
	_, err := tx.Exec(`INSERT INTO location_kinds (code, label) VALUES
		('academic', 'Academic'), ('sports', 'Sports'), ('neutral', 'Neutral'), ('special', 'Special')
		ON CONFLICT(code) DO NOTHING`)
	return err
}
