package engine

import "strings"

// Estimate the marginal value of training. Thresholds matter more than
// surplus stats, especially just before exams or a possible confession.
func (b *bot) training(intelligence bool, gain int) int {
	stat := b.me.Strength
	if intelligence {
		stat = b.me.Intelligent
	}
	crosses := func(goal int) bool { return stat < goal && stat+gain >= goal }
	value := min(20, max(0, b.GlobalTotal-b.GlobalProgress)*3) * gain
	if intelligence && b.GlobalProgress < 21 && stat < 20 {
		value += 15 * gain
		if crosses(15) || crosses(20) || b.GlobalProgress < 10 && crosses(18) {
			value += 100
		}
	}
	// Only the incremental points for the best tier can be earned at each event.
	for order, c := range competitions {
		if order <= b.GlobalProgress || (c.stat == "Intelligence") != intelligence {
			continue
		}
		previous := 0
		for _, tier := range c.tiers {
			if crosses(tier.minimum) {
				value += tier.points - previous
			}
			previous = tier.points
		}
	}
	for _, h := range b.Heroines {
		goal, final := h.Config.Strength, h.Config.Heart5Strength
		if intelligence {
			goal, final = h.Config.Intelligence, h.Config.Heart5Intelligence
		}
		heart := b.me.Hearts[h.ID]
		if heart == 1 && crosses(goal) {
			value += 80
		}
		if heart >= 2 && stat < final && (heart == 4 || b.canDate(h)) {
			value += 15 * gain
			if crosses(final) {
				value += 80
			}
		}
	}
	return value
}

func (b *bot) item(item string) int {
	for _, h := range b.Heroines {
		c := h.Config
		if item != c.Heart4Item {
			continue
		}
		if h.Partner == b.Actor && b.me.Hearts[h.ID] == 4 && b.Inventory[item] < h.Heart5ItemCount {
			return 260
		}
		if !b.canDate(h) {
			continue
		}
		if b.Inventory[item] >= c.Heart4ItemCount {
			if b.me.Hearts[h.ID] == 3 && b.Inventory[item] < c.Heart4ItemCount+h.Heart5ItemCount {
				return 65
			}
			continue
		}
		heart := b.me.Hearts[h.ID]
		if heart == 3 && b.Inventory[item]+1 == c.Heart4ItemCount {
			return 240
		}
		if heart >= 2 {
			return 85
		}
	}
	if item == "buku-nota" && b.GlobalProgress < 23 {
		return 15
	}
	return 0
}

func (b *bot) card() string {
	if b.Phase == "card-reveal" {
		if isNegativeBasicCard(b.PromptCardID) && b.has("card:reject") {
			return "card:reject"
		}
		return "card:accept"
	}
	return b.best(func(id string) int {
		if offers := b.OfferedEffects[id]; len(offers) > 0 {
			value := b.effectValue(offers[0])
			for _, effects := range offers[1:] {
				value = max(value, b.effectValue(effects))
			}
			return value
		}
		// Stored cards have no immediate effects. Value protection, extra
		// draws and Gate income over situational combat bonuses.
		switch strings.TrimPrefix(id, "card:pick:") {
		case "action-double-ticket":
			return 150
		case "action-kad-kebal", "action-peta-sekolah", "action-tukar-dorm":
			return 75
		case "action-kunci-pendua", "action-semangat-membara", "action-kasut-sukan":
			return 50
		case "action-walkie-talkie", "action-cuti-kecemasan":
			return 0
		}
		return 20
	})
}

func (b *bot) effectValue(effects []Effect) int {
	value := 0
	for _, e := range effects {
		switch e.Type {
		case "reputation":
			value += e.Amount
		case "reputation-percent":
			value += reputationChange(b.me.Reputation, e)
		case "intelligence", "strength":
			value += b.training(e.Type == "intelligence", e.Amount)
		case "inventory":
			value += b.item(e.Item) * e.Amount
		case "move":
			value += 20 + b.gate(b.me.Position, e.Amount) + e.Amount*2
		}
	}
	return value
}

func (b *bot) activityValue(id string) int {
	for _, a := range activities {
		if a.destination != strings.TrimPrefix(id, "activity:") {
			continue
		}
		if a.reward.Type == "inventory" {
			return b.item(a.reward.Item)
		}
		return b.training(a.reward.Type == "intelligence", a.reward.Amount)
	}
	return 0
}
