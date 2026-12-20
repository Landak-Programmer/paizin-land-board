package server

import (
	"context"
	"crypto/rand"
	"database/sql"
	"encoding/binary"
	"encoding/json"
	"errors"
	"fmt"
	"io"
	"log"
	"net/http"
	"strings"
	"sync"
	"time"

	"github.com/coder/websocket"
	"github.com/coder/websocket/wsjson"

	"paizin.land/board/internal/engine"
	"paizin.land/board/internal/store"
)

var errOldGame = errors.New("this game was started on an older version and must be finished there")

type service struct {
	db       *store.Store
	rules    engine.Rules
	mu       sync.Mutex
	stateMu  sync.Mutex
	watchers map[chan struct{}]string
}

func Handler(db *store.Store, rules engine.Rules) http.Handler {
	s := &service{db: db, rules: rules, watchers: make(map[chan struct{}]string)}
	mux := http.NewServeMux()
	mux.HandleFunc("POST /api/login", s.rest)
	mux.HandleFunc("POST /api/games", s.rest)
	mux.HandleFunc("POST /api/rooms/{room}/leave", s.rest)
	mux.HandleFunc("POST /api/rooms/{room}/cancel", s.rest)
	mux.HandleFunc("POST /api/rooms/{room}/abandon", s.rest)
	mux.HandleFunc("POST /api/rooms", s.rest)
	mux.HandleFunc("POST /api/rooms/{room}/join", s.rest)
	mux.HandleFunc("POST /api/rooms/{room}/commands", s.rest)
	mux.HandleFunc("GET /api/watch", s.watch)
	return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		w.Header().Set("Cache-Control", "no-store")
		// Only Caddy has access to the private Unix listener.
		if r.TLS == nil && (r.RemoteAddr != "@" || r.Header.Get("X-Forwarded-Proto") != "https") {
			http.Error(w, "TLS required", 403)
			return
		}
		mux.ServeHTTP(w, r)
	})
}

func reply(w http.ResponseWriter, status int, v any) {
	w.Header().Set("Content-Type", "application/json")
	w.WriteHeader(status)
	json.NewEncoder(w).Encode(v)
}

func decode(w http.ResponseWriter, r *http.Request, v any) bool {
	d := json.NewDecoder(http.MaxBytesReader(w, r.Body, 2048))
	d.DisallowUnknownFields()
	return d.Decode(v) == nil && d.Decode(new(any)) == io.EOF
}

func (s *service) rest(w http.ResponseWriter, r *http.Request) {
	raw, ok := strings.CutPrefix(r.Header.Get("Authorization"), "Bearer ")
	u, err := s.db.Authenticate(raw)
	if !ok || err != nil {
		reply(w, 401, "Invalid or revoked token")
		return
	}
	id := r.PathValue("room")
	switch r.Pattern {
	case "POST /api/login":
		reply(w, 200, map[string]string{"name": u.Name})
		return
	case "POST /api/rooms":
		id, err = s.create(u)
	case "POST /api/games":
		games, e := s.games(u)
		if e == nil {
			reply(w, 200, map[string]any{"Games": games})
			return
		}
		err = e
	case "POST /api/rooms/{room}/leave", "POST /api/rooms/{room}/cancel":
		err = s.leave(id, u, r.Pattern == "POST /api/rooms/{room}/cancel")
	case "POST /api/rooms/{room}/abandon":
		var input struct {
			Version *int
			Approve *bool
		}
		if !decode(w, r, &input) || input.Version == nil || input.Approve == nil {
			reply(w, 400, "Invalid vote")
			return
		}
		err = s.vote(id, u, *input.Version, *input.Approve)
	case "POST /api/rooms/{room}/join":
		err = s.join(id, u)
	default:
		var input struct {
			Version *int
			Command string
		}
		if !decode(w, r, &input) || input.Version == nil {
			reply(w, 400, "Invalid command")
			return
		}
		err = s.execute(id, u, *input.Version, input.Command)
	}
	switch {
	case errors.Is(err, sql.ErrNoRows):
		reply(w, 403, "Room unavailable")
	case errors.Is(err, errConfiguration):
		reply(w, 409, errConfiguration.Error())
	case errors.Is(err, store.ErrEmptyPlayerChoices):
		reply(w, 409, err.Error())
	case errors.Is(err, engine.ErrGlobalCatalog):
		reply(w, 409, err.Error())
	case errors.Is(err, errOldGame):
		reply(w, 409, errOldGame.Error())
	case errors.Is(err, engine.ErrInvalid), errors.Is(err, store.ErrConflict):
		reply(w, 409, "Room changed or action unavailable")
	case err != nil:
		log.Print(err)
		reply(w, 500, "Server error")
	default:
		s.notify(id)
		reply(w, 200, map[string]string{"room": id})
	}
}

