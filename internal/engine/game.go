// Package engine owns all transitions. It has no transport or storage dependencies.
package engine

import (
	"errors"
	"fmt"
	"slices"
	"sort"
)

type Player struct {
	Seat
	Name                 string
	Position, Reputation int
}

type Decision struct {
	Card    string
	Actor   int
	Targets []int
}

type State struct {
	Locations                   []Space
	LandingPosition             int
	Catalog                     map[string]Event
	DrawCounts                  map[string]int
	Seed                        uint32
	Version, Active, Round, Die int
	Phase                       string
	Players                     []Player
	Owners                      []int // -1 is unowned
	Log                         []string
	Pending                     *Decision
	Winners                     []int
}

type Action struct{ ID, Label string }

var ErrInvalid = errors.New("stale or unavailable command")

func New(r Rules, names []string, seed uint32) (State, error) {
	if len(names) != len(r.Seats) || len(names) == 0 || len(r.Board) == 0 || r.Rounds < 1 {
		return State{}, errors.New("invalid setup")
	}
	s := State{Seed: seed, Round: 1, Phase: "roll", Owners: make([]int, len(r.Board))}
	if r.Board[0].Price > 0 {
		s.Locations = slices.Clone(r.Board)
	}
	if r.SessionCatalog != nil {
		s.Catalog = r.SessionCatalog
		s.DrawCounts = map[string]int{}
	}
	for i := range s.Owners {
		s.Owners[i] = -1
	}
	for i, seat := range r.Seats {
		s.Players = append(s.Players, Player{Seat: seat, Name: names[i], Reputation: r.StartingReputation})
	}
	for i, p := range s.Players {
		ability, ok := r.Abilities[p.Ability]
		if !ok {
			return State{}, errors.New("unknown ability")
		}
		if err := s.resolve(r, ability, []int{i}); err != nil {
			return State{}, err
		}
	}
	return s, nil
}

func (s State) actions(r Rules, actor int) []Action {
	if s.Catalog != nil {
		r.Cards = s.Catalog
	}
	if actor != s.Active {
		return nil
	}
	switch s.Phase {
	case "location":
		pos := s.Players[actor].Position
		owner := s.Owners[pos]
		if owner < 0 {
			actions := []Action{{"skip-location", "End turn"}}
			if s.Players[actor].Reputation >= s.Locations[pos].Price {
				actions = append([]Action{{"conquer", fmt.Sprintf("Conquer (%d reputation)", s.Locations[pos].Price)}}, actions...)
			}
			return actions
		}
		return []Action{{"pay", fmt.Sprintf("Pay (%d reputation)", (s.Locations[pos].Price+9)/10)}, {"fight", "Fight"}}
	case "roll":
		return []Action{{"roll", "Roll die"}}
	case "end":
		return []Action{{"end", "End turn"}}
	case "choose":
		var a []Action
		for _, c := range r.Cards[s.Pending.Card].Choices {
			if s.Players[actor].eligible(c.Requires) {
				a = append(a, Action{"choose:" + c.ID, c.Label})
			}
		}
		return a
	}
	return nil
}

