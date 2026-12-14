package engine_test

import (
	"encoding/json"
	"reflect"
	"testing"

	"paizin.land/board/internal/content"
	"paizin.land/board/internal/engine"
)

func start(t *testing.T, r engine.Rules) engine.State {
	t.Helper()
	s, err := engine.New(r, []string{"Ada", "Lin"}, 1)
	if err != nil {
		t.Fatal(err)
	}
	return s
}

func act(t *testing.T, s engine.State, r engine.Rules, id string) engine.State {
	t.Helper()
	n, err := engine.Execute(s, r, s.Active, s.Version, id)
	if err != nil {
		t.Fatal(err)
	}
	return n
}

func fixed(id string) engine.Rules {
	r := content.Campus()
	for i := range r.Board {
		r.Board[i].Deck = []string{id}
	}
	return r
}

func TestSeededTurn(t *testing.T) {
	r := content.Campus()
	s := start(t, r)
	if s.Active != 0 || s.Phase != "roll" || s.Players[0].Reputation != 5 || s.Players[1].BaseFocus != 1 {
		t.Fatal(s)
	}
	n := act(t, s, r, "roll")
	if !reflect.DeepEqual(n, act(t, start(t, r), r, "roll")) || n.Die != 4 || n.Players[0].Position != 4 || n.Players[0].Reputation != 7 || n.Players[1].Reputation != 5 {
		t.Fatal(n)
	}
	if !reflect.DeepEqual(s, start(t, r)) || act(t, n, r, "end").Active != 1 {
		t.Fatal("turn ownership or mutation")
	}
}

func TestRejectAndRollback(t *testing.T) {
	r := fixed("assembly")
	s := start(t, r)
	for _, x := range []struct {
		actor, version int
		id             string
	}{{1, 0, "roll"}, {0, 1, "roll"}, {0, 0, "end"}, {0, 0, "roll:6"}} {
		if _, err := engine.Execute(s, r, x.actor, x.version, x.id); err != engine.ErrInvalid {
			t.Fatal(x)
		}
	}
	bad := r.Cards["assembly"]
	bad.Effects = append(bad.Effects, engine.Effect{Type: "reputation", Amount: -10})
	r.Cards["assembly"] = bad
	if _, err := engine.Execute(s, r, 0, 0, "roll"); err == nil || !reflect.DeepEqual(s, start(t, r)) {
		t.Fatal("partial transaction")
	}
}

func TestDecisionAndEligibility(t *testing.T) {
	r := fixed("mural")
	pending := act(t, start(t, r), r, "roll")
	raw, err := json.Marshal(pending)
	if err != nil {
		t.Fatal(err)
	}
	var s engine.State
	if err = json.Unmarshal(raw, &s); err != nil {
		t.Fatal(err)
	}
	if s.Phase != "choose" || s.Pending.Actor != 0 || len(s.View(r, 0).Actions) != 2 || len(s.View(r, 1).Actions) != 0 {
		t.Fatal(s)
	}
	for _, id := range []string{"end", "roll", "choose:fake"} {
		if _, err := engine.Execute(s, r, 0, 1, id); err != engine.ErrInvalid {
			t.Fatal(id)
		}
	}
	n := act(t, s, r, "choose:sponsor")
	if n.Players[0].Reputation != 4 || n.Owners[4] != 0 || n.Pending != nil || act(t, n, r, "end").View(r, 1).Players[0].Focus != 3 {
		t.Fatal(n)
	}
	r.StartingReputation = 0
	if _, err := engine.Execute(act(t, start(t, r), r, "roll"), r, 0, 1, "choose:sponsor"); err != engine.ErrInvalid {
		t.Fatal("unaffordable choice")
	}
}

func TestModifierOrder(t *testing.T) {
	r := fixed("study")
	s := start(t, r)
	for _, want := range []int{2, 2, 3} {
		s = act(t, s, r, "roll")
		if s.View(r, 0).Players[0].Focus != want {
			t.Fatal(s)
		}
		s = act(t, s, r, "end")
	}
	if s.View(r, 0).Players[0].Focus != 2 {
		t.Fatal(s)
	}
}

func TestGraduation(t *testing.T) {
	for _, id := range []string{"assembly", "relay"} {
		r := fixed(id)
		r.Rounds = 1
		r.Abilities["curious"].Effects[0].Amount = 20
		r.Abilities["rested"] = engine.Event{Title: "Rested"}
		r.Seats[1].Ability = "rested"
		r.Cards["relay"].Effects[0].Base = 0
		s := start(t, r)
		for _, cmd := range []string{"roll", "end", "roll", "end"} {
			s = act(t, s, r, cmd)
		}
		if s.Phase != "finished" {
			t.Fatal(s)
		}
		if id == "assembly" && (!reflect.DeepEqual(s.Winners, []int{0, 1}) || s.Players[0].Reputation != 8) {
			t.Fatal(s)
		}
		if id == "relay" && (!reflect.DeepEqual(s.Winners, []int{0}) || s.Players[0].Reputation != 9 || s.Players[1].Reputation != 6) {
			t.Fatal(s)
		}
		if _, err := engine.Execute(s, r, 1, s.Version, "roll"); err != engine.ErrInvalid {
			t.Fatal("game reopened")
		}
	}
}
