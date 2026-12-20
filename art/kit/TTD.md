# Pier and house modules

K01a–K04a | src/khlong_tan.gd:218–234 and 443–469. A 1.9 m rope bay, 90 × 840 mm posts. Ceramic jars 340 × 560 mm. Boat lamp post 1.9 m and shade 220 × 300 mm. Three rice sacks at source offsets. Keep the .945 m receipt anchor clear. Crates reuse market/cc0_crate when available.
K05a | Ticket tray and sill already modeled in places/landing_booth. Keep its world position and Godot light. tools/builders/build_stall.py:80 tiny stall pan is separate from SQ-weighhouse. src/main.gd:145 gives a marker only, script 04 lines 62–70 calls for a sprung scale. Propose an independent tray and needle without numbers, puzzle state or a predetermined verdict.
K06a–K09a | src/khlong_tan.gd:1002–1075. Existing stilt_house, house_v1, house_v2 and house_v3 masters own shelter geometry. Reuse shell transforms. Table local top .785, cupboard .70×1.24×.42, mat .85×1.50 and kitchen water jar diameter .44. Check interaction sockets separately from furniture.
K01b onward | Build one stem or a list. Use a clean staging destination before regeneration. Existing models are protected. From repo root

~~~powershell
& 'C:/Program Files/Blender Foundation/Blender 5.2/blender.exe' -b -t 3 --python-exit-code 1 -P art/kit/build.py -- rail jar pier_lamp rice scale table cabinet mat kitchen
~~~

- rail authoring using rail()

- rail master saved, export staged. Inspect after fresh import.

- rail reimport anchor passed, triangles/primitives (1776, 18). Review rail.png.

- jar authoring using jar()

- jar master saved, export staged. Inspect after fresh import.

- jar reimport anchor passed, triangles/primitives (492, 3). Review jar.png.

- pier_lamp authoring using pier_lamp()

- pier_lamp master saved, export staged. Inspect after fresh import.

- pier_lamp reimport anchor passed, triangles/primitives (132, 11). Review pier_lamp.png.

- rice authoring using rice()

- rice master saved, export staged. Inspect after fresh import.

- rice reimport anchor passed, triangles/primitives (936, 12). Review rice.png.

- scale authoring using scale()

- scale master saved, export staged. Inspect after fresh import.

- scale reimport anchor passed, triangles/primitives (572, 37). Review scale.png.

- table authoring using table()

- table master saved, export staged. Inspect after fresh import.

- table reimport anchor passed, triangles/primitives (184, 10). Review table.png.

- cabinet authoring using cabinet()

- cabinet master saved, export staged. Inspect after fresh import.

- cabinet reimport anchor passed, triangles/primitives (280, 10). Review cabinet.png.

- mat authoring using mat()

- mat master saved, export staged. Inspect after fresh import.

- mat reimport anchor passed, triangles/primitives (144, 12). Review mat.png.

- kitchen authoring using kitchen()

- kitchen master saved, export staged. Inspect after fresh import.

- kitchen reimport anchor passed, triangles/primitives (800, 10). Review kitchen.png.
K01c–K09c inspected preview.png after reimport. Receipt centre is 5 mm above the sack top. Original 14 mm paper slab would intersect by 2 mm, so check depth before integration. Dial has independent needle and pan. Lamp light, evidence labels, collision and rewards remain in Godot. Rail exceeds the 800 small-item goal. Batching scale ticks and reducing repeated wraps are next. Reuse the two places masters for the booth and shelters, test furniture placement in each variant.
H08a. Rail has six toroidal wraps and eight individually capped rope segments. Preserve post positions 1.9 m apart. Scale has 25 independent tick boxes mixed with animated tray and needle. Batch static parts only. Compare pivot movement on reimport.
H08b-c. Blender -P art/kit/light.py. Reimport and contact checks passed. Scale 572/37 to 322/8. Dial marks remain distinct. Pointer moves with 0.75 rad and pan travels 6 mm. Rail 1776/18 to 496/4. End anchors match and lashings retain three turns. Compare alternatives/rail.png and scale.png. First options only.
K10a. Scripted receipt underside is 0.305 minus 0.007 = 0.298 m. Verify the whole rotated footprint and preserve the socket. Test flattening the last two rings on the main sack only.
K10b-c. Blender -P art/kit/receipt.py. Original support ranged from 2 mm penetration to 38.61 mm gap. Flattened the upper two rings to 298 mm. Reimport gave zero measured gap at 121 points. Original receipt anchor, angle and mesh counts retained. Reviewed alternatives/receipt.png with a temporary paper proxy.
