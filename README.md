<p align="center">
  <img src="assets/ch1_menu/monsoon-logo.png" alt="MONSOON · มรสุม: เสียงจากอีกฝั่ง" width="680">
</p>

<h1 align="center">MONSOON · มรสุม: เสียงจากอีกฝั่ง</h1>

<p align="center">
  <strong><a href="https://nnoppons.github.io/monsoon/">▶ Play Live on GitHub Pages / เล่นออนไลน์ทันทีบนเว็บ</a></strong>
  &nbsp;·&nbsp;
  <a href="docs/media/gameplay-trailer.mp4">Gameplay Video (MP4)</a>
  &nbsp;·&nbsp;
  <a href="docs/media/gameplay-showcase.png">4-Panel Showcase</a>
</p>

<p align="center">
  <img src="docs/media/gameplay-preview.gif" alt="MONSOON Gameplay Preview" width="640">
</p>

A stylized **2004 Thai Flood Noir Open-World Horror RPG** built with **Godot 4.7.2 (GL Compatibility)**, set across the flooded village of Ban Khlong Tan and Ta Lang below the dam. Play **4 complete chapters** (`265` canon scenes / `1,182` bilingual lines), uncover contradictory evacuation records, fight Thai folklore spirits with your 4-person party, ride boats and motorbikes between districts, and unlock **5 branching endings**.

เกมสยองขวัญสืบสวน **Open-World RPG** สไตล์ **2004 Thai Flood Noir** ที่บ้านคลองตาลและตาล่าง ครบทั้ง **4 บท** (`265` ฉาก / `1,182` บรรทัด) **5 ฉากจบ** พากย์ไทย-อังกฤษเต็มรูปแบบ **รองรับจอย Xbox / PlayStation 100% (เปลี่ยนปุ่มได้)** และ **ปุ่มสัมผัสมือถือพร้อมโหมดจัดตำแหน่งปุ่มในเกม**

---

## Features / ฟีเจอร์หลัก

### Open-World RPG & Campaign (`4` Chapters · `5` Endings)
- **4-Member Party & 36-Skill Progression:** Ton, Khim, Aom, and Ek with Insight XP, levels, Skill Points, 3-branch skill trees per character, and trust bands affecting story and ending availability.
- **7 Explorable Districts & Fast Travel:** Market Aisle, Village Row, Temple Grounds, Schoolyard, Pump House & Service Chamber, Lower Pier, and Ta Lang below the dam — plus real-time canal **boat rides** and road **motorbike travel**.
- **Field Dossier (`Tab/M/J/I/K/B` or `View/Create`):** Survey Map with fast travel, Quest Tracker, Inventory & Field Crafting, Party & Skill Trees, Evidence Board (with time-contradiction highlights), and **Ghost Bestiary (`G01–G10`)**.
- **8-Sector Radial Command Wheel (`C` or `RB/R1`):** Issue tactical party orders in real time (`Follow`, `Hold`, `Defend`, `Attack`, and more) with mouse, touch drag, keyboard, or analog stick.
- **4 Signature Tools (`1–4` / `F` or `Y/△`):** Tape Recorder, Brass Bell, Storm Lantern, and Sacred Thread/Copper Ward Rings.
- **Online Co-op (1–4 Players):** Static PeerJS + WebRTC data-channel rooms directly on GitHub Pages — zero account or backend server required.

