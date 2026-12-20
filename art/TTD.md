# MONSOON | Resume here

Start with [the current task](NEXT.md). Read [PLAN.md](PLAN.md) and [the audit](../docs/GAME-AUDIT.md) sections 2 and 7 before work. The owner's latest instruction supersedes the audit's original order. Finish Blender art before gameplay, audio, saves or engine changes. Do not replace live GLBs. No Godot tests in this phase.

## Checkpoint 01 | Scope

- [x] Baseline `54178158546a6911070914fbe3ad63c742895c58`. Keep the game assets unchanged. Use the [original captures](../docs/media/audit-5417815.jpg) for visual context.
- [x] Count source models using distinct paths under `assets/`. The initial run of `python art/check_models.py --write` returned exit 1, `0/68 pairs present. 68 rows need review.` An empty output tree must fail.
- [x] Split work into independent Blender families. Each has its own TTD with source, change, check, result and next action. Read the relevant log before rebuilding. Protect manual edits to masters before running generators.

## Checkpoint 02 | Model passes

68/68 staged. [Five matched comparisons](comparisons/heroes.png). Eight cast rigs match all 19 bone transforms over 171 frames each in [pose samples](people/pose-report.json). Static [recorder contact](tools/contact.py) passed 630 rays across 20 patches.

| Slice | First review | Handoff | Renders |
|---|---|---|---|
| Cast and hands | Mali, rig, wrist contact | [people](people/TTD.md) | [sheet](people/preview.png) |
| Ghosts and hauler | Pose, rope, attack silhouette | [spirits](spirits/TTD.md) | [sheet](spirits/preview.png) |
| Districts and buildings | Grocery threshold and surfaces | [places](places/TTD.md) | [sheet](places/preview.png) |
| Equipment and opening | Recorder, latch and cassettes | [tools](tools/TTD.md) | [sheet](tools/preview.png) |
| Market and vegetation | Boat profile, produce and foliage | [market](market/TTD.md) | [sheet](market/preview.png) |

Run `python art/check_models.py --write` from `D:/Project/Monsoon/monsoon` when exports finish. Read [coverage.md](coverage.md). Check `git diff --exit-code HEAD -- assets` for source integrity and `git ls-files --others --exclude-standard assets` for unexpected additions. A green contract check does not certify animation, visuals, budget or device performance.

## Checkpoint 03 | Additional models built in code

51 additional pairs staged. See [staging inventory](stage.md). Each item needs its own source inspection, editable master, export, render and review. Keep procedural behavior, world anchors, triggers and labels in Godot. Never bake player-specific state into a mesh.

- [x] [Staged for review](hardware/TTD.md) `src/main.gd:149-201,322-342` shop radio (0.24 x 0.15 x 0.10 m), hinged floor hatch with pull ring and Aom's storm lantern. Preserve separate cage and warm core.
- [x] [Staged for review](hardware/TTD.md) `src/props.gd:22-42,160-175` windlass gear and cardboard flare cartridge with brass base. One cartridge mesh for both pickups.
- [x] [Entrance](hardware/latch.png) and [sluice](hardware/sluice.png) staged. `src/khlong_tan.gd:493-527,854-895` rolling entrance shutter, jambs and sluice windlass. Preserve top pivot, 18 slats, moving gate and gear mount. The standalone pull is already in tools.
- [x] [Bell staged](hardware/bell.png) `src/ch1_boatman_visual.gd:92-159` bell post with moving bell, clapper, tether and rope fixture. Keep the sweep tube dynamic.
- [x] [Nine staged candidates](chamber/TTD.md), approval pending. `src/chamber.gd:23-145` service room, flooded floor, shelving, tied cloth bundles, cassette stack, dripping candles, pipe and 0.44 m valve wheel. Keep water and interaction marks separate.
- [x] [Nine kit candidates](kit/TTD.md) plus existing booth and shelters. `src/khlong_tan.gd:218-492,909-1188` modular pier rails, jar, lamp, rice sacks, ticket window, scales, shelters, furniture, cabinet, mat and kitchen set. Check for overlap with building masters first.
- [x] [Animal poses](outskirts/preview.png) staged, [field studies](outskirts/grounds.png) staged, [four accessories](outskirts/gear.png) staged. [School inset](outskirts/school_plate.png) and [posters](outskirts/school_poster.png) staged. [Water stations](outskirts/dipper.png) and [yard](outskirts/yard.png) staged. [Basket test](outskirts/sling.png) cleared sampled skin. [Webbing](outskirts/webbing.png) reduces the shoulder gap. `src/outskirts.gd:74-224,467-915` school and field dressing, rice, distant scrub, domestic chicken and dog, procedural villagers. Compare animation anchors before modeling variants.
- [x] Scanned mesh constructors in all nine source files. [Sign lamp](hardware/sign_lamp.png) and [pump pipes](hardware/pump_pipes.png) fill two additional gaps. Review helper-generated scenery per district before integration. Rain, sky, guides, particles, collision volumes, printed ledger text, rope simulation and UI are not static Blender models.

## Checkpoint 04 | Acceptance

Owner kept the Blender-only scope. See [next revisions](NEXT.md). Separate alternatives under review include [Mali](people/shoulders.png) and [Stepsire](spirits/stepsire.png). No baseline changes.

- [x] Reopened 119 main pairs and 37 separate alternatives via Blender -P art/reopen.py. Finite mesh coordinates and transforms passed. Recorder fixture and ledger projection passed against staged files. See [review](REVIEW.md).

- [ ] Review model sheets against the planned Thai retro horror direction. Record outliers by name. Obtain art approval before integration.
- [ ] Before any integration, verify rest pose and animated deformation, object paths and pivots, Thai paper shader assignments, player hand contact and low-detail alternatives. An export is not a drop-in guarantee.
- [ ] Later only, return to audit milestones A-E. Isolate each Godot test in a disposable profile. `tests/walkthrough.gd` can delete the user's save and preferences. Never run it on the normal profile.

T16-T19 completed. See [room tests](tools/TTD.md). Next T20 measures the phone cord before any edit.
T20-T24 measured the cord, rejected cap deletion and found existing recorder intersections with the cloth. T25 checks support. See [tools log](tools/TTD.md).
T25-T27 rejected the floating lift, tested the tilted placement and reviewed landscape framing. Resume T28 with [portrait and contact tasks](NEXT.md).
T28-T30 passed portrait plate projection and 256 simulated pickup poses at 4.6414 mm lift. T31 next checks the plate underside. No runtime changes.
T31-T34. Plate seats without a shim. See [desk trial](tools/alternatives/desk-fit.png) and [measurements](tools/TTD.md). A02 awaits owner review.
