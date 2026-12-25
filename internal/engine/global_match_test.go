package engine_test

import (
	"encoding/json"
	"fmt"
	"math/rand"
	"os"
	"slices"
	"strconv"
	"strings"
	"testing"

	"paizin.land/board/internal/engine"
	"paizin.land/board/internal/store"
)

func TestRandomGlobalIntervals(t *testing.T) {
	// Shipped IDs and their draw windows follow the random event table in GAME_RULES.md.
	expected := make(map[string][2]int)
	for _, span := range []struct{ firstID, lastID, start, end int }{
		{1, 6, 2, 3}, {7, 12, 5, 6}, {13, 18, 8, 9}, {19, 24, 11, 12},
		{25, 30, 14, 15}, {31, 41, 17, 20}, {42, 47, 22, 23}, {48, 50, 17, 20},
	} {
		for id := span.firstID; id <= span.lastID; id++ {
			expected[fmt.Sprintf("global-r%02d", id)] = [2]int{span.start, span.end}
		}
	}
	for _, row := range store.DefaultGlobalCards() {
		var card engine.Event
		if err := json.Unmarshal([]byte(row.Definition), &card); err != nil {
			t.Fatal(err)
		}
		if card.GlobalType != "random" {
			continue
		}
		want, ok := expected[row.ID]
		if !ok || [2]int{card.MinGlobalOrder, card.MaxGlobalOrder} != want {
			t.Fatalf("%s: unexpected interval %d–%d, expected %v", row.ID, card.MinGlobalOrder, card.MaxGlobalOrder, want)
		}
		delete(expected, row.ID)
	}
	if len(expected) > 0 {
		t.Fatalf("missing random events: %v", expected)
	}
}

