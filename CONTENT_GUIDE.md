# Authoring campus content

Edit shipped defaults in `internal/content/campus.json`, rebuild the server, and run `paizin provision-action-cards` to insert missing database cards. Existing records are preserved. New games load the database card and location catalogs. Use stable, unique IDs.

A card has a category, title, target, requirements, and either effects or choices. The personal category provisions as action. Valid effects change reputation, move a player, or change a house or class. Decisions need a legal option. New games skip cards that use unsupported mechanics and log their IDs.

Provision the shipped board with `paizin provision-locations`. Existing rows are preserved. Location position determines movement order. Each location has a kind and positive reputation price. Changes to the catalog apply to new games.

See `GAME_RULES.md` for landing, conquest and payment timing. Keep authoritative rules in the engine.
