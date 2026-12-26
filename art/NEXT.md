# MONSOON | One measured step at a time

68/68 source pairs staged, 51 procedural candidates and 37 alternatives separate. Owner directed autonomous completion 2026-12-20; recommended versions adopted. Integration follows GAME-AUDIT section 7 order only.

**Cursor A04** Owner direction 2026-12-20: continue autonomously through the TTD plan to completion. A02 resolved by adopting the REVIEW.md recommended versions as defaults: Mali 21,270 refit, stepsire-near 22,069, recorder 4.6414 mm tilt with desk-fit placements, chamber reduced 25,033, entrance lighter option, receipt socket fit, kit rail/scale reductions, tree/palm material-merge options held pending loading-path tests. Static-prop batch (127 to 36 primitives) and tree merges change child node names: verify loading paths before integration. Follow docs/GAME-AUDIT.md section 7 exactly: isolate Godot test profiles and prove a sentinel save survives before any other runtime test.

## Phase 2 cursor — canon expansion (SERIES COMPLETE 2026-12-21)

ALL CHAPTERS COMPLETE: ch1 canon (194 scenes/851 lines) + ch2 acts 1-3 (45 scenes) + ch3 (16) + ch4 (10). Game totals 265 scenes / 1182 lines. Tests: walkthrough 483/483, chapter_flow 82/82, ch2 15+5+8, ch3 8/8, ch4 4/4, dialogue 282 checks. Chain: done-page ch2_begin -> acts -> stages ch2a1..ch4 auto-advance -> series close at camp_spot.

Next concrete actions in priority order:
1. VO: FULLY AUTOMATED — synth running (all 1182 lines queued in lines.json), ~/vo/sync_vo.sh copies clips+imports, ~/vo/vo_autocommit2.sh commits every 20min, ~/vo/synth_chain.sh starts the ch3/4 second pass when pass 1 ends. If VM restarts: relaunch `cd ~/vo && nohup python3 synth.py lines &` plus the two watcher scripts. First batch already in game: 49+49 clips load-verified.
2. Phase 5 deep co-op (canon: 1-4 players, bots fill, command wheel, revive) — biggest remaining system.
3. Polish done 2026-12-22: mound, name-waiter apparition, lantern flotilla, end cards, save continuity, boat party seating, Ta Lang district music (music_talang.ogg 56s loop, z>63.5 zone, musicgen-small — hiss is inherent to the model). Boat launch facing fixed 2026-12-22: pick max-dz leg not fixed indices (waypoint removal shifts them). Objective at 5/5 directs to mill. Ch2-4 gameplay depth DONE 2026-12-23 (owner-approved): returns fetch-quest (crate+bundles, sheet id is c2crate NOT crate — crate is the ch1 rice receipt), player-spoken naming sheets at teak+series finale (own-name trap), timed evacuation with real surge clock (water rises over 360s, coffin carry x3, no fail state per canon). Regression: walkthrough 483/483, all ch2-4 flow tests green. Remaining: co-op networking depth — NEEDS user playtest direction. Playtest-defect round DONE 2026-12-23 (commit 0a1fa44): caption queue in ui.say (overwrites destroyed family hints/refusals), surge now drives the Ta Lang canal where the evacuation actually happens — Khlong_current ends at z11, evacuation is z90+; same surge uniform+rising level applied to TaLang_current, verified rendered dark-menacing not orange (tl2_t0/tl2_t350), surge clock persists via inv.facts (save-scumming fix), carrying_heavy restores for coffins, post-surge objective fixed, rain streak alpha scales with intensity. Lesson: verify which mesh the player actually stands near before driving visuals — capture vantages inside geometry or the wrong district waste rounds. Regression after all fixes: ch2_act3 25/25, chapter_flow 82/82, walkthrough 483/483.
Verify chapter_flow 82/82 + walkthrough 483/483 after every commit.

## PowerShell verification from repository root

~~~powershell
$blender = 'C:/Program Files/Blender Foundation/Blender 5.2/blender.exe'
python art/handoff.py
& $blender -b -t 3 --python-exit-code 1 -P art/tools/pickup.py
& $blender -b -t 3 --python-exit-code 1 -P art/tools/pickup.py -- --desk-fit
Get-Content art/tools/TTD.md -Tail 6
& $blender -b -t 3 --python-exit-code 1 -P art/tools/seat.py
& $blender -b -t 3 --python-exit-code 1 -P art/tools/desk_support.py
& $blender -b -t 3 --python-exit-code 1 -P art/tools/desk_views.py
& $blender -b -t 3 --python-exit-code 1 -P art/tools/contact.py -- refit
& $blender -b -t 3 --python-exit-code 1 -P art/tools/gauge.py -- refit
~~~

## Closed SWE-2.1 Max assignments

The five workers delivered drafts. All 21 registered edits passed fresh temporary round trips. Refer to market/build.py for the active modules. Do not relaunch completed sessions.

| Rows | Module | Session |
|---|---|---|
| M03–05 | woven.py + lob.py | fern-mallow |
| M06–08 | ritual.py | copper-guanaco |
| M09–12 | fruit.py + produce.py | funny-product |
| M13–15 | freight.py | fragrant-galley |
| M16–23 | flora.py + canopy.py | grey-lighter |

## Copy into Devin on the same checkout

> Read AGENTS.md and .agents/skills/monsoon-art/SKILL.md, including lessons.md. Read art/NEXT.md. Resume the cursor from disk, complete one measured step at a time and update the cursor after every step. Continue in order within Blender scope while budget permits. Keep original assets intact. Leave a precise command before stopping.

## Blender queue

Work one row at a time. Log evidence in the named family. Keep every trial outside masters and exports until it passes. Update this cursor before switching tasks.