func (s *service) join(id string, u store.User) error {
	s.stateMu.Lock()
	defer s.stateMu.Unlock()
	room, game, _, err := s.load(id, u)
	if err == nil {
		return nil
	}
	if !errors.Is(err, sql.ErrNoRows) {
		return err
	}
	seat := len(room.Members)
	if seat == 0 {
		_, err = s.db.Result(id, u.ID)
		return err
	}
	if seat >= engine.PlayerCount || room.Snapshot != nil {
		return sql.ErrNoRows
	}
	if seat < engine.PlayerCount-1 {
		return s.db.Join(id, u.ID, seat, nil)
	}
	var seed [4]byte
	rand.Read(seed[:])
	rules, err := s.roomRules()
	if err != nil {
		return configurationError(err)
	}
	names := append(memberNames(room), u.Name)
	game, err = engine.New(rules, names, binary.LittleEndian.Uint32(seed[:]))
	if err != nil {
		return configurationError(err)
	}
	data, err := json.Marshal(game)
	if err != nil {
		return err
	}
	return s.db.Join(id, u.ID, seat, data)
}

func (s *service) roomRules() (engine.Rules, error) {
	cards, err := s.db.ActionCards()
	if err != nil {
		return engine.Rules{}, fmt.Errorf("load action cards: %w", err)
	}
	catalog := make(map[string]engine.Event, len(cards))
	globalOrders := map[int]bool{}
	var heroineWeight uint64
	for _, row := range cards {
		var card engine.Event
		if err := json.Unmarshal([]byte(row.Definition), &card); err != nil {
			return engine.Rules{}, fmt.Errorf("card %s: %w", row.ID, err)
		}
		if !supportedCard(card, row.Definition) || ((card.ActionMode == "passive" || card.ActionMode == "usable") && !engine.SupportedBasicCard(row.ID, card.ActionMode)) {
			if row.Type == "global" && card.GlobalType != "" {
				return engine.Rules{}, fmt.Errorf("%w: unsupported card %s", engine.ErrGlobalCatalog, row.ID)
			}
			log.Printf("skipping unsupported card %s", row.ID)
			continue
		}
		if row.Type != "action" && row.Type != "global" && row.Type != "heroine" {
			return engine.Rules{}, fmt.Errorf("unknown card type %s", row.Type)
		}
		globalTarget := card.Target == "all" || (card.GlobalType != "" && (card.Target == "board" || card.Target == "random-house" || card.Target == "random-class" || card.Target == "strongest-house" || card.Target == "smartest-class" || card.Target == "lowest-score"))
		if card.Category != row.Type || card.Title == "" || (row.Type == "global" && !globalTarget) || (row.Type != "global" && card.Target != "self") || (row.Type == "heroine" && card.Heroine == "" && card.HeroineMode != "romantic") || (len(card.Choices) > 0 && len(card.Effects) > 0) {
			if row.Type == "global" && card.GlobalType != "" {
				return engine.Rules{}, fmt.Errorf("%w: invalid card %s", engine.ErrGlobalCatalog, row.ID)
			}
			return engine.Rules{}, fmt.Errorf("invalid card %s", row.ID)
		}
		if row.Type == "global" {
			if card.GlobalType != "random" {
				if card.GlobalOrder < 0 || globalOrders[card.GlobalOrder] {
					if card.GlobalType != "" {
						return engine.Rules{}, fmt.Errorf("%w: invalid order on %s", engine.ErrGlobalCatalog, row.ID)
					}
					return engine.Rules{}, fmt.Errorf("invalid global order on card %s", row.ID)
				}
				globalOrders[card.GlobalOrder] = true
			}
		}
		if row.Type == "heroine" {
			if card.DrawWeight < 0 || uint64(card.DrawWeight) > 1<<32 {
				return engine.Rules{}, fmt.Errorf("invalid draw weight on card %s", row.ID)
			}
			heroineWeight += uint64(max(1, card.DrawWeight))
			if heroineWeight > 1<<32 {
				return engine.Rules{}, errors.New("total heroine weight exceeds random draw range")
			}
		}
		seen := map[string]bool{}
		for _, choice := range card.Choices {
			if choice.ID == "" || choice.Label == "" || seen[choice.ID] {
				return engine.Rules{}, fmt.Errorf("invalid choices on card %s", row.ID)
			}
			seen[choice.ID] = true
		}
		catalog[row.ID] = card
	}
	locations, err := s.db.Locations()
	if err != nil {
		return engine.Rules{}, fmt.Errorf("load locations: %w", err)
	}
	choices, err := s.db.PlayerChoices()
	if err != nil {
		return engine.Rules{}, err
	}
	rules := s.rules
	supportedAbilities := map[string]bool{}
	for _, choice := range store.DefaultPlayerChoices() {
		if choice.Category == "ability" {
			supportedAbilities[choice.ID] = true
		}
	}
	abilityCount := 0
	for _, choice := range choices {
		if choice.Category == "ability" {
			if !supportedAbilities[choice.ID] {
				continue
			}
			abilityCount++
		}
		rules.PlayerChoices = append(rules.PlayerChoices, engine.PlayerChoice{Category: choice.Category, ID: choice.ID, Name: choice.Name})
	}
	if abilityCount == 0 {
		return engine.Rules{}, store.ErrEmptyPlayerChoices
	}
	rules.Board = make([]engine.Space, len(locations))
	for i, location := range locations {
		rules.Board[i] = engine.Space{ID: location.ID, Name: location.Name, Kind: location.Kind, Price: location.Price}
	}
	rules.Cards = catalog
	return rules, nil
}

