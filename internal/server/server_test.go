package server_test

import (
	"context"
	"database/sql"
	"encoding/json"
	"errors"
	"fmt"
	"net/http"
	"net/http/httptest"
	"path/filepath"
	"slices"
	"strings"
	"testing"
	"time"

	"github.com/coder/websocket"
	"github.com/coder/websocket/wsjson"

	"paizin.land/board/internal/engine"
	"paizin.land/board/internal/server"
	"paizin.land/board/internal/store"
)

func TestPrivateSession(t *testing.T) {
	t.Run("with card", func(t *testing.T) { testPrivateSession(t, true) })
	t.Run("without Action cards", func(t *testing.T) { testPrivateSession(t, false) })
}

func testPrivateSession(t *testing.T, withCard bool) {
	path := filepath.Join(t.TempDir(), "game.sqlite")
	rules := engine.Rules{StartingReputation: 5}
	db, err := store.Open(path)
	if err != nil {
		t.Fatal(err)
	}
	locations := []store.Location{
		{ID: "north", Name: "North", Kind: "neutral", Position: 0, Price: 5},
		{ID: "south", Name: "South", Kind: "neutral", Position: 1, Price: 5},
	}
	if err := db.ProvisionLocationKinds(); err != nil {
		t.Fatal(err)
	}
	if err := db.ProvisionLocations(locations); err != nil {
		t.Fatal(err)
	}
	if err := db.ProvisionPlayerChoices([]store.PlayerChoice{{Category: "ability", ID: "the-scholar", Name: "The Scholar"}, {Category: "house", ID: "h", Name: "H"}, {Category: "class", ID: "c", Name: "C"}}); err != nil {
		t.Fatal(err)
	}
	// Exercise the full calendar without effects that require the shipped board or other decks.
	calendar := store.DefaultGlobalCards()
	for i, row := range calendar {
		var event engine.Event
		if err := json.Unmarshal([]byte(row.Definition), &event); err != nil {
			t.Fatal(err)
		}
		event.Target, event.Effects = "all", nil
		data, err := json.Marshal(event)
		if err != nil {
			t.Fatal(err)
		}
		calendar[i].Definition = string(data)
	}
	if err := db.ProvisionActionCards(calendar); err != nil {
		t.Fatal(err)
	}
	firstPhase := "location"
	if withCard {
		firstPhase = "choose"
		card := engine.Event{Title: "Choose a reward", Category: "action", Target: "self",
			Choices: []engine.Choice{{ID: "accept", Label: "Accept", Effects: []engine.Effect{{Type: "reputation", Amount: 1}, {Type: "inventory", Item: "key", Amount: 1}}}},
		}
		data, err := json.Marshal(card)
		if err != nil {
			t.Fatal(err)
		}
		if err := db.ProvisionActionCards([]store.Card{{ID: "reward", Type: "action", Definition: string(data)}}); err != nil {
			t.Fatal(err)
		}
	}
	account := func(op, name string) string {
		t.Helper()
		token, e := db.Account(op, name)
		if e != nil {
			t.Fatal(e)
		}
		return token
	}
	a, b, c := account("create", "Ada"), account("create", "Bea"), account("create", "Cam")
	d, outsider := account("create", "Dee"), account("create", "Eli")
	handler := server.Handler(db, rules)
	insecure := httptest.NewRequest("POST", "http://game/api/rooms", nil)
	insecure.Header.Set("X-Forwarded-Proto", "https")
	insecure.Header.Set("Authorization", "Bearer "+a)
	rec := httptest.NewRecorder()
	handler.ServeHTTP(rec, insecure)
	if rec.Code != 403 {
		t.Fatal("unencrypted authentication")
	}
	ts := httptest.NewTLSServer(handler)
	defer func() { ts.Close(); db.Close() }()
	post := func(token, path, body string) (int, string) {
		req, err := http.NewRequest("POST", ts.URL+"/api"+path, strings.NewReader(body))
		if err != nil {
			t.Error(err)
			return 0, ""
		}
		req.Header.Set("Authorization", "Bearer "+token)
		req.Header.Set("Content-Type", "application/json")
		resp, err := ts.Client().Do(req)
		if err != nil {
			t.Error(err)
			return 0, ""
		}
		defer resp.Body.Close()
		var result struct{ Room, Name string }
		if resp.StatusCode == 200 {
			if err = json.NewDecoder(resp.Body).Decode(&result); err != nil {
				t.Error(err)
			}
		}
		if path == "/login" {
			return resp.StatusCode, result.Name
		}
		return resp.StatusCode, result.Room
	}
	expect := func(token, path, body string, want int) {
		t.Helper()
		if got, _ := post(token, path, body); got != want {
			t.Fatalf("%s status %d, want %d", path, got, want)
		}
	}
	expect("wrong", "/login", "", 401)
	if status, name := post(a, "/login", "{}"); status != 200 || name != "Ada" {
		t.Fatal("login", status, name)
	}
	expect("wrong", "/rooms", "", 401)
	status, id := post(a, "/rooms", "")
	if status != 200 || id == "" {
		t.Fatal("create")
	}
	join, cmd := "/rooms/"+id+"/join", "/rooms/"+id+"/commands"
	ctx, cancel := context.WithTimeout(t.Context(), 30*time.Second)
	defer cancel()
	watch := func(token string) *websocket.Conn {
		t.Helper()
		conn, _, e := websocket.Dial(ctx, "wss"+strings.TrimPrefix(ts.URL, "https")+"/api/watch", &websocket.DialOptions{HTTPClient: ts.Client()})
		if e != nil {
			t.Fatal(e)
		}
		if e = wsjson.Write(ctx, conn, map[string]string{"Token": token, "Room": id}); e != nil {
			t.Fatal(e)
		}
		return conn
	}
	socket := watch(a)
	var waiting struct{ Waiting bool }
	if err = wsjson.Read(ctx, socket, &waiting); err != nil || !waiting.Waiting {
		t.Fatal(err)
	}
	expect(b, join, "", 200)
	expect(b, join, "", 200)
	expect(c, join, "", 200)
	for {
		var lobby struct{ JoinedPlayers, RequiredPlayers int }
		if err := wsjson.Read(ctx, socket, &lobby); err != nil {
			t.Fatal(err)
		}
		if lobby.JoinedPlayers == 3 && lobby.RequiredPlayers == 4 {
			break
		}
	}
	joins := make(chan int, 2)
	for _, token := range []string{d, outsider} {
		go func() { code, _ := post(token, join, ""); joins <- code }()
	}
	xJoin, yJoin := <-joins, <-joins
	if min(xJoin, yJoin) != 200 || max(xJoin, yJoin) != 403 {
		t.Fatal(xJoin, yJoin)
	}
	if code, _ := post(d, join, ""); code == 403 {
		d, outsider = outsider, d
	}
	expect(a, "/rooms/"+id+"/start", "", 200)
	other := watch(outsider)
	if _, _, err = other.Read(ctx); websocket.CloseStatus(err) != websocket.StatusPolicyViolation {
		t.Fatal("unauthorized subscription", err)
	}
	read := func() engine.View {
		t.Helper()
		var view engine.View
		if e := wsjson.Read(ctx, socket, &view); e != nil {
			t.Fatal(e)
		}
		return view
	}
	readAt := func(version int) engine.View {
		for {
			if v := read(); v.Version >= version {
				return v
			}
		}
	}
	for {
		v := read()
		if v.Phase == "setup" && v.Version == 0 && len(v.Players) == 4 {
			break
		}
	}
	for i, token := range []string{a, a, a, b, b, b, c, c, c, d, d, d} {
		choice := []string{"select:ability:the-scholar", "select:house:h", "select:class:c"}[i%3]
		expect(token, cmd, fmt.Sprintf(`{"Version":%d,"Command":%q}`, i, choice), 200)
		readAt(i + 1)
	}
	room, err := db.Room(id)
	if err != nil {
		t.Fatal(err)
	}
	var seeded engine.State
	if err := json.Unmarshal(room.Snapshot, &seeded); err != nil {
		t.Fatal(err)
	}
	seeded.Seed = 1
	raw, err := json.Marshal(seeded)
	if err != nil {
		t.Fatal(err)
	}
	if err := db.Save(id, room.Snapshot, raw); err != nil {
		t.Fatal(err)
	}
	const roll = `{"Version":12,"Command":"roll"}`
	expect(b, cmd, roll, 409)
	expect(outsider, cmd, roll, 403)
	expect(a, cmd, `{"Version":12,"Command":"roll","die":6}`, 400)
	results := make(chan int, 2)
	for range 2 {
		go func() { code, _ := post(a, cmd, roll); results <- code }()
	}
	x, y := <-results, <-results
	if min(x, y) != 200 || max(x, y) != 409 {
		t.Fatal(x, y)
	}
	pending := readAt(13)
	if pending.Phase != firstPhase || pending.Version != 13 {
		t.Fatal(pending)
	}
	socket.CloseNow()
	ts.Close()
	db.Close()
	db, err = store.Open(path)
	if err != nil {
		t.Fatal(err)
	}
	ts = httptest.NewTLSServer(server.Handler(db, rules))
	socket = watch(a)
	if v := read(); v.Phase != firstPhase || v.Roll.Distance != pending.Roll.Distance {
		t.Fatal(v)
	}
	account("revoke", "Ada")
	expect(a, cmd, roll, 401)
	expect(b, join, "", 200)
	if _, _, err = socket.Read(ctx); websocket.CloseStatus(err) != websocket.StatusPolicyViolation {
		t.Fatal("revoked subscription", err)
	}
	fresh := account("rotate", "Ada")
	expect(a, join, "", 401)
	socket = watch(fresh)
	defer socket.CloseNow()
	v := read()
	if withCard {
		choice := fmt.Sprintf(`{"Version":%d,"Command":"choose:accept"}`, v.Version)
		results := make(chan int, 2)
		for range 2 {
			go func() { code, _ := post(fresh, cmd, choice); results <- code }()
		}
		x, y := <-results, <-results
		if min(x, y) != 200 || max(x, y) != 409 {
			t.Fatal(x, y)
		}
		v = readAt(14)
		if v.Inventory["key"] != 1 {
			t.Fatal(v.Inventory)
		}
		other = watch(b)
		var otherView engine.View
		if err := wsjson.Read(ctx, other, &otherView); err != nil || len(otherView.Inventory) != 0 {
			t.Fatal(otherView, err)
		}
		other.CloseNow()
		socket.CloseNow()
		socket = watch(fresh)
		if v = read(); v.Inventory["key"] != 1 {
			t.Fatal(v.Inventory)
		}
		socket.CloseNow()
		ts.Close()
		db.Close()
		db, err = store.Open(path)
		if err != nil {
			t.Fatal(err)
		}
		ts = httptest.NewTLSServer(server.Handler(db, rules))
		socket = watch(fresh)
		if v = read(); v.Inventory["key"] != 1 || v.Version != 14 {
			t.Fatal(v)
		}
	}
	for v.Phase != "finished" {
		if v.Version > 450 {
			t.Fatal("game stalled")
		}
		token := []string{fresh, b, c, d}[v.Active]
		if v.Actor != v.Active {
			socket.CloseNow()
			socket = watch(token)
			v = read()
		}
		action := v.Actions[0].ID
		if v.Phase == "location" {
			action = "skip-location"
			if v.Owners[v.Players[v.Active].Position] >= 0 {
				action = "fight"
			}
		}
		expect(token, cmd, fmt.Sprintf(`{"Version":%d,"Command":%q}`, v.Version, action), 200)
		v = readAt(v.Version + 1)
	}
	if _, _, err := socket.Read(ctx); websocket.CloseStatus(err) != websocket.StatusNormalClosure {
		t.Fatal("final stream did not close", err)
	}
	if _, err := db.Room(id); !errors.Is(err, sql.ErrNoRows) {
		t.Fatal("live game was not removed", err)
	}
	expect(fresh, cmd, roll, 403)
	expect(outsider, join, "", 403)
	other = watch(outsider)
	if _, _, err := other.Read(ctx); websocket.CloseStatus(err) != websocket.StatusPolicyViolation {
		t.Fatal("unauthorized result", err)
	}
	for seat, token := range []string{fresh, b, c, d} {
		expect(token, join, "", 200)
		socket = watch(token)
		result := read()
		if result.Phase != "finished" || result.Actor != seat || !slices.Equal(result.Winners, v.Winners) || !slices.Equal(result.TotalReputation, v.TotalReputation) {
			t.Fatal("wrong final view", seat, result)
		}
		socket.CloseNow()
	}
	if len(v.Inventory) != 0 {
		t.Fatal("finished game retained inventory", v.Inventory)
	}
	if v.GlobalProgress != 25 || len(v.GlobalEvents) != 25 || len(v.Winners) == 0 {
		t.Fatal(v)
	}
}
