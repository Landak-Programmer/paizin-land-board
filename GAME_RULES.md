# Game rules and decisions

## Turn rules

Solo play fills three seats with bots. A multiplayer host can add or remove bots in open seats and explicitly starts setup when all four seats are full. Players can edit their new student profile until they confirm it. Humans keep their seats in join order. Bots complete setup and make decisions under the same rules as human players. The same seat view gives the same bot decision. Dice and card draws still use the game's seed.

Play is asynchronous. Players can take turns at different times. If a player disconnects, any decision that requires their input waits until they return. There is no turn timeout, automatic skip or player replacement. From setup onward, three human participants can vote to abandon the game without a winner. **Provisional for bot games** — if fewer than three humans are playing, all humans must approve. Bots never vote. Players may withdraw approval. The next accepted gameplay command clears all outstanding approvals.

- Four players start on the first catalog location with 50 usable reputation, 10 Strength and 10 Intelligent. The host goes first.
- In **roll**, throw two six-sided dice and accumulate their total. Natural doubles grant another throw before moving. Move clockwise by the accumulated distance and draw from the eligible session catalog once at the final location. Intermediate spaces have no card or property interaction. Eligible types have weight 64 for Action, 81 for Heroine and 25 for Global, each divided by one plus its game-wide draw count. The Global calendar uses scheduled events at fixed Global draw numbers and random events selected without replacement within their assigned intervals. A Heroine draw selects a heroine first, then one encounter. Heroine and action cards can recur. Action cards use configured relative weights, defaulting to one. If no cards are eligible, skip the event. Passing or landing on Gate awards its bonus; effect movement does not trigger another landing event.
- Three consecutive natural doubles cancel accumulated movement and send the player directly to Bilik Disiplin. Skip movement and Gate rewards, the card, property interaction and romantic actions. Previously earned Honey rewards and end-of-turn location income still apply. The player rolls normally from Bilik Disiplin on their next turn. If a custom board omits Bilik Disiplin, stay in place.
- An automatic card resolves immediately. A decision card enters **choose** and only the active seat may select one eligible option. No reroll or cancellation. After the card resolves, the active player may interact with the location where they landed. If the card moves them away, skip the location interaction. A Global relocation skips the interaction even if the active player returns to the same position.
- In **end**, the active player acknowledges the consequences. The last seat ends the round. Habis Sekolah ends the game immediately when Global event 25 is drawn, even if the round is incomplete. Highest combined usable, claimable and non-usable reputation wins, including all tied leaders. **finished** accepts no commands.

### Aktiviti Masa Lapang

Global draws 5, 10, 15 and 20 each unlock one free-time choice for every student. The student who draws the event chooses after resolving the landing, before ending their turn. Each other student chooses at the end of their next turn, even if the Global counter has advanced. Draw 25 ends the game immediately. Each student gets four choices per match.

Each activity grants only the listed reward. The token stays on its original space and the activity triggers no landing, draw, payment or Gate reward. A heroine activity gives one item and never grants a heart. Eligible dates and confessions may use that item immediately, subject to the usual location and other requirements.

| Activity | Reward |
|---|---|
| Library | +1 permanent Intelligence |
| Bilik Gym | +1 permanent Strength |
| Bilik Kaunseling (Yaz) | 1 Pensil |
| Dobi (Alyaa) | 1 Bola |
| Dataran Perhimpunan (Roze) | 1 Buku Nota |
| Bilik Band (Honey) | 1 Nasi Goreng |

## Global school calendar

Each match draws 25 Global events. Eleven scheduled events occur at the stated Global draw numbers. Fourteen other events are selected without replacement from the eligible random pools. Habis Sekolah ends play immediately before any remaining property interaction or end-of-turn income. Players may have taken unequal numbers of turns.

Competitions randomly select one represented house or class unless the event specifies the highest average permanent stat. All group members receive the stated reward. Ties are resolved randomly. Players may change house or class before rolling.

Global relocation does not trigger another landing, movement rewards, Gate rewards, or a property interaction. Cuti Pertengahan Tahun explicitly awards 200 reputation. Global events bypass Basic Action card protections. Transferred usable cards are selected by physical copy and exchanged simultaneously. Names are visible to the sender and recipient.

