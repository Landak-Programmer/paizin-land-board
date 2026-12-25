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

### Dice-only roll control

Seat 1, first roll. Compared [the prior button](roll-compact.png) with the exported [portrait](roll-circle-phone.png) and [landscape](roll-circle.png) views in Chrome. The dice remain centered while the mint glow fades up and down over 2.2 seconds. The button stays the same size and disappears after the throw. Verified the first roll after opening and closing the profile.

### Roll through conquest

Compared the [existing location card](location-card-arrived.png) with a live first roll to Dobi. In the first landscape sample the event waited for travel, but dismissal left the location hidden. Fixed the reveal and checked both Chrome layouts again. At 844 × 475 the [camera follows the player](travel-follow.png) and [returns to the overview](travel-return.png). At 360 × 640 the [event](travel-event.png) appears after arrival. Dismissing it reveals the location, followed by the [conquest controls](travel-offer.png). In landscape, buying Dobi for 50 rep [left 20 rep and enabled End turn](travel-conquered.png).

### Doubles during movement

Compared the [camera follow](travel-follow.png) with a live solo roll. At 360 × 640, Mira rolled [double four](doubles-first.png), moved eight spaces to Blok B, [rolled again](doubles-next.png) and moved eight more to [Blok Teknikal](doubles-final.png). Removed the overflowing label from the compact reroll. At 844 × 475, double two moved four spaces before [double three](doubles-again.png), then six more before [the third throw](doubles-third.png). The camera stayed close until the last move.

### Fixed dice and centered decisions

Reviewed the reported right-edge dice and side card against live Chrome turns. At 844 × 475 the dice stayed at the same point beside the track [before drawing](pinned-roll.png) and [with a playable card](pinned-roll-hand.png). At 360 × 640 the [dice sit below the right corner](pinned-roll-phone.png). Checked the [action card](centered-choice.png) and [Inspect notebook](centered-inspect.png) in both orientations. The menu also opened over the center. Tested [Skip and Conquer](location-skip.png) in separate Dobi visits. Both passed to the bots automatically when the only remaining command was end.

### Top controls and card focus

Compared the previous [roll layout](pinned-roll.png) with the requested top row. In live Chrome at [360 × 640](toolbar-phone.png) and [844 × 475](toolbar-roll.png), the player panels sit below Menu and Match settings. The dice stay by the lower-right corner. Opened both controls and closed them before rolling. Checked the full-screen dimming behind [an action choice](toolbar-action.png), [a global event](toolbar-global.png) and [the location card](toolbar-location.png). Conquering Dobi restored the field and play passed to the bots. A separate Godot layout check confirmed that all six raised cards clear the dice at three landscape widths.

### Shared tiles and centered actions

Compared the [previous field](toolbar-roll.png) with the supplied board references. Kept the rectangular route and used more of the field for tile faces. The first live sample exposed a conflict between manual zoom and the phone event line. Checked the revised [phone layout](track-phone.png), [landscape layout](track-dice.png) and [manual zoom](track-zoom.png) with all four players at Gate. A separate Godot check found all 200 pawn bounds inside their tiles across four sizes and one through four occupants. In Chrome, checked the [centered choice](track-choice.png) and [Dobi offer](track-offer.png) over the dimmed track. Conquering restored the board for [the bot roll](track-bot.png).

### Compact rewards and activity choices

Reviewed the two supplied Gotong-Royong screenshots against the [opening global](compact-reference.png) for seat one in 844 × 475 Chrome. The shared effect should appear once, a distinct Teacher's Pet bonus should stay visible and Dismiss should fit without scrolling.

The [first exported Gotong-Royong sample](global-sample.png) passed all three checks and Dismiss returned to the board. Then checked the [shared award](compact-gotong.png), [exam results](compact-exam.png), [action choices](compact-choice.png) and [four-player farewell](compact-farewell.png) in Chrome with simulated views. Calendar and History retain the full criteria and public breakdowns. The farewell shows the viewer's illustrations above all four totals. Checked [full-width hearts](compact-hearts.png) and the six Masa Lapang choices at [360 × 640](compact-activity-small.png) and [844 × 475](compact-activity.png). The heroine test now clicks the center of Dismiss so later captures advance past the first friendship award.