### AAA Action-Horror Gameplay, Audio & HUD Polish (Phase 7–10)
- **Combat & Movement Feel:** Directional **Evade / Dodge Roll** (`Space` or `B/○` with left stick) with brief grab/sweep grace immunity, net-zero camera roll, whoosh SFX, and haptics; **weapon cycling** (`V` / mouse wheel / `D-Pad Down` / `R3`) across owned weapons with draw-up pose & auto-equip on pickup; **hold-to-charge heavy pipe smash** (`Hold LMB >= 0.32s`) with overhead arc, `1.25×` reach, `1.75×` knockback, rush-telegraph break, hit sparks, and `0.095s` hitstop; **fast knife combos** (`0.72×` cooldown, 3rd-hit crit) & **heavy club** (`1.20×` power, 1-blow totem smash); **flashlight dazzle burst** (`LMB` with flashlight); **parabolic arcing flare gun projectiles** with bounce/stick, craftable `flare_shell`, ember `GPUParticles3D`, flickering light, and `6.5m` spirit repel; alternating 2-hit diagonal melee combos, smooth damped knockback, buffered swing SFX, sprint stamina synergy, dynamic sprint FOV (`+3.5°`), landing dip, and surface-accurate (`wood` / `water` / `mud`) footsteps.
- **Tactical Party, Atmosphere & Diegetic HUD:** `Defend` order cuts spirit damage `-25%` and boosts ward pushback `+25%`; `Attack` order triggers Ek's pipe-bang distraction; `Investigate` steers Aom toward the nearest unread lore note with brighter lantern. Dual-player `1.4s` BGM crossfading with `whisper` re-entry, 2-pulse lightning flicker with delayed thunder, ambient mist/firefly `GPUParticles3D` motes, peripheral wet-lens `storm_rim` vignette, Boatman brass recovery pulse + sweep spray + bell shockwave VFX. Dynamic reticle with target brackets, charge arc, `×` hit-confirm flash, directional threat/damage edge arcs, gold-bordered dark `weapon_badge` pill (`[V]`), delayed-drain HP/stamina trail bars, and toggleable **`F10` FPS / ms / preset overlay**.
- **Phase 8 World Grounding, NPC AI & Best-Practices Polish:** Village stilt houses rotated to their real `-Z` porches/stairs/lanterns facing the lane (stilts seated firmly into turf, outer `(0,-27)` bank grounded, invisible `TaLang` canal barrier moved to `z=61.5..97.0`), `SpiritShrine` & altar lifted flush onto the road end, market tarps/poles/barricades/drums/boulders grounded clear of stalls and stairs. Human NPCs and party followers face **forward** along `-Z`, crossfade smoothly into staggered `Idle_Breathe` when paused/static/riding, carry bone-attached baskets, follow 18 ground-matched routes with smooth acceleration/deceleration, stride sync, personal-space yielding (`1.45m`), wall-probe tangent steering, and `TaLang` visibility culling.
- **Phase 9 Expanded World, Horror Ghosts, Female Fon, Hidden Loot & Non-Overlapping HUD:**
  - **Non-Overlapping UI & Subtitles:** Reflowed HUD, `party_strip`, `hotbar`, `weapon_badge`, `toast_panel`, top-center `guide`, and pill-backed `caption` subtitles across `1280×720`, `960×540`, and mobile `390×844` (desktop + touch), with viewport-clamped touch scaling.
  - **Female Fon (`ฝน`) & Gender-Matched Villagers:** Dedicated sculpted `npc_fon.glb` (`17,856` tris, bob hair/radio headset), refined female portrait (`fon.png`), `BILLBOARD_FIXED_Y` NPC nameplates, and female villager cloth variants (`f_ochre`, `f_olive`, `f_plum`).
  - **10 Scarier Spirit Models & Horror Micro-Behavior:** Re-sculpted all 9 Blender ghosts (`860–4,032` tris, `0` orphans) and repainted `boat_hauler.glb` texture, paired with flickering teal-bone `ghost_corpse_light` (`shadow_enabled=false`) and subtle `0.08s` micro-twitch (`reduced_motion`-aware).
  - **2.5× Larger Multi-Elevation Map & 8 Thai House Styles:** Expanded bounds (`X: -48..54, Z: -46..126`) with `-0.92m` East Basin boardwalk, levees, hilltop watchtower (`+3.60m`), arched North Canal bridges, Broadcast/Temple/School hills, Red Mound Tier-2 Summit (`+2.85m`), West-Bank Hamlet (`+0.95m`), and refreshed `world_map.png`. Added 4 new house GLBs (`house_shophouse`, `house_concrete_mix`, `house_boathouse`, `house_ruin`), 4 themed batched `HouseInterior` layouts, and enterable Ta Lang boat sheds (`talang_shed_a/b/c`).
  - **Hidden Loot Stashes, Sanctuary Beacons, Cursed Totems & Save v2:** Hidden `stash_*` caches inside every enterable house + 3 landmarks (cursed double-haul stashes, relics, craftable `flare_shell`, and Echo Trace `24m` ping), 5 `lamp_gen_*` sanctuary floodlights (`8m` dread-drain/repel zones), 5 breakable `totem_*` stakes, expanded hillside hauntings (`paddy_krahang`, `hill_preta`), and v2 save persistence.
  - **Smarter Companion AI (`src/party_ai.gd`):** 3-whisker obstacle steering, `1.6s` stuck recovery, `0.12s` ground-ray climbing, camera-cone clearing, autonomous Khim heal/bell-peel, Aom lantern-slow/loot-spotting/rear-warning, and Ek intercept/pipe-clang/doorway-watch.
