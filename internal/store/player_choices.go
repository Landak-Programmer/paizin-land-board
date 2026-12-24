package store

import (
	"database/sql"
	"errors"
)

var ErrEmptyPlayerChoices = errors.New("ability, house and class catalogs must each contain at least one option")

type PlayerChoice struct {
	Category, ID, Name string
}

func (s *Store) PlayerChoices() ([]PlayerChoice, error) {
	rows, err := s.db.Query(`SELECT category, id, name FROM player_choices ORDER BY category, name, id`)
	if err != nil {
		return nil, err
	}
	defer rows.Close()
	var choices []PlayerChoice
	counts := map[string]int{}
	for rows.Next() {
		var choice PlayerChoice
		if err := rows.Scan(&choice.Category, &choice.ID, &choice.Name); err != nil {
			return nil, err
		}
		choices = append(choices, choice)
		counts[choice.Category]++
	}
	if err := rows.Err(); err != nil {
		return nil, err
	}
	if counts["ability"] == 0 || counts["house"] == 0 || counts["class"] == 0 {
		return nil, ErrEmptyPlayerChoices
	}
	return choices, nil
}

func (s *Store) ProvisionPlayerChoices(choices []PlayerChoice) error {
	return s.provision(func(tx *sql.Tx) error { return provisionPlayerChoices(tx, choices) })
}

func provisionPlayerChoices(tx *sql.Tx, choices []PlayerChoice) error {
	for _, choice := range choices {
		if _, err := tx.Exec(`INSERT INTO player_choices(category,id,name) VALUES(?,?,?) ON CONFLICT DO NOTHING`, choice.Category, choice.ID, choice.Name); err != nil {
			return err
		}
	}
	return nil
}
