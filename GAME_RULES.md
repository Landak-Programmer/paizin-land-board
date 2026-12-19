# Game rules and decisions

## Turn rules

- Four players start on the first catalog location with 5 reputation, 10 Strength and 10 Intelligent. The host goes first.
- In **roll**, throw two six-sided dice and accumulate their total. Natural doubles grant another throw before moving. Move clockwise by the accumulated distance and draw from the eligible session catalog once at the final location. Intermediate spaces have no card or property interaction. Eligible types have weight 1 divided by one plus their game-wide draw count. Global cards follow their configured order once per game. An ineligible next global card waits until eligible. Heroine cards use their configured relative weights. Heroine and action cards can recur. Action cards use configured relative weights, defaulting to one. If no cards are eligible, skip the event. Passing or landing on Gate awards its bonus; effect movement does not trigger another landing event.
- Three consecutive natural doubles cancel accumulated movement and send the player directly to Bilik Disiplin. Skip movement and Gate rewards, the card, property interaction and romantic actions. Previously earned Honey rewards and end-of-turn Roze income still apply. The player rolls normally from Bilik Disiplin on their next turn. If a custom board omits Bilik Disiplin, stay in place.
- An automatic card resolves immediately. A decision card enters **choose** and only the active seat may select one eligible option. No reroll or cancellation. After the card resolves, the active player may interact with the location where they landed. If the card moves them away, skip the location interaction.
- In **end**, the active player acknowledges the consequences. The last seat ends the round. After 25 equal rounds, score the game. Highest combined usable, claimable and non-usable reputation wins, including all tied leaders. **finished** accepts no commands.

## Location rules

An unowned location may be conquered by a player who can pay its full price in unused reputation. The player may instead end their turn. Landing on a location owned by another player offers a choice to pay the owner 10% of its price or fight. Percentage charges round up to a whole reputation point. If a loss or payment exceeds usable reputation, the player must surrender conquered locations of their choice, recovering each location’s claimable reputation until the loss is covered or no claimable locations remain. The recipient receives the full payment. Fighting requires usable reputation of at least 50% of the location price, rounded up. A fight win transfers ownership and pays that amount to the previous owner. A loss pays the owner 20% of the price, rounded up, triggering reconciliation if unpaid. On a fight win, the location’s existing claimable surrender value transfers to the new owner. Previously acquired free locations have no claimable value. Conquest prerequisites also apply to fighting. Each location’s price comes from the location catalog.

Each nonzero movement action awards 20 usable reputation, including movement from card effects. Gate awards 200 usable reputation whenever a player passes or lands on it, including movement from card effects. Gate, DM, Grand Stand and Bilik Disiplin cannot be conquered. Bilik Paizin requires ownership of Rumah Paizin; Bilik Saka requires ownership of Kolam Kura-kura. Blok C requires two distinct heroines at Heart 2 or higher. Ordinary landings on Bilik Disiplin have no additional penalty.

In a fight, each player's power is Strength plus Intelligence, with Intelligence doubled at academic locations and Strength doubled at sports locations. Neutral locations use both stats unchanged. Special locations cannot be fought over. The attacker wins on a roll of 1–100 at or below the chance, which is 45 plus twice the difference between attacker and defender power, limited to 15–85 percent.

When the same player owns Blok A, B, C, and D, visit payments and fight-loss payments for those blocks double after rounding. On a dice landing, Kantin, Koperasi, Court Basketball, Bilik Guru, and Bilik Saka award one Nasi Goreng, Pensil, Bola, Buku Nota, and Summon Khalid respectively, before the card resolves, regardless of ownership. On a dice landing, Bilik Gym awards 1 Strength and Library awards 1 Intelligent before the card resolves, regardless of ownership. The effect of Summon Khalid remains undecided.


## Shared resolution conventions

1. Evaluate card requirements on the actor at draw time. A decision needs a legal option. Option requirements apply to the chooser. Select self or all in seat order, filtering recipients by card requirements. Freeze decision targets until the choice. A heroine ID supplies context only.
2. Resolve each target's effects in list order before the next target. Later effects see earlier changes.
3. Usable reputation is spent first for losses and payments. A location’s claimable reputation counts toward its owner’s final score and transfers with ownership. Surrendering the location releases that reputation; other reputation is not claimable. Non-usable reputation cannot be spent or claimed. If all claimable locations are exhausted, the usable balance may be negative and reduces the final score. Requirements still gate optional actions.
4. Landing events and their choices are the card triggers. The scheduled heroine effects below are resolved inside the turn.

## Inventory

Each player starts with an empty private inventory. Card effects can add or remove item quantities. Inventory lasts until the game ends and survives server restarts.

## Basic Action cards

The shipped catalog contains 50 weighted basic Action cards. Landing uses the existing category selection and weighted Action draw. There is no starting hand or extra draw at Gate. Instant cards resolve immediately, passive cards are stored and activate automatically, and usable cards are stored until their owner chooses a legal action. Storage and duplicate counts have no game-imposed cap. Each activation or passive trigger consumes one copy. Each player may use one manually activated basic card on their turn. Romantic actions and automatic passive triggers do not consume this allowance. A failed command consumes nothing. An intercepted hostile card and its blocking Nama Baik each consume one copy. Passives and their counts are public. Usable cards are private, though their total count is public.

The 18 instant cards include movement, fixed or percentage reputation changes, and permanent Strength and Intelligence increases. Percentage changes use positive usable reputation, rounded down, capped at 500. Negative reputation uses ordinary reconciliation. Stat gains last for the match and apply to future combat and heroine requirements. Temporary combat stats do not affect heroine requirements. Card movement awards movement and Gate reputation under the existing rules. It does not create a new landing event and moving away skips the original location interaction.