Temporary effects coexist and expire immediately before the specified scheduled event. Global discounts apply after Roze's discount and before personal Action discounts, rounding up at each percentage step. Hari Kantin multiplies the ordinary visit payment after the block bonus. Banjir Kilat suspends the chosen locations' visit payments. Jalan Ditutup reverses ordinary movement, while Peta Sekolah toggles it again.

Farewell grants 0, 10, 25, 50, 75 or 100 non-usable reputation for each heroine at Heart 0 through 5. Final examination romance benefits retain stat, item, relationship and normal activation-phase requirements. The usual location requirement for romantic actions is lifted until Habis Sekolah.

### Scheduled events

| Global draw | Event | Effect |
|---:|---|---|
| 1 | Perhimpunan Pertama | Everyone receives a random usable Action card. |
| 4 | Larian Jalan Raya | A random house gains 150 reputation and 1 Strength per member. |
| 7 | Hari Sukan Tahunan | The house with the highest average Strength gains 275 reputation and an Energy Drink per member. |
| 10 | Peperiksaan Pertengahan Tahun | Intelligence 18 or higher gains 200 reputation and Nota Bocor. Intelligence 15–17 gains 100 reputation. Others receive one Buku Nota. |
| 13 | Cuti Pertengahan Tahun | Everyone moves to Gate and gains 200 reputation. |
| 15 | Pertandingan Akademik Antara Sekolah | Individual academic awards. |
| 16 | Hari Kantin | Property visit payments double until the final examination. |
| 19 | Kejohanan Sukan Antara Sekolah | Individual sports awards. |
| 21 | Peperiksaan Akhir Tahun | Intelligence 20 or higher gains 250 reputation, 15–19 gains 100. The best class gains 150 and Kad Kebal. Eligible players receive missing romantic cards and may use romantic actions anywhere until school ends. |
| 24 | Majlis Perpisahan | Gain non-usable reputation for each heroine friendship. |
| 25 | Habis Sekolah | School ends immediately and final standings are calculated. |

### Individual school awards

Before the scheduled event applies its other effects, every student earns the highest tier reached using permanent stats. Each result grants the listed non-usable reputation once, independently of house, class, previous awards and other students. Teacher’s Pet does not multiply these awards. There is no cumulative cap.

| Draw | Stat | Tiers and reputation |
|---|---|---|
| 4 | Strength | 12 Pelari Berpotensi +50, 15 Atlet Harapan +100 |
| 7 | Strength | 13 Atlet Rumah Sukan +100, 16 Wakil Sekolah +200 |
| 10 | Intelligence | 15 Pelajar Rajin +50, 18 Pelajar Harapan +100 |
| 15 | Intelligence | 17 Wakil Akademik Sekolah +100, 20 Johan Pertandingan Akademik +200 |
| 19 | Strength | 16 Atlet Daerah +150, 18 Wakil Daerah +300, 20 Wakil Negeri +500 |
| 21 | Intelligence | 20 Pelajar Cemerlang +150, 22 Pelajar Terbilang +300, 24 Straight A +500 |

### Random events

Scheduled competitions take priority at 15 and 19. The 14–15 pool supplies only draw 14, and the 17–20 pool supplies draws 17, 18 and 20.

