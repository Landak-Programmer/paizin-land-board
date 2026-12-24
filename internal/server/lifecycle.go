package server

import (
	"database/sql"
	"encoding/json"
	"errors"
	"fmt"
	"log"
	"slices"
	"strings"

	"paizin.land/board/internal/engine"
	"paizin.land/board/internal/store"
)

var errConfiguration = errors.New("Game setup is unavailable. Ask the operator to check the board and card catalogs.")

func configurationError(err error) error {
	if errors.Is(err, store.ErrEmptyPlayerChoices) || errors.Is(err, engine.ErrGlobalCatalog) {
		return err
	}
	log.Printf("room setup: %v", err)
	return errConfiguration
}

func (s *service) create(u store.User) (string, error) {
	rules, err := s.roomRules()
	if err == nil {
		err = engine.ValidateRules(rules)
	}
	if err != nil {
		return "", configurationError(err)
	}
	return s.db.Create(u.ID)
}

func (s *service) leave(id string, u store.User, cancel bool) error {
	s.stateMu.Lock()
	defer s.stateMu.Unlock()
	room, _, seat, err := s.load(id, u)
	if err != nil {
		return err
	}
	if room.Snapshot != nil || cancel != (seat == 0) {
		return store.ErrConflict
	}
	return s.db.LeaveWaiting(id, u.ID, cancel)
}

type abandonedResult struct {
	Phase string
	Names []string
}

func (s *service) vote(id string, u store.User, version int, approve bool) error {
	s.stateMu.Lock()
	defer s.stateMu.Unlock()
	room, game, seat, err := s.load(id, u)
	if err != nil {
		return err
	}
	if room.Snapshot == nil || version != game.Version {
		return store.ErrConflict
	}
	summary, err := json.Marshal(abandonedResult{"abandoned", playerNames(game)})
	if err != nil {
		return err
	}
	return s.db.Vote(id, room, seat, approve, summary)
}

func memberNames(room store.Room) []string {
	names := make([]string, len(room.Members))
	for i, m := range room.Members {
		names[i] = m.Name
		// Votes and the turn log use display names, which can coincide.
		for n := 2; slices.ContainsFunc(names[:i], func(v string) bool { return strings.EqualFold(v, names[i]) }); n++ {
			names[i] = fmt.Sprintf("%s (%d)", m.Name, n)
		}
	}
	return names
}

func playerNames(game engine.State) []string {
	names := make([]string, len(game.Players))
	for i, p := range game.Players {
		names[i] = p.Name
	}
	return names
}

type liveView struct {
	BotStep       bool `json:",omitempty"`
	VotesRequired int
	engine.View
	Voters         []string
	DecisionMakers []int
}

func (s *service) liveView(id string, room store.Room, game engine.State, actor int) (liveView, error) {
	votes, err := s.db.Votes(id)
	if err != nil {
		return liveView{}, err
	}
	view := liveView{VotesRequired: room.VotesRequired(), View: game.View(actor), Voters: []string{}, DecisionMakers: game.DecisionMakers()}
	for seat, member := range room.Members {
		if slices.Contains(votes, member.ID) {
			view.Voters = append(view.Voters, game.Players[seat].Name)
		}
	}
	return view, nil
}

type gameSummary struct {
	Room, Phase             string
	Names                   []string
	DecisionMakers, Winners []int
	YourTurn                bool
	Round                   int
}

func (s *service) games(u store.User) ([]gameSummary, error) {
	s.stateMu.Lock()
	defer s.stateMu.Unlock()
	ids, err := s.db.GameIDs(u.ID)
	if err != nil {
		return nil, err
	}
	list := make([]gameSummary, 0, len(ids))
	for _, id := range ids {
		room, game, seat, err := s.load(id, u)
		item := gameSummary{Room: id, Names: memberNames(room)}
		switch {
		case errors.Is(err, sql.ErrNoRows):
			raw, err := s.db.Result(id, u.ID)
			if err != nil {
				return nil, err
			}
			var result struct {
				abandonedResult
				Players []struct{ Name string }
				Winners []int
			}
			if err = json.Unmarshal(raw, &result); err != nil {
				return nil, err
			}
			item.Phase, item.Winners, item.Names = result.Phase, result.Winners, result.Names
			for _, p := range result.Players {
				item.Names = append(item.Names, p.Name)
			}
		case err != nil:
			return nil, err
		case room.Snapshot == nil:
			item.Phase = "waiting"
		default:
			item.Names = playerNames(game)
			item.Phase = game.Phase
			item.Round = game.Round
			item.DecisionMakers = game.DecisionMakers()
			item.YourTurn = slices.Contains(item.DecisionMakers, seat)
		}
		list = append(list, item)
	}
	return list, nil
}
