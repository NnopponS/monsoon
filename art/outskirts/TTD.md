# Outskirts

O01a chicken and O02a soi dog. Read src/outskirts.gd:774–915,983–1006. Chicken direct head child changes from Godot (.0,.24,.09) to (.0,.11,.14) while pecking. Group the beak, comb and eyes with it. Dog direct tail child swings around Z by ±.35. Keep feet on the ground and movement local to those children. No exported path behaviour.
O01b–02b author body cross sections and shaped limbs, inspect rest, peak peck and wag after reimport. Rebuild only after protecting previous work.

~~~powershell
& 'C:/Program Files/Blender Foundation/Blender 5.2/blender.exe' -b -t 3 --python-exit-code 1 -P art/outskirts/animals.py -- chicken dog
~~~
O01b first export failed after saving chicken master. Joining children invalidated mesh references in the scene list. Snapshot only empties before joining. Preserve failed revision in temp.

- chicken reimport and pose checks passed, triangles/primitives (1248, 9). Review both frames.

- dog reimport and pose checks passed, triangles/primitives (1776, 8). Review both frames.
O01c–02c review preview.png shows a high round neck sticking up during peck, the dog eyes inset behind cheeks and a gap at tail base. Lower the breast into body, fit eyes on brow plane and overlap tail sections. Rerender both poses.

- chicken reimport and pose checks passed, triangles/primitives (1248, 9). Review both frames.

- dog reimport and pose checks passed, triangles/primitives (1836, 8). Review both frames.
O01d and O02d second preview reviewed. Neck follows a lower breast line, eyes clearer, tail root now seated. Side view understates lateral wag. Animal root motion and foot sliding still need an in-game test after approval.
O03a–O09a source src/outskirts.gd:120–224,467–603,1111. Bench 1.40×.40, planting can Ø.24 × .32, 3.6 m flagpole, four incense ends and .9 m altar, .34 m stone lantern crown, damp blades .30–.46. Keep 90 scrub and grass placements, shader, light, paper and ground in Godot. Reuse kit/jar and existing school & temple shells. Model one of each for reuse. 
O10a src/outskirts.gd:660–750 uses player and villagers A–C with existing Walk and Idle_Breathe. All four have head bone near 1.616 m in Walk. The current hat centres at 1.545/1.56 and torus 1.62 risk intersecting the head. Compare fitted carry basket and hats to actual head vertices before integration. 
O03b build grounds with -P art/outskirts/grounds.py -- bench planter grass paddy scrub altar stone_lamp flag sandals broom. Keep named roots, light and placement external.

- bench authoring, target height 0.371 m.

- bench reimport height 0.373 m, triangles/primitives (260, 3). Visual review pending.

- planter authoring, target height 0.6 m.

- planter reimport height 0.600 m, triangles/primitives (305, 4). Visual review pending.

- grass authoring, target height 0.46 m.

- grass reimport height 0.460 m, triangles/primitives (25, 1). Visual review pending.

- paddy authoring, target height 0.627 m.

- paddy reimport height 0.627 m, triangles/primitives (408, 2). Visual review pending.

- scrub authoring, target height 1.0 m.

- scrub reimport height 0.975 m, triangles/primitives (140, 1). Visual review pending.

- altar authoring, target height 0.72 m.

- altar reimport height 0.716 m, triangles/primitives (464, 6). Visual review pending.

- stone_lamp authoring, target height 0.87 m.

- stone_lamp reimport height 0.870 m, triangles/primitives (204, 3). Visual review pending.

- flag authoring, target height 3.6 m.

- flag reimport height 3.600 m, triangles/primitives (62, 2). Visual review pending.

- sandals authoring, target height 0.061 m.

- sandals reimport height 0.063 m, triangles/primitives (320, 8). Visual review pending.

- broom authoring, target height 1.1 m.

- broom reimport height 1.108 m, triangles/primitives (404, 3). Visual review pending.
O03c–09c inspected grounds.png. Bench, can, altar, stone lamp, broom and sandals visible. Paddy grains need a continuous panicle. Scrub stays a single surface, reuse rather than exporting 90 copies. Board lettering and ground patches remain engine-owned.

- paddy authoring, target height 0.627 m.

- paddy reimport height 0.627 m, triangles/primitives (732, 2). Visual review pending.

