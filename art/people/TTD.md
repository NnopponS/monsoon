# People | 5417815 | working, not approved
Original family build command, regenerates all masters. Resume from ../NEXT.md instead.
`"/c/Program Files/Blender Foundation/Blender 5.2/blender.exe" -b -t 3 --python-exit-code 1 -P art/people/build.py`

1. Baseline: Mali has 19 joints, three actions, separate garment nodes, and existing shaded hands. Audit flags stiff collar and flat apron. Inspect geometry before fitting eyelids, collar and drape. Extend by cut and palette for each cast member. Check bone attachment for worn hand detail; preserve all grip points. Sources:
- assets/ch1_gate/ton_latch_hand.glb
- assets/ch1_player_hands/recorder_grips.glb
- assets/models/characters/mali.glb
- assets/models/characters/party_aom.glb
- assets/models/characters/party_ek.glb
- assets/models/characters/party_khim.glb
- assets/models/characters/player.glb
- assets/models/characters/villager_a.glb
- assets/models/characters/villager_b.glb
- assets/models/characters/villager_c.glb
- assets/models/weapons/fp_hands.glb

2. Accessor inspection: Mali 1.61 m, head X=.0265, faces -Z glTF, 2,209 hand vertices. All 8 cast meshes have placket, pocket and cuff nodes. Recorder has two palms and 32 joints, latch single rigid mesh, FP 48 nodes of geometry including nails. Plan: fit raised planes by local ray projections, retain original skin/animation buffers when appending painted mesh sections. Render rest pose to locate eyes and test material read.

3. Baseline Cycles review: floating front blocks, especially villager C sash covering face; inherited flat collar pieces and straight tags. Correct by seating inherited garment overlays inside cloth and redrawing curved flaps and woven sashes on the skin. Latch has a Reach morph: preserve topology and transfer displacement to it. Baseline casts share Idle_Breathe, Inspect_Ledger, Walk.
4. First projected apron failed at x=.146, y=.600 outside skirt. Narrow hem, offset toward skirt centre and rerun. The fitted lapels, lid rims, cheek sculpt, hand tint and replacement front panels now use barycentric skin transfer.
5. Mali rendered after narrowing; hem fits. Review saw center placket poking through apron and original collar tips at lapels. Shorten Mali placket, move its two lower fasteners to apron strap anchors, lift drape over waist. Party eyelids need darker edge. FP inherited separate sleeve and grip; verify projection before altering contacts.
6. Sash at villager A shoulder missed body by ray test, shortened run and brought endpoints inboard. Rechecking all eight.
7. Villager B waist narrower than A: scale weave width and reach for B. Rest renders also showed inherited gaps at elbows; replace rigid cuff blocks with turned two-bone sleeve rolls fit from measured joint bands.
8. Hand step: inspect button-side thumb and knuckle centres against supplied rig. Plan submillimetre skin relief and localized wear plus hem dye at FP cuff. Preserve all finger weights and Reach displacement. Review camera orientation from reimported output.
9. All 11 imported, rendered and saved. Turned elbows sit low; adjust band. FP hand render confirms exposed space around thin wrist between hem and palm, so bridge with a tapered new wrist section under existing cuffs, skinning to Wrist_L/R. Add Mali hand accents directly on her separate hand primitive. Improve latch camera. Build sheet and verify preserved source hierarchy, morph, action records and budgets.
10. First verification counted extra Blender objects (rig displays); validate actual imported mesh names rather than all Blender objects.
11. Full command ran. Reopened mali.blend: 19 bones, three original actions, both images packed; extra Icosphere is Blender rig display. Sheet review: ivory strap intersects Mali collar, white sleeve sliver on Aom, forearm peeks through villager A roll. Move straps onto the collar, size the respective rolls, check FP wrist winding, then final render.
12. PASS technical first pass, not art approval. Exact command above exited 0 (Blender 5.2.2, system Python/Pillow and Arial required). All 11 matching masters and GLBs present; preview.png reviewed at 1920×1554 source, twelve Cycles CPU two-sample rest views from reimports. Checked all named meshes, source node/skin/action/image records and binary prefix, latch Reach, UV presence, normal lengths and weight sums (max deviation <2e-7). Triangles: Mali 21,222; Aom 20,158; Ek 21,080; Khim 20,864; player 16,680; villagers 17,416 each; recorder 23,488; latch 13,790; FP 8,208.

