# Game rules and decisions

## Turn rules

- Two players start on the first catalog location with 5 reputation, 10 Strength and 10 Intelligent. The host goes first.
- In **roll**, one fair six-sided die moves the active player clockwise, wrapping around the board. Each dice move draws from the eligible session catalog. Eligible types have weight 1 divided by one plus their game-wide draw count. Global cards follow their configured order once per game. An ineligible next global card waits until eligible. Heroine cards use their configured relative weights. Heroine and action cards can recur. Action cards use configured relative weights, defaulting to one. If no cards are eligible, skip the event. Passing or landing on Gate awards its bonus; effect movement does not trigger another landing event.
- An automatic card resolves immediately. A decision card enters **choose** and only the active seat may select one eligible option. No reroll or cancellation. After the card resolves, the active player may interact with the location where they landed. If the card moves them away, skip the location interaction.
- In **end**, the active player acknowledges the consequences. The last seat ends the round. After four equal rounds, score the game. Highest combined usable, claimable and non-usable reputation wins, including all tied leaders. **finished** accepts no commands.

## Location rules

An unowned location may be conquered by a player who can pay its full price in unused reputation. The player may instead end their turn. Landing on a location owned by another player offers a choice to pay the owner 10% of its price or fight. Percentage charges round up to a whole reputation point. If a loss or payment exceeds usable reputation, the player must surrender conquered locations of their choice, recovering the reputation paid to acquire each location until the loss is covered or no claimable locations remain. The recipient receives the full payment. Fighting requires usable reputation of at least 50% of the location price, rounded up. A fight win transfers ownership and pays that amount to the previous owner. A loss pays the owner 20% of the price, rounded up, triggering reconciliation if unpaid. The amount paid on a fight win becomes the location’s claimable surrender value. Previously acquired free locations have no claimable value. Conquest prerequisites also apply to fighting. Each location’s price comes from the location catalog.

Each nonzero movement action awards 20 usable reputation, including movement from card effects. Gate awards 200 usable reputation whenever a player passes or lands on it, including movement from card effects. Gate, DM, Grand Stand and Bilik Disiplin cannot be conquered. Bilik Paizin requires the player to own Rumah Paizin. Blok C is temporarily conquered like a normal location. Its planned requirement is two heroines of at least two stars. Bilik Disiplin is the jail location; jail mechanics remain undecided.

In a fight, each player's power is Strength plus Intelligence, with Intelligence doubled at academic locations and Strength doubled at sports locations. Neutral locations use both stats unchanged. Special locations cannot be fought over. The attacker wins on a roll of 1–100 at or below the chance, which is 45 plus twice the difference between attacker and defender power, limited to 15–85 percent.

## Shared resolution conventions

1. Evaluate card requirements on the actor at draw time. A decision needs a legal option. Option requirements apply to the chooser. Select self or all in seat order, filtering recipients by card requirements. Freeze decision targets until the choice. A heroine ID supplies context only.
2. Resolve each target's effects in list order before the next target. Later effects see earlier changes.
3. Usable reputation is spent first for losses and payments. Reputation paid to acquire a location is locked as claimable reputation and counts toward the final score while owned. Surrendering the location releases that reputation; other reputation is not claimable. Non-usable reputation cannot be spent or claimed. If all claimable locations are exhausted, the usable balance may be negative and reduces the final score. Requirements still gate optional actions.
4. Landing events and their choices are the card triggers. No automatic income, passive reactions or secondary event queues.

## Inventory

Each player starts with an empty private inventory. Card effects can add or remove item quantities. Inventory lasts until the game ends or the server restarts.

## Still undecided

- Define how heroine relationships affect Blok C’s planned requirement.


Decide ownership benefits, fight tuning, heroine reward effects, and whether disconnected players may time out or be replaced.

## Player setup

Before the first roll, each player selects an ability, a house, and a class from the game catalog. Both players may select the same options. Ability remains fixed for the game. On their turn before rolling, a player may change house or class without cost. The effects and contents of these catalogs remain undecided.

## Heroine progression framework

Configured heroine encounters advance friendship through Heart 3, with configured stats at Heart 2 and location kinds at Heart 3. House, class and location modifiers affect encounter weight only. Configured Date Invitation and Confession action cards enter the draw pool only when eligible. They are held in the existing private inventory and may be activated at the configured location kind in the location or end phase. A successful date permanently commits both participants; a confession advances that same relationship. Failed actions do not consume cards. Other friendships remain available. Romantic state is part of the game snapshot; inventory still clears on server restart or game end.

Mini and major rewards are marked unlocked at Hearts 3 and 5 respectively. Their effects and whether romantic activation consumes an additional action remain undecided and are not implemented.

Each newly reached heart with each heroine awards the player 100 non-usable reputation, except Heart 5, which awards 1,100. Non-usable reputation counts toward the final score but cannot be spent.

### Heroine requirements

| Heroine | Class | House | Heart 2 | Heart 4 item | Heart 5 |
| --- | --- | --- | --- | --- | --- |
| Yaz | Budi | Pahlawan | 15 Intelligence | 3 Pensil | 20 Intelligence |
| Alyaa | Usaha | Panglima | 15 Strength | 3 Bola | 20 Strength |
| Roze | Jaya | Pendekar | 15 Intelligence | 3 Buku Nota | 20 Intelligence |
| Honey | Maju | Pewira | 15 Strength | 3 Nasi Goreng | 20 Strength |

A successful date consumes the three required items and the Date Invitation. A confession also requires its card. Existing location restrictions remain in effect; the specific location types are undecided. Each shipped heroine has encounter weight 2, plus 1 for a matching class and 1 for a matching house. Stat increases and sources of these items are not yet implemented.
