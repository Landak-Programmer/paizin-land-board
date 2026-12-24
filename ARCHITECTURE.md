# Architecture

[AGENTS.md](AGENTS.md) defines the mandatory technology constraints. [README.md](README.md) holds the version pins and commands.

## Dependency direction

| Owner | Responsibility | Imports or calls |
| --- | --- | --- |
| frontend/ | Godot Controls, board, last roll, animations, session restoration, setup drafts and interaction | Same-origin HTTPS and WSS |
| Caddyfile | Serve the generated Web directory, terminate TLS and forward /api/* | Private Unix socket |
| cmd/paizin | Wire one Go process or perform a local account operation | engine, server, store |
| internal/server | Authenticate, enforce membership, load and commit snapshots, notify subscribers | store, engine, net/http, coder/websocket |
| internal/store | Token hashes, account identities, membership, migrations and opaque snapshots | database/sql and modernc.org/sqlite |
| internal/engine | Rules, transitions, random draws, actions and scoring | Go standard library only |

The browser receives no card catalog or random cursor. Its only browser bridge reads the hosting origin. Godot generates the WebAssembly loader. Never edit export artifacts.

## State and execution

1. The menu restores a secure browser cookie. Nickname entry provisions a regular account with a stable internal name and revocable credential. Every request authenticates independently. Menu and draft preferences are local to the browser profile and account ID. Solo creation builds the snapshot with three bots before inserting the room and seat atomically. Multiplayer membership and provisional bot count remain editable until the host explicitly starts a full room. Both paths use the same catalog checks, engine.New and bot processing. The server seeds the engine, which owns subsequent random draws.
2. One serialized `engine.State` per room holds the random cursor, version, round, active index, phase, last movement roll and throw history, players, ownership by space, pending decision, turn log and winners. New games snapshot the ordered database locations, card catalog, player choice catalog and type draw counts. Player state includes the selected preferred heroine and Comeback Kid progress. Each player completes setup before the host rolls, and the engine validates subsequent house and class changes. The Global draw count tracks the calendar. Global history, temporary effects, one-die restrictions and private results are serialized with the game. The ordered rows in `room_seats` identify human members in consecutive seats starting with the host at zero. In a started game all trailing seats are bots. They have no accounts or separate result records. A bot start checks the host and human count when writing the initial snapshot. Live projections are disposable.
3. `engine.Execute(current, actor, version, command)` validates the actor, phase, observed version and action ID using the same legal actions shown to that player. It copies mutable slices before resolution. Invalid requests and failed effects discard the draft.
4. A roll accumulates all automatic throws in one transition. Yaz may pause it for a final adjustment. Only the final movement resolves a landing. Input boundaries also include first-throw rerolls, movement, card reveal and selection, inventory inspection, and fight-loss decisions. Pending random outcomes, reserved draws, temporary protections and debts are stored in the snapshot. A pending decision stores the event ID and selected targets. Habis Sekolah scores immediately and enters finished. Only engine internals change drafts.
5. Each successful command advances one version. At creation and after human input, the server resolves bot decisions in seat order with `engine.BotCommand` on each bot’s private view and `engine.Execute`. The whole sequence commits together at the next human decision or game end. A conditional SQLite update replaces the exact prior snapshot. Only the winning write publishes an update. Clients never retry commands automatically. A stale command in a live game returns 409. Commands against a removed room return 403.
6. `State.View` supplies a detached, seat-specific projection. The view includes movement direction and the configured effects of legal card choices for the deciding seat only. Bot decisions use these offers and public standings. They estimate individual property claims from public totals and never read the random cursor or another hand. A buffered wake-up per WSS subscriber coalesces changes. Each refresh reloads committed state and rechecks token and membership. For subscribers on the preceding version, the server keeps the intermediate bot states only until the next refresh. After a successful commit and membership check it sends consecutive seat-specific views marked `BotStep` without playable actions, followed by the committed view. Godot plays these in order using normal board animations. New connections and subscribers that miss a batch receive only the latest view. The turn log is for display, not replay.
7. On the finishing command, one SQLite transaction stores each member’s final view in `game_results` and removes the room conditional on its previous snapshot, cascading to seats and votes. A failed transaction leaves the live game intact. Watchers receive their final view and close normally. Returning members can read their own result by room code. Results have no expiry and cannot accept commands.
8. The host can cancel and other members can leave until setup starts. Leaving compacts seats in join order. The server serializes these changes with joins, bot reservations and explicit start. Returning to the lobby keeps membership. The same account can play in multiple rooms.
9. From setup onward, abandonment requires three distinct members or all human members if fewer than three. Votes are bound to the observed game version. SQLite clears them in the same transaction as a successful command. The deciding approval uses the same finalization transaction with a shared participant summary in each member’s result record. Deleting the room cascades to votes. No engine action or winner is generated.
10. Continue Game lists only an authenticated account’s rooms and results. The engine identifies seats with legal actions so setup and reconciliation are represented accurately. Other seats’ available choices are never sent. The client refreshes the list on lobby entry, focus or manual refresh.

Claimable reputation is the amount paid to acquire each currently owned location, and transfers intact through fight wins. Reconciliation and pending debts are stored in the engine snapshot, and the indebted player selects locations before the prior phase resumes. A free acquisition has a claim value of zero. Heroine progression, exclusivity, and non-usable heart reputation are stored in the engine snapshot. Configured encounters and romantic card activation share engine validation; heroine buff effects run inside the engine.

Inventory is owned by the engine and persisted in the room snapshot. Seat-specific views expose the requesting seat’s holdings, public passive charges and usable-card counts. A Walkie Talkie inspection is visible only to its owner. Inventory clears when a game finishes.

## Network contract

Caddy alone has public ports. The Go container has no network interface for external traffic and listens on a shared Unix socket. The server requires TLS or a local Unix request with Caddy's HTTPS forwarding header. Keep the socket private. Caddy serves the export and API under the same hostname.

REST operations use HTTPS, JSON and POST unless specified below. Browser requests use the Secure, HttpOnly, SameSite=Lax host-only cookie. Bearer credentials remain supported for existing accounts and local tooling. Cross-origin requests are rejected. Profile creation, recovery, login, room creation and joins are rate limited per IP and route. Room operations return `{"room":"…"}`.

| Path | Body | Result |
| --- | --- | --- |
| GET /api/session | — | Restore name and ID or report an empty name on first visit |
| /api/guest | `{"Name":"…"}` | Provision an account, set cookie and return name and ID |
| /api/login | `{}` | Restore an existing bearer credential into the browser |
| PATCH /api/profile | `{"Name":"…"}` | Change display name outside existing snapshots |
| /api/recovery | `{}` | Issue one 15-minute transfer code |
| /api/recovery/claim | `{"Code":"…"}` | Consume once and set the same account cookie in a fresh browser |
| /api/rooms/solo | `{}` | Start a private match with three bots |
| /api/games | `{}` | Return `Games` containing room code, phase, names, decision seat indexes, YourTurn and winner indexes |
| /api/rooms | `{}` | Create a waiting room |
| /api/rooms/{id}/join | `{}` | Claim an empty seat, resume a game or access a final result |
| /api/rooms/{id}/bots | `{"Bots":2}` | Host reserves zero to three open seats for bots. |
| /api/rooms/{id}/start | `{}` | Host starts a full room. Failed validation keeps all seats. |
| /api/rooms/{id}/leave | `{}` | Release a non-host waiting seat |
| /api/rooms/{id}/cancel | `{}` | Host closes a waiting room |
| /api/rooms/{id}/abandon | `{"Version":0,"Approve":true}` | Approve abandonment or use false to withdraw |
| /api/rooms/{id}/commands | `{"Version":0,"Command":"roll"}` | Submit a projected action or an atomic setup command |

A fresh student submits `setup:` followed by a JSON array of ability, focus (empty when inapplicable), house and class IDs. The engine validates each choice against the preceding choices on a private draft, then advances the published version once. SetupStats supplies starting values by ability. Existing partial profiles and bots continue using the individual choices.

Connect to `wss://<host>/api/watch`. The browser sends its cookie automatically. Send `{"Room":"…"}` (also supply Token for bearer clients) in the first encrypted frame within ten seconds. Never put tokens in URLs. The read-only stream sends waiting-room occupancy with seat order and viewer seat or the latest view immediately, on changes and every 15 seconds. Waiting subscribers losing membership receive `{"Closed":true}`. Live views include `DecisionMakers` (seat indexes), `Voters` (names) and `VotesRequired`. Vote changes do not advance the engine version. A terminal stream sends a finished view or `{"Phase":"abandoned","Names":[...]}` and closes normally. A revoked user gets no further authenticated updates. A disconnected player keeps their seat and any pending decision indefinitely. Invalid membership closes with code 1008. The client reconnects after network loss. A page reload restores the profile and lists saved seats. There is no automatic forfeiture.

## Operational limits

One process, one SQLite file and a small private player group. Token hashes are unique SHA-256 digests of random 256-bit credentials. Operator commands still handle rotation and revocation. Recovery seals the existing credential with AES-GCM using a random key carried only in a private link fragment. The database keeps the lookup digest, sealed credential and expiry. Claim deletes the row atomically and rechecks the credential. Browser code removes invitation and recovery fragments from the visible URL. Credentials are independent of membership. Rotation preserves active seats. Deterministic gameplay randomness is for casual play.

The store applies versioned structural SQL transactionally. `001_initial.sql` creates the current schema in an empty SQLite database. On first server startup the store installs the shipped catalogs in the same transaction as schema creation. Existing databases and operator commands skip automatic provisioning.
