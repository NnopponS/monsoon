# MONSOON Redesign Status

Last updated: 2026-12-09.

## Release readiness summary

**Gameplay-foundation release candidate.** The compressed redesign campaign, four-character party/bots, player-driven rice evidence, tactical echo defenses, companion action replication, cinematic orientation validation, jumpscares, graphics presets, Web export, browser gameplay, and real two-browser co-op QA have passed in focused or prior release checks. This wave is still a foundation rather than AAA-feel completion: combat depth, side-quest runtime integration, scene-by-scene staging, localization, co-op hardening, and presentation polish remain open.

## Current integrated state

| Feature | Status | Evidence / notes |
|---|---|---|
| Compressed complete redesign storyline | IMPLEMENTED, integration-tested | `src/story/redesign_story.gd`; 850/0 module checks; 18/0 gameplay integration checks |
| Nonlinear four core districts | IMPLEMENTED | districts can complete in any order; midpoint fires after any two |
| Fifteen mandatory facts | IMPLEMENTED | integration reaches 15/15 facts in one run |
| Five endings E1-E5 | IMPLEMENTED | integration reaches all five available endings and exposes five ending choices |
| Shared evidence/journal/recap | IMPLEMENTED first pass | field atlas prepends a persistent story journal; main districts expose completed scene recap details; journal state is replicated in co-op world packets |
| Player-driven rice-ledger investigation | IMPLEMENTED, focused-tested | inspect, zoom/pan/read, exact pins, pin removal/revision, explicit two-pin cross-document comparison, conclusion confirmation, feedback/continue/file; 446/0 deduction checks, 85/0 document UI checks, 38/0 ledger checks |
| Aunt Mali rice canon | IMPLEMENTED | visible evidence uses relief rice/`ข้าวสารสามกระสอบ`; internal compatibility keys may still use legacy IDs |
| Twenty side yards | IMPLEMENTED legacy architecture | `src/core/areas.gd` contains twenty hand-authored sites with sequence/collect/defend/purge mechanics; they have not been fully re-authored as the redesign's new narrative side quests |
| Four canonical characters | PARTIAL | Ton/Khim/Aom/Ek canonical party/bot roster and visual casting exist; old class selection remains a compatibility layer |
| Bots fill vacant seats | IMPLEMENTED, browser QA pending | deterministic seats and no fifth playable Kla |
| Bots down/recover, humans-only wipe | IMPLEMENTED, browser QA pending | 120/0 party integration and 121/0 party bot checks; replicated rows preserve companion orientation/action metadata |
| Skeletal cinematic actors | IMPLEMENTED first pass, rendered audit started | actor orientation/coverage checks pass; deterministic `_stage()` now evaluates the cast; tower performers are visible again, wide-cast lanes were spaced out, gameplay objective glyphs no longer intrude into films, casts walk into opening blocking, and villager rigs now have weighted thigh/knee/ankle articulation; scene-specific editorial choreography and hand-authored motion remain incomplete |
| Jumpscare director | IMPLEMENTED first pass | 265/0 module checks; integrated into gameplay with reduced-motion handling and host-to-guest replication packets |
| Tactical ordinary-echo defenses | IMPLEMENTED foundation | recorder/bell/lantern/thread families now interact with serializable sheath, rhythm-guard, weak-point, exposure, and bind state; boss behavior intentionally bypasses the ordinary model; 43/0 tactical checks |
| Redesigned side-quest data | MODELED, runtime integration pending | twenty exact legacy IDs now have distinct redesign quest records and validation, but runtime yards still use the legacy architecture; 608/0 data checks |
| Graphics presets/adaptive resolution | IMPLEMENTED, browser QA passed | 140/0 settings checks, 11/0 integration checks; desktop/touch browser QA passed; deeper low-end hardware tuning remains future work |
| Native full suite | PASS | `tests/run-native.sh` completed exit 0 with no `SCRIPT ERROR`/`ERROR` gate failures after the release-candidate integration |
| Web export | PASS local | Godot Web export exit 0; `build/web/index.html`, `.pck`, `.wasm`, and net scripts present |
| Browser gameplay QA | PASS | final exported build passed desktop cinematic/input/audio QA and touch movement QA in Chromium |
| Real browser co-op QA | PASS core flow | two isolated Chromium browser contexts hosted/joined through the real UI, established ordered reliable WebRTC, physically moved the guest, and replicated the moving avatar on the host |
| Rendered visual audit | IMPLEMENTED first pass | `tests/visual_audit.gd` produces contact sheets, film frames, active track/line state, and bone/root/yaw motion comparisons; latest graphical run: 59 checks, 0 failures, 339 comparisons, 53 captures |
| GitHub Pages deployment | PASS for `f4a4f72` | GitHub Actions completed successfully and the live Pages URL responded with the MONSOON page; no post-`51b04f9` deployment yet |