Open: owner review. Painted geometry uses vertex colors, not fresh normal/AO bakes. Old pocket, strap and sleeve edges still show beside overlays in places. Check separation and clipping through action poses and grips before integration; mesh names preserved but surface layout changed. No new acting clips, LODs, combined weapon budget test, Godot or runtime changes. Rebuilding regenerates masters; save hand edits under other names first. Resume with command at top.
P12 compare all 19 source and candidate bone transforms across every frame of Idle_Breathe, Inspect_Ledger and Walk for eight cast members. Sample actual skinned meshes and record head travel for procedural accessories. Resume with Blender -P art/people/poses.py.

- P12 mali sampled 171 frames. Worst bone matrix delta 0. Nine skinned extent samples passed.

- P12 player sampled 171 frames. Worst bone matrix delta 0. Nine skinned extent samples passed.

- P12 villager_a sampled 171 frames. Worst bone matrix delta 0. Nine skinned extent samples passed.

- P12 villager_b sampled 171 frames. Worst bone matrix delta 0. Nine skinned extent samples passed.

- P12 villager_c sampled 171 frames. Worst bone matrix delta 0. Nine skinned extent samples passed.

- P12 party_aom sampled 171 frames. Worst bone matrix delta 0. Nine skinned extent samples passed.

- P12 party_ek sampled 171 frames. Worst bone matrix delta 0. Nine skinned extent samples passed.

- P12 party_khim sampled 171 frames. Worst bone matrix delta 0. Nine skinned extent samples passed.
P13a-c. Matched wrist travel peaks at Inspect_Ledger 31 and Walk 19. Body faces 5260 through 5273 are an isolated pencil-shaped piece at the old pocket. Covering it with extra cloth failed. Refit on an independent copy, restore the original apron depth, share the new pocket lip weights, expand the rolled cuffs and close a 48-edge crown opening. The first moved pencil still measured 224 mm away because a changed array was never written to its accessor. Corrected that write. Blender -P art/people/pocket.py now measures 24.161 to 24.163 mm between the inserted end and lip over all 171 frames. Blender -P art/people/trace.py -- refit hits cuff and apron at the previous leaks. Blender -P art/people/shoulders.py -- refit then python art/people/sheet.py shows the pencil above the lip, cuff coverage and closed crown. See alternatives/mali-pocket.glb, 21,270 triangles and 15 primitives. Wrist seams and full-cycle intersections still need review. Use build.py only as an import for this task. Running it directly regenerates the family.
P14. cast.py and boundary.py checked all eight original and staged crown rings at 48 open edges each. Applied a 48-triangle fan only on copies after checking winding, the split UV seam, every rim edge and consistent weights. All eight alternatives report zero open rim edges at the original plane. Reviewed alternatives/crowns.png. Wrist-weighted boundary edges differ, 0 per side on Mali and party, 70 on player and villagers. Do not infer a hole from a wrist shadow or fill a wrist ring blindly. Next inspect the wrist-weighted islands at large bends.
P15a. wrists.py traced 70 boundary edges to ten separate seven-edge rings per hand, five larger at the digits bases and five smaller at the ends. No evidence of a single open wrist ring. Test the smaller rings independently on the crown copies.

- alternatives P12 mali sampled 171 frames. Worst bone matrix delta 0. Nine skinned extent samples passed.

- alternatives P12 player sampled 171 frames. Worst bone matrix delta 0. Nine skinned extent samples passed.

- alternatives P12 villager_a sampled 171 frames. Worst bone matrix delta 0. Nine skinned extent samples passed.

- alternatives P12 villager_b sampled 171 frames. Worst bone matrix delta 0. Nine skinned extent samples passed.

- alternatives P12 villager_c sampled 171 frames. Worst bone matrix delta 0. Nine skinned extent samples passed.

- alternatives P12 party_aom sampled 171 frames. Worst bone matrix delta 0. Nine skinned extent samples passed.

- alternatives P12 party_ek sampled 171 frames. Worst bone matrix delta 0. Nine skinned extent samples passed.

- alternatives P12 party_khim sampled 171 frames. Worst bone matrix delta 0. Nine skinned extent samples passed.
P15b-c. tips.py closed the ten smaller terminal loops on player and villager_a. First villager_b trial stopped at nine. Its thumb seam was displaced sideways on three rings at indices 3237, 3245 and 3253. Fit a sine and cosine basis to each remaining six positions, giving lateral corrections 11.92, 11.86 and 11.95 mm with submicrometre change to the other axes. All four options add 70 triangles without another surface. Compare alternatives/fingers-before.png and fingers-after.png and thumb-before.png and thumb-after.png. The coloured wrist seam remains. Blender -P art/people/poses.py -- options passed 1,368 frame comparisons across all eight latest options with zero joint matrix delta. See pose-options.json.
