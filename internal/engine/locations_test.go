package engine_test

import (
	"encoding/json"
	"testing"

	"paizin.land/board/internal/content"
	"paizin.land/board/internal/engine"
)

func TestLocationConquestAndVisits(t *testing.T) {
	r := content.Campus()
	for i := range r.Board {
		r.Board[i].Price = 5
		r.Board[i].Kind = "neutral"
		r.Board[i].Deck = nil
	}
	s := start(t, r)
	s = act(t, s, r, "roll")
	pos := s.Players[0].Position
	if s.Phase != "location" || s.Owners[pos] != -1 {
		t.Fatal(s)
	}
	if _, err := engine.Execute(s, r, 1, s.Version, "conquer"); err != engine.ErrInvalid {
		t.Fatal(err)
	}
	old := s
	s = act(t, s, r, "conquer")
	if s.Owners[pos] != 0 || s.Players[0].Reputation != 0 || old.Owners[pos] != -1 {
		t.Fatal(s)
	}
	if _, err := engine.Execute(s, r, 0, old.Version, "conquer"); err != engine.ErrInvalid {
		t.Fatal(err)
	}
	s.Active = 1
	s.Players[1].Position = pos
	s.Phase = "location"
	raw, err := json.Marshal(s)
	if err != nil {
		t.Fatal(err)
	}
	var restored engine.State
	if err := json.Unmarshal(raw, &restored); err != nil {
		t.Fatal(err)
	}
	restored = act(t, restored, r, "pay")
	if restored.Players[0].Reputation != 1 || restored.Players[1].Reputation != 4 || restored.Owners[pos] != 0 {
		t.Fatal(restored)
	}
	s.Players[1].Reputation = 0
	s = act(t, s, r, "pay")
	if s.Phase != "end" || s.Players[0].Reputation != 0 || s.Players[1].Reputation != 0 || s.Log[len(s.Log)-1] != "Reconciliation triggered" {
		t.Fatal(s)
	}
}

func TestLocationAfterCardChoice(t *testing.T) {
	r := fixed("mural")
	for i := range r.Board {
		r.Board[i].Price = 5
	}
	s := act(t, start(t, r), r, "roll")
	if s.Phase != "choose" {
		t.Fatal(s)
	}
	s = act(t, s, r, "choose:help")
	if s.Phase != "location" || s.Players[0].Reputation != 6 {
		t.Fatal(s)
	}
	s = act(t, s, r, "skip-location")
	if s.Phase != "end" {
		t.Fatal(s)
	}
}

func TestUnaffordableConquestAndFight(t *testing.T) {
	r := content.Campus()
	for i := range r.Board {
		r.Board[i].Price = 10
		r.Board[i].Deck = nil
	}
	s := act(t, start(t, r), r, "roll")
	pos := s.Players[0].Position
	if len(s.View(r, 0).Actions) != 1 || s.View(r, 0).Actions[0].ID != "skip-location" {
		t.Fatal(s.View(r, 0).Actions)
	}
	if _, err := engine.Execute(s, r, 0, s.Version, "conquer"); err != engine.ErrInvalid {
		t.Fatal(err)
	}
	s.Owners[pos] = 1
	s = act(t, s, r, "fight")
	if s.Phase != "end" || s.Owners[pos] != 1 || s.Players[0].Reputation != 5 {
		t.Fatal(s)
	}
}

func TestLocationCatalogIsSaved(t *testing.T) {
	r := content.Campus()
	for i := range r.Board {
		r.Board[i].Price = 5
		r.Board[i].Deck = nil
	}
	s := start(t, r)
	r.Board[4].Price = 99
	r.Board[4].Name = "Changed"
	s = act(t, s, r, "roll")
	v := s.View(r, 0)
	if v.Locations[4].Price != 5 || v.Board[4] == "Changed" {
		t.Fatal(v)
	}
}