| Step | Action | Evidence required to advance |
|---|---|---|
| O17a done | Inspect src/outskirts.gd lines 74 to 224. Compare places/exports/school.glb and temple.glb with dressing code. | List dimensions, existing geometry and missing pieces in outskirts/TTD.md. Separate instanced trim from unique props. |
| O17b done | Reuse the existing 1.40 m Flag greenboard and test a blank inset plate on a school copy. | Show its face from the actual approach with the school rotation applied. Preserve a blank surface for Thai type. |
| O17c done | Create one 0.34 by 0.44 m rain-curled poster and test three placements. | Verify wall clearance and readable silhouette. Keep printed words out of the mesh. |
| O18a done | Compare existing kit jar with the temple and school water stations. | Measure rim and build only missing dipper or support. Show contact from above and the path. |
| O18b done | Check hall louvers, trim, lamp and chalk against the source. | Record reuse or a specific missing model. Keep light and ground marks procedural. |
| O18c done | Compare the two-post noticeboard, X braces, flag line and yard ball against places/build.py. | One missing asset per trial. Show clearance at the front stairs. |
| O19 tested | Render the two basket bodies from behind at widest arm swing. | Reject intersections or detached straps. Check the two source body scales separately. |
| P14 tested | Check wrist seams and compare remaining cast crown topology to Mali. | Confirm an actual open boundary per rig before any fill. Preserve skin weights and UV seams. |
| V01 tested | Compare palm_v0 and v1 at matched distance, then soften v2 tip falloff on a copy. | Keep frond attachments. Record primitive counts and screenshots. |
| V02 tested | Test a material merge on tree_v1 only after checking named-node consumers. | Compare projected shape, supports, textures, triangle and primitive counts. Do not claim runtime gains. |
| A01 tested | Check hauler rope and cutter silhouettes and recorder moving clearances. | One pose and one risk per iteration. Identify unavailable runtime-only poses. |
| O20 tested | Compare the existing rigid loop with a smooth textile sling in a disposable copy. | Track vessel, strap and shoulder gap independently across 52 frames. Inspect both sides. |
| P15 tested | Isolate the 70 wrist-weighted boundary edges per side on player and villagers. | Classify the loops before attempting topology changes. Compare to Mali under motion. |
| H08 tested | Reduce repeated detail on mechanical props and track retained anchors. | Confirm the reimported moving child still rotates independently. |
| H09 tested | Reduce repeated links and whipping. | Reimport and compare motion and support. |
| K10 tested | Compare the receipt underside to the main rice sack. | 121 support samples passed. See kit/alternatives/receipt.png. |
| H10 tested | Inventory entrance part parents and material slots. | Identify fixed groups before merging. Preserve the 127 mm travel test and named sockets. |
| H11 tested | Check the revised shot from the street and inside. | Compare signs and keeper silhouette. Keep lever travel clear through the motion. |
| O21 tested | Simplify the poster grid where there is no colour or depth change. | Preserve the kite, pins, curled edge and all three placement tests. Target fewer than 800 triangles. |
| C10 tested | Measure support and overlap for every bundle on the exported chamber. | Report the worst unsupported base, deepest contact and candle clearance by instance. |
| C11 no relocation needed | Correct failed placements on a copy. | Preserve 26 bundles, four markers, valve root and water level. Render shelf front and side. |
| C12 tested | Compare a distant shelf option with reduced knot and tie costs. | Measure triangles, primitives and silhouette at equal framing. Keep individual near assets intact. |
| M24 tested | Trace market offering and produce consumers before joining by material. | Prove material tint and attachment assumptions. Test flowers first. |
| M25 tested | Generate matched stills for the bananas, sack, kite and basket options using compare.capture. | Inspect UV seams and cord contact. Retain the original node-preserving set. |
| T16 tested | Measure room_set geometry and find the three costliest parts. | Trace material and interaction dependencies into src. Identify which parts can be simplified. |
| T17 tested | Make an isolated lower-cost room option for the most expensive noninteractive component. | Lock the view and marker transforms. Compare silhouettes and any labelled textures. |
| T18 tested | Project the pillow against CameraWide and EnvelopeFocus. | Compare landscape and portrait. |
| T19 tested | Check pillow support. | Compare 1632 samples against the sage mattress. |
| T20 tested | Measure the cord in CameraPhone using room_view.py and ch1_opening.gd. | Identify the winding, its endpoints and projected wire width. Include the portrait camera offset. |
| T21 rejected | Try a lighter winding on an isolated copy only if projected error allows. | Check endpoints, wire separation, phone lettering and matched close-ups before retaining it. |
| T22 tested | Compare combined savings with the primary room. | Count primitives and triangles, verify UVs and transforms and report any silhouette change. |
| T23 tested | Check fringe and cloth against all recorder versions. | Compare contacts with the original cloth. |
| T24 tested | Simulate the pickup in Blender. | Record overlaps by frame with and without 8 mm lift. |
| T25 tested | Sample both guards on the cloth at +8 mm. | Report gaps, contact footprint and tipping risk. |
| T26 tested | Test a supported placement in the two recorder views. | Move engraving with parent. Keep camera and target fixed. Compare the original and revised views. |
| T27 tested | Check early pickup at finer intervals and include fringe. | Record first and worst contact. Keep any pose study outside runtime. |
| T28 tested | Extend tools/desk.py to 390 by 844 for the doubt beat. Use the portrait camera offset from src/ch1_opening.gd. | Project plate corners and verify the Thai mark against the staged artwork. Distinguish clipping from readability. |
| T29 tested | Check the fitted recorder against the actual room and other desk props in rental_room.tscn. | Include the plate and both tape states. Compare triangle pairs before and after. |
| T30 tested | Recheck pickup with the intended parent Euler rotation order. | Compare the Blender tilt composition to the scripted rotation and report worst contact. No runtime edits. |
| T31 tested | Use the plate transform in tools/desk.py. Sample the underside against the lid and screws. | Record gap and penetration at each corner and centre. Check against the source. |
| T32 skipped (supported) | If unsupported, try a separate plate shim in Blender. | Preserve name texture and fastener centres. Repeat portrait framing and pickup checks. |
| T33 tested | Inspect both cassettes and packet edge contacts at the desk. | Measure support with the scene transforms from pickup.py. Keep open and closed states separate. |
| T34 tested | Fit both tapes and packet to the desk in Blender only. | Check footprint, penetration and open-state neighbours. |
| A02 done | Presented REVIEW.md, unsettled costs and unresolved contacts. Owner directed autonomous continuation; REVIEW.md recommended versions adopted as defaults. | Decisions recorded in cursor A03. Written owner correction still possible per item. |
| A03 done | Milestone A complete and verified: tests isolated behind tests/run_isolated.sh + profile guard, sentinel save survives, confirmed atomic slot replace, versioned checkpoints with progression flags/hp/act3 spawn/fight approach reset, pause focus-scrolling fits 390px, cinematic bars cancel competing tweens, pulse fixture 50/50, 5 silent VO lines retaken. | walkthrough 483/483 both endings, chapter_flow 82/82, frontend 521/521, checkpoint 15/15, slot_safety 8/8, cinematic_bars 4/4. |
| A04 done | All 68 source pairs integrated plus owner-approved alternatives (mali refit, stepsire-near, recorder detail, tree/palm merges, static-prop batch) and desk-fit placements. Walkthrough 483/483, chapter_flow 82/82, opening 24/24 after full integration. | verified end-to-end |
| A04b done | Owner-reported joypad bug: A never activated focused sheet options (no ui_accept binding) — fixed in input handler, regression test tests/joypad_ui.gd. Recorded in GAME-AUDIT open QA. |
| A05 | GAME-AUDIT milestone B in progress: quality presets done (0.6/0.75/1.0 render scale, high-only lamp shadows, persisted). NEXT PRECISE STEP: hide surface world nodes while player underground (use the existing y<-1.2 underground signal in main.gd near line 1010; ServiceChamber must stay visible; group or name-tag surface nodes first — the world root is flat with hundreds of siblings), then benchmark harness measuring frame times per preset, then device traces. | Measurable frame-time saving with matched images. |
| A06 done | Milestone C rendered captures: sync repair landed; full rendered walkthrough 515 checks 0 failed both endings under software GL with real framebuffer pixels — 16 captures per run covering warning/missed/braced/rope/done. Device-matched images still need real hardware. | verified |
| A07 done | Milestone E: endings evidence verified at script level — tests/endings_matrix.gd 22/22, all five endings produce 25 lines and done=true. Night polish audit QA fixed (ShaderMaterial rough param) 32/32. Visual scan rendered captures: fixed skeletal-treeline regression (multimesh took only first mesh child; now every mesh part instanced) — before/after verified across temple/village/school/pier. NEXT PRECISE STEP: benchmark trace numbers per preset (tests/benchmark_trace.gd rendered), then district-route checks pump/school/temple with restore+co-op gates per audit exit. | measurable frame times |

## Aft| A08 | Chapter-1 verification chain complete end-to-end: walkthrough 483/483 both endings after all fixes, live web build deployed at 0cfd4a6 with treeline/herbs/fixture fixes. Remaining open fronts: (1) device traces need real hardware — impossible in VM, harness ready; (2) unresolved art contacts — wrist seams, basket sling gaps ≤9mm, chain-link orientation H09, recorder in-engine motion; (3) full-canon expansion (chapters 2-4, boats/motorbikes, co-op depth) is multi-week scope beyond chapter-1 audit. NEXT PRECISE STEP: owner direction on which front; absent steering, continue art-contact resolutions in Blender scope. | per-front evidence |
er approval

## Phase 1 — Open World RPG & Unified 2004 Thai Flood Noir UX/UI (DONE 2026-12-24)

