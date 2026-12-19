package engine_test

import (
	"fmt"
	"math"
	"os"
	"slices"
	"testing"

	"paizin.land/board/internal/engine"
	"paizin.land/board/internal/store"
)

// Run with PAIZIN_BALANCE=1 go test ./internal/engine -run TestFourPlayerBalance -timeout 20m -v.
func TestFourPlayerBalance(t *testing.T) {
	if os.Getenv("PAIZIN_BALANCE") != "1" {
		t.Skip("opt-in balance simulation")
	}
	const games = 50000
	names := []string{"A", "B", "C", "D"}
	heroines := []string{"yaz", "alyaa", "roze", "honey"}
	rules := engine.Rules{Rounds: 25, StartingReputation: 5}
	for _, space := range store.DefaultLocations() {
		rules.Board = append(rules.Board, engine.Space{ID: space.ID, Name: space.Name, Kind: space.Kind, Price: space.Price})
	}
	for _, scenario := range []struct {
		name        string
		mini, major int
		stack       bool
	}{{"unbuffed", 26, 26, false}, {"early", 6, 12, false}, {"standard", 10, 16, false}, {"late", 14, 21, false}, {"stacked", 10, 16, true}} {
		t.Run(scenario.name, func(t *testing.T) {
			var wins, seats, scores, distance, turns, jails, gates, captures, ownership, passive [4]float64
			for game := range games {
				s, err := engine.New(rules, names, uint32(game)*0x9e3779b9)
				if err != nil {
					t.Fatal(err)
				}
				completed := 0
				for s.Phase != "finished" {
					actor := s.Active
					if s.Reconciliation != nil {
						actor = s.Reconciliation.Player
					}
					build := (actor + game) % 4
					if s.Phase == "roll" && s.Round == scenario.mini {
						s.Players[actor].Hearts = map[string]int{heroines[build]: 3}
						if scenario.stack {
							s.Players[actor].Hearts[heroines[(build+1)%4]] = 3
						}
					}
					if s.Phase == "roll" && s.Round == scenario.major {
						s.Players[actor].Hearts[heroines[build]] = 5
					}
					command := balanceAction(s, actor)
					before := s
					s, err = engine.Execute(s, actor, s.Version, command)
					if err != nil {
						t.Fatalf("seed %d, phase %s, action %s: %v", game, before.Phase, command, err)
					}
					if command == "fight" && s.Owners[before.Players[actor].Position] == actor {
						captures[build]++
					}
					if command == "end" {
						completed++
						turns[build]++
						distance[build] += float64(s.Roll.Distance)
						if s.Roll.Jailed {
							jails[build]++
						} else {
							gates[build] += float64((startPosition(before) + s.Roll.Distance) / len(s.Locations))
						}
						passive[build] += float64(s.Players[actor].Reputation - before.Players[actor].Reputation)
					}
				}
				if completed != 100 {
					t.Fatal(completed)
				}
				for _, winner := range s.Winners {
					fraction := 1 / float64(len(s.Winners))
					wins[(winner+game)%4] += fraction
					seats[winner] += fraction
				}
				for _, owner := range s.Owners {
					if owner >= 0 {
						ownership[(owner+game)%4]++
					}
				}
				for seat, score := range s.View(0).TotalReputation {
					scores[(seat+game)%4] += float64(score)
				}
			}
			for build, name := range heroines {
				t.Logf("%s win %.2f%%, mean score %.1f, distance/turn %.3f, jail/turn %.3f%%, Gate/match %.2f, captures/match %.2f, properties at finish %.2f, passive income/match %.2f; seat %d win %.2f%%",
					name, wins[build]*100/games, scores[build]/games, distance[build]/turns[build], jails[build]*100/turns[build], gates[build]/games, captures[build]/games, ownership[build]/games, passive[build]/games, build+1, seats[build]*100/games)
			}
		})
	}
}

func startPosition(s engine.State) int {
	return (s.Players[s.Active].Position - s.Roll.Distance%len(s.Locations) + len(s.Locations)) % len(s.Locations)
}

func balanceAction(s engine.State, actor int) string {
	switch s.Phase {
	case "roll":
		return "roll"
	case "end":
		return "end"
	}
	view := s.View(actor)
	switch s.Phase {
	case "location":
		if slices.ContainsFunc(view.Actions, func(a engine.Action) bool { return a.ID == "conquer" }) {
			return "conquer"
		}
		if view.FightPreview != nil {
			return "fight"
		}
	case "adjust":
		best, chosen := math.Inf(-1), "keep-roll"
		for _, action := range view.Actions {
			distance := s.Roll.Distance
			if action.ID != "keep-roll" {
				var die, value int
				fmt.Sscanf(action.ID, "adjust:%d:%d", &die, &value)
				distance += value - s.Roll.Final[die]
			}
			raw := s.Players[actor].Position + distance
			pos := raw % len(s.Locations)
			owner := s.Owners[pos]
			value := 5 * float64(distance)
			if owner >= 0 && owner != actor {
				claim := s.ClaimValues[pos]
				price := s.Locations[pos].Price
				canFight := s.Players[actor].Reputation+20+200*(raw/len(s.Locations)) >= (price+1)/2
				if canFight && (s.Locations[pos].ID != "bilik-paizin" || s.Owners[21] == actor) {
					value += .45*float64(claim-(price+1)/2) - .55*float64((price+4)/5)
				} else {
					value -= float64((price + 9) / 10)
				}
			}
			if value > best {
				best, chosen = value, action.ID
			}
		}
		return chosen
	case "reconcile":
		best, bestValue := "", 0
		for pos, owner := range s.Owners {
			claim := s.ClaimValues[pos]
			if owner != actor || claim <= 0 {
				continue
			}
			if best == "" || (bestValue < view.ReconciliationDebt && claim > bestValue) || (claim >= view.ReconciliationDebt && claim < bestValue) {
				best, bestValue = fmt.Sprintf("surrender:%d", pos), claim
			}
		}
		return best
	}
	return view.Actions[0].ID
}
