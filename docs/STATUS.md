# Rehabilitation mission checklist (session memory)

## Redesign coordination entry point

- Active implementation plan: `docs/REDESIGN_IMPLEMENTATION_PLAN.md`
- Live redesign status: `docs/REDESIGN_STATUS.md`
- Canon index: `docs/REDESIGN_CANON_INDEX.md`
- Narrative source package: `tools/MONSOON_REDESIGN_FINAL/`
- User investigation requirement: document/ledger evidence must be fully player-driven (inspect, zoom, mark/pin/compare, confirm deductions), never a static answer panel.


Memory file for the MONSOON rehabilitation mission. Each item is [x] done with commit + evidence, or [ ] not done. Phases follow the mission order: performance/boot, guidance, controller, combat/resources, water, quests, character/settings, sound, level design.

## Phase 0 — hygiene and tooling
- [x] Line-ending normalization, build/ ignored, stray nul removed, UIDs pinned — d982c0b
- [x] Godot 4.7.2 win64 + Web export templates installed locally; benchmark harness tests/benchmark.cjs — 9ec5d5c

## Phase 1 — performance and boot
- [x] Baselines measured: pck 17.07 MB; cold nav-to-title 4676 ms, nav-to-play 7804 ms (localhost, SwiftShader); real-GPU traversal locked 60 fps p95 17 ms (Intel Iris Xe, headed Chromium) — 9ec5d5c commit message
- [x] Texture lossless to lossy WebP q0.82: pck 17.07 to 9.30 MB (-45%), browser QA + visual pass — 9ec5d5c
- [x] Progressive boot: title fast, world builds in time-sliced units with real progress — commit after 9ec5d5c (world/areas/main/hud); integration 59/0, mesh tests pass, canonical browser QA passes on Web export. Engine-to-title measured ~2.7-2.8s both before and after lazy-audio (single-run noise ±20%); the residual is GDScript compile + engine boot, not construction. DELIVERED win is qualitative: title interactive with live progress bar instead of dead white screen during the 3.3s monolithic build; world/audio build behind it
- [x] Audio boot cost moved off critical path: clips indexed not decoded at startup, warmed one-per-frame in boot units, lazy fallback — commit after reorg (lazy audio + MCP config); field_audio+integration pass. NOTE: pck size unchanged (assets still ship); further audio diet would need re-encoding — deferred as low priority
- [ ] Web graphics presets + adaptive resolution (partial infra exists in weather.gd)
- [ ] Runtime stutter audit beyond 60 fps locked measurement

## Phase 2 — objective guidance and onboarding
- [~] Active quest always understandable: objective strip now persistent (dims instead of fading) + route guidance default-on — commit after lazy-audio, browser-verified with screenshot evidence. STILL MISSING: destination name in HUD, quest journal, progress detail beyond region counters
- [x] Route guidance on by default (field_route enabled=true) — same commit. [ ] quest journal; [ ] discovery side quests
- [x] Interactive intro COMMITTED in integration commit: onboarding.gd action-driven tutorial, 48/0 native, hooks wired — browser visual verification pending final QA


## Phase 3 DETAILED AUDIT (2026-12-08) — input system

Current state in src/core/player.gd:
- Hardcoded JOY_BUTTON/JOY_AXIS constants in _on_pad_button/_on_pad_axis — no InputMap actions anywhere for gameplay
- Movement: left stick manual deadzone radial (ok but not configurable); look: right stick same
- Pulse on BOTH RT trigger (hysteresis) and RB — duplicate; sprint/dodge on LB+L3 (mission wants LB=equipment wheel)
- MISSING buttons: B/Circle (dodge+cancel), Y/Triangle (skills), View/touchpad (map), Menu/Options handled where? (check main.gd _install_pad_menu)
- Keyboard is hardcoded physical keys in _keyboard_move (WASD+arrows), mouse hardcoded — no rebinding possible
- pad_type xbox/ps detection exists for prompts (hud.gd) — check how detected; hot-swap partially works via controller_used signal; multi-pad: pad_device tracks LAST-used device
- No persistence of any binding/deadzone/sensitivity; PAD_* deadzone constants hardcoded