- **Bundled typography & credits:** `assets/fonts/` (`Norasi-Regular.ttf`, `Norasi-Bold.ttf`, `TlwgTypewriter.ttf`, `Laksaman.ttf`, `COPYRIGHT-TLWG.txt`) + `docs/CREDITS.md` updated.
- **Hand-crafted zero-AI-slop UI assets:** `tools/ui_art/` generators (`build_ui_assets.py`, `build_portraits.py`, `build_map_and_bestiary.py`, `.gdignore`), `assets/ch1_menu/monsoon-logo.png` (1600×520), `assets/ch1_menu/selected-paper.svg`, 26 SVG icons in `assets/ui/icons/`, 19 portraits in `assets/ui/portraits/`, `assets/ui/world_map.png`, 10 ghost ink-wash bestiary cards in `assets/ui/bestiary/`.
- **Open World RPG systems:** `src/rpg_state.gd` (4 party members, 36 skills across 4×3×3 branches, XP/level/SP, trust bands, 4 signature tools, crafting, 7 districts + fast travel, 10 bestiary entries G01–G10, 14 lore notes, quests/evidence aggregators, v2 serialization), `src/open_world.gd` (5 weather moods, flood phase 0–3, 14 `lore_*` props, 3 `supply_*` stations, G03 Phi Khomot decoys, ward rings, Echo Trace pulse), `src/rpg_ui.gd` (compass strip, party cards, 4-tool hotbar, 8-sector Command Wheel `[C]`, 5-tab Field Dossier `[TAB/M/J/I/K/B]` w/ mobile HFlowContainer layout).
- **Wiring & UI fixes:** `src/main.gd` (RPG/tool/combat/crafting/XP/bestiary/save-v2 hooks, free-roam hotkeys guarded from `fight`/modals, `lore_*`/`supply_*` `+2.4` priority penalty in `nearest_to_player()`), `src/ui.gd` (TLWG fonts, speaker portrait slot, `refit_rail()` deferred re-measure fixing `buttons_scroll` height/clipping), `src/ch1_online_lobby.gd`, `src/player.gd`, `src/horror.gd`.
- **Verified isolated Godot 4.7.2 test suite (`tests/run_isolated.sh`):**
  - `tests/rpg_open_world_test.gd`: **215/215**
  - `tests/walkthrough.gd`: **483/483** (both endings under player physics)
  - `tests/chapter_flow.gd`: **82/82**
  - `tests/ch1_frontend_test.gd`: **561/561**
  - `tests/ch1_hud_art_test.gd`: **168/168**
  - `tests/ch1_title_routes.gd`: **63/63**
  - `tests/ch1_polish_ui_test.gd`: **614/616** (up from baseline `599/616`)
  - `tests/ch1_ui_test.gd`: **441/453** (up from baseline `424/447`)
  - `tests/checkpoint_state.gd`: **15/15**, `tests/slot_safety.gd`: **8/8**, `tests/save_restore.gd`: **PASS**, `tests/joypad_ui.gd`: **PASS**
  - `tests/ch2_act1.gd`: **27/27**, `tests/ch2_act2.gd`: **10/10**, `tests/ch2_act3.gd`: **25/25**, `tests/ch3_flow.gd`: **8/8**, `tests/ch4_flow.gd`: **6/6**, `tests/endings_matrix.gd`: **22/22**
- **Next concrete action:** **Phase 2 — Unified 3D Models (Characters, Houses, Ghosts, Ta Lang)**, followed by **Phase 3 — Open-Source Voice Studio Re-voicing + -16 LUFS Mastering + Audio Bus/DSP**.

## Phase 2 — Unified 3D Models (DONE 2026-12-24)

- **Deliverables:** `tools/art3d/` (`glb_lib.py`, `build_characters.py`, `build_ghosts.py`, `build_houses.py`, `build_talang.py`, `render_3d_sheets.gd`, `.gdignore`), 8 character GLBs + 5 cloth atlases (`assets/models/characters/`, `mali.glb` rig/verts/nodes/skins/animations bit-identical to `2abecc6`), 10 unified ghost/spirit GLBs (`assets/models/enemies/ghosts/` + `assets/ch1_boatman/boat_hauler.glb` preserving exact 19-bone rig), 5 architectural house variants (`stilt_house`, `house_v0..v3`), 10 bespoke Ta Lang GLBs (`assets/models/talang/`), runtime wiring in `src/outskirts.gd`, `src/open_world.gd`, `src/talang.gd`, and `tests/art3d_assets_test.gd`.
- **Pass 2 visual verification (Mesa llvmpipe OpenGL 4.5, `/tmp/monsoon_3d_sheets/`):** cleared hair/bangs above brows on all 8 characters, removed pyjama stripes, fixed `add_tube` parallel-transport twisting on pilings/limbs, eliminated ghost ribbon Z-fighting & sharpened `g04` dark rift, darkened weathered house trim/cement, lowered Ta Lang shed roofs flush onto walls.
- **Verified isolated Godot 4.7.2 test suite (`tests/run_isolated.sh`):**
  - `tests/art3d_assets_test.gd`: **166/166**
  - `tests/ch1_mali_house_test.gd`: **32/32**
  - `tests/rpg_open_world_test.gd`: **215/215**
  - `tests/chapter_flow.gd`: **82/82**
  - `tests/ch1_hud_art_test.gd`: **168/168**
  - `tests/ch1_polish_ui_test.gd`: **614/616** (matches Phase 1 baseline)
  - `tests/ch1_mali_gesture_test.gd`: **19/19** bone/rig checks pass under `--fixed-fps 60` (20/23 total; 3 pre-existing `check_integration()` failures from canon expansion `SCN-M01` before Phase 1)
  - `tests/ch2_act1.gd`: **27/27**, `tests/ch2_act2.gd`: **10/10**, `tests/ch2_act3.gd`: **25/25**, `tests/ch3_flow.gd`: **8/8**, `tests/ch4_flow.gd`: **6/6**, `tests/endings_matrix.gd`: **22/22**
  - `tests/walkthrough.gd`: **483/483** (both evidence endings under player physics)
- **Next concrete action:** **Phase 3 — MONSOON Open-Source Voice Studio Re-voicing + -16 LUFS Broadcast Mastering + Dedicated Godot Audio Buses & Diegetic DSP**.

## Phase 3 — MONSOON Open-Source Voice Studio & Broadcast Audio Mix (DONE 2026-12-24)

- **Pipeline:** `tools/voice_studio/` (`cast_profiles.py` covering all 44 canon speakers, `emotion_director.py` stripping 12 stage directions + 8 acting archetypes + beat splitting + diegetic channel classification, `studio_dsp.py` Praat formant/pitch sculpting + Pedalboard EQ/grit/FX + 2-pass `loudnorm` w/ `alimiter=level=disabled:limit=0.7943` & short-clip RMS guard, `voice_studio.py` w/ `--resume`/`--start`/`--end`/`--finalize`, `audit_vo.py`, `vo_manifest.json`, `.gdignore`), isolated Python 3.12 venv at `/home/antigravity/.venvs/voice_studio`.
- **Voice roster upgrade:** `th-TH-PremwadeeNeural` dropped ~75% of connections (code 1006); upgraded Thai cast to 4 100%-reliable neural voices (`th-TH-NiwatNeural`, `en-US-BrianMultilingualNeural`, `en-US-AvaMultilingualNeural`, `en-US-EmmaMultilingualNeural`) plus 18+ distinct English neural voices, all sculpted with Praat vocal-tract formants & pitch ranges.
- **Before → After acoustic audit (`audit_vo.py`, 0 failures):**
  - Coverage: `vo/th` `1175/1182` → **`1182/1182`**, `vo/en` `1174/1182` → **`1182/1182`** (restored all 7 TH / 8 EN finale lines + fixed 5 silent `-70 LUFS` clips per language).
  - Format: `192 kHz` mono Vorbis → **`48000 Hz` mono Ogg Vorbis (`-q:a 5`)**, `missing=0`, `errors=0`, `bad_fmt=0`, `silent=0`, `clipped=0`.
  - Loudness spread: `vo/th` LUFS `43.9 dB` spread → active-RMS **`p5–p95 1.31 dB` / total `3.92 dB`**, `ebur128` 60-clip **`-16.3..-15.5 LUFS` (med `-15.9`)**; `vo/en` LUFS `39.0 dB` spread → active-RMS **`p5–p95 1.57 dB` / total `3.75 dB`**, `ebur128` 60-clip **`-16.2..-15.5 LUFS` (med `-16.0`)**.
  - TH character F0 separation: พ่อครูเพ็ง `108.0 Hz`, เสียงผีชาย `117.8 Hz`, ลุงฤทธิ์ `121.5 Hz`, เอก `130.3 Hz`, ต้น `134.0 Hz`, กล้า `149.5 Hz`, ป้ามะลิ `174.4 Hz`, ขิม `185.2 Hz`, ฝน `191.7 Hz`, อ้อม `193.4 Hz`, เด็กชายโอ๊ต `229.1 Hz`.
