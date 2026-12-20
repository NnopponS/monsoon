# Market TTD

Owner scope: art/market candidates, baseline 5417815. No Godot launches, live asset replacement or overwriting originals.

## Initial plan and baseline

Build 23 market/flora candidates from assets/models/flora/*.glb and the remaining 17 props under assets/models/props. Preserve source transforms, pivots and scale. Fit details by stem, group by material, save editable masters and GLBs, reopen each export, render and assemble preview.png. No technical check implies art approval.

The inherited probe.log covers 23/23 sources in Blender 5.2.2. The prior handoff reported the generator in progress, no builds or reviews. The referenced build.py was absent on disk. Recovered by creating a single-stem builder. It first supported boat_hull and candle and now covers all 23 stems. Each stem JSON records triangle and primitive counts and world bounds in metres. A fresh build needs matching comparison metadata. Existing masters or exports stop the builder.

## M01 | assets/models/props/boat_hull.glb

Measured the middle seat at Z .681, Y .425–.675 and hull origin Z .290. Paint bands and rope already existed. Added a checked work cloth supported on the seat with darker hanging hem and packed texture. Reimport preserved the drive, original transforms and bounds. Bench samples cleared the seat and floor. 5396 → 5636 triangles, 13 → 14 primitives. Reviewed [before](../comparisons/boat_hull-before.png) and [after](../comparisons/boat_hull-after.png). Extra surface cost and underside contact need review. A repeat build correctly refused the existing master.

## M02 | assets/models/props/candle.glb

Source 260/8, eight objects. The first vertex edit passed structural checks but folded the cap over the pool. Archived that trial outside the project. Rebuilt the rim with concentric rings and three tapered wax trails, lowered the wick and pool, tinted the wax to match the yellow votive in src/props.gd. Reimport 510/8, original parents and transforms retained. Base remains Z 0, top .1121 → .1087 m. Reviewed [before](../comparisons/candle-before.png) and [after](../comparisons/candle-after.png). The pool is now visible. No flame or game state baked. Pickup readability in play untested.

Both used build.py with one stem per invocation. For review from the repository root use

~~~powershell
& 'C:/Program Files/Blender Foundation/Blender 5.2/blender.exe' -b -t 3 --python-exit-code 1 -P art/compare.py -- after candle
~~~

At M02 there were 21 open rows. See M23c below for current results.
Verification follow-up. Reopened both Blender masters (8 candle objects, 3 boat objects) and checked used file images were packed. Queue matched all 21 open rows. Live asset integrity checks clean.

## M03–M23 parallel source inspection
Baseline 47/68. Basket at src/khlong_tan.gd:265–270 uses the source scale. Separate SWE-2.1 Max work logs are reed-TTD.md, offer-TTD.md, food-TTD.md, cargo-TTD.md and flora-TTD.md. Parent owns rendering, registration, builds and review. Do not run another generator against these stems until outputs are reconciled.

- palm_v0 baseline rendered. See ../comparisons/palm_v0-before.png, framing 11.3618 m.

- palm_v1 baseline rendered. See ../comparisons/palm_v1-before.png, framing 12.4324 m.

- palm_v2 baseline rendered. See ../comparisons/palm_v2-before.png, framing 12.0607 m.

- tree_v0 baseline rendered. See ../comparisons/tree_v0-before.png, framing 11.1641 m.

- tree_v1 baseline rendered. See ../comparisons/tree_v1-before.png, framing 11.1651 m.

- tree_v2 baseline rendered. See ../comparisons/tree_v2-before.png, framing 14.1137 m.

- bananas baseline rendered. See ../comparisons/bananas-before.png, framing 0.1918 m.

- basket baseline rendered. See ../comparisons/basket-before.png, framing 0.1949 m.

- cc0_bamboo baseline rendered. See ../comparisons/cc0_bamboo-before.png, framing 5.2549 m.

- cc0_bambooleaf baseline rendered. See ../comparisons/cc0_bambooleaf-before.png, framing 2.8289 m.

- cc0_barrel baseline rendered. See ../comparisons/cc0_barrel-before.png, framing 1.2351 m.

- cc0_cart baseline rendered. See ../comparisons/cc0_cart-before.png, framing 1.9830 m.

- cc0_crate baseline rendered. See ../comparisons/cc0_crate-before.png, framing 0.9326 m.

- chilis baseline rendered. See ../comparisons/chilis-before.png, framing 0.3144 m.

- driedfish baseline rendered. See ../comparisons/driedfish-before.png, framing 0.3302 m.

- flowers baseline rendered. See ../comparisons/flowers-before.png, framing 0.1973 m.

- goods_bag baseline rendered. See ../comparisons/goods_bag-before.png, framing 0.1805 m.

- herbs baseline rendered. See ../comparisons/herbs-before.png, framing 0.1719 m.

- incense baseline rendered. See ../comparisons/incense-before.png, framing 0.1585 m.

- kite baseline rendered. See ../comparisons/kite-before.png, framing 0.7041 m.

- trap baseline rendered. See ../comparisons/trap-before.png, framing 0.1505 m.
Baseline sheet inspected. Basket is capped, trap is a spring jaw on a board. Test lid continuity and jaw clearance. Do not add a funnel. Source trees already show detached leaf islands.
M04a amendment supersedes jaw proposal. src/props.gd:194–217 specifically calls for a 30 cm lob with black thread. src/main.gd:526,2294–2305 and SQ-pots confirm this. Live GLB is 9 cm iron trap, one base node, no images. Parent owns lob.py override. Preserve base node and identity, record deliberate bounds change. Compare both at same scale and add a full-frame shot because old framing clips the taller story prop.

- trap | Imported trap.glb, 1 original nodes. Starting fitted edit.

- trap | Master saved and GLB exported. Pending fresh import checks.

- trap | Reimport passed. Triangles/primitives (472, 2) to (546, 3). Visual review pending.
M04c trap-review.png inspected. 546 triangles, 3 primitives. Open funnel and black wraps visible. Matched variant framed to taller lob, source baseline retained. Verify pickup placement for wider base after approval. 48/68.

- bananas | Trial passed (680, 34). Final build and visual check pending.

- chilis | Trial failed ValueError chilis string contact broken: curved top is 0.07640 m from line

- driedfish | Trial failed ValueError largest driedfish component is too small to be the fish

- herbs | Trial failed ValueError herbs dimension axis 1 is 0.03532 m, expected 0.08500 m

- bananas | Imported bananas.glb, 34 original nodes. Starting fitted edit.

- bananas | Master saved and GLB exported. Pending fresh import checks.

- bananas | Reimport passed. Triangles/primitives (680, 34) to (680, 34). Visual review pending.
M09c bananas-review.png shows clear ripeness differences and unchanged 680/34. Source segmented fingers show tiny seams at joints even though tip-distance checks pass. Consider fitting end vertices before owner signoff. M10–12 failed isolated trial. Need geometry groups joined across split normals, actual world bounds and distance to the string segment rather than its end vertices.

- chilis | Trial passed (152, 3). Final build and visual check pending.

- driedfish | Trial passed (380, 3). Final build and visual check pending.

- herbs | Trial failed AssertionError 

- herbs | Trial passed (572, 3). Final build and visual check pending.

- chilis | Imported chilis.glb, 1 original nodes. Starting fitted edit.

- chilis | Master saved and GLB exported. Pending fresh import checks.

- chilis | Reimport passed. Triangles/primitives (152, 3) to (152, 3). Visual review pending.

- driedfish | Imported driedfish.glb, 1 original nodes. Starting fitted edit.

- driedfish | Master saved and GLB exported. Pending fresh import checks.

- driedfish | Reimport passed. Triangles/primitives (380, 3) to (380, 3). Visual review pending.

- herbs | Imported herbs.glb, 1 original nodes. Starting fitted edit.

- herbs | Master saved and GLB exported. Pending fresh import checks.

- herbs | Reimport passed. Triangles/primitives (572, 3) to (572, 3). Visual review pending.
M10c–12c chilis-review.png inspected. All seven chili tops now meet the vertical cord. Four fish tails taper, though fish remain too blank at medium distance. Herb leaves fan separately over a fixed tie. No triangle or primitive increases. 52/68. Next refine fish features and banana joint seams.

- basket | Trial failed ValueError basket: expected 2316 vertices, found 2360

- goods_bag | Trial failed ValueError goods_bag: expected 516 vertices, found 610

- basket | Trial passed (1228, 15). Final build and visual check pending.

- goods_bag | Trial passed (368, 14). Final build and visual check pending.

- basket | Imported basket.glb, 15 original nodes. Starting fitted edit.

- basket | Master saved and GLB exported. Pending fresh import checks.

- basket | Reimport passed. Triangles/primitives (1228, 15) to (1228, 15). Visual review pending.

- goods_bag | Imported goods_bag.glb, 14 original nodes. Starting fitted edit.

- goods_bag | Master saved and GLB exported. Pending fresh import checks.

- goods_bag | Reimport passed. Triangles/primitives (272, 14) to (368, 14). Visual review pending.
M03c M05c inspected basket-review.png. Source has a named rim distinct from course.004. The first edit hit the course, the lid still reads solid and the sack ribs protrude. Refit the actual lid, add woven UVs, simplify eight ribs and seat the fabric folds.

- basket | Trial passed (460, 15). Final build and visual check pending.

- goods_bag | Trial passed (368, 14). Final build and visual check pending.

- basket | Imported basket.glb, 15 original nodes. Starting fitted edit.

- basket | Master saved and GLB exported. Pending fresh import checks.

- basket | Reimport passed. Triangles/primitives (1228, 15) to (460, 15). Visual review pending.

- incense | Trial failed ValueError incense base moved: -0.000000

- flowers | Trial passed (852, 77). Final build and visual check pending.

- kite | Trial failed ValueError kite seam_repair faces missing

- goods_bag | Imported goods_bag.glb, 14 original nodes. Starting fitted edit.

- goods_bag | Master saved and GLB exported. Pending fresh import checks.

- goods_bag | Reimport passed. Triangles/primitives (272, 14) to (368, 14). Visual review pending.

- incense | Trial passed (316, 4). Final build and visual check pending.

- flowers | Trial failed AssertionError 

- kite | Trial passed (818, 21). Final build and visual check pending.

- flowers | Trial failed AssertionError (0, 18, [3.0, 3.0, 3.0, 3.0, 3.0, 3.0])

- flowers | Trial passed (852, 43). Final build and visual check pending.

- incense | Imported incense.glb, 1 original nodes. Starting fitted edit.

- incense | Master saved and GLB exported. Pending fresh import checks.

- incense | Reimport passed. Triangles/primitives (316, 3) to (316, 4). Visual review pending.

- flowers | Imported flowers.glb, 43 original nodes. Starting fitted edit.

- flowers | Master saved and GLB exported. Pending fresh import checks.

- cc0_crate | Trial failed ValueError cc0_crate: vertex count changed 1182 -> 1198

- cc0_barrel | Trial failed ValueError cc0_barrel: vertex count changed 1721 -> 1731

- cc0_cart | Trial failed ValueError cc0_cart: vertex count changed 3621 -> 3629

- flowers | Reimport passed. Triangles/primitives (852, 43) to (852, 43). Visual review pending.

- kite | Imported kite.glb, 18 original nodes. Starting fitted edit.

- kite | Master saved and GLB exported. Pending fresh import checks.

- kite | Reimport passed. Triangles/primitives (920, 18) to (818, 21). Visual review pending.

- cc0_crate | Trial failed ValueError cc0_crate: RootNode parent was not preserved

- cc0_barrel | Trial failed ValueError cc0_barrel: RootNode parent was not preserved

- cc0_cart | Trial failed ValueError cc0_cart: RootNode parent was not preserved

- cc0_crate | Trial passed (784, 1). Final build and visual check pending.

- cc0_barrel | Trial failed ValueError cc0_barrel: pale hoop colour was swallowed by the waterline

- cc0_cart | Trial failed ValueError cc0_cart: not enough bed-board vertices to inspect the load sag

- cc0_crate | Trial failed IndentationError unexpected indent (freight.py, line 208)

- cc0_barrel | Trial failed IndentationError unexpected indent (freight.py, line 208)

- cc0_cart | Trial failed IndentationError unexpected indent (freight.py, line 208)

- cc0_crate | Trial passed (784, 1). Final build and visual check pending.

- cc0_barrel | Trial passed (1312, 1). Final build and visual check pending.

- cc0_cart | Trial failed ValueError cc0_cart: cargo-bed scuffing did not survive GLB reimport

- cc0_cart | Trial passed (2659, 1). Final build and visual check pending.

- cc0_crate | Imported cc0_crate.glb, 2 original nodes. Starting fitted edit.

- cc0_crate | Master saved and GLB exported. Pending fresh import checks.

- cc0_crate | Reimport passed. Triangles/primitives (784, 1) to (784, 1). Visual review pending.

- cc0_barrel | Imported cc0_barrel.glb, 2 original nodes. Starting fitted edit.

- cc0_barrel | Master saved and GLB exported. Pending fresh import checks.

- cc0_barrel | Reimport passed. Triangles/primitives (1312, 1) to (1312, 1). Visual review pending.

- cc0_cart | Imported cc0_cart.glb, 2 original nodes. Starting fitted edit.

- cc0_cart | Master saved and GLB exported. Pending fresh import checks.
M03d basket reviewed. Packed 256 px weave and eight fitted ribs cut 1228 → 460 triangles with original 15 primitives. M05d neck now gathered, 368/14, low protruding folds need adjustment.
M06–08c incense-review.png shows detached incense ends and upright garland cords despite trial checks. Seat each tip on its measured stick, bridge bud ends and verify actual contact. Kite folded diamond and patch now meet the tail with correct facing. Adjusted the vertical paper plane, preserved all 18 named nodes. Flower first trial 77 primitives, explicit vertex paint brought it back to 43. 
M13–15b cargo corrections. RootNode and mesh are siblings, vertex splits differ after GLB export. Compare triangle counts and measured world coordinates instead. Hoop colours in linear values and actual cart board ends used for verification.

- cc0_cart | Reimport passed. Triangles/primitives (2659, 1) to (2659, 1). Visual review pending.

- incense | Trial passed (316, 4). Final build and visual check pending.

- flowers | Trial failed AssertionError 

- goods_bag | Trial passed (368, 14). Final build and visual check pending.

- flowers | Trial passed (852, 43). Final build and visual check pending.

- incense | Imported incense.glb, 1 original nodes. Starting fitted edit.

- incense | Master saved and GLB exported. Pending fresh import checks.

- incense | Reimport passed. Triangles/primitives (316, 3) to (316, 4). Visual review pending.

- flowers | Imported flowers.glb, 43 original nodes. Starting fitted edit.

- flowers | Master saved and GLB exported. Pending fresh import checks.
M13–15c inspected cc0_crate-review.png. Waterline and neutral barrel hoops clear. Cart wheels remain grounded. Cart and crate wear subtle, review at game distance. All three retain one primitive each. M05–07d fitting revised caps and cord after checking per-part world points. Rebuild approved only in staged folder after backing up first revision.

- flowers | Reimport passed. Triangles/primitives (852, 43) to (852, 43). Visual review pending.

- goods_bag | Imported goods_bag.glb, 14 original nodes. Starting fitted edit.

- goods_bag | Master saved and GLB exported. Pending fresh import checks.

- goods_bag | Reimport passed. Triangles/primitives (272, 14) to (368, 14). Visual review pending.
M05–07d reimport passed. Garland ropes now reach both tail buds, caps meet the nine shafts. Coverage 60/68. Remaining M16–23. No owner approval yet.
M21–23a imported tree_v0. Trunk Cone, Cone.001, bark2 branches. Leaf nodes have zero origins despite spread canopies. Use world-space mesh centres. Fit supports to leaf islands without adding material primitives or moving root transforms. Preserve original leaf UVs. M16–20 inspect real frond geometry while SWE authors its module.

- bananas | Trial passed (680, 34). Final build and visual check pending.

- basket | Trial passed (460, 15). Final build and visual check pending.

- goods_bag | Trial passed (368, 14). Final build and visual check pending.
M09d use revised world-space finger tone ordering. Fit mating end planes an extra 4 percent. Isolated banana test passed, rebuild and inspect seams.

- bananas | Imported bananas.glb, 34 original nodes. Starting fitted edit.

- bananas | Master saved and GLB exported. Pending fresh import checks.

- bananas | Reimport passed. Triangles/primitives (680, 34) to (680, 34). Visual review pending.

- tree_v0 | Trial failed AssertionError 0.2537026191706706

- tree_v1 | Trial passed (1768, 68). Final build and visual check pending.

- tree_v2 | Trial passed (2616, 101). Final build and visual check pending.

- tree_v0 | Trial passed (2288, 88). Final build and visual check pending.

- tree_v1 | Trial passed (1768, 68). Final build and visual check pending.

- tree_v2 | Trial passed (2624, 101). Final build and visual check pending.

- tree_v0 | Imported tree_v0.glb, 88 original nodes. Starting fitted edit.

- tree_v0 | Master saved and GLB exported. Pending fresh import checks.

- tree_v0 | Reimport passed. Triangles/primitives (1744, 88) to (2288, 88). Visual review pending.

- tree_v1 | Imported tree_v1.glb, 68 original nodes. Starting fitted edit.

- tree_v1 | Master saved and GLB exported. Pending fresh import checks.

- tree_v1 | Reimport passed. Triangles/primitives (1352, 68) to (1768, 68). Visual review pending.

- tree_v2 | Imported tree_v2.glb, 101 original nodes. Starting fitted edit.

- tree_v2 | Master saved and GLB exported. Pending fresh import checks.

- tree_v2 | Reimport passed. Triangles/primitives (2000, 101) to (2624, 101). Visual review pending.
M16–20b resume. All three tree pairs and renders present. SWE flora.py received. Run trial.py for the two bamboo assets and three palms in a temporary directory.

- cc0_bamboo | Trial failed ValueError cc0_bamboo: RootNode parent was not preserved

- cc0_bambooleaf | Trial failed ValueError cc0_bambooleaf: RootNode parent was not preserved

- palm_v0 | Trial failed ValueError palm_v0 vertex count 8869, expected 8745

- palm_v1 | Trial failed ValueError palm_v1 vertex count 8569, expected 7515

- palm_v2 | Trial failed ValueError palm_v2 vertex count 8053, expected 7815

- cc0_bamboo | Trial passed (644, 1). Final build and visual check pending.

- cc0_bambooleaf | Trial failed ValueError cc0_bambooleaf: sun/shadow tip groups missing after reimport

- palm_v0 | Trial passed (6996, 6). Final build and visual check pending.

- palm_v1 | Trial passed (6068, 6). Final build and visual check pending.

- palm_v2 | Trial passed (6208, 8). Final build and visual check pending.

- cc0_bambooleaf | Trial failed ValueError cc0_bambooleaf: sun/shadow tip groups missing after reimport

- palm_v0 | Imported palm_v0.glb, 1 original nodes. Starting fitted edit.

- palm_v0 | Master saved and GLB exported. Pending fresh import checks.

- palm_v0 | Reimport passed. Triangles/primitives (6996, 6) to (6996, 6). Visual review pending.

- palm_v1 | Imported palm_v1.glb, 1 original nodes. Starting fitted edit.

- palm_v1 | Master saved and GLB exported. Pending fresh import checks.

- palm_v1 | Reimport passed. Triangles/primitives (6068, 6) to (6068, 6). Visual review pending.

- palm_v2 | Imported palm_v2.glb, 1 original nodes. Starting fitted edit.

- palm_v2 | Master saved and GLB exported. Pending fresh import checks.

- cc0_bambooleaf | Trial passed (82, 1). Final build and visual check pending.

- palm_v2 | Reimport passed. Triangles/primitives (6208, 6) to (6208, 8). Visual review pending.

- cc0_bamboo | Imported cc0_bamboo.glb, 2 original nodes. Starting fitted edit.

- cc0_bamboo | Master saved and GLB exported. Pending fresh import checks.

- cc0_bamboo | Reimport passed. Triangles/primitives (644, 1) to (644, 1). Visual review pending.

- cc0_bambooleaf | Imported cc0_bambooleaf.glb, 2 original nodes. Starting fitted edit.

- cc0_bambooleaf | Master saved and GLB exported. Pending fresh import checks.

- cc0_bambooleaf | Reimport passed. Triangles/primitives (82, 1) to (82, 1). Visual review pending.

- basket | Trial passed (460, 15). Temporary export only. See coverage.md for staged files.

- trap | Trial passed (546, 3). Temporary export only. See coverage.md for staged files.

- goods_bag | Trial passed (368, 14). Temporary export only. See coverage.md for staged files.

- incense | Trial passed (316, 4). Temporary export only. See coverage.md for staged files.

- flowers | Trial passed (852, 43). Temporary export only. See coverage.md for staged files.

- kite | Trial passed (818, 21). Temporary export only. See coverage.md for staged files.

- bananas | Trial passed (680, 34). Temporary export only. See coverage.md for staged files.

- chilis | Trial passed (152, 3). Temporary export only. See coverage.md for staged files.

- driedfish | Trial passed (380, 3). Temporary export only. See coverage.md for staged files.

- herbs | Trial passed (572, 3). Temporary export only. See coverage.md for staged files.

- cc0_crate | Trial passed (784, 1). Temporary export only. See coverage.md for staged files.

- cc0_barrel | Trial passed (1312, 1). Temporary export only. See coverage.md for staged files.

- cc0_cart | Trial passed (2659, 1). Temporary export only. See coverage.md for staged files.

- cc0_bamboo | Trial passed (644, 1). Temporary export only. See coverage.md for staged files.

- cc0_bambooleaf | Trial passed (82, 1). Temporary export only. See coverage.md for staged files.

- palm_v0 | Trial passed (6996, 6). Temporary export only. See coverage.md for staged files.

- palm_v1 | Trial passed (6068, 6). Temporary export only. See coverage.md for staged files.

- palm_v2 | Trial passed (6208, 8). Temporary export only. See coverage.md for staged files.

- tree_v0 | Trial passed (2288, 88). Temporary export only. See coverage.md for staged files.

- tree_v1 | Trial passed (1768, 68). Temporary export only. See coverage.md for staged files.

- tree_v2 | Trial passed (2624, 101). Temporary export only. See coverage.md for staged files.

## M23c | Group review and reconciliation

23 pairs staged. Reviewed palm_v0-review.png, cc0_bamboo-review.png and tree_v0-review.png. Both bamboo meshes kept source triangle and primitive counts. Light and shade now separate on the blade. Palm v0/v1 differences read weakly at distance. Palm v2 has abrupt cream tips and two extra primitives. Try a softer transition on a copy. Broadleaf supports measured about 11 mm from leaf centres in trials. The verifier rejects gaps of 150 mm or more. Tree v0/v1/v2 still cost 88/68/101 primitives.

Rebuilt preview.png with python art/market/sheet.py. The 21 registered edits all passed isolated author, export and fresh import again after reconciling the five SWE drafts. Use build.GROUPS for ownership. Historical drafts are superseded. No master overwritten. Next compare foliage in a neutral distance strip before any material consolidation.
V02a. src/khlong_tan.gd:1268-1286 tints only surface 0 per mesh. src/outskirts.gd:432-450 takes just the first mesh, ignoring node transforms. The first mesh on v0 is a transformed Cone. Test five single-material meshes for market and one identity mesh with five surfaces for distant use. Preserve world-space positions, UVs and material colors. Keep both outside the named-node contract set.
V02b-c. layout.py -- tree_v1 then -- tree_v0 tree_v2 produced six independent alternatives. All original material dictionaries match, every evaluated corner has a one-to-one position and UV match by material, maximum position delta 0.00000152 m. 88/68/101 primitives become five each. Matched tree_v1 views in alternatives/tree.png. These change node names by design. Use only with reviewed loaders. Distant variants preserve all five surfaces inside the first mesh. No draw-call claim.
V01a. Palm leaf base green is 0.00942 linear, sun tip 0.45. Dark leaf green 0.005 versus 0.36. Test a continuous colour falloff on outer foliage. Preserve six surfaces and compare from identical bounds.
V01b-c. fronds.py exported 6,208 triangles and six primitives. Leaf green ranges 0.00913 to 0.03434 across 29 reimported levels. Compare alternatives/palms.png. V1 is taller and straighter at matched scale. The fourth frame reads more naturally without cream blocks. Test vertex colour handling on device after approval.
M24a. src/props.gd:5-21 adds flowers and kite to the item root. src/khlong_tan.gd:243-270 transforms the root of each hanging bunch and basket. Neither path here addresses individual buds or fingers. Preserve world coordinates, material assignments, colour layers and UV splits on alternatives only.
M24b-c. Blender -P art/market/static_props.py -- flowers bananas goods_bag kite basket. Combined 127 to 36 primitives. Per material, checked positions, normals, UV and colour values after export. Basket image bytes and texture entries match. Inspected the paired flower images. Compare the four others next. These intentionally merge child names. Preserve staged originals.
M25. Blender -P art/market/static_props.py -- render bananas goods_bag kite basket. See alternatives/props.png. Matched RGB images differed by at most three levels on bananas and one on each remaining model. No visible seam or cord shift in the tested view.
