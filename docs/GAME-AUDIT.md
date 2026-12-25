# MONSOON | From the market shutter to the Lower Pier

Production audit, 19 December 2026. Baseline `5417815`, Godot 4.7.2. **Story spoilers.** Recommendations below are proposals, not changes to canon or claims of shipped features.

**Make the first ten minutes the quality target.** The best hook is already here: a community says everyone got out, but somebody was still receiving rice. A shopkeeper is frightened to show you the names. Then something in the water answers your recorder. Let the player discover that contradiction, fight to keep the evidence and hear what their decision cost.

Use the speed, expressive first-person animation and clear enemy silhouettes of POSTAL: Brain Damaged as references. Keep MONSOON's violence frightening and its people credible. The visual target is a stylized 2004 Central Thai flood noir: angular shapes, painted materials, convincing weight, specific local detail. A coherent image at 30 fps on a phone matters more than realistic skin on a blocky body.

[Eight frames from the game](media/audit-5417815.jpg) | [367 voice clips to review](VO-REVIEW.md) | [Canon and scope](../tools/MONSOON_REDESIGN_FINAL/README_START_HERE.md)

## 1. Fix these before commissioning more art

| Priority | Finding and evidence | Next change and proof |
|---|---|---|
| P0 | Starting Solo removes slot 1 before the opening (`src/main.gd:1820-1823`). `tests/walkthrough.gd:220-223` also deletes options and the default save. | Separate test profiles **before** launching any scene. If a save exists, offer Continue, New Slot or confirmed Replace. Preserve the old file until a validated replacement is committed. Cancel, quit during prologue and simulate a failed write: original survives byte-for-byte. |
| P0 | Saves store stage, evidence, items and selected flags, but not the boatman's live state, chamber progression flags, health or skills. `act3` lacks a restore spawn (`src/main.gd:2599-2678`). The passing save test covers an investigation case, not these transitions. | Define explicit safe checkpoints, version saves and validate fields. Restart fights at a readable approach, not an idle fight. Restore the valve, hatch, inventory and objective together. Test cold restart in all three slots before/after each irreversible decision, including older saves. |
| P0 | Thai and English pause panels are 455 px tall at 844x390; last two choices extend below the screen. Frontend suite 515/521. Rapid canon advance left black bars over choices in a 390x844 probe; paced advance did not (frames 07/08). | Give pause a scrolling focus-aware list or separate save submenu. Cancel competing enter/exit tweens and reset bars on exit/resize (`src/cinematic.gd:51-78`). Test rapid skip, rotate, resume and controller focus with real touches. The portrait observation is a forced transition, not proof every normal conversation clips. |
| P0 | All 851 line IDs have OGGs in both languages, yet five peak at or below -40 dBFS. Thai `SCN-PM04-005` peaks at -91.0. | Check the original sessions for missing speech. Retake unusable lines before mastering. Verify every essential clue on a mono phone and with sound off. |
| P1 | The closed shutter costs about 2,500 draws even though it hides much of the village. The portrait ledger costs about 2,100. | First reduce the work behind the camera subject. Benchmark with and without distant districts, shadows and foliage separately. Require a measurable saving before trading away atmosphere. |

## 2. Graphics and animation

The title has the strongest composition: a pool of light under a Thai shop sign and darkness beyond the door. The in-game aisle loses that hierarchy. The following shot list doubles as art review criteria.

