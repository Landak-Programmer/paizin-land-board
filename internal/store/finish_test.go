package store_test

import (
	"database/sql"
	"errors"
	"testing"

	"paizin.land/board/internal/store"
)

func activeRoom(t *testing.T) (*store.Store, string, store.Room) {
	t.Helper()
	db, err := store.Open(":memory:")
	if err != nil {
		t.Fatal(err)
	}
	t.Cleanup(func() { db.Close() })
	var id string
	for seat, name := range []string{"Ada", "Bea", "Cam", "Dee"} {
		token, err := db.Account("create", name)
		if err != nil {
			t.Fatal(err)
		}
		user, err := db.Authenticate(token)
		if err != nil {
			t.Fatal(err)
		}
		switch seat {
		case 0:
			id, err = db.Create(user.ID)
		case 3:
			err = db.Join(id, user.ID, seat, []byte("initial"))
		default:
			err = db.Join(id, user.ID, seat, nil)
		}
		if err != nil {
			t.Fatal(err)
		}
	}
	room, err := db.Room(id)
	if err != nil {
		t.Fatal(err)
	}
	return db, id, room
}

func TestStaleFinishPreservesRoom(t *testing.T) {
	db, id, room := activeRoom(t)
	if err := db.Save(id, room.Snapshot, []byte("newer")); err != nil {
		t.Fatal(err)
	}
	if err := db.Finish(id, room, [][]byte{{1}, {2}, {3}, {4}}); !errors.Is(err, store.ErrConflict) {
		t.Fatal("expected conflict", err)
	}
	current, err := db.Room(id)
	if err != nil || len(current.Members) != 4 || string(current.Snapshot) != "newer" {
		t.Fatal("live room changed", current, err)
	}
	for _, member := range room.Members {
		if _, err := db.Result(id, member.ID); !errors.Is(err, sql.ErrNoRows) {
			t.Fatal("stale result", err)
		}
	}
}

func TestFinalCommandRacingAbandonment(t *testing.T) {
	db, id, room := activeRoom(t)
	abandoned := []byte("abandoned")
	for seat := range 2 {
		if err := db.Vote(id, room, seat, true, abandoned); err != nil {
			t.Fatal(err)
		}
	}
	done := make(chan error, 1)
	go func() { done <- db.Vote(id, room, 2, true, abandoned) }()
	err := db.Finish(id, room, [][]byte{{1}, {2}, {3}, {4}})
	voteErr := <-done
	if (err == nil) == (voteErr == nil) {
		t.Fatal("expected one terminal transaction", err, voteErr)
	}
	for seat, m := range room.Members {
		want := []byte{byte(seat + 1)}
		if voteErr == nil {
			want = abandoned
		}
		if got, e := db.Result(id, m.ID); e != nil || string(got) != string(want) {
			t.Fatal("inconsistent result", seat, got, e)
		}
	}
}
