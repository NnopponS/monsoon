# MONSOON Redesign Implementation Plan

Status: active coordination plan for turning `tools/MONSOON_REDESIGN_FINAL` into the shipped game.
Last updated: 2026-12-09.

This document is the implementation-facing plan. The Thai writing package remains the narrative authority; this file sequences coding work so features are not missed, duplicated, or integrated in overlapping ways.

## 1. Canonical sources of truth

Narrative authority, in order:

1. `tools/MONSOON_REDESIGN_FINAL/01_DESIGN_BIBLE_TH.md`
2. `tools/MONSOON_REDESIGN_FINAL/02_CANON_TIMELINE_AND_TRUTH_TH.md`
3. `tools/MONSOON_REDESIGN_FINAL/03_MAIN_STORY_FULL_DIALOGUE_TH.md`
4. `tools/MONSOON_REDESIGN_FINAL/04_SIDE_QUESTS_20_FULL_DIALOGUE_TH.md`
5. `tools/MONSOON_REDESIGN_FINAL/05_NPC_BARKS_PARTY_VARIANTS_TH.md`
6. `tools/MONSOON_REDESIGN_FINAL/06_FIVE_ENDINGS_AND_EPILOGUES_TH.md`
7. `tools/MONSOON_REDESIGN_FINAL/07_IMPLEMENTATION_AND_QA_SPEC_TH.md`
8. `tools/MONSOON_REDESIGN_FINAL/09_SCENE_MANIFEST.json`, `10_DIALOGUE_LINES.jsonl`, `11_DIALOGUE_LINES_TH.csv`

`SOURCE_ORIGINAL_2026-12-08.txt` is old reference material only, not production canon.

## 2. Non-negotiable canon and user requirements

- Setting: fictional central-Thai village **บ้านคลองตาล**, year **2547 BE**; flood disaster in **2546 BE**.
- Fixed party characters: `ton` (male), `khim` (female medic), `aom` (female), `ek` (male). Character identity is separate from old loadout classes.
- Party always contains four characters. One to four humans may play; bots fill vacant character seats.
- Bots may follow, defend, investigate a little, distract enemies, and revive/help. They are not full extra humans and must not count as human lives.
- Bots can be downed and recover. Failure happens only when all real human-controlled characters are down/dead.
- Kla is Ton's living hidden younger brother and is an NPC, not a fifth player.
- Fon is a female tower NPC. Human antagonists/factions remain distinct; do not collapse them into one villain.
- Aunt Mali's player-facing evidence/cargo is **rice**: three sacks of relief rice / `ข้าวสารสามกระสอบ`. Legacy IDs such as `icehouse` and `ice_receipt` remain only for save compatibility unless migration retires them.
- The main truth must be discoverable in one run with any hero. Do not hide mandatory facts behind a second character, rare chance, or all side quests.
- Four tool families: cassette recorder, brass bell, reflector lantern, sacred thread/copper kit.
- Endings `E1`–`E5` are canonical.
- Thai is the creative source language; English is localization work, not permission to alter Thai canon.
- **Investigation must be player-driven.** Document/ledger UI must not simply tell the player the answer or mark the correct clue automatically. The player inspects, zooms, compares, marks/pins evidence, and confirms a deduction; the game validates the player's choice.

## 3. Current implementation reality

### Verified baseline

- Baseline commit: `1e00b08 Integrate economy, audio, quest repairs, and rice canon`.
- Full native suite completed exit 0 before feature integration; evidence: `build/evidence/native/full-suite-stabilized.out`.
- Rice rebrand is already applied across game-facing text and redesign artifacts; manifest/dialogue outputs regenerated.
- Practical-light regression fixed while preserving the four-light cap.
- Existing world/combat/co-op/web-export foundation is substantial and should be reused rather than rewritten blindly.

### Present but not yet integrated modules

These files exist or are being produced by delegated workers. They are not gameplay proof until wired and tested:

