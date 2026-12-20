> Historical worker notes. Parent reconciled and retested fruit.py and produce.py. Follow build.py and ../NEXT.md for current work.

# Food work log | M09–M12

Scope from owner: SWE-2.1 Max only; write only `art/market/food.py` and this log. Parent owns builds, review, rendering, registration, shared files, assets and trail. No Godot launch, git change, live asset replacement or approval is implied.

## Micro steps and evidence

1. Read `.agents/skills/monsoon-art/SKILL.md`, `lessons.md`, `art/NEXT.md`, `art/PLAN.md`, `art/market/probe.log`, `art/market/TTD.md`, `art/check_models.py`, `art/compare.py`, `art/market/build.py` and audit sections 2/7.
2. Traced usage: bananas, chilis and driedfish are in the rotating hanging-produce row at `src/khlong_tan.gd:243-259`, with uneven height, tilt and a rope drop. Herbs are additionally the `item_heal*` pickup mesh in `src/props.gd:9-20`, so they must read both hanging and close-up.
3. Inspected all four available source frames: `bananas-before.png`, `chilis-before.png`, `driedfish-before.png` and `herbs-before.png`. Also read the parent JSON/checkpoint evidence where present; those files were not edited.
4. Inspected local builders and evidence modules: `tools/blender/build_items2.py` for the herb recipe, `art/market/produce.py` for measured material names/piece counts and the logical split-normal join, `art/market/measure.py` for the world-space measurement approach, and `art/market/fruit.py` for the owner-directed banana seam revision. No original generator was found for bananas, chilis or driedfish by text search.
5. No Blender, build, render, export, reimport or shell/binary-inspection command was run in this restricted pass. Geometry decisions below are grounded in the inherited probe, source builders, matched images, local measured modules and parent checkpoint logs.
6. Authored `food.py` as a self-contained in-place module: four zero-argument stem functions plus `verify(stem)`. It has no CLI, file I/O, import/export, rendering or saving. Registration in the parent builder was deliberately not changed.

## M09 | bananas | vary ripeness across fingers

### Evidence

- Probe: 34 objects/meshes, 1,488 vertices, 680 triangles, 34 primitives; bounds about `.127 × .137 × .147` m, Z `-.015..131`. Names are `stem` plus repeated `fing1`, `fing2`, `tip` suffixes, consistent with eleven segmented fingers.
- Before frame: the bunch is readable but almost uniformly pale cream; only the small end tips are brown. The fingers are already segmented, so colour can be varied per finger without touching topology.
- Usage: instances are randomly rotated and tilted under awnings. Ripeness therefore has to be intrinsic to the mesh materials, not a scene lighting trick.
- Parent review evidence: a prior build retained 680/34 and showed clear ripeness differences, but noted tiny seams at the source finger joints. Seam fitting remains a visual-review question, not a reason to detach or move tips here.

### Authored in `food.py`

- Kept every object, mesh, parent, transform, UV loop, image reference, tip and stem untouched.
- Copied the existing single-slot finger materials into a small shared set of green, turning, ripe, sweet and bruised variants. Upper and lower finger segments receive related rather than identical tones, making ripeness read along each finger while reusing the same variant materials across the bunch.
- Followed the latest M09d owner direction recorded in the parent log: each existing `fing1`/`fing2` segment is lengthened 4% along its own local axis so mating end planes overlap rather than opening seams. Object transforms, tips, stem and primitive count stay fixed.
- No vertices, objects, primitives or UVs are added. The colour change is a fitted per-finger material assignment, not a blanket hue shift.

### `verify("bananas")` failure checks

Raises if the reimport does not have 34 mesh objects/datablocks, 680 triangles and one material slot per object; if bounds or hanging height leave the measured millimetre-scale contract; if any `fing1`/`fing2`/`tip` name is missing; if a tip is more than 4 mm from its `fing2`; or if fewer than six distinct finger tones survive export/reimport.

### Pending parent Blender checks

- Build/reimport/render through the owner harness and inspect normal plus detail frames at game distance.
- Confirm the green/ripe/bruised ordering reads as mixed market stock rather than noise or decay.
- Inspect the inherited finger seams closely. Confirm the 4% end-plane fit closes them without visible swallowing, collision or tip motion; if still rejected, make any further fitting a separate measured follow-up.

## M10 | chilis | curve one hanging cluster

### Evidence

- Probe: one `line` object/mesh, 276 vertices, 152 triangles, 3 primitives; bounds about `.039 × .028 × .283` m, Z `-.013..270`.
- Before frame: seven straight orange-red chili cones alternate along a vertical pale cord. Several narrow tops visually sit off the cord, so the hanging contact is fragile even though the overall silhouette is good.
- `art/market/produce.py` records the measured material convention: exactly seven pieces whose material names start `chili`. It also records why a position-aware logical join is needed: split normals otherwise make one continuous piece look like many disconnected fragments.
- Parent checkpoint evidence: an early trial failed because contact was measured to the wrong line geometry; after correcting the grouping/contact logic the row retained 152/3.

### Authored in `food.py`

