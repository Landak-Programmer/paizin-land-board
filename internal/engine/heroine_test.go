package engine

import (
	"encoding/json"
	"testing"
)

func TestHeroineProgressionAndCompetition(t *testing.T) {
	h := &HeroineConfig{Name: "A", Strength: 11, Intelligence: 10, Heart3Locations: []string{"school"}, Heart4Locations: []string{"school"}, Heart5Locations: []string{"school"}}
	card := Event{Title: "Meet A", Category: "heroine", Heroine: "a", Target: "self", HeroineConfig: h}
	s, err := New(Rules{Board: []Space{{Kind: "school"}}, Cards: testHeroineDeck(card)}, []string{"A", "B", "C", "D"}, 1)
	if err != nil {
		t.Fatal(err)
	}
	s.encounter(0, card)
	s.encounter(0, card)
	if s.Players[0].Hearts["a"] != 1 || s.Players[0].NonUsableReputation != 100 {
		t.Fatal("stat requirement ignored")
	}
	s.Players[0].Strength = 11
	s.encounter(0, card)
	s.Locations[0].Kind = "other"
	s.encounter(0, card)
	if s.Players[0].Hearts["a"] != 2 || s.Players[0].NonUsableReputation != 200 {
		t.Fatal("location requirement ignored")
	}
	s.Locations[0].Kind = "school"
	s.encounter(0, card)
	if s.Players[0].NonUsableReputation != 300 || s.Players[0].Reputation != 0 {
		t.Fatal("heart rewards must be non-usable")
	}
	for i := 0; i < 3; i++ {
		s.Players[1].Strength = 11
		s.encounter(1, card)
	}
	if !s.canReceiveRomance(0, DateInvitation) || !s.canReceiveRomance(1, DateInvitation) {
		t.Fatal("friends should be eligible for date")
	}
	if err := s.addRomanticCard(0, DateInvitation); err != nil {
		t.Fatal(err)
	}
	if s.canReceiveRomance(0, DateInvitation) || s.partner("a") != -1 {
		t.Fatal("drawing a card must not claim a heroine or permit duplicates")
	}
	if err := s.addRomanticCard(1, DateInvitation); err != nil {
		t.Fatal(err)
	}
	s.Phase = "end"
	next, err := Execute(s, 0, s.Version, "romance:date-invitation:a")
	if err != nil {
		t.Fatal(err)
	}
	if s.Players[0].Hearts["a"] != 3 || s.Inventory[0][DateInvitation] != 1 {
		t.Fatal("original state changed")
	}
	if next.partner("a") != 0 || next.hasItem(0, DateInvitation) || !next.canReceiveRomance(0, Confession) || next.Players[0].NonUsableReputation != 400 {
		t.Fatal("date transition incorrect")
	}
	if result := next.View(1).EncounterResult; result == nil || result.Mode != "romantic" || result.Heroine != "a" || result.Amount != 100 {
		t.Fatal("missing public date result")
	}
	next.Active = 1
	if _, err := Execute(next, 1, next.Version, "romance:date-invitation:a"); err == nil || !next.hasItem(1, DateInvitation) {
		t.Fatal("competing claim consumed card")
	}
	next.Active = 0
	if err := next.addRomanticCard(0, Confession); err != nil {
		t.Fatal(err)
	}
	next.Locations[0].Kind = "other"
	if _, err := Execute(next, 0, next.Version, "romance:confession:a"); err == nil || !next.hasItem(0, Confession) {
		t.Fatal("invalid location consumed card")
	}
	next.Locations[0].Kind = "school"
	final, err := Execute(next, 0, next.Version, "romance:confession:a")
	if err != nil || final.Players[0].Hearts["a"] != 5 || final.canReceiveRomance(0, Confession) || final.Players[0].NonUsableReputation != 1000 {
		t.Fatal("confession failed", err)
	}
	if result := final.View(1).EncounterResult; result == nil || result.Amount != 600 || result.Player != 0 {
		t.Fatal("missing public confession result")
	}
	if !final.View(0).Heroines[0].MiniActive || !final.View(0).Heroines[0].MajorActive {
		t.Fatal("rewards not unlocked")
	}
	data, _ := json.Marshal(final)
	var restored State
	if err := json.Unmarshal(data, &restored); err != nil || restored.partner("a") != 0 || restored.Players[1].Hearts["a"] != 3 {
		t.Fatal("relationships did not survive snapshot")
	}
}

func TestMovementEffectReputation(t *testing.T) {
	s := State{Players: []Player{{}, {}, {}, {}}, Locations: []Space{{ID: "gate"}, {ID: "other"}}}
	if err := s.apply(0, []Effect{{Type: "move", Amount: 1}, {Type: "move", Amount: -1}, {Type: "move", Amount: 0}}); err != nil {
		t.Fatal(err)
	}
	if s.Players[0].Reputation != 240 {
		t.Fatalf("got %d reputation, want 240", s.Players[0].Reputation)
	}
}

