package engine

import (
	"fmt"
	"slices"
	"testing"
)

func TestGlobalCalendarCompletes(t *testing.T) {
	cards := map[string]Event{}
	for _, order := range []int{1, 4, 7, 10, 13, 15, 16, 19, 21, 24, 25} {
		id := fmt.Sprintf("scheduled-%d", order)
		if order == 25 {
			id = "global-habis-sekolah"
		}
		cards[id] = Event{Category: "global", Target: "all", Title: id, GlobalType: "scheduled", GlobalOrder: order}
	}
	for _, interval := range [][2]int{{2, 3}, {5, 6}, {8, 9}, {11, 12}, {14, 15}, {17, 20}, {22, 23}} {
		for i := interval[0]; i <= interval[1]; i++ {
			id := fmt.Sprintf("random-%d", i)
			cards[id] = Event{Category: "global", Target: "all", Title: id, GlobalType: "random", MinGlobalOrder: interval[0], MaxGlobalOrder: interval[1]}
		}
	}
	s, err := New(Rules{Board: []Space{{ID: "gate"}}, Cards: cards}, []string{"a", "b", "c", "d"}, 1)
	if err != nil {
		t.Fatal(err)
	}
	s.Round, s.Active = 25, 3
	s.endTurn()
	if s.Round != 26 || s.Phase == "finished" {
		t.Fatal("round limit ended calendar game")
	}
	s.GlobalEffects = []Effect{{Type: "attack-power", Amount: 5, ExpiresAtGlobal: 4}}
	for i := 0; i < 25; i++ {
		if err := s.land(); err != nil {
			t.Fatal(err)
		}
		if i == 2 && len(s.GlobalEffects) != 1 {
			t.Fatal("effect expired early")
		}
		if i == 3 && len(s.GlobalEffects) != 0 {
			t.Fatal("effect did not expire before event 4")
		}
	}
	if s.Phase != "finished" || len(s.GlobalHistory) != 25 {
		t.Fatalf("phase %s history %d", s.Phase, len(s.GlobalHistory))
	}
	seen := map[string]bool{}
	for _, id := range s.GlobalHistory {
		if seen[id] {
			t.Fatalf("repeated %s", id)
		}
		seen[id] = true
	}
	delete(cards, "random-19")
	delete(cards, "random-18")
	if err := validateGlobalCalendar(cards, true); err == nil {
		t.Fatal("accepted incomplete interval")
	}
}

func TestGlobalGroupTargets(t *testing.T) {
	s := State{Players: []Player{
		{House: "a", Class: "x", Strength: 10, Intelligent: 14},
		{House: "a", Class: "x", Strength: 20, Intelligent: 16},
		{House: "b", Class: "y", Strength: 16, Intelligent: 14},
		{House: "b", Class: "y", Strength: 18, Intelligent: 10},
	}}
	s.PlayerChoices = []PlayerChoice{{Category: "house", ID: "b", Name: "Blue House"}}
	if got := s.globalGroupTargets("strongest-house"); len(got) != 2 || got[0] != 2 || got[1] != 3 {
		t.Fatalf("strongest house %v", got)
	}
	if got := s.globalGroupTargets("smartest-class"); len(got) != 2 || got[0] != 0 || got[1] != 1 {
		t.Fatalf("smartest class %v", got)
	}
	if got := s.globalGroupName("house", "b"); got != "Blue House" {
		t.Fatalf("group name %q", got)
	}
}

func TestGlobalTemporaryRules(t *testing.T) {
	s := State{
		Players: []Player{{}, {}}, Owners: []int{1}, ClaimValues: []int{0},
		Locations: []Space{{ID: "library", Kind: "academic", Price: 100}},
		GlobalEffects: []Effect{
			{Type: "visit-payment-multiplier", Amount: 2, ExpiresAtGlobal: 21},
			{Type: "conquest-discount", Amount: 30, ExpiresAtGlobal: 21},
			{Type: "takeover-protection", ExpiresAtGlobal: 16},
		},
	}
	if got := s.visitCost(0); got != 20 {
		t.Fatalf("visit cost %d", got)
	}
	if got := s.conquestCost(0, 0); got != 70 {
		t.Fatalf("conquest cost %d", got)
	}
	if !s.locationProtected(0) {
		t.Fatal("location is unprotected")
	}
}

func TestGlobalDiscountStacksWithRozeAndKabel(t *testing.T) {
	s := State{
		Players:   []Player{{Name: "A", Reputation: 1000, Hearts: map[string]int{"roze": 3}}, {Name: "B"}},
		Locations: []Space{{ID: "classroom", Kind: "academic", Price: 1000}},
		Owners:    []int{-1}, ClaimValues: []int{0},
		Inventory:     []map[string]int{{"action-kabel-kuat": 1}},
		GlobalEffects: []Effect{{Type: "conquest-discount", Amount: 30, ExpiresAtGlobal: 21}},
		Phase:         "location", DrawCounts: map[string]int{},
	}
	next, err := Execute(s, 0, 0, "basic:kabel-kuat")
	if err != nil {
		t.Fatal(err)
	}
	if next.ClaimValues[0] != 368 || next.Players[0].Reputation != 632 {
		t.Fatalf("wrong price or claim value: %+v", next)
	}
}

