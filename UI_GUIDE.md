# Paizin Land UI guide for agents

Use the [shared execution workflow](UI_MASTERPLAN.md#execution-workflow-for-every-stage) for reference selection, visual comparison, correction and handoff across all stages. Resume from the [current handoff](UI_MASTERPLAN.md#current-handoff).

## School calendar

Show the current Global event count and the next scheduled school event during a match. Players can inspect the scheduled calendar, past events and active temporary rules. Announce each Global event to every seat, including competition winners and public consequences. Show private card outcomes only to the affected player. Dismissing an announcement is local and does not delay other players. The final screen shows standings and all tied winners when Habis Sekolah resolves.

**A player opening a match should see a miniature school campus, recognize their piece, know whose turn it is and understand what they can do next.** A player watching a turn should be able to explain what changed without opening the log.

This guide describes the finished experience. It grants no permission to start implementation, change technology, install software or expand a task into a redesign. Apply the relevant criteria to the work requested. Leave unrelated surfaces alone.

## What is fixed and where agents have discretion

- Follow [AGENTS.md](AGENTS.md), the pins in [README.md](README.md) and the ownership boundaries in [ARCHITECTURE.md](ARCHITECTURE.md). Inspect the current frontend and the actual view sent to each seat. Check [GAME_RULES.md](GAME_RULES.md) and [CONTENT_GUIDE.md](CONTENT_GUIDE.md) before depicting mechanics or content.
- Use [Game of Dice](https://play.google.com/store/apps/details?id=com.joycity.god) as a reference for the depth of its board, the prominence of character art and the excitement of a roll. Give Paizin Land original artwork, silhouettes, symbols, typography and compositions. Keep the school's own place names and identity.
- Apply the [Malaysian school art direction](#malaysian-school-art-direction) to every new or reused visual. Use original artwork for the game. Keep the existing Godot 2D runtime and support both wide and narrow screens.
- **No placeholders.** Every delivered surface must use finished artwork, real labels and working interactions. Exclude sample players, invented numbers, generic silhouettes awaiting replacement, emoji standing in for art, dead buttons and mock screenshots embedded as UI. If essential art or data is missing, preserve the working surface and identify the specific gap. The verified game uses live names and generic symbols. Follow the [heroine artwork plan](UI_MASTERPLAN.md#heroine-artwork-by-screen) when redesigning these screens. Keep the player HUD on seat marks. Never present an unfinished surface as complete.

## Malaysian school art direction

The game should look like a small, tangible Malaysian school board game. The track, miniature locations and students carry the scene. Use stylized, hand-painted shapes, simple materials and consistent 2.5D depth. A quiet field with a few recognizable school details is enough.

- **Setting.** Draw from everyday details such as cream classroom blocks with open corridors, shaded walkways, louvred windows, red pitched roofs, a canteen awning, a court or a rain tree. Pick a few that help identify the location. Keep large areas of grass or tabletop calm. Avoid photographic scenery, elaborate estates, ornate gates and dense flowers competing with the route.
- **Depth.** Give each space a rounded matte top, visible side wall, narrow seam and soft contact shadow. Use one elevated orthographic viewpoint and one light direction across buildings, pieces, props and dice. Show location identity with a short label or simple illustrated mark. Place miniature property details on their spaces. Keep the center quiet for dice, cards and results.
- **People.** Use expressive, age-appropriate students in recognizable school attire. Match each player’s chibi piece to its seat emblem through a clear silhouette and consistent seat mark. Keep feet and shadow on the occupied tile. Offset shared occupants within the tile or an anchored expansion. Detached numbered counters fail this test.
- **Palette.** Start with chalk cream `#FFF7E5` for tile tops, muted field green `#83AD8B` for the ground, ink `#203345` for labels, and teal `#00695F` with white text for the main action. Use terracotta `#BA6049` sparingly on roofs. These are starting swatches. Check contrast on the rendered surface. Keep seat marks distinct through shape as well as color.
- **Restraint.** No default gold, brass or metallic trim on tiles, controls, cards, panels or portraits. Avoid double borders, glossy plaques, repeated crests and persistent glow. Use whitespace, shape, local contrast and a soft shadow to group information. Limit strong emphasis to the current action or outcome. A reward may briefly animate without restyling the interface.

## Compose the match around the board

Use one continuous playfield covering the viewport, including the area behind the HUD. Keep the board route inside safe margins. A rectangular scene inserted between header and footer controls fails even if the illustration is attractive.

| Layer | Behavior |
| --- | --- |
| Ground and route | Fill the screen with quiet illustrated ground. Fit the complete loop at rest, with room for raised buildings and the active piece. Use the same perspective for the environment and route. |
| Pieces and effects | Anchor occupants and ownership to spaces. Stage a roll over the open center. A result should settle without obscuring the next decision. |
| Floating HUD | Position compact seat groups at safe edges, turn and Global progress near the top, and one primary action within reach. Keep the relevant balance beside the decision. Avoid opaque bands across the viewport. |
| Contextual controls | Open class and house changes, inventory, calendar, player details and history on demand. Use anchored popovers or a compact drawer. Keep legal choices discoverable. No full-width stack of secondary actions. |
| Temporary states | Indicate a submitted action locally without shifting the scene. Keep pending choices available after inspection. Let cards and fights take focus briefly, then restore the previous board view. |

**Wide screens.** Use open corners for seat groups, the side for a small utility cluster and the lower edge for hand or roll. **Narrow screens.** Regroup seats into compact pairs, simplify secondary labels and move utilities into one expanding control. Preserve readable tap areas and the same full-screen world. The match itself never scrolls. Only bounded detail lists may scroll inside their overlays.

**Godot implementation.** Inspect the current match layout before reuse. In native 2D, use a viewport-sized playfield with separate world and screen-space Control layers. Fit and anchor them on resize. A page-level ScrollContainer or VBoxContainer must not determine match height. Restrict list containers to their local content. Leave empty overlay regions transparent to board input, and prevent taps through modal controls. Preserve existing command and privacy boundaries.

| Question | What the screen should answer |
| --- | --- |
| Who am I and who acts now? | All four players have distinct emblems, names and matching token marks. Identify the local seat explicitly. Pair the active frame with a written turn cue and show the round and Global event progress separately. |
| Where am I going? | Show the active piece, nearby spaces and direction of travel. Keep the destination clear of the action panel. Give a way back to the active piece if the camera can be moved. |
| What can I afford? | Label usable reputation beside spending choices. Give total reputation its own label. Make claimable and non-usable amounts easy to inspect without implying they are cash. |
| What can I do? | Give the current action the strongest visual weight. Present mutually exclusive decisions with comparable prominence and visible consequences. Keep inspection controls quieter. |
| What just happened? | Show the confirmed result near the affected piece, tile or balance. Keep the last roll readable after motion ends. Put detailed history within reach. |

Keep player stats, inventory, heroine requirements, room details and history available on demand. Opening a detail view should preserve the board position and pending choice. Closing it should restore focus to the control that opened it. A required decision stays available until resolved, including after inspecting a relevant player or location.

## Make the campus feel built by hand

**Depth.** Use a consistent viewpoint, tile thickness, light direction and contact shadows. Separate ground, raised spaces, buildings, pieces and highlights. A piece should appear planted on its space. Let roofs overlap scenery, while protecting the route, tokens and ownership marks from occlusion.

**Geography.** Follow the room's ordered locations. The shipped 40-space loop has four natural corner landmarks at Gate, DM, Grand Stand and Bilik Disiplin. Make their silhouettes recognizable at board scale. Use details such as dormitory windows, a canteen awning or the pond at Kolam Kura-kura to distinguish areas. Preserve the room's order and names if its catalog differs.

**Information at two scales.** At overview size, prioritize the path, occupancy, special spaces and ownership. Pair player color with an emblem or flag shape. If pieces share a space, every occupant remains identifiable. On inspection show the full name, kind, price, owner and occupants where relevant. A short label on a tile must never be the only way to identify it.

**Heroine illustrations.** Use the authorized [Experiment 2 sets](CHARACTER_ARTWORK_PIPELINE.md#production-scope) according to the [screen map](UI_MASTERPLAN.md#heroine-artwork-by-screen). Preserve identity, uniform color, gestures and props. Keep names, rewards and decisions live and readable.

**Character continuity.** Carry the same player outfit colors and signature detail from token to relevant player artwork. At small sizes simplify details and exaggerate silhouettes. In the planned revamp, use the same recognizable face in the portrait, standing status view and encounter art. Preserve the heroine’s live name and relationship cues at every size. Keep student depictions age-appropriate and grounded in school life.

## Give controls a consistent visual language

- Use the shared school palette. Keep controls compact and mostly borderless. Highlight the acting seat with a clear marker and written cue. Let supporting icons and text remain quiet. Distinguish warnings through wording and shape.
- A raised button should have a readable face, a lit upper edge and a darker lower edge. On press, compress the edge and move the face slightly. Show focus, hover where supported, pressed, pending and unavailable states distinctly. A pending action should acknowledge the tap immediately.
- Use expressive lettering sparingly for short titles. Keep costs, names, odds and explanations in a clear typeface with distinct digits. Keep text live, with stable alignment as numbers change. Use opaque backing over busy artwork. Target at least 4.5:1 contrast for ordinary text.
- Use Godot themes and resizable texture borders for repeated frames. Preserve corners and icon proportions when labels wrap. Keep touch areas comfortably separated, aiming for about 44 CSS pixels or more on phones. Check the actual browser scale. Tiny board spaces may need magnification or a larger inspection surface.

## Expected behavior by situation

| Situation | Finished experience |
| --- | --- |
| Entry and waiting | Token entry is private and clearly distinct from the shareable room code. Joining and creating are easy to distinguish. Show waiting status, room code and how to leave. Keep credentials out of captures and logs. |
| Setup | A player can compare available ability, house and class choices, see their selections and tell when the other player is still choosing. Describe only confirmed effects. Preserve access to legal pre-roll changes. |
| Roll and movement | A deliberate press gives immediate feedback. Reveal the confirmed die face, direct attention to movement and settle on the resulting space. Keep the next decision reachable even when motion is shortened. |
| Event or action card | Give the illustration and title a clear focal area. Explain the effect in readable text. Distinguish an automatic outcome from a choice requiring input. Keep relevant targets and costs beside their choices. |
| Location and fight | Keep the affected location and owner visible. Show the available payment, conquest or fight options as supplied. For a fight, present both powers, relevant multipliers, win chance and both financial outcomes before commitment. |
| Debt and surrender | Identify who owes reputation, the remaining amount and the actual claim available from each eligible location. Make the loss of ownership clear before selection. Preserve access to the decision even when the debtor is outside the normal turn order. |
| Heroine status | Use [named portraits and a standing figure](UI_MASTERPLAN.md#status-and-expression-variants) in the revamp. Show all four heart counts, partner, perks and the viewer’s next requirement. Keep detailed affinities in Inspect. Opening Inspect must preserve the pending decision. |
| Heroine encounters | Give each [activity](UI_MASTERPLAN.md#card-illustrations) room for the face, gesture and distinguishing prop. Separate invitation from confirmed result. Keep automatic awards automatic. |
| Inventory and romance | Show only the current seat’s supplied items and counts. Explain blocked actions. Avoid promising undefined buffs or item sources. Keep unassigned romantic cards generic and selected reviews private. Reveal relationship changes only after confirmation from the game. |
| Opponent acting | Clearly name the person making the decision. Keep inspection available without exposing private choices or suggesting the local player can act. |
| Connection or command error | Distinguish waiting for a player from waiting for the server. Preserve the last confirmed state, explain stale or failed actions plainly and provide the recovery supported by the client. Never silently resubmit. |
| Match end | Show the actual winner or shared victory, final totals and an accessible breakdown. Give a clear way to return to the lobby. Keep results legible after celebration effects end. |

### Example of the quality bar

When a player lands on an opponent's Bilik Gym and a fight is available, the camera leaves that tile visible. The owner's emblem on the tile matches the opponent's frame. The choice panel shows the payment alongside the fight preview. A player can see how Strength affects the matchup, what winning costs, what losing costs and whether ownership will change. The confirmed outcome updates the affected balances and ownership mark together. The player can explain the result with sound muted and history closed.

## Motion, input and live state

Use native Godot 2D and GDScript. Keep board motion separate from screen-space Controls so camera movement never shifts the player's buttons. Reuse existing presentation logic and keep visual updates local enough to retain focus, open details and camera position across refreshes.

- **Direct attention once.** A tap responds immediately. A confirmed roll gets the strongest movement, the piece takes focus next, then the destination and any decision. Let incidental highlights settle. Avoid stacking camera shake, screen flashes and large text over a choice.
- **Respect the server view.** Bind gameplay controls to the supplied actions and observed version. Keep calculations, eligibility, rewards and random outcomes in Go. Never derive actions from artwork, button text or the turn log. Guard against double taps and input passing through overlays.
- **Handle missing transitions honestly.** A roll and card effect can resolve together. Updates can skip versions. If the path is unclear, show the confirmed position and outcome directly. On reconnect or a newer decision, discard obsolete motion. An unchanged last die must not trigger another roll animation on an unrelated refresh.
- **Keep feedback accessible.** Provide a clear static result for any animated or audible cue. Respect reduced motion where available. Avoid rapid flashes, forced waiting for decorative loops and essential information available only on hover. Keep focus visible for desktop keyboard users.
- **Protect browser performance.** Use native tweens for simple changes and authored animation for coordinated reveals. Keep particles short-lived and shaders compatible with WebGL 2. Scale art to its displayed use. Reduce decorative work first if the exported game stutters, loses input or consumes excessive memory.

## Free tools and agent-authored assets

Prefer reproducible work a future agent can inspect and revise without a paid subscription. The existing Godot toolchain is sufficient for the runtime. The following are optional offline authoring choices, subject to the repository's approval rules.

| Asset | Suitable free approach | What an agent should inspect |
| --- | --- | --- |
| Frames, badges and icons | Editable SVG, optionally drawn in Inkscape | Check the imported texture at phone size. Inspect thin strokes, transparency, corners and pressed states. |
| Buildings and props | Blender with Python for consistent orthographic renders into 2D sprites | Compare camera angle, footprint, shadow softness, contact point and scale across the entire set. |
| In-scope character pieces and card art | Krita, or an approved local ComfyUI workflow with a suitable licensed model | Compare identities side by side. Check anatomy, uniforms, hands, stray lettering, edge halos and framing in the actual card. |
| Asset preparation | Approved ImageMagick or Pillow workflows | Check transparency, padding, sharpness and download size after Godot import and Web export. |

Keep editable sources or reproducible settings traceable to delivered assets. Record source, author, license and required attribution for fonts, audio and art. For generated work, retain relevant model and workflow details, verify usage rights and review every output visually. Keep labels, costs and changing state out of illustrations.

The owner's Mac is optional for heavier offline rendering or local image generation. No build, match or routine review should depend on a personal machine, a running generation service or a paid API. Identify the specific workload and resource limitation before requesting Mac access. This guide authorizes no installation or upload of private assets.

## How to judge a finished change

Review the affected states in the running Web export. Follow the checks in [README.md](README.md) and [AGENTS.md](AGENTS.md). A successful build establishes that the project runs. Use the following questions to judge the result.

1. **First glance.** With the log closed, can a new player point to their piece, the current actor, usable reputation and the next decision? Do the route and pieces stand out before scenery and controls at phone size?
2. **Small screen.** Check portrait Android Chrome and desktop Chrome at their actual display sizes. Try a narrow viewport, a wider window and a resize during a choice. Verify long location names, large balances, overlapping pieces, browser controls and the on-screen keyboard. Keep primary actions visible and reachable.
3. **Two seats.** Compare both views of the same turn. Confirm ownership, balances and results agree while private information stays private. Check waiting, rapid taps and a refresh during a decision. No duplicate command, stale overlay or false celebration should appear.
4. **Visual finish.** Inspect resting, pressed, busy and result states. Look for stretched frames, blurry icons, clipped faces, unreadable numerals, inconsistent shadows and generic assets. Verify that a still frame communicates the outcome with effects disabled.
5. **Evidence.** For future UI changes, provide representative captures from the actual game at phone and desktop sizes. Include a short recording when timing matters. Identify the devices or emulation used, checks performed and any states that could not be verified. Keep secrets out of evidence and distinguish simulated browser sizes from physical device tests.

A change meets this guide when the affected interaction is understandable, visually coherent and reliable with real game data. If a supported state fails those checks, name the failure and keep it visible in the handoff.
