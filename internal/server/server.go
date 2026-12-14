package server

import (
	"context"
	"crypto/rand"
	"database/sql"
	"encoding/binary"
	"encoding/json"
	"errors"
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

type service struct {
	db       *store.Store
	rules    engine.Rules
	mu       sync.Mutex
	watchers map[chan struct{}]string
}

func Handler(db *store.Store, rules engine.Rules) http.Handler {
	s := &service{db: db, rules: rules, watchers: make(map[chan struct{}]string)}
	mux := http.NewServeMux()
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

func (s *service) rest(w http.ResponseWriter, r *http.Request) {
	raw, ok := strings.CutPrefix(r.Header.Get("Authorization"), "Bearer ")
	u, err := s.db.Authenticate(raw)
	if !ok || err != nil {
		reply(w, 401, "Invalid or revoked token")
		return
	}
	id := r.PathValue("room")
	switch r.Pattern {
	case "POST /api/rooms":
		id, err = s.db.Create(u.ID)
	case "POST /api/rooms/{room}/join":
		err = s.join(id, u)
	default:
		var input struct {
			Version *int
			Command string
		}
		d := json.NewDecoder(http.MaxBytesReader(w, r.Body, 2048))
		d.DisallowUnknownFields()
		if d.Decode(&input) != nil || input.Version == nil || d.Decode(new(any)) != io.EOF {
			reply(w, 400, "Invalid command")
			return
		}
		err = s.execute(id, u, *input.Version, input.Command)
	}
	switch {
	case errors.Is(err, sql.ErrNoRows):
		reply(w, 403, "Room unavailable")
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
	room, err := s.db.Room(id)
	if err != nil {
		return err
	}
	if u == room.Host || u == room.Opponent {
		return nil
	}
	if room.Opponent.ID != 0 {
		return sql.ErrNoRows
	}
	var seed [4]byte
	rand.Read(seed[:])
	game, err := engine.New(s.rules, []string{room.Host.Name, u.Name}, binary.LittleEndian.Uint32(seed[:]))
	if err != nil {
		return err
	}
	data, err := json.Marshal(game)
	if err != nil {
		return err
	}
	return s.db.Join(id, u.ID, data)
}

func (s *service) load(id string, u store.User) (store.Room, engine.State, int, error) {
	room, err := s.db.Room(id)
	var game engine.State
	if err != nil {
		return room, game, 0, err
	}
	actor := 0
	if u != room.Host {
		if u != room.Opponent {
			return room, game, 0, sql.ErrNoRows
		}
		actor = 1
	}
	if room.Snapshot != nil {
		err = json.Unmarshal(room.Snapshot, &game)
	}
	return room, game, actor, err
}

func (s *service) execute(id string, u store.User, version int, command string) error {
	room, current, actor, err := s.load(id, u)
	if err != nil {
		return err
	}
	if room.Snapshot == nil {
		return engine.ErrInvalid
	}
	next, err := engine.Execute(current, s.rules, actor, version, command)
	if err != nil {
		return err
	}
	data, err := json.Marshal(next)
	if err != nil {
		return err
	}
	return s.db.Save(id, room.Snapshot, data)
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
	for {
		user, err := s.db.Authenticate(auth.Token)
		if err != nil {
			conn.Close(websocket.StatusPolicyViolation, "Invalid token")
			return
		}
		room, game, actor, err := s.load(auth.Room, user)
		if err != nil {
			conn.Close(websocket.StatusPolicyViolation, "Room unavailable")
			return
		}
		var payload any = map[string]bool{"Waiting": true}
		if room.Snapshot != nil {
			payload = game.View(s.rules, actor)
		}
		writeCtx, stop := context.WithTimeout(ctx, 5*time.Second)
		err = wsjson.Write(writeCtx, conn, payload)
		stop()
		if err != nil {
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