- **Phase 10 Deep-Audit Overhaul (12 Sub-Phases):**
  - **Haunt Director & Territory Spirits (`src/haunt_director.gd`):** Dedicated `HauntSpirits` container with roaming territory spirits (`basin_phrai`, `ridge_preta`, `house_hands`, `teak_guard`, 5 `guard_totem_*`), `lightning_silhouette` flashes, boat `ride_stalker`, `ch4_lantern_1..3`, `IncenseDecoy`, sound-alerting AI, `Phi Am` sleep-paralysis checks (break free with `Space`/`F`/pad), `G03` oil drain/dispel, `G04` unlit house ambush, and `G05` storm swoops.
  - **Escalating Horror, Stealth & Survival Loop:** Fixed dread calm bug, added dread edge static/grain (`reduced_motion`-safe), **peek & hold-breath hiding** (`-12 dB` audio calm, `0.30×` dread build, breath gauge & gasp), `party_lantern` proximity flicker/blackout, Ch2A3 flood wading drag (`0.86×`), boat free-look, `180°` quick-turn (`X` / `L3+Down` / touch `180°`), low-HP downed respawn loop at beacon/camp, knife lunge counter-parry, and spirit stability damage/exposure.
  - **Relic Upgrade Bench, Padlocked Stashes & World Events (`src/relic_upgrades.gd`, `src/open_world.gd`):** Upgradeable Pipe, Knife, Flare Gun, and Lantern using collected relics; `incense_decoy` & `blessed_oil` crafting (`blessed_weapon_t` golden tint); padlocked bonus stashes (pick, cut with `upg_knife`, or noisy smash); Watchtower sweeping `32m` lamp (`survey_reveal_t` stash/spirit map pings); noisy beacon cranking; and dynamic darkness progression scaled by brightness setting.
  - **UX, Settings, Touch & Co-op Upgrades:** `SpiritStability` bar, `SaveBadge`, `BreathGauge`, `+N` SP Dossier badge, Flare ammo counter, `seen_hints` onboarding, **Large subtitles** layout (`+3px`), 7 new Settings (Master/VO/BGM/SFX volumes, Brightness, FOV, Large subtitles), widened `world_map.png` title banner (`413.8 KB`), optional touch `EVADE`/`WEAP`/`180°` + hold-to-charge club, and co-op `SEAT_MODELS`/overhead labels/peer headlights/action relays.

