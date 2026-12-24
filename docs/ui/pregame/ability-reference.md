# Ability picker reference

Reference only, 360 × 640, Ada in seat 1 during setup. [Chrome baseline](ability-before.png) from TestExport and [target](ability-target.png) rendered from [the static SVG](ability-target.svg) in headless Chrome at 1×. The PNGs are local review evidence. The design uses the project's field, seat and ball artwork and redraws the existing Godot ability symbols for this study.

The baseline shows only two full choices and part of a third. The target keeps the campus, setup header, progress and room controls. Check the following in the exported sample.

- All ten abilities fit in five columns and two rows, with no scrolling at this size.
- Only the active icon is filled teal. Its name and effect appear once below it. High Roller is the example selection.
- Selecting an icon changes the choice immediately. Next advances with that choice. No additional ability confirmation. Check the longest effect and returning to the picker as well.

Coordinator review before implementation — opened both 360 × 640 images for Ada in seat 1. The target shows all ten marks, High Roller as the only selection and Next above room controls. Proceed with this ability screen only.

Live check — compared [High Roller](ability-live.png) to the target at 360 × 640 in Chrome. The two rows, single active icon, effect and Next fit together. The first shorter layout clipped the footer. After reducing header space, [One and Only](ability-long.png) fits at 360 × 640, 540 × 760, 844 × 390 and [1280 × 800](ability-desktop.png). The compact view keeps the seat and hides the brand heading. These are simulated viewports, with small controls in landscape at 844 × 390.

TestExport and TestSoloEntry passed on the Godot 4.7.2 Web export. Confirmed High Roller through setup reload and first roll. A temporary browser check followed One and Only to Focus, returned, switched to High Roller and returned from House. Both Back actions restored the chosen ability. No physical phone test.