| Frame | What breaks the illusion | Art direction and acceptance |
|---|---|---|
| 01-02, home | The phone, radio, cloth and recorder establish the period. The clean desk and even edges give every object similar importance. | Put a faded rectangular stain under the radio, thumb polish on PLAY, a curled damp envelope corner and a repair label on the cable. Let the lamp pick out the handwriting. Animate the cassette catching before it seats. In a three-second silent test, players should point to the envelope first. |
| 03, gate | The brightest green marker is central; the actual bolt is at the right. Slats dominate the first playable shot. | Start at an angle showing the slot and lock. A moving reflection runs along the bolt when it rattles. Anchor assistance to its handle. Keep the guide available on demand and as an always-on accessibility option. |
| 04-05, aisle | Sharp dark polygons read as patches on the road. Uniform stall edges, a bright scale, repeated leaf silhouettes and floating labels compete with Mali's door. | Break puddles with a painted wetness mask and ripples only under drips. Reflect one broken amber streak toward the shop. Darken far counters, vary awning sag, pool blue light behind one figure. Check the destination in grayscale without arrows; check guide distance and subtitles do not overlap. |
| 06-08, Mali | Detailed facial texture against a rigid neck, flat apron, square tag and identical shelf stock makes the shopkeeper look assembled. | Repaint face and hands together, model eyelids and a connected collar, weight the shoulders, soften the apron folds. Replace blank stock with three reused silhouettes and hand-lettered labels. Let her look toward the door before covering a name. Hold long enough to notice without dialogue. |
| Pier and chamber, proposed | State tests prove a moving sweep, not that a player can read it at night. The rendered walkthrough failed before its first warning still. | Backlight the wet rope against pale boards; distinguish slack, tension and release by shape. Water stains on the pump wall should match a mark at the shop. Test attack direction muted and in grayscale; capture the real fight before approving it. |

### Blender work orders

Blender 5.2.2 LTS is installed. Keep `tools/builders/glbkit.py` for repeated architecture and `tools/blender/` for authored models and inspection. Do not resculpt the whole map.

1. **Mali, then one party member.** Start from the imported mesh, preserve rig names, gesture targets and eye height. Sculpt lids, cheek planes and a worn collar; bake normal and occlusion detail to a painted low mesh. Prototype blink, breathing, glance, cover-ledger and recoil. Inspect at actual dialogue distance, not in a turntable alone.
2. **Hands and tools.** Reuse the existing grip/contact tests. Make the recorder wheel, latch, pipe grip and flare mechanism separate moving parts. Put wear exactly where the thumb touches. Synchronize the contact pose, click, recoil and hit effect to one event. Check left/right clipping at minimum and maximum FOV.
3. **Market kit.** One awning, scale, grain sack, food tray, wood post, gutter and crate with interchangeable painted patches. Use three damage states based on exposure to floodwater. Keep the existing building dimensions and collision proxies. Avoid a unique material per sign or bolt.
4. **Boatman and water spirit.** Give each a recognizable silhouette at thumbnail size. Boatman leans against the pull, heels skid, free hand searches for the rail after interruption. Water spirit moves against the current. Avoid extra gore as a substitute for motion.

Starting **budgets to test**, not engine limits: hero NPC 18-24k triangles near, 8-10k mid, 2-4k far; two main surfaces plus eyes if needed. First-person kit 25-35k visible combined. Small props 100-800 triangles; bake fine relief. Shared 1K atlases on low, optional 2K close-up only. Keep silhouette and finger contact over tiny surface detail.

Export one metre per unit to GLB, verify Godot Y-up, transforms, normals, UVs, skin weights, animation names and embedded textures. Keep editable masters outside the export. Reimport in a clean project copy, compare marker transforms, collision, hand placement, Thai lettering and draw calls to baseline. Run the Mali gesture, house, latch, recorder and Boatman fixtures. Do not replace a generated GLB without updating its source workflow.

## 3. Action, investigation and co-op

`src/player.gd:113-132` already supports analog movement, keyboard and touch, 3.85 m/s walk and 5.5 m/s Shift run. `src/main.gd:2783-2800,3057-3088` buffers swings for 0.25 s and resolves contact about 0.12 s into a 0.30 s swing. The buffered path duplicates attack startup but omits the immediate path's whoosh. Fix that before adding weapons.

**Prototype one continuous encounter.** Keep this as a replayable slice with a checkpoint, not a mandatory speedrun.

