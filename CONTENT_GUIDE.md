# Authoring game content

New rooms snapshot the SQLite location and card catalogs. Use stable, unique IDs. Catalog edits apply to rooms when the second player joins.

## Locations

Populate `locations` with the intended board before starting rooms. Provide an `id`, `name`, `kind`, nonnegative reputation `price`, and unique `position` for each row. Positions start at zero and must be contiguous. Position zero is the starting location. The shipped board can be installed into an empty catalog with `paizin provision-locations`; it will not overwrite existing locations. The special location rules use the shipped stable IDs.

## Cards

Run `paizin provision-card-types` before adding rows to `action_cards`. Set `type_code` to `action`, `global`, or `heroine`. The JSON `definition` includes the matching category, a title, a target, and effects or choices. Global cards target all players and run in ascending `GlobalOrder`. Action and heroine cards target the active player. Heroine cards include a heroine ID and can specify a `DrawWeight`.

Supported effects change reputation, move a player, or change inventory. An inventory effect uses `{"Type":"inventory","Item":"item-id","Amount":1}`. Positive amounts add items and negative amounts remove up to the quantity held. Card and choice requirements can specify a minimum reputation. The server logs and skips cards that use unsupported mechanics. A room can play with an empty card catalog.

See `GAME_RULES.md` for landing, conquest and payment timing. Keep authoritative rules in the engine.

## Player choices

Before starting rooms, populate the SQLite `player_choices` table with the intended options. Each row has a `category` (`ability`, `house`, or `class`), a stable nonempty `id`, and a nonempty display `name`. Each category needs at least one row. New games snapshot these options when the second player joins. The shipped catalog is empty.
