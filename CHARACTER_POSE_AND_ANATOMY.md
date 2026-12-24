# Correcting character poses and anatomy

> Artwork evidence and master paths below are available via the [archive workflow](docs/artwork/README.md), not in the default checkout.

**Paizin Land · Character Artwork Experiment 2**

Use this guide with the [character artwork pipeline](CHARACTER_ARTWORK_PIPELINE.md) when a pose feels wrong or a gesture is hard to read. It applies to individual illustrations and one-shot batches. Keep all studies and proofs outside the game.

**Trace the movement to its source before choosing what to repaint.** A fingertip can look wrong because of the finger curl, the rotation of the forearm, the choice of pointing arm or the direction of the feet. Inspect the whole figure first. Change the smallest area that can solve the actual problem.

## 1. Define the action and preserve the current version

Read the [screen brief](UI_MASTERPLAN.md#heroine-artwork-by-screen). Write one sentence describing what the player should understand. Name the character’s anatomical left or right separately from the direction on screen. Include the camera angle, gaze, contact points, active hand and free hand.

> **Yaz · C098 · H004 Jalan Rahsia.** Yaz looks back at the player and points out an optional shortcut toward screen right. The player has yet to choose whether to take it.

Save the current master, layer state, full-size transparent export and intended crop. Mark the features that must stay fixed using this experiment’s approved identity and turnaround. Preserve the original source, its alpha and its approval history. Work in a separate revision.

## 2. Find the first inconsistent joint

Read the silhouette at thumbnail size, then trace the implied skeleton on a temporary overlay at full size. Draw through hair and loose clothing. Mark uncertain joints for a reference check.

| Follow the movement | What to check |
|---|---|
| Ground → feet → knees → hips | Identify the supporting foot, weight shift and direction of travel. Check sole contact and where the knees would sit under the skirt. For a stride, identify which foot is in the air. |
| Pelvis → rib cage → shoulders | Mark the hip and shoulder lines. Check how the body shares the turn and which shoulder is nearer the camera. Look for a front-facing chest attached to a back-facing waist. |
| Shoulders → neck → head → eyes | Locate the neck between the shoulders. See how much of the glance the eyes can carry. Check the visible ear, jaw, hairline and collar against the head angle. |
| Shoulder → elbow → wrist → palm | Trace both arms through their sleeves. Locate the elbow bend and the forearm rotation that presents the palm or back of the hand. Check foreshortening from a second angle. |
| Palm → thumb → fingertips | Account for all five digits on each hand, including hidden ones. Check which side the thumb attaches to, how knuckles overlap and where each fingertip ends. A hidden thumb can be correct. |
| Fabric and props | Check the wrist inside the cuff, gravity on the sleeve, tension at the elbow, and the order of fingers in front of and behind a prop. Look for gaps, intersections and unsupported weight. |

Try covering the hand. If the arm still seems to emerge from the wrong shoulder, start there. If the action works at full size but disappears in the card crop, test a different crop before changing the drawing.

### Select the correction scope

| Finding | Next action |
|---|---|
| The gesture, wrist and palm work. One finger or outline breaks the silhouette. | Keep the existing take. Mask just the faulty detail and its edge. |
| The hand can only fit by bending the wrist awkwardly. | Stop the hand edit. Study the forearm, elbow and shoulder together. Save a fresh baseline and define the affected arm, cuff, overlaps and shadows before editing. |
| The stance, camera or leading side must change together to convey the action. | Show the pose study and explain which constraints conflict. With owner agreement on a new composition, preserve the previous take and start a separate version from the approved sheets. |

**Never regenerate an entire illustration to correct a localized defect.** If a patch fails, return to the diagnosis before widening the scope.

## 3. Study a difficult pose before drawing it

Use a matched physical reference or pose a jointed mannequin. For C098 we posed the [Three.js Xbot mannequin](https://threejs.org/examples/models/gltf/Xbot.glb) in Blender. The mannequin establishes joint positions, perspective and overlap. The approved character sheets establish proportions, costume and finish.

1. Set the intended camera and leave room for the entire gesture. For C098 an orthographic view from slightly above made the arm silhouette easy to compare.
2. Plant the feet. Turn the pelvis, rib cage and shoulders in sequence. Add the head turn last. Check the line of sight back to the player.
3. Position the leading shoulder, elbow and wrist. Rotate the forearm to show the intended hand surface. Pose the thumb and each finger separately, then give the free hand a specific resting position.
4. Save the full figure and a close-up from the same camera direction. Orbit the camera around the **unchanged hand** to inspect the reverse. Check the free hand from two angles too. A horizontal flip cannot reveal a hidden thumb.
5. Compare the two sides of the hand. If a finger passes through the palm or the sleeve hides an impossible bend, fix the study first. Save the useful angles and record the rig, camera and pose settings for reuse.

![C098 Blender study showing the full stance, the pointing hand from both sides and the resting hand from two angles](docs/artwork/experiment-2/yaz/shortcut-v03/sources/references/Yaz-C098-pose-study.png)

For other gestures, change what you test. In Alyaa’s C017 basketball handoff, place the ball first and verify that both palms support the same sphere. In Roze’s C103 study scene, check that one hand supports the book and the pointing fingertip lands on the page. In Honey’s C106 jog, check the planted foot and opposing arm swing before adjusting her hands.

## 4. Apply the study to the illustration

### What changed for Yaz

[Compare v01 and v02 side by side](docs/artwork/experiment-2/yaz/shortcut-v02/proofs/Compare.png). In v01 the feet faced the player while the upper body twisted away. The v02 torso patch brought the shoulders forward but preserved the pointing hand and shoes. The turn lost its purpose. The patch passed its pixel checks and still failed visual review.

For v03 the owner agreed to try a new composition. We used the full-body study, approved C001 v02 identity, approved C002 v01 turnaround and hand study as distinct references in the [generation prompt](docs/artwork/experiment-2/yaz/shortcut-v03/records/prompt.txt).

- Yaz’s feet and hips turn toward screen right. She looks back over her near **right** shoulder. The flower remains above her anatomical **left** ear, mostly hidden.
- Her right elbow sits below the wrist. The forearm rises out of the sleeve toward the shortcut. The index points into clear space, the other fingers curl inward and the thumb rests on the far side.
- Her left hand hangs beside her thigh with a gentle curl. It stays clear of the skirt silhouette.

Compare the [study and illustration](docs/artwork/experiment-2/yaz/shortcut-v03/proofs/Pose.png) at the same height, then check the [approved design lineup](docs/artwork/experiment-2/yaz/shortcut-v03/proofs/Lineup.png). Preserve the face, build, clothing construction and asymmetric details through the turn.

### Correct a remaining local defect

![The protruding little finger on the left and the closer curl on the right](docs/artwork/experiment-2/yaz/shortcut-v03/proofs/Curl.png)

The little finger on the pointing hand still protruded below the folded fingers. The shoulder, wrist and pointing direction already worked.

1. Lock the exact source in the PSD or KRA. Confirm the assembled layers reproduce the baseline. Save a full-canvas allowed-change mask **before** touching pixels. Include the old and intended contours, soft edges and any revealed surface.
2. Keep the original part selectable. On a separate layer, transform, mask or repaint the affected pixels. For Yaz we resampled the existing knuckle contour locally. If a replacement needs AI, generate only that part from a context crop. Archive the donor and composite only the selected patch.
3. Restore any newly visible cloth, transparency, cuff overlap and contact shadow on separate layers. Check between fingers and along the old silhouette for stray marks. Save the layer settings, placement, masks and patch.
4. Compare each edit with its own input. Yaz’s alpha cleanup was a separate operation. The finger correction changed **577 pixels**, all within the saved mask. The index, wrist and other hand stayed identical.

## 5. Verify and record the result

- **Visual check.** Inspect the [full pose and both hands](docs/artwork/experiment-2/yaz/shortcut-v03/proofs/Review.png), the [finger difference image](docs/artwork/experiment-2/yaz/shortcut-v03/proofs/knuckles-difference.png) and [edges](docs/artwork/experiment-2/yaz/shortcut-v03/proofs/Edges.png) on light, dark and checkerboard backgrounds. Check the silhouette at 128 and 64 px. At [360 px](docs/artwork/experiment-2/yaz/shortcut-v03/proofs/360.png) and [540 px](docs/artwork/experiment-2/yaz/shortcut-v03/proofs/540.png), can the player see both the glance and where the finger points?
- **Scope check.** Compare decoded RGBA at identical dimensions, profile, bit depth and alpha settings. Require the intended change inside the saved mask and zero changed pixels outside it. Reject a spill and redo the edit. Never widen a mask to pass a completed comparison.
- **Rollback and replay.** Restore the original state and match the baseline including alpha. Close and reopen the master, reapply the correction and compare the decoded RGBA SHA-256 with the first corrected export. Reuse saved pixels. Where a part is intended for reuse, test a second compatible swap and record cleanup or redraws.
- **Owner review.** Present the full figure, before/after detail, target crop and limitations. Record the exact approved version and layer state separately from technical results. Approval of C098 v03 with the closer curl covers only that illustration. No UI integration follows from artwork approval.

### Replay the approved example

The [C098 v03 package](docs/artwork/experiment-2/yaz/shortcut-v03/README.md) includes the master, sources, masks, patches and checks. Run from the repository root with Node 24.22.3 and ImageMagick 7.1.1-43 Q16. These checks exercise ImageMagick’s PSD reader. Native Photoshop and Krita were untested.

```sh
cd docs/artwork/experiment-2/yaz/shortcut-v03
sha256sum --quiet -c SHA256SUMS
sha256sum --quiet -c masks/scope.sha256
node records/curl.cjs
node verify.cjs
```

In the PSD, keep the locked source hidden and layers 5–26 visible. Toggle between **Original finger curl** and **Closer finger curl** with exactly one visible. To recover the baseline, select the original curl and enable **Restore - alpha dust**. Return to the closer curl with the dust layer hidden for the approved export.

### Copy into the next revision record

```text
Character / asset / version / intended screen
Action / camera / character side / screen direction
Approved references and protected features
Observed defect / first inconsistent joint / study views
Correction scope and reason / owner decision if composition changes
Baseline / allowed mask / master / selected layers / export
Changed pixels inside and outside / rollback and replay hashes
Full pose / detail / crop proofs / reuse test / remaining limitations
Owner decision and exact version
```
