# Game rules and decisions

## Turn rules

- Two players start on the first catalog location with 5 reputation, 10 Strength and 10 Intelligent. The host goes first.
- In **roll**, one fair six-sided die moves the active player clockwise, wrapping around the board. Each dice move draws from the eligible session catalog. Eligible types have weight 1 divided by one plus their game-wide draw count. Global cards follow their configured order once per game. An ineligible next global card waits until eligible. Heroine cards use their configured relative weights, and action cards are uniformly random. Heroine and action cards can recur. If no cards are eligible, skip the event. Passing or landing on Gate awards its bonus; effect movement does not trigger another landing event.
- An automatic card resolves immediately. A decision card enters **choose** and only the active seat may select one eligible option. No reroll or cancellation. After the card resolves, the active player may interact with the location where they landed. If the card moves them away, skip the location interaction.
- In **end**, the active player acknowledges the consequences. The last seat ends the round. After four equal rounds, score the game. Highest remaining reputation wins, including all tied leaders. **finished** accepts no commands.

## Location rules

An unowned location may be conquered by a player who can pay its full price in unused reputation. The player may instead end their turn. Landing on a location owned by another player offers a choice to pay the owner 10% of its price or fight. Percentage charges round up to a whole reputation point. If the player cannot pay, reconciliation is triggered and skipped for now. Fight is also skipped for now. Its future win transfers ownership for free, and its future loss charges 20% of the price, triggering reconciliation if unpaid. Each location’s price comes from the location catalog.

Gate awards 200 reputation whenever a player passes or lands on it, including movement from card effects. Gate, DM, Grand Stand and Bilik Disiplin cannot be conquered. Bilik Paizin requires the player to own Rumah Paizin. Blok C is temporarily conquered like a normal location. Its planned requirement is two heroines of at least two stars. Bilik Disiplin is the jail location; jail mechanics remain undecided.

## Shared resolution conventions

1. Evaluate card requirements on the actor at draw time. A decision needs a legal option. Option requirements apply to the chooser. Select self or all in seat order, filtering recipients by card requirements. Freeze decision targets until the choice. A heroine ID supplies context only.
2. Resolve each target's effects in list order before the next target. Later effects see earlier changes.
3. Reputation is an integer and cannot go below zero. Gate costs with requirements. An impossible payment aborts the entire command.
4. Landing events and their choices are the card triggers. No automatic income, passive reactions or secondary event queues.

## Inventory

Each player starts with an empty private inventory. Card effects can add or remove item quantities. Inventory lasts until the game ends or the server restarts.

## Still undecided

- Define heroine ownership and ratings before applying Blok C’s planned requirement.


Decide ownership benefits, affordability and debt, confrontation opponents and tuning, heroine interactions and exclusivity, and whether disconnected players may time out or be replaced.

## Player setup

Before the first roll, each player selects an ability, a house, and a class from the game catalog. Both players may select the same options. Ability remains fixed for the game. On their turn before rolling, a player may change house or class without cost. The effects and contents of these catalogs remain undecided.
