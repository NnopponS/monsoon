# Milestone: open-world Godot alpha

The previous Canvas release is superseded but preserved. This is a new Godot project, not a port of the previous maps.

| Scope | Evidence |
| --- | --- |
| Village | 400 × 400 m, six landmarks, ten roads, two canals. Terrain geometry batched for browser use. All 1,252 deterministic physics samples passed including evidence, sampled road points and possible stashes. |
| RPG | Three paths and nine skills, four relic types, Legacy ranks. Engine simulation tested 6,300 seeded encounter rolls. |
| Campaign logic | 37 headless integration checks: movement state, buying a skill, road map overlay, four site restores, three finale waves, choice and ending, death, Legacy, fresh seed, resume. Separate release harness exercises the real game system graph. |
| Sound | Native Godot cues, optional Thai/English sound captions, and the original 30.8-second ACE-Step 1.5 loop. See [generation provenance](MUSIC.md). |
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
Five focused GPT-6.2 Astra art roles worked on the shop/NPC, six echo models including the boss, 20 yard assemblies, world materials and architecture, and interface/story presentation. Additional handmade work at the integration layer includes a chamfered first-person recorder with recessed fittings, calibrated labels, a batched perforated grille, and three distinct attachments. Field markers use purpose-specific physical props. Screenshots from the survey camera and model showroom show actual meshes, not concept-only replacements. Design rationale is in [ART_DIRECTION.md](ART_DIRECTION.md).

20 yards are continuous open-world encounter locations with shared encounter grammars, not 20 disconnected maps. Separate native suites exercise stage completion, RPG progression and route invariants. A normal first-time player's 55–70-minute timing on actual hardware remains unverified.