func TestHeroineCommitmentAllowsOtherFriendships(t *testing.T) {
	h := &HeroineConfig{Name: "Other", Heart3Locations: []string{"school"}, Heart4Locations: []string{"school"}}
	c := Event{Category: "heroine", Heroine: "other", HeroineConfig: h}
	s := State{Players: []Player{{Hearts: map[string]int{"first": 4}}, {}, {}, {}}, Locations: []Space{{Kind: "school"}}, Catalog: map[string]Event{"other": c}, Inventory: []map[string]int{{DateInvitation: 1}}}
	for i := 0; i < 4; i++ {
		s.encounter(0, c)
	}
	if s.Players[0].Hearts["other"] != 3 || len(s.romanticActions(0)) != 0 {
		t.Fatal("commitment blocked friendship or allowed another romance")
	}
}

func testHeroineDeck(meet Event) map[string]Event {
	cards := map[string]Event{}
	for _, mode := range []string{"meet", "ordinary", "item", "special"} {
		c := Event{Heroine: meet.Heroine, Category: "heroine", HeroineMode: mode, Target: "self", Title: mode}
		if mode == "meet" {
			c.HeroineConfig = meet.HeroineConfig
		}
		if mode == "item" {
			c.Effects = []Effect{{Type: "inventory", Item: "pensil", Amount: 1}}
		} else {
			c.Choices = []Choice{{ID: "practice", Label: "Practice", Effects: []Effect{{Type: "strength", Amount: 2}}}, {ID: "item", Label: "Item", Effects: []Effect{{Type: "inventory", Item: "pensil", Amount: 1}}}}
		}
		cards[mode] = c
	}
	for _, item := range []string{DateInvitation, Confession} {
		cards[item] = Event{Title: item, Target: "self", Category: "heroine", HeroineMode: "romantic", RomanticCard: item}
	}
	return cards
}

func TestRomanticCardsEnterDrawPoolOnlyWhenEligible(t *testing.T) {
	cards := testHeroineDeck(Event{Heroine: "a", HeroineConfig: &HeroineConfig{Name: "A", Heart3Locations: []string{"school"}}})
	s, err := New(Rules{Board: []Space{{Kind: "school"}}, Cards: cards}, []string{"one", "two", "three", "four"}, 1)
	if err != nil {
		t.Fatal(err)
	}
	for heart := 0; heart <= 5; heart++ {
		s.Players[0].Hearts = map[string]int{"a": heart}
		seen := map[string]bool{}
		for range 200 {
			seen[s.drawHeroine([]string{"meet"})] = true
		}
		if seen[DateInvitation] != (heart == 3) || seen[Confession] != (heart == 4) {
			t.Fatal(heart, seen)
		}
		if heart == 2 && (len(seen) != 1 || !seen["meet"] || s.heroineWeight(0, cards["meet"]) != 11) {
			t.Fatal("missing compatible bonus", seen)
		}
	}
}

