# Paizin Land UI master plan

> Historical screenshots and artwork references may point to pre-cleanup commits. If those links are no longer visible on GitHub, retrieve the archived evidence following [the artwork archive workflow](docs/artwork/README.md). Runtime assets and the screen map are still in this repository.

Use this plan for progressive UI development. Start with the board, prove a complete turn, then expand the art as the game needs it. The plan covers the 720 workbook briefs at revision `4c29698`, including the 191 named assets. The [heroine revamp](#heroine-artwork-by-screen) adds 12 cast briefs beyond that workbook. Agents can work entirely from this repository.

## Current handoff

| Last verified stage | Resume | First action | Evidence |
|---|---|---|---|
| Experiment 2 · Heroine UI integrated | Review remaining device and gameplay checks | [Screen map](#heroine-artwork-by-screen) | [Web review](https://github.com/Landak-Programmer/paizin-land-board/blob/8c28848683c40c75a3e7fc081a323e6b02da0b9e/docs/ui/37-heroines/handoff.md) |

## Execution workflow for every stage

For a fresh session, see the [local and cloud workflow handoff](docs/ui/WORKFLOW.md) for disposable rooms, browser checks, replay capture and recovery after interruptions.

**Every batch inherits the [Malaysian school art direction](UI_GUIDE.md#malaysian-school-art-direction) and [full-screen match layout](UI_GUIDE.md#compose-the-match-around-the-board).** Apply these rules to the brief, reference selection, production and review. They override conflicting styling in older prompts, workbook labels, screenshots and prior work. Keep non-match screens visually consistent without adding a game board to menus.

**Scope first.** Keep workflow feedback in the shared rules. A screenshot critique or a statement of intended next work does not change stage instructions, completion status, evidence or the handoff. A request to plan, document or audit a workflow ends with the requested documentation or report. Do not generate artwork, implement a stage or advance the handoff for that request. For a targeted change, apply the relevant checks without expanding into unrelated stages. For “continue the UI”, run the following loop. The agent makes routine design decisions, compares results and fixes defects without waiting for user sign-off.

### Mandatory visual checkpoints

Run a visual batch as **separate assignments**. The project coordinator, not the implementation worker, controls when the next assignment is sent. This gate applies whether working alone or delegating; in a solo run, stop the reference turn and resume implementation in a separate turn only after the same evidence has been reviewed.

1. **Reference-only assignment.** Resolve scope against the current instructions and what actually ships. Capture the current view and return one target showing the intended result **in its actual game view, at phone play size**, with the affected seat, state, viewport and two or three observable acceptance criteria. The target must show the surrounding board, HUD, card or panel as applicable. An isolated sprite, identity sheet, older stage screenshot, passing build or verbal description is not enough. A verified existing in-context image may be reused if it shows the intended change. This assignment may create reference evidence only. Do not edit runtime code or production assets, dispatch an implementation worker, or advance the stage. End the assignment after reporting the exact files and scope.
2. **Coordinator review, then one sample.** Before issuing a new implementation assignment, the coordinator opens the actual baseline and target images, checks scope and verifies the acceptance criteria can be judged from them. Record the reference path, scope, state, viewport and findings in the handoff. If anything is missing, wrong or out of scope, do not issue an implementation assignment. Fix only the reference or report the blocker. If it passes, dispatch one worker for one live sample, using the verified target and narrow scope. The worker checks the exported game, reports live captures and stops. It does not expand, commit or start another section.
3. **Coordinator compares the live sample.** Open the live capture beside the target at the same play size. Check the recorded visual criteria and the relevant functional exit condition; a worker's claim or test log is not visual proof. If it fails, send a targeted correction for that sample only or report the blocker. Dispatch expansion only after a verified pass and only within authorized scope. If the owner asked to see the sample first, stop there for their review. These are coordinator checks, not routine user permission prompts.

Do not put reference, implementation and expansion in a single assignment with instructions to self-approve at the boundaries.

### 1. Resolve the work

- Read the handoff, the [evidence log](#evidence-log), the first unfinished step and its **Pass** and **Coverage** lines. Inspect the previous verified output and any earlier step named in the instructions. Open the actual source files and references. A checked box alone cannot establish what to reuse.
- If the handoff is stale, reconcile it with the current checkout and recorded evidence. Verify existing work before rebuilding it. Resume a partial batch at its first uncovered ID. If a prerequisite is missing, restore only what this batch needs and record the dependency. Keep working features intact.
- Resolve IDs using [Reading the steps](#reading-the-steps), [Named art batches](#named-art-batches) and [Reference lookup](#reference-lookup). Use the first applicable named batch or one coherent interaction. Split art work into at most one character, three locations or five cards or icons per batch. Separate ordinary outcomes, alternatives and recovery where needed.
- Write a short working brief before implementation. Identify the stage, exact IDs, inherited files, seat and state, intended change, what must stay consistent and observable pass conditions. Include how to reach the state with legitimate game actions. No Excel download or extra user prompt is needed.

### 2. Establish a visual target before building

Capture the current state for comparison. For a new state, use the closest existing view and record the difference. Inspect the actual pixels of the closest verified reference for this type of work. Check each reference against the shared visual rules before reusing it. Record what to carry forward and what to discard. A beautiful background, ornate frame or previously completed step cannot establish the visual standard on its own. Live game data governs layout, identities, text, choices and values.

Choose the applicable rows below. Combine rows for mixed interactions. Record the reference path and two or three visible features the implementation must preserve.

| Work | Reference to inspect or create | What must be visible in the result |
|---|---|---|
| Board, buildings and scenery | Neighboring tile and shared camera view | Matching perspective, bevel depth, directional shadows and a clear route at play scale |
| Portraits, pieces and poses | Identity source and actual portrait or piece crop | Consistent face, uniform and silhouette, readable expression, grounded feet for pieces |
| Cards, items and icons | Frame family and one related illustration at final size | Distinct subject, clean crop, coherent materials, space for live text and no emoji substitutes |
| HUD, menus and decisions | Closest verified screen and its controls | Actor, context and next action read in order. Pressed, disabled and pending states stay distinct |
| Movement, impacts and transitions | Existing motion capture or a short key-pose sequence | Clear origin, contact, consequence and settled result. The outcome survives shortened motion |
| Multi-seat outcomes, recovery and results | Prior interaction plus affected seat views | Correct recipient, public versus private information, lasting outcome and reachable next action |

If no suitable reference exists, establish **one representative target for the missing visual decision** before issuing the implementation assignment. Reuse an existing in-context source, compose a design study or use ImageGen to explore the intended in-game design. Use the brief below. Inspect it, correct inconsistencies and save the reusable source under a stable repository path. A state variant that reuses a verified component only needs the existing reference and a defined change. Never treat a rough baseline as the quality target.

> Create one [asset, view or short pose sequence] for [state and subject]. Match [attached source] in [specific features]. Change only [visible difference]. Compose for [viewport or crop] with [focal point and safe area]. Preserve [identity, lighting, scale or hierarchy]. Leave [live fields] editable. Exclude unrelated controls, slide furniture, fake data and generic placeholders. The result must show [observable visual checks].

Include this direction in every visual brief, adapting the subject to its role.

> Simple Malaysian school. Original stylized 2.5D miniature game art, clear shapes, matte surfaces, consistent scale and soft upper-left light. Keep the subject readable at play size. Use quiet surroundings and a single focal point. No photorealistic wallpaper, metallic trim, oversized frames or ornamental clutter. For a match scene, float compact controls over one continuous world and keep the route, active piece and decision clear. For an isolated asset, omit the rest of the scene and all unrelated UI.

Replace every bracketed field from the working brief. Keep new references separate from runtime assets. Preserve sources, rights and creation settings. If a tool is unavailable, use an existing compatible technique or continue independent work. Document a real blocker if the target still cannot be established.

### 3. Prove one sample, then expand

Before polishing artwork, check the live composition. For match work, verify that the world fills the viewport, controls overlay it and the primary action fits without scrolling. If the affected layout fails, address the layout within scope before decorating it. For other assets, check the intended crop, visual hierarchy and available space in their actual destination. Record unrelated defects without expanding the task.

1. Integrate the smallest representative unit into the running game with real state and existing controls. Keep the surrounding experience usable. Use the same camera, framing and seat as the baseline where possible.
2. Inspect the live capture beside the target at phone size, then inspect the relevant detail at full size. Name each visible mismatch, change the source responsible and recapture. Check for flat stand-ins, generic controls, inconsistent scale, muddy contrast, clipped content and effects hiding a decision.
3. Expand only after that sample passes the applicable visual checks and the relevant part of the stage’s **Pass** line. Reuse the verified asset or component for related states. Inspect the expanded batch in context, including the hardest crop or longest label. A failed sample stays in the current batch until corrected.
4. Continue through the requested scope. Use the separate assignments and coordinator checks above at each batch boundary. Do not request routine design approval or generate every possible reference up front.

### 4. Verify the integrated result

- Follow [UI_GUIDE.md](UI_GUIDE.md) and the checks in [AGENTS.md](AGENTS.md) and [README.md](README.md). For frontend changes run the pinned Godot import, headless startup and Web export, then exercise the exported game in a supported browser.
- Inspect 540 × 760, 360 × 640, 844 × 390 and desktop. Resize during a decision. Check the active seat and any affected observer or recipient. Verify the normal path, relevant alternatives and recovery. For motion, inspect the transition and a settled still. Recheck the prior interaction that leads into this one.
- Compare against the reference **and** the step’s functional exit condition. Record what changed visibly and what the player can now do. A concept image, passing build, code review or textual claim cannot substitute for seeing the live result.
- If a check fails, fix and rerun it. If verification is genuinely blocked, keep the step open, preserve progress and name the exact unrun check and recovery action. Never record an unobserved pass.

### Visual acceptance for every batch

For each applicable test, log the observation and evidence path. Fix a failed test before marking the batch verified. Explain any inapplicable test briefly.

| Inspect | Pass condition |
|---|---|
| First glance | At phone size the subject and current action stand out before borders, scenery or secondary controls. |
| Setting and depth | School details are recognizable without relying on a photograph. Raised objects share perspective, light and ground contact. Flat UI symbols stay clean at their actual size. |
| Composition | In play, the world continues behind the HUD. No page scrollbar, detached panel stack, clipped route or unanchored occupants. On other screens the task remains clear without competing decoration. |
| Interaction | Inspect rest, action and result as applicable. Check that pending state, resizing and opening secondary controls preserve the decision and board position. |
| Consistency | Compare with the preceding verified work. Identify the shared material, palette and scale. Remove legacy gold framing and visual noise from the affected surface before reuse. |

### 5. Leave a reproducible handoff

Append a row to the evidence log per completed or interrupted batch. Use paths another agent can open, with the source revision and reproduction steps where useful. Keep durable, sanitized reference and comparison evidence with the project. Exclude tokens, private account details, hidden hands and machine-only temporary paths. Reuse existing captures rather than duplicating identical files.

| Status | When to use | Handoff action |
|---|---|---|
| In progress | Some IDs or checks remain | Keep the step unchecked and identify the next state or ID |
| Blocked | A concrete dependency prevents completion | Record the failed attempt, remaining check and exact recovery action |
| Verified batch | This batch passed visual and functional checks | Record created and reused IDs, then resume the next uncovered batch |
| Verified stage | Every required ID is accounted for and the complete exit test passed | Check the step, update the current handoff and point to the next step’s first batch |

A reused ID needs a source path and a verified state. A paired X entry needs both a peak and the sequence. Record a deferral only for an explicitly optional, unsupported concept. Never count missing required work as reused or deferred. At each transition, carry forward the verified sources and decisions, then check that the next agent can start from the handoff alone.

## Shared production rules

**Character artwork scope.** Stages 01–36 record the verified game with live names, relationship data, generic symbols and item icons. The [heroine revamp](#heroine-artwork-by-screen) defines the authorized illustrations for those flows. Historical exclusions describe the baseline. They do not cancel the new briefs. Track design and production approvals in the [production scope](CHARACTER_ARTWORK_PIPELINE.md#production-scope). Keep player HUD marks and board pieces separate. Follow the [artwork pipeline](CHARACTER_ARTWORK_PIPELINE.md) for offline work and [project boundaries](AGENTS.md#8-paizin-land-boundaries) for integration.

**Review assets together.** Individually attractive images can look unrelated in play. Compare a small set of neighboring assets at their real display sizes before expanding production. Match perspective, relative scale, contact shadows, edge sharpness and detail density. Check that the action and pieces remain easier to read than the scenery.

**Choose the method by what must stay consistent.** Use shared geometry or a common render setup for repeating shapes, editable layers for markings and live Godot controls for text and interaction. For illustrated subjects, carry forward a common identity reference and lighting direction. Correct recurring mismatches in the shared source before producing more variants.

- **Source of truth.** Read [GAME_RULES.md](GAME_RULES.md), [CONTENT_GUIDE.md](CONTENT_GUIDE.md) and [ARCHITECTURE.md](ARCHITECTURE.md). Consult the current room and `internal/store/default_*.go` for names, order and content. The Go engine determines actions, costs, outcomes and visibility. The client presents confirmed state. Record catalog changes by stable content key when numbering drifts.
- **Depth.** Target a miniature Malaysian campus with raised bevels, visible side faces, planted pieces, layered silhouettes and contact shadows. Start with an orthographic 45° azimuth, 35° elevation and upper-left light as a proposal. Preserve the verified camera. Blender can render offline sprites. Godot remains native 2D with Compatibility rendering.
- **Style.** Start with compact player pieces, matte cream surfaces, muted green, ink and one teal interaction accent. Reuse the verified palette, piece silhouettes, proportions and pivots. Leave room for live names and values. Use original illustrated symbols and legible silhouettes.
- **Generation brief.** For each needed image, specify one subject and state, attach the closest verified source and actual crop, name the details to preserve and describe the change. Request one isolated asset with clear margins or one scene composed for the target viewport. Exclude decks, annotation panels, fake labels, emoji and unrelated controls. Review the result at actual display size before reuse. Save editable sources, settings, origin, rights and any attribution alongside the work.
- **Suggested crops.** Square miniature or icon, 2:3 full figure or card, 4:3 illustration window, 9:16 phone composition adapted to the real viewport. Keep text and interactive regions separate. Check alpha edges, readable tap targets and focus. Never make a secret hand visible to another seat.
- **Motion.** Use the same subjects and camera through anticipation, travel, contact, impact, recovery and settled result. Inspect a peak frame and the whole sequence. Draw a six-beat storyboard only when timing or staging remains unclear. Short motion must leave the same readable outcome and usable next control.

## Reading the steps

Every step has a checkbox, work instruction, exit check and coverage IDs. IDs identify reference intent, not a generation count. Ranges are inclusive. The current step and the verified sources replace the old Excel batch order and attachment instructions.

| Prefix | Coverage | Prefix | Coverage |
|---|---|---|---|
| D | 8 direction studies folded into the work | S | 130 screen states |
| L | 40 locations and 12 scenery elements | U | 101 components and variants |
| C | 107 cast briefs (95 original + 12 new) | I | 73 icons |
| A | 50 Action cards | H | 18 Heroine cards |
| G | 56 Global cards | F | 71 visual effects |
| X | Paired motion and storyboard, e.g. X009 covers M009 and B009 | M and B | 33 peaks and 33 sequences |

## Visual direction

- [x] **01 · Campus and HUD**
  - Inspect the current board and capture the same seat at both target sizes. Compose Gate, a raised tile, the route and a compact four-seat HUD with one primary command.
  - **Pass** — The active tile, next action and spendable balance read together. Record the camera, palette, tile footprint, control states and baseline capture.
  - **Coverage** — D001–D002, D004–D005, L001, L051, U001–U014

- [x] **02 · Identity UI and optional artwork slots**
  - Keep the existing player names, seat marks and active/local cues in the HUD. Use the existing heroine Details view for a representative identity entry backed by real game data. Verify or provide a reusable optional artwork slot on that entry, shared by heroine identity UI rather than hardcoded to one heroine. Use no portrait art: the supported empty state uses the live name and, if helpful, an existing generic mark. Do not change relationship state, put heroines in player seats or generate runtime artwork. ImageGen may be used for a portrait-free design reference.
  - **Pass** — At 360 × 640 and 540 × 760, the four seat names and marks stay readable, the local and active seats remain clear, and heroine names and heart counts remain visible without art. An empty art slot does not block inspection, dismissal or return to the live decision. Keep the stage unchecked until the visual checkpoints and live checks pass.
  - **Coverage** — U015–U016 (seat display), U064 (optional heroine artwork slot only).
  - **Baseline scope** — The identity entry was verified without artwork. C042 remains excluded. D003 and C041 belong to 03’s player board pieces.

- [x] **03 · Chibi pieces**
  - Start from 01’s verified board pieces and seat marks, not a portrait. Fit a planted player piece to 01’s tile and test the four-piece arrangement.
  - **Pass** — Feet meet the surface, contact shadows agree and no seat hides another. Record pivot and scale.
  - **Coverage** — D003, C041, C044, L047, L052 (player pieces only)

- [x] **04 · Card language**
  - Use 03’s board scale for one Action, Heroine and Global example each. Compose separate fronts, backs, art windows and live labels. The verified Meet Yaz baseline uses the generic card symbol.
  - **Pass** — Jalan Pintas, Meet Yaz and Perhimpunan Pertama are recognizable at play size. Save one reusable frame family.
  - **Coverage** — D007, A001, H001, G001, U087–U092

- [x] **05 · Controls and feedback**
  - Apply 04’s frames to a real reveal. Exercise press, focus, confirmation, inspection, return and a short glint. Assemble the five masters in one coherent review of the same turn.
  - **Pass** — One decision stays reachable with motion shortened. Save control sources, effect settings and the five reference paths together.
  - **Coverage** — D008, F001, F014–F017, U036–U040, I068–I071

## First playable turn

- [x] **06 · Board geometry**
  - Use 05’s verified visual direction and 01’s footprint. Place DM, Grand Stand and Bilik Disiplin relative to Gate. Fit ground, paths, scenery and focus controls around the existing route.
  - **Pass** — Trace the shipped 40 spaces clockwise. Keep the room order and current names. Check overlap at both sizes.
  - **Coverage** — L011, L021, L031, L041–L045, S021, I067

- [x] **07 · Player HUD**
  - Anchor 06’s active piece to its panel. Show actor, observer, turn, stats, balances, history and the command tray. Reuse 02’s seat names and emblem/pawn marks; no player portraits.
  - **Pass** — An observer can inspect public facts and return without acting. Only usable reputation appears spendable.
  - **Coverage** — S015–S018, S020, U017–U019, U022–U027, I024–I029, I034, I038–I039

- [x] **08 · Roll**
  - Use 07’s command tray to animate one confirmed roll, then single die, comparison, reroll and doubles. Derive six faces from one die design.
  - **Pass** — The retained throw and accumulated total stay visible. Doubles wait for the extra throw before travel.
  - **Coverage** — D006, S022–S026, S032, U096–U101, I030, I044, F003–F005, F007, X001–X002

- [x] **09 · Travel and landing**
  - Move 08’s result along 06’s path. Exercise fixed distance, reverse, swap, skip, Gate crossing, landing and a Kantin reward in separate cases.
  - **Pass** — The piece settles on the confirmed space. Ordinary intermediate spaces do not trigger events. Reward feedback precedes the draw.
  - **Coverage** — S031, S033–S039, F008–F013, F026, F030–F032, X004–X008, X015

- [x] **10 · Draw and decide**
  - Follow 09’s landing with 04’s card. Test instant reveal, Bas Sekolah choices, choose one, resolve both and discard when offered.
  - **Pass** — Only the chooser sees actionable controls. A relocation cannot create a second landing event.
  - **Coverage** — S040–S045, U095, F018, F021, X009–X010, X013, A002–A004

- [x] **11 · Location and turn end**
  - Carry 10’s result to Library. Exercise own, unowned, special and rival states, conquer or pass, pay, ownership flag, income and handoff. Retain current fight access.
  - **Pass** — Run one complete turn through the next seat and P4 to P1. Verify a card relocation skips the old property. Save a short replay of the turn.
  - **Coverage** — L029, L046, S076–S079, S083, S085, S117–S119, U044–U046, U048, I047, I050–I053, F002, F029, F046–F049, F054, X020–X021, X029

## Character and room flow

- [x] **12 · Seat identities**
  - Use 11’s turn as a pose test. Finish the P1, P2, P3 and P4 pieces and marks from 03 separately. Reuse idle, walk, jump, landing, attack, guard, recoil, win and lose motion where possible.
  - **Pass** — Each seat’s name, piece and mark agree through handoff. Pose studies are covered by actual animation when legible.
  - **Coverage** — C043, C045–C055, C057–C069, C071–C083, C085–C095 (player pieces and poses only).
  - **Scope notes** — C044 comes from 03; ~~C056, C070, C084~~ are out of scope.

- [x] **13 · Heroine identity presentation (no artwork)**
  - The verified baseline uses 02’s shared identity entry and optional art slot across Yaz, Alyaa, Roze and Honey. Keep live identities consistent in details, cards and later encounters.
  - **Pass** — The four names remain distinct and readable without artwork; an empty art slot does not block an interaction.
  - **Baseline coverage** — Identity fields only. Track the planned artwork separately in the [heroine map](#heroine-artwork-by-screen).

- [x] **14 · Entry and rooms**
  - Use the campus visuals and 12’s seat marks in the title, private login, game list, create, join, resume, waiting, leave and host cancellation views. Do not depend on cast artwork.
  - **Pass** — Room codes remain distinct from credentials. Verify one host and one joining seat. Exclude tokens from evidence.
  - **Coverage** — S001–S008, U028–U031, I037, I064

- [x] **15 · Setup and opening**
  - Take 14’s room through ability, house, class, One and Only focus, readiness and opening. Work in groups of five abilities, four houses and four classes.
  - **Pass** — Host rolls first. Pre-roll affiliation edits preserve ability. Setup feeds the same HUD as 07.
  - **Coverage** — S009–S014, S019, I001–I018, I040–I041, I048–I049, U032–U035

## Action cards and exceptions

- [x] **16 · Hand and inventory**
  - From 15’s opening, test empty inventory then received items, passive stacks, private usable cards, reserved draws and spent allowance.
  - **Pass** — Opponents see public passives and usable counts only. Summon Kamal has no invented activation.
  - **Coverage** — S046, S048–S051, S056–S057, U056–U061, U063, U093–U094, I019–I023, I031–I032, I056–I058, F019–F020, F033, X011

- [x] **17 · Targeting and reactions**
  - Use 16’s hand to select an opponent, copy, sabotage, inspect, block and transfer. Show source, recipient and consumed copies.
  - **Pass** — Compare both seats. A private inspection is a snapshot. A blocked effect cannot show a successful hit.
  - **Coverage** — S047, S052–S055, S058, U062, F022–F025, F027, F034–F036, X012, X014

- [x] **18 · Movement exceptions**
  - Apply 17’s interception feedback to three doubles and Surat Doktor. The verified Yaz adjustment and Honey bonus use live names and existing feedback.
  - **Pass** — Distinguish natural dice from adjustments. Punishment cancels movement and Gate reward unless prevented.
  - **Coverage** — S027–S030, F006, X003

- [x] **19 · Action library**
  - Use 18’s dice and 16–17’s storage and reaction states. Cover remaining instant, passive and usable cards in catalog order with the same window as 04.
  - **Pass** — Each shipped card maps to the correct title, effect and mode. Preview one of each mode in the live frame.
  - **Coverage** — A005–A050

## Property and combat

- [x] **20 · Property modifiers**
  - Apply 19’s cards to 11’s locations. Show prerequisites, insufficient funds, discounts, block completion, bypass, protection and flood overlays.
  - **Pass** — The displayed cost, ownership and disabled reason agree with the live offer. No baked prices.
  - **Coverage** — S080–S082, S084, S086–S088, U047, U049, U055, I045, I062–I063, L048–L050, F050–F053, F055

- [x] **21 · Fight preview**
  - Open a contest on 20’s rival tile. Compare both powers, multipliers, odds, boosts, eligibility and both payment outcomes before commitment.
  - **Pass** — Test Library and Court Basketball. A player can distinguish entry requirement from victory payment.
  - **Coverage** — S089–S091, U050–U052, I042–I043, F057, F061

- [x] **22 · Fight settlement**
  - Use 21’s two combatants for clash, defense, win, loss, retry, reduced penalty, blocked takeover and Comeback Kid. Split attack, defense and retry checks.
  - **Pass** — Resolve once after the final outcome. A prevented takeover retains the flag and suppresses victory payment.
  - **Coverage** — S092–S099, F058–F060, F062–F065, X022–X026

- [x] **23 · Sparring and debt**
  - Reuse 22’s clash for a separate sparring test. Follow a shortfall through appeal, property surrender, remaining debt and settlement.
  - **Pass** — Sparring never transfers ownership. An out-of-turn debtor can act. Show actual claimable value before surrender.
  - **Coverage** — S100–S106, U053–U054, I046, F037, F056, X027

## Relationships

- [x] **24 · Friendship**
  - Reuse 23’s confirmed choice and payment presentation for Meet, ordinary, item and special encounters, and reuse the heroine identity display from 13. Show affinity, requirements, consolation, earned hearts and friendship perks.
  - **Pass** — Test a failed requirement and advancement to Heart 3. Use one five-slot control for all six fill states.
  - **Coverage** — S059–S067, U065–U066, U069, U071, U081–U086, I054, F028, F038–F041, X016–X017

- [x] **25 · Romance**
  - Build on 24’s hearts with generic private invitation and confession cards, partner choice, date, commitment, unavailable state and Heart 5.
  - **Pass** — Verify items, eligible phase and partner restrictions. Keep romance separate from the basic Action allowance.
  - **Coverage** — H017–H018, S068–S074, U067–U068, U070, I055, F042–F045, X018–X019

- [x] **26 · Encounter library**
  - Use 25’s partner presentation and 13’s live identity fields. The verified baseline covers the four encounter types per heroine with generic symbols and matching item icons.
  - **Pass** — Check Yaz with Pensil, Alyaa with Bola, Roze with Buku Nota and Honey with Nasi Goreng. All 18 cards fit the same frame.
  - **Coverage** — H002–H016

## School and match end

- [x] **27 · Calendar and announcements**
  - Reuse 26’s card window for Global draws. Display current progress, next milestone, schedule, history, group winners and private outcomes.
  - **Pass** — Progress counts Global draws out of 25. Dismissing an announcement locally does not block another seat.
  - **Coverage** — S107–S111, S115, I033, I059, U020–U021, U072–U073, U075–U076, F066–F068, X028

- [x] **28 · Scheduled changes**
  - Advance 27’s timeline through scheduled milestones, mass relocation, temporary rule changes, final exams and Farewell. Split at midyear.
  - **Pass** — No extra landing from Global movement. Check expiry, romance location exception and Farewell rewards before the last bell.
  - **Coverage** — G002–G009, S075, S112–S114, S116, U074, I060–I061

- [x] **29 · Random events**
  - Use 28’s public and private result patterns to cover the random pools by interval. The baseline reuses locations, player pieces and effect art.
  - **Pass** — All 47 random definitions map to the correct interval. A match uses 16 of them alongside nine scheduled events.
  - **Coverage** — G010–G056

- [x] **30 · Results**
  - Close 29’s calendar with Habis Sekolah. Compose individual win, loss, shared victory, score breakdown and lobby return.
  - **Pass** — Global 25 stops immediately. All tied leaders remain visible after celebration. Check each total against the three balances.
  - **Coverage** — S120–S124, U077–U079, F069–F071, X030–X033

- [x] **31 · Recovery and abandonment**
  - Separate 30’s scored ending from abandonment. Test pending requests, disconnect, resume, stale action, voting, withdrawal and abandoned rooms.
  - **Pass** — Three votes end without a winner. A resumed private decision survives. No automatic retry or timeout.
  - **Coverage** — S125–S130, U041–U043, U080, I065–I066

## Campus completion and release

- [x] **32 · Gate to DM**
  - Resume 31’s room and inspect 06’s first edge. Complete the nine spaces after Gate using the current footprint.
  - **Pass** — Check shared occupancy, names and landing visibility at the water tank approaching DM.
  - **Coverage** — L002–L010

- [x] **33 · DM to Grand Stand**
  - Match 32’s scale on the next edge, from Dobi through Bilik Saka.
  - **Pass** — Verify Kantin, Koperasi and Bilik Gym reward cues remain distinct from ownership.
  - **Coverage** — L012–L020

- [x] **34 · Grand Stand to Bilik Disiplin**
  - Use 33’s lighting on the sports edge. Reuse Library from 11 and complete the surrounding spaces.
  - **Pass** — Court, fields, pond and academic spaces read distinctly. Library stays in its correct slot.
  - **Coverage** — L022–L028, L030

- [x] **35 · Bilik Disiplin to Gate**
  - Continue 34’s edge treatment from Bilik Robotik through Dewan. Inspect the seam back to Gate.
  - **Pass** — All 40 positions are accounted for once, with four recognizable corners and legible tokens.
  - **Coverage** — L032–L040

- [x] **36 · Integrated review**
  - Replay the complete 35 board through setup, choice, combat, romance, reconnect and final standings. Review settings, help, audio and motion symbols only where supported.
  - **Pass** — Record unsupported optional concepts as deferred. Verify mobile and desktop, short motion, private state and final results. List unresolved gaps and evidence.
  - **Coverage** — I035–I036, I072–I073

## Named art batches

Use the names to find the matching definition. Read its actual effect before choosing the illustration. Finish one row at a time. Tick off completed batches in the evidence log. For setup, use I001–I010 for abilities, I011–I014 for houses, I015–I018 for classes and I019–I023 for the five items. The [card illustrations](#card-illustrations) pair H001–H018 with the C briefs for the revamp. F038–F045 and X016–X019 cover effects and motion independently of the drawings.

| Step | Batch | Subjects in order |
|---|---|---|
| 01 | L001 | Gate |
| 06 | L011 | DM |
| 06 | L021 | Grand Stand |
| 06 | L031 | Bilik Disiplin |
| 11 | L029 | Library |
| 32 | L002–L004 | Surau Lelaki, Blok D, Ampaian |
| 32 | L005–L007 | Taman Gallantry, Blok A, Bilik Sakit |
| 32 | L008–L010 | B-02-03, Blok B, Tangki Air |
| 33 | L012–L014 | Dobi, Blok C, Kantin |
| 33 | L015–L017 | Koperasi, Bilik Band, Blok Teknikal |
| 33 | L018–L020 | Bilik Gym, Parking Bas, Bilik Saka |
| 34 | L022–L024 | Rumah Paizin, Padang Sahara, Court Basketball |
| 34 | L025–L027 | Padang Oasis, Kolam Kura-kura, Makmal Sains |
| 34 | L028 | Bilik Guru |
| 34 | L030 | Bilik Paizin |
| 35 | L032–L034 | Bilik Robotik, Bilik Kaunseling, Blok Oren |
| 35 | L035–L037 | Blok USM, Parking Kereta, Galeria SMSS |
| 35 | L038–L040 | Gazebo, Dataran Perhimpunan, Dewan |
| 04 | A001 | Jalan Pintas |
| 10 | A002–A004 | Tertinggal Buku, Bas Sekolah, Salah Jalan |
| 19 | A005–A009 | Bantu Junior, Pelajar Contoh, Wakil Sekolah, Kantoi Tidur, Ponteng Prep |
| 19 | A010–A014 | Kantoi Bawa Phone, Anugerah Pengetua, Kebanggaan Sekolah, Kes Disiplin Berat, Skandal Satu Sekolah |
| 19 | A015–A018 | Workout Petang, Study Sampai Malam, Kem Motivasi, Pilih Aktiviti Kokurikulum |
| 19 | A019–A022 | Kad Kebal, Surat Doktor, Geng Dorm, Nama Baik |
| 19 | A023–A027 | Hak Istimewa, Energy Drink, Nota Bocor, Cuti Kecemasan, Tukar Dorm |
| 19 | A028–A032 | Ajak Sparring, Kawasan Larangan, Kunci Pendua, Peta Sekolah, Slow and Steady |
| 19 | A033–A037 | Kasut Sukan, Beg Berat, Double Ticket, Semangat Membara, Bendera Putih |
| 19 | A038–A042 | Second Chance, Langkah Terancang, Sabotaj, Copy Homework, Walkie Talkie |
| 19 | A043–A047 | Surat Rayuan, Buang Sial, Peluang Kedua, Nasib Berganda, Senior Backup |
| 19 | A048–A050 | Kabel Kuat, Surat Kebenaran, Sijil Penyertaan |
| 04 | H001 | Meet Yaz (frame, live content and existing generic symbol) |
| 25 | H017–H018 | Date Invitation, Confession |
| 26 | H002–H004 | Teka-Teki Yaz, Kotak Pensil, Jalan Rahsia |
| 26 | H005–H008 | Meet Alyaa, Latihan Bersama, Latihan Bola Keranjang, Cabaran Alyaa |
| 26 | H009–H012 | Meet Roze, Study Group, Nota Peribadi, Projek Keusahawanan |
| 26 | H013–H016 | Meet Honey, Jogging Petang, Belanja Makan, Jom Jalan-Jalan |
| 04 | G001 | Perhimpunan Pertama |
| 28 | G002–G005 | Larian Jalan Raya, Hari Sukan Tahunan, Peperiksaan Pertengahan Tahun, Cuti Pertengahan Tahun |
| 28 | G006–G009 | Hari Kantin, Peperiksaan Akhir Tahun, Majlis Perpisahan, Habis Sekolah |
| 29 | G010–G014 | Pendaftaran Kelab, Pembahagian Alat Tulis, Gotong-Royong Perdana, Sesat Cari Kelas, Pemeriksaan Uniform |
| 29 | G015 | Pertandingan Kelas Terbersih |
| 29 | G016–G020 | Latihan Rumah Sukan, Pertandingan Tarik Tali, Kecederaan Semasa Latihan, Kejohanan Bola Keranjang, Semangat Kesukanan |
| 29 | G021 | Perbarisan Rumah Sukan |
| 29 | G022–G026 | Kelas Tambahan, Soalan Bocor, Study Group, Cikgu Tak Masuk Kelas, Lawatan Perpustakaan |
| 29 | G027 | Pertandingan Debat |
| 29 | G028–G032 | Spot Check, Jualan Buku Terpakai, Pertukaran Hadiah, Kem Motivasi, Pemeriksaan Asrama |
| 29 | G033 | Program Mentor Mentee |
| 29 | G034–G038 | Blackout Asrama, Sambutan Hari Guru, Pergaduhan Besar, Surat Cinta Tersebar, Hari Tanpa Kerja Rumah |
| 29 | G039 | Pertandingan Menghias Kelas |
| 29 | G040–G044 | Jualan Murah, Pertandingan Memasak, Cabutan Bertuah, Pengunjung VIP, Banjir Kilat |
| 29 | G045–G049 | Jalan Ditutup, Rompakan Locker, Pertandingan Kawad Kaki, Karnival Sains, Sambutan Hari Kemerdekaan |
| 29 | G050 | Minggu Ulang Kaji |
| 29 | G051–G055 | Pemulangan Buku Teks, Kenangan Bersama, Anugerah Pelajar Harapan, Jualan Akhir Tahun, Pengakuan Terakhir |
| 29 | G056 | Sesi Bergambar |

## Heroine artwork by screen

**Integration authorized · all 68 frames.** Use Honey’s approved C031 and C032 v03 sheets, [tunic palette](CHARACTER_ARTWORK_PIPELINE.md#honeys-approved-tunic-palette) and [stationary skirt](CHARACTER_ARTWORK_PIPELINE.md#honeys-approved-skirt). Use all 17 [Honey production v03 exports](docs/artwork/experiment-2/honey/production-v03/exports/) for the game. For Roze, use the [C021 and C022 v03 sheets and 17 production frames v02](docs/artwork/experiment-2/roze/production-v02/README.md) with her [approved uniform palette](CHARACTER_ARTWORK_PIPELINE.md#rozes-approved-uniform-palette). For Yaz, use the approved [C001 v03 identity study, C002 v02 turnaround and all 17 production frames v02](docs/artwork/experiment-2/yaz/production-v02/README.md) with her [C096 uniform palette](CHARACTER_ARTWORK_PIPELINE.md#yazs-approved-uniform-palette). Alyaa’s [C011 and C012 v03 sheets and 17 production frames v02](docs/artwork/experiment-2/alyaa/production-v02/README.md) are approved with her [C099 palette](CHARACTER_ARTWORK_PIPELINE.md#alyaas-approved-uniform-palette). The stage 36 baseline uses names, icons and effects. Its screenshots show which information and actions must survive the redesign. They do not set a limit on illustration size or count.

### Reference IDs

C identifies a visual brief, H a card and S a screen state. Each heroine has **two design sheets, ten required UI briefs and one optional chibi**. Across the cast that means 48 required briefs and four optional ones. Expression sets contain several exports. Reusing a pose in a different crop does not require another ID.

| Artwork | Yaz | Alyaa | Roze | Honey | Where it belongs and why |
|---|---|---|---|---|---|
| Identity sheet | C001 | C011 | C021 | C031 | Design reference for face, proportions, palette and personality. Keeps small portraits and large cards recognizable as the same person. |
| Turnaround | C002 | C012 | C022 | C032 | Front, side and rear reference for costume and anatomy. Keeps the figure consistent when she turns, walks or reaches forward. |
| Portrait | C003 | C013 | C023 | C033 | One and Only selection S012, directory tabs S059, partner selection S070 and perk notices. Faces let players compare names quickly in a small space. |
| Expression set | C004 | C014 | C024 | C034 | Status, encounter reactions and romance completion. A change of expression distinguishes a lasting relationship from a particular event without redrawing the body. |
| Chibi · optional | C005 | C015 | C025 | C035 | Alternative small perk marker only if the portrait loses its distinguishing features. Board pieces and HUD seats belong to players. |
| Meet greeting | C006 | C016 | C026 | C036 | S060–S062. An open palm welcomes the player on repeat encounters before the result is known. |
| Item offer | C007 | C017 | C027 | C037 | S064. Two hands offering the matching item show who gives it to whom. Keep the prop visible beside the exact award. |
| Friendship wave | C008 | C018 | C028 | C038 | S066–S067 and S075. A smile and small wave acknowledge an earned heart or a farewell. Distinguish this celebration from the initial greeting. |
| Date walk | C009 | C019 | C029 | C039 | H017 / S068–S071. Walking beside an unseen companion puts the selected player in the scene without drawing four player pairings. |
| Confession response | C010 | C020 | C030 | C040 | H018 / S073–S074. The player confesses. Show the heroine listening, then holding the received sealed note close to her chest. Use a separate note layer to control the reveal. |
| Neutral standing | C096 | C099 | C102 | C105 | Details and Inspect S059 / U064. A relaxed pose with empty hands works at any heart level and leaves room for the status information. |
| Ordinary activity | C097 | C100 | C103 | C106 | S063. The heroine’s everyday interest makes a recurring invitation recognizable before the player reads the rewards. |
| Special activity | C098 | C101 | C104 | C107 | S065. A distinct gesture or prop signals a different decision from the ordinary activity without implying which option wins. |

C041–C095 remain reserved for the existing player briefs. C096–C107 add three briefs per heroine. Reusing an ID preserves its subject only. No prior illustration is selected.

### Status and expression variants

[One and Only](https://github.com/Landak-Programmer/paizin-land-board/blob/8c28848683c40c75a3e7fc081a323e6b02da0b9e/docs/ui/15-setup/expansion/focus.png) shows the four named portraits together at the same scale. Menu → Details opens the directory. Inspect from an encounter or a selected romance review opens the corresponding heroine. Show a larger standing figure beside the live name, partner or unclaimed state, four player heart counts, perks and the viewer’s next requirement or blocking reason. Keep class, house, locations and item requirements available on inspection. Closing the view restores the pending choice.

Compare the existing entries for [Yaz](https://github.com/Landak-Programmer/paizin-land-board/blob/8c28848683c40c75a3e7fc081a323e6b02da0b9e/docs/ui/13-identity/expansion/yaz.png), [Alyaa](https://github.com/Landak-Programmer/paizin-land-board/blob/8c28848683c40c75a3e7fc081a323e6b02da0b9e/docs/ui/13-identity/expansion/alyaa.png), [Roze](https://github.com/Landak-Programmer/paizin-land-board/blob/8c28848683c40c75a3e7fc081a323e6b02da0b9e/docs/ui/13-identity/expansion/roze.png) and [Honey](https://github.com/Landak-Programmer/paizin-land-board/blob/8c28848683c40c75a3e7fc081a323e6b02da0b9e/docs/ui/13-identity/expansion/honey.png). Use the viewer’s relationship for the standing expression. Key artwork by heroine ID so sorting the tabs never swaps characters. A different player’s partnership stays visible in the label. A public event reaction belongs to the named participant in that event.

| Face variant | When to use it | What it communicates |
|---|---|---|
| Neutral · included in standing | Hearts 0–2 and a general inspection without a selected relationship | A relaxed welcome leaves progress to the live heart counts. |
| Laugh | Friendship gain and Heart 3 perk | Happiness at achieving a milestone. Use a relaxed smile from this layer for the settled Heart 3 standing view. |
| Wink | Heart 4 after a confirmed date | A playful response to becoming partners, distinct from completing romance. |
| Surprise | A Special encounter reveal | A brief change of mood draws attention to an unusual decision without revealing its outcome. |
| Worry | Meet consolation when a requirement was missed | A sympathetic reaction softens the setback. Keep a friendly face when friendship is already complete. |
| Affection | Heart 5 and the confirmed romance result | A softer expression distinguishes the completed relationship from the date. |

Export the five named variants on a consistent head position for the standing master. For a different head angle, match the expression in that pose’s own layers. Preserve each heroine’s personality. Status text, hearts and partner marks must remain clear even if motion is disabled.

### Card illustrations

Each link shows a baseline capture of the corresponding [shipped card](internal/store/default_heroine_cards.go). The art direction describes the planned replacement for the generic presentation. Keep the title, speaker, choices, costs and results as live UI.

| Card | Artwork | Composition and purpose |
|---|---|---|
| [H001 Meet Yaz](https://github.com/Landak-Programmer/paizin-land-board/blob/8c28848683c40c75a3e7fc081a323e6b02da0b9e/docs/ui/26-library/expansion/h001.png) | C006 | Open-palm greeting with an inquisitive look. Introduce Yaz before a friendship check. |
| [H002 Teka-Teki Yaz](https://github.com/Landak-Programmer/paizin-land-board/blob/8c28848683c40c75a3e7fc081a323e6b02da0b9e/docs/ui/26-library/expansion/h002.png) | C097 | Offer a puzzle slip with a questioning gesture. The player is invited to think. |
| [H003 Kotak Pensil](https://github.com/Landak-Programmer/paizin-land-board/blob/8c28848683c40c75a3e7fc081a323e6b02da0b9e/docs/ui/26-library/expansion/h003.png) | C007 | Offer one [I019 Pensil](frontend/pensil.svg). Make the awarded pencil easy to distinguish from the case. |
| [H004 Jalan Rahsia](https://github.com/Landak-Programmer/paizin-land-board/blob/8c28848683c40c75a3e7fc081a323e6b02da0b9e/docs/ui/26-library/expansion/h004.png) | C098 | Look back and point out a shortcut. The route is an option, so keep the player in place. |
| [H005 Meet Alyaa](https://github.com/Landak-Programmer/paizin-land-board/blob/8c28848683c40c75a3e7fc081a323e6b02da0b9e/docs/ui/26-library/expansion/h005.png) | C016 | Energetic greeting with relaxed hands. Establish contact before any training challenge. |
| [H006 Latihan Bersama](https://github.com/Landak-Programmer/paizin-land-board/blob/8c28848683c40c75a3e7fc081a323e6b02da0b9e/docs/ui/26-library/expansion/h006.png) | C100 | Invite the player to join a warm-up stretch. Convey a shared, everyday practice session. |
| [H007 Latihan Bola Keranjang](https://github.com/Landak-Programmer/paizin-land-board/blob/8c28848683c40c75a3e7fc081a323e6b02da0b9e/docs/ui/26-library/expansion/h007.png) | C017 | Present one [I020 Bola](frontend/ball.svg) with both hands. A handoff communicates the award more clearly than a shooting pose. |
| [H008 Cabaran Alyaa](https://github.com/Landak-Programmer/paizin-land-board/blob/8c28848683c40c75a3e7fc081a323e6b02da0b9e/docs/ui/26-library/expansion/h008.png) | C101 | Show an intensive drill with a stopwatch and a ready stance. Leave the paid and free options equally open. |
| [H009 Meet Roze](https://github.com/Landak-Programmer/paizin-land-board/blob/8c28848683c40c75a3e7fc081a323e6b02da0b9e/docs/ui/26-library/expansion/h009.png) | C026 | Friendly open hand with a calm expression. Keep the notebook out of this greeting. |
| [H010 Study Group](https://github.com/Landak-Programmer/paizin-land-board/blob/8c28848683c40c75a3e7fc081a323e6b02da0b9e/docs/ui/26-library/expansion/h010.png) | C103 | Point to a passage in an open book to invite joint revision. Keep the book in her hands. |
| [H011 Nota Peribadi](https://github.com/Landak-Programmer/paizin-land-board/blob/8c28848683c40c75a3e7fc081a323e6b02da0b9e/docs/ui/26-library/expansion/h011.png) | C027 | Offer one closed [I021 Buku Nota](frontend/buku-nota.svg) toward the player. Contrast the gift with studying together. |
| [H012 Projek Keusahawanan](https://github.com/Landak-Programmer/paizin-land-board/blob/8c28848683c40c75a3e7fc081a323e6b02da0b9e/docs/ui/26-library/expansion/h012.png) | C104 | Present a school project ledger and sample goods. Show the business task before the player chooses sales or records. |
| [H013 Meet Honey](https://github.com/Landak-Programmer/paizin-land-board/blob/8c28848683c40c75a3e7fc081a323e6b02da0b9e/docs/ui/26-library/expansion/h013.png) | C036 | Playful open-palm greeting directed at the player. Leave space around the raised hand. |
| [H014 Jogging Petang](https://github.com/Landak-Programmer/paizin-land-board/blob/8c28848683c40c75a3e7fc081a323e6b02da0b9e/docs/ui/26-library/expansion/h014.png) | C106 | Show a light jogging stride and bent arms. Make exercise immediately distinguishable from the date walk. |
| [H015 Belanja Makan](https://github.com/Landak-Programmer/paizin-land-board/blob/8c28848683c40c75a3e7fc081a323e6b02da0b9e/docs/ui/26-library/expansion/h015.png) | C037 | Offer one serving of [I022 Nasi Goreng](frontend/nasi-goreng.svg) toward the viewer. Keep both hands and the food visible. |
| [H016 Jom Jalan-Jalan](https://github.com/Landak-Programmer/paizin-land-board/blob/8c28848683c40c75a3e7fc081a323e6b02da0b9e/docs/ui/26-library/expansion/h016.png) | C107 | Turn and beckon toward a campus path. Suggest exploring or stopping for lunch without implying a date. |
| [H017 Date Invitation](https://github.com/Landak-Programmer/paizin-land-board/blob/8c28848683c40c75a3e7fc081a323e6b02da0b9e/docs/ui/26-library/expansion/h017.png) | Yaz C009 · Alyaa C019 · Roze C029 · Honey C039 | Use the chosen heroine’s walk in private review. Confirm the relationship with the [Heart 4 result](https://github.com/Landak-Programmer/paizin-land-board/blob/8c28848683c40c75a3e7fc081a323e6b02da0b9e/docs/ui/36-campus/partners.png) and Wink only after success. |
| [H018 Confession](https://github.com/Landak-Programmer/paizin-land-board/blob/8c28848683c40c75a3e7fc081a323e6b02da0b9e/docs/ui/26-library/expansion/h018.png) | Yaz C010 · Alyaa C020 · Roze C030 · Honey C040 | Use the partner’s listening pose in private review. Reveal the received note and Affection for [Heart 5](https://github.com/Landak-Programmer/paizin-land-board/blob/8c28848683c40c75a3e7fc081a323e6b02da0b9e/docs/ui/25-romance/expansion/confess-settled.png). |

**Timing and privacy.** Meet can resolve immediately. Use the greeting during the reveal, then the wave on a confirmed gain or the greeting with the consolation choices. Preserve automatic item awards and their item icons. Ordinary and Special can reuse a crop of the activity after a choice. Never add a confirmation just to display art. Keep the generic private hand, card backs and [unavailable reasons](https://github.com/Landak-Programmer/paizin-land-board/blob/8c28848683c40c75a3e7fc081a323e6b02da0b9e/docs/ui/25-romance/expansion/blocked.png) free of implied commitments. Only show the selected romantic illustration to the acting seat until the result becomes public. A failed activation has no rejection scene.

### Reuse beyond the cards

| Surface | Art to reuse and why |
|---|---|
| Perk activation | Use the corresponding portrait crop beside the confirmed effect. Attribute Yaz’s die adjustment, Alyaa’s combat bonus, Roze’s purchase discount or income and Honey’s roll bonus without covering the dice, price or fight odds. Use a chibi only as an alternative. |
| Global events | For G033 and G056 use the friendship reaction when a gain is identified. G052 uses matching item icons. G037 and G055 grant generic romantic cards privately. Keep their public artwork generic. A shared event title such as G024 Study Group alone does not identify a heroine. |
| Farewell G008 / S075 | For the player being summarized, use portraits at Heart 0, the friendship wave at 1–3, the date walk at 4 and the affectionate confession result at 5. Show the confirmed total. Use compact crops for multiple relationships so one partner never implies everyone’s status. |
| History, reconnect and final standings | Restore the same view from the supplied state. Preserve generic history when identity is unavailable. The results rank players, so retain seat marks. No separate heroine victory, defeat, group or rejection illustration is planned. |

### Revamp acceptance checks

The [Web handoff](https://github.com/Landak-Programmer/paizin-land-board/blob/8c28848683c40c75a3e7fc081a323e6b02da0b9e/docs/ui/37-heroines/handoff.md) distinguishes simulated game states from the engine checks. Stages 01–36 remain the historical baseline.

- [x] Verify 68 separate runtime textures. Compare the four equal-scale selection portraits and the viewer’s standing figure beside partner status and all four heart counts.
- [x] Exercise the 16 encounters and both shared cards for all four heroines in the exported client. Include item awards, consolation, private review, card backs, inspection and return to a pending choice.
- [x] Review the illustration area at 360 × 640 and 540 × 760. Resize during a choice and check landscape and desktop. Keep faces, gestures, props, costs and controls visible.
- [x] Check friendship, date, confession, perk indicators, global reactions and Farewell. Store public relationship snapshots with the event and preserve generic older history.
- [ ] Repeat a full live match with independent seats on physical Android Chrome. Include blocked romance, a partner belonging to another seat, reconnect during a choice, reduced motion and final standings. Follow the [progression rules](GAME_RULES.md#heroine-progression-framework).

## Reference lookup

Within each row, read left to right in ID order. For X, check both the peak pose and the complete movement. Use this lookup when a step spans several batches.

| IDs | Reference subjects |
|---|---|
| D001–D005 | Campus art direction / Tile master / Player design master / Interface master / Board and HUD master |
| D006–D008 | Dice master / Card master / Impact master |
| L041–L045 | Ground / Centerpiece / Route / Trees / Scenery |
| L046–L050 | Owner flag / Shared space / Protection / Flood / Block set |
| L051–L052 | Focus / Player shadow |
| C001–C040 | [Heroine identity, turnaround, portrait, expressions, optional chibi, greeting, item, friendship, date and confession](#reference-ids) · Yaz, Alyaa, Roze and Honey in blocks of ten |
| C041–C045 | P1 • Turnaround / ~~P1 • Portrait~~ / P1 • Expressions / P1 • Chibi / P1 • Idle relaxed stance |
| C046–C050 | P1 • Mid-stride walk / P1 • Jump with knees lifted / P1 • Landing crouch / P1 • Friendly sparring lunge / P1 • Guard stance |
| C051–C055 | P1 • Recoil without injury / P1 • Victory fist raised / P1 • Defeat with lowered shoulders / P2 • identity / P2 • Turnaround |
| C056–C060 | ~~P2 • Portrait~~ / P2 • Expressions / P2 • Chibi / P2 • Idle relaxed stance / P2 • Mid-stride walk |
| C061–C065 | P2 • Jump with knees lifted / P2 • Landing crouch / P2 • Friendly sparring lunge / P2 • Guard stance / P2 • Recoil without injury |
| C066–C070 | P2 • Victory fist raised / P2 • Defeat with lowered shoulders / P3 • identity / P3 • Turnaround / ~~P3 • Portrait~~ |
| C071–C075 | P3 • Expressions / P3 • Chibi / P3 • Idle relaxed stance / P3 • Mid-stride walk / P3 • Jump with knees lifted |
| C076–C080 | P3 • Landing crouch / P3 • Friendly sparring lunge / P3 • Guard stance / P3 • Recoil without injury / P3 • Victory fist raised |
| C081–C085 | P3 • Defeat with lowered shoulders / P4 • identity / P4 • Turnaround / ~~P4 • Portrait~~ / P4 • Expressions |
| C086–C090 | P4 • Chibi / P4 • Idle relaxed stance / P4 • Mid-stride walk / P4 • Jump with knees lifted / P4 • Landing crouch |
| C091–C095 | P4 • Friendly sparring lunge / P4 • Guard stance / P4 • Recoil without injury / P4 • Victory fist raised / P4 • Defeat with lowered shoulders |
| C096–C107 | [Standing, Ordinary and Special](#reference-ids) · Yaz C096–C098, Alyaa C099–C101, Roze C102–C104, Honey C105–C107 |
| I001–I005 | The Scholar / The Athlete / High Roller / One and Only / Social Butterfly |
| I006–I010 | Rich Kid / King of the Hill / School Bully / Comeback Kid / Teacher’s Pet |
| I011–I015 | Pahlawan / Panglima / Pendekar / Pewira / Budi |
| I016–I020 | Usaha / Jaya / Maju / Pensil / Bola |
| I021–I025 | Buku Nota / Nasi Goreng / Summon Kamal / Spendable reputation • open crest purse / Claimable • property deed |
| I026–I030 | Non-usable • sealed medal / Total • laurel crest / Strength • flexed arm guard / Intelligence • open book rays / Roll • twin dice |
| I031–I035 | Inventory • satchel / Cards • fanned deck / Calendar • bound date leaf / History • clock scroll / Settings • cog |
| I036–I040 | Help • question bubble / Host • pin crown / Turn • pointer / Waiting • hourglass / Ready • check |
| I041–I045 | Locked • padlock / Attack • charging glove / Defense • shield / Reroll • die in loop / Discount • clipped tag |
| I046–I050 | Debt • torn purse / Pass • lifted palm / House • roof / Class • desk / Sports • track |
| I051–I055 | Academic • mortarboard / Neutral • path stone / Special • compass star / Heart • faceted enamel / Commitment • entwined hearts |
| I056–I060 | Passive • shield spark / Usable • hand spark / Instant • lightning / Global • school bell / Buff • ascending chevrons |
| I061–I065 | Debuff • descending chevrons / Protected • barred shield / Key armed • crossed keys / Private • closed eye / Connection • broken link |
| I066–I070 | Vote • ballot / Recenter • reticle / Back • left chevron / Close • diagonal cross / Expand • down chevron |
| I071–I073 | Inspect • lens / Sound • speaker / Motion • wing |
| S001–S005 | Title / Login / Lobby / Room code / Waiting room |
| S006–S010 | Cancel room / Leave seat / My games / Ability choice / House choice |
| S011–S015 | Class choice / One and Only / Ready / Opening / Your turn |
| S016–S020 | Opponent acting / Seat inspection / Reputation / Change affiliation / History |
| S021–S025 | Board zoom / Two dice / Single die / High Roller / Second Chance |
| S026–S030 | Doubles / Three doubles / Surat Doktor / Yaz adjustment / Honey bonus |
| S031–S035 | Movement choice / Roll result / Movement / Reverse route / Swap |
| S036–S040 | Gate reward / Landing / Landing reward / Movement skipped / Draw |
| S041–S045 | Instant reveal / Decision / Choose one / Resolve both / Discard |
| S046–S050 | Passive stored / Blocked / Private hand / Inventory / Empty inventory |
| S051–S055 | Inspect item / Choose target / Copy effect / Sabotage / Private inspection |
| S056–S060 | Used allowance / Reservation / Transfer / Directory / Meet Yaz |
| S061–S065 | Friendship check / Consolation / Ordinary encounter / Item encounter / Special encounter |
| S066–S070 | Heart gain / Friendship buff / Date Invitation / Date requirements / Choose partner |
| S071–S075 | Date / Unavailable / Confession / Romance complete / Farewell |
| S076–S080 | Inspect / Own tile / Special tile / Conquer / Locked |
| S081–S085 | Insufficient / Discount / Acquired / Block bonus / Rival visit |
| S086–S090 | Bypass / Protected / Flood / Fight preview / Fight boost |
| S091–S095 | Versus / Clash / Fight win / Fight loss / Retry |
| S096–S100 | Reduce loss / Prevented takeover / Defense win / Comeback / Sparring |
| S101–S105 | Spar result / Debt / Appeal / Surrender / Debt cleared |
| S106–S110 | Negative balance / Calendar / Global reveal / House result / Class result |
| S111–S115 | Private reward / Mass move / Temporary rules / Expiration / Event archive |
| S116–S120 | Final exam / Turn income / Turn close / Round change / School ends |
| S121–S125 | Local victory / Local defeat / Shared victory / Final scores / Abandon vote |
| S126–S130 | Abandoned / Server pending / Disconnected / Resume / Command error |
| U001–U005 | Button • Primary teal command / Button • Quiet secondary control / Button • Destructive crimson confirm / Button • Die roll pedestal / Button • Compact circular inspection |
| U006–U010 | Button • Square icon socket / Button • Return arrow / Button • Choice tile / Button state • Raised resting face / Button state • Bright keyboard focus rim |
| U011–U015 | Button state • Depressed inset face / Button state • Selected check crest / Button state • Disabled matte surface / Button state • Pending spinner socket / HUD • Local seat plaque (emblem) |
| U016–U020 | HUD • Rival seat tab (emblem) / HUD • Active turn halo / HUD • Turn banner / HUD • Round counter / HUD • Global progress rail |
| U021–U025 | HUD • Next event ribbon / HUD • Resource pill / HUD • Stat chip / HUD • Public effect slot / HUD • Bottom command tray |
| U026–U030 | HUD • Toast ribbon / HUD • History drawer / Panel • Login field / Panel • Shareable room code box / Panel • Room seat occupied |
| U031–U035 | Panel • Room seat empty / Panel • Ready stamp / Panel • Ability selection tile / Panel • House shield mount / Panel • Class plaque |
| U036–U040 | Panel • Confirmation dialog / Panel • Tooltip / Panel • Scrolling list row / Panel • Tab strip / Panel • Scrollbar |
| U041–U045 | Panel • Warning banner / Panel • Reconnect notification / Panel • Loading medallion / Property • Location label plate / Property • Cost capsule |
| U046–U050 | Property • Owner seal / Property • Locked requirement chip / Property • Visit payment arrow / Property • Discount badge / Property • Power comparison rail |
| U051–U055 | Property • Chance dial / Property • Versus divider / Property • Debt meter / Property • Surrender checkbox / Property • Protection corner |
| U056–U060 | Hand • Satchel panel / Hand • Empty slot / Hand • Occupied slot / Hand • Stack count bubble / Hand • Private hand fan |
| U061–U065 | Hand • Passive stack / Hand • Target highlight / Hand • Consumed card outline / Relationship • [Directory figure and expression variants](#status-and-expression-variants) / Relationship • Blank dialogue box |
| U066–U070 | Relationship • Speaker plaque / Relationship • Partner seal / Relationship • Locked heart / Relationship • Friendship benefit badge / Relationship • Romance benefit badge |
| U071–U075 | Relationship • Heart requirement slot / School • Timeline node / School • Upcoming milestone / School • Expired rule ribbon / School • Event announcement header |
| U076–U080 | School • House winner garland / School • Results podium / School • Shared victory crest / School • Final score row / School • Vote progress pips |
| U081–U085 | 0 hearts / 1 hearts / 2 hearts / 3 hearts / 4 hearts |
| U086–U090 | 5 hearts / Action • Front / Action • Back / Heroine • Front / Heroine • Back |
| U091–U095 | Global • Front / Global • Back / Passive • Front / Usable • Front / Instant • Front |
| U096–U100 | Die face 1 / Die face 2 / Die face 3 / Die face 4 / Die face 5 |
| U101 | Die face 6 |
| F001–F005 | Turn • Active player pulse / Turn • Turn handoff sweep / Turn • Dice launch streak / Turn • Dice bounce dust / Turn • Doubles twin star |
| F006–F010 | Turn • Third double warning fracture / Turn • Reroll spiral / Turn • Step puff / Turn • Landing ring / Turn • Reverse trail |
| F011–F015 | Turn • Swap crossing arcs / Turn • Teleport column / Turn • Gate reward arch / Card • Draw glow / Card • Edge glint |
| F016–F020 | Card • Flip crescent / Card • Reveal flash / Card • Selection border / Card • Stored card trail / Card • Passive trigger burst |
| F021–F025 | Card • Discard wisps / Card • Transfer stream / Card • Hostile interception / Card • Copy echo / Card • Sabotage tear |
| F026–F030 | Stat • Reputation gain pulse / Stat • Crimson reputation loss / Stat • Sealed medal gain / Stat • Property income stream / Stat • Strength flare |
| F031–F035 | Stat • Intelligence spark / Stat • Item pickup / Stat • Item consumption / Stat • Temporary buff swirl / Stat • Debuff cloud |
| F036–F040 | Stat • Rule expiry dust / Stat • Debt relief / Heroine • Soft entrance petals / Heroine • Heart flight / Heroine • Heart fill glint |
| F041–F045 | Heroine • Friendship bloom / Heroine • Date invitation seal / Heroine • Commitment ribbon / Heroine • Confession light / Heroine • Five heart celebration |
| F046–F050 | Property • Conquest column / Property • Construction dust / Property • Flag sparkle / Property • Ownership color sweep / Property • Discount shimmer |
| F051–F055 | Property • Block set link / Property • Protection dome / Property • Shield break / Property • Payment trail / Property • Flood ripples |
| F056–F060 | Property • Surrender fade / Fight • Versus slash / Fight • Charge lines / Fight • Impact star / Fight • Defense ripple |
| F061–F065 | Fight • Power surge / Fight • Retry ignition / Fight • Victory fan / Fight • Defeat smoke / Fight • Reduced penalty feathers |
| F066–F070 | Global • Bell wave / Global • All player aura / Global • Group winner rays / Global • School closing sunset / Global • Podium confetti |
| F071 | Global • Tied winner wreath |
| X001–X005 | Roll / Doubles / Discipline / Walking / Reverse |
| X006–X010 | Swap / Gate / Landing / Card draw / Choice |
| X011–X015 | Card storage / Passive block / Discard / Transfer / Stat impact |
| X016–X020 | Heroine entrance / Heart gain / Date / Confession / Conquer |
| X021–X025 | Payment / Fight / Takeover / Loss / Retry |
| X026–X030 | Defense / Surrender / Global / Round / Finale |
| X031–X033 | Victory / Defeat / Tie |

## Evidence log

Planning history only. The original mapping covered 36 stages. The earlier generated campus concept was retired. Planning does not verify a live stage.

| Stage, batch and status | Created or reused IDs and source paths | Reference, baseline and live evidence | Reproduction, checks and observed result | Next action or blocker |
|---|---|---|---|---|
| 02 · Compact table rejected | U015, U016, U064 draft | Rejected compact-table capture not included | Four rows repeated the previous compact layout. | Superseded by the notebook sample below. |
| 02 · Notebook sample verified locally | U015, U016, U064 in `frontend/main.gd`, including the existing `Campus.PAWN` mark and a hidden, empty artwork slot | [Baseline](https://github.com/Landak-Programmer/paizin-land-board/blob/8c28848683c40c75a3e7fc081a323e6b02da0b9e/docs/ui/02-identity/baseline-details360.png), [ImageGen reference only](https://github.com/Landak-Programmer/paizin-land-board/blob/8c28848683c40c75a3e7fc081a323e6b02da0b9e/docs/ui/02-identity/notebook/target360.png), [360](https://github.com/Landak-Programmer/paizin-land-board/blob/8c28848683c40c75a3e7fc081a323e6b02da0b9e/docs/ui/02-identity/notebook/ada360.png), [540](https://github.com/Landak-Programmer/paizin-land-board/blob/8c28848683c40c75a3e7fc081a323e6b02da0b9e/docs/ui/02-identity/notebook/ada540.png), [observer 360](https://github.com/Landak-Programmer/paizin-land-board/blob/8c28848683c40c75a3e7fc081a323e6b02da0b9e/docs/ui/02-identity/notebook/bea360.png), [observer 540](https://github.com/Landak-Programmer/paizin-land-board/blob/8c28848683c40c75a3e7fc081a323e6b02da0b9e/docs/ui/02-identity/notebook/bea540.png), [return](https://github.com/Landak-Programmer/paizin-land-board/blob/8c28848683c40c75a3e7fc081a323e6b02da0b9e/docs/ui/02-identity/notebook/returned540.png) | From b57322d, join four disposable seats and finish setup. Before Ada rolls at Gate, open Menu → Details and scroll to Alyaa. In Chrome at 360 × 640 and 540 × 760 the notebook fits the pitch. Pawn pairs, 0/5 counts and three requirements fit between the binding and the lower edge. The native binding is simpler and the grid tighter to fit numeric counts. HTTPS Chrome verified local Ada and observer Bea, scrolling to affinities and Honey, Back, Close, Escape and Enter to reopen after focus returned. Board captures matched the baseline byte for byte and game summaries stayed unchanged at the Rich Kid roll decision with 350 usable rep. Go 1.25.5 test and vet and Godot 4.7.2 import, startup and Web export passed. | Stop for owner review. Physical phones, long names, nonzero hearts, claimed partners and screen reader output remain unverified. |
| 02 · Identity UI closeout verified | U015–U016 and U064 in `frontend/main.gd`; optional artwork remains hidden when empty, with no new runtime artwork | [Active 360](https://github.com/Landak-Programmer/paizin-land-board/blob/8c28848683c40c75a3e7fc081a323e6b02da0b9e/docs/ui/02-identity/notebook/fixture-active360.png), [active 540](https://github.com/Landak-Programmer/paizin-land-board/blob/8c28848683c40c75a3e7fc081a323e6b02da0b9e/docs/ui/02-identity/notebook/fixture-active540.png), [observer 360](https://github.com/Landak-Programmer/paizin-land-board/blob/8c28848683c40c75a3e7fc081a323e6b02da0b9e/docs/ui/02-identity/notebook/fixture-observer360.png), [observer 540](https://github.com/Landak-Programmer/paizin-land-board/blob/8c28848683c40c75a3e7fc081a323e6b02da0b9e/docs/ui/02-identity/notebook/fixture-observer540.png), [wide-name HUD](https://github.com/Landak-Programmer/paizin-land-board/blob/8c28848683c40c75a3e7fc081a323e6b02da0b9e/docs/ui/02-identity/notebook/fixture-wide-name-active360.png), [hearts and partner](https://github.com/Landak-Programmer/paizin-land-board/blob/8c28848683c40c75a3e7fc081a323e6b02da0b9e/docs/ui/02-identity/notebook/fixture-wide-name-hearts360.png), [Back focus](https://github.com/Landak-Programmer/paizin-land-board/blob/8c28848683c40c75a3e7fc081a323e6b02da0b9e/docs/ui/02-identity/notebook/fixture-back360.png), [return](https://github.com/Landak-Programmer/paizin-land-board/blob/8c28848683c40c75a3e7fc081a323e6b02da0b9e/docs/ui/02-identity/notebook/fixture-return360.png) | Actual Godot Web export in Chrome with an isolated four-seat fixture: long and wide names, active and observer at both phone sizes, Alyaa with a claimed partner and 4/5, 2/5, 0/5, 0/5 hearts, landscape/desktop resize, Back restoring Details focus, Enter reopening, and Escape/Close returning to Menu. The same version-12 roll decision remained available; normalized game snapshots matched. Go test/vet and pinned Godot import/startup/Web export passed. The HUD intentionally ellipsizes overlong names; full names remain inspectable. | Emulated sizes only; physical phones and screen readers unverified. Section 03 not started. |
| 03 · Chibi pieces verified | D003, C041 (static piece facing only), C044, L047, L052 in `frontend/campus.gd` and `frontend/piece-p1.svg`–`piece-p4.svg`; generic native miniatures and shared-tile placement | [Baseline](https://github.com/Landak-Programmer/paizin-land-board/blob/8c28848683c40c75a3e7fc081a323e6b02da0b9e/docs/ui/03-pieces/baseline360.png), [reference only](https://github.com/Landak-Programmer/paizin-land-board/blob/8c28848683c40c75a3e7fc081a323e6b02da0b9e/docs/ui/03-pieces/target-p1.png), [P1 sample](https://github.com/Landak-Programmer/paizin-land-board/blob/8c28848683c40c75a3e7fc081a323e6b02da0b9e/docs/ui/03-pieces/live-p1-360.png), [Gate 360](https://github.com/Landak-Programmer/paizin-land-board/blob/8c28848683c40c75a3e7fc081a323e6b02da0b9e/docs/ui/03-pieces/live-four360.png), [Gate 540](https://github.com/Landak-Programmer/paizin-land-board/blob/8c28848683c40c75a3e7fc081a323e6b02da0b9e/docs/ui/03-pieces/live-four540.png), [shared space](https://github.com/Landak-Programmer/paizin-land-board/blob/8c28848683c40c75a3e7fc081a323e6b02da0b9e/docs/ui/03-pieces/fixture-crowded360.png), [corner](https://github.com/Landak-Programmer/paizin-land-board/blob/8c28848683c40c75a3e7fc081a323e6b02da0b9e/docs/ui/03-pieces/fixture-corner540.png), [top center](https://github.com/Landak-Programmer/paizin-land-board/blob/8c28848683c40c75a3e7fc081a323e6b02da0b9e/docs/ui/03-pieces/fixture-topcenter540.png), [full handoff](https://github.com/Landak-Programmer/paizin-land-board/blob/8c28848683c40c75a3e7fc081a323e6b02da0b9e/docs/ui/03-pieces/four-piece-handoff.md) | Separate reference, P1 sample and four-seat expansion reviews passed. Actual Web rolls, landings and handoffs for four seats; isolated crowded-tile fixtures at both requested phone sizes. Shared pivot (30,91) in 60×96 SVG, Gate rectangles 25×38.75 inactive and 30×46.5 active board units. Contact shadows and seat separation verified in the shown states. Pinned Go test/vet and Godot script/import/startup/Web export passed. | Static piece facing, not full turnaround art; numerals tiny at 360. Other corner/adjacent occupancy combinations, motion interpolation, physical devices unverified. Stop before 04. |
| 04 · Card language verified from 93d0b49 | D007 native paper frame in `frontend/main.gd`, A001 Jalan Pintas with `shortcut.svg`, H001 Meet Yaz with `selected.svg`, G001 Perhimpunan Pertama with `calendar.svg`. U087/U088 Action, U089/U090 Heroine and U091/U092 Global fronts and backs. `View.PromptCategory` follows existing visibility. | [Baseline](https://github.com/Landak-Programmer/paizin-land-board/blob/8c28848683c40c75a3e7fc081a323e6b02da0b9e/docs/ui/04-cards/baseline360.png), [study only](https://github.com/Landak-Programmer/paizin-land-board/blob/8c28848683c40c75a3e7fc081a323e6b02da0b9e/docs/ui/04-cards/target360.png), [reviewed sample](https://github.com/Landak-Programmer/paizin-land-board/blob/8c28848683c40c75a3e7fc081a323e6b02da0b9e/docs/ui/04-cards/final-art360.png), [six faces and results](https://github.com/Landak-Programmer/paizin-land-board/blob/8c28848683c40c75a3e7fc081a323e6b02da0b9e/docs/ui/04-cards/family-handoff.md), [dismissal](https://github.com/Landak-Programmer/paizin-land-board/blob/8c28848683c40c75a3e7fc081a323e6b02da0b9e/docs/ui/04-cards/dismiss-handoff.md), [queue correction](https://github.com/Landak-Programmer/paizin-land-board/blob/8c28848683c40c75a3e7fc081a323e6b02da0b9e/docs/ui/04-cards/escape-recheck-handoff.md) | Compared each gate separately. Local HTTPS Web fixtures at 360×640 and 540×760 showed private reveal versus observer, live choices and category backs hiding actions. Resolved movement and a Meet reward. Verified distinct projected Global results, bounded long details, return to Roll, landscape and desktop. Pinned Go test/vet and Godot import/startup/single-threaded export passed. | Simulated card states and recipient rewards, no natural draw or random grant verified. Queue tested headlessly, single announcements in Chrome. No physical devices or screen readers. Continue with 05 only. |
| 05 · Controls and feedback verified from d8ccc5f | `frontend/main.gd` D008 impact, F001 active seat tint (250 ms), F014 draw glow, F015 edge glint and F017 reveal flash (180 ms), F016 flip crescent (160 ms). U036 confirmation, U037 tooltip, U038 rows, U039 category and Inspect tabs, U040 scrollbar. I068 Back, I069 Close, I070 expand, I071 Inspect. | [Baseline](https://github.com/Landak-Programmer/paizin-land-board/blob/8c28848683c40c75a3e7fc081a323e6b02da0b9e/docs/ui/04-cards/family-final-action360.png), [reference](https://github.com/Landak-Programmer/paizin-land-board/blob/8c28848683c40c75a3e7fc081a323e6b02da0b9e/docs/ui/05-controls/target360.png), [live sample and command result](https://github.com/Landak-Programmer/paizin-land-board/blob/8c28848683c40c75a3e7fc081a323e6b02da0b9e/docs/ui/05-controls/sample-handoff.md), [five masters, timings and evidence](https://github.com/Landak-Programmer/paizin-land-board/blob/8c28848683c40c75a3e7fc081a323e6b02da0b9e/docs/ui/05-controls/expansion-handoff.md), [Action](https://github.com/Landak-Programmer/paizin-land-board/blob/8c28848683c40c75a3e7fc081a323e6b02da0b9e/docs/ui/05-controls/expansion/action360.png), [Heroine](https://github.com/Landak-Programmer/paizin-land-board/blob/8c28848683c40c75a3e7fc081a323e6b02da0b9e/docs/ui/05-controls/expansion/heroine540.png) | Separate reference, sample and expansion reviews. Chrome Web fixtures at 360×640 and 540×760. Inspected during the shortened reveal, returned to the pending choice and verified focus, press, hidden back actions, scroll and confirmation cancellation. Real sample resolution moved Ada to Bilik Sakit. Pinned Go test/vet, Godot import, startup and single-threaded Web export passed. | Emulated sizes. Drag verified, wheel inconclusive. Resize and some interaction captures predate final header labels. No natural draw, physical phone, screen reader, OS motion preference or final seat transition test. Stop before 06. |
| 06 · Board geometry verified from f32abc3 | `frontend/campus.gd` L011, L021, L031 and L043. `frontend/main.gd` L041–L042, L044–L045, S021 and I067. | [Reference and baselines](https://github.com/Landak-Programmer/paizin-land-board/blob/8c28848683c40c75a3e7fc081a323e6b02da0b9e/docs/ui/06-geometry/reference.md), [sample](https://github.com/Landak-Programmer/paizin-land-board/blob/8c28848683c40c75a3e7fc081a323e6b02da0b9e/docs/ui/06-geometry/sample-handoff.md), [corner fixtures, resize and pilot record](https://github.com/Landak-Programmer/paizin-land-board/blob/8c28848683c40c75a3e7fc081a323e6b02da0b9e/docs/ui/06-geometry/expansion/handoff.md) | Checked all 40 names and IDs clockwise, shared corners at 360×640 and 540×760, active-space zoom, overview return, observer and pending resize in Chrome. Pinned Go and Godot checks and Web export passed. | Emulated sizes. Landscape clips upper edges of two seat panels. Stop before 07. |
| 07 · Player HUD verified from 2463d67 | frontend/main.gd and campus.gd S015–S018, S020, U017–U019, U022–U027, I024–I029, I034, I038–I039. Observer inspection retained version 12. Only usable rep appears on the tray. | [Target](https://github.com/Landak-Programmer/paizin-land-board/blob/8c28848683c40c75a3e7fc081a323e6b02da0b9e/docs/ui/07-hud/reference.md), [live sample](https://github.com/Landak-Programmer/paizin-land-board/blob/8c28848683c40c75a3e7fc081a323e6b02da0b9e/docs/ui/07-hud/sample/handoff.md), [coverage](https://github.com/Landak-Programmer/paizin-land-board/blob/8c28848683c40c75a3e7fc081a323e6b02da0b9e/docs/ui/07-hud/expansion/handoff.md) | Chrome Web at both phone sizes, landscape and desktop. Pinned Go tests and vet, Godot import, startup and single-threaded Web export passed. | Emulated sizes. History empty state. See 08 for roll. |
| 08 · Roll verified from 56294e6 | frontend/main.gd D006, S022–S026, S032, U096–U101, I030, I044, F003–F005, F007, X001–X002. Verified retained throws and total 16 after doubles. | [Target](https://github.com/Landak-Programmer/paizin-land-board/blob/8c28848683c40c75a3e7fc081a323e6b02da0b9e/docs/ui/08-roll/reference.md), [live sample](https://github.com/Landak-Programmer/paizin-land-board/blob/8c28848683c40c75a3e7fc081a323e6b02da0b9e/docs/ui/08-roll/sample/handoff.md), [coverage](https://github.com/Landak-Programmer/paizin-land-board/blob/8c28848683c40c75a3e7fc081a323e6b02da0b9e/docs/ui/08-roll/expansion/handoff.md) | Chrome Web at both phone sizes, landscape and desktop. Pinned Go tests and vet, Godot import, startup and single-threaded Web export passed. | Emulated sizes. Coordinate the destination strip with 09 travel. |
| 09 · Travel and landing verified from 3ff2ade | frontend/main.gd and campus.gd S031, S033–S039, F008–F013, F026, F030–F032, X004–X008, X015. Ordered travel, fixed, reverse, Gate, swap, skip and landing rewards. | [Target](https://github.com/Landak-Programmer/paizin-land-board/blob/8c28848683c40c75a3e7fc081a323e6b02da0b9e/docs/ui/09-travel/reference.md), [live sample](https://github.com/Landak-Programmer/paizin-land-board/blob/8c28848683c40c75a3e7fc081a323e6b02da0b9e/docs/ui/09-travel/sample/handoff.md), [coverage](https://github.com/Landak-Programmer/paizin-land-board/blob/8c28848683c40c75a3e7fc081a323e6b02da0b9e/docs/ui/09-travel/expansion/handoff.md) | Chrome Web at both phone sizes, landscape and desktop. Pinned Go tests and vet, Godot import, startup and single-threaded Web export passed. | Emulated sizes. Global announcements can cover motion. |
| 10 · Draw and decide verified from d234104 | frontend/main.gd and native SVGs. S040–S045, U095, F018, F021, X009–X010, X013, A002–A004. Real reservation commands and one-draw relocation. | [Target](https://github.com/Landak-Programmer/paizin-land-board/blob/8c28848683c40c75a3e7fc081a323e6b02da0b9e/docs/ui/10-draw/reference.md), [live sample](https://github.com/Landak-Programmer/paizin-land-board/blob/8c28848683c40c75a3e7fc081a323e6b02da0b9e/docs/ui/10-draw/sample/handoff.md), [coverage](https://github.com/Landak-Programmer/paizin-land-board/blob/8c28848683c40c75a3e7fc081a323e6b02da0b9e/docs/ui/10-draw/expansion/handoff.md) | Chrome Web at both phone sizes, landscape and desktop. Pinned Go tests and vet, Godot import, startup and single-threaded Web export passed. | Emulated displays. Instant front tested with Buang Sial. Automatic resolutions have no separate last-card view. |
| 11 · Location and turn end verified from 3180198 | frontend/main.gd and campus.gd. L029, L046, S076–S079, S083, S085, S117–S119, U044–U046, U048, I047, I050–I053, F002, F029, F046–F049, F054, X020–X021, X029. [Complete turn replay](https://github.com/Landak-Programmer/paizin-land-board/blob/8c28848683c40c75a3e7fc081a323e6b02da0b9e/docs/ui/11-location/expansion/turn.mp4) with P4 to P1. | [Target](https://github.com/Landak-Programmer/paizin-land-board/blob/8c28848683c40c75a3e7fc081a323e6b02da0b9e/docs/ui/11-location/reference.md), [live sample](https://github.com/Landak-Programmer/paizin-land-board/blob/8c28848683c40c75a3e7fc081a323e6b02da0b9e/docs/ui/11-location/sample/handoff.md), [coverage](https://github.com/Landak-Programmer/paizin-land-board/blob/8c28848683c40c75a3e7fc081a323e6b02da0b9e/docs/ui/11-location/expansion/handoff.md) | Chrome Web at both phone sizes, landscape and desktop. Pinned Go tests and vet, Godot import, startup and single-threaded Web export passed. | Emulated displays. Fight details scroll. Stop before 12. |
| 12 · Seat identities verified from fbba5e4 | Existing pieces and numbered marks, shared poses C043, C045–055, C057–069, C071–083 and C085–095. | [Target](https://github.com/Landak-Programmer/paizin-land-board/blob/8c28848683c40c75a3e7fc081a323e6b02da0b9e/docs/ui/12-seats/reference.md), [sample](https://github.com/Landak-Programmer/paizin-land-board/blob/8c28848683c40c75a3e7fc081a323e6b02da0b9e/docs/ui/12-seats/sample/handoff.md), [round and checks](https://github.com/Landak-Programmer/paizin-land-board/blob/8c28848683c40c75a3e7fc081a323e6b02da0b9e/docs/ui/12-seats/expansion/handoff.md), [motion](https://github.com/Landak-Programmer/paizin-land-board/blob/8c28848683c40c75a3e7fc081a323e6b02da0b9e/docs/ui/12-seats/expansion/motion.md) | Four seats through Round 2, both fight outcomes, four shared occupants, zoom and resize. Go, Godot and Chromium Web passed. | Emulated sizes. Existing single facing. Continue to 13. |
| 13 · Heroine identity presentation (no artwork) verified from 3fc7c17 | Shared live entries for Alyaa, Honey, Roze and Yaz in frontend/main.gd. C004–C040 excluded. | [Target](https://github.com/Landak-Programmer/paizin-land-board/blob/8c28848683c40c75a3e7fc081a323e6b02da0b9e/docs/ui/13-identity/reference.md), [sample](https://github.com/Landak-Programmer/paizin-land-board/blob/8c28848683c40c75a3e7fc081a323e6b02da0b9e/docs/ui/13-identity/sample/handoff.md), [checks](https://github.com/Landak-Programmer/paizin-land-board/blob/8c28848683c40c75a3e7fc081a323e6b02da0b9e/docs/ui/13-identity/expansion/handoff.md) | Checked all selectors, two encounter cards, observer hearts and a long name. Go, Godot and Chromium Web passed. | Emulated sizes. Continue to 14. |
| 14 · Entry and rooms verified from d5618e8 | S001–S008, U028–U031, I037, I064. Reused field.png, seat marks and room commands. | [Target](https://github.com/Landak-Programmer/paizin-land-board/blob/8c28848683c40c75a3e7fc081a323e6b02da0b9e/docs/ui/14-entry/reference.md), [sample](https://github.com/Landak-Programmer/paizin-land-board/blob/8c28848683c40c75a3e7fc081a323e6b02da0b9e/docs/ui/14-entry/sample/handoff.md), [checks](https://github.com/Landak-Programmer/paizin-land-board/blob/8c28848683c40c75a3e7fc081a323e6b02da0b9e/docs/ui/14-entry/expansion/handoff.md) | Checked private login, recovery, create, join, resume, leave, host cancellation and both game lists. Go, Godot and Chromium Web passed. | Emulated sizes. Continue to 15. |
| 15 · Setup and opening verified from 3340096 | S009–S014, S019, U032–U035, I001–I018, I040–I041, I048–I049. Five reviewed batches. | [Target](https://github.com/Landak-Programmer/paizin-land-board/blob/8c28848683c40c75a3e7fc081a323e6b02da0b9e/docs/ui/15-setup/a/reference.md), [sample](https://github.com/Landak-Programmer/paizin-land-board/blob/8c28848683c40c75a3e7fc081a323e6b02da0b9e/docs/ui/15-setup/a/sample/handoff.md), [checks](https://github.com/Landak-Programmer/paizin-land-board/blob/8c28848683c40c75a3e7fc081a323e6b02da0b9e/docs/ui/15-setup/expansion/handoff.md) | Both seats, One and Only focus, ready state, affiliation edits, host first and HUD verified. Go, Godot and Chromium Web passed. | Emulated sizes. Stopped before 16. |
| 16 · Hand and inventory verified from 108940a | S046, S048–S051, S056–S057, U056–U061, U063, U093–U094, I019–I023, I031–I032, I056–I058, F019–F020, F033, X011. | [Reference](https://github.com/Landak-Programmer/paizin-land-board/blob/8c28848683c40c75a3e7fc081a323e6b02da0b9e/docs/ui/16-hand/reference.md), [sample](https://github.com/Landak-Programmer/paizin-land-board/blob/8c28848683c40c75a3e7fc081a323e6b02da0b9e/docs/ui/16-hand/sample/handoff.md), [checks](https://github.com/Landak-Programmer/paizin-land-board/blob/8c28848683c40c75a3e7fc081a323e6b02da0b9e/docs/ui/16-hand/expansion/handoff.md) | Inspected storage, privacy, reservation and consumption across two seats. Go, Godot and Chromium passed. | Emulation and isolated inventory effects. Continue to 17. |
| 17 · Targeting and reactions verified from 531a1e8 | S047, S052–S055, S058, U062, F022–F025, F027, F034–F036, X012, X014. | [Reference](https://github.com/Landak-Programmer/paizin-land-board/blob/8c28848683c40c75a3e7fc081a323e6b02da0b9e/docs/ui/17-target/reference.md), [sample](https://github.com/Landak-Programmer/paizin-land-board/blob/8c28848683c40c75a3e7fc081a323e6b02da0b9e/docs/ui/17-target/sample/handoff.md), [checks](https://github.com/Landak-Programmer/paizin-land-board/blob/8c28848683c40c75a3e7fc081a323e6b02da0b9e/docs/ui/17-target/expansion/handoff.md) | Verified target choices, block, transfer and recovery. Go, Godot and Chromium passed. | Emulated screens and scripted grants. Continue to 18. |
| 18 · Movement exceptions verified from 841574d | S027–S030, F006, X003. | [Reference](https://github.com/Landak-Programmer/paizin-land-board/blob/8c28848683c40c75a3e7fc081a323e6b02da0b9e/docs/ui/18-movement/reference.md), [sample](https://github.com/Landak-Programmer/paizin-land-board/blob/8c28848683c40c75a3e7fc081a323e6b02da0b9e/docs/ui/18-movement/sample/handoff.md), [checks](https://github.com/Landak-Programmer/paizin-land-board/blob/8c28848683c40c75a3e7fc081a323e6b02da0b9e/docs/ui/18-movement/expansion/handoff.md) | Checked discipline, prevention, adjustment and bonus across two seats. Go, Godot and Chromium passed. | Emulation and seeded practice catalogs. Continue to 19. |
| 19 · Action library verified from cb0f641 | A005–A050. | [Reference](https://github.com/Landak-Programmer/paizin-land-board/blob/8c28848683c40c75a3e7fc081a323e6b02da0b9e/docs/ui/19-actions/reference.md), [sample](https://github.com/Landak-Programmer/paizin-land-board/blob/8c28848683c40c75a3e7fc081a323e6b02da0b9e/docs/ui/19-actions/sample/handoff.md), [checks](https://github.com/Landak-Programmer/paizin-land-board/blob/8c28848683c40c75a3e7fc081a323e6b02da0b9e/docs/ui/19-actions/expansion/handoff.md) | Go tests, both vet passes, Godot import, startup and Web release. Chromium smoke 15.99 s. All 50 projections matched, three modes, resize, recovery, privacy and discard 56.25 s. | Emulated screens. Stopped before 20. |
| 19 · [x] A005–A009 | Original SVGs in `frontend/` mapped in `main.gd` | [Review and captures](https://github.com/Landak-Programmer/paizin-land-board/blob/8c28848683c40c75a3e7fc081a323e6b02da0b9e/docs/ui/19-actions/expansion/05/handoff.md) | Seed 47 Web batch 23.91 s. Bantu Junior changed 70 to 100 once. Pelajar Contoh changed 70 to 120. | Next A010. |
| 19 · [x] A010–A014 | Original SVGs in `frontend/` mapped in `main.gd` | [Review and captures](https://github.com/Landak-Programmer/paizin-land-board/blob/8c28848683c40c75a3e7fc081a323e6b02da0b9e/docs/ui/19-actions/expansion/10/handoff.md) | Seed 47 Web batch 22.97 s. Both 20% descriptions retained the cap. Skandal Satu Sekolah reduced 70 to 56. | Next A015. |
| 19 · [x] A015–A018 | Original SVGs in `frontend/` mapped in `main.gd` | [Review and captures](https://github.com/Landak-Programmer/paizin-land-board/blob/8c28848683c40c75a3e7fc081a323e6b02da0b9e/docs/ui/19-actions/expansion/15/handoff.md) | Seed 47 Web batch 23.98 s. Workout raised Strength by two. A018 offered both stats and awarded only the chosen three points. | Next A019. |
| 19 · [x] A019–A022 | Original SVGs in `frontend/` mapped in `main.gd` | [Review and captures](https://github.com/Landak-Programmer/paizin-land-board/blob/8c28848683c40c75a3e7fc081a323e6b02da0b9e/docs/ui/19-actions/expansion/19/handoff.md) | Seed 47 Web batch 24.64 s. Passive stacks became public after acceptance. Tightened spacing and rechecked three-line effects. | Next A023. |
| 19 · [x] A023–A027 | Original SVGs in `frontend/` mapped in `main.gd` | [Review and captures](https://github.com/Landak-Programmer/paizin-land-board/blob/8c28848683c40c75a3e7fc081a323e6b02da0b9e/docs/ui/19-actions/expansion/23/handoff.md) | Seed 47 Web batch 24.73 s. Ada saw only the usable count. Bea retained one use and both private names. | Next A028. |
| 19 · [x] A028–A032 | Original SVGs in `frontend/` mapped in `main.gd` | [Review and captures](https://github.com/Landak-Programmer/paizin-land-board/blob/8c28848683c40c75a3e7fc081a323e6b02da0b9e/docs/ui/19-actions/expansion/28/handoff.md) | Seed 47 Web batch 25.54 s. Ajak Sparring retained both commands beneath four lines. Kunci Pendua stored privately. | Next A033. |
| 19 · [x] A033–A037 | Original SVGs in `frontend/` mapped in `main.gd` | [Review and captures](https://github.com/Landak-Programmer/paizin-land-board/blob/8c28848683c40c75a3e7fc081a323e6b02da0b9e/docs/ui/19-actions/expansion/33/handoff.md) | Seed 47 Web batch 26.61 s. Beg Berat retained the one-space minimum through resize. | Next A038. |
| 19 · [x] A038–A042 | Original SVGs in `frontend/` mapped in `main.gd` | [Review and captures](https://github.com/Landak-Programmer/paizin-land-board/blob/8c28848683c40c75a3e7fc081a323e6b02da0b9e/docs/ui/19-actions/expansion/38/handoff.md) | Seed 47 Web batch 25.28 s. Second Chance retained the mandatory replacement. Walkie Talkie kept its privacy condition. | Next A043. |
| 19 · [x] A043–A047 | Original SVGs in `frontend/` mapped in `main.gd` | [Review and captures](https://github.com/Landak-Programmer/paizin-land-board/blob/8c28848683c40c75a3e7fc081a323e6b02da0b9e/docs/ui/19-actions/expansion/43/handoff.md) | Seed 47 Web batch 24.80 s. One choice and two resolutions have distinct art. Default primary draws checked separately. | Next A048. |
| 19 · [x] A048–A050 | Original SVGs in `frontend/` mapped in `main.gd` | [Review and captures](https://github.com/Landak-Programmer/paizin-land-board/blob/8c28848683c40c75a3e7fc081a323e6b02da0b9e/docs/ui/19-actions/expansion/48/handoff.md) | Seed 47 Web batch 23.24 s. Kabel Kuat showed the unowned condition and the 25% reduction. | Stop before 20. |
| 01 · Campus and HUD · first pass not accepted | Existing implementation preserved in `frontend/campus.gd` and `frontend/main.gd` at `d9559e5`; D001–D002, D004–D005, L001, L051 and U001–U014 were attempted, not accepted as coverage | See the historical campus concept (retired) for the then-current visual target; the prior Codex run captured baseline and live views, but those captures are not checked into the repo | Prior Codex run reported Go 1.25.5 test and vet, Godot 4.7.2 import/startup/Web export, and an isolated Chrome roll/landing/handoff across four seats. It inspected 540 × 760, 390 × 844 and desktop; comparison against the new reference and 360 × 640 are not verified | Section 01 stays open after owner review. Section 02 remains on hold. |
| 01 · Representative sample verified | D001–002, L001 in `frontend/campus.gd`, `courtyard.png`, `tile.svg`, `stand.svg` | [Brief and comparisons](https://github.com/Landak-Programmer/paizin-land-board/blob/8c28848683c40c75a3e7fc081a323e6b02da0b9e/docs/ui/01/review.md) from 4f6b6cf against the historical campus concept (retired) | Raised the first live tile above the clock and recaptured at 540 × 760 before extending the route | Applied to the shipped loop |
| 01 · Campus and HUD verified locally | D004–005, L051, U001–014 in `frontend/main.gd`, `frontend/campus.gd` and [listed SVG sources](https://github.com/Landak-Programmer/paizin-land-board/blob/8c28848683c40c75a3e7fc081a323e6b02da0b9e/docs/ui/01/review.md) | [Opening](https://github.com/Landak-Programmer/paizin-land-board/blob/8c28848683c40c75a3e7fc081a323e6b02da0b9e/docs/ui/01/live540.png), [phone](https://github.com/Landak-Programmer/paizin-land-board/blob/8c28848683c40c75a3e7fc081a323e6b02da0b9e/docs/ui/01/live360.png), [desktop](https://github.com/Landak-Programmer/paizin-land-board/blob/8c28848683c40c75a3e7fc081a323e6b02da0b9e/docs/ui/01/desktop.png), [handoff](https://github.com/Landak-Programmer/paizin-land-board/blob/8c28848683c40c75a3e7fc081a323e6b02da0b9e/docs/ui/01/next360.png) | Go 1.25.5 test and vet, Godot 4.7.2 import, startup and single-threaded Web export passed. Chrome verified the four seats, inspection, pending input, recovery, landing and next actor. Emulated sizes only. | Stop after 01 for owner review |
| 01 · Gate opening sample in progress | D001–002, L001 and opening HUD subset in frontend/main.gd and campus.gd from 30e2f05 | [Brief, study and corrections](https://github.com/Landak-Programmer/paizin-land-board/blob/8c28848683c40c75a3e7fc081a323e6b02da0b9e/docs/ui/01-field/review.md), [live 540 × 760](https://github.com/Landak-Programmer/paizin-land-board/blob/8c28848683c40c75a3e7fc081a323e6b02da0b9e/docs/ui/01-field/live540.png) | Go test/vet, Godot import/startup/Web and Chrome opening plus menu return passed | Stop for sample review before expanding. Keep 02 on hold. |
| 01 · Campus and HUD revised locally | D001–002, D004–005, L001, L051, U001–014 in frontend/main.gd and campus.gd with field, field-kit, props and marks PNGs | [Study and tests](https://github.com/Landak-Programmer/paizin-land-board/blob/8c28848683c40c75a3e7fc081a323e6b02da0b9e/docs/ui/01-field/review.md), [540](https://github.com/Landak-Programmer/paizin-land-board/blob/8c28848683c40c75a3e7fc081a323e6b02da0b9e/docs/ui/01-field/final540.png), [360](https://github.com/Landak-Programmer/paizin-land-board/blob/8c28848683c40c75a3e7fc081a323e6b02da0b9e/docs/ui/01-field/final360.png), [drawer](https://github.com/Landak-Programmer/paizin-land-board/blob/8c28848683c40c75a3e7fc081a323e6b02da0b9e/docs/ui/01-field/finalmenu.png), [desktop](https://github.com/Landak-Programmer/paizin-land-board/blob/8c28848683c40c75a3e7fc081a323e6b02da0b9e/docs/ui/01-field/deskchoice.png) | Go test/vet, pinned Godot import/startup/Web, four Chrome sizes and seats, reload, Conquer and handoff passed. See test notes for limits. | Stop for owner review. No 02 work. |
| 02 · Portrait pilot rejected | No approved assets or integration | Prior pilot is not a reusable source | Not counted as coverage | Exclude portrait production only. 02’s identity UI and optional slot checks remain open. |
| 20 · Property modifiers verified | S080–S082, S084, S086–S088, U047, U049, U055, I045, I062–I063, L048–L050, F050–F053, F055 | [Lead review and browser evidence](https://github.com/Landak-Programmer/paizin-land-board/blob/8c28848683c40c75a3e7fc081a323e6b02da0b9e/docs/ui/20-property/expansion/handoff.md) | Go and both vet checks, Godot Web, smoke 16.22 s, A050 49.79 s and expansion 85.31 s passed. | Emulated Chromium. Continue with 21. |
| 21 · Fight preview verified | S089–S091, U050–U052, I042–I043, F057, F061 | [Lead review and browser evidence](https://github.com/Landak-Programmer/paizin-land-board/blob/8c28848683c40c75a3e7fc081a323e6b02da0b9e/docs/ui/21-preview/expansion/handoff.md) | Go, both vet checks and Godot Web passed. Smoke 22.23 s, Library 22.49 s and expansion 69.42 s. | Emulated Chromium. Continue with 22. |
| 22 · Fight settlement verified | S092–S099, F058–F060, F062–F065, X022–X026 | [Lead review and browser evidence](https://github.com/Landak-Programmer/paizin-land-board/blob/8c28848683c40c75a3e7fc081a323e6b02da0b9e/docs/ui/22-settlement/expansion/handoff.md) | Go, both vet checks and Godot Web passed. Smoke 16.58 s, attack 26.47 s and six two-seat scenarios 98.40 s. | Emulated Chromium. Continue with 23. |
| 23 · Sparring and debt verified | S100–S106, U053–U054, I046, F037, F056, X027 | [Lead review and browser evidence](https://github.com/Landak-Programmer/paizin-land-board/blob/8c28848683c40c75a3e7fc081a323e6b02da0b9e/docs/ui/23-debt/expansion/handoff.md) | Go, both vet checks and Godot Web passed. Smoke 25.37 s, spar 33.54 s, debt and spar loss 82.63 s, shortfall 54.73 s. | Emulated Chromium. Stop before 24. |
| 24 · Friendship verified | S059–S067, U065–U066, U069, U071, U081–U086, I054, F028, F038–F041, X016–X017 | [Lead review and browser evidence](https://github.com/Landak-Programmer/paizin-land-board/blob/8c28848683c40c75a3e7fc081a323e6b02da0b9e/docs/ui/24-friendship/expansion/handoff.md) | Failed Meet and real Heart 3, all six fills, paid confirmation and observer passed. Smoke 16.58 s. | Emulated Chromium. Stop before 25. |
| 25 · Romance verified | H017–H018, S068–S074, U067–U068, U070, I055, F042–F045, X018–X019 | [Lead review and browser evidence](https://github.com/Landak-Programmer/paizin-land-board/blob/8c28848683c40c75a3e7fc081a323e6b02da0b9e/docs/ui/25-romance/expansion/handoff.md) | Private date, partner choice and confession through Heart 5. Basic Action remained usable. Smoke 16.87 s. | Emulated Chromium. Stop before 26. |
| 26 · Encounter library verified | H002–H016, with H001 and H017–H018 replayed | [Lead review and browser evidence](https://github.com/Landak-Programmer/paizin-land-board/blob/8c28848683c40c75a3e7fc081a323e6b02da0b9e/docs/ui/26-library/expansion/handoff.md) | All 16 seeded encounters replayed through End turn. Both private cards activated in Web. Final smoke 15.05 s. | Emulated Chromium. Stop before 27. |
| 27 · Calendar and announcements verified | S107–S111, S115, I033, I059, U020–U021, U072–U073, U075–U076, F066–F068, X028 | [Lead review and browser evidence](https://github.com/Landak-Programmer/paizin-land-board/blob/8c28848683c40c75a3e7fc081a323e6b02da0b9e/docs/ui/27-calendar/expansion/handoff.md) | Local dismissal 60.07 s, timeline 31.55 s, group checks 38.05 s and class correction 19.84 s. | Emulated Chromium. Stop before 28. |
| 28 · Scheduled changes verified | G002–G009, S075, S112–S114, S116, U074, I060–I061 | [Lead review and browser evidence](https://github.com/Landak-Programmer/paizin-land-board/blob/8c28848683c40c75a3e7fc081a323e6b02da0b9e/docs/ui/28-scheduled/expansion/handoff.md) | Midyear 41.80 s, exam 37.35 s, Farewell and bell 41.05 s, smoke 19.44 s. | Emulated Chromium. Stop before 29. |
| 29 · Random events verified | G010–G056 | [Lead review and browser evidence](https://github.com/Landak-Programmer/paizin-land-board/blob/8c28848683c40c75a3e7fc081a323e6b02da0b9e/docs/ui/29-random/expansion/handoff.md) | 47 engine draws 2.79 s, complete match 0.09 s, seven fresh browser rolls 23.96 + 145.67 s. | Emulated Chromium. Stop before 30. |
| 30 · Results verified | S120–S124, U077–U079, F069–F071, X030–X033 | [Lead review and browser evidence](https://github.com/Landak-Programmer/paizin-land-board/blob/8c28848683c40c75a3e7fc081a323e6b02da0b9e/docs/ui/30-results/expansion/handoff.md) | Solo and loss 53.22 s, four-way tie 28.40 s, smoke 28.58 s. | Emulated Chromium. Stop before 31. |
| 31 · Recovery and abandonment verified | S125–S130, U041–U043, U080, I065–I066 | [Lead review and browser evidence](https://github.com/Landak-Programmer/paizin-land-board/blob/8c28848683c40c75a3e7fc081a323e6b02da0b9e/docs/ui/31-recovery/expansion/handoff.md) | Rejoin 33.06 s, private reveal 45.91 s, held and stale request 34.77 s, vote and withdrawal 61.28 s. | Emulated Chromium. Stop before 32. |
| 32 · Gate to DM verified | L002–L010 | [Phone gates and tests](https://github.com/Landak-Programmer/paizin-land-board/blob/8c28848683c40c75a3e7fc081a323e6b02da0b9e/docs/ui/32-campus/handoff.md) | Chromium Web | Emulated displays. Continue with 33. |
| 33 · DM to Grand Stand verified | L012–L020 | [Phone gates and tests](https://github.com/Landak-Programmer/paizin-land-board/blob/8c28848683c40c75a3e7fc081a323e6b02da0b9e/docs/ui/33-campus/handoff.md) | Chromium Web | Emulated displays. Continue with 34. |
| 34 · Grand Stand to Bilik Disiplin verified | L022–L028, L030 | [Phone gates and tests](https://github.com/Landak-Programmer/paizin-land-board/blob/8c28848683c40c75a3e7fc081a323e6b02da0b9e/docs/ui/34-campus/handoff.md) | Chromium Web | Emulated displays. Continue with 35. |
| 35 · Bilik Disiplin to Gate verified | L032–L040 | [Phone gates and tests](https://github.com/Landak-Programmer/paizin-land-board/blob/8c28848683c40c75a3e7fc081a323e6b02da0b9e/docs/ui/35-campus/handoff.md) | Chromium Web | Emulated displays. Continue with 36. |
| 36 · Integrated review verified | I035–036 and I072–073 deferred | [Phone gates and tests](https://github.com/Landak-Programmer/paizin-land-board/blob/8c28848683c40c75a3e7fc081a323e6b02da0b9e/docs/ui/36-campus/handoff.md) | Chromium Web | Emulated displays. Complete · see review limits. |
