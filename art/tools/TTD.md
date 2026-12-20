# Equipment | 5417815 | candidates only

Resume from repo root: `"/c/Program Files/Blender Foundation/Blender 5.2/blender.exe" -b -t 3 --python-exit-code 1 -P art/tools/build.py`

1. Baseline: no candidates. Inspect local axes, textures, animation, transforms and contact geometry before placing details.
2. Author on imported sources. Keep mechanical parts independent and preserve existing lettering.
3. Reopen exports, compare source nodes, render and inspect. No runtime changes or approval.

| Source | Plan |
|---|---|
| assets/ch1_p00/room_set.glb | radio stain, period desk detailing |
| assets/ch1_p00/fon_cassette.glb | aged label and screws |
| assets/ch1_p00/unlabelled_cassette.glb | shell, spool and fixing detail; no name |
| assets/ch1_p00/owner_mark.glb | wear at edge |
| assets/ch1_p00/wet_packet_closed.glb | damp corner |
| assets/ch1_p00/wet_packet_open.glb | matching corner |
| assets/ch1_p00/woven_cloth.glb | shaped folds, hem and fringe |
| assets/ch1_gate/forge_pull.glb | bolt collars and wear |
| assets/models/weapons/reel_recorder.glb | mechanical reel and transport detail |
| assets/models/props/club.glb | tape grip |
| assets/models/props/knife.glb | fitted handle and pins |
| assets/models/props/flaregun.glb | action and grip |
| assets/models/props/cassette.glb | retro label and hubs |
| assets/models/props/battery.glb | terminal and polarity |
| assets/models/props/oilcan.glb | cap and seam |

Step 1 complete: parsed the 15 actual GLBs (no animation clips or skins). Desk assets face +Y, recorder and bent stock +Z. Reel_L/R, lid, tray, hinge and meter use nested transforms. Grip contacts run outside the transport; leave casting and grip rail alone. Flare barrel runs along +Z after the root's quarter turn; knife runs +X and club +Y. Read the paper UV grid, 33 existing cloth fringe groups and the room's separate radio/phone material islands. Inspected embedded lettering via the import sidecars. Most source hero assets and several props already exceed the small-prop target. Oil can bail and nozzle cap appear disconnected. Next: build and run above.

Step 2: authored build.py in game-frame mm. Added rotating reel dogs, guides, tape, key pivots, handle wrap, gate ferrules, printed tape wear, index gauges, engraved plaque pins, capillary stains and paper curl, overhang folds and knotted fringe. Radio trim, cable flag and desk fade sit in room coordinates. Bound club, honed blade, pinned handle, flare latch and barrel bands, printed cell and oil labels, bail extensions and nozzle seal complete the inventory. First build started with the command above; initial recorder reimport confirmed all 62 original nodes. Next: check entire sheet, contact fixture and fix visible outliers.

Step 3 first pass: 15/15 reimports passed; recorder_grips contact PASS 630 rays / 20 patches. Preview showed battery stripe crossing print, labels turned away, sideways reel packs on generic cassette, detached front sight, dark blade, spurious radio trim and similar packet views. Rechecked mesh sections and rotations; correct in build.py, then repeat build above.

Step 4 complete: matched the print to the twelve-sided cans outside the cell stripe; rotated the generic tape pack vertices without moving pivots; seated the sight, added guard, reduced blade metallic, fitted grain to the fourteen-sided tapered club, removed the center radio strip, extended the backing under the engraving, and opened the packet lip further. Rebuilt all and inspected the second 1800×2200 Pillow sheet from fresh GLB imports (Cycles CPU, 2 samples; room framed on desk). Labels now read forward and the stripe and hubs no longer break through.

Technical PASS in Blender 5.2.2: 15 matching masters and candidates. All 106 original object names, parents and world matrices matched within 1e-5; 132 output nodes, 23 embedded images and 114,055 unit normals checked. No live replacements. Recorder contact PASS again, 630 rays across 20 patches with baseline hands. Reproduce after the build from repo root:

`"/c/Program Files/Blender Foundation/Blender 5.2/blender.exe" -b -t 3 --python-exit-code 1 --python-expr "exec(open('tests/ch1_recorder_surface_contact.py').read().replace('assets/models/weapons/reel_recorder.glb','art/tools/exports/reel_recorder.glb'))" -- D:/Project/Monsoon/monsoon`

