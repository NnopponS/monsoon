# MONSOON Redesign Status

Last updated: 2026-12-09.

## Release readiness summary

**Not yet proven release-ready.** Major redesign systems are now integrated and focused native checks pass, but final full-suite and browser/co-op verification are still in progress. No final live Pages verification has been completed.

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
| Graphics presets/adaptive resolution | IMPLEMENTED, browser QA pending | focused graphics checks previously passed; final low-end browser/mobile evidence pending |
| Native full suite | IN PROGRESS | prior full run reached `EXPEDITION 78/0` then stopped at an obsolete HUD assertion; HUD smoke now passes 69/0 after updating the test contract |
| Web export | PASS local | Godot Web export exit 0; `build/web/index.html`, `.pck`, `.wasm`, and net scripts present |
| Browser gameplay QA | IN PROGRESS | Playwright browser binary installation is running locally; not yet passed |
| Real browser co-op/reconnect QA | NOT DONE | requires host/guest browser test |
| GitHub Pages deployment final verification | NOT DONE | latest commit not pushed at time of writing |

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

## Local/tool artifacts not for blind commit

- `.devin/mcp_config.json`
- `.ohmygame/plugins/`
- `canvas/`
- temporary shell output under `/tmp`

## Remaining release gates

1. Complete the full native suite after latest integration and fix every regression.
2. Run browser cinematic/touch QA against the exported Web build.
3. Run browser host/guest co-op QA, including reconnect/seat reclaim and scare replication.
4. Push the final commit and let GitHub Actions export/deploy.
5. Verify `https://nnoppons.github.io/monsoon/` loads the newest build, starts a run, exposes graphics settings, and preserves Pages-subpath behavior.
6. If time allows before release, replace automatic compressed scene completion with fully playable scene-by-scene presentation and re-author all twenty side quests around redesign narrative roles.
