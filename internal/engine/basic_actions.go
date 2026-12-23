package engine

import (
	"fmt"
	"slices"
	"sort"
	"strconv"
	"strings"
)

func (s State) eligibleBasicDraws() []string {
	var ids []string
	p := s.Players[s.Active]
	for id, card := range s.Catalog {
		if card.Category != "action" || card.RomanticCard != "" || !strings.HasPrefix(id, "action-") || id == "action-peluang-kedua" || id == "action-buang-sial" || id == "action-nasib-berganda" {
			continue
		}
		if !s.cardEligible(s.Active, card) || !p.eligible(card.Requires) || (len(card.Choices) > 0 && !slices.ContainsFunc(card.Choices, func(c Choice) bool { return p.eligible(c.Requires) })) {
			continue
		}
		ids = append(ids, id)
	}
	sort.Strings(ids)
	return ids
}

func (s *State) weightedBasic(ids []string) string {
	total := 0
	for _, id := range ids {
		total += max(1, s.Catalog[id].DrawWeight)
	}
	roll := s.draw(total)
	for _, id := range ids {
		roll -= max(1, s.Catalog[id].DrawWeight)
		if roll < 0 {
			return id
		}
	}
	return ids[len(ids)-1]
}

func (s *State) advanceBonus() error {
	if !s.BonusDraw || s.Phase != "end" {
		return nil
	}
	previous := slices.Clone(s.Players)
	s.BonusDraw = false
	ids := s.eligibleBasicDraws()
	if len(ids) == 0 {
		if err := s.apply(s.Active, []Effect{{Type: "inventory", Item: "action-nasib-berganda", Amount: 1}}); err != nil {
			return err
		}
		s.UsedActionCard = false
	} else if err := s.resolveDrawn(s.weightedBasic(ids), true); err != nil {
		return err
	}
	if s.Phase == "end" {
		s.location()
	}
	s.reconcile(previous)
	return nil
}

// SupportedBasicCard checks the IDs whose stored-card mechanics are implemented.
func SupportedBasicCard(id, mode string) bool {
	switch mode {
	case "passive":
		switch id {
		case "action-kad-kebal", "action-surat-doktor", "action-geng-dorm", "action-nama-baik":
			return true
		}
	case "usable":
		switch id {
		case "action-senior-backup", "action-kabel-kuat", "action-surat-kebenaran", "action-sijil-penyertaan", "action-hak-istimewa", "action-energy-drink", "action-nota-bocor", "action-cuti-kecemasan", "action-tukar-dorm", "action-ajak-sparring", "action-kawasan-larangan", "action-kunci-pendua", "action-peta-sekolah", "action-slow-and-steady", "action-kasut-sukan", "action-beg-berat", "action-double-ticket", "action-semangat-membara", "action-bendera-putih", "action-second-chance", "action-langkah-terancang", "action-sabotaj", "action-copy-homework", "action-walkie-talkie", "action-surat-rayuan", "action-buang-sial", "action-peluang-kedua", "action-nasib-berganda":
			return true
		}
	}
	return false
}

func (s State) canAppeal(actor int) bool {
	return actor >= 0 && actor < len(s.Inventory) && s.Inventory[actor]["action-surat-rayuan"] > 0 && (actor >= len(s.DebtAppealed) || !s.DebtAppealed[actor]) && (actor != s.Active || !s.UsedActionCard)
}

func isNegativeBasicCard(id string) bool {
	switch id {
	case "action-kantoi-tidur", "action-ponteng-prep", "action-kantoi-bawa-phone", "action-kes-disiplin-berat", "action-skandal-satu-sekolah":
		return true
	default:
		return false
	}
}

// consumePassive consumes one charge without sharing mutations with the source draft.
func (s *State) consumePassive(actor int, id string) bool {
	if actor < 0 || actor >= len(s.Inventory) || s.Inventory[actor][id] <= 0 {
		return false
	}
	s.Inventory[actor][id]--
	if s.Inventory[actor][id] == 0 {
		delete(s.Inventory[actor], id)
	}
	return true
}

