package engine

import "strings"

// BotCommand chooses only from the seat's projection. Ordered actions break
// ties, so neither hidden information nor the random cursor affects the pick.
func BotCommand(v View) string {
	if len(v.Actions) == 0 {
		return ""
	}
	if v.Phase == "setup" {
		// Spread bots across the available houses and classes.
		abilities := [...]string{"the-scholar", "high-roller", "the-athlete", "rich-kid"}
		for _, a := range v.Actions {
			if a.ID == "select:ability:"+abilities[v.Actor] {
				return a.ID
			}
		}
		return v.Actions[v.Actor%len(v.Actions)].ID
	}
	best := v.Actions[0].ID
	for _, a := range v.Actions {
		id := a.ID
		switch {
		case strings.HasPrefix(id, "romance:"), id == "reconcile:appeal",
			id == "move:double-ticket", id == "fight:retry", id == "basic:kunci-pendua",
			id == "choose:practice", id == "card:reject" && isNegativeBasicCard(v.PromptCardID):
			return id
		case id == "fight:reduce-loss", id == "basic:surat-kebenaran":
			best = id
		case strings.HasPrefix(id, "card:pick:") && !isNegativeBasicCard(strings.TrimPrefix(id, "card:pick:")):
			return id
		}
		if cost, ok := v.ConquestCosts[id]; ok {
			if previous, buying := v.ConquestCosts[best]; !buying || cost < previous {
				best = id
			}
		}
		if fight, ok := v.FightOffers[id]; ok && fight.Chance >= 50 && fight.Chance > v.FightOffers[best].Chance {
			best = id
		}
		if offer, ok := v.SurrenderOffers[id]; ok {
			// Use the smallest claim covering the debt, or the largest partial payment.
			previous := v.SurrenderOffers[best].Claim
			if previous < v.ReconciliationDebt && offer.Claim > previous ||
				offer.Claim >= v.ReconciliationDebt && offer.Claim < previous {
				best = id
			}
		}
	}
	return best
}
