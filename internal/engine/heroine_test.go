package engine

import (
	"encoding/json"
	"testing"
)

func TestHeroineProgressionAndCompetition(t *testing.T) {
	h := &HeroineConfig{Name: "A", Strength: 11, Intelligence: 10, Heart3Locations: []string{"school"}, Heart4Locations: []string{"school"}, Heart5Locations: []string{"school"}}
	card := Event{Title: "Meet A", Category: "heroine", Heroine: "a", Target: "self", HeroineConfig: h}
	date := Event{Title: "Date Invitation", Category: "action", Target: "self", RomanticCard: DateInvitation}
	confession := Event{Title: "Confession", Category: "action", Target: "self", RomanticCard: Confession}
	s, err := New(Rules{Rounds: 4, Board: []Space{{Kind: "school"}}, Cards: map[string]Event{"a": card, "date": date, "confession": confession}}, []string{"A", "B", "C", "D"}, 1)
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
	if !s.cardEligible(0, date) || !s.cardEligible(1, date) {
		t.Fatal("friends should be eligible for date")
	}
	if err := s.addRomanticCard(0, date); err != nil {
		t.Fatal(err)
	}
	if s.cardEligible(0, date) || s.partner("a") != -1 {
		t.Fatal("drawing a card must not claim a heroine or permit duplicates")
	}
	if err := s.addRomanticCard(1, date); err != nil {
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
	if next.partner("a") != 0 || next.hasItem(0, DateInvitation) || !next.cardEligible(0, confession) || next.Players[0].NonUsableReputation != 400 {
		t.Fatal("date transition incorrect")
	}
	next.Active = 1
	if _, err := Execute(next, 1, next.Version, "romance:date-invitation:a"); err == nil || !next.hasItem(1, DateInvitation) {
		t.Fatal("competing claim consumed card")
	}
	next.Active = 0
	if err := next.addRomanticCard(0, confession); err != nil {
		t.Fatal(err)
	}
	next.Locations[0].Kind = "other"
	if _, err := Execute(next, 0, next.Version, "romance:confession:a"); err == nil || !next.hasItem(0, Confession) {
		t.Fatal("invalid location consumed card")
	}
	next.Locations[0].Kind = "school"
	final, err := Execute(next, 0, next.Version, "romance:confession:a")
	if err != nil || final.Players[0].Hearts["a"] != 5 || final.cardEligible(0, confession) || final.Players[0].NonUsableReputation != 1500 {
		t.Fatal("confession failed", err)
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

func TestRomanticCardsEnterDrawPoolOnlyWhenEligible(t *testing.T) {
	h := &HeroineConfig{Name: "A", Heart3Locations: []string{"school"}, Heart4Locations: []string{"school"}}
	encounter := Event{Title: "Meet", Category: "heroine", Heroine: "a", Target: "self", HeroineConfig: h}
	date := Event{Title: "Date", Category: "action", Target: "self", RomanticCard: DateInvitation}
	s, err := New(Rules{Rounds: 1, Board: []Space{{Kind: "school"}}, Cards: map[string]Event{"date": date}}, []string{"one", "two", "three", "four"}, 1)
	if err != nil {
		t.Fatal(err)
	}
	if err = s.land(); err != nil || s.hasItem(0, DateInvitation) {
		t.Fatal("ineligible card was drawn", err)
	}
	encounter.Requires.Reputation = 1
	s.Catalog["encounter"] = encounter
	s.Players[0].Hearts = map[string]int{"a": 3}
	if err = s.land(); err != nil || !s.hasItem(0, DateInvitation) || s.partner("a") != -1 {
		t.Fatal("eligible card not drawn", err)
	}
}

func TestAdditionalRomanceRequirements(t *testing.T) {
	h := &HeroineConfig{Name: "Yaz", Intelligence: 15, Heart4Item: "pensil", Heart4ItemCount: 3, Heart5Intelligence: 20, Heart3Locations: []string{"school"}, Heart4Locations: []string{"school"}, Heart5Locations: []string{"school"}}
	card := Event{Title: "Meet Yaz", Category: "heroine", Heroine: "yaz", Target: "self", HeroineConfig: h}
	s, err := New(Rules{Rounds: 1, Board: []Space{{Kind: "school"}}, Cards: map[string]Event{"yaz": card}}, []string{"one", "two", "three", "four"}, 1)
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
	s.Inventory = []map[string]int{{DateInvitation: 1, "pensil": 2}}
	if _, err = Execute(s, 0, s.Version, "romance:date-invitation:yaz"); err == nil {
		t.Fatal("date allowed with only two items")
	}
	s.Inventory[0]["pensil"] = 3
	s, err = Execute(s, 0, s.Version, "romance:date-invitation:yaz")
	if err != nil {
		t.Fatal(err)
	}
	if s.Inventory[0]["pensil"] != 0 {
		t.Fatal("date did not consume three items")
	}
	s.Inventory[0][Confession] = 1
	if _, err = Execute(s, 0, s.Version, "romance:confession:yaz"); err == nil || !s.hasItem(0, Confession) {
		t.Fatal("confession allowed without 20 intelligence or consumed card")
	}
	s.Players[0].Intelligent = 20
	if _, err = Execute(s, 0, s.Version, "romance:confession:yaz"); err != nil {
		t.Fatal(err)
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