func (s State) canUseBasic(actor int) bool {
	return !s.UsedActionCard && (!s.Roll.Jailed || s.Phase == "roll") && actor < len(s.Inventory)
}

func (s State) basicActions(actor int) []Action {
	if !s.canUseBasic(actor) {
		return nil
	}
	if s.Phase == "roll" || s.Phase == "end" {
		var actions []Action
		if s.Inventory[actor]["action-kunci-pendua"] > 0 && (actor >= len(s.ArmedKeys) || !s.ArmedKeys[actor]) {
			actions = append(actions, Action{"basic:kunci-pendua", "Arm Kunci Pendua"})
		}
		if s.Inventory[actor]["action-kawasan-larangan"] > 0 {
			for pos, owner := range s.Owners {
				if owner == actor && s.Locations[pos].Kind != "special" && !s.locationProtected(pos) {
					actions = append(actions, Action{fmt.Sprintf("basic:kawasan-larangan:%d", pos), "Protect " + s.Locations[pos].Name})
				}
			}
		}
		if s.Phase == "end" {
			return actions
		}
		for _, item := range []struct{ id, label string }{{"peluang-kedua", "Peluang Kedua"}, {"nasib-berganda", "Nasib Berganda"}} {
			if s.Inventory[actor]["action-"+item.id] > 0 {
				actions = append(actions, Action{"basic:" + item.id, "Reserve " + item.label + " for this turn's basic Action draw"})
			}
		}
		if s.Inventory[actor]["action-peta-sekolah"] > 0 {
			label := "Use Peta Sekolah to roll anticlockwise"
			if s.hasGlobalEffect("reverse-movement") {
				label = "Use Peta Sekolah to roll clockwise"
			}
			actions = append(actions, Action{"basic:peta-sekolah", label})
		}
		if s.Inventory[actor]["action-langkah-terancang"] > 0 && (actor >= len(s.PendingSingleDie) || !s.PendingSingleDie[actor]) {
			actions = append(actions, Action{"basic:langkah-terancang", "Use Langkah Terancang to roll one die"})
		}
		if s.Inventory[actor]["action-slow-and-steady"] > 0 {
			for distance := 1; distance <= 4; distance++ {
				destination := movementDestination(s.Players[actor].Position, s.directedDistance(distance), len(s.Locations))
				actions = append(actions, Action{fmt.Sprintf("basic:slow-and-steady:%d", distance), fmt.Sprintf("Move %d spaces to %s with Slow and Steady", distance, s.Locations[destination].Name)})
			}
		}
		if s.Inventory[actor]["action-cuti-kecemasan"] > 0 {
			actions = append(actions, Action{"basic:cuti-kecemasan", "Use Cuti Kecemasan to skip movement"})
		}
		for target, player := range s.Players {
			if target == actor {
				continue
			}
			if player.Position != s.Players[actor].Position && s.Inventory[actor]["action-tukar-dorm"] > 0 {
				actions = append(actions, Action{fmt.Sprintf("basic:tukar-dorm:%d", target), "Swap positions with " + player.Name})
			}
			if s.Inventory[actor]["action-ajak-sparring"] > 0 {
				actions = append(actions, Action{fmt.Sprintf("basic:ajak-sparring:%d", target), "Challenge " + player.Name + " to sparring"})
			}
			if s.Inventory[actor]["action-walkie-talkie"] > 0 {
				actions = append(actions, Action{fmt.Sprintf("basic:walkie-talkie:%d", target), "Inspect " + player.Name + "'s Action cards"})
			}
			for _, id := range []string{"action-kad-kebal", "action-surat-doktor", "action-geng-dorm", "action-nama-baik"} {
				if target >= len(s.Inventory) || s.Inventory[target][id] == 0 {
					continue
				}
				label := s.Catalog[id].Title
				if s.Inventory[actor]["action-sabotaj"] > 0 {
					actions = append(actions, Action{fmt.Sprintf("basic:sabotaj:%d:%s", target, id), "Sabotage " + player.Name + "'s " + label})
				}
				if s.Inventory[actor]["action-copy-homework"] > 0 {
					actions = append(actions, Action{fmt.Sprintf("basic:copy-homework:%d:%s", target, id), "Copy " + player.Name + "'s " + label})
				}
			}
			if target < len(s.ArmedKeys) && s.ArmedKeys[target] {
				if s.Inventory[actor]["action-sabotaj"] > 0 {
					actions = append(actions, Action{fmt.Sprintf("basic:sabotaj:%d:key", target), "Sabotage " + player.Name + "'s Kunci Pendua"})
				}
				if s.Inventory[actor]["action-copy-homework"] > 0 && (actor >= len(s.ArmedKeys) || !s.ArmedKeys[actor]) {
					actions = append(actions, Action{fmt.Sprintf("basic:copy-homework:%d:key", target), "Copy " + player.Name + "'s Kunci Pendua"})
				}
			}
			for pos, owner := range s.Owners {
				if owner != target || !s.personalProtection(pos) {
					continue
				}
				if s.Inventory[actor]["action-sabotaj"] > 0 {
					actions = append(actions, Action{fmt.Sprintf("basic:sabotaj:%d:property-%d", target, pos), "Sabotage protection on " + s.Locations[pos].Name})
				}
				if s.Inventory[actor]["action-copy-homework"] > 0 {
					for own, ownOwner := range s.Owners {
						if ownOwner == actor && s.Locations[own].Kind != "special" && !s.locationProtected(own) {
							actions = append(actions, Action{fmt.Sprintf("basic:copy-homework:%d:property-%d:%d", target, pos, own), "Copy protection to " + s.Locations[own].Name})
						}
					}
				}
			}
		}
		return actions
	}
	if s.Phase != "location" {
		return nil
	}
	p := s.Players[actor]
	pos, owner := p.Position, s.Owners[p.Position]
	var actions []Action
	if owner >= 0 && owner != actor && s.visitCost(pos) > 0 && s.Inventory[actor]["action-surat-kebenaran"] > 0 {
		actions = append(actions, Action{"basic:surat-kebenaran", "Use Surat Kebenaran to leave without paying"})
	}
	if !s.canConquer(actor, pos) {
		return actions
	}
	if owner < 0 {
		cost := s.conquestCost(actor, pos)
		if s.Inventory[actor]["action-kabel-kuat"] > 0 && p.Reputation >= kabelCost(cost) {
			actions = append(actions, Action{"basic:kabel-kuat", fmt.Sprintf("Conquer with Kabel Kuat (%d reputation)", kabelCost(cost))})
		}
		if price := sijilCost(cost); s.Inventory[actor]["action-sijil-penyertaan"] > 0 && p.Reputation >= price {
			actions = append(actions, Action{"basic:sijil-penyertaan", fmt.Sprintf("Conquer with Sijil Penyertaan (%d reputation)", price)})
		}
	} else if owner != actor {
		preview := s.fightPreview(actor, pos, owner)
		if s.Locations[pos].Kind != "special" && !s.locationProtected(pos) && p.Reputation >= preview.WinCost && s.Inventory[actor]["action-senior-backup"] > 0 {
			chance := preview.offer("basic:senior-backup").Chance
			actions = append(actions, Action{"basic:senior-backup", fmt.Sprintf("Fight with Senior Backup (%d%% chance)", chance)})
		}
		if s.Locations[pos].Kind != "special" && !s.locationProtected(pos) {
			if s.Inventory[actor]["action-hak-istimewa"] > 0 && p.Reputation >= hakEntryCost(s.Locations[pos].Price) {
				actions = append(actions, Action{"basic:hak-istimewa", "Fight with Hak Istimewa (30% entry requirement)"})
			}
			if p.Reputation >= preview.WinCost {
				for _, item := range []struct {
					id, label string
				}{
					{"energy-drink", "Energy Drink"},
					{"nota-bocor", "Nota Bocor"},
				} {
					if s.Inventory[actor]["action-"+item.id] > 0 {
						chance := preview.offer("basic:" + item.id).Chance
						actions = append(actions, Action{"basic:" + item.id, fmt.Sprintf("Fight with %s (%d%% chance)", item.label, chance)})
					}
				}
			}
		}
	}
	return actions
}