STAGED PLAN (small verified units):
- [x] Unit 1 COMMITTED+VERIFIED: player.gd on InputMap actions, mission mapping fixed (B=dodge, LB=wheel, holster in wheel), browser walk/pulse/dodge verified. LESSON: verify node .replace() applied — silent failures caused a broken intermediate state; use edit tool for tab-indented GDScript
- [x] Unit 2 COMMITTED in rebind-UI commit: persistence + corruption sanitize, 7 native checks pass
- [x] Unit 3 COMMITTED: controls_panel.gd full rebind UI, browser-verified rendering, pause menu entry. Polish note: capture-flow clickthrough not yet browser-verified end-to-end
- [x] Unit 4 COMMITTED: analog settings live + vibration wired to damage/pulse/dash — commit after rebind UI. Physical feel unverified without hardware
- [x] Unit 5 COMMITTED: detection + manual override cycler in controls screen, live-apply on close. NOTE: prompts in HUD mostly exist already (hud uses pad_type); cohesive custom icon SET (visual identity) not built — text labels used, acceptable but not the bespoke icon set mission asks for
- [~] Unit 6 PARTIAL: keyboard movement+pulse+dodge browser-verified, capture-flow browser-verified end-to-end; reload-persistence browser check DEFERRED to final integration QA (probe flow fights post-save title layout; native persist round-trip already green); synthetic pad browser pass outstanding; physical matrix honestly unverified-without-hardware

## Phase 3 — gamepad and keybinding (CRITICAL)
- [x] CAPTURE FIX COMMITTED: inverted capture_keyboard flags made all rebinding impossible — fixed + press-twice conflict confirmation added; native 8/8 (tests/capture_panel.gd), browser-verified end-to-end (build/evidence/rebind-mouse-f9.png), integration 59/0
- FIXED: wheel/skills/map now dispatch through rebindable actions (edc7bfc); number-key equip 1-4 intentionally remains hardcoded convenience alternates
- KNOWN GAP: bespoke controller button ICON set not built (text labels in use)
- AUDITS LANDED (committed): audit-level/quests/sound/water .md in docs/ — combat audit still running. Key facts: pck regression to 17.9MB is AUDIO (14.05 MiB media: score 7.2 + monsoon.mp3 2.75 + 1.645 unreachable legacy mp3 dupes); route guidance silently disabled by empty load_choice in main.gd:929; only 5/20 yards get approach spurs; QR complete-field defect at main.gd:1282
- NOTE: 5 parallel audit subagents launched 2026-12-08 (combat/water/sound/level/quests) writing docs/audit-*.md — implementation follows their evidence
- [x] Centralized InputMap actions replacing hardcoded joypad/keys — incl. wheel/skills/map migration commit edc7bfc
- [x] Xbox/PS/generic detection + manual style override — prompt-style cycler commit e9d9dc6
- [x] Full rebind UI with conflict detection, reset, persistence — commit d556eca + capture fix 7f76ac0
- [x] Analog settings: deadzones, sensitivity, inversion, vibration — live in player.gd + vibration wired e5841fd/af29f69
- [~] Hot-plug detection exists pre-launch + joy-device events; disconnect/reconnect and multi-pad co-op separation PARTIAL — browser verification outstanding, physical matrix unverified
- [ ] Cohesive Xbox/PS button ICON set across all screens (text labels in use, bespoke icons not built)
- [ ] Physical controller test matrix (UNVERIFIED without hardware — must stay honest)

## PARALLEL IMPLEMENTATION WAVES (2026-12-09 — parent integrates; agents never commit)
- !!! UNCOMMITTED IN-TREE STATE (cold-restart critical): main.gd contains TWO verified-but-uncommitted units: (a) combat agent's difficulty kill-heal line at _defeated (~line 1786, tests/difficulty.gd 62/0 green) and (b) parent's ten onboarding hooks (preload/member/instantiate/begin/restore/serialize-key/interact/pulse/objective-reached/status-style — integration 59/0 green). src/systems/difficulty.gd + tests/difficulty.gd + tests/echo_characterization.gd are combat agent in-flight (P3 echo.gd refactor may be MID-EDIT — do not commit echo.gd or run exports until the combat agent completes). src/systems/onboarding.gd + tests/onboarding.gd are complete-verified (48/0) awaiting commit with main.gd. COMMIT PLAN: when combat completes, verify all, then commit in order: combat unit → onboarding unit. Quest agent (1c6ab065) works only in src/story/ + market_deduction.gd + tests — disjoint, commits independently when done.
- audio payload diet + loop-edge fix (agent 72dc8b17): COMPLETE+COMMITTED (renderer diet-rate follow-up also committed separately) — media 14.05→7.59 MiB (-46%): 14 orphan legacy mp3s eliminated (verified unreferenced), scorepack re-encoded ~48% smaller formats preserved, music-monsoon.mp3 2.88→1.20MB, loop-edge whole-file fade defect fixed in renderer with RMS proof (boundary dip gone), kit/encounter wavs hash-identical. field_audio 35/0, score_rules 14/0, listening_mix 20/0, encounter_audio 14/0. COMMIT-HYGIENE WARNING: swept into edc7bfc by parent git add -A so the wheel-migration commit message does not mention it — content verified correct; parent now adds specific paths only, never -A. REMAINING: renderer save_encoded still renders score at q5/192k — future full re-renders regenerate large assets unless renderer diet settings updated (follow-up); no permanent loop-edge regression test yet
- onboarding tutorial module (agent b0211d35): src/systems/onboarding.gd + tests/onboarding.gd — parent wires main.gd hooks after
- combat P1-P3 (agent b654cdb4): characterization, difficulty module, kill-heal removal, echo scaling extraction — files echo.gd, difficulty.gd, one main.gd line
- water Phase 0+1 (agent 26af0df0): canonical waterways, carved canals, swimming state machine — files waterways.gd, world.gd, player.gd, weather.gd, field_route.gd, hud.gd
- INTEGRATION RULE: agents do not commit; parent verifies each wave against the full suite before committing in dependency order

