package store

import "errors"

type Location struct {
	ID, Name, Kind  string
	Position, Price int
}

func (s *Store) ProvisionLocations(locations []Location) error {
	tx, err := s.db.Begin()
	if err != nil {
		return err
	}
	defer tx.Rollback()
	for _, location := range locations {
		if _, err = tx.Exec(`INSERT INTO locations(id,position,name,kind,price) VALUES(?,?,?,?,?) ON CONFLICT DO NOTHING`, location.ID, location.Position, location.Name, location.Kind, location.Price); err != nil {
			return err
		}
	}
	return tx.Commit()
}

func (s *Store) Locations() ([]Location, error) {
	rows, err := s.db.Query(`SELECT id,position,name,kind,price FROM locations ORDER BY position`)
	if err != nil {
		return nil, err
	}
	defer rows.Close()
	var locations []Location
	for rows.Next() {
		var location Location
		if err := rows.Scan(&location.ID, &location.Position, &location.Name, &location.Kind, &location.Price); err != nil {
			return nil, err
		}
		if location.Position != len(locations) {
			return nil, errors.New("location positions must be contiguous from zero")
		}
		locations = append(locations, location)
	}
	if err := rows.Err(); err != nil {
		return nil, err
	}
	if len(locations) == 0 {
		return nil, errors.New("location catalog is empty")
	}
	return locations, nil
}

// ProvisionDefaultLocations installs the shipped board only into an empty catalog.
func (s *Store) ProvisionDefaultLocations() error {
	tx, err := s.db.Begin()
	if err != nil {
		return err
	}
	defer tx.Rollback()
	var count int
	if err := tx.QueryRow("SELECT count(*) FROM locations").Scan(&count); err != nil {
		return err
	}
	if count != 0 {
		return errors.New("location catalog is not empty")
	}
	for _, location := range DefaultLocations() {
		if _, err := tx.Exec("INSERT INTO locations(id,position,name,kind,price) VALUES(?,?,?,?,?)", location.ID, location.Position, location.Name, location.Kind, location.Price); err != nil {
			return err
		}
	}
	return tx.Commit()
}