func (s *State) useBasicAction(actor int, name string) error {
	parts := strings.Split(name, ":")
	name = parts[0]
	id := "action-" + name
	if name == "peluang-kedua" || name == "nasib-berganda" {
		if actor >= len(s.Inventory) || s.Inventory[actor][id] < 1 {
			return ErrInvalid
		}
		s.ReservedAction = name
		s.UsedActionCard = true
		return nil
	}
	if !s.consumePassive(actor, id) {
		return ErrInvalid
	}
	s.UsedActionCard = true
	p := &s.Players[actor]
	pos := p.Position
	if name == "walkie-talkie" {
		if len(parts) != 2 {
			return ErrInvalid
		}
		target, err := strconv.Atoi(parts[1])
		if err != nil || target < 0 || target >= len(s.Players) || target == actor {
			return ErrInvalid
		}
		if s.consumePassive(target, "action-nama-baik") {
			s.TargetResult = &TargetResult{Source: actor, Target: target, Kind: name, Card: s.Catalog[id].Title, Blocker: "Nama Baik"}
			s.Log = append(s.Log, s.Players[target].Name+" blocked Walkie Talkie with Nama Baik")
			return nil
		}
		cards := make(map[string]int)
		if target < len(s.Inventory) {
			for card, count := range s.Inventory[target] {
				if s.Catalog[card].ActionMode == "usable" {
					cards[s.Catalog[card].Title] += count
				}
			}
		}
		s.Inspection = &InventoryInspection{Viewer: actor, Target: target, Cards: cards}
		s.Phase = "inspection"
		s.Log = append(s.Log, p.Name+" used Walkie Talkie")
		return nil
	}
	if name == "sabotaj" || name == "copy-homework" {
		if len(parts) < 3 {
			return ErrInvalid
		}
		target, err := strconv.Atoi(parts[1])
		if err != nil || target < 0 || target >= len(s.Players) || target == actor {
			return ErrInvalid
		}
		s.TargetResult = &TargetResult{Source: actor, Target: target, Kind: name, Card: s.Catalog[id].Title}
		if name == "sabotaj" && s.consumePassive(target, "action-nama-baik") {
			s.TargetResult.Blocker = "Nama Baik"
			s.Log = append(s.Log, s.Players[target].Name+" blocked Sabotaj with Nama Baik")
			return nil
		}
		effect := parts[2]
		s.TargetResult.Effect = s.Catalog[effect].Title
		if effect == "key" {
			s.TargetResult.Effect = s.Catalog["action-kunci-pendua"].Title
			if name == "sabotaj" {
				s.ArmedKeys[target] = false
			} else {
				if len(s.ArmedKeys) != len(s.Players) {
					return ErrInvalid
				}
				s.ArmedKeys[actor] = true
			}
		} else if strings.HasPrefix(effect, "property-") {
			location, err := strconv.Atoi(strings.TrimPrefix(effect, "property-"))
			if err != nil || !s.personalProtection(location) {
				return ErrInvalid
			}
			if name == "sabotaj" {
				s.TargetResult.Effect = "Protection · " + s.Locations[location].Name
				s.ProtectedLocations[location] = -1
			} else {
				if len(parts) != 4 {
					return ErrInvalid
				}
				own, err := strconv.Atoi(parts[3])
				if err != nil || own < 0 || own >= len(s.Owners) || s.Owners[own] != actor {
					return ErrInvalid
				}
				s.TargetResult.Effect = s.Locations[location].Name + " to " + s.Locations[own].Name
				s.ProtectedLocations[own] = actor
			}
		} else if name == "sabotaj" {
			if !s.consumePassive(target, effect) {
				return ErrInvalid
			}
		} else if err := s.apply(actor, []Effect{{Type: "inventory", Item: effect, Amount: 1}}); err != nil {
			return err
		}
		s.Log = append(s.Log, fmt.Sprintf("%s used %s on %s", p.Name, s.Catalog[id].Title, s.Players[target].Name))
		return nil
	}
	if name == "langkah-terancang" {
		return s.rollMovement(actor, true)
	}
	if name == "peta-sekolah" {
		s.ReverseMovement = true
		s.Log = append(s.Log, p.Name+" used Peta Sekolah")
		return nil
	}
	if name == "slow-and-steady" {
		if len(parts) != 2 {
			return ErrInvalid
		}
		distance, err := strconv.Atoi(parts[1])
		if err != nil || distance < 1 || distance > 4 {
			return ErrInvalid
		}
		s.Roll = MovementRoll{Distance: distance}
		s.Log = append(s.Log, fmt.Sprintf("%s used Slow and Steady to move %d spaces", p.Name, distance))
		return s.finishMovement(actor)
	}
	if name == "kunci-pendua" {
		if len(s.ArmedKeys) != len(s.Players) {
			s.ArmedKeys = make([]bool, len(s.Players))
		}
		s.ArmedKeys[actor] = true
		s.Log = append(s.Log, p.Name+" armed Kunci Pendua")
		return nil
	}
	if name == "kawasan-larangan" {
		if len(parts) != 2 {
			return ErrInvalid
		}
		location, err := strconv.Atoi(parts[1])
		if err != nil || location < 0 || location >= len(s.Owners) || s.Owners[location] != actor {
			return ErrInvalid
		}
		if len(s.ProtectedLocations) != len(s.Owners) {
			s.ProtectedLocations = make([]int, len(s.Owners))
			for i := range s.ProtectedLocations {
				s.ProtectedLocations[i] = -1
			}
		}
		s.ProtectedLocations[location] = actor
		s.Log = append(s.Log, fmt.Sprintf("%s protected %s", p.Name, s.Locations[location].Name))
		return nil
	}
	if name == "tukar-dorm" || name == "ajak-sparring" {
		if len(parts) != 2 {
			return ErrInvalid
		}
		target, err := strconv.Atoi(parts[1])
		if err != nil || target < 0 || target >= len(s.Players) || target == actor {
			return ErrInvalid
		}
		s.TargetResult = &TargetResult{Source: actor, Target: target, Kind: name, Card: s.Catalog[id].Title}
		if s.consumePassive(target, "action-nama-baik") {
			s.TargetResult.Blocker = "Nama Baik"
			s.Log = append(s.Log, s.Players[target].Name+" blocked "+s.Catalog[id].Title+" with Nama Baik")
			return nil
		}
		if name == "tukar-dorm" {
			p.Position, s.Players[target].Position = s.Players[target].Position, p.Position
			s.Log = append(s.Log, fmt.Sprintf("%s swapped positions with %s", p.Name, s.Players[target].Name))
		} else {
			other := &s.Players[target]
			chance := max(15, min(85, 45+2*(p.Strength+p.Intelligent-other.Strength-other.Intelligent)))
			roll := s.draw(100) + 1
			result := &FightResult{Attacker: actor, Defender: target, Position: p.Position, Roll: roll, Chance: chance, AttackerWon: roll <= chance, Payment: 50}
			s.FightResult = result
			winner, loser := p, other
			if !result.AttackerWon {
				winner, loser = other, p
			}
			winner.Reputation += result.Payment
			loser.Reputation -= result.Payment
			s.Log = append(s.Log, fmt.Sprintf("%s sparred with %s (roll %d, needed %d or less)", p.Name, other.Name, roll, chance))
		}
		return nil
	}
	switch name {
	case "kabel-kuat", "sijil-penyertaan":
		cost := s.conquestCost(actor, pos)
		if name == "kabel-kuat" {
			cost = kabelCost(cost)
		} else {
			cost = sijilCost(cost)
		}
		p.Reputation -= cost
		s.Owners[pos] = actor
		s.FreeLocations[pos] = cost == 0
		s.ClaimValues[pos] = cost
		s.Log = append(s.Log, fmt.Sprintf("%s conquered %s for %d reputation using %s", p.Name, s.Locations[pos].Name, cost, s.Catalog[id].Title))
	case "surat-kebenaran":
		s.Log = append(s.Log, p.Name+" used Surat Kebenaran")
	case "senior-backup", "hak-istimewa", "energy-drink", "nota-bocor":
		s.fight(actor, "basic:"+name)
	case "cuti-kecemasan":
		s.Roll = MovementRoll{}
		s.Log = append(s.Log, p.Name+" used Cuti Kecemasan")
	default:
		return ErrInvalid
	}
	s.Phase = "end"
	return nil
}