## Sound coverage pass (user priority) — in flight by parent
- [x] UI sound language v1 COMMITTED in integration commit: ui_hover/ui_confirm/ui_back cues synthesized from cassette-button material in renderer (5-7KB each, reproducible via render_ui_cues); atmosphere.ui() caption-free channel; hud._btn wires hover+confirm for ALL hud-built buttons; controls_panel buttons wired; ui_back on Esc screen-exits. Verified: capture_panel 8/0, listening_mix 20/0. FULL verification blocked until water agent finishes weather.gd (mid-edit breaks compile chain — environmental, not a defect)
- [ ] combat vocalization (telegraph warnings, hit confirmation, defeat cues) — blocked on echo.gd (combat agent)
- [ ] dynamic rain/canal layering + thunder one-shots — blocked on weather.gd (water agent)

## Phase 4 — combat redesign
- [x] AUDIT COMMITTED: docs/AUDIT_ARCHIVE.md — full archetype/telegraph/AI/boss evidence with P0-P5 implementation order
- [x] P0 COMMITTED: player.rumble helper — combat input path was aborting live; integration 59/0 equipment 15/0
- [x] combat P1-P3 COMMITTED: difficulty module + kill-heal removal + echo scaling extraction with 216-assertion parity proof — 949/0 characterization, 152/0 difficulty, production spawn wiring landed in integration commit. REMAINING GAPS: co-op difficulty broadcast not wired, no settings UI yet, boss redesign P4+ not started
- [ ] Remove auto 10-HP heal on kill (Standard) — part of P2 in flight
- [ ] Boss phases with readable patterns + vulnerability windows (P4)
- [ ] Story/Standard/Survival difficulty profiles (P2/P3 in flight)

## Phase 5 — finite weapon resources
- [ ] Finite reserve cells + consumable refits + pickups/merchant supply
- [ ] Emergency fallback attack; save migration; exploit-proofing

## Phase 6 — water and flood gameplay
- [x] Riverbank/riverbed collision replacing solid canal floors — COMMITTED: carved canals, segmented concave collision, deck colliders
- [x] Wading/swimming/buoyancy/stamina; exits at docks/ladders/banks — COMMITTED: WaterState machine, oxygen/drowning, HUD meters live, mantle exits. waterways 125/0, routes 3922/0, integration 59/0
- [~] NPC/enemy/nav updates NOT DONE: echo AI still paths flat through water (Phase 3); save-Y migration partially covered by probe system
- [ ] water polish: splash/underwater audio treatment, camera waterline, swim visuals
- [ ] design open: water stamina dedicated meter vs tool-energy unification; drowning quantizes whole HP

## Phase 7 — quest and narrative depth
- [ ] Four districts mechanically distinct investigations
- [ ] 20 side sites incremental improvement
- [ ] Wrong choices recoverable with feedback

## Phase 8 — character and settings
- [ ] Pre-expedition class selection visibly presented
- [ ] Appearance presets/clothing/equipment preview
- [ ] Full title+pause settings persisted independently of saves

## Phase 9 — sound design pass (user priority)
- [x] Production audio pass: 44.1 kHz stereo weather beds, three surface footstep sets, mechanical cassette/selector/UI foley, cinematic encounter layers, mono positional WAVs, dark modal/village-to-boss score progression. score_rules 14/14, field_audio 35/35, listening_mix 20/20, encounter_audio 14/14. Physical-speaker listening remains a separate human check

## Phase 10 — level design pass (user priority)
- [ ] Map layout variety/landmarks audit against docs/PRODUCTION_GUIDE.md