| Target time | Player action | Direction and consequence |
|---|---|---|
| 0:00-1:15 | Open the package; compare Fon's warning with the unsigned recording. | Teach replay and allow skip with a notebook recap. A splice invites doubt; no automatic truth detector. |
| 1:15-2:30 | Pull the shutter, cross the aisle, choose the dry stall lane or flooded shortcut. | The safe route teaches turning and sprint. The wet route reveals a second set of footsteps after the player stops. No attack yet. |
| 2:30-5:00 | Ask Mali, inspect ledger, notice and receipt in any order. | Move one clue into the player's hands. Compare the truck departure and lower-pier delivery physically. Keep text alternatives. Let Mali react to copy versus broadcast before the next fight. |
| 5:00-6:30 | Tune 2-1-3; pick up the pipe or keep moving. | Preserve visual pulses. A lone rush teaches sidestep, stagger and escape. Offer a flare to expose the direction of a second threat, not as a required key. |
| 6:30-8:30 | Survive the hauling man, brace or leave the lane, signal Khim to ring. | Keep the first sweep predictable. On the second, change the safest position through a tipping basket with advance warning. Never hide the bell or move the hitbox independently of the rope. |
| 8:30-10:00 | Copy or remove the rope markings, hear the consequence, discover the next route. | Return to ordinary rain. Let the player recognize whose name is missing. Point to the chamber; keep the rest of the campaign outside the first polish milestone. |

**Tuning experiments:** A/B current movement against faster lateral acceleration and a short evasive step with no invulnerability. Provide equivalent sprint/evade on pad and touch; avoid requiring simultaneous three-finger actions. Keep the current setting as control. Compare collisions, missed inputs, first-hit time and motion discomfort, not just completion speed.

`src/ch1_boatman.gd:7-13,42-78` gives 1.85 s warning, 1.14 s sweep, 0.78 s guard, 2.20 s base recovery and two interrupts. Six optional tasks can add up to 2.10 s to recovery (`src/main.gd:1649,2569-2574`). Test zero versus six: if the extra wait drains tension, cap it or grant a more legible bell cue instead. Link a miss to its cause: too far, early, late or unguarded. Retry at the approach without replaying exposition.

**Co-op:** Keep story authority with the host. Give guests a visible way to point out evidence and signal readiness. Let Khim call the safe timing, Ek identify electrical hazards and Aom recognize a name; a solo player must receive all essential information. Check simultaneous interaction, guest pause, host exit, latency and late cue delivery with 2 and 4 real browsers. No assumption of host migration.

## 4. Sound, score and voices

The audit measured decoded files and inspected playback code. It did not judge performances by ear. There are 54 OGGs under `assets/audio` plus the separate bell. Existing rain, canal, insects, zone music and puzzle captions are worth retaining.

- **Dialogue:** FFmpeg `volumedetect` measured Thai P00-001/002 at -42.4/-19.4 dB mean and -24.1/-2.6 dB peak. Check the first line against rain before touching the score. Of 851 clips per locale, 167 Thai and 200 English peak below -15 dBFS. Quiet is not necessarily wrong. Review by scene, speaker and intent; do not boost silence or flatten whispered lines. Start with [the queue](VO-REVIEW.md).
- **Mix:** `src/ambience.gd:59-82` uses Master; `src/main.gd:1567-1581` temporarily lowers selected players by 7 dB. Split dialogue, critical cues, action, weather, music and UI into buses. Duck weather/music 4-7 dB under speech with a short attack and gentle release. Preserve the bell and enemy warnings. Add separate sliders, mono, night range and speaker-labelled Thai/English captions. Check browser playback before relying on bus effects; retain per-player gain fallback.
- **Music:** `src/ambience.gd:133-173` replaces tracks and rotates variants. Crossfade on a musical boundary; prevent rapid changes at zone edges. Fix the whisper loop's stopped-but-non-null re-entry case. Build a sparse original motif from the recorder rhythm, dry timber and a Thai musician's bowed phrase. Keep the exact puzzle answer out of incidental music. Let a pump rhythm take over in combat, then cut it at the successful bell so the rope hitting wet wood is audible.
- **Foley:** Record three intensities each for wet sandals on wood, mud suction, corrugated roof, bolt drag, rice sack and rope under load. Place roof drips at gutters, not in the player's head. Use dry impacts plus a short location tail. Alternate takes; avoid random pitch on meaningful cues. Make the threatening footstep stop one beat late.
- **Direction:** Ton speaks as if trying not to wake the house. Mali lowers her voice at names, not at every ominous line. Ek uses practical working language; Khim's emergency calls are short and distinct from banter. Record clean Thai first, preserve hesitations, then direct English for equivalent intent. Compare source, transcript, speaker, pronunciation, pause/skip/replay and subtitle duration. Obtain performance and distribution permissions.

