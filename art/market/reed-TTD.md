> Historical worker notes. Parent reconciled and retested woven.py and lob.py. Follow build.py and ../NEXT.md for current work.

# Reed TTD | M03–M05

Scope for this worker: `art/market/reed.py` and this log only. Parent owns builds, renders, registration, shared files, review, assets and trail. No Godot launch, git change, live asset replacement or approval is implied.

## Micro-step log

1. Read `.agents/skills/monsoon-art/SKILL.md`, `lessons.md`, `art/NEXT.md`, `art/PLAN.md`, `art/TTD.md`, `docs/GAME-AUDIT.md` sections 2/7, `art/market/probe.log`, `art/market/TTD.md`, `art/market/build.py`, `baselines.py`, `compare.py` and `check_models.py`.
2. Inspected the available matched source frames: `../comparisons/basket-before.png` (framing .1949 m), `../comparisons/trap-before.png` (.1505 m), `../comparisons/goods_bag-before.png` (.1805 m), plus `docs/media/audit-5417815.jpg` for aisle scale and lighting.
3. Traced usage: basket instanced at source scale in `src/khlong_tan.gd:265-270`; goods_bag is in the hanging produce rotation in `src/khlong_tan.gd:243-259`; trap.glb is the loaded pickup mesh in `src/props.gd:9-20`, placed at `src/main.gd:242` and named `ลอบผูกด้ายดำ` / bound fish trap in `src/main.gd:526`.
4. Inspected local builders. `tools/blender/build_items2.py:85-107` proves the current trap is a joined rusty spring-jaw animal trap, not the bamboo fish-trap fallback described in `src/props.gd:194-219`. No generator for basket or goods_bag was found by text search; their evidence is the probe, GLB object-name prefixes and matched renders.
5. A shell/binary GLB accessor dump was unavailable in this restricted session, so exact accessor values remain unchecked. Per instruction, the implementation relies on probe measurements, source code and adaptive scene inspection. No Blender, build, render or validation command was run here.
6. Checked Blender's documented mesh array model for the trap append: vertices, loops and polygons are aligned by loop index. The cord writer follows that order and gives only the new untextured loops stable constant UVs, avoiding UV-seam vertex splits.
7. Authored `reed.py` with three zero-argument stem functions and a reimport-time `verify(stem)`. The module has no CLI, import/export, rendering or file I/O.

## M03 | basket | sun-faded reed rim

### Evidence

- Probe: 15 objects/meshes, 2,316 vertices, 1,228 triangles, 15 primitives; bounds .109 × .112 × .120 m, min Z 0, max Z .120. First names include `belly`, `course` through `course.004`, `rib`, `rib.001`.
- Before frame: closed basket with broad lower belly, repeated horizontal courses and short rib strips. All visible reed is nearly the same clean tan; the exposed rim has little sun/wear separation even though baskets sit open to the stall aisle.
- Usage: unscaled GLB instances are rotated into stall dressing, so the change must live in the mesh/materials rather than in a world-space trick.
- Constraint/rejection test: preserve every name and the base; no gap, floating base or added primitives. Small-prop budget is already 1,228 triangles, above the audit's 800-triangle starting target, so no topology cost was acceptable.

### Authored in `reed.py`

- Kept all objects, topology, parents, transforms, UV loops and the `belly` base untouched.
- Copied existing single-slot materials into two warm reed variants: pale rice-straw for the highest course and a deeper honeyed transition for the second course plus the two most aisle-facing rib strips. Each object still has exactly one material slot, so the primitive count is unchanged.
- Edited only the highest course vertices in world-derived radial space: a continuous .85 mm maximum radial weave and .45 mm vertical waviness. The ring remains closed; no gap or separate primitive is introduced.
- In-place vertex edits preserve existing UV coordinates and any embedded images by construction.

### `verify("basket")` failure checks

Raises if reimport does not have exactly 15 unique mesh objects, 2,316 vertices, 1,228 triangles and one material slot per object; if base min Z moves beyond ±.6 mm; if height or footprint leaves the measured contract; if the upper rim is not measurably lighter than the belly; if projected rim angular coverage loses any octant of a continuous circle; or if UVs/images are corrupt or external.

### Pending parent Blender checks

- Run the builder once, then inspect `basket-after.png` and `basket-detail.png` at full size and game size.
- Confirm the highest course selection is the visible rim rather than a hidden lower ring, check the two rib strips are indeed short exposed ties, and judge whether the honeyed side variation reads as reed rather than dirt.
- Check projected rim continuity from above and from the aisle side, as NEXT requires.
- Record the unchanged 1,228/15 cost and separately note the existing 428-triangle excess over the 800 starting target; do not hide that cost in review.

## M04 | trap | bind the throat

### Evidence

- Probe: one object/mesh named `base`, 924 vertices, 472 triangles, 2 primitives; bounds .090 × .090 × .088 m, min Z -.014, max Z .074.
- Before frame: square iron plate, teeth, spring block and one large rusted jaw arch. There is a clear dark/open space beneath the arch and no black binding.
- Builder evidence: `tools/blender/build_items2.py` creates iron and rust materials, joins the plate/jaw/teeth/spring into the first object, so the imported single mesh is correctly named `base`.
- Usage conflict: the game item is labelled a bound fish trap, while the actual GLB is an animal spring trap. The proposed intervention was therefore adapted rather than literally applying a bamboo-lob neck recipe: “throat” is read as the jaw-arch throat. This adaptation needs owner visual judgment.
- Constraint/rejection test: binding must not block the entrance/open underside from above. Preserve the base/plate and the trap’s purpose.