func TestAdditionalRomanceRequirements(t *testing.T) {
	h := &HeroineConfig{Name: "Yaz", Intelligence: 15, Heart4Item: "pensil", Heart4ItemCount: 2, Heart5Intelligence: 20, Heart3Locations: []string{"school"}, Heart4Locations: []string{"school"}, Heart5Locations: []string{"school"}}
	card := Event{Title: "Meet Yaz", Category: "heroine", Heroine: "yaz", Target: "self", HeroineConfig: h}
	s, err := New(Rules{Board: []Space{{Kind: "school"}}, Cards: testHeroineDeck(card)}, []string{"one", "two", "three", "four"}, 1)
	if err != nil {
		t.Fatal(err)
	}
	s.encounter(0, card)
	s.encounter(0, card)
	if s.Players[0].Hearts["yaz"] != 1 {
		t.Fatal("Heart 2 allowed without 15 intelligence")
	}
	s.Players[0].Intelligent = 15
	s.encounter(0, card)
	s.encounter(0, card)
	s.Phase = "end"
	s.Inventory = []map[string]int{{DateInvitation: 1, "pensil": 1}}
	if _, err = Execute(s, 0, s.Version, "romance:date-invitation:yaz"); err == nil {
		t.Fatal("date allowed with only one item")
	}
	s.Inventory[0]["pensil"] = 2
	checkActivation := func(state State, item string) {
		t.Helper()
		command := "romance:" + item + ":yaz"
		if state.View(0).Inventory[item] != 1 || state.View(1).Inventory[item] != 0 || state.View(1).PublicPassives[0][item] != 0 {
			t.Fatal("romantic card must be private")
		}
		state.Phase = "roll"
		if _, err := Execute(state, 0, state.Version, command); err == nil {
			t.Fatal("romance allowed before roll")
		}
		for _, phase := range []string{"location", "end"} {
			state.Phase = phase
			for _, used := range []bool{false, true} {
				state.UsedActionCard = used
				next, err := Execute(state, 0, state.Version, command)
				if err != nil || next.Phase != phase || next.UsedActionCard != used || next.hasItem(0, item) {
					t.Fatalf("%s in %s with basic action used=%t: %v", item, phase, used, err)
				}
			}
		}
	}
	checkActivation(s, DateInvitation)
	s, err = Execute(s, 0, s.Version, "romance:date-invitation:yaz")
	if err != nil {
		t.Fatal(err)
	}
	if s.Inventory[0]["pensil"] != 0 {
		t.Fatal("date did not consume two items")
	}
	s.Inventory[0][Confession] = 1
	s.Inventory[0]["pensil"] = 3
	if _, err = Execute(s, 0, s.Version, "romance:confession:yaz"); err == nil || !s.hasItem(0, Confession) {
		t.Fatal("confession allowed without 20 intelligence or consumed card")
	}
	s.Players[0].Intelligent = 20
	s.Inventory[0]["pensil"] = 2
	if _, err = Execute(s, 0, s.Version, "romance:confession:yaz"); err == nil {
		t.Fatal("accepted two items")
	}
	s.Inventory[0]["pensil"] = 3
	checkActivation(s, Confession)
	if s, err = Execute(s, 0, s.Version, "romance:confession:yaz"); err != nil || s.hasItem(0, "pensil") {
		t.Fatal("confession must consume three items", err)
	}
}

func TestHeroineClassAndHouseWeights(t *testing.T) {
	card := Event{DrawWeight: 2, HeroineConfig: &HeroineConfig{ClassModifiers: map[string]int{"budi": 1}, HouseModifiers: map[string]int{"pahlawan": 1}}}
	s := State{Players: []Player{{}, {}, {}, {}}, Locations: []Space{{}}}
	for _, tc := range []struct {
		class, house string
		want         int
	}{
		{"", "", 2}, {"budi", "", 3}, {"", "pahlawan", 3}, {"budi", "pahlawan", 4},
	} {
		s.Players[0].Class, s.Players[0].House = tc.class, tc.house
		if got := s.heroineWeight(0, card); got != tc.want {
			t.Errorf("class %q house %q: weight %d, want %d", tc.class, tc.house, got, tc.want)
		}
	}
}

func TestHeroineLocationMatchesKindOrID(t *testing.T) {
	locations := []string{"academic", "dobi"}
	h := HeroineConfig{Heart3Locations: locations, Heart4Locations: locations, Heart5Locations: locations}
	s := State{Locations: []Space{{ID: "library", Kind: "academic"}, {ID: "dobi", Kind: "neutral"}, {ID: "other", Kind: "neutral"}}, Players: []Player{{Hearts: map[string]int{"heroine": 2}}}}
	for stage := 3; stage <= 5; stage++ {
		s.Players[0].Hearts["heroine"] = stage - 1
		for pos, wantAllowed := range []bool{true, true, false} {
			s.Players[0].Position = pos
			if got := s.reason(0, "heroine", h, stage); (got == "") != wantAllowed {
				t.Errorf("stage %d position %d: reason = %q", stage, pos, got)
			}
		}
	}
}