func (s *State) fight(actor int, id string) {
	pos := s.Players[actor].Position
	owner := s.Owners[pos]
	preview := s.fightPreview(actor, pos, owner).offer(id).FightPreview
	if s.consumePassive(owner, "action-geng-dorm") {
		s.Log = append(s.Log, s.Players[owner].Name+" used Geng Dorm")
	}
	roll := s.draw(100) + 1
	pending := PendingFight{Attacker: actor, Owner: owner, Position: pos, Roll: roll, Preview: preview}
	if roll > preview.Chance && !s.UsedActionCard && actor < len(s.Inventory) && (s.Inventory[actor]["action-semangat-membara"] > 0 || s.Inventory[actor]["action-bendera-putih"] > 0) {
		s.PendingFight = &pending
		s.Phase = "fight-loss"
		s.Log = append(s.Log, fmt.Sprintf("%s lost the fight (roll %d, needed %d or less)", s.Players[actor].Name, roll, preview.Chance))
		return
	}
	s.settleFight(pending, roll, preview.LossCost)
}

func (s *State) settleFight(pending PendingFight, roll, lossCost int) *FightResult {
	actor, owner, pos, preview := pending.Attacker, pending.Owner, pending.Position, pending.Preview
	result := &FightResult{Attacker: actor, Defender: owner, Position: pos, Roll: roll, Chance: preview.Chance}
	if roll <= preview.Chance {
		if owner < len(s.ArmedKeys) && s.ArmedKeys[owner] {
			s.ArmedKeys[owner] = false
			s.Log = append(s.Log, s.Players[owner].Name+" used Kunci Pendua to keep "+s.Locations[pos].Name)
			s.BlockedFight = result
			return result
		}
		s.Owners[pos] = actor
		s.FreeLocations[pos] = false
		result.AttackerWon = true
		result.Payment = preview.WinCost
		s.Players[actor].Reputation -= result.Payment
		s.Players[owner].Reputation += result.Payment
		s.Log = append(s.Log, fmt.Sprintf("%s won the fight at %s (roll %d, needed %d or less), paid %d reputation to %s and took ownership", s.Players[actor].Name, s.Locations[pos].Name, roll, preview.Chance, preview.WinCost, s.Players[owner].Name))
	} else {
		if s.Players[actor].Ability == "comeback-kid" && s.Players[actor].ComebackCount < 5 {
			result.Comeback = true
			s.Players[actor].ComebackCount++
			s.Players[actor].Strength++
			s.Players[actor].Intelligent++
		}
		result.Payment = lossCost
		s.Players[actor].Reputation -= lossCost
		s.Players[owner].Reputation += lossCost
		s.Log = append(s.Log, fmt.Sprintf("%s lost the fight at %s (roll %d, needed %d or less) and paid %d reputation to %s", s.Players[actor].Name, s.Locations[pos].Name, roll, preview.Chance, lossCost, s.Players[owner].Name))
	}
	s.FightResult = result
	return result
}

func (s State) locationProtected(pos int) bool {
	if s.hasGlobalEffect("takeover-protection") && pos >= 0 && pos < len(s.Owners) && s.Owners[pos] >= 0 {
		return true
	}
	return s.personalProtection(pos)
}

func (s State) personalProtection(pos int) bool {
	return pos >= 0 && pos < len(s.ProtectedLocations) && s.ProtectedLocations[pos] >= 0 && s.ProtectedLocations[pos] == s.Owners[pos]
}

func sijilCost(cost int) int { return max(0, cost-50) }

func hakEntryCost(price int) int { return percentCost(price, 30) }

func kabelCost(cost int) int { return percentCost(cost, 75) }
