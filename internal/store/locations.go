package store

import (
	"database/sql"
	"errors"
)

type Location struct {
	ID, Name, Kind  string
	Position, Price int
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

// ProvisionLocations installs a complete board into an empty catalog.
func (s *Store) ProvisionLocations(locations []Location) error {
	return s.provision(func(tx *sql.Tx) error { return provisionLocations(tx, locations) })
}

func provisionLocations(tx *sql.Tx, locations []Location) error {
	var count int
	if err := tx.QueryRow("SELECT count(*) FROM locations").Scan(&count); err != nil {
		return err
	}
	if count != 0 {
		return errors.New("location catalog is not empty")
	}
	for _, location := range locations {
		if _, err := tx.Exec("INSERT INTO locations(id,position,name,kind,price) VALUES(?,?,?,?,?)", location.ID, location.Position, location.Name, location.Kind, location.Price); err != nil {
			return err
		}
	}
	return nil
}
