# MONSOON | Art review

Start with [five matched shots](comparisons/heroes.png), [the market](market/preview.png) and [character fittings](outskirts/gear.png). Each image is a Blender study. The game still uses its original files.

## Decisions for the art pass

| Review | What changed | What to check |
|---|---|---|
| [Mali in two poses](people/shoulders.png) | Collar, apron and fitted clothing. 18,090 to 21,222 triangles. | The right column shows a [21,270 triangle refit](people/alternatives/mali-pocket.glb). It closes the crown, covers the elbow and seats the pencil in the raised pocket. Prefer this for further review. Wrist seams remain visible. |
| [Hauler](spirits/preview.png) | Hat, sash and rope. 15,840 to 17,460 triangles. | Does the rope stay readable against the body? Attack timing remains untested. |
| [Stepsire trial](spirits/stepsire.png) | Left column shows the staged 56,816. Right shows the separate [22,069 triangle option](spirits/alternatives/stepsire-near.glb). | Prefer the reduced version for chamber testing. Inspect fingers, cutter, hair and shoulder roots. Both still use 11 primitives. [First attempt rejected](spirits/stepsire-rejected.png). |
| [Recorder](comparisons/reel_recorder-after.png) | Transport details and grip wrap. 53 to 62 primitives. | Static grip passes. Check close-up readability before batching fixed trim. Keep reels, keys and lid independent. |
| [Grocery](places/preview.png) | Joinery and flood wear. Ledger paper retained on counter surface 6. | Confirm whether the weathering is strong enough. Thai text must remain a runtime projection. |
| [Market boat](comparisons/boat_hull-after.png) | A checked cloth over the middle seat adds 240 triangles. | Look at hem weight and the seat contact. |
| [Fish trap](market/trap-review.png) | Proposed 30 cm bound bamboo trap replaces a 9 cm spring jaw in the study, following quest text. | Decide whether the larger pickup and silhouette work. Check clearance before adoption. |
| [Villager gear](outskirts/gear.png) | Three head treatments fitted across four bodies plus two basket views. | Field hat shadows obscure eyes. Inspect rear strap and arm motion. The basket sits 175 mm farther forward in the study. |

## Other comparisons

- [Chamber comparison](chamber/comparison.png). Left is the close version. The right version uses simpler bindings for distance. Total geometry falls from 33,529 to 25,033 triangles, with all four markers and 26 bundle contacts preserved. Both have 55 primitives.
- [Flower study](market/alternatives/buds.png) and [batched flowers](market/alternatives/flowers.png). [Four more matched views](market/alternatives/props.png) compare the bananas, goods bag, kite and woven basket. The five static prop options reduce combined primitives from 127 to 36. They retain world geometry and materials but change child node names. Keep them separate until the loading paths are tested.

- [Chamber shelf](chamber/shelf-front.png) and [candle clearance](chamber/shelf-detail.png). Each bundle has at least six supported corners, and its base center sits inside the support polygon. The isolated render hides the room shell and floor.

- Entrance from the [street](hardware/alternatives/street.png) and [inside](hardware/alternatives/inside.png). The lighter option retains 18 linked slats and reduces 55 primitives to 29. The tongue clears the stationary keeper over 127 mm of travel.

- [Sluice and bell](hardware/alternatives/comparison.png) show the initial candidates on the left and lighter options on the right. The chain is slimmer. The bell keeps the flared rim. Motion checks cover the bell shell and wheel rim against fixed supports. The chain is shown with the gate closed.
- [Receipt fit](kit/alternatives/receipt.png) uses a temporary blank proxy. The revised sack meets its underside across all 121 samples. Only the sack and socket are exported.

- [Finger openings](people/alternatives/fingers-before.png) and [closed tips](people/alternatives/fingers-after.png). The [pointed thumb](people/alternatives/thumb-before.png) on villager B also has a [new profile](people/alternatives/thumb-after.png). [Revised motion report](people/pose-options.json) covers the latest eight cast choices.
- [Continuous basket webbing](outskirts/webbing.png) reduces the sampled gap to 1.01 to 4.54 mm. The loop remains fixed in body space. Check the space beside the arm before adopting it.
- [Rail](kit/alternatives/rail.png) drops from 1,776 triangles to 496 and retains both post origins. [Scale](kit/alternatives/scale.png) drops from 37 to eight primitives. Pointer rotation and plate travel passed independently.


- [Crown repairs](people/alternatives/crowns.png) close an inherited opening on all eight characters. [Hauler warning and sweep](spirits/attack.png) illustrate three poses from the procedural motion. The curve uses a plain studio material.
- [Revised tape path](tools/alternatives/transport.png) cleared 85 motion samples and the 630 grip rays. The first staged version intersects both rotating spool shoulders.
- [Lamp](hardware/sign_lamp.png) and [pump station](hardware/pump_pipes.png). The pump reuses the existing vertical intake. The valve is separate from the fixed pipes.


