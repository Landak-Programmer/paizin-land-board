package server

import (
	"encoding/json"
	"net/http/httptest"
	"path/filepath"
	"slices"
	"strings"
	"testing"

	"paizin.land/board/internal/engine"
	"paizin.land/board/internal/store"
)

func TestRoomLifecycle(t *testing.T) {
	path := filepath.Join(t.TempDir(), "rooms.sqlite")
	db, err := store.Open(path)
	if err != nil {
		t.Fatal(err)
	}
	defer func() { db.Close() }()
	rules := engine.Rules{StartingReputation: 5}
	handler := Handler(db, rules)
	var tokens []string
	for _, name := range []string{"Ada", "Bea", "Cam", "Dee", "Eli"} {
		token, err := db.Account("create", name)
		if err != nil {
			t.Fatal(err)
		}
		tokens = append(tokens, token)
	}
	post := func(player int, path, body string, status int) string {
		t.Helper()
		req := httptest.NewRequest("POST", "https://game/api/"+path, strings.NewReader(body))
		req.Header.Set("Authorization", "Bearer "+tokens[player])
		rec := httptest.NewRecorder()
		handler.ServeHTTP(rec, req)
		if rec.Code != status {
			t.Fatalf("%s: got %d %s, want %d", path, rec.Code, rec.Body, status)
		}
		return rec.Body.String()
	}
	list := func(player int) []gameSummary {
		var response struct{ Games []gameSummary }
		if err := json.Unmarshal([]byte(post(player, "games", "", 200)), &response); err != nil {
			t.Fatal(err)
		}
		return response.Games
	}
	post(0, "rooms", "", 409)
	if err := db.ProvisionLocationKinds(); err != nil {
		t.Fatal(err)
	}
	if err := db.ProvisionLocations(store.DefaultLocations()); err != nil {
		t.Fatal(err)
	}
	post(0, "rooms", "", 409)
	if err := db.ProvisionPlayerChoices(store.DefaultPlayerChoices()); err != nil {
		t.Fatal(err)
	}
	create := func() string {
		var response struct{ Room string }
		if err := json.Unmarshal([]byte(post(0, "rooms", "", 200)), &response); err != nil {
			t.Fatal(err)
		}
		return "rooms/" + response.Room + "/"
	}
	room, second := create(), create()
	post(1, room+"join", "", 200)
	post(2, room+"join", "", 200)
	post(0, room+"leave", "", 409)
	post(2, room+"cancel", "", 409)
	post(1, room+"leave", "", 200)
	if len(list(1)) != 0 || len(list(0)) != 2 || !slices.Equal(list(2)[0].Names, []string{"Ada", "Cam"}) {
		t.Fatal("membership after leaving", list(0))
	}
	post(1, second+"join", "", 200)
	post(0, second+"cancel", "", 200)
	post(1, second+"join", "", 403)
	if len(list(1)) != 0 {
		t.Fatal("cancelled room still listed")
	}
	post(1, room+"join", "", 200)
	// A configuration failure on the last join must not consume a seat.
	handler = Handler(db, engine.Rules{RequireGlobalCalendar: true})
	post(3, room+"join", "", 409)
	if len(list(3)) != 0 || len(list(0)[0].Names) != 3 {
		t.Fatal("failed start reserved a seat")
	}
	handler = Handler(db, rules)
	post(3, room+"join", "", 200)
	post(1, room+"leave", "", 409)
	post(0, room+"cancel", "", 409)
	if g := list(1)[0]; g.Phase != "setup" || !g.YourTurn || !slices.Equal(g.Names, []string{"Ada", "Cam", "Bea", "Dee"}) {
		t.Fatal(g)
	}
	vote := room + "abandon"
	const yes = `{"Version":0,"Approve":true}`
	post(4, vote, yes, 403)
	post(1, vote, `{"Version":0}`, 400)
	post(0, vote, yes, 200)
	post(0, vote, yes, 200)
	post(1, vote, yes, 200)
	post(1, vote, `{"Version":0,"Approve":false}`, 200)
	post(2, vote, yes, 200)
	post(0, room+"commands", `{"Version":0,"Command":"select:ability:the-scholar"}`, 200)
	post(3, vote, yes, 409)
	const next = `{"Version":1,"Approve":true}`
	post(3, vote, next, 200)
	post(1, vote, next, 200)
	if err := db.Close(); err != nil {
		t.Fatal(err)
	}
	db, err = store.Open(path)
	if err != nil {
		t.Fatal(err)
	}
	handler = Handler(db, rules)
	post(0, vote, next, 200)
	post(1, vote, next, 403)
	post(4, room+"join", "", 403)
	if len(list(4)) != 0 {
		t.Fatal("outsider can see results")
	}
	for i := range 4 {
		if g := list(i)[0]; g.Phase != "abandoned" || len(g.Names) != 4 || len(g.Winners) != 0 || g.YourTurn {
			t.Fatal(g)
		}
	}
	if votes, err := db.Votes(list(0)[0].Room); err != nil || len(votes) != 0 {
		t.Fatal(votes, err)
	}
}
