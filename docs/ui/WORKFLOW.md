# Starting a UI session in a fresh checkout

Start with the [current handoff](../../UI_MASTERPLAN.md#current-handoff), the user's scope and the last accepted evidence. A group stop stays in effect until the user authorizes the next work. This guide covers local and cloud testing. [AGENTS.md](../../AGENTS.md), the [UI guide](../../UI_GUIDE.md) and the [mandatory checkpoints](../../UI_MASTERPLAN.md#mandatory-visual-checkpoints) govern the work.

## First five minutes

1. Check the selected branch, commit and working tree. Compare the checkout SHA with the intended handoff. Preserve other people's edits and untracked files. A cloud checkout only has files published to its source branch. Never depend on a previous machine's temporary directory, browser profile, database or running containers.
2. Read the first authorized section's **Pass** and **Coverage** lines. Map its IDs to existing sources and identify the smallest interaction that tests the riskiest assumption. Open the earlier evidence at its actual size. Write down the starting seat, state, steps to reach it, visible checks and expected server result.
3. Exercise the export early. A working Go toolchain alone says little about browser rendering. If the cloud image lacks a prerequisite, identify the exact failed command, continue independent work and leave the affected gate open.

## Cloud and local browser check

From the checkout root, use the [pinned tools and Linux template instructions](../../README.md#pinned-tools). Prepare the Go module cache, Godot editor and matching Web templates while downloads are available. Chrome or Chromium must run as an ordinary user with WebGL 2, a writable temporary directory, and local HTTPS and WSS available. For a restricted runner, provide the verified tool and dependency caches during environment setup.

```sh
set -e
git status --short --branch
git rev-parse HEAD
export GOTOOLCHAIN=go1.25.5
go version
godot --version
export CHROME="${CHROME:-chromium}"
"$CHROME" --version
go mod verify
go test ./...
go vet ./...
mkdir -p web
godot --headless --path frontend --import
godot --headless --path frontend --quit-after 3
godot --headless --path frontend --export-release Web
grep 'GODOT_THREADS_ENABLED = false' web/index.html
go vet -tags=uicheck ./tools/uicheck
go test -tags=uicheck -count=1 -v ./tools/uicheck
```

Set `CHROME` to the executable path if it has another name. On macOS with Google Chrome, use `export CHROME="/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"`. Check the reported Godot version against the pin and inspect its output for errors. Re-export after source changes. Keep the same export for related checks when its inputs have not changed.

The [opt-in Go check](../../tools/uicheck/browser_test.go) creates a fresh temporary SQLite store with shipped catalogs, provisions four test accounts, then creates and joins a room through the real API. The host starts the full room. Headless Chrome loads the exported Web client with a disposable profile cookie and opens Continue Game. TestSoloEntry also checks nickname creation, draft restoration and the first roll. The check requires a four-player setup projection over WSS. It uses a private debugging pipe and a test-only TLS server on loopback. Docker, Caddy, account secrets and a pre-existing game are unnecessary for this check. Use the [deployment instructions](../../README.md) separately to test the proxy or containers.

Open the PNGs in the directory printed by `TestExport`. Check the menu, Continue Game and the same live session at 360×640, 540×760, 844×390 and 1280×800. The test checks connectivity and state. A human or reviewing agent must still inspect the pixels, exercise the requested interactions and verify their consequences. Emulation does not establish physical device behavior.

## Working through a section

- Keep one writer on shared files. When delegation is requested, give the worker the current gate, exact scope, accepted evidence, stop condition and expected output paths. Follow the user's current model and effort choices. Keep staffing decisions out of permanent project requirements.
- **Reference only.** Capture the running baseline and compose a target in the same view. End the assignment. The coordinator opens both at phone size and records what passed or needs correction.
- **One playable sample.** Start a separate assignment only after acceptance. The coordinator compares target and live export at the same size, performs the real action and checks the result before expansion. Preserve navigation and existing commands.
- **Expansion.** Reuse accepted work. Test the hardest label, resize mid-decision, inspect a second seat, and verify recovery and the next usable action. A correction should name the visible defect and the smallest case that exposes it. Repeat the affected checks on the final export.
- If interrupted, inspect the working tree and actual outputs first. Resume at the first missing check. A worker stopping after inspection does not establish a failed build. A successful build does not establish a visual pass. Keep the checkpoint in the handoff so a new agent can continue without repeating the whole section.

## Extending the check safely

For a section-specific check, reuse `fixture(t)`, `launch(t, ts)` and `b.openRoom(ts.URL, tokens[seat], seat, dir)` in a tagged test beside `TestExport`. Use one fresh browser per seat you need with a separate capture directory. The random room ID and draw sequence can change. Use the visible controls or authorized API commands to reach a state. Keep any synthetic scenario isolated and label its starting assumptions. Never edit a persistent snapshot or copy a user's database into a test.

- Wait for the lobby response and the seat's projection. If login or room entry times out, open the latest login or lobby PNG. The click coordinates in `openRoom` assume the current 360×640 layout and one room. Confirm focus and update the coordinates only if the actual view changed. Never log tokens, network payloads or private hands.
- Bring the intended tab forward and set the viewport explicitly. A background tab can delay input or animation. If a click appears lost, check the latest authoritative version and phase before clicking again. A successful command advances once. An empty log can be valid. Compare the relevant balances, positions, ownership or decision makers directly.
- Check both the acting and receiving seats. Inspect the settled result after effects clear. Confirm the right player can act, inactive controls are absent, and retained data from the prior turn is identifiable.
- Browser cleanup is scoped to the test. The pipe closes and the test removes its profile and database on exit. Review captures stay in the printed temporary directory. Keep only useful, sanitized evidence in the section folder. Close extra manual test tabs as soon as their checks finish. If the machine slows down, check tab count, memory and disk before restarting services. Leave personal sessions and unrelated containers alone.

## Short replay on Linux or macOS

For motion, start recording after authentication. Use `b.capture(filepath.Join(dir, fmt.Sprintf("frame-%04d.png", i)))` around a real action, starting at zero. Keep one viewport and capture anticipation, peak, consequence and settled control. Measure elapsed time and record the frame cadence. For an evenly sampled 10 fps sequence, with FFmpeg available as an optional evidence tool, run in the frames directory

```sh
ffmpeg -framerate 10 -i frame-%04d.png -c:v libx264 -pix_fmt yuv420p -movflags +faststart replay.mp4
ffmpeg -v error -i replay.mp4 -f null -
```

Use the measured rate. Review the encoded file, including the last frame, and describe any cuts or timing changes. Preserve the sequence and peak still if no encoder is available. Record any outstanding replay requirement.

## Leave a resumable handoff

Record the source SHA, scope and IDs, accepted target and live paths, actor and observer, fixture recipe, exact checks run, expected and actual outcome, unresolved limits and next permitted step. Distinguish tests on earlier builds from checks on the final export. Use repository-relative links. Include elapsed time, retries and comparable usage windows when requested.

Check the staged file list and `git diff --cached --check`. Exclude generated exports, profiles, tokens, databases and unrelated files. When publishing is authorized, compare the pushed branch SHA with `git rev-parse HEAD`. A local-only commit still needs to be published before a fresh cloud checkout can use it.

## Review files

Keep new captures with the review or in a separate archive. Link to the evidence from the handoff. PNG and MP4 captures under this directory are ignored locally.

The [original UI reviews](https://github.com/Landak-Programmer/paizin-land-board/tree/8c28848683c40c75a3e7fc081a323e6b02da0b9e/docs/ui) and [earlier artwork revisions](https://github.com/Landak-Programmer/paizin-land-board/tree/8c28848683c40c75a3e7fc081a323e6b02da0b9e/docs/artwork/experiment-2) remain on the original experiment branch. Preserve that history while these links are in use.