Kad Kebal cancels the next negative basic card. Surat Doktor prevents the three-doubles punishment and includes the third throw in movement. Geng Dorm adds eight defending power to the next attack on the owner's property, including a retry. Nama Baik blocks one hostile Action effect. One passive copy is consumed per trigger.

Before rolling, players can skip movement, choose one die or a fixed distance, reverse their roll direction, trade positions, spar, sabotage or copy a public effect, inspect an opponent's usable cards, reserve an Action draw modifier, protect an owned property or arm Kunci Pendua. A fixed distance does not roll dice or award dice-landing item and stat rewards; it still awards movement and Gate reputation and resolves the landing card and location interaction. Swapping positions does not award movement or trigger landings. Sparring uses neutral power and transfers 50 reputation from loser to winner. Walkie Talkie reveals only a snapshot of usable card names and quantities to the user. Kunci Pendua prevents the next successful takeover without a victory payment. Kawasan Larangan prevents attacks until the owner's next turn, while payment remains available.

Second Chance can replace the first dice throw before its consequences. Kasut Sukan and Beg Berat adjust the final movement distance by three, with a minimum of one. Double Ticket adds 200 to the first Gate award on that movement. Peluang Kedua offers two distinct eligible basic cards, while Nasib Berganda resolves two sequentially. These extra draws exclude the three card-manipulation cards and do not increment the category count again. A reserved card is retained when no eligible basic draw occurs. Buang Sial can discard a revealed basic card after mandatory Kad Kebal protection.

At a location, Kabel Kuat applies a 25% discount after existing conquest discounts, rounded up. Sijil Penyertaan subtracts 50 after other discounts, with a minimum price of zero. Actual payment is the claimable value. Surat Kebenaran bypasses the property payment. Senior Backup adds eight attack power. Energy Drink and Nota Bocor add five temporary Strength or Intelligence before location multipliers. Hak Istimewa lowers attack eligibility to 30% of the original price, without changing the victory payment. After a loss, Semangat Membara retries once using the same power and a fresh roll, while Bendera Putih halves the loss payment, rounded up. Only the final outcome is settled. Surat Rayuan reduces a pending debt by up to 100 before surrender. An inactive debtor may use one copy during that debt without spending their next turn's allowance.

## Still undecided


Decide ownership benefits, fight tuning and whether disconnected players may time out or be replaced.

## Player setup

Before the first roll, each player selects an ability, a house, and a class from the game catalog. Players may select the same options. Ability remains fixed for the game. On their turn before rolling, a player may change house or class without cost. The effects and contents of these catalogs remain undecided.

## Heroine progression framework

Configured heroine encounters advance friendship through Heart 3, with configured stats at Heart 2 and location kinds or IDs at Heart 3. House, class and location modifiers affect encounter weight only. Configured Date Invitation and Confession action cards enter the draw pool only when eligible. They are held in the existing private inventory and may be activated at a configured location kind or ID in the location or end phase. A successful date permanently commits both participants; a confession advances that same relationship. Failed actions do not consume cards. Other friendships remain available. Romantic state is part of the game snapshot; inventory clears on game end.

Heart 3 friendship buffs stack, and Heart 5 adds one exclusive romantic buff. Yaz and Alyaa upgrade their mini buffs at Heart 5. Effects apply from the next eligible action.

| Heroine | Heart 3 | Heart 5 |
| --- | --- | --- |
| Yaz | Keep the final throw or change one die by up to 1 within 1–6. | Increase the adjustment to 2. The natural throw still determines all extra throws. |
| Alyaa | Add 5 attacking power, or 8 at sports locations. | Add 15 attacking power, or 18 at sports locations. Fight eligibility and victory payment use 35% of price rounded up, with savings capped at 100 relative to the normal cost. |
| Roze | Pay 80% on unowned locations, or 70% on academic locations, rounded up. Record the actual purchase payment as the claimable value. | Earn 3 usable reputation per owned property at turn end, doubled for academic properties and capped at 30. |
| Honey | Earn 25 usable reputation per natural double that grants another throw. | Numbers differing by one on a natural throw grant another throw once per turn and reset the doubles streak. |

Each newly reached heart with each heroine awards the player 100 non-usable reputation, except Heart 5, which awards 1,100. Non-usable reputation counts toward the final score but cannot be spent.

### Heroine requirements

| Heroine | Class | House | Heart 2 | Heart 4 item | Heart 5 |
| --- | --- | --- | --- | --- | --- |
| Yaz | Budi | Pahlawan | 15 Intelligence | 3 Pensil | 20 Intelligence |
| Alyaa | Usaha | Panglima | 15 Strength | 3 Bola | 20 Strength |
| Roze | Jaya | Pendekar | 15 Intelligence | 3 Buku Nota | 20 Intelligence |
| Honey | Maju | Pewira | 15 Strength | 3 Nasi Goreng | 20 Strength |

A successful date consumes the three required items and the Date Invitation. A confession also requires its card. For Hearts 3, 4 and 5, Alyaa uses academic locations and Dobi; Honey uses academic locations and Bilik Band; Roze uses sports locations and Dataran Perhimpunan; Yaz uses sports locations and Bilik Kaunseling. Each shipped heroine has encounter weight 2, plus 1 for a matching class and 1 for a matching house. Stat increases and item sources are listed in the location rules. Basic Action cards can also increase stats.
