package server

import (
	"net"
	"net/http"
	"strings"
	"time"

	"paizin.land/board/internal/store"
)

const sessionCookie = "__Host-paizin"

func credential(r *http.Request) string {
	if v := r.Header.Get("Authorization"); v != "" {
		if raw, ok := strings.CutPrefix(v, "Bearer "); ok {
			return raw
		}
		return ""
	}
	if c, err := r.Cookie(sessionCookie); err == nil {
		return c.Value
	}
	return ""
}

func setSession(w http.ResponseWriter, token string) {
	http.SetCookie(w, &http.Cookie{Name: sessionCookie, Value: token, Path: "/", HttpOnly: true, Secure: true, SameSite: http.SameSiteLaxMode, MaxAge: 365 * 24 * 3600})
}

type attempts struct {
	until time.Time
	count int
}

func (s *service) allow(r *http.Request) bool {
	ip, _, _ := net.SplitHostPort(r.RemoteAddr)
	if r.RemoteAddr == "@" {
		ip = r.Header.Get("X-Forwarded-For")
	}
	s.mu.Lock()
	defer s.mu.Unlock()
	now := time.Now()
	if now.After(s.cleanup) {
		for k, v := range s.requests {
			if now.After(v.until) {
				delete(s.requests, k)
			}
		}
		s.cleanup = now.Add(time.Minute)
	}
	key := ip + r.Pattern
	v := s.requests[key]
	if now.After(v.until) {
		v = attempts{until: now.Add(time.Minute)}
	}
	v.count++
	s.requests[key] = v
	return v.count <= 20
}

func (s *service) identity(w http.ResponseWriter, r *http.Request) {
	raw := credential(r)
	var err error
	if r.Pattern == "POST /api/guest" || r.Pattern == "POST /api/recovery/claim" || r.Pattern == "POST /api/login" {
		if existing, e := r.Cookie(sessionCookie); e == nil && existing.Value != "" && (r.Pattern != "POST /api/login" || raw != existing.Value) {
			if _, e = s.db.Authenticate(existing.Value); e == nil {
				reply(w, 409, "This browser already remembers a player. Open a separate browser profile to switch players.")
				return
			}
		}
	}
	switch r.Pattern {
	case "POST /api/guest", "PATCH /api/profile":
		var input struct{ Name string }
		if !decode(w, r, &input) || !store.ValidNickname(input.Name) {
			reply(w, 400, "Enter a nickname of 1 to 24 characters.")
			return
		}
		if r.Method == "POST" {
			raw, err = s.db.Register(input.Name)
		} else {
			u, e := s.db.Authenticate(raw)
			if e != nil {
				reply(w, 401, "Sign in again.")
				return
			}
			s.stateMu.Lock()
			err = s.db.Rename(u.ID, input.Name)
			s.stateMu.Unlock()
		}
	case "POST /api/recovery/claim":
		var input struct{ Code string }
		if !decode(w, r, &input) {
			reply(w, 400, "Invalid recovery link.")
			return
		}
		raw, err = s.db.Claim(input.Code)
		if err != nil {
			reply(w, 400, "This recovery link is invalid or expired.")
			return
		}
	}
	if err != nil {
		reply(w, 500, "Could not save this profile.")
		return
	}
	u, err := s.db.Authenticate(raw)
	if err != nil {
		if r.Method == "GET" && raw == "" {
			reply(w, 200, map[string]string{"name": ""})
			return
		}
		reply(w, 401, "Your sign-in is no longer valid.")
		return
	}
	if r.Pattern == "POST /api/recovery" {
		code, e := s.db.Recovery(u, raw)
		if e != nil {
			reply(w, 500, "Cannot create recovery link.")
			return
		}
		reply(w, 200, map[string]string{"code": code})
		return
	}
	setSession(w, raw)
	reply(w, 200, map[string]any{"name": u.Name, "id": u.ID})
}
