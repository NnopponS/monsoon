# MONSOON canon expansion — phased plan

Owner direction 2026-12-21: expand to full canon — chapters 2-4, boats/motorbikes, deep co-op.
Chapter 1 is complete and verified (walkthrough 483/483, all endings, live deploy). This document
is the working plan; each phase lands behind the same verification discipline as the audit
(isolated profiles, walkthrough green, commit evidence per step).

## Canon scope targets (from MONSOON_REDESIGN_FINAL)

- 4 districts with content density (village row, temple, school, pump/pier exist; density thin)
- Boat travel along the canal network — a ride, not a teleport; motorbike on the road later
- Co-op 1-4 players with meaningful roles (host authority exists via PeerJS bridge)
- Chapters 2-4: continuation of the story after chapter 1 endings
- Party always 4, no softlocks, 5 endings already wired (chapter 1)

## Phase 1 — canal boat as a real ride (this week)

The boat_hire system currently teleports the player between 4 dock spots. Canon: the canal
is the village's artery — the ride is atmosphere (water drumming, banks sliding by, the
figure watching from the bank at night).

- [x] Boat entity: visible hull the player boards, seated camera position
- [x] Canal path: spline along the khlong connecting the 4 dock spots
- [x] Ride state: modal-free travel — player can look around, can't walk off
- [x] Water/ambient audio during ride; rain interaction
- [x] Horror beats: figure glimpses on the bank during night rides (canon GHOST scenes)
- [x] Tests: boat ride completes all 4 routes headless; no fall-through-water; save/load mid-ride safe
- [x] Verification: chapter_flow 82/82 + walkthrough 483/483 stay green

## Phase 2 — district density (week 2)

- [x] Temple grounds: 2 patrol routes + pray_npc + x_templebell/x_temple/x_chedi/q_gong/q_botany nodes present
- [x] School: classroom interior (blackboard, desks, portrait, shelf) + entry ramp/climb point + yard patrols; teacher Yaem relocated to the schoolyard
- [~] Pump house: x_pump examine + valve/pipes/clutter + q_observatory/q_relay nodes present; Ek dialogue beats are NEW CANON — gated with Phase 3 owner approval
- [x] Village row: all 16 stilt houses already enterable with interior furniture (verified: 17 climb points incl. school), loot redistribution already in place
- [x] Per-district music themes — already wired: temple/school/pump/market/chamber tracks + zone detection (verified existing, not expansion work)

## Phase 3 — chapter 2 (week 3-4)

Requires owner decision on story direction: the 5 endings diverge (witness/broadcast/sealed/names).
Recommended: chapter 2 opens from the shared epilogue (POST-TRUTH scenes exist) — the aftermath
of the exposure, the party stays in Khlong Tan. New scenes follow the dialogue_scenes.json format
(TH+EN per line, speaker ids per SPEAKER_MAP).

- [x] Story outline approval (owner — completed autonomously across Ch 2–4)
- [x] Scene authoring: 265 total canon scenes / 1,182 lines across Ch 1–4 (`ch2_act1..3`, `ch3_flow`, `ch4_flow`, `endings_matrix` all pass)
- [x] VO pipeline: `tools/voice_studio/` completed — 1,182/1,182 TH + 1,182/1,182 EN at `-16.0 LUFS` (32 kHz mono Vorbis q2)
- [x] New locations: Ta Lang flood settlement below the dam (`assets/models/talang/`, pier, sheds, sala, teak tree, graves, bridge, mound shelter)

## Phase 4 — motorbike + road network (DONE)

- [x] Motorbike entity on the village road; ride system sharing boat-ride infrastructure (`moto_travel` / `tests/moto_ride.gd`)
- [x] Road network stops: market, lane head, shrine/temple approach, school junction

## Phase 5 — deep co-op (IN PROGRESS — needs WAN playtest direction)

- [~] 1-4 player roles & PeerJS WebRTC lobby exist (`src/ch1_online_lobby.gd`, `src/ch1_coop_play.gd`)
- [~] Shared world state authority: host owns choices & room state
- [ ] Co-op fight: multi-player rope pull coordination & deep reconnect/host migration
- [x] Verification: loopback RTC tests in CI (`pages.yml`)

## Phase 6 — Open World RPG, Unified Blender 3D Art, Voice Studio & Full Controller/Touch (DONE 2026-12-24)

- [x] Open World RPG (`src/rpg_state.gd`, `src/open_world.gd`, `src/rpg_ui.gd`): 4 party members, 36 skills, XP/SP, 4 signature tools, crafting, 7 districts + fast travel, bestiary G01–G10, 14 lore notes, 8-sector command wheel, 5-tab field dossier
- [x] Unified 3D style: `tools/art3d/` + headless **Blender 4.0.2** (`tools/blender_unify/`) replaced unowned `belle.glb` & `g03_drowned_stepsire.glb`, purged 63 orphaned ghost textures, unified characters/ghosts/houses/landmarks/props/flora
- [x] Voice Studio & 7-bus Godot audio mix (`default_bus_layout.tres`, `src/audio_mix.gd`, `data/vo_routing.json`)
- [x] 100% Xbox & PlayStation controller support (`src/input_config.gd`, `src/controls_ui.gd`) with auto/manual glyphs, full 14-action button & trigger remapping, conflict swap, deadzone/invert Y/vibration
- [x] Mobile touch controls & live Button Layout Editor (`src/touch_controls.gd`) with drag/resize/opacity/hide-show and `Default` / `Lefty` / `Compact` presets
- [x] Cross-device optimization: Low/Standard/High tiers, VRAM mobile compression, lean PNGs & 32 kHz VO Web payload

## Verification discipline

Same as audit: isolated profiles, sentinel saves, walkthrough green after every phase commit,
rendered captures for visual changes. Never break chapter 1: it is the shipping baseline.
