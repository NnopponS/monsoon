# MONSOON Redesign Status

Last updated: 2026-12-09.

## Release readiness summary

**Playable release candidate deployed.** The compressed redesign campaign, four-character party/bots, interactive rice evidence, jumpscares, graphics presets, Web export, browser gameplay, and real two-browser co-op QA now pass. Remaining gaps are content-depth gaps documented below, not known crash/release blockers.

## Current integrated state

| Feature | Status | Evidence / notes |
|---|---|---|
| Compressed complete redesign storyline | IMPLEMENTED, integration-tested | `src/story/redesign_story.gd`; 850/0 module checks; 18/0 gameplay integration checks |
| Nonlinear four core districts | IMPLEMENTED | districts can complete in any order; midpoint fires after any two |
| Fifteen mandatory facts | IMPLEMENTED | integration reaches 15/15 facts in one run |
| Five endings E1-E5 | IMPLEMENTED | integration reaches all five available endings and exposes five ending choices |
| Shared evidence/journal/recap | IMPLEMENTED first pass | field atlas prepends a persistent story journal; main districts expose completed scene recap details; journal state is replicated in co-op world packets |
| Player-driven rice-ledger investigation | IMPLEMENTED, focused-tested | inspect, zoom/pan/read, region-pin, compare only pinned evidence, explicitly select/confirm, then feedback/continue/file; 441/0 deduction checks, 66/0 document UI checks, 36/0 ledger checks |
| Aunt Mali rice canon | IMPLEMENTED | visible evidence uses relief rice/`ข้าวสารสามกระสอบ`; internal compatibility keys may still use legacy IDs |
| Twenty side yards | IMPLEMENTED legacy architecture | `src/core/areas.gd` contains twenty hand-authored sites with sequence/collect/defend/purge mechanics; they have not been fully re-authored as the redesign's new narrative side quests |
| Four canonical characters | PARTIAL | Ton/Khim/Aom/Ek canonical party/bot roster and visual casting exist; old class selection remains a compatibility layer |
| Bots fill vacant seats | IMPLEMENTED, browser QA pending | deterministic seats and no fifth playable Kla |
| Bots down/recover, humans-only wipe | IMPLEMENTED, browser QA pending | 114/0 party integration and 109/0 party bot checks |
| Skeletal cinematic actors | IMPLEMENTED first pass | 89/0 actor checks; actor scene-ID evaluation fixed; exact scene-specific line choreography remains incomplete |
| Jumpscare director | IMPLEMENTED first pass | 265/0 module checks; integrated into gameplay with reduced-motion handling and host-to-guest replication packets |
| Graphics presets/adaptive resolution | IMPLEMENTED, browser QA passed | 140/0 settings checks, 11/0 integration checks; desktop/touch browser QA passed; deeper low-end hardware tuning remains future work |
| Native full suite | PASS | `tests/run-native.sh` completed exit 0 with no `SCRIPT ERROR`/`ERROR` gate failures after the release-candidate integration |
| Web export | PASS local | Godot Web export exit 0; `build/web/index.html`, `.pck`, `.wasm`, and net scripts present |
| Browser gameplay QA | PASS | final exported build passed desktop cinematic/input/audio QA and touch movement QA in Chromium |
| Real browser co-op QA | PASS core flow | two isolated Chromium browser contexts hosted/joined through the real UI, established ordered reliable WebRTC, physically moved the guest, and replicated the moving avatar on the host |
| GitHub Pages deployment | PASS | GitHub Actions run for commit `565f3ac` completed successfully; live `https://nnoppons.github.io/monsoon/` browser smoke passed title, real movement, atlas, talents, pulse, and WebAudio |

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
| `tests/redesign_story_integration.gd` | 18 checks, 0 failures |
| `tests/jumpscare.gd` | 265 checks, 0 failures |
| `tests/cinematic_actors.gd` | 89 checks, 0 failures |
| `tests/cinematic_focus.gd` | 16 checks, 0 failures |
| `tests/market_deduction.gd` | 441 checks, 0 failures |
| `tests/market_documents.gd` | 66 checks, 0 failures |
| `tests/market_ledger.gd` | 36 checks, 0 failures |
| `tests/party_integration.gd` | 114 checks, 0 failures |
| `tests/party_bots.gd` | 109 checks, 0 failures |
| `tests/expedition.gd` | 78 checks, 0 failures |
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

1. Replace automatic compressed scene completion with fully playable scene-by-scene presentation.
2. Re-author all twenty legacy side yards around the redesign narrative roles rather than only preserving their IDs/mechanics.
3. Add complete English localization rather than Thai-only canonical scene text/fallbacks.
4. Extend browser co-op QA beyond the proven join/move/replicate core flow to reconnect/seat reclaim and long-session scare replication.
5. Continue low-end device performance measurement and tune the adaptive preset with real hardware evidence.