## OhMyGame integration
- NOTE 2026-12-08: project auto-registered as godot-game type (ohmygame.json); open_project works. game_use needs Godot executable — GODOT_PATH wired into .devin/mcp_config.json env (active after session restart). asset_search NOT available for godot-game projects. Generation tools unusable (no providers, user declined). Realistic value: visible playtesting via game_use once Godot path resolves; otherwise marginal — the repo Playwright harness is richer. Do not sink more time here.
- [x] App installed at %LOCALAPPDATA%/Programs/OhMyGame (silent NSIS install); .devin/skills/ohmygame-studio/SKILL.md installed; .devin/mcp_config.json written
- [x] Provider keys — USER DECLINED providers; will use repo-native synthesis tooling instead; generation tools in OhMyGame stay unused
- [x] MCP host verified responding to JSON-RPC initialize with --data-dir fix; .devin/mcp_config.json final — USER MUST RESTART DEVIN SESSION for the server to load into the session (MCP config is read at session start)
- [ ] ohmygame-studio MCP registered for the agent; SKILL.md installed

## Repo reorganization
- [x] 58 loose root scripts organized into src/{core,systems,world,story} with git mv, all static references rewritten, CI updated — commit after progressive boot; integration 59/0, 11 reference-sensitive native tests pass, export verify in flight

---

# Milestone: open-world Godot alpha

The previous Canvas release is superseded but preserved. This is a new Godot project, not a port of the previous maps.

| Scope | Evidence |
| --- | --- |
| Village | 400 × 400 m, six landmarks, ten roads, two canals. Terrain geometry batched for browser use. All 1,252 deterministic physics samples passed including evidence, sampled road points and possible stashes. |
| RPG | Three paths and nine skills, four relic types, Legacy ranks. Engine simulation tested 6,300 seeded encounter rolls. |
| Campaign logic | 37 headless integration checks: movement state, buying a skill, road map overlay, four site restores, three finale waves, choice and ending, death, Legacy, fresh seed, resume. Separate release harness exercises the real game system graph. |
| Sound | Recorded/layered production cues, optional Thai/English sound captions, and a licensed dark acoustic/world score progression. See [field audio provenance](PRODUCTION_GUIDE.md), [encounter sources](PRODUCTION_GUIDE.md), [music](PRODUCTION_GUIDE.md), and [score tracks](PRODUCTION_GUIDE.md). |
| Cinematics | Three real Godot camera sequences: arrival, radio-tower reveal, and ending. All can be skipped. |
| Gear & merchant | Four different tools and in-world purchases. The original shop and upgrades use the real game inventory. |
| Project tools | Studio and document guidance drawn from OhMyGame, and a read-only browser playtest bridge are included. No external MCP connection or commercial asset generation was performed. |

Scripted native tests use direct scene scenarios, not normal first-time player traversal. The browser smoke tests start from the visible title and send real controls. No measured first-time run time, frame-rate guarantee, physical phone pass or GitHub Pages production deploy is implied. This build is not yet an AAA-scale game.

## Release barriers
Proceed only with the new Godot branch. No existing repositories were changed. The public NnopponS/the-last-night repo was still absent when checked; no old Canvas fallback has been published.

## Next playable content
1. Turn market and school into distinct 10–15 minute quest chains: NPC conversation choices, flood routes, a walkable school interior, nighttime events and lead clues that can be recovered by two separate approaches.
2. Add run-to-run route changes that are more meaningful than shuffled caches: gating by the river level, different echo packs, rerollable artifact decisions. Preserve coherent authored landmarks and story logic.
3. Add signature encounters with telegraphed phase moves and an interactive radio room. Build and test physical-device graphics presets. Time at least three blind runs before claiming the hour target; report median and range.


## Detail pass
Five focused GPT-6.2 Astra art roles worked on the shop/NPC, six echo models including the boss, 20 yard assemblies, world materials and architecture, and interface/story presentation. Additional handmade work at the integration layer includes a chamfered first-person recorder with recessed fittings, calibrated labels, a batched perforated grille, and three distinct attachments. Field markers use purpose-specific physical props. Screenshots from the survey camera and model showroom show actual meshes, not concept-only replacements. Design rationale is in [PRODUCTION_GUIDE.md](PRODUCTION_GUIDE.md).

20 yards are continuous open-world encounter locations with shared encounter grammars, not 20 disconnected maps. Separate native suites exercise stage completion, RPG progression and route invariants. A normal first-time player's 55–70-minute timing on actual hardware remains unverified.

## MONSOON: Voices Across the Water

The player-facing title changes without changing the Godot application save name. The four investigation sites now have two field observations, interactive reconstruction with recoverable incorrect choices, and optional record decisions that change the epilogue. The fourth ending requires four cleared yards plus selecting the far-bank listening stance with Mali. Captions and dialogue are bilingual text; there is no voice acting.

Web exports include an opt-in Field Radio browser co-op mode for up to four including the host, with a short invite code and public PeerJS signaling. Direct connectivity across real separate networks is not verified; symmetric NAT or restrictive firewalls may prevent joining. The host stays authoritative and leaving ends the room. Controller input is supplementary to keyboard, mouse and touch; physical controller compatibility is not yet verified.

