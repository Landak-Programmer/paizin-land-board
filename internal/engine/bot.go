package engine

import (
	"slices"
	"strconv"
	"strings"
)

// BotCommand can see only the same projection as the player. Rank legal IDs in
// their published order so ties never depend on map traversal or the RNG.
func BotCommand(v View) string {
	if len(v.Actions) == 0 {
		return ""
	}
	if len(v.Actions) == 1 {
		return v.Actions[0].ID
	}
	b := bot{View: v, me: v.Players[v.Actor]}
	switch v.Phase {
	case "setup", "roll":
		if id := b.affiliation(); id != "" {
			return id
		}
		if v.Phase == "setup" {
			// Favor Global income, then pursue unclaimed romances to
			// avoid multiple bots competing for the same exclusive reward.
			taken := func(id string) bool {
				return slices.ContainsFunc(b.Players, func(p Player) bool { return p.Ability == id || p.PreferredHeroine == id })
			}
			if taken("teachers-pet") && len(b.Heroines) > 0 {
				for _, h := range []string{"yaz", "roze"} {
					if taken(h) {
						continue
					}
					if b.has("select:ability:one-and-only") {
						return "select:ability:one-and-only"
					}
					if b.has("select:heroine:" + h) {
						return "select:heroine:" + h
					}
				}
			}
			for _, id := range []string{"select:ability:teachers-pet", "select:ability:social-butterfly", "select:ability:rich-kid"} {
				if b.has(id) {
					return id
				}
			}
			return v.Actions[0].ID
		}
		return b.beforeRoll()
	case "first-throw", "movement", "adjust":
		return b.movement()
	case "choose", "card-select", "card-reveal":
		return b.card()
	case "reconcile":
		if b.has("reconcile:appeal") {
			return "reconcile:appeal"
		}
		return b.best(func(id string) int {
			offer := v.SurrenderOffers[id]
			value := -b.propertyValue(offer.Position)
			if offer.Claim >= v.ReconciliationDebt {
				return value - offer.Claim/15
			}
			return value - 1000 + offer.Claim/10
		})
	case "fight-loss":
		f := v.PendingFight
		return b.best(func(id string) int {
			switch id {
			case "fight:retry":
				return b.fightValue(f.Preview, f.Position, false)
			case "fight:reduce-loss":
				return b.transferValue(f.Owner, -v.ReducedLoss)
			}
			return b.transferValue(f.Owner, -f.Preview.LossCost)
		})
	case "activity":
		return b.best(b.activityValue)
	case "location", "end":
		return b.best(b.locationValue)
	}
	return v.Actions[0].ID
}

type bot struct {
	View
	me Player
}

func (b *bot) has(id string) bool {
	return slices.ContainsFunc(b.Actions, func(a Action) bool { return a.ID == id })
}

func (b *bot) best(score func(string) int) string {
	id := b.Actions[0].ID
	value := score(id)
	for _, a := range b.Actions[1:] {
		if s := score(a.ID); s > value {
			id, value = a.ID, s
		}
	}
	return id
}

// Choose a goal independently of the current affiliation. A change is free
// but returns to roll, so the same goal must remain stable after switching.
func (b *bot) affiliation() string {
	for _, category := range []string{"house", "class"} {
		house := category == "house"
		current := b.me.Class
		if house {
			current = b.me.House
		}
		best, score := "", -1
		for _, c := range b.PlayerChoices {
			if c.Category != category {
				continue
			}
			value := 0
			for _, h := range b.Heroines {
				weight := h.Config.ClassModifiers[c.ID]
				if house {
					weight = h.Config.HouseModifiers[c.ID]
				}
				value += weight * b.focus(h)
			}
			// Join strong teams before the sports day and final exam awards.
			if house && b.GlobalProgress == 6 || !house && b.GlobalProgress == 20 {
				sum, n := 0, 0
				for i, p := range b.Players {
					if i == b.Actor || house && p.House == c.ID || !house && p.Class == c.ID {
						if house {
							sum += p.Strength
						} else {
							sum += p.Intelligent
						}
						n++
					}
				}
				value += 100 * sum / n
			}
			if value > score {
				best, score = c.ID, value
			}
		}
		id := "select:" + category + ":" + best
		if best != current && b.has(id) {
			return id
		}
	}
	return ""
}

func (b *bot) focus(h HeroineView) int {
	heart := b.me.Hearts[h.ID]
	if heart == 5 {
		return 0
	}
	if heart == 4 && b.Inventory[Confession] == 0 {
		return 80
	}
	if b.me.PreferredHeroine == h.ID && h.Partner < 0 && heart < 4 {
		return 65
	}
	if heart == 3 && h.Partner < 0 && b.canDate(h) {
		return 35 + b.Inventory[h.Config.Heart4Item]*5
	}
	if heart >= 3 {
		return 1
	}
	if h.ID == "yaz" {
		return 27
	}
	if h.ID == "roze" {
		return 24
	}
	return 15
}

