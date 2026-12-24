package store

import "database/sql"

type Card struct {
	ID, Type, Definition string
}

// ProvisionActionCards adds shipped definitions without overwriting operator edits.
func (s *Store) ProvisionActionCards(cards []Card) error {
	return s.provision(func(tx *sql.Tx) error { return provisionActionCards(tx, cards) })
}

func provisionActionCards(tx *sql.Tx, cards []Card) error {
	for _, code := range []string{"action", "global", "heroine"} {
		if _, err := tx.Exec("INSERT INTO card_types(code) VALUES(?) ON CONFLICT DO NOTHING", code); err != nil {
			return err
		}
	}
	for _, card := range cards {
		if _, err := tx.Exec("INSERT INTO action_cards(id,type_code,definition) VALUES(?,?,?) ON CONFLICT DO NOTHING", card.ID, card.Type, card.Definition); err != nil {
			return err
		}
	}
	return nil
}

func (s *Store) ActionCards() ([]Card, error) {
	rows, err := s.db.Query("SELECT id,type_code,definition FROM action_cards ORDER BY id")
	if err != nil {
		return nil, err
	}
	defer rows.Close()
	var cards []Card
	for rows.Next() {
		var card Card
		if err := rows.Scan(&card.ID, &card.Type, &card.Definition); err != nil {
			return nil, err
		}
		cards = append(cards, card)
	}
	return cards, rows.Err()
}