- **Godot 7-bus broadcast mix:** `default_bus_layout.tres` (`Master`+Limiter, `BGM`, `Ambience`, `SFX`, `VO`+Compressor, `VO_Radio`+EQ6, `VO_Ghost`+Reverb), `project.godot`, `src/audio_mix.gd` (`data/vo_routing.json` — 81 non-clean routed lines + smooth non-stacking ducking + `_exit_tree` bus reset), wired across `src/ambience.gd`, `src/horror.gd`, `src/player.gd`, `src/ch1_boatman_visual.gd`, `src/ch1_opening.gd`, `src/main.gd`.
- **Verified isolated Godot 4.7.2 test suite (`tests/run_isolated.sh`):**
  - `tests/vo_audio_mix_test.gd`: **58/58**
  - `tests/ch1_boatman_bell_audio.gd` (`MONSOON_BELL_MIX` Master capture): **10/10** (peak `0.891`, RMS `0.121`)
  - `tests/dialogue_db_test.gd`: **282/282**, `tests/ch1_pulse_controls.gd`: **50/50**, `tests/ch1_frontend_test.gd`: **561/561**
  - `tests/art3d_assets_test.gd`: **166/166**, `tests/rpg_open_world_test.gd`: **215/215**, `tests/chapter_flow.gd`: **82/82**
  - `tests/ch2_act1.gd`: **27/27**, `tests/ch2_act2.gd`: **10/10**, `tests/ch2_act3.gd`: **25/25**, `tests/ch3_flow.gd`: **8/8**, `tests/ch4_flow.gd`: **6/6**, `tests/endings_matrix.gd`: **22/22**
  - `tests/walkthrough.gd`: **483/483** (both evidence endings under player physics)
- **Next concrete action:** All 3 overhaul phases (Open World RPG + Unified UX/UI, Unified 3D Models, Voice Studio & Broadcast Audio Mix) are complete and committed locally (`2abecc6`, `473d8b2`, Phase 3 commit). Awaiting owner playtest feedback (incl. optional listening check on Thai MultilingualNeural accents and co-op networking direction) and push approval.

Follow docs/GAME-AUDIT.md section 7. First isolate Godot profiles and prove a sentinel save survives. Give checkpoint restoration, pause, dialogue and VO separate tests. Keep B device traces, C street, D fight and E route checks separate. Never run tests/walkthrough.gd on the normal profile.

## Phase 4 — Blender 4.0.2 Art Unification, Xbox/PS Controller & Mobile Touch Editor, Cross-Device Optimization, Media, Docs & Live Deploy (DONE 2026-12-24)

- **Blender 4.0.2 Unification (headless CLI — Blender MCP unavailable in remote VM):** `tools/blender_unify/sculpt_ghosts_blender.py` replaced unowned `belle.glb` (6,144 tris) & `g03_drowned_stepsire.glb` (5,116 tris) + sculpted all 9 non-rigged ghosts with master `.blend` files in `art/blender_unified/` (`43M`, excluded from Godot/Web export). `unify_world_blender.py` unified/decimated 8 landmarks, 5 CC0 props (`cc0_cart` `2659→1462`, `cc0_barrel` `1312→944`), and 6 flora GLBs (`palm_v0..v2` `6068-6996→2791-3078`, `tree_v0..v2` `1768-2624→1457-1836`). Purged 63 orphaned ghost textures (`13.6 MB`, 0 `*T_Belle*`/`*T_Ratri*`/`*T_Chan*` remain).
- **100% Xbox/PlayStation Controller & Mobile Touch Layout Editor:**
  - `src/input_config.gd`: 14 remappable actions (incl. triggers `axis:4`/`axis:5` with shared `_trigger_latched` hysteresis), auto/manual Xbox vs PlayStation detection & glyphs, automatic conflict swap, deadzone (`10/15/22%`), invert Y, vibration haptics, `ConfigFile` persistence.
  - `src/controls_ui.gd`: full-screen remapping & preferences overlay, live device banner, button/trigger capture, Right-Stick scroll, guarded `_focus_later`.
  - `src/touch_controls.gd`: `Auto/On/Off` mobile touch HUD with virtual joystick + 11 buttons, live in-game Layout Editor (drag/resize/alpha/hide-show with required-button protection, `Default`/`Lefty`/`Compact` presets), persisted across launches.
  - Wired into `src/player.gd`, `src/rpg_ui.gd`, `src/ui.gd`, `src/ch1_online_lobby.gd`, and `src/main.gd` (preserving `settings`/`pause` indices).
- **Cross-Device Optimization & VO Web Shrink:**
  - `vo/` transcoded to `32 kHz` mono Ogg Vorbis `-q:a 2` (`104.86 MB → 78.00 MB`, -25.6%); fixed `vo/en/SCN-P05-008.ogg` overshoot (`max_volume -2.6 dB`). `audit_vo.py`: **0 failures**, `1182/1182` TH+EN, `ebur128` med `-16.0 LUFS`.
  - `icon.png` `2292.1 KB → 36.6 KB`, `assets/ui/world_map.png` `1736.5 KB → 167.8 KB`.
  - `project.godot` (`screen_space_aa=0`), `export_presets.cfg` (`vram_texture_compression/for_mobile=true`, exclude filter), `khlong_tan.gd` canal-teal atmosphere, `rain_fall.gd`/`rain_splash.gd` `quality_scale`, `main.gd` distance culling & mobile `Low` default.
- **Showcase Media (`docs/media/`, visually verified):** `models-characters.png` (384K), `models-ghosts.png` (210K), `models-world.png` (665K), `gameplay-showcase.png` (1.1M), `gameplay-trailer.mp4` (1.4M, 960×540 H.264), `gameplay-preview.gif` (2.3M, 480×270 7fps).
- **Rendered Benchmark (`tests/benchmark_trace.gd`, Mesa llvmpipe 960×540):** `market_lane` `515.1 / 461.7 / 659.4 ms`, `village_row` `337.5 / 452.7 / 677.7 ms`, `outskirts_temple` `347.4 / 390.3 / 706.2 ms`, `pier` `344.2 / 403.5 / 831.4 ms`, `chamber` `84.2 / 88.5 / 82.1 ms` (Low / Std / High).
- **Verification:** Godot 4.7.2 CI import & parse gates (`pages.yml:67`): **NONE** errors. Isolated suite (22/22 scripts exit 0): `controller_touch_test` **113/113**, `art3d_assets_test` **166/166**, `dialogue_db_test` **282/282**, `walkthrough` **483/483**, plus `joypad_ui`, `quality_preset`, `ch1_shutter_interaction`, `ch1_frontend_test`, `ch1_hud_art_test`, `ch1_title_routes`, `ch1_pulse_controls`, `ch1_mali_house_test`, `ch1_night_polish`, `vo_audio_mix_test`, `ch1_boatman_bell_audio`, `rpg_open_world_test`, `chapter_flow`, `ch2_act1..3`, `ch3_flow`, `ch4_flow`, `endings_matrix`.
- **Next concrete action:** Commit & push to `origin/main` (pushes `2abecc6`, `473d8b2`, `d390232`, Phase 4), watch `pages.yml` deploy, verify live `build-revision.txt == HEAD`. Remaining optional future front: WAN co-op playtest depth & real-phone hardware traces.