## Field review
10 ground candidates staged. Reassembled grounds.png from reimports including connected paddy. Grain heads read against the leaves. Next measure head surfaces during Walk on player and villager_a/b/c before fitting gear from src/outskirts.gd.
O13a fit.py measured 26 Walk frames per body. Crown heights span 1.59274 to 1.87589 m despite shared head pivot height 1.61634 m. Fixed offsets can hide a cap or float it. Fit each crown separately and inspect both extremes.
O13b-c through O16c. Blender -P art/outskirts/gear.py -- stage saved headwrap, field_hat, work_cap and carry_basket after isolated trials. Reimported all roots and direct mesh parents. python art/outskirts/sheet.py assembled 12 head and two carry views. The loop first cut through the shirt, so two ties now join on the chest. Joined sling geometry reduced the basket from nine to three primitives. Proposed carry offset 0.275 m forward instead of 0.10, height scaled by crown ratio. No game transform changed. Inspect the rear loop and arm swing next. Hat shadows darken faces. A dark spot at the hair apex warrants source comparison.
O17a. Blender -P art/outskirts/halls.py produced halls.log. School Walls span X +/-4.565, Y 0.906 to 3.794, Z -2.53 to 2.5 m. Temple Walls span X +/-2.17, Y 0.43 to 3.83, Z +/-3.07. The school Flag mesh already contains greenboard at local X +/-0.70, Y 3.38 to 3.72, Z 2.56 to 2.60. The proposed 1.70 m board from world space would duplicate the label and land near the doorway. Reuse greenboard and fit a blank inset only. The freestanding two-post noticeboard by the stairs is distinct. School already has four sets of front louvers and trim in places/build.py. Temple has six added side frames. Do not layer procedural shutters on these. Audit school rear, X braces, ball, bunting, dipper and noticeboard separately. Reuse sandals. Chalk and door light stay procedural.
O17b. plate.py saved and reimported the 1.338 x 0.278 m inset, nine of nine rays hit BlankEnamel from school-local (1,1.65,10) with the building rotation applied. See school_plate.png. Strong eave shadow warrants runtime text contrast review. O17c probe found weathering at Z 2.53 between windows. Fit posters to those piers, away from door and sill.

O17c. Reimported one curved poster with a kite drawing and two pins. Two positions missed a wall sample at local height 1.77 m. Lowered the last poster centre from 1.56 to 1.52 m. All 27 sampled points now hit Weathering at Z 2.53. See school_poster.png. Recheck with Blender -P art/outskirts/poster.py. The board, lettering and drawings are proposals only. Next O18a compare the kit water jar with the two source stations.
O18a. src/outskirts.gd:141-144,194-195 uses three temple jars 0.42 x 0.62 m and one school jar 0.46 x 0.66 m. Reuse kit/exports/jar.glb at diameter / 0.34 and height / 0.56. The open mouth radius is 0.101 before scaling. A dipper should hang inside and bear on both rim edges.
O18a-b. dipper.py reuses one export across both scaled jars. A scene ray was ambiguous on coincident contacts. Independent mesh rays verify all four supports within 0.01 mm. See dipper.png. Keep chalk and bulb procedural. No new rear wall model proposed without placement review.
O18c. Stilt centres measured +/-0.82, 2.46, 4.1 m. Each 0.2 m wide, Z 2.0 to 2.2 and Y 0 to 0.9. Use a 1.64 m bay and braces on opposing faces. Avoid the stair bay. Fit noticeboard and ball at local coordinates. Check a short line between canopy supports rather than a floating string.

O18c braces staged at (200, 2) triangles/primitives. Composite pending.

O18c noticeboard staged at (232, 5) triangles/primitives. Composite pending.

O18c yard_ball staged at (288, 3) triangles/primitives. Composite pending.

O18c bunting staged at (372, 4) triangles/primitives. Composite pending.
O18c review. All seven instances reimported. Checked foot level and four brace centre pairs. Aligned bunting hangers with the sloping roof beam axes at local height 3.231 m. Both axes lie 46.67 mm from the nearest beam surface. yard.png also includes the inset and one poster. The stair bay is clear. Next O19 test the basket against moving skin.
O19. Blender -P art/outskirts/sling.py measured five Walk frames with basket intersections on player and strap intersections on both. Refit on copies and sample every frame after reimport. Blender -P art/outskirts/sling.py -- refit measured 0 vessel and 0 sling triangle overlaps in all 52 frames. Closest sampled upper strap distances 2.56 to 8.95 mm for player, 2.21 to 7.43 for villager_b. See sling-fit.json and sling.png. Placement and height compensation are in sling.py. The rigid loop still looks angular and stands away from the shoulder. Do not promote it without softening the bends and testing attachment. Do not use -- save over the independent alternative.
O20. Blender -P art/outskirts/sling.py -- refit soft and webbing.py replaced a segmented rigid loop with a continuous canvas ribbon with two rim ties. Reimported option alternatives/webbing.glb, 52 frames with no body intersections, shoulder sample ranges 1.48 to 1.86 mm and 1.01 to 4.54 mm. Inspect webbing.png. Still a fixed path with visible arm clearance. Do not use -- save over an existing trial.
O21a. Initial poster 952 triangles. Preserve seams between the paper and both pigments. Sample all 432 original grid centres and compare projected colour and depth after export.
O21b-c. Blender -P art/outskirts/poster.py -- light reduced 952 triangles to 634, preserved five primitives and matched all 432 cell centre material IDs. Maximum depth deviation 0.145 mm. Reviewed alternatives/school_poster.png after all three placements passed.
