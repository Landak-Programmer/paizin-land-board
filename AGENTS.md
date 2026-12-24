# Goals

The primary goal is to stabilize the current implementation, fix defects, and preserve the established architecture.

Prioritize correctness, simplicity, and maintainability over introducing new features, abstractions, or architectural changes.

# Rules

## Git Workflow

- Start each task on `main` unless the user specifies a different branch.
- Before making changes, switch to `main` and run `git pull --ff-only origin main`.
- Preserve existing local changes. If a pull would overwrite a local edit, fetch the latest branch and compare the local patch with upstream. If upstream already contains the entire local patch and the file has no staged changes, clear the duplicate working-tree edit and retry the fast-forward. If there are unique changes or divergent commits, report the blocker before editing.
- When authorized to publish repository instruction changes, commit and push them and verify the checkout is clean for the instruction files changed.

## 1. Reuse Existing Implementation

- ALWAYS inspect the relevant existing code before making changes.
- Prefer reusing or extending existing logic rather than introducing new approaches.
- Introduce new logic only when the existing implementation cannot reasonably support the requirement.
- DO NOT duplicate functionality already available in the codebase.

## 2. Keep Tests Minimal and Relevant

- DO NOT overengineer unit tests.
- Write tests only when they provide meaningful validation of core functionality or prevent realistic regressions.
- Prefer simple, focused tests that verify observable behavior.
- AVOID excessive mocking, redundant test cases, and testing internal implementation details.

## 3. Preserve Existing Architecture

- ALWAYS follow the established project architecture, conventions, and patterns.
- DO NOT introduce new architectural patterns, frameworks, dependencies, or abstractions unless genuinely necessary.
- Prefer minimal, localized changes over broad refactoring.
- DO NOT refactor unrelated code while implementing a fix.

## 4. Avoid Unnecessary Backward Compatibility

- The project is under active development.
- DO NOT maintain obsolete interfaces, compatibility layers, or deprecated logic unless explicitly required.
- Prefer updating affected callers directly instead of introducing compatibility workarounds.
- DO NOT assume that removing backward compatibility permits destroying existing persistent user data.

## 5. Database Migrations

- Keep schema migrations strictly limited to structural database changes.
- NEVER introduce one-off data migrations, backfills, or data corrections into application code, startup logic, or scripts.
- When existing records require modification, update them directly in the database with explicit approval.
- Update the corresponding shipped defaults to ensure new profiles and full resets use the correct data.
- DO NOT modify or delete existing persistent data without explicit authorization.

## 6. Scope and Complexity

- Implement only what is necessary to satisfy the current task.
- AVOID speculative improvements, premature abstractions, and unnecessary configurability.
- DO NOT add features or infrastructure that were not requested.
- When multiple valid solutions exist, prefer the simplest solution consistent with the existing architecture.

## 7. Verification

- Run relevant existing tests and checks after making changes.
- Verify that the affected feature behaves correctly.
- DO NOT introduce unrelated changes solely to satisfy tests or tooling.
- Clearly report any checks that could not be completed.

## 8. Paizin Land boundaries

- For UI work, read [UI_GUIDE.md](UI_GUIDE.md) for the intended player experience and visual review criteria.
- For UI progression, follow the [execution workflow](UI_MASTERPLAN.md#execution-workflow-for-every-stage) for every batch. Apply the [shared school theme](UI_GUIDE.md#malaysian-school-art-direction) and [match composition](UI_GUIDE.md#compose-the-match-around-the-board) before reusing old visuals or generating new ones. Resolve the handoff, inspect a relevant visual reference, verify one live sample before expanding and log the result. Handle visual review autonomously. Keep planning-only and targeted requests within their stated scope.
- The owner authorized in-game use of all 68 Experiment 2 production exports listed in [production scope](CHARACTER_ARTWORK_PIPELINE.md#production-scope), including Honey v03 and runtime derivatives. Other AI-generated references and their crops remain outside the game. Keep masters and proofs offline. For character edits, restore only the needed master via [the private artwork archive workflow](docs/artwork/README.md). Do not commit restored sources or proofs.
- **Hard stop for UI batches:** follow the [mandatory visual checkpoints](UI_MASTERPLAN.md#mandatory-visual-checkpoints). End a reference-only assignment before any implementation dispatch or runtime edits. The coordinator must open and check the in-context reference before assigning one live sample, and inspect that sample before assigning expansion. Do not combine these assignments or replace the checks with a worker self-report.
- ALWAYS follow [ARCHITECTURE.md](ARCHITECTURE.md) and inspect the relevant implementations before adding logic. Keep each mechanic in its designated layer.
- Reuse existing mechanics whenever possible. Never create an alternative execution path or duplicate game rules across modules.
- Never bypass the game-state mutation interface. Only internal/engine.New and internal/engine.Execute create games or execute commands. Only engine internals may change a draft. Never implement authoritative gameplay rules in presentation, networking or persistence.
- Start content work with [CONTENT_GUIDE.md](CONTENT_GUIDE.md). Never silently invent gameplay rules. Record unconfirmed decisions in [GAME_RULES.md](GAME_RULES.md).
- If a feature cannot fit the architecture, identify the limitation before introducing a new approach. Update the architectural documentation whenever the architecture intentionally changes.
- Run `go test ./...` and `go vet ./...`. For frontend changes run the pinned headless Godot checks and Web export in README.md. Keep engine tests independent of browsers and databases.

## 9. Mandatory stack

The owner must explicitly approve any technology change. Always reuse implementations within this stack. Report incompatibilities before proposing alternatives. Never replace or reinterpret these constraints.

- Use Git and GitHub. Support Codex Cloud and local development. Preserve the version pins in README.md, go.mod, go.sum, Dockerfile and compose.yaml.
- The entire frontend is Godot 4.x GDScript. Use Compatibility rendering (WebGL 2.0), native 2D, Controls and native animation. Export single-threaded WebAssembly through Godot CLI for desktop and Android Chrome. Validate with headless Godot and Chrome or Chromium.
- One Go application owns authoritative game logic. Use Go Modules, native testing, net/http, JSON REST over HTTPS and github.com/coder/websocket over WSS. Authenticate and authorize on the server with one unique revocable static token per account, encrypted connections only. No guests, OAuth, JWT or external identity providers.
- Use database/sql, modernc.org/sqlite, native SQL and versioned structural SQL migrations. No ORM or external database.
- No Node.js or npm application dependencies, React, Vue, Angular, Svelte, Vite, Next.js or other web frameworks. No Phaser, PixiJS, Unity, alternative game engines, C#, TypeScript, PostgreSQL, MySQL, MongoDB, Redis, microservices or message brokers.
