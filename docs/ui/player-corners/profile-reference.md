# Player profile design review

Scope is the player corner popup only. At 360 × 640, Mira opens seat 2 (Bot 1) from the board. Compare the [live first-roll baseline](player.png) with the [design](profile-target.svg) and its [render](profile-target.png). The reference uses the board-360.png capture with illustrative reputation amounts to show all three segments. The real opening balance is 50 usable, 0 claimable and 0 non-usable.

- The student piece, seat, flag, class and ability are together in the header.
- A single reputation bar shows the share of the total for each labelled amount. Read totals from the game view. With zero total leave the track empty.
- Strength and Intelligence sit side by side above the action card count. Close stays visible. Preserve conditional effects and progress when present.

Reviewed the phone render against the existing popup. All three groups and Close fit in the opening view. Reference only, no runtime changes or stage advancement.

## Live review

Rechecked the target with the requested strength icon change. Compared [seat 2](profile-live.png) at 360 × 640 to the target. The avatar and ability stay together, the bar shows the opening 50 usable, and the dumbbell and notebook sit side by side. Removed decimal suffixes seen in the initial sample. Checked the [local profile](profile-self.png), [seat 3 with a preferred heroine](profile-landscape.png) and [return to the same turn](profile-return.png) in headless Chrome. The surrounding board stays at normal brightness. A temporary Godot check covered mixed amounts, zero total and zero usable. Go tests, vet, Godot import, launch, single-threaded Web export, TestExport and TestSoloEntry passed.
