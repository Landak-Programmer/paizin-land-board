# Character artwork pipeline

> The editable Experiment 2 files referenced below are external to Git. Follow the [archive workflow](docs/artwork/README.md) to restore the relevant character before editing.

**Experiment 2 · `ui-work-exp-2` · Fresh start**

All four heroines started Experiment 2 with **zero approved references, drawings, frames or poses**. A C number identifies a brief. It carries no artwork, file path or approval from another experiment. Start each heroine independently with a new owner-supplied reference and identity study.

## Production scope

The [artwork map](UI_MASTERPLAN.md#heroine-artwork-by-screen) defines the game UI, including every encounter, status view and relationship outcome. Use it to brief each image before designing the new card layout. Current game captures show the decisions and data the illustration must leave readable.

| Heroine | Design sheets | Portrait and faces | Standing | Meet, item, friendship, date, confession | Ordinary, Special | Optional chibi | Approval in this experiment |
|---|---|---|---|---|---|---|---|
| Honey | C031, C032 | C033, C034 | C105 | C036–C040 | C106, C107 | C035 | C031 and C032 v03 and the C038 stationary skirt approved. [All 17 v03 frames](docs/artwork/experiment-2/honey/production-v03/README.md) authorized for integration by the owner. |
| Yaz | C001, C002 | C003, C004 | C096 | C006–C010 | C097, C098 | C005 | [C001 v03, C002 v02 and all 17 production frames v02](docs/artwork/experiment-2/yaz/production-v02/README.md) approved with the [C096 palette](docs/artwork/experiment-2/yaz/palette-trial-v01/README.md) and [C098 v03 pose](docs/artwork/experiment-2/yaz/shortcut-v03/README.md). |
| Alyaa | C011, C012 | C013, C014 | C099 | C016–C020 | C100, C101 | C015 | [C011 and C012 v03 and all 17 production frames v02](docs/artwork/experiment-2/alyaa/production-v02/README.md) approved with the [C099 palette](#alyaas-approved-uniform-palette). |
| Roze | C021, C022 | C023, C024 | C102 | C026–C030 | C103, C104 | C025 | [C021 and C022 v03 and all 17 production frames v02](docs/artwork/experiment-2/roze/production-v02/README.md) approved with the [C102 palette](docs/artwork/experiment-2/roze/production-v02/proofs/Approved.png). |

**Per heroine** plan two design sheets, ten required UI briefs and one optional chibi. One UI brief is a set of five expressions. The neutral face belongs to the standing master. Reuse crops and layer variations where compatible. Count each requested export separately when preparing a delivery.

1. **Establish identity.** Record the new reference, personality, proportions, uniform, hairstyle and palette. Compare the identity study and front, side and rear turnaround with that reference. Seek owner approval for this experiment before expanding the design.
2. **Establish the reusable base.** Create the portrait and neutral standing figure. Test a square crop beside all four names and a standing crop beside the relationship data. Align the five [expression variants](UI_MASTERPLAN.md#status-and-expression-variants) to the standing face. Save each separately.
3. **Cover gameplay.** Use the [card briefs](UI_MASTERPLAN.md#card-illustrations) to stage Meet, Ordinary, Item and Special. Add friendship, date and confession. Check the gesture, gaze and prop at card size. For the first local edit, replace a hand on the new greeting, restore it, reopen the master and repeat with a second compatible hand.
4. **Validate reuse.** Review partner selection, status, friendship, romance completion, perk notices and Farewell at phone size. Save crop bounds and layer selections for each use. Keep the chibi optional when the portrait identifies the heroine clearly.

**“One shot” covers every requested ID and frame.** A full required batch includes both ID ranges for the heroine and all expression variants. Deliver individual files. Apply the same editing and verification process throughout. Record omissions, pending approvals and method changes explicitly.

The owner authorized the [UI integration](UI_MASTERPLAN.md#heroine-artwork-by-screen) of all 68 transparent exports from Yaz, Alyaa and Roze production-v02 and Honey production-v03 at revision `9146faa`. This supersedes offline-only status in the archived production records for these exports. Preserve their original checksums. Only runtime derivatives belong in the game. Keep masters, references, trials and proofs outside the export. Record live verification separately from authorization.

### Runtime delivery

Use the 17 PNGs in each authorized production folder’s `exports/` directory. Preserve the C number and suffix in `frontend/heroines/`. The runtime WebP files were made with Godot 4.7.2 using `Image.resize` with Lanczos filtering, original aspect ratio and a height of 256 pixels for square portraits or 576 pixels for figures. Save with `Image.save_webp(path, true, 0.94)`, enable mipmaps and use linear mipmap filtering for small controls. The registry loads individual textures by heroine ID and pose. The expression inset uses the centered top square with side length 43% of the standing frame width.

The [integration review](https://github.com/Landak-Programmer/paizin-land-board/blob/8c28848683c40c75a3e7fc081a323e6b02da0b9e/docs/ui/37-heroines/handoff.md) covers the exported game. Keep the source sets and historical approval notes intact.

## Honey’s approved tunic palette

The [approved design sheets](docs/artwork/experiment-2/honey/design-v03/README.md) and [production review set](docs/artwork/experiment-2/honey/production-v03/README.md) include editable PSDs in their respective `masters/` folders. For an expression in C034, use the C105 master. Consult the [production overview](docs/artwork/experiment-2/honey/production-v03/proofs/Honey-v03.png) to identify the frame before editing.

Use **cool white `#F3F6FE`** as the main fabric swatch for Honey. C031 and C032 v03 are the approved visual references. They keep the looser v02 drape. Match the same fabric across C033–C040 and C105–C107, including expressions and the chibi.

| Fabric tone | sRGB hex | RGB |
|---|---|---|
| Highlight | `#F9FBFF` | 249, 251, 255 |
| Main white | `#F3F6FE` | 243, 246, 254 |
| Soft fold | `#E6ECFA` | 230, 236, 250 |
| Shadow | `#D3DBEF` | 211, 219, 239 |
| Deep fold | `#C2CBE3` | 194, 203, 227 |

These swatches sample the approved color curve. Preserve the shading between tones, the fine outlines and the pearl fastening. Mask the tunic and sleeves separately from skin, hair, props, blue skirt and socks. Apply the correction once to the original fabric. Reuse the corrected layers for later expressions.

## Honey’s approved skirt

Use the [approved C038 skirt](docs/artwork/experiment-2/honey/production-v03/proofs/C038-approved.png) for stationary poses, including the chibi. Keep a smooth blue panel, a narrow pleat on Honey’s right, a soft shadow below the tunic and a nearly level hem. Let the fabric follow her stance. The [C031 and C032 v04 working views](docs/artwork/experiment-2/honey/production-v03/proofs/References.png) show how the pleat reads from the front, side and rear. Preserve the motion in C039 and C106.

## Alyaa’s approved uniform palette

Use [C099 neutral](docs/artwork/experiment-2/alyaa/production-v02/exports/C099-neutral.png) as Alyaa’s colour reference. The [comparison with Honey and Roze](docs/artwork/experiment-2/alyaa/production-v02/proofs/Approved.png) shows the cool white tunic and royal blue skirt. The skirt midtone measures `#075FD5`. Keep the original folds and shading in the [v03 reference views](docs/artwork/experiment-2/alyaa/production-v02/proofs/References.png) and [v02 production set](docs/artwork/experiment-2/alyaa/production-v02/proofs/Alyaa-v02.png), including the stride in C019 and C101. All six C014 expressions share C099’s fabric layers. The [frame index](docs/artwork/experiment-2/alyaa/production-v02/records/exports.csv) lists the updated and previous layer selections.

## Roze’s approved uniform palette

Use [C102 neutral](docs/artwork/experiment-2/roze/production-v02/exports/C102-neutral.png) as Roze’s colour reference. The [v03 reference views](docs/artwork/experiment-2/roze/production-v02/proofs/References.png) and [v02 production set](docs/artwork/experiment-2/roze/production-v02/proofs/Roze-v02.png) retain her approved silhouette and poses. The tunic follows the cool white curve above. Preserve the lighting and folds. The sampled skirt midtone is `#075FD5`. Keep the moving folds on C029. For expression changes use the C102 master and its shared fabric layers. The [frame index](docs/artwork/experiment-2/roze/production-v02/records/exports.csv) lists the corrected and previous layer selections.

## Yaz’s approved uniform palette

Use [C096 neutral](docs/artwork/experiment-2/yaz/production-v02/exports/C096-neutral.png) as Yaz’s colour reference. It matches the approved trial exactly. Follow Honey’s cool white curve and Roze’s #075FD5 skirt midtone. The C001 identity retains its existing C038 skirt. Keep Yaz’s own folds and shading, including the C009 stride. Use [the layer index](docs/artwork/experiment-2/yaz/production-v02/records/exports.csv) for the six expressions on C096, the two C010 note states and the C098 v03 pose. Inspect [the updated design views](docs/artwork/experiment-2/yaz/production-v02/proofs/References.png) and [production lineup](docs/artwork/experiment-2/yaz/production-v02/proofs/Yaz-v02.png) together.

## Lessons from experiment 1

The historical drawings and decisions belong to `ui-work-exp-1`. Only the following methods and lessons carry forward.

| Trial | Finding | Practice for this experiment |
|---|---|---|
| Reference studies | Proportions, neckline and clothing drape drifted between takes. A convincing outline could conceal incorrect anatomy. | Check the same landmarks and underlying structure across views. Keep fabric loose where the reference shows it. |
| SVG and scripted drawing | Rebuilding a painted face from shapes lost shading, hair detail and expression. | Use generative AI for a strong new composition. Save the exact chosen image and use layers for corrections. |
| ComfyUI and seeded replay | A pinned portrait workflow replayed locally. Changing the denoise level changed the face and introduced details. A matching export could still contain an awkward pose. | Record inputs, masks, model and settings. Evaluate appearance, repeatability and ease of editing independently. |
| Batch generation | Repeating the finishing steps could not recreate fresh source drawings. | Save every selected source and patch. Batch size never changes the workflow. |
| 3D guides and rigging | Static Blender meshes and a projected face did not preserve the illustrated finish. Live2D and a fully rigged model were discussed but remained untested. | Use a guide when useful for perspective. Test compatible part swaps before investing in a rig. |
| Local corrections | A brow needed a tiny adjustment. An awkward hand required checking the elbow, sleeve and shoulder. Sleeve overlap changed the apparent body width. | Check the smallest affected region and the whole silhouette. Count fingers, inspect gaps for debris and preserve the existing line weight. |

**Never regenerate a whole illustration to fix a local defect.** Generation can vary. Repeatability begins with saved pixels, masks and layer settings. Prove that a second export works without running an image model.

## Experiment 2 workflow

### 1. Choose and freeze the base

1. Record the character, asset ID, required frames, pose, viewing angle, outfit, framing and intended display size. Confirm character-left and viewer-left when describing a correction.
2. Use the approved character sheets to generate candidates for a **new composition**. Compare them with the sheets at equal height and inspect the face, gesture, silhouette, clothing and small-size readability. Pick the strongest candidate with the owner. For a local correction, skip generation and use the saved take.
3. Archive the exact selected image, including its original alpha and dimensions. Keep a lossless copy before any cleanup or conversion. Record the source references, version, rights, generator, prompt and settings where available, file hash and approval state. Keep rejected takes separate. An earlier visual guide does not automatically become an approved base.

Record any fresh model output, even a tiny hand replacement, as a new source before claiming a repeatable export.

### 2. Build a layered master

Use a layered **PSD** or a native **Krita KRA** file. Keep the original locked and retain one authoritative master. If exchanging PSD and KRA, reopen the converted copy and check masks, blending, transparency and alignment. A flattened export cannot replace the master.

Separate the parts likely to change. Before the first correction, compare the assembled layers with the chosen source and resolve any accidental changes. A generated image starts flat. Cutting out a hand leaves missing fabric behind it. Reconstruct covered pixels on a separate layer before moving the hand. Keep the old and new parts independently selectable.

| Example greeting layers, front to back | What it controls |
| --- | --- |
| `Hair front / accessories`, `Face / brows / eyes / mouth` | Preserve identity and swap expressions without moving the head. |
| `Right arm / cuff front / hand variants / forearm / cuff back` | Toggle the original and replacement hand. Preserve the cuff overlap and wrist anchor. |
| `Repair / revealed cloth / contact shadow` | Fill only newly exposed areas and adjust the shadow independently. |
| `Uniform / folds`, `Left sleeve`, `Left hand`, `Skirt / pleats`, `Shoes` | Adjust drape and silhouette without repainting the character. |
| `Base with masks`, `Original locked` | Hide the old part under the repair. Keep the untouched original available for comparison and rollback. |

Adapt stacking order to the pose. Group props with the fingers that pass in front of and behind them. Reuse a part only when perspective, lighting, scale and line weight fit. A chibi or a major turn may need its own base.

### 3. Edit only the affected area

For a pose or anatomy issue, [trace the movement and choose the correction scope](CHARACTER_POSE_AND_ANATOMY.md) before drawing the mask. The guide covers the Yaz C098 pose study, hand correction and replay.

1. Export the current master as the baseline. Define and save a full-canvas **allowed-change mask before editing**. Include the old and new silhouettes, exposed background, intended shadows, anti-aliasing and any feathered boundary. Lock everything else.
2. Prefer transforming an existing layer, editing its mask or painting a small correction. For a replacement that needs GenAI, supply a context crop and generate only the part. Treat surrounding pixels as read-only context. Save the chosen patch and its mask. Never paste the entire returned crop over the illustration.
3. Hide the obsolete pixels with a mask. Restore visible cloth or transparency behind them. Align the replacement at the wrist, match lighting and line weight, then restore the front cuff and contact shadow. Save placement, transforms, blend modes and layer visibility in the master.
4. Check for duplicate outlines, floating marks, old fingertips, halos, opaque specks and filled gaps. Inspect on light, dark and checkerboard backgrounds. Remove debris on the responsible layer. Preserve intentional hair strands and soft edges.
5. If the arm itself is wrong, stop the hand-only edit. Define a new shoulder-to-fingertips scope and baseline before revising that group. Never enlarge a mask after the comparison just to hide a failed check.

### 4. Prove the edit and hand it off

Use the same canvas, color profile, bit depth, alpha convention and export settings. Save the editor version and any required resources. A new AI candidate can vary. **Recompositing the saved candidate must work without another generation.**

| Check | Pass condition |
| --- | --- |
| Scope | Compare decoded RGBA at every pixel against the baseline. Count a pixel as changed if any channel differs. Require **zero changed pixels outside the saved mask**. Check that the intended change actually occurred inside it. |
| Cleanup | Inspect the changed area and a difference image at full size. Review the whole pose at equal height and at 128 px and 64 px. A clean outside-mask check cannot detect debris inside the mask. |
| Reversibility | Switch off the correction group and restore the original state. The resulting export must match the baseline, including alpha. |
| Repeatability | Close and reopen the master. Reapply the saved layer state and export again. Dimensions and SHA-256 of decoded RGBA must match the first edited export. PNG metadata may differ. |
| Reuse | Swap a second compatible part without rebuilding the surrounding image. Record time, manual cleanup and anything that still required a redraw. |
| Visual approval | Show the full pose, before/after detail and any remaining limitations. Record owner approval separately from technical checks. |

For each ID, deliver the versioned master, exact source and patch files, masks, separate transparent PNGs, comparison images and a short record of settings, hashes, checks and decisions. Keep the previous version recoverable. A contact sheet is for review only.
