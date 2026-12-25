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
	"slices"
	"strings"
	"sync"
	"time"

	"github.com/coder/websocket"
	"github.com/coder/websocket/wsjson"

	"paizin.land/board/internal/engine"
	"paizin.land/board/internal/store"
)

type watcher struct {
	room string
	// Protected by stateMu. Only a subscriber at the preceding version can
	// follow a committed batch. A new connection gets the current view only.
	seat, version int
	steps         []engine.State
}

type service struct {
	db       *store.Store
	rules    engine.Rules
	mu       sync.Mutex
	stateMu  sync.Mutex
	watchers map[chan struct{}]*watcher
	presence map[chan struct{}]int64
	requests map[string]attempts
	cleanup  time.Time
}

func Handler(db *store.Store, rules engine.Rules) http.Handler {
	s := &service{db: db, rules: rules, watchers: make(map[chan struct{}]*watcher), presence: make(map[chan struct{}]int64), requests: make(map[string]attempts)}
	mux := http.NewServeMux()
	for _, route := range []string{"POST /api/login", "POST /api/guest", "GET /api/session", "PATCH /api/profile", "POST /api/recovery", "POST /api/recovery/claim"} {
		mux.HandleFunc(route, s.identity)
	}
	mux.HandleFunc("POST /api/rooms/solo", s.rest)
	mux.HandleFunc("POST /api/rooms/{room}/start", s.rest)
	mux.HandleFunc("POST /api/games", s.rest)
	mux.HandleFunc("POST /api/rooms/{room}/leave", s.rest)
	mux.HandleFunc("POST /api/rooms/{room}/cancel", s.rest)
	mux.HandleFunc("POST /api/rooms/{room}/abandon", s.rest)
	mux.HandleFunc("POST /api/rooms", s.rest)
	mux.HandleFunc("POST /api/rooms/{room}/join", s.rest)
	mux.HandleFunc("POST /api/rooms/{room}/bots", s.rest)
	mux.HandleFunc("POST /api/rooms/{room}/commands", s.rest)
	mux.HandleFunc("GET /api/watch", s.watch)
	return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		w.Header().Set("Cache-Control", "no-store")
		// Only Caddy has access to the private Unix listener.
		if r.TLS == nil && (r.RemoteAddr != "@" || r.Header.Get("X-Forwarded-Proto") != "https") {
			http.Error(w, "TLS required", 403)
			return
		}
		if origin := r.Header.Get("Origin"); origin != "" && origin != "https://"+r.Host {
			http.Error(w, "Invalid origin", 403)
			return
		}
		if r.Header.Get("Sec-Fetch-Site") == "cross-site" {
			http.Error(w, "Same origin required", 403)
			return
		}
		_, r.Pattern = mux.Handler(r)
		switch r.Pattern {
		case "POST /api/rooms", "POST /api/rooms/solo", "POST /api/rooms/{room}/join", "POST /api/guest", "POST /api/recovery", "POST /api/recovery/claim", "POST /api/login":
			if !s.allow(r) {
				reply(w, 429, "Please wait a minute before trying again.")
				return
			}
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
	raw := credential(r)
	u, err := s.db.Authenticate(raw)
	if err != nil {
		reply(w, 401, "Invalid or revoked token")
		return
	}
	id := r.PathValue("room")
	switch r.Pattern {
	case "POST /api/rooms/solo":
		var snapshot []byte
		snapshot, err = s.initialSnapshot([]string{u.Name})
		if err == nil {
			id, err = s.db.CreateMatch(u.ID, snapshot)
		}
	case "POST /api/rooms":
		id, err = s.create(u)
	case "POST /api/rooms/{room}/start":
		err = s.configureRoom(id, u, 0, true)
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
	case "POST /api/rooms/{room}/bots":
		var input struct{ Bots *int }
		if !decode(w, r, &input) || input.Bots == nil || *input.Bots < 0 || *input.Bots >= engine.PlayerCount {
			reply(w, 400, "Invalid bot count")
			return
		}
		err = s.configureRoom(id, u, *input.Bots, false)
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
	room, _, _, err := s.load(id, u)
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
	if seat+room.Bots >= engine.PlayerCount || room.Snapshot != nil {
		return sql.ErrNoRows
	}
	return s.db.Join(id, u.ID, seat)
}

func (s *service) configureRoom(id string, u store.User, bots int, start bool) error {
	s.stateMu.Lock()
	defer s.stateMu.Unlock()
	room, _, seat, err := s.load(id, u)
	if err != nil {
		return err
	}
	if seat != 0 {
		return sql.ErrNoRows
	}
	if !start {
		return s.db.SetBots(id, u.ID, bots)
	}
	bots = room.Bots
	if room.Snapshot != nil || len(room.Members)+bots != engine.PlayerCount {
		return store.ErrConflict
	}
	data, err := s.initialSnapshot(memberNames(room))
	if err != nil {
		return err
	}
	return s.db.Start(id, u.ID, len(room.Members), data)
}

func (s *service) initialSnapshot(names []string) ([]byte, error) {
	humans := len(names)
	for n := 1; len(names) < engine.PlayerCount; n++ {
		name := fmt.Sprintf("Bot %d", n)
		if !slices.ContainsFunc(names, func(other string) bool { return strings.EqualFold(other, name) }) {
			names = append(names, name)
		}
	}
	var seed [4]byte
	rand.Read(seed[:])
	rules, err := s.roomRules()
	if err != nil {
		return nil, configurationError(err)
	}
	game, err := engine.New(rules, names, binary.LittleEndian.Uint32(seed[:]))
	if err != nil {
		return nil, configurationError(err)
	}
	game, _, err = playBots(game, humans)
	if err != nil {
		return nil, err
	}
	return json.Marshal(game)
}

// Account seats always precede bots. Resolve all bot input before committing,
// including simultaneous setup and debt decisions outside the active turn.
func playBots(game engine.State, humans int) (engine.State, []engine.State, error) {
	var steps []engine.State
	for humans < engine.PlayerCount && game.Phase != "finished" {
		actor := -1
		for _, seat := range game.DecisionMakers() {
			if seat >= humans {
				actor = seat
				break
			}
		}
		if actor < 0 {
			break
		}
		if game.Phase != "setup" {
			steps = append(steps, game)
		}
		command := engine.BotCommand(game.View(actor))
		next, err := engine.Execute(game, actor, game.Version, command)
		if err != nil {
			return game, nil, fmt.Errorf("bot seat %d in %s: %w", actor, game.Phase, err)
		}
		game = next
	}
	return game, steps, nil
}

func (s *service) roomRules() (engine.Rules, error) {
	cards, err := s.db.ActionCards()
	if err != nil {
		return engine.Rules{}, fmt.Errorf("load action cards: %w", err)
	}
	catalog := make(map[string]engine.Event, len(cards))
	for _, row := range cards {
		var card engine.Event
		d := json.NewDecoder(strings.NewReader(row.Definition))
		d.DisallowUnknownFields()
		if err := d.Decode(&card); err != nil {
			return engine.Rules{}, fmt.Errorf("card %s: %w", row.ID, err)
		}
		if d.Decode(new(any)) != io.EOF {
			return engine.Rules{}, fmt.Errorf("card %s: trailing data", row.ID)
		}
		if !supportedCard(card) || ((card.ActionMode == "passive" || card.ActionMode == "usable") && !engine.SupportedBasicCard(row.ID, card.ActionMode)) {
			if row.Type == "global" {
				return engine.Rules{}, fmt.Errorf("%w: unsupported card %s", engine.ErrGlobalCatalog, row.ID)
			}
			return engine.Rules{}, fmt.Errorf("unsupported card %s", row.ID)
		}
		if row.Type != "action" && row.Type != "global" && row.Type != "heroine" {
			return engine.Rules{}, fmt.Errorf("unknown card type %s", row.Type)
		}
		globalTarget := card.Target == "all" || card.Target == "board" || card.Target == "random-house" || card.Target == "random-class" || card.Target == "strongest-house" || card.Target == "smartest-class" || card.Target == "lowest-score"
		if card.Category != row.Type || card.Title == "" || (row.Type == "global" && !globalTarget) || (row.Type != "global" && card.Target != "self") || (row.Type == "heroine" && card.Heroine == "" && card.HeroineMode != "romantic") || (len(card.Choices) > 0 && len(card.Effects) > 0) {
			if row.Type == "global" {
				return engine.Rules{}, fmt.Errorf("%w: invalid card %s", engine.ErrGlobalCatalog, row.ID)
			}
			return engine.Rules{}, fmt.Errorf("invalid card %s", row.ID)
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
	for _, choice := range choices {
		if choice.Category == "ability" && !supportedAbilities[choice.ID] {
			return engine.Rules{}, fmt.Errorf("unsupported ability %s", choice.ID)
		}
		rules.PlayerChoices = append(rules.PlayerChoices, engine.PlayerChoice{Category: choice.Category, ID: choice.ID, Name: choice.Name})
	}
	rules.Board = make([]engine.Space, len(locations))
	for i, location := range locations {
		rules.Board[i] = engine.Space{ID: location.ID, Name: location.Name, Kind: location.Kind, Price: location.Price}
	}
	rules.Cards = catalog
	return rules, nil
}

func supportedCard(card engine.Event) bool {
	if card.ActionMode != "" && ((card.ActionMode != "passive" && card.ActionMode != "usable") || card.Category != "action" || card.Target != "self" || len(card.Effects) != 0 || len(card.Choices) != 0 || card.RomanticCard != "") {
		return false
	}
	valid := func(effects []engine.Effect) bool {
		for _, effect := range effects {
			switch effect.Type {
			case "visit-payment-multiplier", "conquest-discount", "attack-power", "takeover-protection", "reverse-movement", "romance-location-exemption", "global-spot-check", "global-transfer-clockwise", "global-transfer-anticlockwise", "global-shuffle-positions", "global-one-die", "global-sports-camp", "global-flood", "global-final-exam":
				if card.Category != "global" || card.Target != "board" {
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
				if card.Category != "global" || (effect.Item != "usable" && effect.Item != "passive") || effect.Amount < 1 || effect.Amount > 2 {
					return false
				}
			case "global-relocate":
				if card.Category != "global" || (effect.Item != "academic" && effect.Item != "gate" && effect.Item != "library" && effect.Item != "bilik-disiplin") {
					return false
				}
			case "global-random-stat":
				if card.Category != "global" || effect.Amount != 2 {
					return false
				}
			case "global-friendship", "global-farewell", "global-study-group", "global-exam-mid", "global-exam-final", "global-raffle", "global-relationship-items":
				if card.Category != "global" {
					return false
				}
			case "global-romantic-card":
				if card.Category != "global" || (effect.Item != engine.DateInvitation && effect.Item != engine.Confession) {
					return false
				}
			case "global-book-reward", "global-property-reward":
				if card.Category != "global" || effect.Amount <= 0 || effect.Cap <= 0 {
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
		if err == nil && (len(game.Players) != engine.PlayerCount || len(game.ClaimValues) != len(game.Locations) || len(game.Owners) != len(game.Locations)) {
			return room, game, actor, errors.New("invalid room snapshot")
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
	next, steps, err := playBots(next, len(room.Members))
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
		err = s.db.Finish(id, room, views)
	} else {
		data, marshalErr := json.Marshal(next)
		if marshalErr != nil {
			return marshalErr
		}
		err = s.db.Save(id, room.Snapshot, data)
	}
	if err != nil {
		return err
	}
	// Keep the atomic save. Only the winning command can supply animation steps.
	s.mu.Lock()
	defer s.mu.Unlock()
	for _, w := range s.watchers {
		if w.room == id {
			w.steps = nil
			if w.version == version && w.seat >= 0 {
				w.steps = steps
			}
		}
	}
	return nil
}

func (s *service) notify(id string) {
	s.mu.Lock()
	defer s.mu.Unlock()
	for ch, w := range s.watchers {
		if w.room == id {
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
	if auth.Token == "" {
		auth.Token = credential(r)
	}
	ctx = conn.CloseRead(r.Context())
	wasWaiting := false
	updates := make(chan struct{}, 1)
	s.mu.Lock()
	sub := &watcher{room: auth.Room, seat: -1}
	s.watchers[updates] = sub
	s.mu.Unlock()
	defer func() {
		s.mu.Lock()
		delete(s.watchers, updates)
		delete(s.presence, updates)
		s.mu.Unlock()
		if wasWaiting {
			s.notify(auth.Room)
		}
	}()
	tick := time.NewTicker(15 * time.Second)
	defer tick.Stop()

	for {
		user, err := s.db.Authenticate(auth.Token)
		if err != nil {
			conn.Close(websocket.StatusPolicyViolation, "Invalid token")
			return
		}
		s.stateMu.Lock()
		room, game, actor, err := s.load(auth.Room, user)
		steps, seat := sub.steps, sub.seat
		sub.steps = nil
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
				sub.seat, sub.version = actor, game.Version
			} else {
				if !wasWaiting {
					wasWaiting = true
					s.mu.Lock()
					s.presence[updates] = user.ID
					s.mu.Unlock()
					s.notify(auth.Room)
				}
				online := make([]bool, len(room.Members))
				s.mu.Lock()
				for i, m := range room.Members {
					for ch, id := range s.presence {
						if s.watchers[ch].room == auth.Room && m.ID == id {
							online[i] = true
							break
						}
					}
				}
				s.mu.Unlock()
				names := memberNames(room)
				payload = map[string]any{"Waiting": true, "RequiredPlayers": engine.PlayerCount,
					"Online": online, "Bots": room.Bots, "JoinedPlayers": len(names), "Names": names, "Actor": actor}
			}
		}
		s.stateMu.Unlock()
		if wasWaiting && errors.Is(err, sql.ErrNoRows) {
			payload = map[string]any{"Closed": true}
			finished = true
			err = nil
		}
		if err != nil {
			conn.Close(websocket.StatusPolicyViolation, "Room unavailable")
			return
		}
		writeCtx, stop := context.WithTimeout(ctx, 5*time.Second)
		for _, step := range steps {
			// Never send a bot's view or offer commands on historical states.
			frame := liveView{View: step.View(seat), DecisionMakers: step.DecisionMakers(), BotStep: true}
			frame.Actions = nil
			if err = wsjson.Write(writeCtx, conn, frame); err != nil {
				break
			}
		}
		if err == nil {
			err = wsjson.Write(writeCtx, conn, payload)
		}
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
