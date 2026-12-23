package engine

import "testing"

func TestPendingRevealCategoryPrivacy(t *testing.T) {
	s := State{Players: []Player{{Name: "A"}, {Name: "B"}}, Active: 0, Phase: "card-reveal", PendingReveal: "action-test", Catalog: map[string]Event{"action-test": {Category: "action", Title: "Test"}}}
	if got := s.View(0); got.PromptCategory != "action" || got.PromptCardID != "action-test" {
		t.Fatalf("active category = %q, key = %q", got.PromptCategory, got.PromptCardID)
	}
	if got := s.View(1); got.PromptCategory != "" || got.PromptCardID != "" {
		t.Fatalf("observer saw category %q, key %q", got.PromptCategory, got.PromptCardID)
	}
	s.Catalog["reveal-test"] = Event{Category: "heroine", Title: "Reveal", Heroine: "yaz"}
	s.PendingReveal = "reveal-test"
	if got := s.View(0).PromptHeroine; got != "yaz" {
		t.Fatalf("active reveal heroine = %q", got)
	}
	if got := s.View(1).PromptHeroine; got != "" {
		t.Fatalf("observer saw reveal heroine %q", got)
	}
	s.PendingReveal = ""
	s.Catalog["heroine-test"] = Event{Category: "heroine", Title: "Meet", Heroine: "alyaa"}
	s.Pending = &Decision{Card: "heroine-test"}
	if got := s.View(0).PromptHeroine; got != "alyaa" {
		t.Fatalf("pending heroine = %q", got)
	}
	if got := s.View(1).PromptHeroine; got != "alyaa" {
		t.Fatalf("observer pending heroine = %q", got)
	}
	if got := s.View(0).PromptCategory; got != "heroine" {
		t.Fatalf("pending choice category = %q", got)
	}
}

func TestBasicConsumablesAndFightPreview(t *testing.T) {
	s := State{
		Players:   []Player{{Name: "attacker", Reputation: 100, Strength: 10, Intelligent: 10}, {Name: "owner", Strength: 10, Intelligent: 10}},
		Locations: []Space{{ID: "yard", Name: "Yard", Kind: "neutral", Price: 100}},
		Owners:    []int{1}, ClaimValues: []int{100}, Inventory: []map[string]int{{"action-senior-backup": 2}, {"action-geng-dorm": 2}},
		Phase: "location", DrawCounts: map[string]int{},
	}
	before := s.fightPreview(0, 0, 1)
	if before.DefenderPower != 28 || before.Chance != 29 {
		t.Fatalf("unexpected preview: %+v", before)
	}
	next, err := Execute(s, 0, 0, "basic:senior-backup")
	if err != nil {
		t.Fatal(err)
	}
	if next.Inventory[0]["action-senior-backup"] != 1 || next.Inventory[1]["action-geng-dorm"] != 1 || !next.UsedActionCard {
		t.Fatalf("incorrect consumption: %+v", next.Inventory)
	}
	if s.Inventory[0]["action-senior-backup"] != 2 || s.Inventory[1]["action-geng-dorm"] != 2 {
		t.Fatal("mutated original inventory")
	}
}

func TestPercentReputationAndStats(t *testing.T) {
	for _, tc := range []struct{ balance, percent, want int }{{1001, 20, 1201}, {5000, 20, 5500}, {-10, -20, -10}, {1001, -20, 801}} {
		s := State{Players: []Player{{Reputation: tc.balance, Strength: 10, Intelligent: 10}}}
		if err := s.apply(0, []Effect{{Type: "reputation-percent", Amount: tc.percent, Cap: 500}, {Type: "strength", Amount: 2}, {Type: "intelligence", Amount: 1}}); err != nil {
			t.Fatal(err)
		}
		p := s.Players[0]
		if p.Reputation != tc.want || p.Strength != 12 || p.Intelligent != 11 {
			t.Fatalf("unexpected player %+v", p)
		}
	}
}

