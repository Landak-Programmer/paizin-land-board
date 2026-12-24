package server

import (
	"encoding/json"
	"path/filepath"
	"slices"
	"testing"

	"paizin.land/board/internal/engine"
	"paizin.land/board/internal/store"
)

func TestShippedGlobalCatalog(t *testing.T) {
	global := store.DefaultGlobalCards()
	if len(global) != 56 {
		t.Fatalf("got %d global cards", len(global))
	}
	cards := map[string]engine.Event{}
	for _, row := range append(append(global, store.DefaultActionCards()...), store.DefaultHeroineCards()...) {
		if _, exists := cards[row.ID]; exists {
			t.Fatalf("duplicate card %s", row.ID)
		}
		var card engine.Event
		if err := json.Unmarshal([]byte(row.Definition), &card); err != nil {
			t.Fatal(err)
		}
		if !supportedCard(card) {
			t.Fatalf("unsupported card %s", row.ID)
		}
		if card.Category == "global" && card.Description == "" {
			t.Fatalf("missing description on %s", row.ID)
		}
		cards[row.ID] = card
	}
	rules := engine.Rules{RequireGlobalCalendar: true, Cards: cards}
	for _, loc := range store.DefaultLocations() {
		rules.Board = append(rules.Board, engine.Space{ID: loc.ID, Name: loc.Name, Kind: loc.Kind, Price: loc.Price})
	}
	if _, err := engine.New(rules, []string{"a", "b", "c", "d"}, 1); err != nil {
		t.Fatal(err)
	}
}

func TestSportsCalendarRewards(t *testing.T) {
	for _, row := range store.DefaultGlobalCards() {
		if row.ID != "global-r07" && row.ID != "global-r10" {
			continue
		}
		var c engine.Event
		if err := json.Unmarshal([]byte(row.Definition), &c); err != nil {
			t.Fatal(err)
		}
		want := []engine.Effect{{Type: "inventory", Item: "bola", Amount: 1}}
		if row.ID == "global-r07" {
			want = append([]engine.Effect{{Type: "strength", Amount: 2}}, want...)
		}
		if c.Target != "all" || !slices.Equal(c.Effects, want) {
			t.Fatal(c)
		}
	}
}

func provisionedService(t *testing.T) *service {
	db, err := store.Open(filepath.Join(t.TempDir(), "room.sqlite"))
	if err != nil {
		t.Fatal(err)
	}
	t.Cleanup(func() { db.Close() })
	if err := db.ProvisionLocationKinds(); err != nil {
		t.Fatal(err)
	}
	if err = db.ProvisionLocations(store.DefaultLocations()); err != nil {
		t.Fatal(err)
	}
	if err = db.ProvisionPlayerChoices(store.DefaultPlayerChoices()); err != nil {
		t.Fatal(err)
	}
	for _, rows := range [][]store.Card{store.DefaultActionCards(), store.DefaultGlobalCards(), store.DefaultHeroineCards()} {
		if err = db.ProvisionActionCards(rows); err != nil {
			t.Fatal(err)
		}
	}
	return &service{db: db, rules: engine.Rules{StartingReputation: 5, RequireGlobalCalendar: true}}
}

func TestProvisionedHeroineRoom(t *testing.T) {
	srv := provisionedService(t)
	db := srv.db
	var err error
	var room string
	var user, host store.User
	for i, name := range []string{"Ada", "Bea", "Cam", "Dee"} {
		token, err := db.Account("create", name)
		if err != nil {
			t.Fatal(err)
		}
		user, err = db.Authenticate(token)
		if err != nil {
			t.Fatal(err)
		}
		if i == 0 {
			host = user
			room, err = db.Create(user.ID)
		} else {
			err = srv.join(room, user)
		}
		if err != nil {
			t.Fatal(err)
		}
	}
	if err = srv.configureRoom(room, host, 0, true); err != nil {
		t.Fatal(err)
	}
	_, game, _, err := srv.load(room, user)
	if err != nil {
		t.Fatal(err)
	}
	if len(game.Catalog) != 124 || len(game.View(0).Heroines) != 4 || game.Catalog[engine.DateInvitation].Category != "heroine" || game.Catalog[engine.Confession].Category != "heroine" {
		t.Fatal("incomplete room catalog")
	}
}

func TestSoloMatch(t *testing.T) {
	s := provisionedService(t)
	s.rules.StartingReputation = 50
	token, err := s.db.Account("create", "Ada")
	if err != nil {
		t.Fatal(err)
	}
	host, err := s.db.Authenticate(token)
	if err != nil {
		t.Fatal(err)
	}
	id, err := s.create(host)
	if err != nil {
		t.Fatal(err)
	}
	if err = s.configureRoom(id, host, 3, false); err != nil {
		t.Fatal(err)
	}
	if err = s.configureRoom(id, host, 0, true); err != nil {
		t.Fatal(err)
	}
	for range 1000 {
		_, game, _, err := s.load(id, host)
		if err != nil {
			raw, err := s.db.Result(id, host.ID)
			var final engine.View
			if err != nil || json.Unmarshal(raw, &final) != nil || final.Phase != "finished" || len(final.Winners) == 0 {
				t.Fatal("missing final result", err)
			}
			return
		}
		if !slices.Equal(game.DecisionMakers(), []int{0}) {
			t.Fatal("stalled", game.Phase, game.DecisionMakers())
		}
		if err = s.execute(id, host, game.Version, engine.BotCommand(game.View(0))); err != nil {
			t.Fatal(game.Phase, err)
		}
	}
	t.Fatal("match did not finish")
}
