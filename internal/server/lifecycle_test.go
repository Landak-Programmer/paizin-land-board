package server

import (
	"context"
	"encoding/json"
	"net/http/httptest"
	"path/filepath"
	"slices"
	"strings"
	"testing"
	"time"

	"github.com/coder/websocket"
	"github.com/coder/websocket/wsjson"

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
	post(3, room+"join", "", 200)
	if list(0)[0].Phase != "waiting" {
		t.Fatal("fourth join started the game")
	}
	post(1, room+"start", "", 403)
	// A configuration failure preserves all four waiting seats.
	handler = Handler(db, engine.Rules{RequireGlobalCalendar: true})
	post(0, room+"start", "", 409)
	if len(list(3)) != 1 || len(list(0)[0].Names) != 4 {
		t.Fatal("lost seats")
	}
	handler = Handler(db, rules)
	post(1, room+"leave", "", 200)
	if !slices.Equal(list(0)[0].Names, []string{"Ada", "Cam", "Dee"}) {
		t.Fatal("seat compaction")
	}
	post(0, room+"start", "", 409)
	post(3, room+"leave", "", 200)
	post(1, room+"join", "", 200)
	post(3, room+"join", "", 200)
	post(0, room+"start", "", 200)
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
	t.Run("live bot steps and reconnect", func(t *testing.T) {
		var created struct{ Room string }
		if err := json.Unmarshal([]byte(post(0, "rooms/solo", "{}", 200)), &created); err != nil {
			t.Fatal(err)
		}
		ts := httptest.NewTLSServer(handler)
		defer ts.Close()
		ctx, cancel := context.WithTimeout(t.Context(), 10*time.Second)
		defer cancel()
		watch := func() *websocket.Conn {
			c, _, err := websocket.Dial(ctx, "wss"+strings.TrimPrefix(ts.URL, "https")+"/api/watch", &websocket.DialOptions{HTTPClient: ts.Client()})
			if err != nil {
				t.Fatal(err)
			}
			t.Cleanup(func() { c.CloseNow() })
			if err := wsjson.Write(ctx, c, map[string]string{"Token": tokens[0], "Room": created.Room}); err != nil {
				t.Fatal(err)
			}
			return c
		}
		read := func(c *websocket.Conn) liveView {
			var v liveView
			if err := wsjson.Read(ctx, c, &v); err != nil {
				t.Fatal(err)
			}
			return v
		}
		c := watch()
		v := read(c)
		command := func(id string) {
			body, _ := json.Marshal(map[string]any{"Version": v.Version, "Command": id})
			post(0, "rooms/"+created.Room+"/commands", string(body), 200)
			v = read(c)
		}
		command(`setup:["high-roller","","panglima","maju"]`)
		command("roll")
		if v.Phase == "location" {
			command("skip-location")
		}
		version := v.Version
		command("end")
		var rolled [engine.PlayerCount]bool
		for v.BotStep {
			if v.Actor != 0 || len(v.Actions) != 0 || v.Version != version+1 {
				t.Fatalf("unexpected bot step for seat %d at version %d", v.Actor, v.Version)
			}
			if v.Phase != "roll" && len(v.Roll.Throws) > 0 {
				rolled[v.Active] = true
			}
			version = v.Version
			v = read(c)
		}
		if rolled != [4]bool{false, true, true, true} || v.Version != version+1 || v.Active != 0 || v.Phase != "roll" || len(v.Actions) == 0 {
			t.Fatalf("rolls %v, handoff at version %d to seat %d (%s)", rolled, v.Version, v.Active, v.Phase)
		}
		if current := read(watch()); current.BotStep || current.Version != v.Version {
			t.Fatal("rejoin did not go straight to the committed turn")
		}
	})
	t.Run("host chooses bots for open seats", func(t *testing.T) {
		room := create()
		summary := func(i int) gameSummary {
			for _, g := range list(i) {
				if "rooms/"+g.Room+"/" == room {
					return g
				}
			}
			t.Fatal("bot game missing")
			return gameSummary{}
		}
		post(1, room+"join", "", 200)
		post(1, room+"bots", `{"Bots":2}`, 403)
		post(0, room+"bots", `{}`, 400)
		post(0, room+"bots", `{"Bots":3}`, 409)
		if summary(0).Phase != "waiting" {
			t.Fatal("started without host approval")
		}
		post(0, room+"bots", `{"Bots":2}`, 200)
		post(2, room+"join", "", 403)
		post(0, room+"bots", `{"Bots":0}`, 200)
		post(0, room+"start", "", 409)
		post(0, room+"bots", `{"Bots":2}`, 200)
		post(0, room+"start", "", 200)
		post(0, room+"bots", `{"Bots":2}`, 409)
		post(2, room+"join", "", 403)
		g := summary(1)
		if !slices.Equal(g.Names, []string{"Ada", "Bea", "Bot 1", "Bot 2"}) || !slices.Equal(g.DecisionMakers, []int{0, 1}) {
			t.Fatal(g)
		}
		srv := service{db: db}
		host, err := db.Authenticate(tokens[0])
		if err != nil {
			t.Fatal(err)
		}
		_, state, _, err := srv.load(g.Room, host)
		if err != nil {
			t.Fatal(err)
		}
		body, _ := json.Marshal(map[string]any{"Version": state.Version, "Approve": true})
		post(0, room+"abandon", string(body), 200)
		if summary(0).Phase != "setup" {
			t.Fatal("one vote ended two-human game")
		}
		post(1, room+"abandon", string(body), 200)
		if result := summary(0); result.Phase != "abandoned" || !slices.Equal(result.Names, g.Names) {
			t.Fatal(result)
		}
	})
}
