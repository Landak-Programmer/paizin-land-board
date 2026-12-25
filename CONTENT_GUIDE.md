# Authoring game content

The server installs all shipped content when it creates a new database. The provisioning commands below are for manual catalog management.

New rooms snapshot the SQLite location and card catalogs. Use stable, unique IDs. Catalog edits apply to rooms when a match starts.

## Locations

Run `paizin provision-location-kinds` to register the four location types. Populate `locations` with the intended board before starting rooms. Provide an `id`, `name`, `kind`, nonnegative reputation `price`, and unique `position` for each row. Positions start at zero and must be contiguous. Position zero is the starting location. The shipped board can be installed into an empty catalog with `paizin provision-locations`; it will not overwrite existing locations. The types are `academic`, `sports`, `neutral`, and `special`; academic and sports types modify fight power as described in GAME_RULES.md. The special location rules use the shipped stable IDs.

## Cards

Run `paizin provision-card-types` before adding rows to `action_cards`. Run `paizin provision-action-cards`, `paizin provision-heroine-cards` and `paizin provision-global-cards` to install the shipped cards without replacing existing records. Set `type_code` to `action`, `global`, or `heroine`. The JSON `definition` includes the matching category, a title, a target, and effects or choices. Action and heroine cards target the active player. Each heroine has one weighted Meet card, three additional encounters and access to two shared romantic cards.

The Global calendar requires scheduled events at 1, 4, 7, 10, 13, 15, 16, 19, 21, 24 and 25. Set `GlobalType` to `scheduled` and `GlobalOrder` to the event number. The final event uses ID `global-habis-sekolah`. Random cards use `GlobalType` `random` and one of the intervals 2–3, 5–6, 8–9, 11–12, 14–15, 17–20 or 22–23 through `MinGlobalOrder` and `MaxGlobalOrder`. Each interval needs enough cards for its unscheduled draws. Scheduled draws 15 and 19 take priority over random cards. Individual awards use the scheduled draw numbers in GAME_RULES.md. `DrawWeight` controls relative selection. New rooms validate the complete calendar and referenced content before starting. Global card effects and target types must be supported by the engine.

Basic cards without `ActionMode` resolve immediately. Shipped `passive` and `usable` cards are stored by their stable catalog IDs. Unknown JSON fields, unsupported cards and unsupported abilities prevent room creation. Supported effects change reputation, Strength, Intelligence, move a player, or change inventory. The `reputation-percent` effect supports a signed 20 percent change with a positive `Cap`. An inventory effect uses `{"Type":"inventory","Item":"item-id","Amount":1}`. Positive amounts add items and negative amounts remove up to the quantity held. Card and choice requirements can specify a minimum reputation. Production rooms require a valid Global calendar.

See `GAME_RULES.md` for landing, conquest and payment timing. Keep authoritative rules in the engine.

## Player choices

Before starting rooms, populate the SQLite `player_choices` table with the intended options. Each row has a `category` (`ability`, `house`, or `class`), a stable nonempty `id`, and a nonempty display `name`. Run `paizin provision-player-choices` to add the houses and classes defined for the shipped heroines without replacing existing choices. The shipped choices include the ten supported abilities. Each category needs at least one row. New games snapshot these options when a match starts.

## Heroine progression framework

Use `type_code` and `Category` of `heroine` with `Target` set to `self`. Give each heroine exactly one card for each of the following `HeroineMode` values. Keep the same `Heroine` ID across the four cards.

- `meet` carries the sole `HeroineConfig`, the heroine selection `DrawWeight` and two consolation choices. The engine skips both choices on advancement.
- `ordinary` and `special` each have two choices. Always include a free option.
- `item` resolves its effects immediately.

Never gate an entire encounter on reputation. Each outcome may award at most one item. See `DefaultHeroineCards` for the complete definitions and GAME_RULES.md for encounter weights.

Modifiers are nonnegative additions to the base weight and use catalog IDs and location kinds. Heart location lists accept location kinds or individual location IDs. Empty location lists leave that milestone unavailable. The engine validates the configuration when the room starts. The shipped heroines have the specified stats, classes, houses and items, and their Heart 3, 4 and 5 locations are listed in GAME_RULES.md. The shipped cards use a base encounter weight of 2, plus 1 for the matching class and 1 for the matching house. Their modifier keys match the shipped player choice IDs (for example, `budi` and `pahlawan`). The shipped board supplies stat increases and required items through dice landings as described in GAME_RULES.md.

Heart 4 consumes the configured number of the required inventory item on a successful date. Heart 5 checks its separate minimum stats and consumes three additional copies of the same item. One and Only reduces each cost by one for the preferred heroine.

Add exactly two shared cards with `HeroineMode` set to `romantic`. Keep their IDs and `RomanticCard` values equal to `date-invitation` and `confession`. Omit heroine ID, configuration, effects and choices. Never grant these reserved items through ordinary inventory effects. The engine checks the selected relationship on deck draws and all eligible relationships on Global awards. Every room requires a complete deck when using the production calendar.

The engine applies the four shipped heroines’ buffs at Hearts 3 and 5 and supplies their descriptions to the game view using the stable IDs `yaz`, `alyaa`, `roze` and `honey`. Display text for custom IDs does not define new gameplay effects. `Portrait` is reserved for future asset support.