func TestMeetConsolationSurvivesReconnect(t *testing.T) {
	cards := testHeroineDeck(Event{Heroine: "a", HeroineConfig: &HeroineConfig{Name: "A", Strength: 12, Heart3Locations: []string{"sports"}}})
	s, err := New(Rules{Board: []Space{{Kind: "sports"}}, Cards: cards}, []string{"A", "B", "C", "D"}, 1)
	if err != nil {
		t.Fatal(err)
	}
	s.Phase = "end"
	if err := s.resolveDrawn("meet", true); err != nil || s.Pending != nil || s.Players[0].Hearts["a"] != 1 {
		t.Fatal("first meeting should advance automatically", err)
	}
	if result := s.View(1).EncounterResult; result == nil || result.Heroine != "a" || result.Amount != 100 || result.Player != 0 {
		t.Fatal("missing public Meet award", result)
	}
	if err := s.resolveDrawn("meet", true); err != nil || s.Pending == nil {
		t.Fatal("missing consolation choice", err)
	}
	raw, err := json.Marshal(s)
	if err != nil {
		t.Fatal(err)
	}
	var restored State
	if err = json.Unmarshal(raw, &restored); err != nil {
		t.Fatal(err)
	}
	if restored.View(0).PromptDescription == "" || restored.View(0).PromptHeroineMode != "meet" {
		t.Fatal("missing blocked reason")
	}
	next, err := Execute(restored, 0, restored.Version, "choose:practice")
	if err != nil {
		t.Fatal(err)
	}
	if next.Players[0].Strength != 12 || next.Players[0].Hearts["a"] != 1 || next.Players[0].NonUsableReputation != 100 {
		t.Fatal("consolation advanced friendship")
	}
	if result := next.View(0).EncounterResult; result == nil || result.Amount != 0 || result.Reward != restored.View(0).Actions[0].Label {
		t.Fatal("wrong consolation result", result)
	}
	for _, id := range []string{"ordinary", "special", "item"} {
		trial := next
		if err := trial.resolveDrawn(id, true); err != nil || trial.Players[0].Hearts["a"] != 1 {
			t.Fatal(id, err)
		}
	}
	if err := next.resolveDrawn("meet", true); err != nil || next.Players[0].Hearts["a"] != 2 || next.Pending != nil {
		t.Fatal("qualified meeting failed", err)
	}
	if err := next.land(); err != nil || next.Players[0].Hearts["a"] != 3 || next.DrawCounts["heroine"] != 1 || next.DrawCounts["action"] != 0 {
		t.Fatal("guaranteed meeting failed", err)
	}
}

func TestEncounterDistributionAndCatalog(t *testing.T) {
	for _, tc := range []struct {
		heart    int
		eligible bool
		want     [5]int
	}{
		{0, false, [5]int{70, 10, 10, 10, 0}}, {2, false, [5]int{70, 10, 10, 10, 0}},
		{3, true, [5]int{10, 6, 6, 6, 42}}, {4, false, [5]int{10, 6, 6, 6, 0}}, {5, false, [5]int{25, 25, 25, 25, 0}},
	} {
		if got := encounterWeights(tc.heart, tc.eligible); got != tc.want {
			t.Errorf("Heart %d weights %v", tc.heart, got)
		}
	}
	for _, bad := range []string{"missing", "duplicate", "extra item", "wrong romantic category", "misplaced config"} {
		cards := testHeroineDeck(Event{Heroine: "a", HeroineConfig: &HeroineConfig{Name: "A"}})
		switch bad {
		case "missing":
			delete(cards, "ordinary")
		case "duplicate":
			cards["other"] = cards["special"]
		case "extra item":
			cards["item"].Effects[0].Amount = 2
		case "wrong romantic category":
			c := cards[Confession]
			c.Category = "action"
			cards[Confession] = c
		case "misplaced config":
			c := cards["item"]
			c.HeroineConfig = cards["meet"].HeroineConfig
			cards["item"] = c
		}
		if validateHeroineCatalog(cards, false) == nil {
			t.Errorf("accepted %s", bad)
		}
	}
}

func TestSelectedHeroineGatesSharedInvitation(t *testing.T) {
	cards := testHeroineDeck(Event{Heroine: "a", HeroineConfig: &HeroineConfig{Name: "A"}})
	s := State{Players: []Player{{Hearts: map[string]int{"a": 3, "b": 3}}, {Hearts: map[string]int{"a": 4}}}, Catalog: cards, Inventory: []map[string]int{{}, {}}}
	if s.romanceEligibleFor(0, "a", DateInvitation) || !s.romanceEligibleFor(0, "b", DateInvitation) {
		t.Fatal("invitation eligibility must follow selected heroine")
	}
	for range 50 {
		if s.drawEncounter("meet", cards["meet"]) == DateInvitation {
			t.Fatal("committed heroine granted invitation")
		}
	}
	s.Inventory[0][DateInvitation] = 1
	if s.romanceEligibleFor(0, "b", DateInvitation) {
		t.Fatal("duplicate invitation")
	}
}

func TestHeroineDrawWeights(t *testing.T) {
	cards := map[string]Event{}
	for i, id := range []string{"light", "heavy"} {
		for role, card := range testHeroineDeck(Event{Heroine: id, HeroineConfig: &HeroineConfig{Name: id}}) {
			if card.HeroineMode == "romantic" {
				cards[role] = card
				continue
			}
			if role == "meet" {
				card.DrawWeight = 1 + 2*i
			}
			cards[id+role] = card
		}
	}
	s := State{Catalog: cards, Players: []Player{{}}, Locations: []Space{{}}, Seed: 1}
	heavy := 0
	for range 1000 {
		if cards[s.drawHeroine([]string{"lightmeet", "heavymeet"})].Heroine == "heavy" {
			heavy++
		}
	}
	if heavy < 650 || heavy > 850 {
		t.Fatal(heavy)
	}
}
