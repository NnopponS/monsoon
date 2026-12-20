# Spirits | 5417815 | art approval pending

Resume from `D:/Project/Monsoon/monsoon`:
`"/c/Program Files/Blender Foundation/Blender 5.2/blender.exe" -b -t 3 --python-exit-code 1 -P art/spirits/build.py`

## Before work
Six sources present, no masters, candidates or sheet. Inspect in Blender before fitting.

| Source | Intended read |
|---|---|
| assets/ch1_boatman/boat_hauler.glb | working rope, frayed load pad |
| assets/models/enemies/ghosts/belle.glb | broken ritual finery |
| assets/models/enemies/ghosts/g01_phrai_nam.glb | upstream cloth, trailing reeds |
| assets/models/enemies/ghosts/g02_preta.glb | starving silhouette, offering cords |
| assets/models/enemies/ghosts/g03_drowned_stepsire.glb | drowned roots, flood rot |
| assets/models/enemies/ghosts/g04_shadow_many_hands.glb | torn bindings between gestures |

Open: inspect, fit, preserve source contracts, export, check and review thumbnails. No live replacements.

## 1. Source pass
Blender 5.2.2 imported and rendered all six in Cycles CPU at 2 samples. Back views exposed opposite facing directions. Use +Y for Boatman, Phrai, Preta and Shadow in Blender, -Y for Belle and Stepsire. Measured rest bounds and joint centers. Triangles before additions, in table order: 15,840 / 20,184 / 1,388 / 2,468 / 54,946 / 9,885. Stepsire already exceeds the near target. Boatman, Belle and Stepsire are skinned; Belle includes `Armature|Take 001|BaseLayer`. Preserve original binary payload and append one detail surface using original joints. Phrai and Preta need wrist bridges where baseline hands float. Next: model, then rerun the resume command above.

## 2. Authored details
Defined metre-space mesh recipes: crushed hat, rope coil and load pad; brass comb, tassels and sash; counterflow hair and dress; offering strings and votive bib; split shoulder roots and wrist binding; palm threads and wall tendrils. Added shaped wrist bridges on both static figures. Measured joint centers drive rigid attachment groups. Still to verify: GLB composition, fit and thumbnails. Resume as above after wiring export.

## 3. First export and review
Ran resume command, Blender exited 0. All six exported, original binary prefixes and node/mesh/skin/animation records intact; all six reimported, triangles and skinned weights checked. Pillow sheet from the new GLBs exposed a high hat, Belle's loose belt and overlapping sash strips, abrupt Phrai skirt and blank face, stark Preta feet, repetitive shoulder roots and Shadow comb. Correct these then rerun above. Source caveats: Belle's unweighted-looking cutter at origin and Boatman finger slivers are visible in front view. Do not change inherited mesh, pivots or weapon contracts.

## 4. Corrections
Lowered hat 26 mm, added chin tie, leaf ribs and rope winding. Tightened Belle belt, separated strips and tied knot. Added Phrai tide hem, sockets and tear trails; broke hair rhythm. Added Preta cheek hollows, wrapped ankles and claw toes. Varied root fork lengths and wall tendril tips. Rebuilding with the command above. `python` on PATH must provide Pillow; sheet uses Windows Arial.

## 5. Final technical pass — art approval pending
Resume command exited 0 in Blender 5.2.2. Reimported all six candidates, rendered Cycles CPU 2 samples, inspected corrected 1680×1456 `preview.png`. Reopened each master in a separate Blender verification run. New mesh has `Dye` corner colors and UVs, plus three rigid groups on each skinned figure. All file images packed. Each export adds one material and one mesh primitive, leaving original nodes, skins, clips, materials, embedded images and binary data intact.

| Stem in `masters/*.blend` and `exports/*.glb` | Added triangles | Total triangles | Packed images |
|---|---:|---:|---:|
| boat_hauler | 1,620 | 17,460 | 2 |
| belle | 870 | 21,054 | 6 |
| g01_phrai_nam | 2,152 | 3,540 | 0 |
| g02_preta | 3,722 | 6,190 | 0 |
| g03_drowned_stepsire | 1,870 | 56,816 | 4 |
| g04_shadow_many_hands | 986 | 10,871 | 2 |

Remaining: Stepsire needs a separate budget decision. Inspect inherited cutter and fingers with owner before changing source behavior. One front-biased view per model, scaled to fit independently. No live animation/intersection, game, attack-readability or device tests; existing poses and clips retained, no new animations. Rebuild regenerates masters from source, so preserve manual edits before rerunning. No Godot launch or runtime swap.
S07a. Stepsire staged at 56,816 triangles, 32,420 on SM_Body. Try an independent near-view variant below 24k preserving all 10 skinned nodes and their attachments. Reject missing weights or silhouette breaks. Keep the original pair intact.
S07b trial one. The 22,075 triangle export shares the duplicated 2,189,470-byte body texture. Verified all four material JPEG bindings byte-for-byte. Rejected the trial for dark breaks on the face, flank, fingers and feet despite passing the skeleton checks. See stepsire-rejected.png. Test identical-position weld on a disposable copy before collapse.
S07c. Reconnect positions within 0.000001 m on a disposable copy before reduction. Matched front and side studies cleared the conspicuous dark breaks in the rejected trial. Saved alternatives/stepsire-near.blend and .glb separately. 22,069 triangles vs 56,816, still 11 primitives. All ten skinned mesh objects reimported with normalized weights and identical JPEG bytes by material. Blender can truncate influences to four. Inspect bindings before animation. src/main.gd:212-220,2172-2180 only moves the chamber root vertically by 0.05 m and hides the actor. The GLB has no clips. No combat pose claim. Rerun Blender -P art/spirits/near.py without -- save for a temporary test, then python art/spirits/sheet.py.
A01a. No embedded hauler clip. src/ch1_boatman_visual.gd:180-248 poses 16 joints and computes a 29 mm radius sweep rope. Preview windup and sweep on staged geometry from the game parameters. Verify palm endpoints independently of the curve. No gameplay changes.
A01a review. Blender -P art/spirits/sweep.py rendered full windup, midpoint and reach using the donor rest bones. Each grip anchors a 65-point curve after four smoothing passes. The leading centreline reaches 4.325 m at the 4.2 m command. See attack.png. Review the offset with game collision after approval. No timing or shader equivalence claim.