| Event | Global draw range | Effect |
|---|---|---|
| Pendaftaran Kelab | 2–3 | Each player randomly gains 2 Strength or 2 Intelligence. |
| Pembahagian Alat Tulis | 2–3 | Everyone receives two Pensil and one Buku Nota. |
| Gotong-Royong Perdana | 2–3 | Everyone gains 1 Strength and 50 reputation. |
| Sesat Cari Kelas | 2–3 | Everyone moves to a random academic location. |
| Pemeriksaan Uniform | 2–3 | Everyone receives Nama Baik. |
| Pertandingan Kelas Terbersih | 2–3 | A random class receives Kabel Kuat and Sijil Penyertaan per member. |
| Latihan Rumah Sukan | 5–6 | Everyone gains 2 Strength and one Bola. |
| Pertandingan Tarik Tali | 5–6 | A random house receives Energy Drink and Senior Backup per member. |
| Kecederaan Semasa Latihan | 5–6 | Each player uses one die on their next ordinary roll. |
| Kejohanan Bola Keranjang | 5–6 | Everyone gains 1 Strength and one Bola. |
| Semangat Kesukanan | 5–6 | Attackers gain 5 power until Hari Sukan Tahunan. |
| Perbarisan Rumah Sukan | 5–6 | A random house receives Kasut Sukan and Double Ticket per member. |
| Kelas Tambahan | 8–9 | Everyone gains 2 Intelligence. |
| Soalan Bocor | 8–9 | A random class gains 1 Intelligence and Nota Bocor per member. |
| Study Group | 8–9 | Gain 1 Intelligence per classmate, up to 2. |
| Cikgu Tak Masuk Kelas | 8–9 | Everyone receives Langkah Terancang. |
| Lawatan Perpustakaan | 8–9 | Everyone moves to Library and gains 1 Intelligence. |
| Pertandingan Debat | 8–9 | A random class receives two random usable Action cards per member. |
| Spot Check | 11–12 | Everyone loses one random usable Action card if they have one. |
| Jualan Buku Terpakai | 11–12 | Gain 40 reputation per Buku Nota, up to 120. Keep the books. |
| Pertukaran Hadiah | 11–12 | Everyone passes one random usable Action card clockwise. |
| Kem Motivasi | 11–12 | Everyone gains 1 Strength and 1 Intelligence. |
| Pemeriksaan Asrama | 11–12 | Everyone receives Surat Doktor. |
| Program Mentor Mentee | 11–12 | Advance one random eligible friendship by one heart, up to Heart 3. |
| Blackout Asrama | 14–15 | Players randomly exchange board positions. |
| Sambutan Hari Guru | 14–15 | Owned locations are protected from takeover until Hari Kantin. |
| Pergaduhan Besar | 14–15 | Everyone moves to Bilik Disiplin. |
| Surat Cinta Tersebar | 14–15 | Eligible players receive a Date Invitation if they do not hold one. |
| Hari Tanpa Kerja Rumah | 14–15 | Everyone receives Second Chance. |
| Pertandingan Menghias Kelas | 14–15 | A random class receives a random passive Action card per member. |
| Latihan Intensif | 17–20 | Everyone gains 2 Strength. |
| Riadah Petang | 17–20 | Everyone gains 1 Strength and one Bola. |
| Kem Sukan | 17–20 | Everyone gains 1 Strength. Members of a random house gain 1 additional Strength. |
| Jualan Murah | 17–20 | Unowned locations cost 30% less until the final examination. |
| Pertandingan Memasak | 17–20 | A random class receives three Nasi Goreng per member. |
| Cabutan Bertuah | 17–20 | Each player randomly receives a passive, two usable cards, or 200 reputation. |
| Pengunjung VIP | 17–20 | Gain 30 reputation per owned location, up to 300. |
| Banjir Kilat | 17–20 | Three random locations collect no visit payments until the final examination. |
| Jalan Ditutup | 17–20 | Movement is anticlockwise until the final examination. |
| Rompakan Locker | 17–20 | Everyone passes one random usable Action card anticlockwise. |
| Pertandingan Kawad Kaki | 17–20 | A random house receives Geng Dorm and Kunci Pendua per member. |
| Karnival Sains | 17–20 | A random class gains 2 Intelligence and one Buku Nota per member. |
| Sambutan Hari Kemerdekaan | 17–20 | A random class receives two random usable Action cards per member. |
| Minggu Ulang Kaji | 17–20 | Everyone gains 1 Intelligence and one Pensil. |
| Pemulangan Buku Teks | 22–23 | Gain 50 reputation per Buku Nota, up to 200. Keep the books. |
| Kenangan Bersama | 22–23 | Receive one required item per heroine at Heart 3 or higher. |
| Anugerah Pelajar Harapan | 22–23 | The lowest-scoring players receive two random usable cards and 150 reputation. |
| Jualan Akhir Tahun | 22–23 | Unowned locations cost 50% less until Majlis Perpisahan. |
| Pengakuan Terakhir | 22–23 | Eligible players receive a Confession card if they do not hold one. |
| Sesi Bergambar | 22–23 | Advance one random eligible friendship by one heart, up to Heart 3. |

## Location rules

At the end of each personal turn, the active player earns 5 usable reputation for every location they currently own, including locations acquired that turn. This income has no cap and requires no visit. Roze’s Heart 5 bonus stacks separately. Landing rewards go to the visiting player regardless of ownership.

