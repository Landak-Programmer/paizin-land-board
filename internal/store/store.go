package store

import (
	"crypto/rand"
	"crypto/sha256"
	"database/sql"
	"embed"
	"encoding/hex"
	"errors"
	"fmt"
	"strings"
	"unicode/utf8"

	_ "modernc.org/sqlite"
)

//go:embed migrations/*.sql
var schema embed.FS

type Store struct{ db *sql.DB }
type User struct {
	ID   int64
	Name string
}

type Room struct {
	Members  []User
	Snapshot []byte
}

var ErrConflict = errors.New("room changed")

func Open(path string) (*Store, error) {
	db, err := sql.Open("sqlite", path)
	if err != nil {
		return nil, err
	}
	db.SetMaxOpenConns(1)
	if err = migrate(db); err != nil {
		db.Close()
		return nil, err
	}
	return &Store{db}, nil
}

func (s *Store) Close() error { return s.db.Close() }
func migrate(db *sql.DB) error {
	if _, err := db.Exec("PRAGMA foreign_keys=ON; PRAGMA busy_timeout=5000"); err != nil {
		return err
	}
	files, err := schema.ReadDir("migrations")
	if err != nil {
		return err
	}
	tx, err := db.Begin()
	if err != nil {
		return err
	}
	defer tx.Rollback()
	var version int
	if err = tx.QueryRow("PRAGMA user_version").Scan(&version); err != nil {
		return err
	}
	if version > len(files) {
		return errors.New("database newer than application")
	}
	for i, f := range files {
		if !strings.HasPrefix(f.Name(), fmt.Sprintf("%03d_", i+1)) {
			return errors.New("nonsequential migrations")
		}
		if i < version {
			continue
		}
		body, err := schema.ReadFile("migrations/" + f.Name())
		if err != nil {
			return err
		}
		if _, err = tx.Exec(string(body)); err != nil {
			return err
		}
		if _, err = tx.Exec(fmt.Sprintf("PRAGMA user_version=%d", i+1)); err != nil {
			return err
		}
	}
	return tx.Commit()
}

func RandomID(n int) string      { b := make([]byte, n); rand.Read(b); return hex.EncodeToString(b) }
func digest(token string) []byte { sum := sha256.Sum256([]byte(token)); return sum[:] }

// Account operations are available only to the local operator.
func (s *Store) Account(op, name string) (string, error) {
	if strings.TrimSpace(name) != name || name == "" || utf8.RuneCountInString(name) > 24 || strings.ContainsAny(name, "\r\n\t") {
		return "", errors.New("invalid name")
	}
	token := RandomID(32)
	var result sql.Result
	var err error
	switch op {
	case "create":
		result, err = s.db.Exec("INSERT INTO accounts(name,token_hash) VALUES(?,?)", name, digest(token))
	case "rotate":
		result, err = s.db.Exec("UPDATE accounts SET token_hash=? WHERE name=?", digest(token), name)
	case "revoke":
		token = ""
		result, err = s.db.Exec("UPDATE accounts SET token_hash=NULL WHERE name=?", name)
	default:
		return "", errors.New("expected create, rotate or revoke")
	}
	if err != nil {
		return "", err
	}
	if n, err := result.RowsAffected(); err != nil || n != 1 {
		return "", errors.New("account not found")
	}
	return token, nil
}

func (s *Store) Authenticate(token string) (User, error) {
	var u User
	err := s.db.QueryRow("SELECT id,name FROM accounts WHERE token_hash=?", digest(token)).Scan(&u.ID, &u.Name)
	return u, err
}

func (s *Store) Create(host int64) (string, error) {
	id := RandomID(8)
	_, err := s.db.Exec("INSERT INTO rooms(id,host) VALUES(?,?)", id, host)
	return id, err
}

func (s *Store) Room(id string) (Room, error) {
	var room Room
	tx, err := s.db.Begin()
	if err != nil {
		return room, err
	}
	defer tx.Rollback()
	var host User
	var opponent User
	err = tx.QueryRow(`SELECT h.id,h.name,coalesce(o.id,0),coalesce(o.name,''),r.snapshot
 FROM rooms r JOIN accounts h ON r.host=h.id LEFT JOIN accounts o ON r.opponent=o.id
 WHERE r.id=?`, id).Scan(&host.ID, &host.Name, &opponent.ID, &opponent.Name, &room.Snapshot)
	if err != nil {
		return room, err
	}
	room.Members = append(room.Members, host)
	rows, err := tx.Query(`SELECT a.id,a.name FROM room_middle_seats m JOIN accounts a ON a.id=m.account_id WHERE m.room_id=? ORDER BY m.seat`, id)
	if err != nil {
		return room, err
	}
	defer rows.Close()
	for rows.Next() {
		var u User
		if err := rows.Scan(&u.ID, &u.Name); err != nil {
			return room, err
		}
		room.Members = append(room.Members, u)
	}
	if err := rows.Err(); err != nil {
		return room, err
	}
	if opponent.ID != 0 {
		room.Members = append(room.Members, opponent)
	}
	return room, tx.Commit()
}

func changed(result sql.Result, err error) error {
	if err != nil {
		return err
	}
	n, err := result.RowsAffected()
	if err != nil {
		return err
	}
	if n != 1 {
		return ErrConflict
	}
	return nil
}

// Join claims the next seat only if the membership used to prepare the snapshot is current.
func (s *Store) Join(id string, user int64, seat int, state []byte) error {
	if (seat != 1 && seat != 2 && seat != 3) || (seat == 3) != (state != nil) {
		return ErrConflict
	}
	if seat < 3 {
		return changed(s.db.Exec(`INSERT INTO room_middle_seats(room_id,seat,account_id)
 SELECT id,?,? FROM rooms WHERE id=? AND opponent IS NULL AND host<>?
 AND (SELECT count(*) FROM room_middle_seats WHERE room_id=rooms.id)=?
 AND NOT EXISTS (SELECT 1 FROM room_middle_seats WHERE room_id=rooms.id AND account_id=?)`,
			seat, user, id, user, seat-1, user))
	}
	return changed(s.db.Exec(`UPDATE rooms SET opponent=?,snapshot=? WHERE id=? AND opponent IS NULL AND host<>?
 AND (SELECT count(*) FROM room_middle_seats WHERE room_id=rooms.id)=2
 AND NOT EXISTS (SELECT 1 FROM room_middle_seats WHERE room_id=rooms.id AND account_id=?)`, user, state, id, user, user))
}

func (s *Store) Save(id string, previous, state []byte) error {
	return changed(s.db.Exec("UPDATE rooms SET snapshot=? WHERE id=? AND snapshot=?", state, id, previous))
}
