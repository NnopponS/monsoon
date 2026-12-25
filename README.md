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

### Unified 3D Art Style (Phase 6 · Retro-Modern Thai Flood Noir · Blender 4.0.2)
All characters, ghosts, stilt houses, landmarks, CC0 props, flora, map dressing, shaders, viewmodels, and RPG HUD share one bold **POSTAL: Brain Damaged–inspired** retro-modern painterly **2004 Thai Flood Noir** visual language (*visual study reference only — 100% original art, zero extracted assets*):
- **Crisp Painterly Shading & Actor-Only Outlines:** Upgraded `PbdStyle` (`src/pbd_style.gd`: `DIFFUSE_BURLEY` + `SPECULAR_SCHLICK_GGX`, `NEAREST_WITH_MIPMAPS`, rim lift) so world geometry reads bright and crisp without heavy outline soup. Thin distance-tapered ink outlines (`assets/shaders/pbd_outline.gdshader`, `0.0055`) stay exclusively on actors, ghosts, boatman, and first-person weapons. `detail_surface.gdshader` and `foliage.gdshader` deliver half-Lambert wrap lighting, cool storm-teal shadow fill, bevel wear, wet sheen, puffy sunlit-rim foliage, and gentle breeze sway.
- **Dramatic Dusk Atmosphere & Rich Map Details:** Orange-teal storm dusk sky with subtle bloom (`glow_enabled=true`, `tonemap_exposure=1.12`), organic wet-puddle/grime road shader replacing flat grey wear strips, warm lit village house windows (`~55%`), and 12 original Blender 4.0.2 map/weapon assets (`tools/blender_unify/build_pbd_map_props.py`): double-sided glowing Thai enamel neon signs (`ตลาดคลองตาล / KHLONG TAN MARKET` & `ท่าเรือคลองตาล / PIER 04 • BOATS`), slotted Thai concrete utility poles with sagging catenary power cables & gooseneck streetlamps, upright `FLOOD BARRIER` corrugated zinc barricades, sandbag walls, cobalt/oxide water drums, striped festoon market tarps, and boulder clusters across Khlong Tan, Outskirts, and Ta Lang.
- **First-Person Arm & Hand-Painted Cast:** Chunky sculpted right forearm (`fp_melee_arm.glb`) gripping the flanged dockyard pipe-wrench with amber pressure gauge (`club.glb`), forged Thai E-To cleaver machete (`knife.glb`), flare gun, or heavy retro flashlight (`pbd_flashlight.glb`), paired with retro-FPS bob/sway (`reduced_motion`-aware), diagonal slash arc, `+4°` melee FOV kick, clean painted faces (`tools/art3d/glb_lib.py`, `mali.glb` rig preserved), 9 Blender 4.0.2 sculpted spirits, and `92/92` orphan-free GLBs (`art/blender_unified/` masters excluded from Web export).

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

### Voice Studio & 7-Bus Broadcast Audio
- **100% Voiced (`1,182/1,182` TH + `1,182/1,182` EN):** Re-voiced with `tools/voice_studio/` (Edge-TTS neural cast, Praat/Parselmouth formant & pitch sculpting across 44 speakers, Pedalboard diegetic FX, and 2-pass FFmpeg `ebur128` mastering).
- **Even Broadcast Loudness:** `-16.0 LUFS` median in both locales (`p5–p95` active-RMS spread `1.35 dB` TH / `1.61 dB` EN), zero silent or clipped clips.
- **Lean Web Audio:** `32 kHz` mono Ogg Vorbis `-q:a 2` (`104.86 MB → 78.00 MB`, saving 25.6%).
- **7-Bus Mix (`default_bus_layout.tres`):** `Master` (Limiter), `BGM`, `Ambience`, `SFX`, `VO` (Compressor), `VO_Radio` (EQ6), and `VO_Ghost` (Reverb) with `81` routed non-clean lines (`data/vo_routing.json`).

---

## Controls: 100% Xbox / PlayStation & Mobile Layout Editor

