# Authoring campus content

Edit shipped defaults in [internal/content/campus.json](internal/content/campus.json), then run `paizin provision-action-cards` to insert missing database cards. Existing database records are preserved. New games load the database catalog. Use stable, unique string IDs. The catalog is embedded into the Go binary. Rebuild the server after editing. Never accept definitions from a browser. See [Game rules](GAME_RULES.md) for timing and ordering.

## Cards and events

Add a key under `cards` and assign a category. The shipped `personal` category provisions as the `action` type. For example, a personal choice could be

```json
{ "tutor": {
  "category": "personal", "title": "Peer tutoring", "target": "self",
  "requires": { "stat": "focus", "minimum": 1 },
  "choices": [
    { "id": "teach", "label": "Teach (+1 reputation)",
      "effects": [{ "type": "reputation", "amount": 1 }] },
    { "id": "learn", "label": "Learn (−1 reputation, +1 focus)",
      "requires": { "reputation": 1 },
      "effects": [{ "type": "reputation", "amount": -1 },
                { "type": "stat", "stat": "focus", "amount": 1 }] }
  ]
} }
```

Use exactly one of `choices` or `effects`. Options need unique IDs and player-facing labels. Requirements combine minimum reputation, exact house or class IDs and a stat threshold. Omit unused conditions. Keep costs on self-targeted cards so the chooser can establish affordability. Give each choice a free fallback.

- For a global event follow `assembly` with category `global` and target `all`. Set a unique nonnegative `globalOrder` for each regular global card. Cards are drawn in ascending order once per game. The finale must be an automatic global card referenced by `finale` and is excluded from this sequence.
- For a heroine add e.g. `"aya": "Aya"` under `heroines`, then a card like `festival` with `"category": "heroine", "heroine": "aya"`. Set `drawWeight` to a positive integer to control its relative draw probability. An omitted or zero weight defaults to 1. Include the name in its display title. No rival selection exists yet.
- A space is e.g. `{ "id": "music", "name": "Music room", "deck": ["tutor", "study"] }`. Array order defines movement. The browser uses a perimeter for eight spaces and a sequential grid otherwise.
- An ability is e.g. `"mentor": { "title": "Mentor", "effects": [{ "type": "reputation", "amount": 1 }] }`. Assign its ID to a seat’s `ability`. Setup abilities run on their owner only.
- Add `"elm": "Elm"` under `houses` or `"music": "Music"` under `classes`. Assign a starting ID on a seat or use a change effect. Keep the two seats aligned with the room protocol.

## Effect reference

| Example | Result |
| --- | --- |
| `{ "type": "reputation", "amount": -1 }` | Spend one point |
| `{ "type": "stat", "stat": "focus", "amount": 1 }` | Increase base focus |
| `{ "type": "modifier", "stat": "focus", "amount": 2, "turns": 2 }` | Add a bonus for two owner turn ends. Use null for permanent |
| `{ "type": "move", "amount": -2 }` | Move back two spaces |
| `{ "type": "claim" }` | Transfer the target’s current space to them |
| `{ "type": "house", "id": "oak" }` or `{ "type": "class", "id": "arts" }` | Replace an affiliation |
| `{ "type": "contest", "stat": "focus", "base": 45, "perPoint": 5, "win": [], "lose": [] }` | Fill the two branches with ordinary effects |

Use signed integer amounts. Focus is currently the only stat. Check references, affordability, labels and reachable choices when editing. There is no general schema compiler.

## When definitions fall short

Identify the unsupported behavior first. For a genuinely new operation add a named effect case in `internal/engine/mechanics.go`, reuse existing operations via `apply`, and use only `draw` for randomness. An effect must resolve synchronously. If input is necessary, extend the pending state, legal actions and execution together in `internal/engine/game.go`. Never add a card-specific HTTP route or a browser rule. Add a focused engine test for distinct behavior, update the affected guides and run the README checks.
