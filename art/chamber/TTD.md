# Pump chamber | 5417815 | review candidates only

Resume at `D:/Project/Monsoon/monsoon`:
`"/c/Program Files/Blender Foundation/Blender 5.2/blender.exe" -b -t 3 --python-exit-code 1 -P art/chamber/build.py`

## 0. Baseline before modeling
No pre-existing chamber masters or exports. `src/chamber.gd` builds primitive boxes/cylinders; no physical crate, knots, tags or drips. Model one metre per unit. Assembly origin is `ServiceChamber` local zero, not its world offset (-12.5,-6.2,-6). No changes to gameplay, text, triggers, lights or collisions.

| Source | Planned pair under masters/ and exports/ | Contract |
|---|---|---|
| `src/chamber.gd:23–29` | service_room | full six-piece shell, 7 × 5 m floor, 3.2 m walls on original centerlines; separate removable faces for cutaway |
| `src/chamber.gd:31–44` | seep | independent 6.4 × 4.4 m surface at .02 m |
| `src/chamber.gd:46–51` | timber_shelves | 6 m planks, tier centers .75/1.37/1.99 m |
| `src/chamber.gd:52–80` | bound_bundle | 26 tied cloth parcels across tiers, folded tags, no names |
| `src/chamber.gd:82–94` | tape_crate | seven 110 × 70 × 18 mm cassettes on low slats |
| `src/chamber.gd:96–111` | wax_cluster | five original anchors, 90 mm center candle plus wax remnants |
| `src/chamber.gd:113–139` | riser, main_valve_visual | 3 m pipe, independent Ø.44 m wheel, (3.15,1.15,.8) pivot and X quarter turn |
| `src/chamber.gd:6–10,141–146`, `src/main.gd:166–171,211–220` | chamber | cutaway with four direct child marker empties, no spawned actors or state |

Open: implement, export, reimport and check dimensions, render both views and inspect. Keep a full room module and omit west/south/roof on the assembled review cutaway.

## 1. Shell and mechanical pass
Built concrete form-tie holes, salt and algae bands, a depth staff, patched returns, independent rippled seep, bolted collars and a six-spoke casting. The source places the wheel center inside the pipe. Retained the exact object origin and +90° X rotation, offset the rim along the spindle by .197 m so it clears the body. Added a generated 1K painted atlas. Verification awaits assembly. Next: shelves, parcel folds, tape stacks and wax, then run the command above.

## 2. Stored belongings
Built staggered timber joints and iron clips, folded black-bound parcels with blank tags, seven individually movable cassettes in a shallow tray and three-stub votives with separate flame. The code can overlap a parcel with the shelf candle; displaced that parcel to X .18. Seed 406 used for art variation, not a replay of Godot RNG. Full module and assembled placement functions ready. Next: write export/reimport checks and render both views with the command above.

## 3. First reimport and inspection
Ran the command above: exit 0, nine masters, nine GLBs, 30,941 triangles in assembly. Reimports passed the measured shell, shelf, pipe, water and wheel dimensions; direct marker and pivot checks passed. Saw a black floor under the water (coplanar substrate), too-regular tide edge and flat-looking isolated water. Next: inset substrate, break up stains, add drip rings and improve knot, then repeat the command.

## 4. Corrections
Lowered substrate top to −.02 m, retained tile plane at zero, replaced regular tide texture with isolated runs and cracks, added drip-ring geometry and knot tails. Reduced wheel to 772 triangles, retained 440 mm diameter. Rebuilt and inspected: hero reads correctly, but the full shell's near corner post remained visible in the cutaway thumbnail. Split corner fillers into individually removable pieces and hide corresponding pieces with the removed walls. Next: rerun and inspect final sheet, reopen masters.

## 5. Final technical pass — art approval pending
Resume command exited 0 with Blender 5.2.2 LTS, three threads. All nine masters reopened with UVs and packed dye maps where used. All nine GLBs reimported; checked normals, UVs and embedded images. Inspected corrected `preview.png` (1800 × 1920): Cycles CPU hero at 8 samples, eight module views at 3 samples, Pillow layout. No loose corner post. Source integrity check `git diff --exit-code HEAD -- src/chamber.gd src/main.gd` passed.

Full shell has a 7 × 5 × .3 m floor and 3.2 m walls; **outside** dimensions 7.3 × 5.3 × 3.55 m include original wall thickness and slabs. Riser 3 m; seep 6.4 × 4.4 m, nominal height .02 m. Verified four marker positions plus candle anchors and valve transform after reimport. Y-up GLB `main_valve_visual` translation (3.15,1.15,.8), quaternion (.707107,0,0,.707107).

Triangles: chamber 33,529; service_room 9,216; timber_shelves 2,808; bound_bundle 554; tape_crate 3,428 including seven tapes; wax_cluster 664; riser 1,757; main_valve_visual 772; seep 1,792. These are near review assets, not device-tested LODs. Preview lights are not exported. No Godot launch, runtime validation or collision changes. Review in-game lighting, interaction, water shader and low-detail needs after owner approval. Protect manual edits before rebuilding; command regenerates masters. Sheet needs Windows Arial and `python` with Pillow on PATH.
C10a. Next inspect the exported assembly on disk. Measure all 26 bundle contacts in Blender world coordinates. Check candle clearance before altering or consolidating repeated meshes. Keep build.py in read-only use until the full rebuild is wanted.
C10b-C11. Blender -P art/chamber/supports.py -- render. Five bundles have eight supported corners, 19 have seven, two have six. All measured board contacts at zero gap. Largest unsupported angular sector 121 degrees, below 180 for every base centre. No neighbour or wax triangle intersections. Bound 16 has nearest sampled cloth vertex to wax at 76.08 mm. See supports.json and shelf-detail.png. No relocation justified. Next C12 reduce distant ties on an independent copy.
C12a. Preserve body and ear profiles. Replace the repeated capped tie segments with narrow bands following their original paths. Keep tag count and positions, 26 parents, four markers and the existing atlas. Compare the complete reimport to supports.json before promotion.
C12b-c. Blender -P art/chamber/distant.py reduced chamber from 33529 to 25033 triangles with 55 primitives unchanged. Original node matrices and four markers matched. All 26 support counts retained, closest sampled wax distance 76.08 mm. Reviewed matched views in comparison.png. Keep original knots and reinforcement eyes for close shots.
