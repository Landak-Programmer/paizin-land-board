# Game rules and decisions

## Established direction

Players take turns moving by dice around a school board. Reputation is both spendable and a victory metric. Spaces can change owners. Players have stats, abilities and mutable house and class affiliations. Personal, global and heroine events, probabilistic confrontations, competition for heroine interactions and a concluding event are part of the design. Wealth and ownership should not imply overwhelming advantages.

## Provisional playable rules

These choices make a complete session testable. They are open to design revision.

- Two seats start at the gate with 5 reputation. The host goes first. House and class are affiliations only.
- In **roll**, one fair six-sided die moves the active player clockwise, wrapping around the board. Each dice move draws from the eligible session catalog. Eligible types have weight 1 divided by one plus their game-wide draw count. Global cards follow their configured order once per game. An ineligible next global card waits until eligible. Heroine cards use their configured relative weights, and action cards are uniformly random. Heroine and action cards can recur. If no cards are eligible, skip the event. No pass bonus or chained landing from effect movement.
- An automatic card resolves immediately. A decision card enters **choose** and only the active seat may select one eligible option. No reroll or cancellation. After the card resolves, the active player may interact with the location where they landed. If the card moves them away, skip the location interaction.
- In **end**, the active player acknowledges the consequences. The last seat ends the round. After four equal rounds, Graduation resolves for everyone before scoring. Highest remaining reputation wins, including all tied leaders. **finished** accepts no commands.

## Location rules

An unowned location may be conquered by a player who can pay its full price in unused reputation. The player may instead end their turn. Landing on a location owned by another player offers a choice to pay the owner 10% of its price or fight. Percentage charges round up to a whole reputation point. If the player cannot pay, reconciliation is triggered and skipped for now. Fight is also skipped for now. Its future win transfers ownership for free, and its future loss charges 20% of the price, triggering reconciliation if unpaid. The shipped location price is provisionally 5 reputation.

## Shared resolution conventions

1. Evaluate card requirements on the actor at draw time. A decision needs a legal option. Option requirements apply to the chooser. Select self or all in seat order, filtering recipients by card requirements. Freeze decision targets until the choice. A heroine ID supplies context only.
2. Resolve each target's effects in list order before the next target. Later effects see earlier changes. The last affiliation assignment wins.
3. Reputation is an integer and cannot go below zero. Gate costs with requirements. An impossible payment aborts the entire command.
4. Setup abilities, landing events, choice consequences and the final event are the only triggers. No automatic income, passive reactions or secondary event queues.

## Still undecided

Confirm seat count and order, dice, board layout, starting values, round limit, final event and tie breaks. Decide purchase and challenge rules, ownership benefits, affordability and debt, stat caps, stacking limits, ability timing, affiliation effects and transfer triggers. Decide confrontation opponents and probability tuning. Mina's festival demonstrates a heroine card only. Rival interactions, priority, exclusivity and rewards await design. Also decide whether disconnected players may time out or be replaced.
