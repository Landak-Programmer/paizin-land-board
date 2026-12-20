package store

// GameIDs includes only this account's seats and private result records.
func (s *Store) GameIDs(account int64) ([]string, error) {
	rows, err := s.db.Query(`SELECT id FROM rooms WHERE host=?1
	UNION SELECT id FROM rooms WHERE opponent=?1
	UNION SELECT room_id FROM room_middle_seats WHERE account_id=?1
	UNION SELECT room_id FROM game_results WHERE account_id=?1 ORDER BY 1`, account)
	if err != nil {
		return nil, err
	}
	defer rows.Close()
	var ids []string
	for rows.Next() {
		var id string
		if err := rows.Scan(&id); err != nil {
			return nil, err
		}
		ids = append(ids, id)
	}
	return ids, rows.Err()
}

func (s *Store) LeaveWaiting(id string, account int64, cancel bool) error {
	tx, err := s.db.Begin()
	if err != nil {
		return err
	}
	defer tx.Rollback()
	if cancel {
		if _, err = tx.Exec("DELETE FROM room_middle_seats WHERE room_id=?", id); err != nil {
			return err
		}
		err = changed(tx.Exec("DELETE FROM rooms WHERE id=? AND host=? AND snapshot IS NULL", id, account))
	} else {
		err = changed(tx.Exec(`DELETE FROM room_middle_seats WHERE room_id=? AND account_id=?
		AND EXISTS (SELECT 1 FROM rooms WHERE id=? AND snapshot IS NULL)`, id, account, id))
		if err == nil {
			_, err = tx.Exec("UPDATE room_middle_seats SET seat=1 WHERE room_id=? AND seat=2", id)
		}
	}
	if err != nil {
		return err
	}
	return tx.Commit()
}

func (s *Store) Votes(id string) ([]int64, error) {
	rows, err := s.db.Query("SELECT account_id FROM abandonment_votes WHERE room_id=? ORDER BY account_id", id)
	if err != nil {
		return nil, err
	}
	defer rows.Close()
	var voters []int64
	for rows.Next() {
		var voter int64
		if err := rows.Scan(&voter); err != nil {
			return nil, err
		}
		voters = append(voters, voter)
	}
	return voters, rows.Err()
}

// Vote records the desired state, so a repeated approval counts only once.
// The third approval and the terminal result must commit together.
func (s *Store) Vote(id string, room Room, seat int, approve bool, summary []byte) error {
	if len(room.Members) != 4 || seat < 0 || seat >= 4 || room.Snapshot == nil {
		return ErrConflict
	}
	tx, err := s.db.Begin()
	if err != nil {
		return err
	}
	defer tx.Rollback()
	var current bool
	if err = tx.QueryRow("SELECT EXISTS(SELECT 1 FROM rooms WHERE id=? AND snapshot=?)", id, room.Snapshot).Scan(&current); err != nil {
		return err
	}
	if !current {
		return ErrConflict
	}
	account := room.Members[seat].ID
	if approve {
		_, err = tx.Exec("INSERT INTO abandonment_votes VALUES(?,?) ON CONFLICT DO NOTHING", id, account)
	} else {
		_, err = tx.Exec("DELETE FROM abandonment_votes WHERE room_id=? AND account_id=?", id, account)
	}
	if err != nil {
		return err
	}
	var count int
	if err = tx.QueryRow("SELECT count(*) FROM abandonment_votes WHERE room_id=?", id).Scan(&count); err != nil {
		return err
	}
	if count >= 3 {
		return finish(tx, id, room, [][]byte{summary, summary, summary, summary})
	}
	return tx.Commit()
}
