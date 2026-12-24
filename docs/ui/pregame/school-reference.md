# House and Class selection references

Reference only. Mira, seat 1, solo setup, 360 × 640. The baseline captures from TestSoloEntry show stacked cards and cut off the later options. The live ability picker provides the selected color and shared framing. The static SVG studies reuse the project field and seat artwork, existing house flags and class signs from main.gd, and current catalog labels. Rendered in headless Chrome at 1×. PNGs are local review evidence.

| Step | Baseline | Target | Source |
|---|---|---|---|
| House after High Roller | [House](house-before.png) | [Pahlawan](house-target.png) | [SVG](house-target.svg) |
| Class after Pahlawan | [Class](class-before.png) | [Budi](class-target.png) | [SVG](class-target.svg) |

- All four named choices fit in two rows of two. Use flags alone for house marks and nameplates alone for classes.
- One teal selection controls a single encounter hint. No competition or switching tips, repeated selection summary or separate Choose button.
- Keep Back and Next together and room controls visible. Back should retain the selection. Check the House sample before expanding to Class.

Coordinator review — opened both baselines and targets for Mira at 360 × 640. Both targets remove the cut-off choices and repeated instructions. House retains flags and Class retains lettered plaques. Proceed with House only for the first live comparison.

House checkpoint — compared Mira's [live House](house-live.png) with the target at 360 × 640. Fixed pale Back text, checked the corrected capture and confirmed Pahlawan on the following screen. The four flags, single hint and navigation fit. TestSoloEntry passed. Proceed to Class.

Integrated review — [House](house-live.png) and [Class](class-live.png) at 360 × 640 and desktop [House](house-desktop.png) and [Class](class-desktop.png) fit without scrolling. Rendered the class names at their final font size to avoid soft lettering. Chrome also exercised 540 × 760 and 844 × 390 using a temporary resize check. These are emulated sizes, not a physical phone test. TestExport and TestSoloEntry passed on the Godot 4.7.2 Web export. The hints changed to Alyaa and Honey for Panglima and Maju. Back and reload retained those choices and the server confirmed them before the first roll.
