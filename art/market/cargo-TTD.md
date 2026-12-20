> Historical worker notes. Parent reconciled and retested freight.py. Follow build.py and ../NEXT.md for current work.

# Cargo TTD | M13–M15

Owner scope for this pass: only `art/market/cargo.py` and this log. Parent owns builds, rendering, shared files, review, Godot and trail. No original GLB, runtime or git writes were made. No Blender build has run in this pass; all checks below are pending parent execution.

## Shared source evidence

- Active rows from `art/NEXT.md`: M13 `cc0_crate` worn rail edges / reject changed stacking footprint; M14 `cc0_barrel` waterline on staves / reject seam jump or distorted hoops; M15 `cc0_cart` wear at load points / reject wheels losing ground contact.
- Direction from `art/PLAN.md` and `docs/GAME-AUDIT.md` §2/§7: Central Thailand, October 2004; flooded riverside market; readable chunky planes; use sun bleach, tide marks, dark recesses and edge wear at points of use; small-prop budget pressure matters, but do not flatten the assets with generic filters.
- `tools/blender/convert_prop.py` is the local CC0 prop pipeline: joined mesh, transforms applied, flat slot colours baked to a corner `Color` attribute, one `prop_vcol` material, normalized Z height. These three probe rows match that static-prop shape: two nodes (`RootNode` plus one mesh object) and one mesh; the dressing code does not use rig or clip state.
- `src/khlong_tan.gd:700-718` dresses the aisle with five rotated crates, three rotated barrels and one cart. One crate sits at Y `-0.30`, so lower wear can be visible in flood context; the single cart at `(5.9, 0.0, 7.8)` is large enough for bed and handle wear to read.
- `art/market/build.py` imports a group module, calls the stem function with zero arguments after source import, saves/exports externally, reimports through `compare.capture`, then calls `module.verify(stem)`. Therefore `cargo.py` intentionally contains no CLI, file IO, import/export or render call.

## M13 | `assets/models/props/cc0_crate.glb`

Baseline evidence: probe `cc0_crate` reports 2 objects, 1 mesh, 1,182 vertices, 784 triangles, dimensions `0.550 × 0.550 × 0.550 m`, Z range `0–0.55`, names `RootNode` and `Crate`. Before frame `art/comparisons/cc0_crate-before.png` shows a clean caramel crate with uniformly sharp perimeter rails and no handling wear. Framing metadata is `0.9326 m`.

Micro steps and decisions:

1. Used the probe dimensions and before image instead of executing a new inspection command; command execution was unavailable/rejected in this shared pass.
2. Rejected a blanket dirt treatment: the visible problem is specifically uniform exposed rails, not the inset slats or braces.
3. In `cargo.py::cc0_crate`, marked five localized rail-worn patches: front/top, right/top, front-right vertical, rear-left vertical and rear/top. The mask uses the measured half-widths, not hard-coded Godot axes.
4. Moved only rail vertices above the bottom 11% of the crate, inward by up to about 4.3 mm and softly down on the top arris by up to 1.6 mm. Bottom contact vertices are outside the mask, so the stacking footprint and Z base should remain fixed.
5. Reused the existing mesh, material and corner vertex colours. Deep scars mix toward dark end grain; shallower arrises mix toward pale worn wood. No material slot, object, texture, UV or image is added or removed.
6. `verify('cc0_crate')` is intended to raise on vertex/triangle-count change, dimension/base movement, lost `RootNode` parent, lost single material or colour attribute, corrupt/external UV-image data, narrowed bottom footprint, or missing multi-patch dark rail wear after GLB reimport.

Pending parent Blender checks: actual patch hit counts, normals after the small rail dents, reimported colour contrast, before/after/detail frames and owner visual review. Specific rejection test remains any changed stacking footprint.

## M14 | `assets/models/props/cc0_barrel.glb`

Baseline evidence: probe `cc0_barrel` reports 2 objects, 1 mesh, 1,721 vertices, 1,312 triangles, dimensions `0.619 × 0.614 × 0.800 m`, Z range `0–0.8`, names `RootNode` and `Barrel`. Before frame `art/comparisons/cc0_barrel-before.png` shows evenly orange staves and clean pale hoops with no flood history. Framing metadata is `1.2351 m`.

Micro steps and decisions:

1. Chose the row's waterline rather than geometry wear because the rejection test forbids seam jumps and hoop distortion.
2. Used the flood-market evidence and the canal palette direction: a dark green-black algae tide line is more grounded than generic brown grime.
3. In `cargo.py::cc0_barrel`, no vertex positions are edited. The pass writes only existing warm-wood corner colours in a nominal lower-stave band around Z `0.212 m` (`26.5%` of the measured `.8 m` height).
4. Twelve angular stave sectors receive small deterministic vertical offsets, so the line breaks instead of becoming a perfectly machined ring. A narrow dense edge sits at the waterline, with a broader downward fade and slightly stronger collection near sector seams.
5. The warm-colour filter is meant to spare the pale neutral hoops while tinting wooden staves. Because geometry is untouched, hoop shape, barrel silhouette, base contact and all names/transforms are preserved by construction.
6. `verify('cc0_barrel')` is intended to raise on vertex/triangle-count, dimension, base, parent, material, colour or UV/image-contract failure, insufficient green tide colour, insufficient angular coverage around the staves, suspiciously uniform sector heights, or loss of pale neutral hoop colour.

Pending parent Blender checks: whether the hue filter exactly separates staves from hoops in the reimport, whether the 12-sector assumption reads as stave-aligned rather than arbitrary, waterline contrast at game distance, and the required before/after/detail renders. Specific rejection test remains seam jump or distorted hoops.

## M15 | `assets/models/props/cc0_cart.glb`

Baseline evidence: probe `cc0_cart` reports 2 objects, 1 mesh, 3,621 vertices, 2,659 triangles, dimensions `0.696 × 1.398 × 1.200 m`, Y range `-0.912–0.486`, Z range `0–1.2`, names `RootNode` and `Cart`. Before frame `art/comparisons/cc0_cart-before.png` shows a clean striped canopy, unworn bed, handles and spokes. Framing metadata is `1.9830 m`.

Micro steps and decisions:

1. Interpreted the long negative-Y extension as the pair of pull handles and the positive-Y mass as the cart bed, using the probe bounds and the before frame. This avoids copying Godot Y-up coordinates into Blender Z-up space.
2. In `cargo.py::cc0_cart`, added a shallow cargo-bed sag with a maximum 6.8 mm drop. The mask is limited to the bed's rear 62% of length, board heights starting at 40% of the cart height (above the axle line) and central width; wheel-side and ground-contact vertices are outside it.
3. Reused the existing vertex colours for three distinct use marks: dark hand polish near the negative-Y grip ends, two broad scuffed load patches inside the bed, and four smaller pale chips along alternating side rails.
4. Did not touch the striped canopy colours, spokes, hub shapes, object names, parent, transforms, material count, UVs or images. No new primitive or material was introduced.
5. `verify('cc0_cart')` is intended to raise on vertex/triangle-count, bounds, parent, material, colour or UV/image contract drift, missing left/right ground-contact vertices at Z 0, insufficient horizontal bed-board samples, missing centre-lower-than-side sag, lost grip/bed/chip colour wear, or lost red/cream canopy stripes.

Pending parent Blender checks: whether the bed-board normal samples are correctly isolated after reimport, whether the sag is visible but not toy-like, whether handle zones line up with the actual mesh, wheel contact in the rendered frame, and owner visual review. Specific rejection test remains wheels losing ground contact.

## Static module review

- Public contract present in `cargo.py`: `cc0_crate()`, `cc0_barrel()`, `cc0_cart()` and `verify(stem)`.
- Read/grep review found no `bpy.ops`, import/export call, render call, CLI branch, `open`, path IO or bytecode-side effect in the module. Imports are only `math`, `bpy` and `mathutils.Vector`.
- The implementation edits only existing mesh vertex positions and existing vertex-colour corners. It does not rename objects, change parents or object transforms, remove UVs/images/materials, add objects, add primitives or touch Godot/runtime state.
- Static review cannot prove Blender API runtime compatibility, actual spatial hit rates, colour round-trip values, normal quality or visual readability. Treat the first parent build of each stem as the validation run, not as approval.

## Exact next parent commands

Run one stem at a time from the repository root only after reviewing this module:

~~~powershell
$blender = 'C:/Program Files/Blender Foundation/Blender 5.2/blender.exe'
& $blender -b -t 3 --python-exit-code 1 -P art/market/build.py -- cc0_crate
& $blender -b -t 3 --python-exit-code 1 -P art/market/build.py -- cc0_barrel
& $blender -b -t 3 --python-exit-code 1 -P art/market/build.py -- cc0_cart
~~~

Then inspect `art/comparisons/cc0_*-after.png`, `cc0_*-detail.png`, the three row JSON files and `python art/check_models.py --write` output. Existing masters/exports correctly block reruns; archive or reconcile them only through the parent owner. First safe debugging step if a threshold fails: inspect matched loop counts and world-space masks in Blender before loosening verification.