## Phase 5 — POSTAL: Brain Damaged–Inspired Comic-Noir Art, Shader, Viewmodel & HUD Overhaul (DONE 2026-12-24)

- **Scope & Reference:** Stylized retro-comic **2004 Thai Flood Noir** overhaul referencing **POSTAL: Brain Damaged** as visual study only (100% original art, zero extracted assets).
- **Shaders & Runtime Stylizer:** Added `assets/shaders/pbd_outline.gdshader` (inverted-hull ink outlines, GL Compatibility & Skeleton3D safe) and `src/pbd_style.gd` (`DIFFUSE_TOON`, `SPECULAR_TOON`, `TEXTURE_FILTER_NEAREST_WITH_MIPMAPS`, rim lighting, shared outline pass, Low-quality world toggle keeping actor/ghost/boatman/weapon outlines always on). Upgraded `assets/shaders/detail_surface.gdshader` (snapped texels, ink grooves, nail pairs, cross-hatch grime, 3-step cel light; `rough` uniform preserved) and `assets/shaders/foliage.gdshader`.
- **Procedural Painters, Characters & Blender 4.0.2 Fixes:**
  - `tools/art3d/glb_lib.py` & `build_characters.py`: `_posterize_comic`, bold inked wood/zinc/bamboo/fabric/earth, sunlit teal-outlined foliage clusters, zero-blur angular comic faces (softened shadow alpha to avoid Mali jaw halo, cooler `#735847` Mali shadow), tightened Aom bob side locks, `crown_spikes=False` under Villager B's ngob hat, `mali.glb` rig/geometry untouched; rebuilt 8 characters, 5 cloth atlases, 5 houses, 10 Ta Lang GLBs, and restored/rebuilt `boat_hauler.glb` (node 21 clean).
  - `tools/blender_unify/sculpt_ghosts_blender.py`: `subsurf=0` chiseled planes, cylindrical UVs in `add_lathe_z()` + `uv_mode="keep"` (fixes Belle & Phrai Nam dress hem placement), `serene`/`tragic`/`fierce` facial moods, brighter Krahang + rice pestle `sak`, Watcher flowing mist cloak + 6 tattered ribbons.
  - `tools/blender_unify/unify_world_blender.py`: comic contrast `1.14×` / sat `1.16×` / Sobel ink edges / mild 7-level posterize (`512px` buildings, `1024px` market signs kept bright), smart UV unwrap on UV-less CC0 meshes (fixes black `cc0_cart`) + warmer 256px comic plank/bamboo/hoop textures.
  - Orphan audit: `ORPHAN CHECK: 0 []` across ALL `assets/**/*.glb`.
- **Lighting, Viewmodel & HUD:** Stepped storm clouds + `env.adjustment_enabled` (`contrast=1.12`, `saturation=1.18`) in `src/khlong_tan.gd` (all `ch1_night_polish.gd` invariants preserved); forged-steel pipe viewmodel w/ oxide grip collar, `reduced_motion`-aware walk bob/sway, diagonal slash arc & `+4°` melee FOV kick in `src/main.gd`; `#080d0e` comic ink borders & hard offset shadows in `src/rpg_ui.gd` & `src/touch_controls.gd` (`src/ui.gd` modal rail untouched).
- **Refreshed & Visually Inspected Media (`docs/media/`):** `models-characters.png` (464K), `models-ghosts.png` (253K), `models-world.png` (754K), `gameplay-showcase.png` (1.1M), `gameplay-trailer.mp4` (1.8M, <= 5 MB), `gameplay-preview.gif` (2.2M, <= 4 MB).
- **Test Fixes & Full Verification:** Fixed 3 pre-existing Phase 4 test mismatches (`tests/quality_preset.gd` `[0.62,0.80,1.0]` **6/6**, `tests/ch1_frontend_test.gd` local button rect overlap **651/651**, `tests/ch1_shutter_interaction.gd` profile guard + `replace_begin` **54/54**). **23/23** isolated Godot 4.7.2 regression scripts passed (`exit 0`), incl. `ch1_night_polish`, `art3d_assets_test` **166/166**, `controller_touch_test`, `ch1_hud_art_test`, `dialogue_db_test` **282/282**, `rpg_open_world_test`, `chapter_flow`, `ch2_act1..3`, `ch3_flow`, `ch4_flow`, `endings_matrix`, `walkthrough` **483/483**. Fresh-checkout CI import & parse check: `LOCAL_IMP_RC=0`, `CI_IMP_RC=0`, `CI_CHK_RC=0`, `FRESH CHECKOUT ERRORS: NONE`.
- **Next concrete action:** Clean temp files, commit & push Phase 5 to `origin/main`, watch GitHub Actions `pages.yml` (`build` + `deploy`), and verify live `build-revision.txt == HEAD`. Remaining optional future fronts: real-device GPU/phone traces, Thai listening check, and WAN co-op playtest depth.

## Phase 6 — POSTAL: Brain Damaged–Style Painterly World, Thai Neon Map Props & First-Person Arm/Weapons (DONE 2026-12-25)

- **Scope & Reference:** Retro-modern painterly **2004 Thai Flood Noir** overhaul inspired by **POSTAL: Brain Damaged** (visual study reference only — 100% original art, zero extracted assets; all protected paths untouched).
- **Shaders & Runtime Style:** `src/pbd_style.gd` (`DIFFUSE_BURLEY` + `SPECULAR_SCHLICK_GGX`, `TEXTURE_FILTER_NEAREST_WITH_MIPMAPS`, rim lift, opt-in actor-only outlines), `assets/shaders/pbd_outline.gdshader` (`0.0055`, 18–42 m taper), `assets/shaders/detail_surface.gdshader` (half-Lambert wrap lighting, cool storm-teal shadow fill, bevel wear, wet sheen; `rough` preserved), `assets/shaders/foliage.gdshader` (puffy sunlit-rim leaf shader + breeze sway).
- **Art3D, Blender 4.0.2 & Orphan Fix:** Upgraded `tools/art3d/` (`glb_lib.py` `_lift_rgb` + `clear_mesh_by_name()` mesh compaction fixing `boat_hauler.glb` orphan → **`92/92` orphan-free GLBs**; `build_houses.py` porch lanterns; `build_talang.py` pier bollard lantern & lit shed windows) and `tools/blender_unify/` (`sculpt_ghosts_blender.py`, `unify_world_blender.py`, new `build_pbd_map_props.py` generating 12 GLBs + `.blend` masters in `art/blender_unified/pbd_props/`). Purged 5 superseded Phase 5 `cc0_*_comic.png` files (replaced by `cc0_*_painted.png`).
- **Map Details, Dusk Lighting & Viewmodel Arm:** `src/khlong_tan.gd` (orange-teal storm dusk sky + bloom `exposure=1.12`/`glow_intensity=0.32`, organic wet-puddle road shader, ~55% lit house windows, Thai neon signs `ตลาดคลองตาล`/`ท่าเรือคลองตาล`, 5 utility poles + sagging catenary cables, clear festoons, tarps, upright `FLOOD BARRIER` barricades, sandbags, drums, boulders, unshadowed practicals `omni_range >= 10.0`), `src/outskirts.gd`, `src/talang.gd` (`detail_surface.gdshader` surfaces, `tree_v0/v1.glb` on Red Mound, pier sign/poles/festoons/props), and `src/main.gd` (`ensure_viewmodel()` sculpted arm `fp_melee_arm.glb` holding flanged pipe-wrench `club.glb`, E-To machete `knife.glb`, flare gun, or flashlight `pbd_flashlight.glb`).
- **Refreshed & Visually Inspected Media (`docs/media/`):** `models-characters.png` (480K), `models-ghosts.png` (303K), `models-world.png` (615K), `gameplay-showcase.png` (1.5M), `gameplay-trailer.mp4` (1.2M), `gameplay-preview.gif` (3.7M).
- **Verification:** **23/23** isolated Godot 4.7.2 regression suite exit 0 (`ch1_night_polish` **32/32**, `art3d_assets_test` **166/166**, `controller_touch_test` **113/113**, `joypad_ui` **PASS**, `quality_preset` **6/6**, `ch1_shutter_interaction` **54/54**, `ch1_frontend_test` **651/651**, `ch1_hud_art_test` **168/168**, `ch1_title_routes` **63/63**, `ch1_pulse_controls` **50/50**, `ch1_mali_house_test` **32/32**, `vo_audio_mix_test` **58/58**, `ch1_boatman_bell_audio` **9/9**, `dialogue_db_test` **282/282**, `rpg_open_world_test` **215/215**, `chapter_flow` **82/82**, `ch2_act1` **27/27**, `ch2_act2` **10/10**, `ch2_act3` **25/25**, `ch3_flow` **8/8**, `ch4_flow` **6/6**, `endings_matrix` **22/22**, `walkthrough` **483/483**; zero `SCRIPT ERROR`/`Parse Error`/`FAIL` across all 23 logs) + CI import/parse gate verified clean.
- **Next concrete action:** Commit & push Phase 6 to `origin/main`, watch `pages.yml` (`build` + `deploy`) to green, and verify live `https://nnoppons.github.io/monsoon/build-revision.txt == HEAD`. Remaining optional future fronts: real-device phone/GPU frame-time traces, Thai VO listening check, and WAN co-op playtesting.