func TestGlobalTransfersAreSimultaneousAndPrivate(t *testing.T) {
	s := State{
		Players:   []Player{{Name: "a"}, {Name: "b"}, {Name: "c"}, {Name: "d"}},
		Inventory: []map[string]int{{"action-energy-drink": 1}, {"action-nota-bocor": 1}, nil, nil},
		Catalog: map[string]Event{
			"action-energy-drink": {Title: "Energy Drink", Category: "action", ActionMode: "usable"},
			"action-nota-bocor":   {Title: "Nota Bocor", Category: "action", ActionMode: "usable"},
			"global-test":         {Title: "Transfer", Category: "global", GlobalType: "scheduled"},
		},
		GlobalPrivateResults: make([]string, 4),
	}
	if err := s.resolveGlobalBoard([]Effect{{Type: "global-transfer-clockwise"}}); err != nil {
		t.Fatal(err)
	}
	if s.Inventory[1]["action-energy-drink"] != 1 || s.Inventory[2]["action-nota-bocor"] != 1 || len(s.Inventory[0]) != 0 {
		t.Fatalf("incorrect transfers: %v", s.Inventory)
	}
	if s.View(3).PrivateGlobalResult != "" || s.View(1).PrivateGlobalResult == "" {
		t.Fatal("private results were not limited to recipient")
	}
	s.recordGlobalResult("global-test", 0)
	s.GlobalPrivateResults = make([]string, 4)
	routes := s.View(3).GlobalEvents[0].Transfers
	if len(routes) != 2 || routes[0] != (CardPass{From: 0, To: 1}) || routes[1] != (CardPass{From: 1, To: 2}) {
		t.Fatal("missing public transfer routes")
	}
	routes[0].To = 3
	if s.View(0).GlobalEvents[0].Transfers[0].To != 1 {
		t.Fatal("transfer routes shared with a viewer")
	}
	if s.View(3).GlobalEvents[0].PrivateDetail != "" || s.View(1).GlobalEvents[0].PrivateDetail == "" {
		t.Fatal("private history was not limited to recipient")
	}
}

func TestMidtermBookReward(t *testing.T) {
	s := State{Players: []Player{{Intelligent: 14}, {Intelligent: 15}, {Intelligent: 18}}}
	for i := range s.Players {
		if err := s.apply(i, []Effect{{Type: "global-exam-mid"}}); err != nil {
			t.Fatal(err)
		}
	}
	if s.Inventory[0]["buku-nota"] != 1 || s.Players[1].Reputation != 100 || s.Players[2].Reputation != 200 || s.Inventory[2]["action-nota-bocor"] != 1 {
		t.Fatal(s.Inventory, s.Players)
	}
}

func TestGlobalRelationshipHistory(t *testing.T) {
	s := State{
		Players:   []Player{{Name: "A"}, {Name: "B", Hearts: map[string]int{"yaz": 2}}},
		Locations: []Space{{Kind: "academic"}},
		Catalog: map[string]Event{
			"meet":        {Category: "heroine", Heroine: "yaz", HeroineConfig: &HeroineConfig{Name: "Yaz", Heart3Locations: []string{"academic"}, Heart4Item: "pensil"}},
			"global-test": {Category: "global", GlobalType: "scheduled"},
		},
	}
	for _, kind := range []string{"global-friendship", "global-relationship-items", "global-farewell"} {
		start := len(s.Log)
		if kind == "global-farewell" {
			if err := s.apply(0, []Effect{{Type: kind}}); err != nil {
				t.Fatal(err)
			}
		}
		if err := s.apply(1, []Effect{{Type: kind}}); err != nil {
			t.Fatal(err)
		}
		s.recordGlobalResult("global-test", start)
	}
	s.Players[1].Hearts["yaz"] = 4
	history := s.View(0).GlobalEvents
	want := [][]GlobalReaction{
		{{Player: 1, Heroine: "yaz", Kind: "friendship", Hearts: 3}},
		{{Player: 1, Heroine: "yaz", Kind: "item", Hearts: 3, Item: "pensil"}},
		{{Player: 0, Heroine: "yaz", Kind: "farewell"}, {Player: 1, Heroine: "yaz", Kind: "farewell", Hearts: 3, Amount: 50}},
	}
	if len(history) != len(want) {
		t.Fatal("missing event history")
	}
	for i, event := range history {
		if !slices.Equal(event.Reactions, want[i]) {
			t.Fatalf("event %d: %v", i, event.Reactions)
		}
		event.Reactions[0].Hearts = 5
		if !slices.Equal(s.View(1).GlobalEvents[i].Reactions, want[i]) {
			t.Fatal("viewer changed shared history")
		}
	}
}