An unowned location may be conquered by a player who can pay its full price in unused reputation. The player may instead end their turn. Landing on a location owned by another player offers a choice to pay the owner 10% of its price or fight. Percentage charges round up to a whole reputation point. If a loss or payment exceeds usable reputation, the player must surrender conquered locations of their choice, recovering each location’s claimable reputation until the loss is covered or no claimable locations remain. The recipient receives the full payment. Fighting requires usable reputation of at least 50% of the location price, rounded up. A fight win transfers ownership and pays that amount to the previous owner. A loss pays the owner 20% of the price, rounded up, triggering reconciliation if unpaid. On a fight win, the location’s existing claimable surrender value transfers to the new owner. Previously acquired free locations have no claimable value. Conquest prerequisites also apply to fighting. Each location’s price comes from the location catalog.

Each nonzero movement action awards 20 usable reputation, including movement from card effects. Gate awards 200 usable reputation whenever a player passes or lands on it, including movement from card effects. Global relocation has the separate rules above. Gate, DM, Grand Stand and Bilik Disiplin cannot be conquered. Bilik Paizin requires ownership of Rumah Paizin; Bilik Saka requires ownership of Kolam Kura-kura. Blok C requires two distinct heroines at Heart 2 or higher. Ordinary landings on Bilik Disiplin have no additional penalty.

In a fight, each player's power is Strength plus Intelligence, with Intelligence doubled at academic locations and Strength doubled at sports locations. Neutral locations use both stats unchanged. Special locations cannot be fought over. The attacker wins on a roll of 1–100 at or below the chance, which is 45 plus twice the difference between attacker and defender power, limited to 15–85 percent. Fight balancing is planned for the final stage of development.

When the same player owns Blok A, B, C, and D, visit payments and fight-loss payments for those blocks double after rounding. On a dice landing, Kantin, Koperasi, Court Basketball, Bilik Guru, and Bilik Saka award one Nasi Goreng, Pensil, Bola, Buku Nota, and Summon Kamal respectively, before the card resolves, regardless of ownership. On a dice landing, Bilik Gym awards 1 Strength and Library awards 1 Intelligent before the card resolves, regardless of ownership. The effect of Summon Kamal remains undecided.


## Shared resolution conventions

1. Evaluate card requirements on the actor at draw time. A decision needs a legal option. Option requirements apply to the chooser. Select recipients in seat order, filtering by card requirements. Global competitions use the group rules above. Freeze decision targets until the choice.
2. Resolve each target's effects in list order before the next target. Later effects see earlier changes.
3. Usable reputation is spent first for losses and payments. A location’s claimable reputation counts toward its owner’s final score and transfers with ownership. Surrendering the location releases that reputation; other reputation is not claimable. Non-usable reputation cannot be spent or claimed. If all claimable locations are exhausted, the usable balance may be negative and reduces the final score. Requirements still gate optional actions.
4. Landing events and their choices are the card triggers. The scheduled heroine effects below are resolved inside the turn.

## Inventory

Each player starts with an empty private inventory. Card effects can add or remove item quantities. Inventory lasts until the game ends and survives server restarts.

## Basic Action cards

The shipped catalog contains 50 weighted basic Action cards. Landing uses the existing category selection and weighted Action draw. There is no starting hand or extra draw at Gate. Instant cards resolve immediately, passive cards are stored and activate automatically, and usable cards are stored until their owner chooses a legal action. Storage and duplicate counts have no game-imposed cap. Each activation or passive trigger consumes one copy. Each player may use one manually activated basic card on their turn. Romantic actions and automatic passive triggers do not consume this allowance. A failed command consumes nothing. An intercepted hostile card and its blocking Nama Baik each consume one copy. Passives and their counts are public. Usable cards are private, though their total count is public.

The 18 instant cards include movement, fixed or percentage reputation changes, and permanent Strength and Intelligence increases. Percentage changes use positive usable reputation, rounded down, capped at 500. Negative reputation uses ordinary reconciliation. Stat gains last for the match and apply to future combat and heroine requirements. Temporary combat stats do not affect heroine requirements. Card movement awards movement and Gate reputation under the existing rules. It does not create a new landing event and moving away skips the original location interaction.

Kad Kebal cancels the next negative basic card. Surat Doktor prevents the three-doubles punishment and includes the third throw in movement. Geng Dorm adds eight defending power to the next attack on the owner's property, including a retry. Nama Baik blocks one hostile Action effect. One passive copy is consumed per trigger.