func TestBasicDiscountAndTurnAllowance(t *testing.T) {
	s := State{Players: []Player{{Name: "A", Reputation: 80, Strength: 10, Intelligent: 10}, {Name: "B"}}, Locations: []Space{{ID: "yard", Name: "Yard", Kind: "neutral", Price: 100}}, Owners: []int{-1}, ClaimValues: []int{0}, Inventory: []map[string]int{{"action-kabel-kuat": 2}}, Phase: "location", DrawCounts: map[string]int{}}
	offer := s.View(0)
	if offer.ConquestReason == "" || offer.ConquestCosts["conquer"] != 100 || offer.ConquestCosts["basic:kabel-kuat"] != 75 {
		t.Fatal("expected unaffordable regular price alongside the available card discount")
	}
	if observer := s.View(1); observer.ConquestReason != "" || len(observer.ConquestCosts) != 0 {
		t.Fatal("private offer visible to observer")
	}
	next, err := Execute(s, 0, 0, "basic:kabel-kuat")
	if err != nil {
		t.Fatal(err)
	}
	if next.Players[0].Reputation != 5 || next.ClaimValues[0] != 75 || next.Owners[0] != 0 || next.Inventory[0]["action-kabel-kuat"] != 1 {
		t.Fatalf("incorrect discounted conquest: %+v", next)
	}
	if _, err := Execute(next, 0, next.Version, "basic:kabel-kuat"); err == nil {
		t.Fatal("accepted second use")
	}
}

func TestPassiveCardAcquisitionAndCancellation(t *testing.T) {
	s := State{Players: []Player{{Name: "A", Reputation: 100}}, Locations: []Space{{ID: "yard", Name: "Yard"}}, Owners: []int{-1}, Inventory: []map[string]int{{"action-kad-kebal": 2}}, Catalog: map[string]Event{"action-kantoi-tidur": {Category: "action", Title: "Kantoi Tidur", Target: "self", Effects: []Effect{{Type: "reputation", Amount: -30}}}}, DrawCounts: map[string]int{}}
	if err := s.land(); err != nil {
		t.Fatal(err)
	}
	if s.Players[0].Reputation != 100 || s.Inventory[0]["action-kad-kebal"] != 1 {
		t.Fatal("passive did not cancel one card")
	}
}

func TestBasicViewPrivacyAndProtection(t *testing.T) {
	s := State{Players: []Player{{Name: "A"}, {Name: "B"}}, Locations: []Space{{ID: "yard", Name: "Yard", Kind: "neutral", Price: 100}}, Owners: []int{1}, ClaimValues: []int{0}, ProtectedLocations: []int{1}, Inventory: []map[string]int{{"action-senior-backup": 2}, {"action-geng-dorm": 3}}, Catalog: map[string]Event{
		"action-senior-backup": {Title: "Senior Backup", ActionMode: "usable"}, "action-geng-dorm": {Title: "Geng Dorm", ActionMode: "passive"},
	}, Phase: "location", DrawCounts: map[string]int{}}
	v := s.View(0)
	if v.PublicPassives[1]["Geng Dorm"] != 3 || v.UsableCardCounts[0] != 2 || v.InventoryNames["action-senior-backup"] != "Senior Backup" {
		t.Fatalf("bad view: %+v", v)
	}
	if v.InventoryModes["action-senior-backup"] != "usable" || len(v.InventoryModes) != 1 {
		t.Fatal("expected only the owner's card modes")
	}
	if _, ok := v.InventoryNames["action-geng-dorm"]; ok {
		t.Fatal("leaked opponent inventory names")
	}
	for _, action := range v.Actions {
		if action.ID == "fight" || action.ID == "basic:senior-backup" {
			t.Fatal("fight available on protected property")
		}
	}
}

func TestReservationViewIsPrivate(t *testing.T) {
	s := State{Players: []Player{{Name: "A"}, {Name: "B"}}, Phase: "roll", Locations: []Space{{ID: "gate"}}, Owners: []int{-1}, Inventory: []map[string]int{{"action-peluang-kedua": 1}, {}}, Catalog: map[string]Event{
		"action-peluang-kedua": {Title: "Peluang Kedua", ActionMode: "usable"},
	}}
	next, err := Execute(s, 0, 0, "basic:peluang-kedua")
	if err != nil {
		t.Fatal(err)
	}
	owner, other := next.View(0), next.View(1)
	if owner.ReservedAction != "Peluang Kedua" || !owner.ActionCardUsed || other.ReservedAction != "" || other.ActionCardUsed || other.UsableCardCounts[0] != 1 {
		t.Fatal("reservation must be visible only to its owner and keep the held copy")
	}
}