### Unified 3D Art Style (Phase 6–8 · Retro-Modern Thai Flood Noir · Blender 4.0.2)
All characters, ghosts, stilt houses, landmarks, CC0 props, flora, map dressing, shaders, viewmodels, and RPG HUD share one bold **POSTAL: Brain Damaged–inspired** retro-modern painterly **2004 Thai Flood Noir** visual language (*visual study reference only — 100% original art, zero extracted assets*):
- **Crisp Painterly Shading & Actor-Only Outlines:** Upgraded `PbdStyle` (`src/pbd_style.gd`: `DIFFUSE_BURLEY` + `SPECULAR_SCHLICK_GGX`, `NEAREST_WITH_MIPMAPS`, rim lift) so world geometry reads bright and crisp without heavy outline soup. Thin distance-tapered ink outlines (`assets/shaders/pbd_outline.gdshader`, `0.0055`) stay exclusively on actors, ghosts, boatman, and first-person weapons. `detail_surface.gdshader` and `foliage.gdshader` deliver half-Lambert wrap lighting, cool storm-teal shadow fill, bevel wear, wet sheen, puffy sunlit-rim foliage, and gentle breeze sway.
- **Dramatic Dusk Atmosphere & Rich Map Details:** Orange-teal storm dusk sky with subtle bloom (`glow_enabled=true`, `tonemap_exposure=1.12`), organic wet-puddle/grime road shader replacing flat grey wear strips, warm lit village house windows (`~55%`), and 12 original Blender 4.0.2 map/weapon assets (`tools/blender_unify/build_pbd_map_props.py`): double-sided glowing Thai enamel neon signs (`ตลาดคลองตาล / KHLONG TAN MARKET` & `ท่าเรือคลองตาล / PIER 04 • BOATS`), slotted Thai concrete utility poles with sagging catenary power cables & gooseneck streetlamps, upright `FLOOD BARRIER` corrugated zinc barricades, sandbag walls, cobalt/oxide water drums, striped festoon market tarps, and boulder clusters across Khlong Tan, Outskirts, and Ta Lang.
- **First-Person Arm & Hand-Painted Cast:** Chunky sculpted right forearm (`fp_melee_arm.glb`) gripping the flanged dockyard pipe-wrench with amber pressure gauge (`club.glb`), forged Thai E-To cleaver machete (`knife.glb`), flare gun, or heavy retro flashlight (`pbd_flashlight.glb`), paired with retro-FPS bob/sway (`reduced_motion`-aware), diagonal/overhead slash arcs, equip/recoil motion, melee FOV kick, clean painted faces (`tools/art3d/glb_lib.py`, `mali.glb` rig preserved), and 9 material-merged Blender 4.0.2 sculpted spirits (`g04_shadow_many_hands` `61→2`, `belle` `29→5`, `g01_phrai_nam` `26→5`, `g02_preta` `25→3`, `g03_drowned_stepsire` `30→7` primitives, `0` orphans across all rebuilt ghosts).

<table>
  <tr>
    <th>Characters / ตัวละคร</th>
    <th>Ghosts &amp; Spirits / ผีและวิญญาณ (G01–G10)</th>
  </tr>
  <tr>
    <td><img src="docs/media/models-characters.png" alt="Unified Character Models" width="440"></td>
    <td><img src="docs/media/models-ghosts.png" alt="Unified Ghost Models (Blender 4.0.2)" width="440"></td>
  </tr>
  <tr>
    <th colspan="2">World Architecture, Landmarks, Ta Lang &amp; Flora / บ้าน ฉาก และสิ่งปลูกสร้าง</th>
  </tr>
  <tr>
    <td colspan="2" align="center"><img src="docs/media/models-world.png" alt="Unified World & Architecture Models" width="880"></td>
  </tr>
</table>

<p align="center">
  <img src="docs/media/gameplay-showcase.png" alt="4-Panel Live Gameplay Showcase" width="880">
</p>

### Voice Studio, 48 kHz SFX Mastering & 7-Bus Audio
- **100% Native Thai Voices (`1,182/1,182` TH + `1,182/1,182` EN):** Re-voiced Thai with a hybrid native Thai pipeline (`th-TH-NiwatNeural` male + `google-th-female` female/child with `atempo` pacing), natural Praat/Parselmouth formant & pitch sculpting across all 44 speakers, `14 ms` raised-cosine fades, Pedalboard diegetic FX, and 2-pass FFmpeg `ebur128` mastering (`vo/` = `98 MB`: `47 MB` TH + `51 MB` EN).
- **Even Broadcast Loudness:** `-16.0 LUFS` median in both locales (`p5–p95` active-RMS spread `1.25 dB` TH / `1.61 dB` EN), zero silent, clipped, or missing clips (`audit_vo.py` 0 failures).
- **Remastered 48 kHz SFX & Foley (`tools/audio_master/remaster_sfx.py`):** All 63 `assets/audio/*.ogg` files (`6.4 MB` total) mastered `<= 48 kHz` (`soxr`), `< 8 ms` one-shot attack, `0.35 s` equal-power loop crossfades (`edge < 0.01`), peaks `<= -2.0 dBFS`, plus **8 new foley SFX** (`step_water`, `evade_whoosh`, `torch_dazzle`, `pipe_clang`, `pickup_item`, `weapon_draw`, `ui_click`, `ward_chime`) and pooled 2D/3D SFX playback (`cap 10/6`, underground suppression).
- **7-Bus Mix (`default_bus_layout.tres`):** `Master` (Limiter), `BGM`, `Ambience`, `SFX`, `VO` (subtle Compressor `-12 dB / 1.5:1`), `VO_Radio` (EQ6), and `VO_Ghost` (Reverb `wet=0.07`) with `81` routed non-clean lines (`data/vo_routing.json`) and full-length banter timing. Verified **30/30** isolated Godot 4.7.2 regression tests passing (incl. `phase10_deep_audit_test` **84/84**, `phase9_overhaul_test` **82/82**, `phase8_polish_audit_test` **50/50**, `ch1_frontend_test` **771/771**, `house_entry` **9/9**, `vo_audio_mix_test` **58/58**, `walkthrough` **483/483**).