Triangles before → after: recorder 4448 → 6110, pull 1796 → 2383, room 29576 → 30084, story tapes each 2174 → 2570, plaque 302 → 410, closed/open packets 320/384 unchanged, cloth 3476 → 4796, generic cassette 1164 → 1794, oil 308 → 572, battery 248 → 556, club 1432 → 2032, knife 420 → 724, flare 944 → 1772.

Pending owner review. Close-up variants of already-heavy props remain over the 800-triangle small-prop goal; distant LODs, material batching and device budgets remain untested. No Godot, runtime event wiring, hand/FOV motion checks or gate fixture. Pivots are editable, not animated. Rebuild needs Python with Pillow and Windows Tahoma on PATH/system; Blender warns `Material.use_nodes` is deprecated for 6.0. Use the top command to resume.

## Staged pair contact
Blender -P art/tools/contact.py passed 630 rays across 20 patches with both candidate GLBs. The unchanged fixture ran in a temporary directory. This checks the static grips only. Inspect moving fingers and the 53 to 62 primitive increase separately.
A01b. Blender -P art/tools/gauge.py sampled 0 to 84 degrees of reel travel in one-degree steps, needle capped at 44. Both spool shoulders intersected the tape path on all 85 steps. Original had no such pairs. The ring extends to 61.77 mm and flange begins at 63.5. On a separate copy, fit a 1.2 mm strip at 62.62 mm and route around the guides. transport.py retained the original transforms. Blender -P art/tools/gauge.py -- refit reports zero moving versus fixed or other moving group overlaps. Blender -P art/tools/contact.py -- refit passes all 630 grip rays. See alternatives/transport.png. No runtime check.
T16a. Inventory flags room_set at 30084 triangles and 29 primitives. Measure individual components and inspect runtime material consumers before changing any part.
T16b. Blender -P art/tools/room_audit.py measured 30084 triangles. See room_parts.json. Cord 3264 leads, followed by linen and three handset pieces tied at 972 each. rental_room.tscn owns the markers. src/ch1_opening.gd targets PhoneFocus and separately controls the envelope, tapes and recorder. No room material lookup found there. Protect the phone close-up.
T17a. Blender -P art/tools/linen.py initially split the linen. Welded selected seams at 1 micron before reduction. First connected result lifted the base 1.09 mm. Restored all six bounds and reimported. One 310-triangle pillow. Exact node transforms, non-linen triangle positions, UVs, material names and embedded images passed.
T17b. Blender -P art/tools/outline.py measured worst convex outline differences of 1.526 mm studio, 1.004 front and 1.037 top over 360 directions each. Matched images show a slightly flatter upper edge. Next check visibility and bed contact.
T18. Blender -P art/tools/room_view.py uses CameraWide, EnvelopeFocus and package pitch. Both pillows project partly inside 16:9 at right (x starts at 0.854 in normalized device coordinates) and entirely outside 9:16. Projection ignores occlusion.
T19. Same script casts 1632 paired rays on a 10 mm grid inset by 20 mm. Both touch or penetrate at 1620 samples. Deepest overlap remains 10 mm. Largest gap decreases from 9.656 to 8.849 mm. Blender reopened 156 pairs. T20 next, measure cord width before deciding on reduction.
T20. Blender -P art/tools/cord.py measured 136 hexagonal segments running from (-14,285,794) to (-90,285,794) mm in Blender. At 1920 by 1080 the 137 centre points project inside frame, estimated diameters 13.86 to 16.51 px. At 390 by 844 none do after camera offset. These counts ignore occlusion.
T21. Rejected cap deletion. CameraPhone rays hit 145 of 1620 internal cap centroids first on room_set. All 1632 rim points carry split UVs. A simple centre dissolve would change UVs.
T22. Retained only linen. art/stage.md shows 30084 to 29422 triangles, both 29 primitives. No measured frame time benefit.
T23. Blender -P art/tools/cloth.py found 66 of 66 fringe groups touch woven cloth. Apply both parent yaw and child X rotation. Original and staged cloth each intersect 207 triangle pairs across five parts on all three recorder versions. Zero fringe hits. First static clearance at +8 mm in 0.25 mm steps.
T24. Alternative recorder pickup sampled at 60 Hz using sine translation and linear tilt. Original height yielded 207,159,71,24 intersections on frames 0 to 3. +8 mm cleared sampled poses. T25 next check guard support before adopting any lift.
T25. Rejected +8 mm. Minimum gaps on the two guards measured 0.260 and 6.819 mm. tools/cloth.py fits a plane and rechecks rotated surfaces at 1 mm spacing. Trial 4.6614 mm had a pickup hit at sample 1. Final study uses 4.6214 mm lift and normal (0.0245,0.0067,1) normalized about the Recorder pivot before yaw. Minimum gaps 0.180 and 0.199 mm. Four hull vertices within the 0.25 mm threshold surround the projected pivot. This approximates support, without mass or fabric physics.
T26. Blender -P art/tools/desk.py moves the plate and recorder together and renders the isolated assembly. See alternatives/placement.png. Plate stays in both landscape frames. Check portrait next.
T27. Blender -P art/tools/cloth.py passes 121 sampled poses at 240 Hz for the tilted transport option against cloth and fringe. Assertions cover both guards, pivot containment, all fringe groups and every pickup sample. Rotation composes the tilt outside the scripted motion. Recheck actual Euler composition before integration.
T28. Blender -P art/tools/desk.py projected the plate at x 237 to 373 and y 681 to 726 measured from bottom left, at 390 by 844. The visible Thai name matches the doubt line in src/ch1_opening.gd. Both sides of the case crop. All six renders passed plate projection.
T29. Blender -P art/tools/pickup.py includes the engraving as a moving child, both packet geometries and tapes as independent obstacles, room, fabric and fringe. Original placement hit the cloth at 143 of 256 samples.
T30. Supersedes T25 placement. Mapping YXZ to Blender ZXY exposed six triangle intersections at sample 2 of the original 240 Hz test. Raised the parent from 4.6214 to 4.6414 mm, retaining the tilt. Both guards within 0.220 mm, pivot inside four-point hull. Zero hits in 256 poses including 2400 Hz sampling over the first 62.5 ms and 240 Hz thereafter. Rerendered all views. This tests external contacts only. Next T31 checks the internal plate attachment.

