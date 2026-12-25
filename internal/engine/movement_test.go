package engine

import (
	"encoding/json"
	"slices"
	"testing"
)

func TestFourPlayerMovementAndBuffs(t *testing.T) {
	board := []Space{{ID: "gate"}, {ID: "a", Kind: "academic", Price: 51}, {ID: "bilik-disiplin"}, {ID: "b", Kind: "sports", Price: 1000}}
	rules := Rules{Board: board, Cards: map[string]Event{"event": {Category: "action", Title: "Event", Target: "self"}}}
	names := []string{"A", "B", "C", "D"}
	newGame := func(seed uint32) State {
		s, err := New(rules, names, seed)
		if err != nil {
			t.Fatal(err)
		}
		return s
	}
	run := func(s State, command string) State {
		next, err := Execute(s, s.Active, s.Version, command)
		if err != nil {
			t.Fatal(err)
		}
		return next
	}
	var seen [7][7]bool
	count := 0
	var jail, extra State
	for seed := uint32(0); count < 36 || jail.Roll.Throws == nil || extra.Roll.Throws == nil; seed++ {
		if seed > 10000 {
			t.Fatal("missing dice cases")
		}
		s := newGame(seed)
		s.Players[0].Hearts = map[string]int{"honey": 5}
		s = run(s, "roll")
		a, b := s.Roll.Throws[0][0], s.Roll.Throws[0][1]
		if !seen[a][b] {
			seen[a][b] = true
			count++
		}
		if s.Roll.Jailed {
			jail = s
			if s.DrawCounts["action"] != 0 || s.Roll.Distance != 0 || s.Players[0].Position != 2 || s.Phase != "end" {
				t.Fatal(s)
			}
			reward := 0
			for _, dice := range s.Roll.Throws[:len(s.Roll.Throws)-1] {
				if dice[0] == dice[1] {
					reward += 25
				}
			}
			if s.Players[0].Reputation != reward || s.Roll.HoneyReputation != reward {
				t.Fatal(s.Log)
			}
		} else {
			if s.DrawCounts["action"] != 1 || s.Players[0].Position != s.Roll.Distance%len(board) {
				t.Fatal(s.Log)
			}
			if a-b == 1 || b-a == 1 {
				exp := 20 + 200*(s.Roll.Distance/len(board))
				for _, dice := range s.Roll.Throws {
					if dice[0] == dice[1] {
						exp += 25
					}
				}
				if len(s.Roll.Throws) < 2 || s.Players[0].Reputation != exp || s.Roll.HoneyExtraThrow != 2 || s.Roll.HoneyReputation != exp-20-200*(s.Roll.Distance/len(board)) {
					t.Fatal(s.Log)
				}
				extra = s
			}
		}
	}

	for _, hearts := range []int{3, 5} {
		s := newGame(1)
		s.Players[0].Hearts = map[string]int{"yaz": hearts}
		s = run(s, "roll")
		if s.Phase != "adjust" || s.DrawCounts["action"] != 0 || s.Players[0].Position != 0 {
			t.Fatal(s)
		}
		raw, err := json.Marshal(s)
		if err != nil {
			t.Fatal(err)
		}
		var restored State
		if err := json.Unmarshal(raw, &restored); err != nil {
			t.Fatal(err)
		}
		command := "adjust:1:3"
		if hearts == 3 {
			if _, err := Execute(s, 0, s.Version, command); err != ErrInvalid {
				t.Fatal(err)
			}
			command = "adjust:1:2"
		}
		next := run(restored, command)
		if next.DrawCounts["action"] != 1 || next.Roll.Distance != s.Roll.Distance+hearts/2 ||
			!slices.Equal(next.Roll.Throws, s.Roll.Throws) || next.Roll.Final == s.Roll.Final {
			t.Fatal(next.Log)
		}
	}

	s := newGame(0)
	s.Players[0].Hearts = map[string]int{"roze": 3, "alyaa": 3}
	s.Players[0].Position, s.Players[0].Reputation, s.Phase = 1, 36, "location"
	if !s.View(0).RozeDiscount || s.View(1).RozeDiscount {
		t.Fatal("missing or misattributed purchase discount")
	}
	s = run(s, "conquer")
	if s.ClaimValues[1] != 36 || s.Players[0].Reputation != 0 {
		t.Fatal(s)
	}
	if f := s.fightPreview(0, 3, 1); f.Chance != 61 || f.WinCost != 500 {
		t.Fatal(f)
	}
	s.Players[0].Hearts["alyaa"] = 5
	if f := s.fightPreview(0, 3, 1); f.Chance != 81 || f.WinCost != 400 {
		t.Fatal(f)
	}
	s.Players[0].Position, s.Players[0].Reputation, s.Phase = 3, 400, "location"
	s.Owners[3], s.ClaimValues[3] = 1, 825
	if s.View(0).AlyaaBonus != 18 || s.View(1).AlyaaBonus != 0 {
		t.Fatal("missing or misattributed sports attack bonus")
	}
	if !slices.ContainsFunc(s.View(0).Actions, func(a Action) bool { return a.ID == "fight" }) {
		t.Fatal("discounted fight unavailable")
	}
	s.Players[0].Strength = 40
	for seed := uint32(0); ; seed++ {
		rng := s
		rng.Seed = seed
		if rng.draw(100) < 85 {
			s.Seed = seed
			break
		}
	}
	captured := run(s, "fight")
	if captured.Owners[3] != 0 || captured.ClaimValues[3] != 825 || captured.Players[0].Reputation != 0 ||
		captured.Players[1].Reputation != 400 {
		t.Fatal(captured)
	}

	s.Active, s.Round, s.Phase = 3, 25, "end"
	s.Owners[1] = 3
	s.Players[3].Hearts = map[string]int{"roze": 5}
	s = run(s, "end")
	if s.Round != 26 || s.Phase != "roll" || s.Players[3].Reputation != 11 {
		t.Fatal(s)
	}
}

func TestRozeIncomeCap(t *testing.T) {
	board := make([]Space, 8)
	for i := range board {
		board[i].Kind = "academic"
	}
	s, err := New(Rules{Board: board}, []string{"A", "B", "C", "D"}, 0)
	if err != nil {
		t.Fatal(err)
	}
	s.Players[0].Hearts = map[string]int{"roze": 5}
	for i := range s.Owners {
		s.Owners[i] = 0
	}
	s.Phase = "end"
	next, err := Execute(s, 0, s.Version, "end")
	if err != nil || next.Players[0].Reputation != 70 {
		t.Fatal(next, err)
	}
	if result := next.View(1).PropertyIncomeResult; result == nil || result.Player != 0 || result.Amount != 70 || result.RozeBonus != 30 {
		t.Fatal("missing income receipt", result)
	}
}
