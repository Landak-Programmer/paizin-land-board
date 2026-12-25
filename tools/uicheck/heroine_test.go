//go:build uicheck

package uicheck

import (
	"encoding/json"
	"fmt"
	"net/http"
	"net/http/httptest"
	"os"
	"path/filepath"
	"strings"
	"testing"
	"time"

	"github.com/coder/websocket"
	"github.com/coder/websocket/wsjson"
	"paizin.land/board/internal/engine"
	"paizin.land/board/internal/store"
)

// TestHeroineArt drives a real exported client with simulated post-setup views.
// Never write these views to the fixture database or send game commands.
func TestHeroineArt(t *testing.T) {
	origin, tokens := fixture(t)
	dir, err := os.MkdirTemp("", "heroine-art-")
	check(t, err)
	t.Log("Review captures in", dir)
	type projection struct {
		engine.View
		Voters         []string
		VotesRequired  int
		DecisionMakers []int
	}
	setup := make(chan projection, 1)
	frames := make(chan []byte)
	defer close(frames)
	mux := http.NewServeMux()
	mux.Handle("/", origin.Config.Handler)
	mux.HandleFunc("/api/watch", func(w http.ResponseWriter, r *http.Request) {
		ctx := r.Context()
		client, err := websocket.Accept(w, r, nil)
		if err != nil {
			return
		}
		defer client.CloseNow()
		_, auth, err := client.Read(ctx)
		if err != nil {
			return
		}
		source, _, err := websocket.Dial(ctx, "wss"+strings.TrimPrefix(origin.URL, "https")+"/api/watch", &websocket.DialOptions{HTTPClient: origin.Client(), HTTPHeader: http.Header{"Cookie": r.Header.Values("Cookie")}})
		if err != nil {
			return
		}
		defer source.CloseNow()
		if source.Write(ctx, websocket.MessageText, auth) != nil {
			return
		}
		var v projection
		if wsjson.Read(ctx, source, &v) != nil || wsjson.Write(ctx, client, v) != nil {
			return
		}
		setup <- v
		for data := range frames {
			if client.Write(ctx, websocket.MessageText, data) != nil {
				return
			}
		}
	})
	ts := httptest.NewTLSServer(mux)
	defer ts.Close()
	b := launch(t, ts)
	b.openRoom(ts.URL, tokens[0], 0, dir)
	v := <-setup
	show := func(name string) {
		v.Version++
		data, err := json.Marshal(v)
		check(t, err)
		select {
		case frames <- data:
		case <-time.After(3 * time.Second):
			t.Fatal("fixture disconnected")
		}
		time.Sleep(1150 * time.Millisecond)
		b.capture(filepath.Join(dir, name+".png"))
	}
	v.Players[0].Ability = "one-and-only"
	v.Actions = nil
	for _, h := range v.Heroines {
		v.Actions = append(v.Actions, engine.Action{ID: "select:heroine:" + h.ID, Label: "Choose heroine: " + h.Config.Name})
	}
	show("focus")
	v.Phase = "activity"
	v.GlobalProgress = 5
	v.Round = 6
	v.NextScheduledOrder, v.NextScheduledGlobal = 7, "Hari Sukan Tahunan"
	v.DecisionMakers = []int{0}
	activity := engine.State{Phase: v.Phase, Round: v.Round, Players: v.Players, Locations: v.Locations, Owners: v.Owners, ClaimValues: make([]int, len(v.Locations))}
	offer := activity.View(0)
	v.Actions, v.Prompt, v.PromptDescription = offer.Actions, offer.Prompt, offer.PromptDescription
	show("free-time")
	v.GlobalProgress = 0
	v.NextScheduledOrder, v.NextScheduledGlobal = 1, "Perhimpunan Pertama"
	v.Phase = "choose"
	v.Round = 2 // Inspect the encounter without first-turn guidance.
	v.DecisionMakers = []int{0}
	v.Players[0].Ability = ""
	for _, h := range v.Heroines {
		h.Hearts[0] = 1
	}
	for _, card := range store.DefaultHeroineCards() {
		var event engine.Event
		check(t, json.Unmarshal([]byte(card.Definition), &event))
		if event.Heroine == "" || len(event.Choices) == 0 {
			continue
		}
		v.PromptCategory = "heroine"
		v.PromptCardID = card.ID
		v.PromptHeroine = event.Heroine
		v.PromptHeroineMode = event.HeroineMode
		v.Prompt = event.Title
		v.PromptDescription = event.Description
		if event.HeroineMode == "meet" {
			v.PromptDescription = "Stat requirements not met. Choose a reward."
		}
		v.Actions = nil
		for _, c := range event.Choices {
			v.Actions = append(v.Actions, engine.Action{ID: "choose:" + c.ID, Label: c.Label})
		}
		show(event.Heroine + "-" + event.HeroineMode)
		if event.Heroine == "yaz" && event.HeroineMode == "meet" {
			for _, size := range [][2]int{{540, 760}, {844, 390}, {1280, 800}, {360, 640}} {
				b.size(size[0], size[1])
				time.Sleep(550 * time.Millisecond)
				b.capture(filepath.Join(dir, fmt.Sprintf("meet-%dx%d.png", size[0], size[1])))
			}
			// Open the portrait without submitting a reward to the setup room.
			b.click(78, 310)
			time.Sleep(550 * time.Millisecond)
			b.capture(filepath.Join(dir, "heroine-profile.png"))
			for _, size := range [][2]int{{540, 760}, {844, 390}, {1280, 800}} {
				b.size(size[0], size[1])
				time.Sleep(650 * time.Millisecond)
				b.capture(filepath.Join(dir, fmt.Sprintf("heroine-profile-%dx%d.png", size[0], size[1])))
			}
			b.size(360, 640)
			time.Sleep(500 * time.Millisecond)
			b.click(54, 178)
			time.Sleep(450 * time.Millisecond)
			b.capture(filepath.Join(dir, "return-choice.png"))
		}
	}

	v.PromptCategory, v.Prompt, v.PromptDescription = "", "", ""
	v.PromptHeroine, v.PromptHeroineMode, v.PromptCardID = "", "", ""
	v.Phase = "end"
	v.Actions = []engine.Action{{ID: "end", Label: "End turn"}}
	for _, card := range store.DefaultHeroineCards() {
		var e engine.Event
		check(t, json.Unmarshal([]byte(card.Definition), &e))
		if e.HeroineMode != "item" {
			continue
		}
		v.EncounterResult = &engine.EncounterResult{Heroine: e.Heroine, Mode: e.HeroineMode, Title: e.Title, Reward: e.Description}
		show(e.Heroine + "-item")
	}
	for i := range v.Heroines {
		h := &v.Heroines[i]
		for j := range v.Heroines {
			v.Heroines[j].Hearts[0] = 1
			v.Heroines[j].Partner = -1
		}
		for pos, location := range v.Locations {
			if location.Kind == h.Config.Heart3Locations[0] {
				v.Players[0].Position = pos
				break
			}
		}
		v.Players[0].Intelligent, v.Players[0].Strength = 20, 20
		for stage := 3; stage <= 5; stage++ {
			h.Hearts[0] = stage
			mode := "meet"
			if stage > 3 {
				h.Partner = 0
				mode = "romantic"
			}
			amount := 100
			if stage == 5 {
				amount = 600
			}
			v.EncounterResult = &engine.EncounterResult{Heroine: h.ID, Position: v.Players[0].Position, Mode: mode, Title: "Meet " + h.Config.Name, Amount: amount}
			show(fmt.Sprintf("%s-heart-%d", h.ID, stage))
			if stage == 5 {
				break
			}
			item, label := "date-invitation", "Invite on a date"
			if stage == 4 {
				item, label = "confession", "Confess"
			}
			v.EncounterResult = nil
			v.Actions = []engine.Action{{ID: "romance:" + item + ":" + h.ID, Label: label + ": " + h.Config.Name}}
			show(h.ID + "-" + item + "-choice")
			b.click(183, 343)
			time.Sleep(850 * time.Millisecond)
			b.capture(filepath.Join(dir, h.ID+"-"+item+".png"))
			v.Actions = []engine.Action{{ID: "end", Label: "End turn"}}
		}
	}
	v.Actor = 1
	v.Actions = nil
	show("observer-confirmed")
	v.EncounterResult = nil
	show("observer")
	v.Actor = 0
	v.Actions = []engine.Action{{ID: "end", Label: "End turn"}}
	v.PropertyIncomeResult = &engine.PropertyIncomeResult{Player: 1, Amount: 15}
	show("base-income")
	v.PropertyIncomeResult = &engine.PropertyIncomeResult{Player: 1, Amount: 27, RozeBonus: 12}
	show("income")
	v.PropertyIncomeResult = nil
	v.Roll = engine.MovementRoll{Throws: [][2]int{{2, 2}, {2, 4}}, Final: [2]int{2, 5}, Distance: 11, HoneyReputation: 25}
	show("roll-perks")
	v.Roll = engine.MovementRoll{}
	v.Phase = "location"
	v.Players[0].Position = 1
	v.RozeDiscount, v.Discounted = true, true
	v.Actions = []engine.Action{{ID: "conquer", Label: "Conquer"}, {ID: "skip", Label: "Skip"}}
	v.ConquestCosts = map[string]int{"conquer": 32}
	show("purchase")
	v.ConquestCosts = nil
	v.RozeDiscount, v.Discounted = false, false
	v.Owners[1] = 1
	v.Actions = []engine.Action{{ID: "fight", Label: "Fight"}, {ID: "pay", Label: "Pay"}}
	cost := 15
	v.VisitCost = &cost
	v.FightEntryCosts = map[string]int{"fight": 20}
	v.FightOffers = map[string]engine.FightOffer{"fight": {FightPreview: engine.FightPreview{
		AttackerPower: 25, DefenderPower: 20, StrengthMultiplier: 1, IntelligenceMultiplier: 1,
		Chance: 55, WinCost: 20, LossCost: 8,
	}}}
	v.AlyaaBonus = 5
	show("fight")
	v.VisitCost, v.FightEntryCosts, v.FightOffers, v.AlyaaBonus = nil, nil, nil, 0
	v.Phase = "end"
	v.Actions = []engine.Action{{ID: "end", Label: "End turn"}}
	for _, event := range []engine.GlobalEventResult{
		{Number: 11, Title: "Program Mentor Mentee", Description: "Advance one random eligible friendship.", Reactions: []engine.GlobalReaction{{Player: 0, Heroine: "honey", Hearts: 3, Kind: "friendship"}}},
		{Number: 22, Title: "Kenangan Bersama", Description: "Receive one required item per heroine at Heart 3 or higher.", Reactions: []engine.GlobalReaction{{Player: 0, Heroine: "honey", Hearts: 3, Kind: "item", Item: "nasi-goreng"}}},
	} {
		v.GlobalProgress = event.Number
		event.Details = []string{event.Title}
		v.GlobalEvents = append(v.GlobalEvents, event)
		show("global-" + event.Reactions[0].Kind)
		// The Dismiss button moves with the height of the announcement.
		for _, kind := range []string{"keyDown", "keyUp"} {
			b.call("Input.dispatchKeyEvent", params{"type": kind, "key": "Escape", "code": "Escape", "windowsVirtualKeyCode": 27})
			time.Sleep(150 * time.Millisecond)
		}
	}
	v.GlobalProgress = 25
	result := engine.GlobalEventResult{Number: 25, Title: "Farewell", Description: "Receive reputation for each relationship.", Details: []string{"Ada gained 135 non-usable reputation from farewell"}}
	for i, h := range v.Heroines {
		result.Reactions = append(result.Reactions, engine.GlobalReaction{Player: 0, Heroine: h.ID, Kind: "farewell", Hearts: []int{0, 1, 2, 5}[i], Amount: []int{0, 10, 25, 100}[i]})
	}
	v.GlobalEvents = append(v.GlobalEvents, result)
	show("farewell")
}
