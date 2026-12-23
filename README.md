# Paizin Land · Board Edition

A private four-player school board game for Chrome. See [Game rules](GAME_RULES.md) for provisional gameplay decisions, [Architecture](ARCHITECTURE.md) for ownership and [Content guide](CONTENT_GUIDE.md) for authoring. See the [UI guide](UI_GUIDE.md) for visual direction and acceptance criteria. Read [AGENTS.md](AGENTS.md) before making changes.

## Pinned tools

| Component | Version |
| --- | --- |
| Go | 1.25.5 from [Go downloads](https://go.dev/dl/) |
| Godot standard editor and matching export templates | [4.7.2-stable](https://github.com/godotengine/godot-builds/releases/tag/4.7.2-stable) |
| Docker Engine / Compose plugin | 29.9.2 / 2.40.3 |
| Go builder / Caddy | 1.25.5-alpine / 2.10.2-alpine with image digests |
| coder/websocket / modernc.org/sqlite | v1.8.14 / v1.40.1 with go.sum |

Run from the checkout root. Ensure `go version` reports the Go compiler and `godot --version` matches the editor pin. No production infrastructure is needed. For Linux, install the standard editor executable as godot on PATH. Download the matching official export_templates.tpz archive and verify it against the release checksums. For headless web builds extract the templates with

```sh
templates="${XDG_DATA_HOME:-$HOME/.local/share}/godot/export_templates/4.7.2.stable"
mkdir -p "$templates"
unzip -jo Godot_v4.7.2-stable_export_templates.tpz 'templates/web*.zip' -d "$templates"
echo "d3ee2f08cef0cf3cf6678a6355a92a8db48ccdd35cbd2e8bfd5f0e8a0b4032a0  $templates/web_nothreads_release.zip" | sha256sum -c -
```

## Rooms and saved games

Log in with your private account token. Share only the room code. **My Games** shows all your waiting rooms, pending decisions and results. Choose an entry to open it or use **Refresh games** to update the list. You can play in several rooms. Returning to the lobby, logging out and closing the browser all keep your seats.

Before the fourth distinct account joins, the host can cancel the room and other players can leave to release a seat. Setup starts automatically on the fourth join, even if earlier players are offline. If configuration is incomplete, check the board, player choices and card provisioning below. Correct the configuration and retry. A failed start keeps the first three seats.

During setup or play, **Vote to abandon** at the bottom of the game allows three participants to end the game without a winner. You can withdraw your vote until the third approval. Each accepted game action clears all votes. Votes and pending decisions survive restarts. There is no inactivity timeout. Completed games keep private final views and abandoned games keep a participant summary indefinitely. Cancelled waiting rooms leave no history.

## Development and build

For local or cloud UI work, use the [browser check and workflow handoff](docs/ui/WORKFLOW.md). It creates an isolated four-player room and captures the exported client without a running deployment.

```sh
go mod download
go mod verify
go test ./internal/engine
go test ./...
go vet ./...
go build ./cmd/paizin
mkdir -p web
godot --headless --path frontend --import
godot --headless --path frontend --quit-after 3
godot --headless --path frontend --export-release Web
grep 'GODOT_THREADS_ENABLED = false' web/index.html
```

Engine tests require only Go. Integration tests use temporary SQLite files and local TLS sockets. Godot exports the release directly to web/. Re-export after frontend changes. Generated files are ignored. In restricted build environments, populate the Go module cache with a trusted Go proxy or verified cache before building. Keep checksum validation enabled.

To compare the shipped abilities in full calendar games, run `ABILITY_SIMULATIONS=50000 go test ./internal/engine -run '^TestGlobalMatches$' -count=1 -timeout=60m -v`. The simulation assigns abilities and preferred heroines randomly and reports tied wins fractionally, average scores, properties, friendship and Comeback Kid activations. It uses automated decisions, so use the results to guide human playtesting rather than as a final balance verdict. Set `ABILITY_SEED_OFFSET` to run a separate seed range.

To measure organic relationship progression with the shipped deck, run `HEROINE_STRATEGY=focused GLOBAL_SIMULATIONS=1500 go test ./internal/engine -run '^TestGlobalMatches$' -count=1 -v`. Repeat with `HEROINE_STRATEGY=casual`. Both strategies activate legal romantic actions immediately. Focused players prefer stat gains and collect missing date items once the required stat reaches 15. Casual players choose rewards at random. The test reports games reaching each milestone separately from relationship totals.

Run the four-player balance simulation with `PAIZIN_BALANCE=1 go test ./internal/engine -run TestFourPlayerBalance -timeout 20m -v`. It runs 50,000 matches for each of five scenarios using seeded dice, fixed unlock schedules and a consistent purchase and fight policy. The simulation isolates the dice, property economy and buffs. Live card effects and organic heroine progression are outside this benchmark.

## Local play

```sh
docker compose config -q
docker compose up -d --build
docker compose exec game /paizin create Ada
docker compose exec game /paizin create Bea
docker compose exec game /paizin create Cam
docker compose exec game /paizin create Dee
```

Install the shipped board into an empty SQLite location catalog with `docker compose exec game /paizin provision-locations`. Add the shipped houses and classes with `docker compose exec game /paizin provision-player-choices`, including the shipped abilities. To author cards, initialize the card types with `docker compose exec game /paizin provision-card-types`. See the [content guide](CONTENT_GUIDE.md) for these catalogs.

Provision the location-kind catalog with `docker compose exec game /paizin provision-location-kinds`. Repeating the command preserves existing labels.

Provision the school calendar with `docker compose exec game /paizin provision-global-cards`, along with the Basic Action and Heroine catalogs. New games require a complete calendar. Existing catalog records are preserved, so remove or update incompatible old Global records only after reviewing them and obtaining authorization.

For fresh installations, provision the Basic and Heroine sets with `paizin provision-action-cards` and `paizin provision-heroine-cards` alongside the Global calendar. Verify the catalog contains 50 Basic, 18 Heroine and 56 Global definitions.

Gameplay version 5 rejects earlier room snapshots. Finish active rooms on the old release before upgrading. Back up the database and compare operator edits with the shipped defaults. Repeating provisioning only inserts missing IDs. With explicit database approval, reconcile the four existing Meet definitions, move `date-invitation` and `confession` to type and category `heroine` with the new definitions, and update `global-r07`, `global-r10` and `global-peperiksaan-pertengahan-tahun`. Provision the 12 missing encounters and verify a new four-player room before reopening play. No startup data migration changes stored records.

Before using an existing database with this release, finish active rooms on the version that started them. Review previously provisioned sample cards (`mural`, `study`, `assembly`, `festival`, `relay`, `graduation`) and any sample locations in SQLite. Replace or remove the sample rows when preparing the catalog for new games. The application leaves existing catalog records intact.

Each create prints a different secret once. Save each securely and share only with its account owner via an encrypted channel. To build without network access inside Docker, run `go mod vendor` before the Compose build using a populated module cache and cached images. Regenerate the ignored vendor directory after dependency changes or remove it to return to normal module resolution.

For local HTTPS, copy the local development root with `docker compose cp caddy:/data/caddy/pki/authorities/local/root.crt ./paizin-local.crt` and trust it in a dedicated test profile. Keep that trust local to development. Open https://localhost in Chrome, log in with the first token and create a room. Use three additional browser profiles to join with the other accounts and the room code. The game starts setup when the fourth player joins. Finish setup in each profile and play until Habis Sekolah. There is no turn timeout. Returning to the lobby or disconnecting keeps the seat reserved. After a reload, log in again and resume with the room code. When the game ends, the server removes the live room and snapshot. Each player can reopen their read-only final view with the same room code. Confirm the four screens agree on the final score. Use `docker compose down` to stop while retaining volumes.

Revoke with `docker compose exec game /paizin revoke Ada`. Issue a replacement with `docker compose exec game /paizin rotate Ada`. There is no public signup or guest access.

## Existing Linux VPS

Build the web export locally and copy the complete web/ directory alongside the checked-out project on the VPS, or export on the host. Point a dedicated DNS name directly to that server. Set DOMAIN in .env to that hostname without a scheme. Reserve TCP ports 80 and 443 for Caddy and run the Compose commands above. Caddy obtains certificates automatically. Players use the HTTPS URL in desktop or Android Chrome. No external backend or identity service is involved.

| Setting | Default | Purpose |
| --- | --- | --- |
| DOMAIN | localhost | Caddy hostname |
| HTTP_PORT / HTTPS_PORT | 80 / 443 | Host port bindings. Use the explicit HTTPS port for nonstandard local tests |
| DB_PATH | /data/paizin.sqlite | Go process database file |
| SOCKET_PATH | /run/paizin/api.sock | Go listener shared privately with Caddy |

Use the Compose defaults for the last two settings. The database volume persists accounts and games, and Caddy has separate certificate and config volumes. Back up the database volume with the game stopped before upgrades. Never delete volumes to apply an update.
