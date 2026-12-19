package engine_test

import (
	"encoding/json"
	"math/rand"
	"strings"
	"testing"

	"paizin.land/board/internal/engine"
	"paizin.land/board/internal/store"
)

func TestBasicCatalogAndFourPlayerMatches(t *testing.T) {
	cards := store.DefaultActionCards()
	if len(cards) != 50 {
		t.Fatalf("got %d cards", len(cards))
	}
	rules := engine.Rules{Rounds: 25, StartingReputation: 5, Cards: map[string]engine.Event{}}
	weight := 0
	for _, card := range cards {
		if _, exists := rules.Cards[card.ID]; exists {
			t.Fatalf("duplicate ID %s", card.ID)
		}
		var event engine.Event
		if err := json.Unmarshal([]byte(card.Definition), &event); err != nil {
			t.Fatal(err)
		}
		if event.Category != "action" || event.Target != "self" || event.Title == "" || event.Description == "" {
			t.Fatalf("invalid %s", card.ID)
		}
		if event.ActionMode != "" && !engine.SupportedBasicCard(card.ID, event.ActionMode) {
			t.Fatalf("unsupported %s", card.ID)
		}
		weight += event.DrawWeight
		rules.Cards[card.ID] = event
	}
	if weight != 156 {
		t.Fatalf("total weight %d", weight)
	}
	for _, card := range store.DefaultHeroineCards() {
		var event engine.Event
		if err := json.Unmarshal([]byte(card.Definition), &event); err != nil {
			t.Fatal(err)
		}
		rules.Cards[card.ID] = event
	}
	for _, loc := range store.DefaultLocations() {
		rules.Board = append(rules.Board, engine.Space{ID: loc.ID, Name: loc.Name, Kind: loc.Kind, Price: loc.Price})
	}
	const games = 60
	var actionDraws, heroineDraws, usedCards, finalStrength, finalIntelligence, finalReputation int
	for seed := 0; seed < games; seed++ {
		state, err := engine.New(rules, []string{"A", "B", "C", "D"}, uint32(seed))
		if err != nil {
			t.Fatal(err)
		}
		random := rand.New(rand.NewSource(int64(seed)))
		for step := 0; state.Phase != "finished"; step++ {
			if step > 4000 {
				t.Fatalf("seed %d stalled at %s", seed, state.Phase)
			}
			actor := state.Active
			if state.Reconciliation != nil {
				actor = state.Reconciliation.Player
			}
			actions := state.View(actor).Actions
			if len(actions) == 0 {
				t.Fatalf("seed %d phase %s has no actions", seed, state.Phase)
			}
			action := actions[random.Intn(len(actions))].ID
			if strings.HasPrefix(action, "basic:") || action == "roll:reroll" || action == "card:reject" || action == "fight:retry" || action == "fight:reduce-loss" || action == "reconcile:appeal" || (strings.HasPrefix(action, "move:") && action != "move:continue") {
				usedCards++
			}
			prior := state
			state, err = engine.Execute(state, actor, state.Version, action)
			if err != nil {
				t.Fatalf("seed %d phase %s command %s: %v", seed, prior.Phase, action, err)
			}
			data, err := json.Marshal(state)
			if err != nil {
				t.Fatal(err)
			}
			if err := json.Unmarshal(data, &state); err != nil {
				t.Fatal(err)
			}
		}
		if state.Round != 25 || len(state.Winners) == 0 {
			t.Fatalf("seed %d did not complete", seed)
		}
		actionDraws += state.DrawCounts["action"]
		heroineDraws += state.DrawCounts["heroine"]
		for _, p := range state.Players {
			finalStrength += p.Strength
			finalIntelligence += p.Intelligent
			finalReputation += p.Reputation
		}
	}
	t.Logf("%d randomized matches: action draws %.1f/match, heroine draws %.1f/match, attempted card activations %.1f/match, final Strength %.1f, Intelligence %.1f, usable reputation %.1f per player", games, float64(actionDraws)/games, float64(heroineDraws)/games, float64(usedCards)/games, float64(finalStrength)/(games*4), float64(finalIntelligence)/(games*4), float64(finalReputation)/(games*4))
}
