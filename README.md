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

After landing on the menu, choosing Solo, Friends or Continue Game for the first time opens the AI asset notice. Room invitations follow the same flow. **Go Back** returns to the menu without recording a choice. **I agree and continue** saves only the notice version under `paizin.aiAssets` in browser local storage and continues the selected action. This preference is shared by players in the same browser profile on that site. A new browser, cleared site data or a notice version change prompts again. If browser storage is unavailable, acceptance lasts for the current page.

Choose **Play Solo** for three bots or **Play with Friends** to create or join a room. On first play choose a nickname. Anyone with access to the deployment can create a player account. Nicknames are public and do not grant access to saves. This browser remembers your player with a secure cookie on the same origin. Use a separate browser profile for each player on a shared device.

**Settings** lets you rename your player for future matches and create a private, single-use recovery link before clearing site data or changing devices. Open the link in a browser without an existing profile within 15 minutes. Anyone with that link can access your games. Creating another link replaces the previous one. Clearing browser data without another signed-in device or a valid link can lose access. Existing token holders can use **Settings → Restore an existing account** before creating a new player.

Share only the room code or invitation link with friends. The host can add or remove bots, then choose **Start Game** when all four seats are occupied. A host can cancel and other players can leave until setup starts. Returning to the menu keeps your seat. Review your ability, optional focus, house and class before **Confirm & Ready**. Unconfirmed choices stay on this device. Confirmed choices and game progress live on the server. **Continue Game** lists matches in setup or play. Use the room code to rejoin a waiting room.

During setup or play, **Vote to abandon** at the bottom of the game ends the game without a winner once three humans approve, or all humans approve if fewer than three are playing. You can withdraw a vote before the deciding approval. Each accepted game action clears all votes. Votes and pending decisions survive restarts. There is no inactivity timeout. Completed games keep private final views and abandoned games keep a participant summary indefinitely. Cancelled waiting rooms leave no history.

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

With Docker running, use `./tools/paizin start` and `./tools/paizin stop`. To use the shorter commands from anywhere, symlink the launcher once into a directory on your PATH. For example, from the checkout root on an Apple Silicon Mac with Homebrew, run

```sh
ln -s "$PWD/tools/paizin" /opt/homebrew/bin/paizin
paizin start
paizin stop
```

For a fresh local database after an incompatible schema change, run `./tools/paizin purge` and type `purge` to confirm. This stops the project and permanently deletes all local accounts, saved games and catalog edits. Caddy certificates and configuration are preserved. Run `./tools/paizin start` to create the current schema with shipped defaults. Use purge only for disposable development data on local Docker with `DOMAIN=localhost`.

`paizin start` exports the Godot client when missing or out of date, builds the backend with Docker, and prints the local HTTPS URL after checking the API. It copies Caddy’s local root certificate to `paizin-local.crt` without changing system trust. `paizin stop` keeps saved games. If ports 80 and 443 are busy, set `HTTP_PORT=127.0.0.1:18080` and `HTTPS_PORT=127.0.0.1:18443` on separate lines in the ignored `.env` file.

To start manually after building the Web export, run

```sh
docker compose config -q
docker compose up -d --build
```

On first server startup, a new SQLite database gets the board, player choices, 50 Basic cards, 18 Heroine cards and 61 Global cards in the same transaction as schema creation. If setup fails, the next start retries. Restarts and upgrades leave existing catalogs untouched. See the [content guide](CONTENT_GUIDE.md) for manual provisioning.

To build without network access inside Docker, run `go mod vendor` before the Compose build using a populated module cache and cached images. Regenerate the ignored vendor directory after dependency changes or remove it to return to normal module resolution.

For local HTTPS, copy the local development root with `docker compose cp caddy:/data/caddy/pki/authorities/local/root.crt ./paizin-local.crt` and trust it in a dedicated test profile. Keep that trust local to development. Open https://localhost in Chrome. Create a room and use three additional browser profiles to join. Start from the host profile and confirm setup on each device. Reload and use Continue Game to check the saved seat. Play through Habis Sekolah and compare results. Use `docker compose down` to stop while retaining volumes.

Operators can still provision an account with `docker compose exec game /paizin create Ada`, revoke with `docker compose exec game /paizin revoke Ada` or rotate with `docker compose exec game /paizin rotate Ada`. Keep issued credentials private. The operator name is stable even if the display name changes. Automatically provisioned accounts use a generated operator name in the accounts table.


## Existing Linux VPS

Build the web export locally and copy the complete web/ directory alongside the checked-out project on the VPS, or export on the host. Point a dedicated DNS name directly to that server. Set DOMAIN in .env to that hostname without a scheme. Reserve TCP ports 80 and 443 for Caddy and run the Compose commands above. Caddy obtains certificates automatically. Players use the HTTPS URL in desktop or Android Chrome. No external backend or identity service is involved.

| Setting | Default | Purpose |
| --- | --- | --- |
| DOMAIN | localhost | Caddy hostname |
| HTTP_PORT / HTTPS_PORT | 80 / 443 | Host port bindings. Use the explicit HTTPS port for nonstandard local tests |
| DB_PATH | /data/paizin.sqlite | Go process database file |
| SOCKET_PATH | /run/paizin/api.sock | Go listener shared privately with Caddy |

Use the Compose defaults for the last two settings. The database volume persists accounts and games, and Caddy has separate certificate and config volumes. Back up the database volume with the game stopped before upgrades. Never delete volumes to apply an update.

### Deploy with GitHub Actions

In **Settings → Environments**, create `production` and restrict deployments to `main`. Configure these values there.

| Type | Name | Value |
| --- | --- | --- |
| Variable | `DEPLOY_HOST` | VPS DNS name or IPv4 address reachable from GitHub-hosted runners |
| Variable | `DEPLOY_USER` | SSH account with a POSIX shell, writable home, GNU tar and Docker Compose access |
| Variable | `DEPLOY_PROJECT` | Stable Compose project name, e.g. `paizin-land-board` |
| Variable | `DOMAIN` | Public game hostname pointing to the VPS, e.g. `play.example.com` |
| Variable | `DEPLOY_PORT` | Optional SSH port, defaults to `22` |
| Secret | `SSH_PRIVATE_KEY` | Complete multiline private key for a dedicated deployment key without a passphrase. Install its public key in the account's authorized_keys. |
| Secret | `SSH_KNOWN_HOSTS` | Verified OpenSSH known_hosts line matching DEPLOY_HOST. Use `[host]:port` for a custom port. Verify the host key through the VPS console. |

Reserve TCP 80 and 443 for Caddy. **For upgrades, use the existing project name from `docker compose ls`** so Compose reuses the database and certificate volumes. Back up the database first. The workflow owns `~/deployments/<DEPLOY_PROJECT>/current` and replaces its contents on every run.

Choose **Actions → Deploy game → Run workflow** on `main`. The runner tests Go, vendors dependencies and exports Godot. The VPS builds the game image and recreates both containers, briefly interrupting play. The workflow checks the public HTML and expects HTTP 401 on an unauthenticated login. A failed check after startup does not roll back the deployment.

A fresh deployment provisions game content automatically on first server startup. Players can register from the menu. Deployments never issue operator tokens or re-provision existing catalogs.
