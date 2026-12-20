# Paizin Land UI master plan

Use this plan for progressive UI development. Start with the board, prove a complete turn, then expand the art as the game needs it. The plan covers the 720 workbook briefs at revision `4c29698`, including the 191 named assets. Agents can work entirely from this repository.

## Current handoff

| Last verified stage | Resume | First action | Evidence |
|---|---|---|---|
| 01 composition accepted from screenshot only | **02 · Portraits** | Start with the player portrait at actual HUD size, then Yaz. Carry the same identity cues into 03. | [Visual review](#visual-review-before-portraits) |

### Visual review before portraits

**Proceed to 02.** The Malaysian school setting reads clearly. Keep the restrained cream and teal palette, open field for rolls and effects, and visible turn and action cues. The main weakness is that the parts look drawn from different viewpoints at different levels of detail.

| Follow-up | What the screenshot shows | What to check when that work comes up |
|---|---|---|
| 02–03 · Identity | The seat badges and numbered pawns rely on color and text. The generic typography leaves little character identity. | Test the portrait in the smallest seat badge. Carry one distinctive hair or uniform detail into the piece so it remains recognizable without its number. |
| 06 · Board geometry | The pitch reads almost straight down while the school faces forward. The route appears to break just above Gate on the left. | Check that join at phone size. Align tile sides, building angles and contact shadows to one camera. Keep the center clear. |
| 08 · Dice | The dice look pasted onto the Roll control. Their edges and lighting differ from the button. | Use one consistent die model or face set. Check pip placement, perspective, shadow and legibility at button and roll sizes. |
| 32–35 · Locations | Many tiles are blank. The bus, kiosk and books vary in scale and angle against a soft, textured field. | Compare adjacent props together on the actual tiles. Match footprint, edge sharpness and shadow direction. Keep the field markings quiet and crisp. |

The user confirmed that the field and dice were generated. Judge replacements by how well they fit the scene. Reuse shared geometry for repeated forms and keep markings editable. These follow-ups belong to their respective stages and do not block portraits.

## Execution workflow for every stage

**Every batch inherits the [Malaysian school art direction](UI_GUIDE.md#malaysian-school-art-direction) and [full-screen match layout](UI_GUIDE.md#compose-the-match-around-the-board).** Apply these rules to the brief, reference selection, production and review. They override conflicting styling in older prompts, workbook labels, screenshots and prior work. Keep non-match screens visually consistent without adding a game board to menus.

**Scope first.** A request to plan, document or audit a workflow ends with the requested documentation or report. Do not generate artwork, implement a stage or advance the handoff for that request. For a targeted change, apply the relevant checks without expanding into unrelated stages. For “continue the UI”, run the following loop. The agent makes routine design decisions, compares results and fixes defects without waiting for user sign-off.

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

If no suitable reference exists, establish **one representative target for the missing visual decision** before scaling up. Reuse an existing source, compose a design study or generate one focused reference as needed. Use the brief below. Inspect it, correct inconsistencies and save the reusable source under a stable repository path. A state variant that reuses a verified component only needs the existing reference and a defined change. Never treat a rough baseline as the quality target.

> Create one [asset, view or short pose sequence] for [state and subject]. Match [attached source] in [specific features]. Change only [visible difference]. Compose for [viewport or crop] with [focal point and safe area]. Preserve [identity, lighting, scale or hierarchy]. Leave [live fields] editable. Exclude unrelated controls, slide furniture, fake data and generic placeholders. The result must show [observable visual checks].

Include this direction in every visual brief, adapting the subject to its role.

> Simple Malaysian school. Original stylized 2.5D miniature game art, clear shapes, matte surfaces, consistent scale and soft upper-left light. Keep the subject readable at play size. Use quiet surroundings and a single focal point. No photorealistic wallpaper, metallic trim, oversized frames or ornamental clutter. For a match scene, float compact controls over one continuous world and keep the route, active piece and decision clear. For an isolated asset, omit the rest of the scene and all unrelated UI.

Replace every bracketed field from the working brief. Keep new references separate from runtime assets. Preserve sources, rights and creation settings. If a tool is unavailable, use an existing compatible technique or continue independent work. Document a real blocker if the target still cannot be established.

### 3. Prove one sample, then expand

Before polishing artwork, check the live composition. For match work, verify that the world fills the viewport, controls overlay it and the primary action fits without scrolling. If the affected layout fails, address the layout within scope before decorating it. For other assets, check the intended crop, visual hierarchy and available space in their actual destination. Record unrelated defects without expanding the task.

1. Integrate the smallest representative unit into the running game with real state and existing controls. Keep the surrounding experience usable. Use the same camera, framing and seat as the baseline where possible.
2. Inspect the live capture beside the target at phone size, then inspect the relevant detail at full size. Name each visible mismatch, change the source responsible and recapture. Check for flat stand-ins, generic controls, inconsistent scale, muddy contrast, clipped content and effects hiding a decision.
3. Expand only after that sample passes the applicable visual checks and the relevant part of the stage’s **Pass** line. Reuse the verified asset or component for related states. Inspect the expanded batch in context, including the hardest crop or longest label. A failed sample stays in the current batch until corrected.
4. Continue through the requested scope. Batch boundaries are checkpoints for the agent. Do not pause for routine design approval or generate every possible reference up front.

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

- **Source of truth.** Read [GAME_RULES.md](GAME_RULES.md), [CONTENT_GUIDE.md](CONTENT_GUIDE.md) and [ARCHITECTURE.md](ARCHITECTURE.md). Consult the current room and `internal/store/default_*.go` for names, order and content. The Go engine determines actions, costs, outcomes and visibility. The client presents confirmed state. Record catalog changes by stable content key when numbering drifts.
- **Depth.** Target a miniature Malaysian campus with raised bevels, visible side faces, planted pieces, layered silhouettes and contact shadows. Start with an orthographic 45° azimuth, 35° elevation and upper-left light as a proposal. Preserve the verified camera. Blender can render offline sprites. Godot remains native 2D with Compatibility rendering.
- **Style.** Start with original anime portraits, compact chibi pieces, matte cream surfaces, muted green, ink and one teal interaction accent. Reuse the verified palette, uniform, face, proportions and pivots. Leave room for live names and values. Use original illustrated symbols and legible silhouettes.
- **Generation brief.** For each needed image, specify one subject and state, attach the closest verified source and actual crop, name the details to preserve and describe the change. Request one isolated asset with clear margins or one scene composed for the target viewport. Exclude decks, annotation panels, fake labels, emoji and unrelated controls. Review the result at actual display size before reuse. Save editable sources, settings, origin, rights and any attribution alongside the work.
- **Suggested crops.** Square miniature or icon, 2:3 full figure or card, 4:3 illustration window, 9:16 phone composition adapted to the real viewport. Keep text and interactive regions separate. Check alpha edges, readable tap targets and focus. Never make a secret hand visible to another seat.
- **Motion.** Use the same subjects and camera through anticipation, travel, contact, impact, recovery and settled result. Inspect a peak frame and the whole sequence. Draw a six-beat storyboard only when timing or staging remains unclear. Short motion must leave the same readable outcome and usable next control.

## Reading the steps

Every step has a checkbox, work instruction, exit check and coverage IDs. IDs identify reference intent, not a generation count. Ranges are inclusive. The current step and the verified sources replace the old Excel batch order and attachment instructions.

| Prefix | Coverage | Prefix | Coverage |
|---|---|---|---|
| D | 8 direction studies folded into the work | S | 130 screen states |
| L | 40 locations and 12 scenery elements | U | 101 components and variants |
| C | 95 cast studies and poses | I | 73 icons |
| A | 50 Action cards | H | 18 Heroine cards |
| G | 56 Global cards | F | 71 visual effects |
| X | Paired motion and storyboard, e.g. X009 covers M009 and B009 | M and B | 33 peaks and 33 sequences |

## Visual direction

- [ ] **01 · Campus and HUD**
  - Inspect the current board and capture the same seat at both target sizes. Compose Gate, a raised tile, the route and a compact four-seat HUD with one primary command.
  - **Pass** — The active tile, next action and spendable balance read together. Record the camera, palette, tile footprint, control states and baseline capture.
  - **Coverage** — D001–D002, D004–D005, L001, L051, U001–U014

- [ ] **02 · Portraits**
  - Use 01’s palette and portrait slot to draw one player and Yaz. Establish uniform, face, bust crop and turnaround.
  - **Pass** — Both faces read at HUD scale. Save the identity sources and portrait crop.
  - **Coverage** — D003, C001–C003, C041–C042

- [ ] **03 · Chibi pieces**
  - Reduce 02’s player to a planted board piece. Fit it to 01’s tile and test the four-piece arrangement using distinct seat marks.
  - **Pass** — Feet meet the surface, contact shadows agree and no seat hides another. Record pivot and scale.
  - **Coverage** — C043, L047, L052

- [ ] **04 · Card language**
  - Use 03’s board scale and 02’s Yaz for one Action, Heroine and Global example each. Compose separate fronts, backs, art windows and live labels.
  - **Pass** — Jalan Pintas, Meet Yaz and Perhimpunan Pertama are recognizable at play size. Save one reusable frame family.
  - **Coverage** — D007, A001, H001, G001, U087–U092

- [ ] **05 · Controls and feedback**
  - Apply 04’s frames to a real reveal. Exercise press, focus, confirmation, inspection, return and a short glint. Assemble the five masters in one coherent review of the same turn.
  - **Pass** — One decision stays reachable with motion shortened. Save control sources, effect settings and the five reference paths together.
  - **Coverage** — D008, F001, F014–F017, U036–U040, I068–I071

## First playable turn

- [ ] **06 · Board geometry**
  - Use 05’s verified visual direction and 01’s footprint. Place DM, Grand Stand and Bilik Disiplin relative to Gate. Fit ground, paths, scenery and focus controls around the existing route.
  - **Pass** — Trace the shipped 40 spaces clockwise. Keep the room order and current names. Check overlap at both sizes.
  - **Coverage** — L011, L021, L031, L041–L045, S021, I067

- [ ] **07 · Player HUD**
  - Anchor 06’s active piece to its panel. Show actor, observer, turn, stats, balances, history and the command tray. Use existing seat identities while finishing portraits.
  - **Pass** — An observer can inspect public facts and return without acting. Only usable reputation appears spendable.
  - **Coverage** — S015–S018, S020, U015–U019, U022–U027, I024–I029, I034, I038–I039

- [ ] **08 · Roll**
  - Use 07’s command tray to animate one confirmed roll, then single die, comparison, reroll and doubles. Derive six faces from one die design.
  - **Pass** — The retained throw and accumulated total stay visible. Doubles wait for the extra throw before travel.
  - **Coverage** — D006, S022–S026, S032, U096–U101, I030, I044, F003–F005, F007, X001–X002

- [ ] **09 · Travel and landing**
  - Move 08’s result along 06’s path. Exercise fixed distance, reverse, swap, skip, Gate crossing, landing and a Kantin reward in separate cases.
  - **Pass** — The piece settles on the confirmed space. Ordinary intermediate spaces do not trigger events. Reward feedback precedes the draw.
  - **Coverage** — S031, S033–S039, F008–F013, F026, F030–F032, X004–X008, X015

- [ ] **10 · Draw and decide**
  - Follow 09’s landing with 04’s card. Test instant reveal, Bas Sekolah choices, choose one, resolve both and discard when offered.
  - **Pass** — Only the chooser sees actionable controls. A relocation cannot create a second landing event.
  - **Coverage** — S040–S045, U095, F018, F021, X009–X010, X013, A002–A004

- [ ] **11 · Location and turn end**
  - Carry 10’s result to Library. Exercise own, unowned, special and rival states, conquer or pass, pay, ownership flag, income and handoff. Retain current fight access.
  - **Pass** — Run one complete turn through the next seat and P4 to P1. Verify a card relocation skips the old property. Save a short replay of the turn.
  - **Coverage** — L029, L046, S076–S079, S083, S085, S117–S119, U044–U046, U048, I047, I050–I053, F002, F029, F046–F049, F054, X020–X021, X029

## Character and room flow

- [ ] **12 · Seat identities**
  - Use 11’s turn as a pose test. Finish P1 then P2, P3 and P4 separately from 02–03. Reuse idle, walk, jump, landing, attack, guard, recoil, win and lose motion where possible.
  - **Pass** — Each seat’s portrait, piece and mark agree through handoff. Pose studies are covered by actual animation when legible.
  - **Coverage** — C044–C095

- [ ] **13 · Heroine identities**
  - Use 12’s scale and motion conventions. Complete Yaz, Alyaa, Roze and Honey one at a time. Test portrait, expressions, chibi, greeting, item, friendship, date and confession poses.
  - **Pass** — The four stay distinct across expressions and sizes. Carry the same established faces into every later encounter.
  - **Coverage** — C004–C010, C011–C040

- [ ] **14 · Entry and rooms**
  - Use 13’s cast and 12’s seat marks in the title, private login, game list, create, join, resume, waiting, leave and host cancellation views.
  - **Pass** — Room codes remain distinct from credentials. Verify one host and one joining seat. Exclude tokens from evidence.
  - **Coverage** — S001–S008, U028–U031, I037, I064

- [ ] **15 · Setup and opening**
  - Take 14’s room through ability, house, class, One and Only focus, readiness and opening. Work in groups of five abilities, four houses and four classes.
  - **Pass** — Host rolls first. Pre-roll affiliation edits preserve ability. Setup feeds the same HUD as 07.
  - **Coverage** — S009–S014, S019, I001–I018, I040–I041, I048–I049, U032–U035

## Action cards and exceptions

- [ ] **16 · Hand and inventory**
  - From 15’s opening, test empty inventory then received items, passive stacks, private usable cards, reserved draws and spent allowance.
  - **Pass** — Opponents see public passives and usable counts only. Summon Kamal has no invented activation.
  - **Coverage** — S046, S048–S051, S056–S057, U056–U061, U063, U093–U094, I019–I023, I031–I032, I056–I058, F019–F020, F033, X011

- [ ] **17 · Targeting and reactions**
  - Use 16’s hand to select an opponent, copy, sabotage, inspect, block and transfer. Show source, recipient and consumed copies.
  - **Pass** — Compare both seats. A private inspection is a snapshot. A blocked effect cannot show a successful hit.
  - **Coverage** — S047, S052–S055, S058, U062, F022–F025, F027, F034–F036, X012, X014

- [ ] **18 · Movement exceptions**
  - Apply 17’s interception feedback to three doubles and Surat Doktor. Test Yaz adjustment and Honey bonus with their matching portraits.
  - **Pass** — Distinguish natural dice from adjustments. Punishment cancels movement and Gate reward unless prevented.
  - **Coverage** — S027–S030, F006, X003

- [ ] **19 · Action library**
  - Use 18’s dice and 16–17’s storage and reaction states. Cover remaining instant, passive and usable cards in catalog order with the same window as 04.
  - **Pass** — Each shipped card maps to the correct title, effect and mode. Preview one of each mode in the live frame.
  - **Coverage** — A005–A050

## Property and combat

- [ ] **20 · Property modifiers**
  - Apply 19’s cards to 11’s locations. Show prerequisites, insufficient funds, discounts, block completion, bypass, protection and flood overlays.
  - **Pass** — The displayed cost, ownership and disabled reason agree with the live offer. No baked prices.
  - **Coverage** — S080–S082, S084, S086–S088, U047, U049, U055, I045, I062–I063, L048–L050, F050–F053, F055

- [ ] **21 · Fight preview**
  - Open a contest on 20’s rival tile. Compare both powers, multipliers, odds, boosts, eligibility and both payment outcomes before commitment.
  - **Pass** — Test Library and Court Basketball. A player can distinguish entry requirement from victory payment.
  - **Coverage** — S089–S091, U050–U052, I042–I043, F057, F061

- [ ] **22 · Fight settlement**
  - Use 21’s two combatants for clash, defense, win, loss, retry, reduced penalty, blocked takeover and Comeback Kid. Split attack, defense and retry checks.
  - **Pass** — Resolve once after the final outcome. A prevented takeover retains the flag and suppresses victory payment.
  - **Coverage** — S092–S099, F058–F060, F062–F065, X022–X026

- [ ] **23 · Sparring and debt**
  - Reuse 22’s clash for a separate sparring test. Follow a shortfall through appeal, property surrender, remaining debt and settlement.
  - **Pass** — Sparring never transfers ownership. An out-of-turn debtor can act. Show actual claimable value before surrender.
  - **Coverage** — S100–S106, U053–U054, I046, F037, F056, X027

## Relationships

- [ ] **24 · Friendship**
  - Reuse 23’s confirmed choice and payment presentation for Meet, ordinary, item and special encounters. Show affinity, requirements, consolation, earned hearts and friendship perks.
  - **Pass** — Test a failed requirement and advancement to Heart 3. Use one five-slot control for all six fill states.
  - **Coverage** — S059–S067, U064–U066, U069, U071, U081–U086, I054, F028, F038–F041, X016–X017

- [ ] **25 · Romance**
  - Build on 24’s hearts with generic private invitation and confession cards, partner choice, date, commitment, unavailable state and Heart 5.
  - **Pass** — Verify items, eligible phase and partner restrictions. Keep romance separate from the basic Action allowance.
  - **Coverage** — H017–H018, S068–S074, U067–U068, U070, I055, F042–F045, X018–X019

- [ ] **26 · Encounter library**
  - Use 25’s partner presentation and 13’s identity sources. Finish the four encounter types per heroine, starting with Yaz’s remaining three.
  - **Pass** — Check Yaz with Pensil, Alyaa with Bola, Roze with Buku Nota and Honey with Nasi Goreng. All 18 cards fit the same frame.
  - **Coverage** — H002–H016

## School and match end

- [ ] **27 · Calendar and announcements**
  - Reuse 26’s card window for Global draws. Display current progress, next milestone, schedule, history, group winners and private outcomes.
  - **Pass** — Progress counts Global draws out of 25. Dismissing an announcement locally does not block another seat.
  - **Coverage** — S107–S111, S115, I033, I059, U020–U021, U072–U073, U075–U076, F066–F068, X028

- [ ] **28 · Scheduled changes**
  - Advance 27’s timeline through scheduled milestones, mass relocation, temporary rule changes, final exams and Farewell. Split at midyear.
  - **Pass** — No extra landing from Global movement. Check expiry, romance location exception and Farewell rewards before the last bell.
  - **Coverage** — G002–G009, S075, S112–S114, S116, U074, I060–I061

- [ ] **29 · Random events**
  - Use 28’s public and private result patterns to cover the random pools by interval. Reuse existing locations, cast and effect art.
  - **Pass** — All 47 random definitions map to the correct interval. A match uses 16 of them alongside nine scheduled events.
  - **Coverage** — G010–G056

- [ ] **30 · Results**
  - Close 29’s calendar with Habis Sekolah. Compose individual win, loss, shared victory, score breakdown and lobby return.
  - **Pass** — Global 25 stops immediately. All tied leaders remain visible after celebration. Check each total against the three balances.
  - **Coverage** — S120–S124, U077–U079, F069–F071, X030–X033

- [ ] **31 · Recovery and abandonment**
  - Separate 30’s scored ending from abandonment. Test pending requests, disconnect, resume, stale action, voting, withdrawal and abandoned rooms.
  - **Pass** — Three votes end without a winner. A resumed private decision survives. No automatic retry or timeout.
  - **Coverage** — S125–S130, U041–U043, U080, I065–I066

## Campus completion and release

- [ ] **32 · Gate to DM**
  - Resume 31’s room and inspect 06’s first edge. Complete the nine spaces after Gate using the current footprint.
  - **Pass** — Check shared occupancy, names and landing visibility at the water tank approaching DM.
  - **Coverage** — L002–L010

- [ ] **33 · DM to Grand Stand**
  - Match 32’s scale on the next edge, from Dobi through Bilik Saka.
  - **Pass** — Verify Kantin, Koperasi and Bilik Gym reward cues remain distinct from ownership.
  - **Coverage** — L012–L020

- [ ] **34 · Grand Stand to Bilik Disiplin**
  - Use 33’s lighting on the sports edge. Reuse Library from 11 and complete the surrounding spaces.
  - **Pass** — Court, fields, pond and academic spaces read distinctly. Library stays in its correct slot.
  - **Coverage** — L022–L028, L030

- [ ] **35 · Bilik Disiplin to Gate**
  - Continue 34’s edge treatment from Bilik Robotik through Dewan. Inspect the seam back to Gate.
  - **Pass** — All 40 positions are accounted for once, with four recognizable corners and legible tokens.
  - **Coverage** — L032–L040

- [ ] **36 · Integrated review**
  - Replay the complete 35 board through setup, choice, combat, romance, reconnect and final standings. Review settings, help, audio and motion symbols only where supported.
  - **Pass** — Record unsupported optional concepts as deferred. Verify mobile and desktop, short motion, private state and final results. List unresolved gaps and evidence.
  - **Coverage** — I035–I036, I072–I073

## Named art batches

Use the names to find the matching definition. Read its actual effect before choosing the illustration. Finish one row at a time. Tick off completed batches in the evidence log. For setup, use I001–I010 for abilities, I011–I014 for houses, I015–I018 for classes and I019–I023 for the five items. Heroine portraits are C003, C013, C023 and C033.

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
| 04 | H001 | Meet Yaz |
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

## Reference lookup

Within each row, read left to right in ID order. For X, check both the peak pose and the complete movement. Use this lookup when a step spans several batches.

| IDs | Reference subjects |
|---|---|
| D001–D005 | Campus art direction / Tile master / Player design master / Interface master / Board and HUD master |
| D006–D008 | Dice master / Card master / Impact master |
| L041–L045 | Ground / Centerpiece / Route / Trees / Scenery |
| L046–L050 | Owner flag / Shared space / Protection / Flood / Block set |
| L051–L052 | Focus / Player shadow |
| C001–C005 | Yaz • identity / Yaz • Turnaround / Yaz • Portrait / Yaz • Expressions / Yaz • Chibi |
| C006–C010 | Yaz • Greeting, open palm / Yaz • Giving the matching item with both hands / Yaz • Friendship smile with a small wave / Yaz • Wholesome date, walking beside an unseen companion / Yaz • Confession, sincere expression holding a sealed note |
| C011–C015 | Alyaa • identity / Alyaa • Turnaround / Alyaa • Portrait / Alyaa • Expressions / Alyaa • Chibi |
| C016–C020 | Alyaa • Greeting, open palm / Alyaa • Giving the matching item with both hands / Alyaa • Friendship smile with a small wave / Alyaa • Wholesome date, walking beside an unseen companion / Alyaa • Confession, sincere expression holding a sealed note |
| C021–C025 | Roze • identity / Roze • Turnaround / Roze • Portrait / Roze • Expressions / Roze • Chibi |
| C026–C030 | Roze • Greeting, open palm / Roze • Giving the matching item with both hands / Roze • Friendship smile with a small wave / Roze • Wholesome date, walking beside an unseen companion / Roze • Confession, sincere expression holding a sealed note |
| C031–C035 | Honey • identity / Honey • Turnaround / Honey • Portrait / Honey • Expressions / Honey • Chibi |
| C036–C040 | Honey • Greeting, open palm / Honey • Giving the matching item with both hands / Honey • Friendship smile with a small wave / Honey • Wholesome date, walking beside an unseen companion / Honey • Confession, sincere expression holding a sealed note |
| C041–C045 | P1 • Turnaround / P1 • Portrait / P1 • Expressions / P1 • Chibi / P1 • Idle relaxed stance |
| C046–C050 | P1 • Mid-stride walk / P1 • Jump with knees lifted / P1 • Landing crouch / P1 • Friendly sparring lunge / P1 • Guard stance |
| C051–C055 | P1 • Recoil without injury / P1 • Victory fist raised / P1 • Defeat with lowered shoulders / P2 • identity / P2 • Turnaround |
| C056–C060 | P2 • Portrait / P2 • Expressions / P2 • Chibi / P2 • Idle relaxed stance / P2 • Mid-stride walk |
| C061–C065 | P2 • Jump with knees lifted / P2 • Landing crouch / P2 • Friendly sparring lunge / P2 • Guard stance / P2 • Recoil without injury |
| C066–C070 | P2 • Victory fist raised / P2 • Defeat with lowered shoulders / P3 • identity / P3 • Turnaround / P3 • Portrait |
| C071–C075 | P3 • Expressions / P3 • Chibi / P3 • Idle relaxed stance / P3 • Mid-stride walk / P3 • Jump with knees lifted |
| C076–C080 | P3 • Landing crouch / P3 • Friendly sparring lunge / P3 • Guard stance / P3 • Recoil without injury / P3 • Victory fist raised |
| C081–C085 | P3 • Defeat with lowered shoulders / P4 • identity / P4 • Turnaround / P4 • Portrait / P4 • Expressions |
| C086–C090 | P4 • Chibi / P4 • Idle relaxed stance / P4 • Mid-stride walk / P4 • Jump with knees lifted / P4 • Landing crouch |
| C091–C095 | P4 • Friendly sparring lunge / P4 • Guard stance / P4 • Recoil without injury / P4 • Victory fist raised / P4 • Defeat with lowered shoulders |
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
| U011–U015 | Button state • Depressed inset face / Button state • Selected check crest / Button state • Disabled matte surface / Button state • Pending spinner socket / HUD • Local portrait plaque |
| U016–U020 | HUD • Rival portrait tab / HUD • Active turn halo / HUD • Turn banner / HUD • Round counter / HUD • Global progress rail |
| U021–U025 | HUD • Next event ribbon / HUD • Resource pill / HUD • Stat chip / HUD • Public effect slot / HUD • Bottom command tray |
| U026–U030 | HUD • Toast ribbon / HUD • History drawer / Panel • Login field / Panel • Shareable room code box / Panel • Room seat occupied |
| U031–U035 | Panel • Room seat empty / Panel • Ready stamp / Panel • Ability selection tile / Panel • House shield mount / Panel • Class plaque |
| U036–U040 | Panel • Confirmation dialog / Panel • Tooltip / Panel • Scrolling list row / Panel • Tab strip / Panel • Scrollbar |
| U041–U045 | Panel • Warning banner / Panel • Reconnect notification / Panel • Loading medallion / Property • Location label plate / Property • Cost capsule |
| U046–U050 | Property • Owner seal / Property • Locked requirement chip / Property • Visit payment arrow / Property • Discount badge / Property • Power comparison rail |
| U051–U055 | Property • Chance dial / Property • Versus divider / Property • Debt meter / Property • Surrender checkbox / Property • Protection corner |
| U056–U060 | Hand • Satchel panel / Hand • Empty slot / Hand • Occupied slot / Hand • Stack count bubble / Hand • Private hand fan |
| U061–U065 | Hand • Passive stack / Hand • Target highlight / Hand • Consumed card outline / Relationship • Portrait medallion / Relationship • Blank dialogue box |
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
| 01 · Composition review only | No asset changes | User-supplied opening-turn screenshot, four pieces at Gate | Visual review only. No live build or other viewport verified here. The stage checkbox remains open for live evidence. | Continue with 02 per user direction. |