## Important implementation notes

- The current story integration is compressed/automatic in places: district completion grants the ordered scene chain, midpoint, hidden-room/final-truth scenes, evidence, facts, flags, and care marks. This proves the complete truth arc but is not yet a fully hand-authored scene-by-scene cinematic presentation.
- `compressed_scene_order()` is deterministic validation/order authoring data only. Runtime district access remains nonlinear after the prologue.
- The ledger internal compatibility key `ice_receipt` may remain in code, but player-facing evidence wording is rice.
- Legacy side-site IDs remain compatibility keys. Their existing gameplay is real and varied, but the redesign narrative reskin/rewrite of all twenty is incomplete.
- Co-op replication contracts are validated in native tests where possible, but real Web transport behavior still requires browser host/guest QA.

## Latest focused verification

| Test | Result |
|---|---|
| `tests/redesign_story.gd` | 850 checks, 0 failures |
| `tests/redesign_story_integration.gd` | 235 checks, 0 failures |
| `tests/jumpscare.gd` | 265 checks, 0 failures |
| `tests/cinematic_actors.gd` | 103 checks, 0 failures |
| `tests/cinematic_focus.gd` | 16 checks, 0 failures |
| `tests/scene_presentation.gd` | 24 checks, 0 failures |
| `tests/visual_audit.gd` graphical | 59 checks, 0 failures; 339 comparisons; 53 captures |
| `tests/market_deduction.gd` | 446 checks, 0 failures |
| `tests/market_documents.gd` | 85 checks, 0 failures |
| `tests/market_ledger.gd` | 38 checks, 0 failures |
| `tests/party_integration.gd` | 120 checks, 0 failures |
| `tests/party_bots.gd` | 121 checks, 0 failures |
| `tests/expedition.gd` | 78 checks, 0 failures |
| `tests/tactical_combat.gd` | 43 checks, 0 failures |
| `tests/redesign_sidequests.gd` | 608 checks, 0 failures |
| `tests/browser.cjs` desktop | PASS: title, movement, atlas, talents, pulse; no pointer-lock browser errors |
| `tests/browser.cjs` touch | PASS: touch tap and virtual-stick movement |
| `net/test-transport.cjs` | PASS: reliable ordered WebRTC transport, four seats, full-room rejection, host-leave cleanup |
| `tests/hud_smoke.gd` | 69 checks, 0 failures |
| Full native suite | exit 0 |
| `tests/browser.cjs` final desktop export | PASS |
| `tests/browser.cjs` final touch export | PASS |
| `tests/coop-browser.cjs` final export | PASS real two-browser ordered WebRTC replication |
| Live Pages browser smoke | PASS at `https://nnoppons.github.io/monsoon/` |

## Local/tool artifacts not for blind commit

- `.devin/mcp_config.json`
- `.ohmygame/plugins/`
- `canvas/`
- temporary shell output under `/tmp`

## Remaining release gates

1. Deepen combat beyond the new defensive foundation: enemy roles, attack variety, visible telegraphs, distinct tool handling, and tuning against real play.
2. Continue the rendered presentation pass: stronger hand-authored cinematic motion, shot-level framing review, and deeper model-pose polish.
3. Replace automatic compressed scene completion with fully playable scene-by-scene presentation.
4. Integrate the twenty modeled redesign side quests into runtime yards rather than only validating their data.
5. Generalize the player-driven investigation model to every major document and physical evidence object.
6. Improve companion presence further: pathing, reactions, visible tool use, personality barks, and command-wheel depth.
7. Add complete English localization rather than Thai-only canonical scene text/fallbacks.
8. Extend browser co-op QA beyond the proven join/move/replicate core flow to reconnect/seat reclaim and long-session scare replication.
9. Continue low-end device performance measurement and tune the adaptive preset with real hardware evidence.