## Public solo preview and next test branch

The first public Pages build is the known solo preview, not the current playtest branch. The next branch includes the narrower ferry lane and marked crossings, revised market dressing, reduced HUD, the seven-clue fifth-ending chain, and recorded sound beds and effects. The optional fifth ending is The Last Reply. The four original endings still use their previous conditions.

Two Web Godot games joined the same room over ordered WebRTC on one test machine and instantiated each other's avatars. Native joint combat tests exercised the host and admitted guest attack handlers against one real enemy. Browser movement/combat convergence and independent-network/four-client engine play are not yet established. Host migration is not provided. The target of one meaningful hour still needs observed blind playthroughs.

## Character movement and surface pass

- Four co-op variants use an articulated 19-bone skeleton and individually fitted workwear and equipment. Bone-driven cloth uses separate woven-canvas and field-cloth diffuse, normal and roughness detail. Standing, walking and triggering a signal no longer share the same pose.
- Five ordinary echo species and The Dead Channel use per-species skinned mesh hulls, with curved profiles and distinct wear/material masks. Existing fixture tests protect deterministic attack timing, hazard bounds, and host-authoritative hit logic.
- Mali uses a 14-bone skinned rig for greeting, blinking and breathing. The original apron emblem is retained; the blouse and apron have authored cotton texture and mesh stitches. Fon, Kla and Teacher Yaem do not yet have separate full-bodied actor meshes.
- The first-person equipment grip has 12 attached bones across two wrists, thumbs and fingers. The silhouette and lighting remain stylized rather than photorealistic.

## Interactive salvage and soundtrack

Six of the twelve optional caches are now locked physical cases. The player can tune and test a marked return signal, safely reconnect a line, or release a three-step mechanical latch. Wrong attempts do not consume equipment or reward progress. The other six loose tape fragments remain quick pickups. Completed cases remain visibly open and cannot be rewarded twice.

The score uses the original village track plus licensed exploration, tension, boss, and ending music. The exploration tracks alternate over time and chapter changes. Cues crossfade; the ending track plays once, while the private tape lowers the score out of the way. All previously recorded sound effects are unchanged. See [score credits](PRODUCTION_GUIDE.md).

### Direct case controls

The optional cases use a diegetic, touch-enabled close-up rather than stacked menu buttons. Turn the dial and test its return, seat the loose connector in its socket, or lift and slide a mechanical latch. The same progression reducer handles keyboard fallback and never awards loot on cancelled gestures. Regular loose pickups and other dialogue screens are unchanged.