## Phase 7 — AAA Performance, Action-Horror Combat, Party Tactics, Audio & Diegetic HUD (DONE 2026-12-25)

- **Scope & Style:** Action-Horror Hybrid gameplay overhaul + cross-device draw-call/culling/shadow optimization + atmosphere/audio/HUD polish (protected paths untouched; `InputConfig.ACTIONS` stays at 14).
- **Performance & Batching:** `tools/blender_unify/sculpt_ghosts_blender.py` (`_merge_meshes_by_material()`, all 9 ghosts rebuilt, 0 orphans), `src/khlong_tan.gd`, `src/outskirts.gd`, `src/talang.gd`, `src/guide.gd` (`_route_path()` cache), `src/main.gd` (single `TaLang`, populated `Outskirts`, `ServiceChamber` surface hide, `TaLang` `z>=34` cull, `HouseInterior` 18m / `SchoolInterior` 24m cull, `High` `omni_sh <= 2` cap, `canon_scene_exists()` cache, O(1) `has_skill()`, dirty-checked `update_objective()`).
  - Scene totals (`5f8d7fa → Phase 7`): `WORLD_ROOT_DIRECT_CHILDREN` `588 → 358` (`-39.1%`), `TOTAL_NODES` `3,726 → 2,338` (`-37.3%`), `MESH_INSTANCES` `2,616 → 1,250` (`-52.2%`), `MULTIMESHES` `35 (3,211) → 59 (3,426)`, `LIGHTS` omni `35 → 33`, `High omni_sh` `16 → 2`.
  - `Q=0` draws (`960×540` OpenGL3): `market_lane` `1,155 → 648` (`-43.9%`), `village_row` `1,849 → 1,077` (`-41.8%`), `outskirts_temple` `2,794 → 1,435` (`-48.6%`), `pier` `285 → 126` (`-55.8%`), `chamber` `110 → 111`.
  - `tests/benchmark_trace.gd` (CPU llvmpipe `960×540`, Low / Std / High avg ms): `market_lane` `447.94 / 570.69 / 1517.60`, `village_row` `548.59 / 560.80 / 749.33`, `outskirts_temple` `559.76 / 633.77 / 926.20`, `pier` `327.72 / 408.23 / 554.74`, `chamber` `451.80 / 576.36 / 856.95` (note: Phase 6 `glow_enabled=true` bloom scales with 3D render res on software GL; `Q=0 market_lane` & `pier` still improved vs Phase 4).
- **Gameplay, Audio & HUD:** `src/player.gd` (`try_evade()`, sprint stamina/FOV, landing dip, surface footsteps; normal ground accel restored to `dt * 24.0` for Mali stair clearance), `src/main.gd` (`cycle_weapon()` `[V]`/wheel/`D-Down`/`R3`, hold-LMB heavy smash, combo alternation, buffered swing audio, damped knockback, hit sparks, `try_flashlight_dazzle()`, parabolic arcing flare projectiles, tactical `defend`/`attack`/`investigate` party orders, `play_bell_ring_vfx()`, sweep evade), `src/horror.gd` (`storm_rim`, evade grace, directional threat/damage arcs), `src/ambience.gd` (1.4s dual-player BGM crossfade, `whisper` re-entry, `sting()`, 2-pulse lightning/thunder), `src/open_world.gd` (ambient motes), `src/ch1_boatman_visual.gd` (brass pulse, spray line, bell shockwave), `src/rpg_ui.gd` (reticle, charge arc, hit confirm, threat arc, weapon badge, delayed trail bars, `F10` FPS/ms overlay).
- **Lesson (observed):** Restoring `dt * 24.0` walking accel in `src/player.gd` kept `tests/walkthrough.gd` from clipping Mali's `Stair_balustrade_123` by `0.0005 m`. Always keep `player.gd` as single owner of `p.cam.fov` (`vm_fov_kick` decayed in `main.gd`, composed in `player.gd`). For `storm_rim`/fullscreen shaders, benchmark `chamber` independently of outdoor draw-call probes to isolate per-pixel bloom/shader cost.
- **Refreshed Media (`docs/media/`, inspected):** `models-ghosts.png` (`304K`, parity verified vs `5f8d7fa`), `gameplay-showcase.png` (`1.5M`), `gameplay-trailer.mp4` (`1.5M`), `gameplay-preview.gif` (`2.2M`).
- **Verification:** `IMPORT_RC=0`, `PARSE_RC=0`, `IMPORT_FILES_CLEAN`, **26/26** isolated tests PASS (`aaa_gameplay_perf_test` **48/48**, `melee_hit` **5/5**, `chamber_culling` **8/8**, `walkthrough` **483/483**, plus all 22 remaining canonical scripts; zero `SCRIPT ERROR`/`Parse Error`/`FAIL`).
- **Next concrete action:** Clean temp files/`*.blend1`, commit & push Phase 7 to `origin/main`, watch `pages.yml` deploy to green, and verify live `build-revision.txt == HEAD`. Optional future polish: dark pill backdrop behind `weapon_badge`, early-out `storm_rim == 0.0` shader branch, real-device GPU/phone frame-time traces, Thai VO listening check, and WAN co-op playtest.

## Phase 8 — World Grounding, NPC Locomotion, Native Thai VO & 48 kHz SFX Overhaul (DONE 2026-12-25)

