# Places | 5417815 — candidates only, not approved

Resume from repository root: `"/c/Program Files/Blender Foundation/Blender 5.2/blender.exe" -b -t 3 --python-exit-code 1 -P art/places/build.py`

## 1. Baseline
Empty candidate directory. Measure each GLB in metres, inspect front, roof and flood surfaces and named contacts before fitting. Preserve source geometry and markers. Reimport before rendering. No engine or live changes.

| Source | Planned treatment |
|---|---|
| assets/ch1_mali/mali_house.glb | shop stock, aged posts, power feed, flood witness |
| assets/models/districts/landing_booth.glb | ticket-window wear, eave drain |
| assets/models/districts/market_walk.glb | patched canopies, cable drops |
| assets/models/props/house_v0.glb | timber joinery, zinc seams |
| assets/models/props/house_v1.glb | timber joinery, rust repairs |
| assets/models/props/house_v2.glb | timber joinery, eave wear |
| assets/models/props/house_v3.glb | timber joinery, patchwork |
| assets/models/props/loudspeaker_tower.glb | conduit, junction box and bands |
| assets/models/props/pump_house.glb | conduit, matching flood witness |
| assets/models/props/school.glb | facade shading and rainwater drainage |
| assets/models/props/spirit_house.glb | gilded carved trim and offerings |
| assets/models/props/stilt_house.glb | knee braces, weathered piles |
| assets/models/props/temple.glb | bargeboards, finial details |

Baseline complete. Inspected actual imported world and local face bounds in Blender 5.2.2. Mali faces +Y (canopy edge Y 1.81, Z 2.54), timber houses +Y (roof half runs 2.70/3.05/2.40/2.80, floor 1.70); booth, school, pump and sanctuaries face −Y. Market stalls have separate rotated local frames and 16 child contacts, including six identically named FrontApproach nodes. Blender renames duplicates on import; append a detail primitive to the original GLB rather than round-trip names and embedded images. School and temple roofs extend past nominal pitches: use measured eaves 3.316 and 3.737. Tower legs ±0.30. Shrine pedestal width 0.13.

## 2. Fitted geometry and export

Implemented fitted variant recipes and shared painted mesh. Counter stock augments original groceries rather than deleting the source. Added price marks, not translated lettering. The export routine combines one selected Blender detail mesh with the original embedded source.

Step 2 complete: build exit 0. 13 masters, 13 GLBs, 15 frames. All source node JSON, original binary prefixes, Blender transforms and detail triangle and color checks passed.

## 3. Review and corrections
First preview: near-black shadow under Mali and house eaves; identical repair widths; isolated shrine rails and roof ornaments inherited from source; school pennant lacks connection. Adjust render-only fill and lamp, vary repairs, add fitted supports, add missing side detail then rerun the same command.

Second full run exit 0. Preview now shows the Thai sign and doorway, high-water marks, taller shrine base and joined eaves, painted temple windows and a tethered flag. Next: the v1 lean-to's two source supports end 0.475 m below its roof; bridge those, close the open school gable ends and bring stitched cloth repairs out to the existing market hems. Run the same build command.

## 4. Final Blender verification — PASS, owner review pending

Only `art/places` contains changes. Use the command at the top to regenerate all candidates. Blender uses its normal glTF importer/exporter; `python` on PATH must provide Pillow, with Arial installed for the sheet. The preview lights and cameras are added only after candidate reimport, never saved to masters or exports. All detail uses one vertex-colour material per model; overlays use no extra image maps. Original surfaces, UVs and embedded texture bytes remain untouched.

Third plan build exited 0. Reimported each candidate into a clean scene. Inspected the 1800 × 2420 Pillow sheet of 13 exteriors plus shopfront and aisle (Cycles CPU, two samples); corrected lean-to, gables and awning hems are present. Dimensions are candidate world extents in Blender XYZ, metres. Transforms count original objects checked at 1e-5 tolerance; triangle counts cover additions only.

| Stem | Actual changes | Extents | Transforms | Added triangles |
|---|---|---|---:|---:|
| mali_house | Canopy braces and gutter, roof ribs, cable and meter, counter goods and matching 0.67 m witness | 6.276, 11.06, 7.986 | 9 | 2208 |
| landing_booth | Window knees, ticket tray, worn sill, gutter and soaked posts | 2.844, 2.316, 3.109 | 2 | 972 |
| market_walk | Six local cable and pendant fits, patched valances and radio gutter | 17.77, 22.85, 5.324 | 23 | 2116 |
| house_v0 | Oxide repair and pinned braces | 6.366, 8.228, 5.556 | 1 | 1796 |
| house_v1 | Tall bridged lean-to supports, teal roof repair and meter | 8.135, 9.07, 5.507 | 1 | 2196 |
| house_v2 | Short rust repair and woven blind | 5.566, 7.334, 5.604 | 1 | 1832 |
| house_v3 | Long zinc patch and meter | 6.666, 8.475, 5.456 | 1 | 2040 |
| stilt_house | Ochre patch, shortened blind, submerged pile bands | 6.366, 8.228, 5.556 | 1 | 1868 |
| pump_house | Ribbed sheets, louvres, meter, conduit, 0.67 m witness | 3.3, 3.956, 2.67 | 3 | 1868 |
| school | Vent slats, boarded gables, downspout, tethered tricolour | 11.025, 7.355, 5.755 | 6 | 2404 |
| spirit_house | Plinth and roof extensions, garland, trim and incense | 0.905, 0.905, 2.43 | 4 | 1092 |
| temple | Stepped bargeboards, gold flames, side windows, portal, tide line | 7.638, 7.625, 6.15 | 4 | 3072 |
| loudspeaker_tower | Ladder, feed loop, horn collars, inspection box and mast shoes | 1.14, 1.118, 7.536 | 2 | 1596 |

Limitations: untouched engine collision proxies; added trim may extend slightly beyond visual bounds. One extra scene-root mesh per candidate; check runtime hierarchy, draw calls and visibility before swapping. Market additions are batched in district space, not independently movable stall children. Shelf cartons remain, with worn labels and three supplementary counter silhouettes. No engine, performance, localization or gameplay sign-off. Next step is owner review, not integration. No graph rebuild here because it writes outside the assigned folder.
Ledger check passed with python art/places/ledger.py. The paper slot remains 6. The shader projection and upward-facing mask matched at all 72 indexed corners, including 12 page-top corners. Thai legibility and hide/show still need runtime review after approval.