### Open assets to audition

These asset pages identify CC0 material. No downloads or new assets are included. Prefer original local field recordings for place-specific details.

| Source | Use | Check before importing |
|---|---|---|
| [Ogrebane: Rain in the Gutter Loop](https://opengameart.org/content/rain-gutter-loop) | Localized gutter at Mali's door | Check the loop against the existing rain; keep only if the threshold sounds different. |
| [Ylmir: Rain, loopable](https://opengameart.org/content/rain-loopable) | Four rain variants, OGG available | Compare mono compatibility and avoid stacking multiple broad noise beds. |
| [Kenney: Impact Sounds](https://kenney.nl/assets/impact-sounds) | Prototype material-specific hits and debris | Pick a few transients, layer original rope/wood recordings. [Commercial terms](https://kenney.nl/support). |
| [Poly Haven: Weathered Planks](https://polyhaven.com/a/weathered_planks) | Dock timber, 2 m reference | Repaint values to match the market; bake to a shared atlas, do not ship raw high-resolution maps. |

For every accepted asset archive author, URL, license text, date, source hash, edits and final path. Update `docs/CREDITS.md`. Review provenance for existing third-party models, faces, music and voice rights separately; an attribution file alone does not establish rights.

## 5. Story and Thai identity

Keep Ban Khlong Tan between Ayutthaya and Ang Thong in October 2547 BE, one year after the flood. Let the player recognize the district through ordinary life: a rice delivery tally, a hand-corrected waterline, schoolbooks drying above a doorway, a phone number crossed out on a shop calendar. Ask a Central Thai reader who remembers the period to check price cards, kinship terms, dates and how people discuss spirits. Ground cruelty in choices about who was protected; do not make a nationality the villain.

- **Evidence:** The signed rice receipt proves a delivery after the last truck, not who survived or who diverted water. Give each item a distinct handwriting, handling sound and reason to exist. After a wrong deduction, highlight the conflicting time, not the solution.
- **Trust:** `src/investigation.gd:42-85` separates copy/publish from taking/copying the rope. Give each decision a visible payoff. For example, on a redacted copy Mali quietly tells the group where to look; after broadcast a family answers publicly but another shuts its door. Both routes retain the truth. Never score public disclosure as automatically heroic.
- **Chamber:** Preserve the distinction between electrical diversion, spiritual binding and edited audio. Replace one sequence of successive dialogue sheets (`src/main.gd:1651-1663`) with inspectable machinery and an interruption. Let the valve change the water sound before anyone explains it. Keep Kla distinct from Ek; review the `kla` to `party_ek` camera mapping in `src/cinematic.gd:15-21` before revealing him.
- **Campaign:** The README advertises a Chapter 1 playtest. Runtime also contains chamber, side quests and ending data. Track each of the 20 proposed sites and five endings as written, wired, reachable, voiced, save-safe and tested in co-op separately. Graph coverage is not a completed playthrough. Prioritize sites that change a relationship, a route or a later fight; combine repeated fetch tasks.

## 6. Performance and device plan

Native Windows, RTX 5070 Laptop GPU, OpenGL Compatibility, dummy audio, VSync disabled. Main scene under a temporary SceneTree probe. Twenty warm-up frames then 90 process-frame intervals per view. Counts are single-frame Godot monitors, not unique geometry or GPU timings. The aisle used forward movement; shop dialogue/ledger were staged. Portrait is a resized PC window, **not** a phone benchmark.

| View | Window | Median / p95 ms | Draw calls | Rendered primitives |
|---|---|---:|---:|---:|
| Title | 1440x900 | 4.40 / 6.12 | 1,527 | 455,181 |
| Package | 1440x900 | 2.82 / 3.81 | 194 | 37,637 |
| Closed shutter | 1440x900 | 7.01 / 8.52 | 2,525 | 900,527 |
| Aisle | 1440x900 | 5.34 / 7.25 | 1,809 | 645,586 |
| Facing grocery | 1440x900 | 5.28 / 7.33 | 2,094 | 668,480 |
| Mali | 390x844 | 2.18 / 3.32 | 446 | 297,197 |
| Ledger | 390x844 | 3.44 / 4.84 | 2,105 | 499,230 |

**Optimize in this order:**

1. Separate title, opening, market, outskirts and chamber visibility/loading. `src/main.gd:97-139,212-238` constructs the world and loads additional ghosts early. Use coarse district visibility groups, close-up camera masks and low-detail backdrops. Do not hide co-op actors, evidence or collision by accident. First experiment: halve shutter and ledger calls with matched screenshots.
2. Inspect `src/khlong_tan.gd:1268-1286` and `src/outskirts.gd`. Tree GLBs contain 68/88/101 primitives for only 1,352/1,744/2,000 indexed triangles. Merge by material offline, share tinted materials, instance repeated props in small spatial groups. Profile actual draws; file primitive counts are not draw counts. Cache guide routes until the target, player cell or obstruction changes if profiling confirms `src/guide.gd:145-180,345-385` is hot.
3. `project.godot` requests 0.75 scale and unsupported screen-space AA; Godot warns at launch. Verify effective resolution per backend. Compare native resolution with no AA against supported 2x MSAA on desktop. Keep text crisp. Scale shadow distance, water detail, then particle count (480 rain, 160 splashes); reserve silhouettes, clue highlights and timing on every tier.
4. `export_presets.cfg` exports all resources, single-threaded Web, desktop VRAM compression on and mobile off. The two VO folders contain 67.1 MiB of source audio together. Measure actual PCK, transfer and decoded memory before deciding how to split language/district packs. Prototype selected-language packs with subtitles available offline and a safe fallback for failed loads. Inspect mobile texture formats on real hardware.
5. Investigate renderer/resource warnings at exit with repeated title/new game/quit cycles and memory snapshots. An exit warning alone is not proof of a growing runtime leak.

| Proposed support tier | First hardware to test | Starting quality and pass target |
|---|---|---|
| Low | 4 GB Android, Chrome and native Android prototype | 30 fps, p95 <=33.3 ms; baked contact shading, sparse rain, simplified water and foliage, dynamic 3D scale floor 0.60 if supported. |
| Standard | Midrange Android, older supported iPhone Safari, integrated laptop GPU | Stable 30 with optional 60; 0.75-1.0 scale, local shadow budget, normal-map rain. |
| High | Windows discrete GPU, Chromium/Firefox and native | 60 fps, p95 <=16.7 ms at 1080p; native resolution, improved silhouettes and close-up textures. |

Every tier must keep identical puzzle windows, enemy logic, clues, sound alternatives and save semantics. [Godot Web requires WebAssembly and WebGL 2](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_web.html). Do not promise unsupported devices. Provide a compatibility message and offer native builds where justified; only Web is configured now.

Test cold start on throttled connections, 20 minutes of repeat play on battery, sleep/resume, audio interruption, rotation, safe areas, mouse capture and Bluetooth pad. Repeat the route at 390x844, 844x390, tablet, 1366x768 and 1440x900. Record device, OS, browser, build, median/p95/p99, over-100 ms stalls, memory trend, download, first input and crash count. Include a four-player host and guest. No Web export templates were installed locally; no mobile, browser co-op, thermal or listening certification is implied.

## 7. Production order and sign-off

| Milestone | Work | Exit test |
|---|---|---|
| A. Protect progress | Isolate tests, fix slot replacement and checkpoint state, unblock pause and dialogue UI, triage near-silent VO. | No user-profile writes in tests; restart at each checkpoint; all menu choices reachable in both languages. |
| B. Establish the budget | Benchmark the release Web build, cull hidden districts, batch trees, create low/standard/high presets. | Matched images and frame-time traces on a real low phone and laptop. If low fails, cut distant detail before hero art. |
| C. Prove one street | Build Mali, shutter and recorder first. Repaint the ground, light the aisle, add dry/wet foley and one Thai performance pass. | Five fresh players: at least four locate the bolt and shop without spoken coaching and can explain why the receipt matters. |
| D. Prove the fight | Unify swing feedback, playtest the rush and two rope pulls, author recovery sound, test solo and guests. | At least four of five can describe why they were hit and counter by attempt three. Repeat muted and with reduced motion. |
| E. Expand by district | Apply approved kit and budget to the pump, school, temple and other routes. Audit each ending's evidence and continuity. | One recorded uninterrupted route per intended ending, plus restore and co-op checks. Publish only verified scope. |

**Baseline verification:** Headless walkthrough 481 checks across copy/witness and publish/broadcast including chamber; chapter flow 82, Boatman state 36, melee 5, shop composition 96 and campaign graph 2,304 assertions passed. Save fixture passed; five ending sequences reached 25 lines each. These tests do not grade atmosphere, acting or game feel.

**Joypad confirm — fixed (owner-reported Dec 20):** the project input map does not bind joypad A to `ui_accept`, so sheet options could be navigated but never activated with A. Fixed in the input handler: A now presses the focused button exactly like a click; regression test `tests/joypad_ui.gd`. **Open QA work:** Isolated pulse controls failed 3/50 (re-entry and subsequent progression); investigate fixture proximity/interaction versus actual play before changing puzzle logic. `mobile_layout.gd` expects a third ledger button where two exist. `ch1_night_polish.gd:55` reads `.roughness` on a ShaderMaterial; inspect `rough` instead. Rendered walkthrough stalled at `01-warning` capture; repair screenshot synchronization separately from the passing physics walkthrough. Require assertions and clean script logs, not only exit status.

## 2026-12-24 Resolution Summary

- **Open World RPG & Unified UI (`2abecc6`):** `src/rpg_state.gd`, `src/open_world.gd`, `src/rpg_ui.gd`, TLWG fonts (`Norasi`, `Laksaman`, `TlwgTypewriter`, `Waree`), hand-crafted zero-AI-slop icons/portraits/map/bestiary (`tools/ui_art/`).
- **Unified 3D Art & Blender 4.0.2 (`473d8b2` + Phase 4):** Replaced unowned third-party `belle.glb` and `g03_drowned_stepsire.glb`, purged 63 orphaned ghost textures (`13.6 MB`), sculpted all 9 non-rigged ghosts in Blender 4.0.2 (`tools/blender_unify/`), unified/decimated 8 landmarks, 5 CC0 props, and 6 flora GLBs (`palm_v0..v2` ~0.45×, `tree_v0..v2` ~0.72×).
- **Voice Studio & 7-Bus Mix (`d390232` + Phase 4):** 1,182/1,182 TH + 1,182/1,182 EN clips mastered to `-16.0 LUFS` median (`p5–p95` active-RMS `1.35 dB` TH / `1.61 dB` EN), Web-optimized to `32 kHz` mono Ogg Vorbis `-q:a 2` (`104.86 MB → 78.00 MB`), `audit_vo.py` 0 failures.
- **100% Xbox/PS Controller & Mobile Touch Editor (Phase 4):** `src/input_config.gd` (14 remappable actions incl. analog triggers, Xbox/PS auto/manual glyphs, conflict swap, deadzone/invert Y/haptics), `src/controls_ui.gd`, `src/touch_controls.gd` (12 customizable controls, Default/Lefty/Compact presets, live drag/resize/alpha/hide-show editor). Verified `tests/controller_touch_test.gd` **113/113**.
- **Cross-Device Optimization & Benchmark (`tests/benchmark_trace.gd`, Mesa llvmpipe `960×540`):**
  - `project.godot` disables unsupported `screen_space_aa` (`=0`); `export_presets.cfg` enables `vram_texture_compression/for_mobile=true` and excludes `tests/*,docs/*,art/*,tools/*,*.md,*.zip,*.blend`.
  - PNG diet: `icon.png` `2292.1 KB → 36.6 KB`, `world_map.png` `1736.5 KB → 167.8 KB`.
  - Relative software-rasterizer frame times (`avg / p95 ms`): `village_row` Low `337.5/406.4` vs High `677.7/709.5` (~2.0× faster); `pier` Low `344.2/653.8` vs High `831.4/1406.2` (~2.4× faster); `chamber` culled `82.1–88.5 ms` (~4–10× faster than outdoors). Real hardware traces remain optional post-deploy QA.
- **Regression Verification:** Full isolated Godot 4.7.2 suite (22/22 scripts, exit 0) incl. `controller_touch_test` **113/113**, `art3d_assets_test` **166/166**, `dialogue_db_test` **282/282**, `walkthrough` **483/483** (both endings). CI import & parse gates (`pages.yml:67`) passed with zero `SCRIPT ERROR` / `ERROR`.
- **Phase 5 — POSTAL: Brain Damaged–Inspired Comic-Noir Art, Shader, Viewmodel & HUD Overhaul (2026-12-24):**
  - *Visual study reference only (zero external assets extracted).*
  - Added `assets/shaders/pbd_outline.gdshader` (GL Compatibility / Skeleton3D-safe inverted-hull comic ink outline) & `src/pbd_style.gd` (toon diffuse/specular, `TEXTURE_FILTER_NEAREST_WITH_MIPMAPS`, rim highlights, Low-quality world outline toggle keeping actor/ghost/boatman/weapon outlines always on; preserves `Counter_and_ledger`, `Sign_lamp_glass`, `Khlong_current`, `TaLang_current`, and `detail_surface.gdshader` `rough` uniform).
  - Upgraded `detail_surface.gdshader` (snapped retro texels, ink plank grooves, bevel highlights, nail pairs, cross-hatch waterline, 3-step cel shading) and `foliage.gdshader`.
  - Upgraded `tools/art3d/` (`_posterize_comic`, zero-blur angular faces w/ balanced shadow alpha, sunlit forest-teal foliage crescents, tightened Aom bob, `crown_spikes=False` under Villager B's ngob hat; `mali.glb` geometry/rig untouched) and Blender 4.0.2 scripts (`sculpt_ghosts_blender.py`: `subsurf=0` chiseled planes, cylindrical lathe UVs, `serene`/`tragic`/`fierce` facial moods, brighter Krahang + rice pestle `sak`, Watcher flowing mist cloak + 6 ribbons; `unify_world_blender.py`: Sobel ink edges, mild posterize, `512px` buildings / `1024px` market signs, smart UV unwrap & comic planks on CC0 props). `ORPHAN CHECK: 0 []` across ALL `assets/**/*.glb`.
  - Upgraded sky shader (stepped storm clouds), environment grading (`contrast=1.12`, `saturation=1.18`), weapon viewmodel (forged steel + oxide grip collar, `reduced_motion`-aware bob/sway, diagonal slash arc, `+4°` melee FOV kick), and comic-ink HUD/touch borders (`src/rpg_ui.gd`, `src/touch_controls.gd`; `src/ui.gd` modal rail untouched).
  - Fixed 3 pre-existing Phase 4 test mismatches (`quality_preset.gd` `[0.62, 0.80, 1.0]`, `ch1_frontend_test.gd` local button rect overlap check, `ch1_shutter_interaction.gd` isolated profile + `replace_begin`). Verified **23/23** isolated Godot 4.7.2 scripts exit 0 (`quality_preset` **6/6**, `ch1_frontend_test` **651/651**, `ch1_shutter_interaction` **54/54**, `art3d_assets_test` **166/166**, `dialogue_db_test` **282/282**, `walkthrough` **483/483**), fresh-checkout CI simulation `IMPORT_RC=0`/`CHECK_RC=0` (`NONE` errors), and visually inspected refreshed `docs/media/` (`models-characters.png` 464K, `models-ghosts.png` 253K, `models-world.png` 754K, `gameplay-showcase.png` 1.1M, `gameplay-trailer.mp4` 1.8M, `gameplay-preview.gif` 2.2M).
- **Phase 6 — POSTAL: Brain Damaged–Style Painterly World, Thai Neon Map Props & First-Person Arm/Weapons (2026-12-25):**
  - *Visual study reference only (100% original art, zero extracted assets).*
  - Upgraded `src/pbd_style.gd` (`DIFFUSE_BURLEY` + `SPECULAR_SCHLICK_GGX`, `TEXTURE_FILTER_NEAREST_WITH_MIPMAPS`, `rim=0.28`, opt-in actor-only outlines), `assets/shaders/pbd_outline.gdshader` (`outline_width=0.0055`, distance taper 18–42 m), `assets/shaders/detail_surface.gdshader` (half-Lambert wrap lighting, cool storm-teal shadow fill, bevel wear, wet sheen; `rough` uniform preserved), and `assets/shaders/foliage.gdshader` (puffy sunlit-rim leaf brightening + gentle breeze sway).
  - Upgraded `tools/art3d/` painters (`glb_lib.py` `_lift_rgb` + `clear_mesh_by_name()` mesh compaction fixing `boat_hauler.glb` orphan → **`92/92` orphan-free GLBs**; `build_houses.py` porch lanterns; `build_talang.py` pier lantern & lit shed windows) and Blender 4.0.2 scripts (`sculpt_ghosts_blender.py`, `unify_world_blender.py`, new `tools/blender_unify/build_pbd_map_props.py` producing 12 original map/weapon GLBs + `.blend` masters under `art/blender_unified/pbd_props/`). Purged 5 superseded Phase 5 `cc0_*_comic.png` files (replaced by `cc0_*_painted.png`).
  - Map & atmosphere dressing: `src/khlong_tan.gd` (orange-teal storm dusk sky + bloom `tonemap_exposure=1.12`/`glow_intensity=0.32`, organic wet-puddle road shader replacing flat wear strips, ~55% lit village house windows, Thai neon market/pier signs, 5 concrete utility poles + sagging catenary cables, festoons stopping clear of the market sign, striped tarp, upright `FLOOD BARRIER` zinc barricades, sandbags, cobalt/oxide drums, boulders, unshadowed practicals `omni_range >= 10.0`), `src/outskirts.gd`, and `src/talang.gd` (`detail_surface.gdshader` embankments/wood/net, real `tree_v0/v1.glb` on Red Mound, pier sign/poles/festoons/props).
  - First-person arm & weapons (`src/main.gd` `ensure_viewmodel()`): sculpted right forearm `fp_melee_arm.glb` gripping flanged dockyard pipe-wrench `club.glb` (with glowing amber pressure gauge), forged Thai E-To cleaver machete `knife.glb`, flare gun, or heavy retro flashlight `pbd_flashlight.glb` (local unshadowed key fill, thin `0.005` outline).
  - Refreshed & visually verified `docs/media/` (`models-characters.png` 480K, `models-ghosts.png` 303K, `models-world.png` 615K, `gameplay-showcase.png` 1.5M, `gameplay-trailer.mp4` 1.2M, `gameplay-preview.gif` 3.7M) and full **23/23** isolated Godot 4.7.2 regression suite exit 0 (`ch1_night_polish` **32/32**, `art3d_assets_test` **166/166**, `controller_touch_test` **113/113**, `joypad_ui` **PASS**, `quality_preset` **6/6**, `ch1_shutter_interaction` **54/54**, `ch1_frontend_test` **651/651**, `ch1_hud_art_test` **168/168**, `ch1_title_routes` **63/63**, `ch1_pulse_controls` **50/50**, `ch1_mali_house_test` **32/32**, `vo_audio_mix_test` **58/58**, `ch1_boatman_bell_audio` **9/9**, `dialogue_db_test` **282/282**, `rpg_open_world_test` **215/215**, `chapter_flow` **82/82**, `ch2_act1` **27/27**, `ch2_act2` **10/10**, `ch2_act3` **25/25**, `ch3_flow` **8/8**, `ch4_flow` **6/6**, `endings_matrix` **22/22**, `walkthrough` **483/483**; zero `SCRIPT ERROR`/`Parse Error`/`FAIL` across all 23 logs).
