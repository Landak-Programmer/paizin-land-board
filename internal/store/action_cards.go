package store

import "errors"

type Card struct {
	ID, Type, Definition string
}

// ProvisionActionCards adds shipped definitions without overwriting operator edits.
func (s *Store) ProvisionActionCards(cards []Card) error {
	tx, err := s.db.Begin()
	if err != nil {
		return err
	}
	defer tx.Rollback()
	for _, code := range []string{"action", "global", "heroine"} {
		if _, err = tx.Exec("INSERT INTO card_types(code) VALUES(?) ON CONFLICT DO NOTHING", code); err != nil {
			return err
		}
	}
	for _, card := range cards {
		if _, err = tx.Exec("INSERT INTO action_cards(id,type_code,definition) VALUES(?,?,?) ON CONFLICT DO NOTHING", card.ID, card.Type, card.Definition); err != nil {
			return err
		}
	}
	return tx.Commit()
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
	if err := rows.Err(); err != nil {
		return nil, err
	}
	if len(cards) == 0 {
		return nil, errors.New("action card catalog is empty")
	}
	return cards, nil
}
