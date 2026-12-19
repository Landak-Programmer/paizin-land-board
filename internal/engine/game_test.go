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
	if s.Active != 0 || s.Phase != "roll" || s.Players[0].Reputation != 5 {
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
	s := act(t, start(t, r), r, "roll")
	raw, err := json.Marshal(s)
	if err != nil {
		t.Fatal(err)
	}
	if err := json.Unmarshal(raw, &s); err != nil {
		t.Fatal(err)
	}
	if s.Phase != "choose" || len(s.View(r, 0).Actions) != 1 || len(s.View(r, 1).Actions) != 0 {
		t.Fatal(s)
	}
	if _, err := engine.Execute(s, r, 0, s.Version, "choose:sponsor"); err != engine.ErrInvalid {
		t.Fatal(err)
	}
	s = act(t, s, r, "choose:help")
	if s.Players[0].Reputation != 6 || s.Owners[4] != -1 {
		t.Fatal(s)
	}
}

func TestGraduation(t *testing.T) {
	r := fixed("assembly")
	r.Rounds = 1
	s := start(t, r)
	for _, cmd := range []string{"roll", "end", "roll", "end"} {
		s = act(t, s, r, cmd)
	}
	if s.Phase != "finished" || !reflect.DeepEqual(s.Winners, []int{0, 1}) {
		t.Fatal(s)
	}
}