func TestHostileCardBlockedConsumesBoth(t *testing.T) {
	s := State{Players: []Player{{Name: "A"}, {Name: "B", Position: 1}}, Locations: []Space{{ID: "first"}, {ID: "second"}}, Owners: []int{-1, -1}, Inventory: []map[string]int{{"action-tukar-dorm": 2}, {"action-nama-baik": 2}}, Catalog: map[string]Event{"action-tukar-dorm": {Title: "Tukar Dorm"}}, Phase: "roll", DrawCounts: map[string]int{}}
	next, err := Execute(s, 0, 0, "basic:tukar-dorm:1")
	if err != nil {
		t.Fatal(err)
	}
	result := next.View(0).TargetResult
	if result == nil || result.Blocker != "Nama Baik" || result.Source != 0 || result.Target != 1 || result.Effect != "" {
		t.Fatal("missing interception")
	}
	result.Blocker = ""
	if next.View(1).TargetResult.Blocker != "Nama Baik" {
		t.Fatal("target result shared with a viewer")
	}
	if next.Players[0].Position != 0 || next.Players[1].Position != 1 || next.Inventory[0]["action-tukar-dorm"] != 1 || next.Inventory[1]["action-nama-baik"] != 1 || !next.UsedActionCard {
		t.Fatalf("unexpected blocked outcome: %+v", next)
	}
}

func TestFightLossCanBeReducedOnlyOnce(t *testing.T) {
	s := State{Players: []Player{{Name: "attacker", Reputation: 100, Strength: 1, Intelligent: 1}, {Name: "owner", Strength: 50, Intelligent: 50}}, Locations: []Space{{ID: "yard", Name: "Yard", Kind: "neutral", Price: 100}}, Owners: []int{1}, ClaimValues: []int{100}, Inventory: []map[string]int{{"action-bendera-putih": 2}, {}}, Phase: "location", DrawCounts: map[string]int{}}
	var pending State
	for seed := uint32(0); seed < 100; seed++ {
		s.Seed = seed
		next, err := Execute(s, 0, 0, "fight")
		if err != nil {
			t.Fatal(err)
		}
		if next.Phase == "fight-loss" {
			pending = next
			break
		}
	}
	if pending.PendingFight == nil || pending.Players[0].Reputation != 100 || pending.Players[1].Reputation != 0 {
		t.Fatal("loss settled before decision")
	}
	if pending.View(0).PendingFight == nil || pending.View(0).ReducedLoss != 10 || pending.View(1).PendingFight != nil || pending.View(1).FightResult != nil {
		t.Fatal("pending choices must stay private and unsettled")
	}
	next, err := Execute(pending, 0, pending.Version, "fight:reduce-loss")
	if err != nil {
		t.Fatal(err)
	}
	if cue := next.View(1).FightResult; cue == nil || cue.Payment != 10 || cue.ReducedFrom != 20 || cue.Roll != pending.PendingFight.Roll {
		t.Fatalf("unexpected reduced loss: %+v", cue)
	}
	if next.Players[0].Reputation != 90 || next.Players[1].Reputation != 10 || next.Inventory[0]["action-bendera-putih"] != 1 || next.PendingFight != nil {
		t.Fatalf("bad settlement %+v", next)
	}
}

func TestSecondChanceKeepsOrConsumesOnlyOne(t *testing.T) {
	s := State{Players: []Player{{Name: "A"}}, Locations: []Space{{ID: "x", Kind: "special"}}, Owners: []int{-1}, Inventory: []map[string]int{{"action-second-chance": 2}}, Phase: "roll", DrawCounts: map[string]int{}}
	pending, err := Execute(s, 0, 0, "roll")
	if err != nil || pending.Phase != "first-throw" {
		t.Fatalf("missing decision %v %+v", err, pending)
	}
	kept, err := Execute(pending, 0, pending.Version, "roll:keep")
	if err != nil || kept.Inventory[0]["action-second-chance"] != 2 || kept.UsedActionCard {
		t.Fatalf("keep consumed card %v", err)
	}
	rerolled, err := Execute(pending, 0, pending.Version, "roll:reroll")
	if err != nil || rerolled.Inventory[0]["action-second-chance"] != 1 || !rerolled.UsedActionCard {
		t.Fatalf("reroll failed %v", err)
	}
	if len(pending.Roll.Throws) != 1 {
		t.Fatal("mutated original throw history")
	}
}

func TestAppealCoversPartOfDebtWithoutProperty(t *testing.T) {
	s := State{Players: []Player{{Name: "A", Reputation: -120}}, Locations: []Space{{ID: "x"}}, Owners: []int{-1}, Inventory: []map[string]int{{"action-surat-rayuan": 1}}, Phase: "end", DrawCounts: map[string]int{}}
	s.reconcile(nil)
	if s.Phase != "reconcile" || s.PendingDebts[0] != 120 {
		t.Fatalf("missing opportunity: %+v", s)
	}
	next, err := Execute(s, 0, 0, "reconcile:appeal")
	if err != nil {
		t.Fatal(err)
	}
	if next.Phase != "end" || next.Players[0].Reputation != -20 || next.Inventory[0]["action-surat-rayuan"] != 0 {
		t.Fatalf("bad appeal: %+v", next)
	}
}