func (b *bot) canDate(h HeroineView) bool {
	if h.Partner >= 0 || b.me.Ability == "social-butterfly" || b.me.Ability == "one-and-only" && b.me.PreferredHeroine != h.ID {
		return false
	}
	for _, other := range b.Heroines {
		if other.Partner == b.Actor {
			return false
		}
	}
	return true
}

func (b *bot) propertyValue(pos int) int {
	loc := b.Locations[pos]
	value := loc.Price / 12
	if b.PropertyStatus[pos].CompletedBlock {
		value += 70
	}
	if loc.ID == "rumah-paizin" || loc.ID == "kolam-kura-kura" {
		value += 15
	}
	if b.me.Hearts["roze"] >= 5 && loc.Kind == "academic" {
		value += 20
	}
	return value
}

// Near the final bell, compare both sides of the transfer with the rest
// of the table. A safe payment can preserve a lead, while a trailing player
// may need a risky takeover to have a chance of winning.
func (b *bot) transferValue(owner, gain int) int {
	if b.GlobalProgress < 22 {
		return gain
	}
	mine := b.TotalReputation[b.Actor] + gain
	lead := mine - (b.TotalReputation[owner] - gain)
	for seat, score := range b.TotalReputation {
		if seat != b.Actor && seat != owner {
			lead = min(lead, mine-score)
		}
	}
	bonus := 100 * (b.GlobalProgress - 21)
	if lead > 0 {
		return gain + bonus
	}
	if lead == 0 {
		return gain + bonus/2
	}
	return gain
}

// The public balance gives the exact claim for a sole holding. For multiple
// properties spread the known balance in proportion to their list prices.
func (b *bot) fightValue(f FightPreview, pos int, insurance bool) int {
	owner := b.Owners[pos]
	total := 0
	for i, o := range b.Owners {
		if o == owner {
			total += b.Locations[i].Price
		}
	}
	claim := b.ClaimableReputation[owner] * b.Locations[pos].Price / max(1, total)
	win := claim - f.WinCost
	if b.PropertyStatus[pos].CompletedBlock {
		win += 50
	}
	if owner < len(b.ArmedKeys) && b.ArmedKeys[owner] {
		win = 0
	}
	win = b.transferValue(owner, win)
	loss := b.transferValue(owner, -f.LossCost)
	if insurance && !b.ActionCardUsed {
		if b.Inventory["action-bendera-putih"] > 0 {
			loss = b.transferValue(owner, -f.reducedCost())
		}
		if b.Inventory["action-semangat-membara"] > 0 {
			loss = max(loss, b.fightValue(f, pos, false))
		}
	}
	if b.me.Ability == "comeback-kid" && b.me.ComebackCount < 5 && b.GlobalProgress < 19 {
		loss += 45
	}
	return (win*f.Chance + loss*(100-f.Chance)) / 100
}

func (b *bot) locationValue(id string) int {
	if strings.HasPrefix(id, "romance:") {
		for _, h := range b.Heroines {
			if strings.HasSuffix(id, ":"+h.ID) {
				return 10000 - max(0, h.Config.Heart5Intelligence-b.me.Intelligent) - max(0, h.Config.Heart5Strength-b.me.Strength)
			}
		}
	}
	if cost, ok := b.ConquestCosts[id]; ok {
		// The price remains in our score, but expensive claims can be
		// captured. Discounts reduce both the exposure and cash needed.
		value := b.propertyValue(b.me.Position) + 10
		if b.me.Reputation-cost < 75 && b.GlobalProgress < 21 {
			value -= cost / 5
		}
		if (b.Actor >= len(b.ArmedKeys) || !b.ArmedKeys[b.Actor]) && b.Inventory["action-kunci-pendua"] == 0 {
			// A full-price purchase can give an attacker a claim worth
			// twice their victory payment. Prefer cheap or discounted sites.
			risk := 0
			for i, other := range b.Players {
				if i == b.Actor {
					continue
				}
				f := previewFight(other, b.me, b.Locations[b.me.Position], b.ActiveGlobalEffects, false, 0)
				if other.Reputation >= f.WinCost {
					risk = max(risk, max(0, cost-f.WinCost)*f.Chance/150)
				}
			}
			value -= risk
		}
		return value + (b.ConquestCosts["conquer"]-cost)/3
	}
	if f, ok := b.FightOffers[id]; ok {
		return b.fightValue(f.FightPreview, b.me.Position, id == "fight")
	}
	switch id {
	case "pay":
		return b.transferValue(b.Owners[b.me.Position], -*b.VisitCost)
	case "basic:surat-kebenaran":
		return b.transferValue(b.Owners[b.me.Position], 0)
	case "basic:kunci-pendua":
		return 100
	}
	if suffix, ok := strings.CutPrefix(id, "basic:kawasan-larangan:"); ok {
		pos, _ := strconv.Atoi(suffix)
		return b.propertyValue(pos)
	}
	return 0
}
