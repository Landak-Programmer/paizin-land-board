package engine_test

import (
	"encoding/json"
	"reflect"
	"testing"

	"paizin.land/board/internal/engine"
)

func TestReconciliationChoicesAndDebt(t *testing.T) {
	r := gameRules()
	r.Board[0].Price = 40
	r.Board[1].Price = 8
	r.Board[2].Price = 100
	s := start(t, r)
	s.Owners[0], s.Owners[1], s.Owners[2] = 0, 0, 1
	s.ClaimValues[0], s.ClaimValues[1], s.ClaimValues[2] = 20, 8, 100
	s.Players[0].Position = 2
	s.Players[0].NonUsableReputation = 100
	s.Phase = "location"
	old := s
	s = act(t, s, "pay")
	if s.Phase != "reconcile" || s.Players[0].Reputation != 0 || s.View(0).ReconciliationDebt != 5 || s.Players[1].Reputation != 15 || s.Players[0].NonUsableReputation != 100 || !reflect.DeepEqual(s.View(0).ClaimableReputation, []int{28, 100, 0, 0}) {
		t.Fatal(s)
	}
	if offers := s.View(0).SurrenderOffers; len(offers) != 2 || offers["surrender:0"].Claim != 20 || len(s.View(1).SurrenderOffers) != 0 {
		t.Fatal("expected actual claims only for the debtor")
	}
	if len(s.View(1).Actions) != 0 || old.Players[0].Reputation != 5 {
		t.Fatal("wrong decision maker or source mutated")
	}
	raw, err := json.Marshal(s)
	if err != nil {
		t.Fatal(err)
	}
	var restored engine.State
	if err := json.Unmarshal(raw, &restored); err != nil {
		t.Fatal(err)
	}
	s = act(t, restored, "surrender:0")
	if result := s.View(1).DebtResult; result == nil || result.Kind != "surrender" || result.Amount != 20 || result.Player != 0 || result.Position != 0 {
		t.Fatal("missing public surrender receipt", result)
	}
	if s.Phase != "end" || s.Players[0].Reputation != 15 || s.Owners[0] != -1 || s.Owners[1] != 0 || s.Players[0].NonUsableReputation != 100 {
		t.Fatal(s)
	}
}

func TestLossesReconcileOtherPlayersAndScoreNegative(t *testing.T) {
	r := gameRules()
	s := start(t, r)
	s.Catalog = map[string]engine.Event{"loss": {Category: "global", GlobalType: "scheduled", GlobalOrder: 1, Target: "all", Title: "Loss", Effects: []engine.Effect{{Type: "reputation", Amount: -100}}}}
	s.ClaimValues[0] = 5
	s.Owners[0] = 1
	s.Players[1].NonUsableReputation = 10
	s = act(t, s, "roll")
	if s.Phase != "reconcile" || s.Reconciliation.Player != 1 || len(s.View(0).Actions) != 0 || len(s.View(1).Actions) != 1 {
		t.Fatal(s)
	}
	var err error
	s, err = engine.Execute(s, 1, s.Version, "surrender:0")
	if err != nil {
		t.Fatal(err)
	}
	if s.Phase != "location" || s.Players[0].Reputation != -75 || s.Players[1].Reputation != -90 || s.Players[1].NonUsableReputation != 10 || s.Owners[0] != -1 {
		t.Fatal(s)
	}
	s = finish(t, s)
	if s.Phase != "finished" || !reflect.DeepEqual(s.Winners, []int{0}) {
		t.Fatal(s)
	}
}

func TestSurrenderUntilClaimableIsExhausted(t *testing.T) {
	r := gameRules()
	r.Board[0].Price = 8
	r.Board[1].Price = 20
	r.Board[2].Price = 500
	s := start(t, r)
	s.Owners[0], s.Owners[1], s.Owners[2] = 0, 0, 1
	s.ClaimValues[0], s.ClaimValues[1], s.ClaimValues[2] = 8, 20, 500
	s.Players[0].Position = 2
	s.Phase = "location"
	s = act(t, s, "pay")
	if s.Players[0].Reputation != 0 || s.View(0).ReconciliationDebt != 45 {
		t.Fatal(s)
	}
	s = act(t, s, "surrender:1")
	if s.Phase != "reconcile" || s.Players[0].Reputation != 0 || s.View(0).ReconciliationDebt != 25 {
		t.Fatal(s)
	}
	s = act(t, s, "surrender:0")
	if s.Phase != "end" || s.Players[0].Reputation != -17 || s.View(0).ClaimableReputation[0] != 0 {
		t.Fatal(s)
	}
}