### Roll focus and tile labels

Reviewed the seat one [income overlap](roll-before.png) and [target](roll-target.png) at 844 × 475. The turn and round stay bright over a dim field, the dice grow to 50 screen pixels, and income clears the next event.

The [first Chrome sample](roll-sample.png) cleared the overlap and kept the highlighted controls bright. Checked the labeled board through a [live roll](named-dice.png), [manual zoom](named-zoom.png) and [bot turn](named-bot.png). Simulated views covered [income](named-income.png), [two-line income](named-desktop.png) and [portrait](named-phone.png). At 360 × 640 long names are compact, especially [Dataran Perhimpunan with four players](named-crowd-bottom.png). A Godot check across four sizes and one to four occupants kept all 440 pawn bounds inside the area reserved for art.

### Card timing and movement

Compared the [movement hand](hand-timing-before.png) with the [target](hand-timing-target.png) at 844 × 475 for seat one. Check for separate dice and Move above the hand, timing on each card and one working Play control.

Reviewed the [first Chrome sample](hand-timing-sample.png) before expanding. Move cleared the hand in landscape and the portrait preview kept Move below it. Checked the [movement hand](hand-timing-move.png), [reroll](hand-timing-reroll.png), [Inventory](inventory-play.png) and [ownership list](locations.png) with simulated match views in the Web export. Both Kasut Sukan controls submitted the same movement command to the test endpoint. Second Chance submitted the reroll command. The [solo profile](profile-stats.png) at 360 × 640 ends with the two attributes.

### Inspect redesign preview

Seat one, Meet Alyaa, one heart, Strength 10 of 15, 844 × 475. Compared the [current card](inspect-card-before.png) and [notebook](inspect-inspect-before.png) from a simulated Web match with the [card target](inspect-meet-target.png) and [profile target](inspect-book-target.png). Both choices fit on the card, the next requirement is visible, and all four heart rows fit without scrolling. Static references only. The proposed Back action should preserve the unresolved encounter.

Compared the [first exported sample](inspect-meet-sample.png) with the target at 844 × 475. One illustration, both rewards and the next heart fit without scrolling or a tab row. The Cabaran Alyaa follow-up also reproduced the duplicate reward overlapping the scheduled event at round 11.

Reviewed the Web export with simulated seat-one views. The [challenge](encounter-challenge.png) and [profile](encounter-profile.png) show one illustration and fit at 844 × 475. The [bonus view](encounter-bonus.png) swaps into the same space. Both reward paths returned from Profile before submitting their individual choice to a test endpoint. The [round 11 result](encounter-result.png) keeps the next event clear. Also checked the [portrait challenge](encounter-phone.png) and [portrait profile](encounter-profile-phone.png) at 360 × 640.

### Global announcement sizing

Compared seat one at 844 × 475 on Global 11 in the [current view](global-asrama-before.png) and [target](global-asrama-target.png). The target shows Surat Doktor once, places Dismiss immediately below the summary and centers the panel over the dim board.

The [first live sample](global-asrama-sample.png) matches the single reward and centered, compact layout in Chrome. The four receipts are gone and Dismiss sits beneath the summary.

Checked all 61 shipped event descriptions with sample outcomes in headless Godot. Reviewed the exported game in Chrome with simulated seat-one results. At 844 × 475, [Pemeriksaan Asrama](global-event-11.png) shows one reward, [Gotong-Royong Perdana](global-event-3.png) retains just the extra bonus, and [exam results](global-event-10.png) keep individual outcomes. At 360 × 640, [Kem Motivasi](global-event-12.png) fits its wrapped summary and [Kem Sukan](global-event-17.png) identifies the winning house once. Dismiss follows the content in each view.