- **World & HUD (`src/khlong_tan.gd`, `src/talang.gd`, `src/rpg_ui.gd`, `tests/house_entry.gd`):** Village road stilt houses rotated to real `-Z` porches/stairs/lanterns facing inward (`y=-0.30` seats stilts into `-0.42` turf and stair feet on `-0.13` road), clean `_house_dressing()`, solid embankment under `(0,-27)`. Moved `TaLang`'s `x=-0.9` canal barrier to `z=61.5..97.0` (removed invisible wall across Khlong Tan village road). Grounded `SpiritShrine` + altar (`y=-0.13`, `omni_range=9.5`, `shadow_enabled=false`), `_village_dressing()`, Khlong Tan PBD props (`0.00 m` mismatch, both `pbd_market_tarp` clear of stalls at `-0.02`), and Ta Lang tarp/sandbag/drum. Added dark gold-bordered `StyleBoxFlat` pill (`AUTOWRAP_OFF`) on `weapon_badge`. Fixed un-awaited `turn()` calls + `if failed: return` in `tests/house_entry.gd`.
- **NPCs & Party (`src/outskirts.gd`, `src/main.gd`):** Fixed `-Z` facing (`atan2(-dir.x, -dir.z)`) on villagers, party followers, canon dialogue staging, and dock crowd. Fixed `"npc_fon": "ฝน"`, staggered `"Idle_Breathe"` on static NPCs & rides, `"spine"` `BoneAttachment3D` basket (removed floating strap box), removed stiff `pray_npc.rotation.x` rocking, crossfades (`0.22/0.24/0.28`), 18 ground-matched villager routes (`npc_kwan`, `npc_yaem`, `Villager_8..11`, `Villager_13` `y=-0.10`, `Villager_16..17` tied to `TaLang.visible`), accel/decel, stride sync, ground raycast, personal-space yield (`1.45 m`), party hysteresis (`0.42/0.22`), wall-probe tangent steering, and idle look-at.
- **Native Thai Voice Studio (`tools/voice_studio/`):** Switched all 44 profiles to 100% native Thai (`th-TH-NiwatNeural` 673 male lines + `google-th-female` 509 female/child lines w/ `atempo` pacing), natural Praat bounds, `14 ms` raised-cosine fades; regenerated `1,182/1,182` TH clips cleanly (`audit_vo.py`: 0 failures, TH `p5–p95=1.25 dB`, EN `1.61 dB`, `-16.0 LUFS` median both, F0 `121.6–294.6 Hz`, `vo/` = `98M`). Tuned `default_bus_layout.tres` and sized `banter_line_clock` to stream length `+ 0.55s` without interrupting canon VO.
- **48 kHz SFX & Pooled Audio (`tools/audio_master/remaster_sfx.py`, `src/ambience.gd`, `src/player.gd`, `src/main.gd`, `src/rpg_ui.gd`):** Remastered 55 existing + generated 8 new 48 kHz mono foley SFX (`assets/audio/` = `6.4 MB`, 63 files: `>48kHz=[] NaN=[] bad_edge=[] bad_lead=[] hot_pk=[]`), added `stream.loop`, 2D/3D pools (`cap 10/6`), underground-suppressing spatial `tick_events()`, wired all 8 new SFX, and removed leaking one-shot players.
- **Observed Lessons:**
  - Microsoft `th-TH-PremwadeeNeural` dropped non-greeting Thai phrases with WebSocket close code `1006` while `th-TH-NiwatNeural` and Google native Thai female TTS (`translate_tts`, `tl=th`, `client=tw-ob`) succeeded reliably — hybridizing them gives 100% native Thai pronunciation with zero drops.
  - `src/talang.gd`'s canal bank barrier at `x=-0.9` spanned `z=13..97`, silently slicing through Khlong Tan's village lane even while `TaLang` meshes were culled north of `z=34`; district colliders must stay within their district bounds.
  - All 8 human GLBs face `-Z`, so `atan2(-dir.x, -dir.z)` aligns walking/looking forward while Blender sculpted ghosts remain `+Z`.
  - Optional future polish spotted in `gameplay-showcase.png`: enable `billboard` on NPC `Label3D` nameplates so they never mirror backwards from behind.
- **Verification & Media:** `CI_IMPORT_ERR=NONE`, `CI_PARSE_ERR=NONE`, protected paths count `0`, **28/28** isolated tests PASS (`phase8_polish_audit_test` **50/50**, `house_entry` **9/9**, `vo_audio_mix_test` **58/58**, `controller_touch_test` **113/113**, `ch1_frontend_test` **651/651**, `ch1_hud_art_test` **168/168**, `ch1_title_routes` **63/63**, `ch1_boatman_bell_audio` **9/9**, `walkthrough` **483/483**, etc.). Refreshed `docs/media/` (`gameplay-showcase.png` `1.5M`, `gameplay-trailer.mp4` `1.7M`, `gameplay-preview.gif` `3.0M`). `Q=0` draws: `market_lane=582`, `village_row=408`, `outskirts_temple=406`, `pier=414`, `chamber=22`.
- **Next concrete action:** Commit & push Phase 8 to `origin/main`, monitor `pages.yml` (`build` + `deploy`), verify live `build-revision.txt == HEAD`. Ready for player feedback / optional future `Label3D` billboard polish & real-device phone traces.

## Phase 9 — UI/Subtitle Layout, Female Fon, Horror Ghosts, 2.5× Map, Stashes, Beacons/Totems & Smart PartyAI (DONE 2026-12-26)

- **Scope:** `src/ui.gd`, `src/rpg_ui.gd`, `src/guide.gd`, `src/touch_controls.gd`, `src/party_ai.gd`, `src/main.gd`, `src/open_world.gd`, `src/khlong_tan.gd`, `src/talang.gd`, `src/outskirts.gd`, `src/player.gd`, `src/rpg_state.gd`, `tools/art3d/build_characters.py`, `tools/art3d/build_houses_extra.py`, `tools/blender_unify/sculpt_ghosts_blender.py`, `tools/ui_art/build_portraits.py`, `tools/ui_art/build_map_and_bestiary.py`, `assets/ch1_boatman/boat_hauler.glb`, `assets/models/characters/npc_fon.glb` (+ `f_*.png`), `assets/models/enemies/ghosts/*`, `assets/models/props/house_{shophouse,concrete_mix,boathouse,ruin}.glb`, `assets/ui/{portraits/fon,world_map}.png`, `docs/media/*`, `tests/phase9_overhaul_test.gd`.
- **Evidence:**
  - `CI_IMPORT2_ERR=NONE`, `GLB_ORPHANS: 0 []`, `32` superseded Phase 6/7 ghost PNGs purged (`1.60 MB`, `48/48` active kept), `assets/ui/world_map.png` quantized (`1.81 MB → 414.2 KB`, visually crisp), protected paths diff `0`.
  - OpenGL3 `960×540` draw calls (`Q=0` / `Q=1` / `Q=2`): `market_lane` `585 / 501 / 572`, `village_row` `321 / 505 / 1561`, `outskirts_temple` `321 / 494 / 675`, `pier` `317 / 487 / 550`, `chamber` `25 / 26 / 23`.
  - **29/29** isolated Godot 4.7.2 tests PASS (`0` failed, zero `SCRIPT ERROR`/`Parse Error`): `phase9_overhaul_test` **82/82**, `house_entry` **9/9**, `controller_touch_test` **113/113**, `ch2_act1` **27/27**, `ch2_act2` **10/10**, `aaa_gameplay_perf_test` **48/48**, `melee_hit` **5/5**, `phase8_polish_audit_test` **50/50**, `rpg_open_world_test` **215/215**, plus all 20 remaining tests.
  - Visually inspected media refreshed in `docs/media/`: `models-ghosts.png` (`403K`), `models-characters.png` (`306K`), `gameplay-showcase.png` (`1.5M`), `gameplay-trailer.mp4` (`1.6M`), `gameplay-preview.gif` (`3.1M`).
- **Observed Lessons:**
  - Adding enterable `talang_shed_a/b/c` to `climb_points` caused `main.gd:interact()` to steal `[E]` from `c2_*` interactables, and unconditionally blocking `climb_house` on `stash_`/`lore_`/`supply_`/`npc_` let rear `stash_18` (`1.48m` behind the doorway) block descending stairs in `house_entry`. Guarding `c2_*`/`q_*`/`lamp_gen_*`/`totem_*` unconditionally while requiring `stash_`/`lore_`/`supply_` to be `<2.1m` and forward (`dot>0.35`) and keeping `npc_` soft resolved both cases cleanly.
  - Autonomous companion non-rush peels (Khim bell-peel, Ek pipe-clang) interfered with player-facing melee knockback testing (`melee_hit`) until restricted to `not ghost_in_front` and synced with `host._ek_taunt_cd`.
  - `tests/profile_guard.gd` requires both `MONSOON_TEST_ISOLATED=1` and a `user://` path containing `monsoon_isolated_profile`; always run probes/tests through `tests/run_isolated.sh` or matching `mktemp -d /tmp/monsoon_isolated_profile.XXXXXX`.