| Module | File status | Integration status |
|---|---|---|
| Party bots | `src/systems/party_bots.gd` exists (~1100 lines); dedicated test missing at last check | not wired into `main.gd`, `coop_game.gd`, HUD, enemy targeting, save/load |
| Graphics settings | `src/systems/graphics_settings.gd` and `tests/graphics_settings.gd` exist | partially wired in `main.gd`/`weather.gd`/`world.gd`; paused for this planning update |
| Cinematic actors | no module file existed at last check | not implemented |
| Jumpscares | no module file existed at last check | not implemented |
| Redesign story data | no module file existed at last check | not implemented |

### Old-canon systems to replace or adapt

- `src/core/main.gd` still drives the old four-district restoration/finale flow.
- `src/core/areas.gd` has 20 side-site IDs but old repeated mechanics.
- `src/story/cinematic.gd` is mostly camera/caption/prop driven, not canonical actor-driven skeletal cutscenes.
- Co-op remote players are mostly cosmetic avatars; bots, down/revive, and correct team-wipe logic do not exist yet.
- Endings are old-canon endings plus `last_reply`; they are not yet redesign `E1`–`E5`.
- Current document/ledger UI risks being a passive answer panel; it must become an interactive deduction tool.

## 4. Workstreams and ownership boundaries

### WS-A — Redesign story architecture and complete campaign spine

**Priority: highest.** Storyline completeness is the user's first priority.

Owns new files such as:

- `src/story/redesign_story.gd`
- `src/story/redesign_scenes.gd`
- `src/story/redesign_endings.gd`
- `tests/redesign_story.gd`
- `tests/redesign_scene_schema.gd`

Parent integration later touches:

- `src/core/main.gd`
- `src/story/story_arc.gd`
- `src/story/narrative_progress.gd`
- save/load code

Scope:

1. Import/encode the machine-readable redesign scene model without copying 851 lines blindly into code.
2. Build a compressed but complete campaign spine: opening/fake tape -> party assembly -> market rice proof -> pump/father proof -> tower splice -> hidden room -> betrayal/Kla truth -> final gate -> ending choice.
3. Include all mandatory facts: evacuation incomplete, hidden houses, alternate control, father order/opening, edited Kla tape, Fon protecting witness, Rit partial testimony, Sek manipulated, Pheng bound dead, Nop mistake, Kla alive, father murder, Det coverup, Chuap diversion, re-diversion stopped.
4. Make district arcs order-independent enough for the existing map, with midpoint after any two.
5. Implement shared evidence, journal/recap, checkpoint before ending, and save migration from old class/progress IDs.
6. Replace old endings with `E1`–`E5` or a faithful compressed implementation of them.
7. Preserve legacy side-site IDs while replacing player-facing fiction/mechanics.

Completion gates:

- schema validation passes;
- vertical-slice blackbox test can complete the main truth in one run;
- rice migration test passes;
- no mandatory truth is gated behind a second hero or all side quests;
- ending tests cover all five endings.

### WS-B — Player-driven investigation and document interaction

Owns investigation UI changes in:

- `src/world/market_ledger.gd`
- `src/world/market_documents.gd` if present/created
- `src/world/market_deduction.gd`
- related HUD/input/tests

Scope:

1. The right-hand panel must be a workspace, not an answer key.
2. Player actions: inspect/zoom document, hover/read details, select/mark/pin clues, compare two records, choose a deduction, confirm/revise.
3. Incorrect choices give useful feedback but do not simply reveal the correct answer.
4. Correct proof is unlocked only after explicit player confirmation.
5. Keyboard, mouse, and controller navigation must work; no clickable-only feature.
6. Co-op should use shared evidence state but individual inspection UI where practical.

Completion gates:

- native UI model test proves evidence is not auto-marked;
- test can make wrong and right deductions;
- controller/keyboard focus path exists;
- screenshot/browser evidence shows interactive workspace rather than static instructions.

### WS-C — Four-character party, bots, co-op team-wipe rules

Owns:

- `src/systems/party_bots.gd`
- future `tests/party_bots.gd`
- future bot visual/controller glue files if needed

Parent integration later touches:

- `src/systems/coop_game.gd`
- `src/core/main.gd`
- `src/core/hud.gd`
- enemy target selection
- save/load

Scope:

1. Derive canonical roster Ton/Khim/Aom/Ek from human claims; bots fill vacancies.
2. Solo = one human + three bots; co-op humans claim characters and bots fill the rest.
3. Host-authoritative bot simulation, snapshots for guests, reconnect/handoff to bot and back.
4. Bots follow, hold, aid, investigate, defend; imperfect/low damage only.
5. Bots can be downed, become inactive/untargetable, then recover. They never count as humans in failure.
6. Human down/revive/spectate state; failure exactly once when all human-controlled characters are down.
7. Party frames in HUD with character, owner human/bot, HP/down state.
8. Story gates require all canonical characters near and all connected humans ready; bots never secretly satisfy human confirmation.

Completion gates:

- native party roster/failure tests;
- co-op join/leave/reclaim tests;
- solo party visible/testable in gameplay;
- enemy targeting excludes downed bots;
- no failure when only bots are down;
- failure when all humans are down even if bots remain active/recoverable.

### WS-D — Jumpscare action-horror director

Owns:

- `src/systems/jumpscare.gd`
- future `tests/jumpscare.gd`
- future scare cue/animation resources if needed

Parent integration later touches:

- `src/core/main.gd`
- `src/core/echo.gd`
- audio/captions/co-op networking

Scope:

1. At least three authored scare beats in the campaign spine, plus systemic ambient scares.
2. Scare beats use setup -> misdirection -> burst -> release, not random unavoidable damage.
3. Deterministic host-authoritative replication for co-op; nearby humans get the same beat with local camera/audio intensity.
4. Integrate ghost/mob skeletal actors and audio/subtitle cues.
5. Accessibility controls for reduced flash/reduced motion; no photosensitive full-screen strobing.
6. Scares remain action-fair: telegraphed enough to react, surprising in timing/angle.

Completion gates:

- deterministic scare event test;
- no cinematic/soft-lock regression;
- browser host+guest see the same beat;
- reduced-motion mode alters visual intensity without removing gameplay information.

### WS-E — Skeletal NPC/mob actors and cinematic playback

Status update 2026-12-09: the first actor layer is landed and integration-tested, and the rendered audit harness now exists. The remaining work is presentation quality rather than schema existence: stronger editorial motion and per-shot framing. Village-NPC leg articulation and useful first-person tool evidence are now landed. The historical scope below explains the original work breakdown.

Owns:

- future `src/story/cinematic_actors.gd`
- future `src/world/humanoid_rig.gd` or additive rig utilities
- future `tests/cinematic_actors.gd`
- future rig/clip tests

Parent integration later touches:

- `src/story/cinematic.gd`
- `src/systems/coop_avatar.gd`
- `src/world/village_npcs.gd`
- `src/core/main.gd`

Scope:

1. Reuse existing 19-bone `player_avatar_rig` and skinned village rigs first; do not wait for external assets.
2. Generalize party rigs for Ton/Khim/Aom/Ek visual identity.
3. Add procedural clips: idle, walk, turn, talk, listen, gesture, inspect/carry, repair/tie, heal/revive, recoil/down/get-up, ghost emerge/stalk/release, scare burst.
4. Actor-bind cinematic lines: speaker visible/pose/animation, listeners present, camera target.
5. Include Fon, Kla, Somphon/flashback, Rit, Mali, and important mob/ghost figures where practical.
6. Co-op cinematics replicate actor state deterministically.

Completion gates:

- cinematic actor binding test;
- rig tests verify required bones/clips;
- visual contact sheet or screenshots under `build/evidence/`;
- no camera-only mandatory truth scene remains in the compressed campaign spine.

### WS-F — Graphics settings and cross-platform performance

Owns:

- `src/systems/graphics_settings.gd`
- `tests/graphics_settings.gd`
- `docs/IMPLEMENTATION_NOTES.md`

Parent integration currently in progress touches:

- `src/core/main.gd`
- `src/systems/weather.gd`
- `src/core/world.gd`
- `src/world/district_detail.gd`
- `src/core/hud.gd`

Scope:

1. Presets: Performance/Low, Balanced, High, Adaptive.
2. Real bilinear 3D resolution scaling through `scaling_3d_scale`; adaptive uses measured frame time with hysteresis and clamped scale range.
3. Platform defaults: web/mobile conservative low; desktop balanced.
4. Migration from old boolean enhanced setting: true -> balanced, false -> low.
5. Persist in `user://monsoon_display.cfg` without breaking controls/user settings.
6. Apply camera far, weather detail/rain, practical light budget, surface detail, and later foliage visibility ranges.
7. Pause/title UI exposes preset state clearly in Thai/English.
8. Validate WebGL compatibility; no renderer-exclusive features required.