T31. Blender -P art/tools/seat.py tested assets/ch1_p00/owner_mark.glb on the source recorder and the staged plate on both recorder candidates. The serial plate meets the centre (90,79) and fasteners (60,79) and (120,79) at 110 mm with zero gap. The original rounded corners miss the four inset probes. The staged backing overhangs by 6.56, 5.06, 1.85 and 1.85 mm vertically at (54,70), (126,70), (54,88), (126,88). No sampled penetration. 910 support points on the 1 mm grid in each case, out of 1371 source or 1387 candidate hits. Largest recess 12 mm.
T32 skipped. Centre and screw seats are supported. No shim or changes to placement, engraving, masters or exports. T28/T30 remain applicable.
T33 baseline. 68/68 checked. Check assets/ch1_p00/rental_room.tscn tape and packet transforms against the desk with Blender -P art/tools/desk_support.py. Separate packet states. Reject penetration or unsupported bases before proposing any adjustment. Keep printed artwork and scene transforms fixed.

T33. Blender -P art/tools/desk_support.py. Both source and staged pairs float above the boards. Minimum measured clearance 4.1025 mm open and closed, 1 mm for each cassette. Zero room triangle pairs and zero intersections among the three visible open-state objects. Closed state hides both tapes per src/ch1_opening.gd. No geometry edits. T34 next. Try placement on disposable copies and check support around the pivot, board penetration and contacts again.

T34. Blender -P art/tools/desk_support.py. Rejected a tilt alone. A third tip at y -127.387 mm hit a board bevel at z 779.164 mm instead of 780. Moving 4 mm towards the front seats three tips around the pivot in both packet states. Blender XYZ mm (-340,-74,774.6225), quaternion WXYZ (0.9999373,0.01033902,-0.00430023,0) before original yaw. Tapes z 780.005 mm. At 0.01 mm tolerance, 5278 and 5507 supported samples for Fon and blank. Minimum clearance 0.005 mm across all four. No room or visible neighbour intersections. Grid plus actual vertices, not fabric physics. Blender -P art/tools/desk_views.py renders matched stills. The fitted recorder cleared all 256 sampled pickup poses with the revised desk placements (Blender -P art/tools/pickup.py -- --desk-fit). No live changes.