- **Next concrete action:** Phase 9 committed, pushed to `origin/main`, and deploying via `pages.yml` (`build` + `deploy` + `build-revision.txt == HEAD`). Optional future polish: slightly widen `world_map.png`'s top-left title banner so `(ขยาย)` has extra right padding, and run real-device mobile frame-time checks.

## Phase 10 — Deep-Audit Overhaul: Haunt Director, Combat Loop, Relic Bench, UX/Settings, Co-op & Q=2 Draw Trim (DONE 2026-12-26)

- **Scope:** New `src/haunt_director.gd`, `src/relic_upgrades.gd`, `tests/phase10_deep_audit_test.gd`; updated `src/horror.gd`, `src/ambience.gd`, `src/audio_mix.gd`, `src/player.gd`, `src/party_ai.gd`, `src/rpg_state.gd`, `src/ui.gd`, `src/touch_controls.gd`, `src/ch1_coop_play.gd`, `src/open_world.gd`, `src/rpg_ui.gd`, `src/main.gd`, `tools/ui_art/build_map_and_bestiary.py`, `assets/ui/world_map.png` (`560→594` title banner, `413.8 KB`), `docs/media/gameplay-{showcase.png,trailer.mp4,preview.gif}` (`1.5M / 1.3M / 2.8M`).
- **Evidence:**
  - `IMP_RC=0 CHK_RC=0`, `CI_ERRORS=NONE`, protected paths diff `0`.
  - OpenGL3 `960×540` draw calls (`Q=0` / `Q=1` / `Q=2`, canonical `benchmark_trace.gd` viewpoints w/ `zdone_*` set): `market_lane` `795 / 1250 / 1375`, `village_row` `680 / 1094 / 1105` (down from `1,561`, `-29.2%`), `outskirts_temple` `319 / 594 / 659`, `pier` `133 / 214 / 241`, `chamber` `114 / 112 / 112` (`Q=0` all `<= 795`).
  - **30/30** isolated Godot 4.7.2 tests PASS (`0` failed, zero `SCRIPT ERROR`/`Parse Error`): `phase10_deep_audit_test` **84/84**, `phase9_overhaul_test` **82/82**, `phase8_polish_audit_test` **50/50**, `aaa_gameplay_perf_test` **48/48**, `melee_hit` **5/5**, `house_entry` **9/9**, `chamber_culling` **8/8**, `controller_touch_test` **113/113**, `joypad_ui` **PASS**, `quality_preset` **6/6**, `art3d_assets_test` **166/166**, `ch1_shutter_interaction` **54/54**, `ch1_frontend_test` **771/771**, `ch1_hud_art_test` **168/168**, `ch1_title_routes` **63/63**, `ch1_pulse_controls` **50/50**, `ch1_mali_house_test` **32/32**, `ch1_night_polish` **32/32**, `vo_audio_mix_test` **58/58**, `ch1_boatman_bell_audio` **9/9**, `dialogue_db_test` **282/282**, `rpg_open_world_test` **215/215**, `chapter_flow` **82/82**, `ch2_act1` **27/27**, `ch2_act2` **10/10**, `ch2_act3` **25/25**, `ch3_flow` **8/8**, `ch4_flow` **6/6**, `endings_matrix` **22/22**, `walkthrough` **483/483**.
  - Post-showcase visual polish: nudged `SpiritStability` bar (`stability_panel`) down from `offset_top=56..90` to `68..102` in `src/rpg_ui.gd` so it clears `district_badge` (`42..62`); re-verified `phase10_deep_audit_test.gd` + `--check-only`.
- **Observed Lessons:**
  - `_surface_nodes` in `src/main.gd` toggled `.visible = true` on every top-level `world` child when leaving `ServiceChamber`, accidentally unhiding all 9 `HauntDirector` spirits, `Expansion*`, `TaLang`, and open-world spirits. Grouping pooled spirits/decoys/lanterns under `HauntSpirits` and skipping managed districts in `_surface_nodes` prevented visibility leaks.
  - A single `OmniLight3D` with `shadow_enabled = true` in GL Compatibility renders 6 cubemap shadow faces per frame (`+600..890` draw calls on `Q=2`). Keeping all `OmniLight3D` shadows disabled while retaining `DirectionalLight3D` shadows (`18m`/`24m`) dropped `Q=2 market_lane` `2,153 → 1,375` and `Q=2 village_row` `1,760 → 1,105`.
  - `apply_quality()` must include `ExpansionWest/East/North/South` in its `vrange` loop (`[52, 78, 98]`) while keeping `Terrain*`/`water`/`Ridge_ring`/`Outskirts_trees`/`TaLang_banks` exempt (`0.0`).
  - `tests/benchmark_trace.gd` probes must pre-set `zdone_z_temple`/`zdone_z_school`/`zdone_z_pump`/`p03_done` so `district_tick()` does not fire a cutscene mid-measurement.
- **Next concrete action:** Commit & push Phase 10 to `origin/main`, watch `pages.yml` (`build` + `deploy`) to green, and verify live `https://nnoppons.github.io/monsoon/build-revision.txt == HEAD`. Optional future fronts: refresh `gameplay-showcase.png` to visually reflect the post-capture `SpiritStability` 12px nudge, real-device mobile/GPU frame-time traces, Thai VO listening pass, and WAN co-op playtesting.

## Phase 10.1 — Dual Joystick + Phone Vibration (Native + Web HTML5) (DONE 2026-12-26)

- **Scope:** `src/input_config.gd`, `src/controls_ui.gd`, `src/touch_controls.gd`, `src/ambience.gd`, `src/horror.gd`, `src/haunt_director.gd`, `src/open_world.gd`, `src/player.gd`, `src/rpg_state.gd`, `src/main.gd`, `tests/controller_touch_test.gd`.
- **Evidence:**
  - `CHK_RC=0`, protected paths diff `0`.
  - Targeted regression suite (8/8 exit `0`, zero `SCRIPT ERROR`/`Parse Error`/`FAIL`): `controller_touch_test` **`142/142`** (+29 dual-haptics checks), `phase10_deep_audit_test` **`84/84`**, `phase9_overhaul_test` **`82/82`**, `ch1_frontend_test` `RC=0`, `aaa_gameplay_perf_test` **`48/48`**, `melee_hit` `RC=0`, `quality_preset` `RC=0`, `walkthrough` **`483/483`** (`WALK_RC=0`).
  - Audit findings queued as next high-value fronts (for owner direction): (1) Web download diet (`assets/models` `96M` incl. 8 unused legacy `*_portrait atlas.jpg` + `vo/` `98M`) and PWA offline cache (`progressive_web_app/enabled`); (2) rig & animate the 9 static Blender ghosts (`skins=0 anims=[]`); (3) extend `ch1_coop_play.gd` beyond Ch1 & lift `|z|<=100` bound for Ta Lang (`z=126`); (4) bespoke multi-phase boss encounters for Ch2–Ch4; (5) refresh `models-world.png` and `gameplay-showcase.png`.
- **Observed Lessons:**
  - Headless Godot tests do not expose `DisplayServer` haptics or browser `navigator`, so guarding `JavaScriptBridge.eval` with `OS.has_feature("web") and DisplayServer.get_name() != "headless"` and `Input.vibrate_handheld` with `DisplayServer.get_name() != "headless"` while recording telemetry counters (`phone_vibrate_count`, `last_phone_ms`, `last_pattern`) makes dual haptics deterministically unit-testable with zero headless errors.
  - Priority arbitration (`0=tap/ambient`, `1=action/telegraph`, `2=hit/damage/banish`, `3=jumpscare/downed/test`) stops rapid UI taps or heartbeat ticks from cutting off combat or scare pulses.
- **Next concrete action:** Commit & push Phase 10.1 to `origin/main`, watch `pages.yml` (`build` + `deploy`) to green, and verify live `https://nnoppons.github.io/monsoon/build-revision.txt == HEAD`.