Completion gates:

- `tests/graphics_settings.gd` passes;
- integration smoke test passes;
- adaptive scale does not oscillate or slam to minimum in normal play;
- browser benchmark compares presets and records evidence;
- UI visibly changes/resumes correctly.

### WS-G — Side quests, living world, vehicles/interiors

Important, but not allowed to block the first complete playable story spine.

Scope:

1. Replace repeated side-yard mechanics with the 20 distinct redesigned grounded quests.
2. Preserve the 20 legacy IDs for migration.
3. Connect side quests to evidence, NPC relationships, resources, and epilogues.
4. Expand enterable interiors, boat/motorbike use, flood phases, and alternate routes.
5. Keep systemic NPC barks and Living Village phase changes coherent with story state.

Completion gates:

- side-quest matrix verifies all 20 IDs, distinct mechanics, and migration;
- no side quest is required for mandatory main truth;
- routes remain traversable in every flood phase.

### WS-H — QA, browser co-op, export, deployment

Scope:

1. Fix browser-test path issues (`/monsoon/`, no `/the-last-night/` fallback).
2. Align local Playwright/browser runtime with workflow parity where possible.
3. Run full native suite after every integration wave.
4. Export Web using the existing GitHub Pages preset.
5. Browser smoke + benchmark + rendered co-op host/guest test.
6. Manual or workflow-gated full campaign QA before claiming release quality.
7. Commit in focused chunks, push `main`, verify GitHub Actions, then verify live `https://nnoppons.github.io/monsoon/`.

Completion gates:

- no failing native tests;
- browser boot/gameplay smoke pass;
- host+guest co-op rendered test passes;
- deployed URL serves the new build and reaches gameplay;
- release notes honestly label untested controller/TURN/independent-network cases.

## 5. Required implementation order

1. Finish this planning/status documentation.
2. Collect and validate delegated modules (`party_bots`, `graphics_settings`, cinematic actors, jumpscares, story data). Replace missing/failed workers where needed.
3. Complete graphics integration because it is already mid-edit and small enough to close safely.
4. Implement/integrate party bots and human-only failure rules.
5. Implement compressed complete redesign campaign spine before optional side-content expansion.
6. Make document/evidence inspection fully player-driven as part of the story spine, especially Aunt Mali rice proof.
7. Implement cinematic actor layer needed by the campaign spine.
8. Implement jumpscare director and wire at least three authored campaign beats.
9. Replace endings and checkpoint/save migration.
10. Expand side quests and living-world content after the spine is playable.
11. Full QA/export/deploy.

Do not jump to deployment before steps 3–9 are at least functional.

## 6. Integration rules

- Never discard existing uncommitted work blindly.
- Do not rewrite `main.gd` in one monolithic pass. Wire one module at a time and run focused tests after each.
- Do not edit files owned by an active delegated module until that module is collected or explicitly abandoned.
- Keep legacy IDs where saves depend on them; migrate player-facing names separately.
- Every feature must have a native test or explicit `UNVERIFIED` status.
- Commit only after focused tests pass; do not commit build artifacts or local tool caches.
- Do not push until the full release checklist in WS-H passes.

## 7. Immediate next actions

Current gap matrix: `docs/REDESIGN_GAP_MATRIX.md`. The older action list below is historical context where it conflicts with the matrix.


1. Finish `docs/REDESIGN_STATUS.md` and `docs/REDESIGN_CANON_INDEX.md` and link them from `docs/STATUS.md`.
2. Validate `tests/graphics_settings.gd` and finish graphics integration in `main.gd`/HUD/weather/world.
3. Review `src/systems/party_bots.gd`; write or collect its tests before touching co-op integration.
4. Resume/replace failed story implementation worker; the redesign story data module is still missing and is the highest-priority feature.
5. Collect or replace missing cinematic actor and jumpscare modules.
6. Update `docs/REDESIGN_STATUS.md` after every wave.
