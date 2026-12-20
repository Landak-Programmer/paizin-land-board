# Authoring game content

New rooms snapshot the SQLite location and card catalogs. Use stable, unique IDs. Catalog edits apply to rooms when the fourth player joins.

## Locations

Populate `locations` with the intended board before starting rooms. Provide an `id`, `name`, `kind`, nonnegative reputation `price`, and unique `position` for each row. Positions start at zero and must be contiguous. Position zero is the starting location. The shipped board can be installed into an empty catalog with `paizin provision-locations`; it will not overwrite existing locations. The types are `academic`, `sports`, `neutral`, and `special`; academic and sports types modify fight power as described in GAME_RULES.md. The special location rules use the shipped stable IDs.

## Cards

Run `paizin provision-card-types` before adding rows to `action_cards`. Run `paizin provision-action-cards`, `paizin provision-heroine-cards` and `paizin provision-global-cards` to install the shipped cards without replacing existing records. Set `type_code` to `action`, `global`, or `heroine`. The JSON `definition` includes the matching category, a title, a target, and effects or choices. Action and heroine cards target the active player. Heroine cards include a heroine ID and can specify a `DrawWeight`.

The Global calendar requires scheduled events at 1, 4, 7, 10, 13, 16, 21, 24 and 25. Set `GlobalType` to `scheduled` and `GlobalOrder` to the event number. The final event uses ID `global-habis-sekolah`. Random cards use `GlobalType` `random` and one of the intervals 2–3, 5–6, 8–9, 11–12, 14–15, 17–20 or 22–23 through `MinGlobalOrder` and `MaxGlobalOrder`. Each interval needs at least as many cards as draw slots. `DrawWeight` controls relative selection. New rooms validate the complete calendar and referenced content before starting. Global card effects and target types must be supported by the engine.

Basic cards without `ActionMode` resolve immediately. Shipped `passive` and `usable` cards are stored by their stable catalog IDs. The server skips unsupported Basic cards and rejects unsupported calendar Global cards. Supported effects change reputation, Strength, Intelligence, move a player, or change inventory. The `reputation-percent` effect supports a signed 20 percent change with a positive `Cap`. An inventory effect uses `{"Type":"inventory","Item":"item-id","Amount":1}`. Positive amounts add items and negative amounts remove up to the quantity held. Card and choice requirements can specify a minimum reputation. Production rooms require a valid Global calendar.

See `GAME_RULES.md` for landing, conquest and payment timing. Keep authoritative rules in the engine.

## Player choices

Before starting rooms, populate the SQLite `player_choices` table with the intended options. Each row has a `category` (`ability`, `house`, or `class`), a stable nonempty `id`, and a nonempty display `name`. Run `paizin provision-player-choices` to add the houses and classes defined for the shipped heroines without replacing existing choices. Abilities must still be added separately. Each category needs at least one row. New games snapshot these options when the fourth player joins.

## Heroine progression framework

A heroine encounter card may opt in by including `HeroineConfig`. Cards for the same heroine ID must use identical configuration. A minimal example (the values are placeholders, not shipped content):

```json
{"Category":"heroine","Title":"Encounter","Target":"self","Heroine":"heroine-id","DrawWeight":1,
 "HeroineConfig":{"Name":"Name","Portrait":"","Class":"class name","House":"house name","Strength":10,"Intelligence":10,
 "Heart4Item":"item-id","Heart4ItemCount":3,"Heart5Strength":20,"Heart5Intelligence":0,
 "HouseModifiers":{"house-id":1},"ClassModifiers":{"class-id":1},"LocationModifiers":{"location-kind":1},
 "Heart3Locations":["location-kind"],"Heart4Locations":["location-kind"],"Heart5Locations":["location-kind"],
 "MiniBuff":"Description pending","MajorBuff":"Description pending"}}
```

Modifiers are nonnegative additions to the base weight and use catalog IDs and location kinds. Heart location lists accept location kinds or individual location IDs. Empty location lists leave that milestone unavailable. The engine validates the configuration when the room starts. Legacy heroine cards without configuration retain their existing behavior and do not advance relationships. The shipped heroines have the specified stats, classes, houses and items, and their Heart 3, 4 and 5 locations are listed in GAME_RULES.md. The shipped cards use a base encounter weight of 2, plus 1 for the matching class and 1 for the matching house. Their modifier keys match the shipped player choice IDs (for example, `budi` and `pahlawan`). The shipped board supplies stat increases and required items through dice landings as described in GAME_RULES.md.

Heart 4 consumes the configured number of the required inventory item on a successful date. Heart 5 checks its separate minimum stats.

Romantic cards are action cards with `RomanticCard` set to `date-invitation` or `confession`, a title, `Target` set to `self`, and an optional positive `DrawWeight`. They must have no effects or choices. Do not use the reserved item IDs in ordinary inventory effects. Action-card draw weights default to one. Romantic cards use the existing private inventory. Their effects remain available in the location and end phases, without consuming the turn; whether activation should consume an action remains an open design decision.

The engine applies the four shipped heroines’ buffs at Hearts 3 and 5 and supplies their descriptions to the game view using the stable IDs `yaz`, `alyaa`, `roze` and `honey`. Display text for custom IDs does not define new gameplay effects. `Portrait` is reserved for future asset support.
