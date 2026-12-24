# Player corners, reference only

Seat 1, Mira, first roll at Gate, 360 × 640. TestSoloEntry supplied the [introduction](intro.png), [roll tip](tip.png) and [board](board.png) from the same local Web session. The user reference supplies the corner placement. All visible assets are from Paizin Land. The [design study](target.svg) uses the current house flags, seat marks and field with the live board and action controls for context. Render the SVG locally in Chrome at 360 × 640 with local file access to reproduce [the preview](target.png). PNGs are ignored local evidence. Never ship the capture or reference as a runtime asset.

- Preserve the complete board and keep Roll and Menu clear. Show the opening roll directly, removing the First day of school introduction and its setting. The preview also omits the separate opening roll tip. Leave later tips alone.
- Seat 1 is bottom left, then seats 2–4 clockwise. Use the real local marker, active seat emphasis, class name, house flag and ability from the seat view. The header shows whose turn it is. The local balance remains by the action.
- Each corner opens only that player's public information, including the full house name, using existing public details. Preserve pending decisions and private data boundaries. Check long names, changes of turn, smaller heights and wider layouts in the live sample.

No runtime edits or live implementation checks in this assignment.

Coordinator review — compared the 360 × 640 live board and target for Mira at Gate. The target separates the turn from the four player cards and preserves all tiles, balance and controls. Proceed with the live first-roll sample and player details.

Live sample and integrated review — compared the [360 × 640 opening](board-360.png) to the target. No introduction, opening roll hint or introduction setting remains. The active frame and four seat marks are visible, with class, house flag and ability in every corner. Corrected the initial oversized detail window and checked the compact [player view](player.png). [Desktop](board-1280.png), [portrait](board-390.png), [short window](board-540.png) and [landscape](board-844.png) use the same four corners. Short screens reduce board size to leave room for actions. Headless Chrome emulation only.

Go tests and vet, pinned Godot import, headless launch, Web export, TestExport and TestSoloEntry passed. Additional temporary browser checks compared [seat 2](viewer.png), a [long name](profile.png) and the [handoff](handoff.png). The [location decision](choice.png) survived [inspection](seat3.png) and [return](return.png). After removing the remaining tutorial tips, verified in Chrome at 360 × 640 that the [first location decision](first-decision.png) was accessible without dismissing a tip.

Roll button follow-up at 360 × 640 in Chrome. After the turn changed, [seat 2](roll-active.png) saw Roll with a mint glow and [seat 1](roll-waiting.png) had no roll button. Verified the solo roll and two-client handoff.

[Compact Roll](roll-compact.png) at 360 × 640. The centered pair retains the 44 px Roll height and glow. TestSoloEntry confirmed the first roll.

[Dice after rolling](dice.png) at 360 × 640 in Chrome. The centered result shows the two dice without a written sum. The location decision remains available.

Card flow follow-up at 360 × 640 in Chrome. Compared the old Your choices stop with [automatic card opening](card-draw.png). The Honey selection [survived reopening](card-reopened.png) and confirmation led to [Bilik Band](card-after.png) without overlapping the result. Perhimpunan Pertama led to [Dobi](global-after.png) on dismissal. Used temporary seeded solo fixtures. Go tests, vet, Godot import, launch, Web export and browser checks passed.

Bot playback review at 360 × 640 in headless Chrome. Compared with the earlier live player roll and handoff. The seeded solo run showed [Bot 1 rolling](turn-bot00.png), [movement](turn-bot02.png), [global event](turn-bot07.png), [Bot 2](turn-bot14.png), [Bot 3](turn-bot20.png) and [Mira's next turn](turn-after.png). The next human roll reached the location decision. The live stream sent consecutive versions 15–23 with no playable actions and returned control at 24. The server lifecycle test verifies the reconnect view. Go tests, vet, lifecycle race check, Godot import, launch, Web export and Chrome checks passed.
