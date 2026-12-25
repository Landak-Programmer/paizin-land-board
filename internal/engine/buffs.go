package engine

const (
	YazMini    = "Adjust one die of the final throw by up to 1."
	YazMajor   = "Adjust one die of the final throw by up to 2."
	AlyaaMini  = "+5 attacking power, or +8 at sports locations."
	AlyaaMajor = "+15 attacking power, or +18 at sports locations. Fight entry and victory cost 35% of price, with at most 100 reputation in savings."
	RozeMini   = "Unowned properties cost 20% less, or 30% less at academic locations."
	RozeMajor  = "Earn an extra 3 usable reputation per owned location at turn end, or 6 for academic locations. Only this bonus is capped at 30."
	HoneyMini  = "Earn 25 usable reputation per natural double that grants another throw."
	HoneyMajor = "Dice differing by one grant an extra throw once per turn."
)

func alyaaBonus(p Player, loc Space) int {
	hearts := p.Hearts["alyaa"]
	if hearts < 3 {
		return 0
	}
	bonus := 5
	if hearts >= 5 {
		bonus = 15
	}
	if loc.Kind == "sports" {
		bonus += 3
	}
	return bonus
}

func (s State) rozePrice(actor, pos int) int {
	space := s.Locations[pos]
	cost := space.Price
	if s.Players[actor].Hearts["roze"] >= 3 {
		rate := 80
		if space.Kind == "academic" {
			rate = 70
		}
		cost = percentCost(cost, rate)
	}
	return cost
}

func (s State) conquestCost(actor, pos int) int {
	cost := s.rozePrice(actor, pos)
	for _, effect := range s.GlobalEffects {
		if effect.Type == "conquest-discount" {
			cost = percentCost(cost, 100-effect.Amount)
		}
	}
	return cost
}

func percentCost(price, rate int) int {
	return price/100*rate + (price%100*rate+99)/100
}

func (s State) propertyIncome(actor int) PropertyIncomeResult {
	income := PropertyIncomeResult{Player: actor}
	roze := s.Players[actor].Hearts["roze"] >= 5
	for pos, owner := range s.Owners {
		if owner != actor {
			continue
		}
		income.Amount += 5
		if roze {
			income.RozeBonus += 3
			if s.Locations[pos].Kind == "academic" {
				income.RozeBonus += 3
			}
		}
	}
	income.RozeBonus = min(income.RozeBonus, 30)
	income.Amount += income.RozeBonus
	return income
}