---

## Controls: 100% Xbox / PlayStation & Mobile Layout Editor

| Action | Keyboard / Mouse | Xbox (Default) | PlayStation (Default) | Touch HUD |
|---|---|---|---|---|
| Move / Look | `WASD` / Mouse (`Q/R`) | `L Stick` / `R Stick` | `L Stick` / `R Stick` | Virtual Stick / Drag Right |
| Interact / Confirm / Climb / Break Free | `E` (`Space`/`F` Phi Am) | `A` | `✕` | `USE` / `สำรวจ` |
| Back / Cancel / Evade (moving) | `Esc` / `Space` (evade) | `B` (evade w/ `L Stick`) | `○` (evade w/ `L Stick`) | `✕` / `EVADE` (optional) |
| Ring Bell (Fight) / Strike | `LMB` / `F` | `X` | `□` | `HIT` / `BELL` |
| Use Active Tool | `F` | `Y` | `△` | `TOOL` / `ใช้` |
| Brace (Fight) / Ward / Prev Tab | `RMB` / `G` | `LB` | `L1` | `WARD` / `BRACE` |
| Command Wheel / Next Tab | `C` | `RB` | `R1` | `CMD` / `ทีม` |
| Fire Flare Gun | `RMB` (or `LMB` w/ flare) | `LT` | `L2` | `FLARE` / `พลุ` |
| Melee / Heavy Smash / Dazzle | `LMB` (`Hold LMB` pipe) | `RT` | `R2` | `HIT` (hold charge) |
| Cycle Weapon | `V` / Mouse Wheel | `D-Down` / `RS` | `D-Down` / `R3` | `WEAP` (optional) |
| Quick Turn `180°` | `X` | `LS` + `Stick Down` | `L3` + `Stick Down` | `180°` (optional) |
| Sprint (Hold / Toggle) | `Shift` | `LS` | `L3` | `RUN` / `วิ่ง` (toggle) |
| Heal with Herbs | `H` | `D-Up` | `D-Up` | `HEAL` / `ยา` |
| Previous / Next Tool | `1–4` | `D-Left` / `D-Right` | `D-Left` / `D-Right` | `NEXT` / `สลับ` |
| Field Dossier / Map | `Tab` / `M` | `View` | `Create` | `MAP` / `แฟ้ม` |
| Pause / FPS Overlay | `Esc` / `F10` | `Menu` | `Options` | `II` / `พัก` |

