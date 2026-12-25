package engine

import (
	"fmt"
	"slices"
	"strconv"
	"strings"
)

func (b *bot) direction() int {
	if b.Anticlockwise {
		return -1
	}
	return 1
}

func (b *bot) gate(start, distance int) int {
	for pos, loc := range b.Locations {
		if loc.ID == "gate" {
			return gateReward(start, pos, distance, len(b.Locations))
		}
	}
	return 0
}

// Value the destination before the unknown landing card. A compatible space
// at Heart 2 is especially valuable because it increases Meet's draw weight.
func (b *bot) landing(start, distance int, dice bool) int {
	pos := movementDestination(start, distance, len(b.Locations))
	loc := b.Locations[pos]
	value := b.gate(start, distance)
	if owner := b.Owners[pos]; owner >= 0 && owner != b.Actor {
		status := b.PropertyStatus[pos]
		payment := 0
		if !status.Flooded {
			payment = visitPayment(loc.Price, status.CompletedBlock, b.ActiveGlobalEffects)
		}
		net := b.transferValue(owner, -payment)
		if !status.Protected && loc.Kind != "special" && conquestRequirement(b.Locations, b.Owners, b.Players, b.Actor, pos) == "" {
			bonus := 0
			if b.PublicPassives[owner]["Geng Dorm"] > 0 {
				bonus = 8
			}
			f := previewFight(b.me, b.Players[owner], loc, b.ActiveGlobalEffects, status.CompletedBlock, bonus)
			if b.me.Reputation >= f.WinCost {
				net = max(net, b.fightValue(f, pos, false))
			}
		}
		value += net - b.transferValue(owner, 0)
	}
	if dice {
		switch loc.ID {
		case "library":
			value += b.training(true, 1)
		case "bilik-gym":
			value += b.training(false, 1)
		default:
			if item := landingItem(loc.ID); item != "" {
				value += b.item(item)
			}
		}
	}
	for _, h := range b.Heroines {
		c := h.Config
		matches := func(list []string) bool { return slices.Contains(list, loc.Kind) || slices.Contains(list, loc.ID) }
		switch b.me.Hearts[h.ID] {
		case 2:
			if matches(c.Heart3Locations) {
				value += 30 + b.focus(h)
			}
		case 3:
			if b.canDate(h) && b.Inventory[DateInvitation] > 0 && b.Inventory[c.Heart4Item] >= c.Heart4ItemCount && matches(c.Heart4Locations) {
				value += 130
			}
		case 4:
			if b.Inventory[Confession] > 0 && b.Inventory[c.Heart4Item] >= h.Heart5ItemCount && b.me.Intelligent >= c.Heart5Intelligence && b.me.Strength >= c.Heart5Strength && matches(c.Heart5Locations) {
				value += 450
			}
		}
	}
	return value
}

// Average over possible first throws without sampling the game's dice.
// Approximate extra throws with their mean distance.
func (b *bot) expectedRoll(start, dir int, single bool) int {
	total, n := 0, 0
	low, high := 1, 6
	if single {
		low, high = 0, 0
	}
	for a := 1; a <= 6; a++ {
		for d := low; d <= high; d++ {
			total += b.throwValue(start, dir, a, d)
			n++
		}
	}
	return total / n
}

func (b *bot) throwValue(start, dir, a, d int) int {
	distance := a + d
	if d != 0 && (a == d || b.me.Hearts["honey"] >= 5 && (a == d+1 || a == d-1)) {
		distance += 8
	}
	return b.landing(start, dir*distance, true) + distance*2
}

func (b *bot) movement() string {
	start, dir := b.me.Position, b.direction()
	if b.Phase == "first-throw" {
		a, d := b.Roll.Final[0], b.Roll.Final[1]
		if b.throwValue(start, dir, a, d)+14 < b.expectedRoll(start, dir, b.Roll.SingleDie) && b.has("roll:reroll") {
			return "roll:reroll"
		}
		return "roll:keep"
	}
	return b.best(func(id string) int {
		distance, bonus := b.Roll.Distance, 0
		switch id {
		case "move:kasut-sukan":
			distance += 3
			bonus = -18
		case "move:beg-berat":
			distance = max(1, distance-3)
			bonus = -14
		case "move:double-ticket":
			bonus = 200
		default:
			if strings.HasPrefix(id, "adjust:") {
				var die, face int
				fmt.Sscanf(id, "adjust:%d:%d", &die, &face)
				distance += face - b.Roll.Final[die]
			}
		}
		return b.landing(start, dir*distance, true) + bonus + distance*2
	})
}

func (b *bot) beforeRoll() string {
	if b.ActionCardUsed || !slices.ContainsFunc(b.Actions, func(a Action) bool { return strings.HasPrefix(a.ID, "basic:") }) {
		return "roll"
	}
	start, dir := b.me.Position, b.direction()
	normal := b.expectedRoll(start, dir, b.PendingGlobalSingleDie)
	// Keep the one-card allowance free for a likely Double Ticket.
	if b.Inventory["action-double-ticket"] > 0 && b.gate(start, dir*6) > 0 {
		return "roll"
	}
	return b.best(func(id string) int {
		switch id {
		case "roll":
			return 0
		case "basic:peta-sekolah":
			return b.expectedRoll(start, -dir, b.PendingGlobalSingleDie) - normal - 35
		case "basic:langkah-terancang":
			return b.expectedRoll(start, dir, true) - normal - 10
		case "basic:peluang-kedua":
			return 20
		case "basic:nasib-berganda":
			return 15
		}
		if !strings.HasPrefix(id, "basic:") {
			return -1
		}
		parts := strings.Split(id, ":")
		if len(parts) < 3 {
			return -1
		}
		target, _ := strconv.Atoi(parts[2])
		if parts[1] == "slow-and-steady" {
			return b.landing(start, dir*target, false) - normal - 25
		}
		// Keep the card allowance free until end for defensive plays.
		if parts[1] == "kawasan-larangan" {
			return -1
		}
		if parts[1] == "copy-homework" {
			switch parts[3] {
			case "key", "action-kad-kebal":
				return 38
			case "action-geng-dorm", "action-nama-baik":
				return 13
			}
			return -1
		}
		if b.PublicPassives[target]["Nama Baik"] > 0 {
			return -1
		}
		other := b.Players[target]
		pressure := 0
		if b.TotalReputation[target] == slices.Max(b.TotalReputation) {
			pressure = 12
		}
		switch parts[1] {
		case "tukar-dorm":
			return b.expectedRoll(other.Position, dir, b.PendingGlobalSingleDie) - normal - 25 + pressure
		case "ajak-sparring":
			return fightChance(b.me.Strength+b.me.Intelligent, other.Strength+other.Intelligent) - 55 + pressure/3
		case "sabotaj":
			if parts[3] == "key" || parts[3] == "action-kad-kebal" {
				return 5 + pressure
			}
		}
		return -1
	})
}