// Execute validates intent before touching a private draft. Pending targets are immutable.
func Execute(current State, r Rules, actor, version int, command string) (State, error) {
	if len(current.Locations) > 0 {
		r.Board = current.Locations
	}
	if current.Version != version || !slices.ContainsFunc(current.actions(r, actor), func(a Action) bool { return a.ID == command }) {
		return State{}, ErrInvalid
	}
	s := current
	if current.DrawCounts != nil {
		s.DrawCounts = make(map[string]int, len(current.DrawCounts))
		for k, v := range current.DrawCounts {
			s.DrawCounts[k] = v
		}
	}
	if current.Catalog != nil {
		r.Cards = current.Catalog
	}
	s.Players = slices.Clone(current.Players)
	s.Owners = slices.Clone(current.Owners)
	s.Log = slices.Clone(current.Log)
	s.Version++
	switch s.Phase {
	case "roll":
		s.Die = s.draw(6) + 1
		s.Log = []string{fmt.Sprintf("%s rolled %d", s.Players[actor].Name, s.Die)}
		if err := s.apply(r, actor, []Effect{{Type: "move", Amount: s.Die}}); err != nil {
			return State{}, err
		}
		s.LandingPosition = s.Players[actor].Position
		if err := s.land(r); err != nil {
			return State{}, err
		}
		if s.Phase == "end" {
			s.location()
		}
	case "location":
		pos := s.Players[actor].Position
		owner := s.Owners[pos]
		switch command {
		case "conquer":
			s.Players[actor].Reputation -= s.Locations[pos].Price
			s.Owners[pos] = actor
			s.Log = append(s.Log, fmt.Sprintf("%s conquered %s", s.Players[actor].Name, s.Locations[pos].Name))
		case "pay":
			cost := (s.Locations[pos].Price + 9) / 10
			if s.Players[actor].Reputation < cost {
				s.Log = append(s.Log, "Reconciliation triggered")
			} else {
				s.Players[actor].Reputation -= cost
				s.Players[owner].Reputation += cost
				s.Log = append(s.Log, fmt.Sprintf("%s paid %d reputation", s.Players[actor].Name, cost))
			}
		case "fight":
			s.Log = append(s.Log, "Fight skipped")
		}
		s.Phase = "end"
	case "choose":
		for _, c := range r.Cards[s.Pending.Card].Choices {
			if "choose:"+c.ID == command {
				if err := s.resolve(r, Event{Title: c.Label, Effects: c.Effects}, s.Pending.Targets); err != nil {
					return State{}, err
				}
				s.Pending = nil
				s.Phase = "end"
				s.location()
				break
			}
		}
	case "end":
		if err := s.endTurn(r); err != nil {
			return State{}, err
		}
	}
	return s, nil
}

func (s *State) location() {
	if len(s.Locations) == 0 || s.Players[s.Active].Position != s.LandingPosition {
		return
	}
	pos := s.Players[s.Active].Position
	if s.Owners[pos] != s.Active {
		s.Phase = "location"
	}
}

func (s *State) land(r Rules) error {
	p := s.Players[s.Active]
	if s.Catalog != nil {
		return s.landCatalog(r)
	}
	var deck []string
	for _, id := range r.Board[p.Position].Deck {
		card, ok := r.Cards[id]
		if !ok {
			return errors.New("unknown card")
		}
		if p.eligible(card.Requires) && (len(card.Choices) == 0 || slices.ContainsFunc(card.Choices, func(c Choice) bool { return p.eligible(c.Requires) })) {
			deck = append(deck, id)
		}
	}
	s.Phase = "end"
	if len(deck) == 0 {
		return nil
	}
	id := deck[s.draw(len(deck))]
	card := r.Cards[id]
	targets := []int{s.Active}
	if card.Target == "all" {
		targets = s.targets(card.Requires)
	} else if card.Target != "self" {
		return errors.New("unknown target")
	}
	if len(card.Choices) == 0 {
		return s.resolve(r, card, targets)
	}
	s.Pending = &Decision{id, s.Active, targets}
	s.Phase = "choose"
	s.Log = append(s.Log, card.Title)
	return nil
}