### Authored in `reed.py`

- Preserved the single object name, both original materials, all existing loops/UVs, parents and transforms.
- Pinched only upper rust-jaw vertices inward smoothly, maximum about 7% horizontally and .35 mm downward; the lower jaw/plate contact is untouched.
- Copied the rust material into a near-black rough cord material. Added three small toroidal cord wraps around the jaw apex inside the same `base` mesh, using the low-level mesh arrays rather than a new object or a rebuilt mesh. Existing vertices, faces and UV loops are not rewritten; only new cord vertices, faces and constant-UV loops are appended.
- Expected deterministic cost after export/reimport: 1,020 vertices and 664 triangles (472 + 3 × 8 × 4 × 2). This remains below the 800-triangle small-prop starting target, although primitives rise from 2 to 3 because the cord is a separate material. That trade-off is explicit and reviewable.

### `verify("trap")` failure checks

Raises if the reimport is not one `base` mesh with 1,020 vertices, 664 triangles and three material slots; if original lower contact leaves the measured -.016 to -.012 m band; if overall height leaves the expected contract; if any vertex occupies the central throat clearance box (`|x| < 10 mm`, `|y| < 10 mm`, 18–50 mm high); if the blackened material is missing; or if the cord material does not account for exactly 192 triangles.

### Pending parent Blender checks

- Run the trap build and inspect the normal/detail pair. Confirm the three wraps seat on the curved hoop rather than floating, clipping invisibly or reading as extra metal rings.
- Check the entrance from directly above: open space beneath the jaw must remain legible and the spring box must not be mistaken for a blocked mouth.
- Decide whether the animal-trap adaptation is acceptable against the item label `bound fish trap`, or whether the row should instead be rejected pending a canon mesh decision.
- Confirm the cord’s dark value under the project lighting; it should read as black thread/wire without becoming a hole in the silhouette.

## M05 | goods_bag | pinch the tied neck

### Evidence

- Probe: 14 objects/meshes, 516 vertices, 272 triangles, 14 primitives; bounds .114 × .114 × .123 m, min Z 0, max Z .123. First names include `body`, `settle`, `neck`, `tuft`, `tie`, `rib` through `rib.002`.
- Before frame: broad settled lower sack, conical body, crown tuft and surrounding ribs. The tie and neck are almost the same value as the cloth, so the fastening reads as a pale collar rather than a constraining cord.
- Usage: goods_bag is one of four hanging produce GLBs, tilted and rotated beneath stall awnings with a visible rope drop. The tie must remain attached because it is the hanging/contact point.
- Constraint/rejection test: no detached tie or shifted base. The existing 272/14 cost is already within budget; no extra topology was acceptable.

### Authored in `reed.py`

- Kept every object, parent, transform, topology, UV loop, `settle` and `tie` mesh untouched.
- Copied existing materials object-wise: dark brown cord for `tie`, warm shadow for `neck`. Each object retains exactly one slot and 14 total primitives.
- Edited body, neck and rib vertices below the tie in a localized Gaussian band centred 8 mm underneath it. Mean radial cinch is 13%, modulated by angular gathers, but fades to zero at the tie contact and before the settled base.
- Flared only the cloth neck just above the tie by up to 4%, leaving the crown silhouette and tie position stable. Base contact remains at Z 0.

### `verify("goods_bag")` failure checks

Raises if reimport does not have exactly 14 unique mesh objects, 516 vertices, 272 triangles and one material slot per object; if min Z moves beyond ±.6 mm or height leaves .120–.126 m; if tie/neck vertical overlap is under .4 mm or horizontal centres separate by 10 mm; if tie and neck lack darker contrast than body; or if the pinch cannot be proven either by the radius 8 mm below the tie falling at least 3.5% under linear cone interpolation or by same-height cloth rings showing the authored angular gathers. UVs and images are also checked for corruption/external dependencies.

### Pending parent Blender checks

- Run the goods_bag build and inspect normal/detail frames. Confirm the cinch appears at the tie rather than narrowing the whole cone, and confirm the neck flare does not detach from the fixed tie.
- Check the hanging orientation used in `khlong_tan.gd`; the rope connection must still read at the tied neck.
- Judge whether the dark tie is readable at aisle distance without becoming an invented narrative clue.

## Parent resume commands

Run one stem at a time from the repository root, only after confirming no master/export already exists:

~~~powershell
$blender = 'C:/Program Files/Blender Foundation/Blender 5.2/blender.exe'
& $blender -b -t 3 --python-exit-code 1 -P art/market/build.py -- basket
& $blender -b -t 3 --python-exit-code 1 -P art/market/build.py -- trap
& $blender -b -t 3 --python-exit-code 1 -P art/market/build.py -- goods_bag
~~~

Then run the parent's normal coverage, comparison and review loop. If `verify` fails on exact counts while the visual result is correct, inspect exporter vertex splitting before relaxing the check. This log is a work order and evidence record, not approval.