func supportedCard(card engine.Event, definition string) bool {
	if card.ActionMode == "instant" && (card.Category != "action" || card.RomanticCard != "") {
		return false
	}
	if card.ActionMode != "" && card.ActionMode != "instant" && ((card.ActionMode != "passive" && card.ActionMode != "usable") || card.Category != "action" || card.Target != "self" || len(card.Effects) != 0 || len(card.Choices) != 0 || card.RomanticCard != "") {
		return false
	}
	// A rule that the engine cannot evaluate must never become an unrestricted card.
	type requirements struct {
		House, Class, Stat string
	}
	var legacy struct {
		Requires requirements
		Choices  []struct{ Requires requirements }
	}
	if err := json.Unmarshal([]byte(definition), &legacy); err != nil || legacy.Requires != (requirements{}) {
		return false
	}
	for _, choice := range legacy.Choices {
		if choice.Requires != (requirements{}) {
			return false
		}
	}
	valid := func(effects []engine.Effect) bool {
		for _, effect := range effects {
			switch effect.Type {
			case "visit-payment-multiplier", "conquest-discount", "attack-power", "takeover-protection", "reverse-movement", "romance-location-exemption", "global-spot-check", "global-transfer-clockwise", "global-transfer-anticlockwise", "global-shuffle-positions", "global-one-die", "global-flood", "global-final-exam":
				if card.Category != "global" || card.GlobalType == "" || card.Target != "board" {
					return false
				}
			case "reputation", "move", "strength", "intelligence":
			case "reputation-percent":
				if (effect.Amount != 20 && effect.Amount != -20) || effect.Cap <= 0 {
					return false
				}
			case "inventory":
				if strings.TrimSpace(effect.Item) == "" || effect.Amount == 0 || effect.Item == engine.DateInvitation || effect.Item == engine.Confession {
					return false
				}
			case "global-random-card":
				if card.Category != "global" || card.GlobalType == "" || (effect.Item != "usable" && effect.Item != "passive") || effect.Amount < 1 || effect.Amount > 2 {
					return false
				}
			case "global-relocate":
				if card.Category != "global" || card.GlobalType == "" || (effect.Item != "academic" && effect.Item != "gate" && effect.Item != "library" && effect.Item != "bilik-disiplin") {
					return false
				}
			case "global-random-stat":
				if card.Category != "global" || card.GlobalType == "" || effect.Amount != 2 {
					return false
				}
			case "global-friendship", "global-farewell", "global-study-group", "global-exam-mid", "global-exam-final", "global-raffle", "global-relationship-items":
				if card.Category != "global" || card.GlobalType == "" {
					return false
				}
			case "global-romantic-card":
				if card.Category != "global" || card.GlobalType == "" || (effect.Item != engine.DateInvitation && effect.Item != engine.Confession) {
					return false
				}
			case "global-book-reward", "global-property-reward":
				if card.Category != "global" || card.GlobalType == "" || effect.Amount <= 0 || effect.Cap <= 0 {
					return false
				}
			default:
				return false
			}
		}
		return true
	}
	if !valid(card.Effects) {
		return false
	}
	for _, choice := range card.Choices {
		if !valid(choice.Effects) {
			return false
		}
	}
	return true
}