Before rolling, players can skip movement, choose one die or a fixed distance, reverse their roll direction, trade positions, spar, sabotage or copy a public effect, inspect an opponent's usable cards, reserve an Action draw modifier, protect an owned property or arm Kunci Pendua. Slow and Steady follows the current movement direction, including Jalan Ditutup. A fixed distance does not roll dice or award dice-landing item and stat rewards; it still awards movement and Gate reputation and resolves the landing card and location interaction. Swapping positions does not award movement or trigger landings. Ajak Sparring uses only each player's permanent Strength plus Intelligence. The challenger has a 45% base chance, adjusted by two percentage points per point of power difference and limited to 15–85%. Location multipliers, Alyaa, Semangat Kesukanan, Geng Dorm and combat consumables do not apply. The loser pays the winner 50 reputation. Walkie Talkie reveals only a snapshot of usable card names and quantities to the user. Kunci Pendua prevents the next successful takeover without a victory payment. Kawasan Larangan prevents attacks until the owner's next turn, while payment remains available. Sabotaj can remove personal protection even during Sambutan Hari Guru. Global protection remains in force and cannot itself be targeted.

Second Chance lets the player reroll the first throw once before resolving it. Reroll both dice normally or one die under Kecederaan Semasa Latihan. The replacement throw is mandatory and normal adjustment rules still apply. Kasut Sukan and Beg Berat adjust the final movement distance by three, with a minimum of one. Double Ticket adds 200 to the first Gate award on that movement. Peluang Kedua offers two distinct eligible basic cards, while Nasib Berganda resolves two sequentially. These extra draws exclude the three card-manipulation cards and do not increment the category count again. A reserved card is retained when no eligible basic draw occurs. Buang Sial can discard a revealed basic card after mandatory Kad Kebal protection.

At a location, Kabel Kuat applies a 25% discount after existing conquest discounts, rounded up. Sijil Penyertaan subtracts 50 after other discounts, with a minimum price of zero. Actual payment is the claimable value. Surat Kebenaran bypasses the property payment. Senior Backup adds eight attack power. Energy Drink and Nota Bocor add five temporary Strength or Intelligence before location multipliers. Hak Istimewa lowers attack eligibility to 30% of the original price, without changing the victory payment. After a loss, Semangat Membara retries once using the same power and a fresh roll, while Bendera Putih halves the loss payment, rounded up. Only the final outcome is settled. Surat Rayuan reduces a pending debt by up to 100 once per debt. With no claimable locations left, the debtor can accept the remaining debt and keep the card. A settled negative balance cannot be appealed again. Only a new shortfall can be appealed. An inactive debtor may use one copy during that debt without spending their next turn's allowance.

## Player setup

Before the first roll, each player selects an ability, a house, and a class from the game catalog. Players may select the same options. Ability remains fixed for the game. On their turn before rolling, a player may change house or class without cost. The shipped abilities are The Scholar (5 Strength, 15 Intelligence), The Athlete (15 Strength, 5 Intelligence), Rich Kid (+300 starting usable reputation), High Roller (twice on the initial movement throw, retain the higher total), King of the Hill (+8 defending power), School Bully (+8 attacking power), Comeback Kid (+1 to each permanent stat per finalized attacking property loss, up to five), Teacher's Pet (+50% on positive direct usable Global rewards after caps, rounded down), Social Butterfly (first Meet reaches Heart 2, friendship capped at Heart 3), and One and Only (choose a heroine, triple her selection weight, require 12 for Heart 2, one item for a date and two more items plus 17 for Heart 5, which awards 900). One and Only can romance only the chosen heroine, while other players may pursue her. Its benefits persist if she becomes committed to another player. Social Butterfly cannot romance. Combat ability bonuses apply after location multipliers and do not apply to sparring.

## Heroine progression framework

Each heroine has a base selection weight of 2, plus 1 for matching class and 1 for matching house. At exactly Heart 2, add 10 if the player's current location qualifies for Heart 3. If that heroine is selected here, always resolve Meet. Otherwise select one encounter using the relative weights below. Only the original category draw increments the draw count.

