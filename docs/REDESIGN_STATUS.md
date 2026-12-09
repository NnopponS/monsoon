# MONSOON Redesign Status

Last updated: 2026-12-09.

Live implementation status for the redesign. This file is intentionally shorter and more current than the long historical log in `docs/STATUS.md`.

## Release readiness summary

**Not ready to ship.** The game has a stable pre-feature baseline and a credible Web deployment pipeline, but the redesign storyline, canonical bots/party rules, skeletal actor cinematics, jumpscares, player-driven investigation upgrades, and final browser/co-op QA are not complete.

## Verified baseline

| Area | Status | Evidence |
|---|---|---|
| Pre-feature native baseline | PASS | full suite exit 0, `build/evidence/native/full-suite-stabilized.out` |
| Baseline commit | DONE | `1e00b08 Integrate economy, audio, quest repairs, and rice canon` |
| Rice rebrand | DONE in text/data | visible ice evidence replaced with relief rice; legacy IDs preserved |
| Practical-light regression | FIXED | market runoff/Mali stall focused tests passed before baseline commit |
| GitHub Pages workflow | EXISTS | `.github/workflows/pages.yml`; not yet verified for final build |
| Live Pages URL | EXISTS but stale/unknown gameplay | `https://nnoppons.github.io/monsoon/` not yet final verified |

## Redesign feature matrix

| Feature | Status | Notes |
|---|---|---|
| Complete redesign storyline | NOT IMPLEMENTED | highest priority; old campaign flow still active |
| Compressed campaign spine | NOT IMPLEMENTED | required first playable form of full truth arc |
| Shared evidence/journal/recap | NOT IMPLEMENTED | required for nonlinear one-run truth |
| Player-driven document investigation | NOT IMPLEMENTED | user explicitly requires inspection/marking/confirmation, not an answer panel |
| 20 distinct redesigned side quests | NOT IMPLEMENTED | legacy IDs exist; repeated old mechanics still active |
| Five canonical endings E1-E5 | NOT IMPLEMENTED | old endings still active |
| Four canonical characters Ton/Khim/Aom/Ek | PARTIAL | canonical bot roster visible in solo, but character select/cutscene identity still old-class-based |
| Bots fill vacant seats | PARTIAL | solo spawns three visible bots; co-op seat reconfiguration incomplete |
| Bots down/recover, not counted as humans | PARTIAL | enemies can target/down bots; solo human death ignores bots; multi-human rules incomplete |
| Human-only team wipe | NOT IMPLEMENTED | current death/failure flow is still old |
| Co-op party ownership/reclaim | NOT IMPLEMENTED | remote avatars are still mostly cosmetic |
| Party HUD | NOT IMPLEMENTED | needs character/owner/HP/down frames |
| Skeletal cinematic actors | PARTIAL | actor layer wired into films; four party actors plus scene NPC/ghost performers spawn, but not full canonical line choreography |
| NPC/mob animation in cutscenes | PARTIAL | reusable procedural clips exist and are used in films; scene-specific choreography incomplete |
| Jumpscare director | NOT IMPLEMENTED | no deterministic scare system yet |
| Graphics presets/adaptive resolution | IMPLEMENTED, PENDING FINAL QA | module wired into game; 140/0 module checks, 11/0 integration checks, 59/0 integration smoke |
| Web/mobile performance settings | IMPLEMENTED, PENDING BROWSER QA | web/mobile conservative defaults, bilinear scale, weather/light/detail hooks |
| Browser/co-op QA | NOT READY | path fallback and workflow parity issues remain |
| Final Web export/push | NOT DONE | do after feature integration and QA |

## Active implementation artifacts

| Artifact | Current state | Required next step |
|---|---|---|
| `src/systems/graphics_settings.gd` | exists, syntax check passed | run `tests/graphics_settings.gd`; finish integration |
| `tests/graphics_settings.gd` | exists | run and fix failures |
| `src/systems/party_bots.gd` | exists, large module | inspect API, add/collect tests, then integrate |
| cinematic actor module | missing | resume/replace worker or implement parent-side |
| jumpscare module | missing | resume/replace worker or implement parent-side |
| redesign story module | missing | highest-priority missing module |

## Current dirty integration work

Graphics integration has been completed locally and is ready for commit-level review: `main.gd` loads/applies/persists/cycles presets and samples adaptive frame time; `hud.gd` exposes title/pause controls; `weather.gd` maps detail to rain, shader detail, and practical-light budget; `world.gd`/`district_detail.gd` receive surface detail. Browser benchmark evidence is still pending.

## User-specific design reminders

- Story completeness is first priority.
- Make the game fun as a jumpscare co-op action game, not only a narrative walk.
- Bots fill the four-character party. They may help but do not count as real human lives. If all human-controlled characters die/go down, the run fails.
- Aunt Mali uses rice, not ice.
- Cutscenes need skeletal NPC/mob actors with animation.
- Graphics settings must let the game run across platforms.
- Document/ledger/investigation screens must be fully interactive: player inspects, zooms, marks/pins/compares evidence and confirms deductions. Do not use the right panel as a static clue answer or instruction-only area.

## Known risks

- `docs/graphics-settings-notes.md` claims a verification command/test; verify rather than trusting the note.
- The party bot module may implement pure logic but lack tests; do not wire blind.
- The previous story implementation worker failed with a provider connection error; assume no story module exists until proven otherwise.
- Browser test scripts were partially parameterized with `GAME_SUBPATH`, but a hardcoded `/the-last-night/` fallback was previously observed and must be fixed before browser QA.
- `.devin/mcp_config.json`, `.ohmygame/`, and `canvas/` are local/tool artifacts and should not be blindly committed.

## Next status update requirements

After each wave, update this file with:

1. exact commit/hash if committed;
2. tests run and numeric pass/fail counts;
3. files integrated;
4. remaining unverified items;
5. whether release readiness changed.
