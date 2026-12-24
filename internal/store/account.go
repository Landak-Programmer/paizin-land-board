package store

import (
	"crypto/aes"
	"crypto/cipher"
	"crypto/rand"
	"database/sql"
	"encoding/hex"
	"strings"
	"unicode"
	"unicode/utf8"
)

func ValidNickname(name string) bool {
	return strings.TrimSpace(name) == name && name != "" && utf8.RuneCountInString(name) <= 24 && strings.IndexFunc(name, func(r rune) bool { return unicode.IsControl(r) || unicode.In(r, unicode.Cf) }) < 0
}

// Player-facing names are independent of the stable operator account name.
func (s *Store) Register(name string) (string, error) {
	if !ValidNickname(name) {
		return "", ErrConflict
	}
	token := RandomID(32)
	_, err := s.db.Exec("INSERT INTO accounts(name,display_name,token_hash) VALUES(?,?,?)", "student-"+RandomID(8), name, digest(token))
	return token, err
}

func (s *Store) Rename(id int64, name string) error {
	if !ValidNickname(name) {
		return ErrConflict
	}
	return changed(s.db.Exec("UPDATE accounts SET display_name=? WHERE id=?", name, id))
}

// The browser receives the only decryption key. A database copy cannot
// restore a credential. Replacing a link invalidates the previous one.
func recoveryCipher(key []byte) (cipher.AEAD, error) {
	block, err := aes.NewCipher(key)
	if err != nil {
		return nil, err
	}
	return cipher.NewGCMWithRandomNonce(block)
}

func (s *Store) Recovery(user User, token string) (string, error) {
	key := make([]byte, 32)
	rand.Read(key)
	a, err := recoveryCipher(key)
	if err != nil {
		return "", err
	}
	sealed := a.Seal(nil, nil, []byte(token), nil)
	_, err = s.db.Exec("INSERT OR REPLACE INTO recovery(account_id,lookup,sealed,expires) VALUES(?,?,?,unixepoch()+900)", user.ID, digest(string(key)), sealed)
	return hex.EncodeToString(key), err
}

func (s *Store) Claim(code string) (string, error) {
	key, err := hex.DecodeString(code)
	if err != nil || len(key) != 32 {
		return "", sql.ErrNoRows
	}
	a, err := recoveryCipher(key)
	if err != nil {
		return "", err
	}
	var sealed []byte
	err = s.db.QueryRow("DELETE FROM recovery WHERE lookup=? AND expires>unixepoch() RETURNING sealed", digest(string(key))).Scan(&sealed)
	if err != nil {
		return "", err
	}
	token, err := a.Open(nil, nil, sealed, nil)
	return string(token), err
}