- **Xbox & PlayStation Remapping (`Settings → Controller`):** Auto-detects DualSense/DualShock/PlayStation vs Xbox glyphs (or force manually), remaps **all 14 actions including analog triggers (`LT/RT`, `L2/R2`)** with automatic conflict-swapping, deadzone (`10% / 15% / 22%`), invert Y, **dual joystick + phone vibration haptics** (`Pad + Phone / Pad Only / Phone Only / Off`, `Low / Normal / Strong`, live `Test Vibrate`, native `Input.start_joy_vibration` / `Input.vibrate_handheld` + Web Gamepad `vibrationActuator` / `navigator.vibrate`, priority arbitration, combat/jumpscare/thunder/heartbeat/Phi Am/tool/touch cues), Right-Stick scrolling, and full `ConfigFile` persistence.
- **Mobile Touch Controls & Layout Editor (`Settings → Mobile touch HUD / Edit mobile buttons`):** `Auto / On / Off` touch HUD with virtual joystick (rim haptic tick) and tactile action buttons (hold-charge club pulse), plus an interactive live **Touch Layout Editor** — drag to reposition any button over the live 3D scene, resize (`65%–150%`), adjust opacity (`30%–100%`), show/hide optional buttons (required `Move`, `Interact`, `Pause` stay protected), switch **`Default` / `Lefty` / `Compact`** presets, cancel or save permanently! *(Note: Android Chrome/Firefox and native mobile builds vibrate phones directly; iOS Safari blocks Web `navigator.vibrate` at the OS level.)*

---

## Performance Tiers & Cross-Device Optimization

- **Quality Presets (`Settings → Visual quality`):** Touch/mobile devices default to `Low` automatically on first launch.
  - **Low:** `0.62×` 3D scale, `0.35×` rain / `0.25×` splash, dynamic shadows off, `58 m` draw distance, `22 m` light fade, ambient motes & `storm_rim` off.
  - **Standard:** `0.80×` 3D scale, `0.70×` rain / `0.60×` splash, `18 m` sun shadow, `92 m` draw distance, `34 m` light fade, `0.45×` ambient motes.
  - **High:** `1.00×` native scale, full rain/splash/motes, `30 m` sun shadow + **capped hero local shadows (`<= 2` nearest within `14 m`, down from `16`)**, `145 m` draw distance, `52 m` light fade.
- **Phase 7 Scene Batching & Culling (`5f8d7fa → Phase 7`, OpenGL3 `960×540`):**
  - Eliminated duplicate `TaLang` root (`["TaLang"]`), populated `Outskirts` container (`67` children), hid `ServiceChamber` on surface, culled `TaLang` north of `z=34` (unless `boat_riding`), culled `HouseInterior` (`18 m`) & `SchoolInterior` (`24 m`), batched house/school/temple dressing, interiors, 35 palms + 10 village trees (`VillageFoliage`), festoon wires/bulbs, 40 fireflies (`Outskirts_fireflies`), 42 Ta Lang embankments (`TaLang_banks`), material-merged all 9 sculpted ghosts, cached `DialogueDB` lookups & route paths, and made `has_skill()` O(1).
  - Scene totals: `WORLD_ROOT_DIRECT_CHILDREN` **`588 → 358`** (`-39.1%`), `TOTAL_NODES` **`3,726 → 2,338`** (`-37.3%`), `MESH_INSTANCES` **`2,616 → 1,250`** (`-52.2%`), `MULTIMESHES` **`35 (3,211) → 59 (3,426)`**, `LIGHTS` omni **`35 → 33`**, `High` `omni_sh` **`16 → 2`**.
- **Measured `Q=0` Draw Calls (`960×540` OpenGL3, Phase 6 `5f8d7fa → Phase 7`):**

| Location | Before (`Q=0` draws) | After (`Q=0` draws) | Reduction | After `Q=1` / `Q=2` draws (`Q=2 omni_sh`) |
|---|---:|---:|---:|---:|
| `market_lane` | `1,155` | **`648`** | **`-43.9%`** | `1,252` / `2,783` (`2`) |
| `village_row` | `1,849` | **`1,077`** | **`-41.8%`** | `1,549` / `2,971` (`2`) |
| `outskirts_temple` | `2,794` | **`1,435`** | **`-48.6%`** | `1,783` / `2,418` (`2`) |
| `pier` | `285` | **`126`** | **`-55.8%`** | `219` / `522` (`2`) |
| `chamber` *(underground)* | `110` | **`111`** | `~0%` | `109` / `107` (`0`) |