func (s *service) load(id string, u store.User) (store.Room, engine.State, int, error) {
	room, err := s.db.Room(id)
	var game engine.State
	if err != nil {
		return room, game, 0, err
	}
	actor := -1
	for seat, member := range room.Members {
		if member.ID == u.ID {
			actor = seat
			break
		}
	}
	if actor < 0 {
		return room, game, 0, sql.ErrNoRows
	}
	if room.Snapshot != nil {
		err = json.Unmarshal(room.Snapshot, &game)
		if err == nil && (game.RulesVersion != engine.GameplayVersion || len(game.Players) != engine.PlayerCount) {
			return room, game, actor, errOldGame
		}
	}
	return room, game, actor, err
}

func (s *service) execute(id string, u store.User, version int, command string) error {
	s.stateMu.Lock()
	defer s.stateMu.Unlock()
	room, current, actor, err := s.load(id, u)
	if err != nil {
		return err
	}
	if room.Snapshot == nil {
		return engine.ErrInvalid
	}
	next, err := engine.Execute(current, actor, version, command)
	if err != nil {
		return err
	}
	if next.Phase == "finished" {
		views := make([][]byte, len(room.Members))
		for seat := range room.Members {
			views[seat], err = json.Marshal(next.View(seat))
			if err != nil {
				return err
			}
		}
		return s.db.Finish(id, room, views)
	}
	data, err := json.Marshal(next)
	if err != nil {
		return err
	}
	if err := s.db.Save(id, room.Snapshot, data); err != nil {
		return err
	}
	return nil
}

func (s *service) notify(id string) {
	s.mu.Lock()
	defer s.mu.Unlock()
	for ch, room := range s.watchers {
		if room == id {
			select {
			case ch <- struct{}{}:
			default:
			}
		}
	}
}

func (s *service) watch(w http.ResponseWriter, r *http.Request) {
	conn, err := websocket.Accept(w, r, nil)
	if err != nil {
		return
	}
	defer conn.CloseNow()
	conn.SetReadLimit(2048)
	var auth struct{ Token, Room string }
	ctx, cancel := context.WithTimeout(r.Context(), 10*time.Second)
	err = wsjson.Read(ctx, conn, &auth)
	cancel()
	if err != nil {
		return
	}
	ctx = conn.CloseRead(r.Context())
	updates := make(chan struct{}, 1)
	s.mu.Lock()
	s.watchers[updates] = auth.Room
	s.mu.Unlock()
	defer func() { s.mu.Lock(); delete(s.watchers, updates); s.mu.Unlock() }()
	tick := time.NewTicker(15 * time.Second)
	defer tick.Stop()
	wasWaiting := false
	for {
		user, err := s.db.Authenticate(auth.Token)
		if err != nil {
			conn.Close(websocket.StatusPolicyViolation, "Invalid token")
			return
		}
		s.stateMu.Lock()
		room, game, actor, err := s.load(auth.Room, user)
		var payload any
		finished := false
		if errors.Is(err, sql.ErrNoRows) && len(room.Members) == 0 {
			var result []byte
			result, err = s.db.Result(auth.Room, user.ID)
			payload = json.RawMessage(result)
			finished = err == nil
		} else if err == nil {
			if room.Snapshot != nil {
				payload, err = s.liveView(auth.Room, room, game, actor)
				finished = game.Phase == "finished"
			} else {
				wasWaiting = true
				names := memberNames(room)
				payload = map[string]any{"Waiting": true, "RequiredPlayers": engine.PlayerCount,
					"JoinedPlayers": len(names), "Names": names, "Actor": actor}
			}
		}
		s.stateMu.Unlock()
		if wasWaiting && errors.Is(err, sql.ErrNoRows) {
			payload = map[string]any{"Closed": true}
			finished = true
			err = nil
		}
		if errors.Is(err, errOldGame) {
			wsjson.Write(ctx, conn, map[string]string{"Error": errOldGame.Error()})
			conn.Close(websocket.StatusNormalClosure, "Old game")
			return
		}
		if err != nil {
			conn.Close(websocket.StatusPolicyViolation, "Room unavailable")
			return
		}
		writeCtx, stop := context.WithTimeout(ctx, 5*time.Second)
		err = wsjson.Write(writeCtx, conn, payload)
		stop()
		if err != nil {
			return
		}
		if finished {
			conn.Close(websocket.StatusNormalClosure, "Room closed")
			return
		}
		select {
		case <-ctx.Done():
			return
		case <-updates:
		case <-tick.C:
		}
	}
}