| Action | Keyboard / Mouse | Xbox (Default) | PlayStation (Default) | Touch HUD |
|---|---|---|---|---|
| Move / Look | `WASD` / Mouse (`Q/R`) | `L Stick` / `R Stick` | `L Stick` / `R Stick` | Virtual Stick / Drag Right |
| Interact / Confirm / Climb | `E` | `A` | `✕` | `USE` / `สำรวจ` |
| Back / Cancel / Close | `Esc` | `B` | `○` | `✕` / `Pause` |
| Ring Bell (Fight) / Strike | `LMB` / `F` | `X` | `□` | `HIT` / `BELL` |
| Use Active Tool | `F` | `Y` | `△` | `TOOL` / `ใช้` |
| Brace (Fight) / Ward / Prev Tab | `RMB` / `G` | `LB` | `L1` | `WARD` / `BRACE` |
| Command Wheel / Next Tab | `C` | `RB` | `R1` | `CMD` / `ทีม` |
| Fire Flare Gun | `RMB` | `LT` | `L2` | `FLARE` / `พลุ` |
| Melee Swing / Tape Tap | `LMB` / `Space` | `RT` | `R2` | `HIT` / `ฟาด` |
| Sprint (Hold / Toggle) | `Shift` | `LS` | `L3` | `RUN` / `วิ่ง` (toggle) |
| Heal with Herbs | `H` | `D-Up` | `D-Up` | `HEAL` / `ยา` |
| Previous / Next Tool | `1–4` | `D-Left` / `D-Right` | `D-Left` / `D-Right` | `NEXT` / `สลับ` |
| Field Dossier / Map | `Tab` / `M` | `View` | `Create` | `MAP` / `แฟ้ม` |
| Pause Menu | `Esc` | `Menu` | `Options` | `II` / `พัก` |

- **Xbox & PlayStation Remapping (`Settings → Controller`):** Auto-detects DualSense/DualShock/PlayStation vs Xbox glyphs (or force manually), remaps **all 14 actions including analog triggers (`LT/RT`, `L2/R2`)** with automatic conflict-swapping, deadzone (`10% / 15% / 22%`), invert Y, vibration haptics, Right-Stick scrolling, and full `ConfigFile` persistence.
- **Mobile Touch Controls & Layout Editor (`Settings → Mobile touch HUD / Edit mobile buttons`):** `Auto / On / Off` touch HUD with virtual joystick and action buttons, plus an interactive live **Touch Layout Editor** — drag to reposition any button over the live 3D scene, resize (`65%–150%`), adjust opacity (`30%–100%`), show/hide optional buttons (required `Move`, `Interact`, `Pause` stay protected), switch **`Default` / `Lefty` / `Compact`** presets, cancel or save permanently!

---

## Performance Tiers & Cross-Device Optimization

- **Quality Presets (`Settings → Visual quality`):** Touch/mobile devices default to `Low` automatically on first launch.
  - **Low:** `0.62×` 3D scale, `0.35×` rain / `0.25×` splash, dynamic shadows off, `62 m` draw distance, `24 m` light cull.
  - **Standard:** `0.80×` 3D scale, `0.70×` rain / `0.60×` splash, `18 m` sun shadow, `95 m` draw distance, `36 m` light cull.
  - **High:** `1.00×` native scale, full rain/splash, `28 m` sun shadow + close lamp shadows, `150 m` draw distance, `58 m` light cull.
- **Web Payload Optimizations:** Mobile+desktop VRAM texture compression enabled (`export_presets.cfg`), `tests/docs/art/tools/*.blend` excluded from PCK, `icon.png` (`2.29 MB → 36.6 KB`), `world_map.png` (`1.74 MB → 167.8 KB`), 63 orphaned ghost textures purged (`13.6 MB`), VO shrunk `104.86 MB → 78.00 MB`.
- **Measured CPU-Only Software Benchmark (`tests/benchmark_trace.gd`, Mesa llvmpipe `960×540` — relative scaling reference, real GPUs run far faster):**

| Location | Low (`avg / p95 ms`) | Standard (`avg / p95 ms`) | High (`avg / p95 ms`) |
|---|---:|---:|---:|
| `market_lane` | `515.1 / 1194.7` | `461.7 / 803.1` | `659.4 / 711.5` |
| `village_row` | `337.5 / 406.4` | `452.7 / 907.4` | `677.7 / 709.5` |
| `outskirts_temple` | `347.4 / 435.9` | `390.3 / 428.5` | `706.2 / 755.6` |
| `pier` | `344.2 / 653.8` | `403.5 / 443.0` | `831.4 / 1406.2` |
| `chamber` *(underground culled)* | **`84.2 / 100.2`** | **`88.5 / 103.0`** | **`82.1 / 96.9`** |

---

## Develop & Verify / การพัฒนาและทดสอบ

- **Run:** Open `project.godot` in **Godot 4.7.2** and press **F5**.
- **Isolated Tests:** Always use `tests/run_isolated.sh` so test runs never touch real player saves:
  ```sh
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
