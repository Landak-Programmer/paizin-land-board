# Combined setup reference

Reference only. Mira in seat 1, solo setup, 360 × 640. Reviewed the TestSoloEntry [ability](combined-before.png), [house](house-live.png) and [class](class-live.png) screens and the final review with High Roller, Panglima and Maju. The [target](combined-target.png) combines those choices. [Static SVG study](combined-target.svg) reuses the project's existing picker studies, campus, ball and seat mark. Rendered with headless Chrome at 360 × 640 and 1×. Local PNGs are ignored.

- Fit two rows of five abilities, four house flags and four class plaques in one view. Preserve the selected name and short effect without instructional paragraphs.
- Highlight one selection per group. Changing one updates its hint without resetting the others.
- Keep the lock warning, Confirm & Ready and room controls reachable without scrolling. Only One and Only requires choosing a focus before confirmation. Check draft restoration and final selections in the live sample.

Coordinator review — opened the 360 × 640 baseline and target before implementation. Mira's combined target retains the seat, selected effect and both room actions. All three selections and the final action can be checked in one frame. Proceed with this setup screen only.

Live review — compared [Mira's restored profile](combined-live.png) at 360 × 640 with the target. The 5 × 2, 4 × 1 and 4 × 1 grids, three selected marks, effects, lock warning and actions fit in one view. Corrected stale focus controls and the clipped short-window footer. [Desktop](combined-desktop.png) shows the required focus action. [Returning from focus](combined-focus.png) restores the other choices and enables confirmation. Verified in Chrome at 360 × 640, 540 × 760, 844 × 390 and 1280 × 800 using emulation, not physical hardware.

Godot 4.7.2 import, headless launch and Web export passed. TestExport and TestSoloEntry passed with the combined layout. High Roller, Panglima and Maju persisted through reload and confirmation. A separate temporary browser check confirmed One and Only with Alyaa and reached the first roll after restoring the draft. Go tests and vet passed.

Targeted follow-up — removed the lock text, rotated the three requested flags, kept Pendekar unchanged and used one class plaque style. Compared [one line](combined-short.png) with [two lines](combined-live.png). A temporary Chrome check switched through all ten choices. Header and house row stayed at y=31 and 315 at 360 × 640 and y=40 and 372 at 1280 × 800. TestExport and TestSoloEntry passed.

Focus follow-up — reviewed Mira's [previous focus screen](focus-before.png) against the verified [Student setup frame](combined-live.png) at 360 × 640. Reuse that header and footer with the existing four portrait buttons. Show Choose focus once, drop the repeated effect, and keep a way back to the draft.

Focus check — compared [phone](focus-live.png) at 360 × 640 and [desktop](focus-desktop.png) at 1280 × 800 in Chrome. Both show the shared setup header and room controls with the same 2 × 2 portraits. A temporary TestSoloEntry run verified Back before and after choosing Alyaa, then restored the draft and confirmed One and Only, Alyaa, Panglima and Maju through the first roll.
