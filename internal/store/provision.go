package store

import "database/sql"

func (s *Store) provision(install func(*sql.Tx) error) error {
	tx, err := s.db.Begin()
	if err != nil {
		return err
	}
	defer tx.Rollback()
	if err := install(tx); err != nil {
		return err
	}
	return tx.Commit()
}

func provisionDefaults(tx *sql.Tx) error {
	if err := provisionLocationKinds(tx); err != nil {
		return err
	}
	if err := provisionLocations(tx, DefaultLocations()); err != nil {
		return err
	}
	if err := provisionPlayerChoices(tx, DefaultPlayerChoices()); err != nil {
		return err
	}
	cards := append(DefaultActionCards(), DefaultHeroineCards()...)
	return provisionActionCards(tx, append(cards, DefaultGlobalCards()...))
}