*(Phase 9 expanded 2.5× map measured OpenGL3 `960×540` draw calls `Q=0 / Q=1 / Q=2`: `market_lane` **`585 / 501 / 572`**, `village_row` **`321 / 505 / 1,561`**, `outskirts_temple` **`321 / 494 / 675`**, `pier` **`317 / 487 / 550`**, `chamber` **`25 / 26 / 23`**. Phase 10 with `HauntSpirits`, `Expansion*` `vrange`, and GL Compatibility `OmniLight3D` shadow trim: `market_lane` **`795 / 1,250 / 1,375`**, `village_row` **`680 / 1,094 / 1,105`** (`-29.2%` on `Q=2`), `outskirts_temple` **`319 / 594 / 659`**, `pier` **`133 / 214 / 241`**, `chamber` **`114 / 112 / 112`**.)*

- **Web Payload Optimizations:** Mobile+desktop VRAM texture compression enabled (`export_presets.cfg`), `tests/docs/art/tools/*.blend` excluded from PCK, `icon.png` (`2.29 MB → 36.6 KB`), `world_map.png` (Phase 7: `1.74 MB → 167.8 KB`; Phase 9 expanded map: `1.81 MB → 414.2 KB`; Phase 10 widened banner: **`413.8 KB`**), 63 Phase 7 + 32 Phase 9 orphaned ghost textures purged (`13.6 MB + 1.60 MB`), VO shrunk `104.86 MB → 78.00 MB`.
- **Measured CPU-Only Software Benchmark (`tests/benchmark_trace.gd`, Mesa llvmpipe `960×540` — relative reference; real GPUs run far faster):**

| Location | Low (`avg / p95 ms`) | Standard (`avg / p95 ms`) | High (`avg / p95 ms`) |
|---|---:|---:|---:|
| `market_lane` | `447.94 / 491.56` | `570.69 / 650.43` | `1517.60 / 2017.89` |
| `village_row` | `548.59 / 731.18` | `560.80 / 568.97` | `749.33 / 810.43` |
| `outskirts_temple` | `559.76 / 613.91` | `633.77 / 728.27` | `926.20 / 971.50` |
| `pier` | `327.72 / 368.52` | `408.23 / 457.65` | `554.74 / 630.44` |
| `chamber` *(underground)* | `451.80 / 506.15` | `576.36 / 607.47` | `856.95 / 892.73` |

*(Note: Phase 4 `benchmark_trace.gd` ran before Phase 6 added fullscreen `glow_enabled=true` bloom & `adjustment_enabled=true`, which scale with 3D render resolution on CPU llvmpipe; even with bloom + `storm_rim` + particles enabled, `Q=0 market_lane` improved `515.1 → 447.94 ms` and `Q=0 pier` improved `344.2 → 327.72 ms`.)*

---

## Develop & Verify / การพัฒนาและทดสอบ

- **Run:** Open `project.godot` in **Godot 4.7.2** and press **F5**.
- **Isolated Tests (`30/30` PASS — 0 errors):** Always use `tests/run_isolated.sh` so test runs never touch real player saves:
  ```sh
  bash tests/run_isolated.sh tests/phase10_deep_audit_test.gd
  bash tests/run_isolated.sh tests/phase9_overhaul_test.gd
  bash tests/run_isolated.sh tests/phase8_polish_audit_test.gd
  bash tests/run_isolated.sh tests/aaa_gameplay_perf_test.gd
  bash tests/run_isolated.sh tests/controller_touch_test.gd
  bash tests/run_isolated.sh tests/rpg_open_world_test.gd
  bash tests/run_isolated.sh tests/art3d_assets_test.gd
  bash tests/run_isolated.sh tests/vo_audio_mix_test.gd
  bash tests/run_isolated.sh tests/walkthrough.gd
  ```
- **CI Import & Parse Gates:** Mirrors `.github/workflows/pages.yml` (`--headless --editor --import` and `--check-only --script res://src/main.gd`, zero errors).
- **Docs:** [Web release & online notes](docs/CH1-WEB-RELEASE.md) · [Credits & licenses](docs/CREDITS.md) · [Audit log](docs/GAME-AUDIT.md) · [Voice Studio resolution](docs/VO-REVIEW.md) · [Expansion plan](docs/EXPANSION-PLAN.md)
- [Previous public main archive](https://github.com/NnopponS/monsoon/tree/archive/main-before-chapter1-online-20261211).

Created by **Worapon Sangsasri (NnopponS)** and **Dot**.