| Current relationship | Meet | Ordinary | Item | Special | Romantic |
|---|---:|---:|---:|---:|---:|
| Hearts 0–2 | 70 | 10 | 10 | 10 | 0 |
| Hearts 3–4, eligible | 10 | 6 | 6 | 6 | 42 |
| Hearts 3–4, unavailable | 10 | 6 | 6 | 6 | 0 |
| Heart 5 | 25 | 25 | 25 | 25 | 0 |

Only Meet advances friendship in this deck. It grants one heart automatically through Heart 3 when requirements are met. Otherwise choose +2 to the heroine's required stat or one matching item. Do not recheck advancement after the choice. Global friendship events still grant one eligible advancement without a consolation choice.

Ordinary encounters offer +2 to the relevant permanent stat or 50 usable reputation. Item encounters give one matching item and 20 usable reputation. Other choices follow normal payment and movement rules. Each Heroine card grants at most one item.

| Heroine | Ordinary | Item | Special and choices |
|---|---|---|---|
| Yaz | Teka-Teki Yaz | Kotak Pensil | Jalan Rahsia — move forward 3 or gain 1 Intelligence |
| Alyaa | Latihan Bersama | Latihan Bola Keranjang | Cabaran Alyaa — pay 50 usable reputation for 3 Strength or gain 1 Strength free |
| Roze | Study Group | Nota Peribadi | Projek Keusahawanan — gain 80 reputation or 1 Intelligence and 1 Buku Nota |
| Honey | Jogging Petang | Belanja Makan | Jom Jalan-Jalan — move forward 4 or gain 1 Strength and 1 Nasi Goreng |

Date Invitation enters the selected heroine's pool at Heart 3 if both participants are uncommitted. Confession enters at Heart 4 with the player's partner. Exclude a romantic card already held. A draw stores one generic card privately. Activation is manual during location or end and leaves the Basic Action allowance intact. A date with any eligible heroine permanently commits both participants. Only that partner can confess. Failed activations consume nothing. Other friendships remain available. Inventory clears on game end.

Heart 3 friendship buffs stack, and Heart 5 adds one exclusive romantic buff. Yaz and Alyaa upgrade their mini buffs at Heart 5. Effects apply from the next eligible action.

| Heroine | Heart 3 | Heart 5 |
| --- | --- | --- |
| Yaz | Keep the final throw or change one die by up to 1 within 1–6. | Increase the adjustment to 2. The natural throw still determines all extra throws. |
| Alyaa | Add 5 attacking power, or 8 at sports locations. | Add 15 attacking power, or 18 at sports locations. Fight eligibility and victory payment use 35% of price rounded up, with savings capped at 100 relative to the normal cost. |
| Roze | Pay 80% on unowned locations, or 70% on academic locations, rounded up. Record the actual purchase payment as the claimable value. | Earn an extra 3 usable reputation per owned location at turn end, or 6 for academic locations. Only this bonus is capped at 30. |
| Honey | Earn 25 usable reputation per natural double that grants another throw. | Numbers differing by one on a natural throw grant another throw once per turn and reset the doubles streak. |

Each newly reached heart with each heroine awards the player 100 non-usable reputation, except Heart 5, which awards 600. A completed romance awards 1,000 in total before Farewell. Non-usable reputation counts toward the final score but cannot be spent.

### Heroine requirements

| Heroine | Class | House | Heart 2 | Heart 4 item | Heart 5 |
| --- | --- | --- | --- | --- | --- |
| Yaz | Budi | Pahlawan | 15 Intelligence | 2 Pensil | 20 Intelligence and 3 Pensil |
| Alyaa | Usaha | Panglima | 15 Strength | 2 Bola | 20 Strength and 3 Bola |
| Roze | Jaya | Pendekar | 15 Intelligence | 2 Buku Nota | 20 Intelligence and 3 Buku Nota |
| Honey | Maju | Pewira | 15 Strength | 2 Nasi Goreng | 20 Strength and 3 Nasi Goreng |

A successful date consumes the two required items and the Date Invitation. A confession consumes its card and three more copies of the same item. One and Only consumes one item for the date and two for confession with the preferred heroine. For Hearts 3, 4 and 5, Alyaa uses academic locations and Dobi; Honey uses academic locations and Bilik Band; Roze uses sports locations and Dataran Perhimpunan; Yaz uses sports locations and Bilik Kaunseling. Each shipped heroine has encounter weight 2, plus 1 for a matching class and 1 for a matching house. Stat increases and item sources are listed in the location rules. Basic Action cards can also increase stats.