func TestReservedBonusDrawsResolveInSequence(t *testing.T) {
	s := State{Players: []Player{{Name: "A", Reputation: 100}}, Locations: []Space{{ID: "x"}}, Owners: []int{0}, ClaimValues: []int{0}, Inventory: []map[string]int{{"action-nasib-berganda": 1}}, Phase: "end", DrawCounts: map[string]int{}, UsedActionCard: true, ReservedAction: "nasib-berganda", Catalog: map[string]Event{
		"action-one": {Category: "action", Title: "One", Target: "self", Effects: []Effect{{Type: "reputation", Amount: 10}}},
		"action-two": {Category: "action", Title: "Two", Target: "self", Effects: []Effect{{Type: "reputation", Amount: 20}}},
	}}
	if err := s.land(); err != nil {
		t.Fatal(err)
	}
	if !s.BonusDraw || s.Inventory[0]["action-nasib-berganda"] != 0 {
		t.Fatal("bonus not reserved")
	}
	s.reconcile(nil)
	if err := s.advanceBonus(); err != nil {
		t.Fatal(err)
	}
	if s.BonusDraw || s.Players[0].Reputation < 120 || s.Players[0].Reputation > 140 || s.DrawCounts["action"] != 1 {
		t.Fatalf("incorrect bonus resolution %+v", s)
	}
}

func TestWalkieTalkieViewIsPrivateAndSnapshot(t *testing.T) {
	s := State{Players: []Player{{Name: "A"}, {Name: "B"}}, Locations: []Space{{ID: "x"}}, Owners: []int{-1}, Inventory: []map[string]int{{"action-walkie-talkie": 1}, {"action-senior-backup": 2, "pensil": 5}}, Phase: "roll", DrawCounts: map[string]int{}, Catalog: map[string]Event{"action-senior-backup": {Title: "Senior Backup", ActionMode: "usable"}, "action-walkie-talkie": {Title: "Walkie Talkie", ActionMode: "usable"}}}
	next, err := Execute(s, 0, 0, "basic:walkie-talkie:1")
	if err != nil {
		t.Fatal(err)
	}
	if next.Phase != "inspection" || next.View(0).InspectedCards["Senior Backup"] != 2 {
		t.Fatal("inspection missing")
	}
	if next.View(1).InspectedCards != nil || next.View(1).InspectedPlayer != "" || next.View(1).TargetResult != nil {
		t.Fatal("inspection leaked")
	}
	next.Inventory[1]["action-senior-backup"] = 3
	if next.View(0).InspectedCards["Senior Backup"] != 2 {
		t.Fatal("inspection was not a snapshot")
	}
}

func TestReservedChoiceOffersTwoDistinctCards(t *testing.T) {
	s := State{Players: []Player{{Name: "A", Reputation: 100}}, Locations: []Space{{ID: "x"}}, Owners: []int{0}, ClaimValues: []int{0}, Inventory: []map[string]int{{"action-peluang-kedua": 1}}, Phase: "end", DrawCounts: map[string]int{}, UsedActionCard: true, ReservedAction: "peluang-kedua", Catalog: map[string]Event{
		"action-one": {Category: "action", Title: "One", Target: "self", Effects: []Effect{{Type: "reputation", Amount: 10}}},
		"action-two": {Category: "action", Title: "Two", Target: "self", Effects: []Effect{{Type: "reputation", Amount: 20}}},
	}}
	if err := s.land(); err != nil {
		t.Fatal(err)
	}
	if s.Phase != "card-select" || len(s.PendingCardChoices) != 2 || s.PendingCardChoices[0] == s.PendingCardChoices[1] || s.Inventory[0]["action-peluang-kedua"] != 0 {
		t.Fatalf("invalid choices %+v", s)
	}
	next, err := Execute(s, 0, 0, "card:pick:"+s.PendingCardChoices[0])
	if err != nil {
		t.Fatal(err)
	}
	if next.Players[0].Reputation != 110 && next.Players[0].Reputation != 120 {
		t.Fatal("selected card did not resolve")
	}
}