## Restart-critical state (updated mid-integration)
- COMMITTED: difficulty+combat scaling (949/0, 152/0), onboarding+UI sounds+difficulty wiring integration commit, test determinism hardening, water Phase 0+1 (waterways 125/0, routes 3922/0, integration 59/0)
- IN FLIGHT subagents: quest repairs 1c6ab065 (owns src/story/*, market_deduction.gd, tests/quest_repairs.gd), level impl f7a6529f (owns world.gd, field_route.gd, src/world/* except market_deduction), sound coverage fefdaa13 (owns weather.gd, echo.gd, atmosphere.gd, render_aaa_audio.py), weapon economy e8b0fd97 (owns gear.gd + economy; MAY additively edit main.gd/hud.gd)
- DO NOT touch contested files until those waves report. Integrate in order: quest -> level -> sound -> economy, wiring each wave's documented main.gd/hud hooks
- Browser verification PARTIAL: playwright junctions created at node_modules/ (gitignored, pointing into zavora nested install); chromium-1194 binary works via executablePath; probe contract is ?playtest=1 + window.__LAST_NIGHT_TEST_STATE__ (JSON string). Last probe reached title but start-click missed PLAY — unverified whether regression or probe aim; evidence screenshots in build/evidence/
- OhMyGame GODOT_PATH fixed in .devin/mcp_config.json (was backslash-mangled); user should also set it in the app GUI for durability
- user://monsoon-controls.cfg contamination deleted; capture_panel.gd now snapshot-restores bindings

## Restart-critical state (2026-12-09 current Devin goal session)
- Goal: finish MONSOON as a playable fun co-op action horror Web game, deploy to GitHub Pages, optimize with real graphics settings, make storyline complete, replace Aunt Mali ice evidence/theme with rice, add jumpscares, mob/NPC skeleton animations in cutscenes, and fill the 4-person party with immortal/semi-immortal bots. Bots may help but must not count as humans for failure; failure only when all human players are down/dead.
- Poteto constraint: user asked for 5 subagents and SWE2.1 only. `subagent_explore` background failed with “Permission denied: no API providers are available”; `subagent_general` foreground/background works. Five background audit agents were started: narrative 04c1216e, combat/bots/jumpscare e56b12d7, graphics/perf 6202954a, characters/cutscenes 56ffa6a4, deployment/QA 86824b03. They are audit-only, no edits/commits.
- Existing uncommitted work before this session includes prior quest repairs, level metrics, sound coverage, finite-cell economy and OhMyGame/canvas/redesign files. Do not discard it. Baseline native suite initially failed in guest_salvage because economy code accessed missing Dictionary key `row.role` in coop_game.gd. Fixed by adding `_pose_role()` and safe role/alive access; `guest_salvage` now passes 12/12.
- Full native rerun after that progressed through many green suites but stopped at `field_loadout`: FAIL “solo pause freezes battery work” (22 checks, 1 failure). Root cause not yet fixed. Test expectation: after `energy=26`, `_action("refit_cell")`, `_screen("pause")`, `_process(5.)`, energy must still be 26 and cells.refit_id=="thread". Need inspect whether refit actually starts because finite reserve is consumed, whether screen/pause or process freeze behavior is correct, and whether test fixture needs updated expectation. Do not assume.
- Native suites already green in rerun before field_loadout included RPG 73/0, expedition 78/0, integration 59/0, routes 3922/0, sites 123/0, equipment 15/0, roles_story 15/0, class_profiles 58/0, narrative_blackbox 112/0, echo_finale 58/0, hud 69/0, field_audio 46/0, echo_skeleton 185/0, merchant_rig 14/0, mali_receipt 47/0, mali_stage 170/0, coop_avatar_rig 90/0, recorder_hands pass, salvage 39/0, gestures 12/0, score 14/0, interiors 72/0, village_npcs 53/0, verge 39/0, sentinel 16/0, title UX 10/0, pause help 28/0, touch 56/0, mobile 9/0, narrative objective 14/0, campaign regression 3/0, cinematic focus 16/0, presentation 21/0, coop interiors 19/0, receiver checkpoint 58/0, guest salvage 12/0, coop salvage lifecycle 32/0.
- Godot binary exists in workspace: `build/tools/Godot_v4.7.2-stable_win64_console.exe`. Run `GODOT_BIN='D:/Projects/monsoon/build/tools/Godot_v4.7.2-stable_win64_console.exe' bash tests/run-native.sh`. Export exists at build/web but may be stale.
- Remote is `https://github.com/NnopponS/monsoon`; branch main was already ahead 30 before this session. Do not push until verified. Pages workflow already exists at `.github/workflows/pages.yml`.
- Huge redesign docs live in `tools/MONSOON_REDESIGN_FINAL`; they are proposed canon, not implemented. Full 851-line implementation is unrealistic in one pass; use a compressed but complete canonical arc inside the existing four-district/finale framework. User specifically wants ICE changed to rice even though the redesign still names icehouse/ice cargo.
- Important current content facts: `src/core/areas.gd` has 20 mechanically distinct yards with internal IDs including `icehouse`; `src/story/quest_data.gd` and `src/story/story_arc.gd` contain visible rice boat/rice receipt/three sacks of rice text; `src/world/market_deduction.gd` has rice receipt/Mali words; `main.gd` visible references at roughly lines 1296, 1480, 2300; tests quest_repairs expects ice strings and must be updated. Internal ID `icehouse` may remain for compatibility unless there is a clean migration.
- Existing skeleton/animation infrastructure is real: echo_skeleton test shows six skinned echo species, village_npcs shows yaem/rit/fon skinned rigs, merchant rig exists, player_avatar_rig has 19 bones and gait/signal animation. Cinematic is mostly camera-only; need add actor rigs/animation to existing cutscenes rather than starting over.
- Existing coop has no bots. `coop_game.gd` supports host/p1-p3 remote avatars, host-authoritative enemy damage, guest respawn. Suggested design: new `party_bots` module using coop_avatar/player_avatar_rig; host/solo simulates bots as immortal fillers, guests receive bot rows in world snapshot; `_seat` must accept bot IDs. Bots distract enemies and do low damage. They do not count as humans in team-wipe logic.
- Graphics currently only binary Enhanced toggle in pause using `DISPLAY_PREFS` and `weather.set_quality`; no real preset/adaptive resolution. Need implement data-driven quality module and settings UI.
- Update after initial fixes: `field_loadout` failure was an outdated test fixture, not a runtime defect. Finite cells intentionally cannot refit with zero spares; test now explicitly sets `cells.reserve=1` before pause-freeze case and passes 22/0. `quest_repairs` 71/0 and `map_metrics` pass. `combat_audio` passes 19/0 only with `--audio-driver Dummy`; run-native now includes quest_repairs, map_metrics, and combat_audio in the correct audio-driver group.
- Rice rebrand in progress: created rerunnable codemod `tools/rebrand_rice.py`. It applied 206 exact replacements in 27 files across game/src/tests/docs/redesign, changing visible ice cargo/receipt/ledger/icehouse presentation to rice while intentionally preserving save/migration IDs `icehouse` and `ice_receipt`. Evidence log `build/evidence/rice-rebrand.log`. Remaining scan only showed false positives (service/device/voice/sluice), one variable named `ice` in market_ledger SVG art, and test message text “no ice arrived” that is only a test label, not output. Need run native tests because many expected strings changed. Do not blindly rename internal IDs.
- Narrative audit 04c1216e completed. Key guidance: preserve save IDs; use relief rice as `three sacks of rice`/`ข้าวสารสามกระสอบ`; full manifest implementation is too large for one vertical slice. Recommended compressed complete arc: opening/fake tape -> party assembly -> rice market proof -> pump/father proof -> tower splice -> hidden room -> betrayal/Kla truth -> final gate -> five ending choice. Mandatory even in slice: four canonical characters visible, bots fill seats, story gates wait for humans, actor rigs in cinematics, at least 3 authored scare beats, rice replaces ice, pre-ending checkpoint. Target data shape: scene_id/trigger/location/actor_presence/actors/lines/choices/sets/on_complete. Party save shape owner human-or-bot per Ton/Khim/Aom/Ek. High-value tests: rice migration, scene schema, cinematic actor bindings, party roster bots, story gate rally, vertical slice blackbox, endings redesign.
- Cutscene/rig audit 56ffa6a4 completed. Key facts: current echo species are real Skeleton3D mobs but machine-like; party rig is real 19-bone procedural humanoid but old-role-specific; Yaem/Rit/Fon and Mali have partial rigs; cinematic.gd is explicitly camera-only and has no actors. Minimal feasible path is not 214 bespoke animations. Build reusable procedural humanoid/mob animation kernel with composable clips: idle_breathe, locomote, turn_step, sit_kneel, talk, listen, gesture, use_handheld, inspect_carry, repair_tie, heal_revive, recoil_down_getup, vehicle_pose, ghost_emerge_submerge, ghost_stalk_attack, ghost_release_dissolve, boss_chain_motion, scare_burst. For this session, integrate a smaller actor layer using existing player_avatar_rig/village NPC rigs rather than rewriting all rigs, but design APIs so humanoid_rig can replace internals later. No external paid assets required.
- Implementation delegation plan (separate before serializing shared state): spawn five background subagent_general workers, each forbidden from committing and each owning disjoint new files only: (1) party bots module/tests, (2) graphics settings module/tests, (3) cinematic actor layer/tests, (4) jumpscare module/tests, (5) compressed redesign story canon data/tests. Parent integrates main.gd/hud/coop/cinematic after review. This avoids simultaneous writes to contested central files.
- Combat/coop audit e56b12d7 completed. Key implementation route: reuse unfilled network seat IDs p1..p3 for host-local bots; world rows gain bot/hp/down metadata; `_host_fire` is ideal for bot attacks because it already validates energy/cooldown/LOS/class/tool math. Bots should be effectively immortal by going down, becoming untargetable/inactive, and self-reviving after fixed delay; they never count toward failure. Party failure only when all real humans are down. Current host death immediately ends run and guest respawn is incoherent; needs rewrite. Combat fun gaps: no bots, no jumpscares, no encounter director/formation, Far Shore ambush is solo-only and explicitly avoids surprise cues. Fast wins: host fills seats, bot follow/fire/aid, co-op Far Shore conversion, 3 authored scares, boss adds cap/exposure. New implementation agents started: party bots 50f752bd, graphics 9710628b, cinematic actors 0c6636c3, jumpscare a5e945ed, compressed redesign story a8c6ef2a. They own disjoint new files only and must not edit central files/commit.
- Test harness fixes: `field_guide` nondeterministically emitted InputMap errors because actions can be absent in a fresh test process. Added `CONTROLS.ensure_actions()` before rebinding; field_guide now passes 102/0. Rice rebrand key suites pass: market_deduction, quest_repairs, atlas_investigation, mali_stage, narrative_blackbox, integration.
- Rice rebrand refinement: normalized Thai wording to `ข้าวสารสามกระสอบ` per narrative audit recommendation. Regenerated `09_SCENE_MANIFEST.json`, `10_DIALOGUE_LINES.jsonl`, `11_DIALOGUE_LINES_TH.csv`, `00_COMPLETE_SCRIPT_COMBINED_TH.md` using `tools/MONSOON_REDESIGN_FINAL/tools/build_manifest.py`, then regenerated `13_SHA256SUMS.txt`. `tools/rebrand_rice.py` updated so reruns preserve normalized wording. Beware grep for `rice receipt` matches inside `rice receipt`; use word boundaries/case carefully.
- Graphics audit 6202954a completed. Key facts: WebGL setup/progressive boot/static batching are already good. Export payload currently index.wasm ~39.5 MB raw (~10.05 MiB gzip) and index.pck ~11.22 MB raw (~10.74 MiB gzip). Main missing runtime optimization is real 3D resolution scaling/adaptive resolution; Balanced mode is mostly cosmetic. Recommended central `src/systems/graphics.gd`: presets performance/balanced/enhanced/auto, adaptive/fixed scale, persisted in `user://monsoon_display.cfg` with migration from old boolean enhanced. Apply bilinear `scaling_3d_scale`; pixel budgets 960x540/1280x720/1920x1080; weather detail/rain/light budget/surface detail/foliage range/camera far. Load before `_boot_collect`, tick only during play, expose pause+title controls. Tests should inject frame times and verify hysteresis/clamping. Also browser tests incorrectly use `/the-last-night/` instead of real `/monsoon/` path.
- Graphics audit 6202954a completed. Main need: central graphics service with performance/balanced/enhanced/auto presets, adaptive/fixed bilinear 3D scale, migration from boolean enhanced, early load before boot construction, runtime weather/surface/foliage/camera controls. Payload: wasm ~39.5MB raw (~10MiB gzip), pck ~11.2MB raw. Browser/benchmark paths stale `/the-last-night/`; real deployed subpath `/monsoon/`.
- Deployment audit 86824b03 completed. Pages pipeline mechanically credible and live URL answers, but normal deploys are not gameplay-gated and manual full QA deliberately disables deploy. Native QA was red before field_guide fix; combat_audio emits leak ERROR lines even when assertions pass and must be fixed or harness policy adjusted. Browser coverage is smoke only, coop rendered coverage only host+one guest loopback, no TURN/independent-network proof. Local node_modules currently Playwright 1.64.1 junction mismatch; workflow parity is playwright 1.56.1 + chromium-1194 + peer/express. Exact export commands documented in audit. Release blockers: unstable dirty tree, missing goal features, stale export/live artifact, no complete campaign browser QA.
- `combat_audio` leak/ERROR fixed by stopping/clearing deck streams and allowing queued audio/timer cleanup before quit; now passes 19/0 without resource errors under Dummy audio. `field_guide` passes 102/0 after ensure_actions fix.
- `landing_services` failure was an outdated expectation of free shelter energy refill. Finite-cell canon intentionally makes shelter heal/save but not refill cells; test updated to expect hp full and energy unchanged.
- Latest tail-test results after fixes: PASS landing_services, gear_wheel, building_parcels, market_ledger, market_documents, quest_repairs, map_metrics, listening_mix, encounter_audio, combat_audio. Still FAIL market_runoff (2 failures: authored lantern selected at physical mount; only one shared light hits drying table) and mali_stall_set (real records lamp selected under existing four-light cap). These are practical-light selection regressions in `weather._choose_practicals`; inspect warm_map/light_points/score hysteresis. Do not remove four-light cap.
- Implementation agents still running at compaction point: bots 50f752bd, graphics 9710628b, cinematic actors 0c6636c3, jumpscare a5e945ed, compressed redesign story a8c6ef2a. They own only new files. No implementation files existed yet when last checked.
- Practical-light regression fixed. Cause: progressive boot installed weather after the first world flush but before `MaliWetRecords` and `MarketRunoff` existed, so dynamic lamp registration found no nodes. Added `weather.register_dynamic_practicals(world)` and call it after all world build steps. `market_runoff` now passes expedition 125/0 and `mali_stall_set` 40/0.
- Full native suite `build/evidence/native/full-suite-stabilized.out` completed exit 0 after rice rebrand, practical-light fix, finite-cell test updates, field_guide and combat_audio fixes. No `Godot error detected` or FAIL markers. This validates the pre-feature integration baseline.
- Baseline committed locally as `1e00b08 Integrate economy, audio, quest repairs, and rice canon` after full native suite exit 0. `src/systems/graphics_settings.gd` intentionally excluded because implementation agent had not reported/tested it. `.devin/mcp_config.json`, `.ohmygame/`, and `canvas/` remain uncommitted.
- Current integration work after baseline commit: graphics implementation underway using subagent-created `src/systems/graphics_settings.gd` (805 lines, syntax check passes). Parent is integrating it into `main.gd`/`weather.gd`; do not discard. Weather now has continuous detail_density/weather_detail/practical_light_budget and dynamic apply methods. Remaining integration: world surface detail hook, main apply/cycle/persist/adaptive tick, HUD preset controls, tests. Baseline commit 1e00b08 is safe.