func TestGlobalMatches(t *testing.T) {
	rules := engine.Rules{StartingReputation: 50, RequireGlobalCalendar: true, Cards: map[string]engine.Event{}, PlayerChoices: []engine.PlayerChoice{{Category: "ability", ID: "ability", Name: "Ability"}}}
	for _, choice := range store.DefaultPlayerChoices() {
		rules.PlayerChoices = append(rules.PlayerChoices, engine.PlayerChoice{Category: choice.Category, ID: choice.ID, Name: choice.Name})
	}
	for _, loc := range store.DefaultLocations() {
		rules.Board = append(rules.Board, engine.Space{ID: loc.ID, Name: loc.Name, Kind: loc.Kind, Price: loc.Price})
	}
	rows := append(append(store.DefaultGlobalCards(), store.DefaultActionCards()...), store.DefaultHeroineCards()...)
	for _, row := range rows {
		var event engine.Event
		if err := json.Unmarshal([]byte(row.Definition), &event); err != nil {
			t.Fatal(err)
		}
		rules.Cards[row.ID] = event
	}
	games := 10
	if v := os.Getenv("GLOBAL_SIMULATIONS"); v != "" {
		if n, err := strconv.Atoi(v); err == nil && n > 0 {
			games = n
		}
	}
	strategy := os.Getenv("HEROINE_STRATEGY")
	abilitySimulation := os.Getenv("ABILITY_SIMULATIONS") != ""
	if abilitySimulation {
		n, err := strconv.Atoi(os.Getenv("ABILITY_SIMULATIONS"))
		if err != nil || n < 1 {
			t.Fatal("ABILITY_SIMULATIONS must be a positive number")
		}
		games = n
	}
	abilityIDs := []string{"the-scholar", "the-athlete", "high-roller", "one-and-only", "social-butterfly", "rich-kid", "king-of-the-hill", "school-bully", "comeback-kid", "teachers-pet"}
	type abilityStats struct {
		games, score, properties, hearts3, hearts5, losses int
		wins                                               float64
	}
	stats := map[string]*abilityStats{}
	for _, id := range abilityIDs {
		stats[id] = &abilityStats{}
	}
	heroines := []string{"yaz", "alyaa", "roze", "honey"}
	var confessionWins int
	var milestones [3]int
	var conversions [4][3]int
	var turns, actionDraws, heroineDraws, strength, intelligence, owned, hearts3, hearts4, hearts5 int
	var wins [4]int
	var scores [4]int
	seedOffset := 0
	if raw := os.Getenv("ABILITY_SEED_OFFSET"); raw != "" {
		var err error
		seedOffset, err = strconv.Atoi(raw)
		if err != nil || seedOffset < 0 {
			t.Fatal("ABILITY_SEED_OFFSET must be nonnegative")
		}
	}
	for seed := seedOffset; seed < seedOffset+games; seed++ {
		state, err := engine.New(rules, []string{"A", "B", "C", "D"}, uint32(seed))
		if err != nil {
			t.Fatal(err)
		}
		abilityRandom := rand.New(rand.NewSource(int64(seed) + 918273))
		for actor := 0; actor < 4; actor++ {
			ability := "ability"
			if abilitySimulation {
				ability = abilityIDs[abilityRandom.Intn(len(abilityIDs))]
			}
			commands := []string{"select:ability:" + ability}
			if ability == "one-and-only" {
				commands = append(commands, "select:heroine:"+heroines[abilityRandom.Intn(len(heroines))])
			}
			commands = append(commands, fmt.Sprintf("select:house:%s", []string{"pahlawan", "panglima", "pendekar", "pewira"}[(actor+seed)%4]), fmt.Sprintf("select:class:%s", []string{"budi", "usaha", "jaya", "maju"}[(actor+seed)%4]))
			for _, cmd := range commands {
				state, err = engine.Execute(state, actor, state.Version, cmd)
				if err != nil {
					t.Fatalf("setup %d %s: %v", actor, cmd, err)
				}
			}
		}
		random := rand.New(rand.NewSource(int64(seed)))
		lastTurn, changes := -1, 0
		for step := 0; state.Phase != "finished"; step++ {
			if step > 4000 {
				t.Fatalf("seed %d stalled at %s", seed, state.Phase)
			}
			actor := state.Active
			if state.Reconciliation != nil {
				actor = state.Reconciliation.Player
			}
			var actions []engine.Action
			turn := state.Round*4 + state.Active
			if turn != lastTurn {
				lastTurn, changes = turn, 0
			}
			for _, action := range state.View(actor).Actions {
				if state.Phase != "roll" || !strings.HasPrefix(action.ID, "select:") || (strategy == "" && seed%6 == 5 && changes == 0) {
					actions = append(actions, action)
				}
			}
			if len(actions) == 0 {
				t.Fatalf("seed %d no actions at %s", seed, state.Phase)
			}
			action := actions[random.Intn(len(actions))].ID
			var preferred []string
			switch seed % 6 {
			case 1:
				preferred = []string{"conquer", "fight"}
			case 2:
				preferred = []string{"basic:energy-drink", "basic:senior-backup"}
			case 3:
				preferred = []string{"basic:nota-bocor"}
			case 4:
				preferred = []string{"romance:"}
			case 5:
				if changes == 0 {
					preferred = []string{"select:"}
				}
			}
			if strategy != "" {
				preferred = []string{"romance:"}
				if strategy == "focused" && state.Phase == "choose" {
					card := state.Catalog[state.Pending.Card]
					switch card.HeroineMode {
					case "meet":
						p := state.Players[actor]
						h := card.HeroineConfig
						stat := p.Strength
						if h.Intelligence > 0 {
							stat = p.Intelligent
						}
						preferred = []string{"choose:practice"}
						if stat >= 15 && state.Inventory[actor][h.Heart4Item] < h.Heart4ItemCount {
							preferred = []string{"choose:item"}
						}
					case "ordinary":
						preferred = []string{"choose:practice"}
					case "special":
						preferred = []string{"choose:challenge", "choose:study", "choose:records", "choose:lunch"}
					}
				}
			}
			for _, prefix := range preferred {
				found := false
				for _, candidate := range actions {
					if candidate.ID == prefix || (strings.HasSuffix(prefix, ":") && strings.HasPrefix(candidate.ID, prefix)) {
						action = candidate.ID
						found = true
						break
					}
				}
				if found {
					break
				}
			}
			if strings.HasPrefix(action, "select:") {
				changes++
			}
			phase := state.Phase
			state, err = engine.Execute(state, actor, state.Version, action)
			if err != nil {
				t.Fatalf("seed %d phase %s action %s: %v", seed, phase, action, err)
			}
			if strategy == "" && !abilitySimulation && step%20 == 0 {
				data, err := json.Marshal(state)
				if err != nil {
					t.Fatal(err)
				}
				if err := json.Unmarshal(data, &state); err != nil {
					t.Fatal(err)
				}
			}
		}
		if len(state.GlobalHistory) != 25 || state.GlobalHistory[24] != "global-habis-sekolah" || len(state.Winners) == 0 {
			t.Fatalf("seed %d did not finish via calendar", seed)
		}
		randomIDs := map[string]bool{}
		for i, id := range state.GlobalHistory {
			event := rules.Cards[id]
			draw := i + 1
			if event.GlobalType == "scheduled" && event.GlobalOrder == draw {
				continue
			}
			if event.GlobalType != "random" || randomIDs[id] || draw < event.MinGlobalOrder || draw > event.MaxGlobalOrder {
				t.Fatalf("seed %d: invalid Global draw %d (%s)", seed, draw, id)
			}
			randomIDs[id] = true
		}
		if len(randomIDs) != 14 {
			t.Fatalf("seed %d: got %d random draws, want 14 random and 11 scheduled", seed, len(randomIDs))
		}
		turns += (state.Round-1)*4 + state.Active + 1
		actionDraws += state.DrawCounts["action"]
		heroineDraws += state.DrawCounts["heroine"]
		for _, winner := range state.Winners {
			wins[winner]++
		}
		for _, winner := range state.Winners {
			if slices.ContainsFunc(heroines, func(id string) bool { return state.Players[winner].Hearts[id] == 5 }) {
				confessionWins++
				break
			}
		}
		finalView := state.View(0)
		for seat, score := range finalView.TotalReputation {
			scores[seat] += score
			if abilitySimulation {
				p := state.Players[seat]
				v := stats[p.Ability]
				v.games++
				v.score += score
				v.losses += p.ComebackCount
				for _, h := range p.Hearts {
					if h >= 3 {
						v.hearts3++
					}
					if h >= 5 {
						v.hearts5++
					}
				}
				for _, winner := range state.Winners {
					if winner == seat {
						v.wins += 1 / float64(len(state.Winners))
					}
				}
				for _, owner := range state.Owners {
					if owner == seat {
						v.properties++
					}
				}
			}
		}
		for _, owner := range state.Owners {
			if owner >= 0 {
				owned++
			}
		}
		best := 0
		for _, player := range state.Players {
			strength += player.Strength
			intelligence += player.Intelligent
			for j, id := range heroines {
				heart := player.Hearts[id]
				best = max(best, heart)
				for k := 3; k <= heart; k++ {
					conversions[j][k-3]++
				}
				if heart >= 3 {
					hearts3++
				}
				if heart >= 4 {
					hearts4++
				}
				if heart >= 5 {
					hearts5++
				}
			}
		}
		for k := 3; k <= best; k++ {
			milestones[k-3]++
		}
	}
	if abilitySimulation {
		for _, id := range abilityIDs {
			v := stats[id]
			if v.games > 0 {
				t.Logf("ability %s appearances %d win %.2f%% mean score %.1f properties %.2f H3 %.2f H5 %.2f comeback %.2f", id, v.games, 100*v.wins/float64(v.games), float64(v.score)/float64(v.games), float64(v.properties)/float64(v.games), float64(v.hearts3)/float64(v.games), float64(v.hearts5)/float64(v.games), float64(v.losses)/float64(v.games))
			}
		}
	}
	t.Logf("strategy %q games with H5 winner %d, games reaching H3–5 %v, relationships H3–5 by Yaz/Alyaa/Roze/Honey %v", strategy, confessionWins, milestones, conversions)
	t.Logf("%d games, mean %.1f turns, %.1f Action draws, %.1f Heroine draws, %.1f properties, Strength %.1f, Intelligence %.1f, hearts 3/4/5 %d/%d/%d, winners by seat %v, aggregate scores by seat %v", games, float64(turns)/float64(games), float64(actionDraws)/float64(games), float64(heroineDraws)/float64(games), float64(owned)/float64(games), float64(strength)/float64(games*4), float64(intelligence)/float64(games*4), hearts3, hearts4, hearts5, wins, scores)
}

// Exercise the shipped abilities in complete games during the ordinary test suite.
func TestAbilityMatches(t *testing.T) {
	t.Setenv("ABILITY_SIMULATIONS", "20")
	TestGlobalMatches(t)
}