// landCatalog chooses a type first, then applies that type's draw rules.
func (s *State) landCatalog(r Rules) error {
	p := s.Players[s.Active]
	groups := map[string][]string{}
	var globals []string
	for id, card := range s.Catalog {
		if id == r.Finale {
			continue
		}
		if card.Category == "global" {
			globals = append(globals, id)
			continue
		}
		if p.eligible(card.Requires) && (len(card.Choices) == 0 || slices.ContainsFunc(card.Choices, func(c Choice) bool { return p.eligible(c.Requires) })) {
			groups[card.Category] = append(groups[card.Category], id)
		}
	}
	sort.Slice(globals, func(i, j int) bool { return s.Catalog[globals[i]].GlobalOrder < s.Catalog[globals[j]].GlobalOrder })
	if index := s.DrawCounts["global"]; index < len(globals) {
		id := globals[index]
		card := s.Catalog[id]
		if p.eligible(card.Requires) && (len(card.Choices) == 0 || slices.ContainsFunc(card.Choices, func(c Choice) bool { return p.eligible(c.Requires) })) {
			groups["global"] = []string{id}
		}
	}
	s.Phase = "end"
	kinds := []string{"action", "global", "heroine"}
	total := 0.0
	for _, kind := range kinds {
		if len(groups[kind]) > 0 {
			total += 1.0 / float64(1+s.DrawCounts[kind])
		}
	}
	if total == 0 {
		return nil
	}
	roll := float64(s.draw(1000000000)) / 1000000000 * total
	chosen := ""
	for _, kind := range kinds {
		if len(groups[kind]) == 0 {
			continue
		}
		chosen = kind
		roll -= 1.0 / float64(1+s.DrawCounts[kind])
		if roll < 0 {
			break
		}
	}
	ids := groups[chosen]
	sort.Strings(ids)
	id := ids[0]
	if chosen == "heroine" {
		totalWeight := 0
		for _, candidate := range ids {
			totalWeight += max(1, s.Catalog[candidate].DrawWeight)
		}
		roll := s.draw(totalWeight)
		for _, candidate := range ids {
			roll -= max(1, s.Catalog[candidate].DrawWeight)
			if roll < 0 {
				id = candidate
				break
			}
		}
	} else if chosen == "action" {
		id = ids[s.draw(len(ids))]
	}
	s.DrawCounts[chosen]++
	card := s.Catalog[id]
	targets := []int{s.Active}
	if card.Target == "all" {
		targets = s.targets(card.Requires)
	} else if card.Target != "self" {
		return errors.New("unknown target")
	}
	if len(card.Choices) == 0 {
		return s.resolve(r, card, targets)
	}
	s.Pending = &Decision{id, s.Active, targets}
	s.Phase = "choose"
	s.Log = append(s.Log, card.Title)
	return nil
}

func (s State) targets(req Requirement) []int {
	var ids []int
	for i, p := range s.Players {
		if p.eligible(req) {
			ids = append(ids, i)
		}
	}
	return ids
}

func (s *State) resolve(r Rules, e Event, targets []int) error {
	s.Log = append(s.Log, e.Title)
	for _, i := range targets {
		if s.Players[i].eligible(e.Requires) {
			if err := s.apply(r, i, e.Effects); err != nil {
				return err
			}
		}
	}
	return nil
}

func (s *State) endTurn(r Rules) error {
	next := (s.Active + 1) % len(s.Players)
	if next == 0 && s.Round == r.Rounds {
		final, ok := r.Cards[r.Finale]
		if !ok {
			return errors.New("missing finale")
		}
		if err := s.resolve(r, final, s.targets(final.Requires)); err != nil {
			return err
		}
		high := -1
		for i, p := range s.Players {
			if p.Reputation > high {
				high = p.Reputation
				s.Winners = nil
			}
			if p.Reputation == high {
				s.Winners = append(s.Winners, i)
			}
		}
		s.Phase = "finished"
		return nil
	}
	if next == 0 {
		s.Round++
	}
	s.Active = next
	s.Phase = "roll"
	return nil
}

type PlayerView struct {
	Name, House, Class, Ability string
	Reputation, Position        int
}

type View struct {
	Version, Actor, Round, Rounds, Active, Die int
	Phase, Prompt                              string
	Board, Log                                 []string
	Locations                                  []Space
	Owners, Winners                            []int
	Players                                    []PlayerView
	Actions                                    []Action
}

func (s State) View(r Rules, actor int) View {
	if s.Catalog != nil {
		r.Cards = s.Catalog
	}
	if len(s.Locations) > 0 {
		r.Board = s.Locations
	}
	v := View{Version: s.Version, Actor: actor, Round: s.Round, Rounds: r.Rounds, Active: s.Active, Die: s.Die, Phase: s.Phase,
		Locations: slices.Clone(s.Locations), Log: slices.Clone(s.Log), Owners: slices.Clone(s.Owners), Winners: slices.Clone(s.Winners), Actions: s.actions(r, actor)}
	if s.Pending != nil {
		v.Prompt = r.Cards[s.Pending.Card].Title
	}
	for _, space := range r.Board {
		v.Board = append(v.Board, space.Name)
	}
	for _, p := range s.Players {
		v.Players = append(v.Players, PlayerView{p.Name, r.Houses[p.House], r.Classes[p.Class], r.Abilities[p.Ability].Title, p.Reputation, p.Position})
	}
	return v
}