- [Water stations](outskirts/dipper.png) reuse one jar at two sizes. [Schoolyard](outskirts/yard.png) shows the new braces, noticeboard, ball and pennants. The [lighter poster](outskirts/alternatives/school_poster.png) uses 634 triangles, down from 952. All 432 sampled pigment assignments match.
- [Basket movement](outskirts/sling.png). The first study clips the player for five frames. The [new option](outskirts/alternatives/carry_basket.glb) clears both characters through Walk, but the shoulder loop reads stiff and leaves up to 9 mm of sampled clearance.
- [Tree layouts](market/alternatives/tree.png). Both alternatives preserve individual material colours and use five primitives per tree. The market version keeps one mesh per material for tints. The distant version puts all five surfaces in the first mesh because the treeline reads only that mesh. These options intentionally change node names.
- [Palm comparison](market/alternatives/palms.png). The fourth image uses a colour gradient on six surfaces. Prefer it over the third image with hard pale tips. At equal scale v1 is taller and straighter than v0.


- [School sign](outskirts/school_plate.png) and [children’s kite drawings](outskirts/school_poster.png). The blank enamel face fits the existing green board. Check lettering contrast under the eave after approval.

- [Baskets](market/basket-review.png), [offerings](market/incense-review.png), [bananas](market/bananas-review.png), [produce](market/chilis-review.png) and [freight](market/cc0_crate-review.png). Basket geometry fell from 1,228 triangles to 460, still across 15 primitives.
- [Palms](market/palm_v0-review.png), [bamboo](market/cc0_bamboo-review.png) and [trees](market/tree_v0-review.png). Soften the cream tips on palm_v2. Compare the first two silhouettes at distance. Tree variants still have 88, 68 and 101 primitives.
- [Equipment](tools/preview.png), [mechanisms](hardware/sheet.png), [latch](hardware/latch.png), [sluice](hardware/sluice.png), [bell](hardware/bell.png), [service chamber](chamber/preview.png), [pier kit](kit/preview.png), [animals](outskirts/preview.png) and [field dressing](outskirts/grounds.png).

## Evidence and limits

[Source contracts](coverage.md) cover 68 distinct paths. The [Blender inventory](stage.md) also includes 51 procedural candidates. Separate alternatives are listed at the bottom of the inventory and excluded from both counts. Mesh primitives do not predict final runtime draw calls.

All eight cast rigs matched the original 19 joint transforms over 171 frames per rig in [three actions](people/pose-report.json). The [recorder fixture](tools/contact.py) passed 630 rays over 20 patches. The [ledger check](places/ledger.py) matched all 72 projected corners, including 12 upward-facing corners. Runtime text, moving attachments, collision, performance and final art approval remain open.

Continue from [NEXT](NEXT.md). Keep review work separate from the live game.

## Opening room option

[Original and reduced pillow](tools/alternatives/linen.png) from left to right. Room cost falls from 30,084 to 29,422 triangles. The upper edge looks flatter. The phone, lettering and radio retain their geometry.
Both pillows meet the mattress at 1,620 of 1,632 samples. Only part of the pillow falls inside the wide landscape frame. It falls outside portrait. The option saves 2.2% of room triangles.
Keep the telephone winding intact. In the opening scene, even the original recorder intersects the woven cloth. A straight 8 mm lift leaves one guard 6.82 mm above the cloth. Reject it.

[Recorder placement study](tools/alternatives/placement.png) shows original placement on the left and the tilted 4.64 mm lift on the right. Both guards come within 0.22 mm of the cloth. The alternative recorder clears 256 scripted poses against the room, cloth, fringe, tapes and packet. The plate stays in frame in these landscape studies. The desk view is too distant to judge lettering. The [portrait view](tools/alternatives/portrait-after.png) keeps the Thai name inside the right edge by 17 pixels, although both sides of the case crop. These are Blender studies. Engine motion remains unverified.
The engraving sits flush at the centre and both screws. Keep the original attachment. [Desk comparison](tools/alternatives/desk-fit.png) shows the staged placement on the left and the proposed fit on the right. Both tapes float 1 mm and both packet states float 4.10 mm before adjustment. The trial lowers the tapes and tilts the packet 4 mm nearer the viewer to seat its third contact on flat wood. The fitted recorder cleared all 256 sampled pickup poses with the revised desk placements (Blender -P art/tools/pickup.py -- --desk-fit).