- Uses the existing `line` mesh and materials only. The logical piece inspection joins co-located vertices for measurement without welding or rewriting the real mesh, preserving split normals and UVs.
- For each of the seven chili pieces, the upper stem band is seated onto the vertical cord and the free end is curved 3 mm outward with a quadratic falloff. The whole string of pods is the row's single hanging cluster; adjusting all seven contacts is necessary because the contact defect is systemic rather than isolated to one pepper.
- No geometry count, material count, object transform or cord height changes.

### `verify("chilis")` failure checks

Raises if object/triangle/material-slot counts differ; if the fitted footprint leaves the measured contract; if cord height changes; if fewer or more than seven chili pieces are found; if any pod top is 2 mm or more from the vertical cord; or if no free end has at least a 2.5 mm outward curve.

### Pending parent Blender checks

- Build/reimport/render and inspect the straight and detail angles. Confirm tops touch the cord without peppers intersecting it or each other.
- Judge whether the 3 mm outward curve is visible at aisle distance while still reading as hanging produce rather than wind-blown decoration.

## M11 | driedfish | taper the tail

### Evidence

- Probe: one `line` object/mesh, 824 vertices, 380 triangles, 3 primitives; bounds about `.038 × .010 × .306` m, Z `-.015..290`. The 10 mm depth makes edge-on disappearance a real rejection risk.
- Before frame: four pale dried fish hang independently in a vertical row. Each has a blunt little tail blank under the body; the bodies themselves are simple and pale.
- `art/market/produce.py` records exact measured groups: four short `fishdark` tail blanks and four independent non-twine bodies. Parent review says the tails taper but the fish remain blank at medium distance; adding extra fish features is outside this row's stated intervention.
- Parent JSON evidence shows the approved taper can leave overall bounds unchanged, so the verifier keeps the original footprint and thickness strict.

### Authored in `food.py`

- Uses existing mesh pieces and materials only. For each short `fishdark` tail blank, the body-join end is narrowed to 35% of its local half-width and the scale eases back to the original width toward the free caudal edge.
- This creates the tapered tail/peduncle read while preserving the wide fin silhouette and, critically, not reducing Y thickness or vertical bounds.
- No twine, body, transform, UV, material or topology changes.

### `verify("driedfish")` failure checks

Raises if object/triangle/material-slot counts or overall bounds change; if fewer or more than four tails/bodies are found; if a tail join is not under 12 mm wide; if caudal fin width collapses to 23 mm or less; or if a tail cannot be matched to a thick independent body in vertical contact.

### Pending parent Blender checks

- Build/reimport/render normal and detail frames. Confirm each narrowed end is the body-side join and the wide free edge still reads as a fish tail rather than a separated paper scrap.
- Inspect edge-on and aisle-distance readability. The parent note that fish remain blank is unresolved but intentionally not expanded in this row.

## M12 | herbs | vary leaf fall

### Evidence

- Probe: one `stalk` object/mesh, 1,122 vertices, 572 triangles, 3 primitives; bounds about `.044 × .085 × .149` m, Z `-.005..144`.
- Builder evidence in `tools/blender/build_items2.py`: seven tapered lemongrass stalks, four flat kaffir leaves and one twine tie, with materials named `lemongrass`, `kaffir` and `twine`.
- Before frame: the bundle is tied credibly, but the broad kaffir blades stand as stiff parallel rectangles; the central lemongrass fan is hidden. The herbs are also healing pickups, so the close silhouette matters.
- Parent checkpoint evidence records early failures caused by measuring the wrong space and then a retained 572/3 result. The measured after bounds spread to about `.061 × .085` m with only a small top-height loss, informing the verifier's fitted range.

### Authored in `food.py`

- Uses the existing single mesh and three materials only. The four `kaffir` logical leaf pieces are sorted across X and given different outward fan offsets, small alternating Y offsets and unequal droops of 2, 4, 9 and 13 mm.
- The deformation starts only above Z `.046`; the twine zone around Z `.035` and all seven lemongrass stalks remain fixed.
- No topology, UV, material, transform or tie geometry changes.

### `verify("herbs")` failure checks

Raises if object/triangle/material-slot counts or the lower base change; if the fan footprint/top height leaves the measured fitted range; if four leaves or seven stalks are missing; if leaf spread does not exceed 48 mm; if leaf heights are uniform; or if any lemongrass centreline at Z `.035` is 12 mm or more from the tie centre.

### Pending parent Blender checks

- Build/reimport/render normal and detail frames. Confirm the leaves fan without crossing implausibly and the central lemongrass remains visible.
- Check the tie from a second angle: every stalk must remain inside the binding, with no floating leaf base.
- Judge whether the largest 13 mm droop reads as natural leaf fall or needs a smaller owner-directed adjustment.

## Current status and safe next action

`art/market/food.py` is authored for all four assigned stems. No parent Blender check has been run from this pass. First safe parent action: build and verify one stem at a time in the owner-controlled harness, starting with `bananas`, then inspect matched normal/detail renders before proceeding to `chilis`, `driedfish` and `herbs`. This log is evidence and a work order, not approval.
