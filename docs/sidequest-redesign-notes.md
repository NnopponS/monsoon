# Side quest redesign notes

## Purpose

`src/story/redesign_sidequests.gd` is the machine-readable foundation for the twenty redesigned side quests in `tools/MONSOON_REDESIGN_FINAL/04_SIDE_QUESTS_20_FULL_DIALOGUE_TH.md`. It stores quest metadata, mechanic differentiators, outcome contracts, rewards, and source references. It does not embed the Thai dialogue script. It does not replace the live side-yard runtime in `src/core/areas.gd`.

The data module is the integration contract for later batches. Gameplay code should read this module instead of copying quest facts into scene code.

## Data shape

The module exposes four registries.

- `ZONE_DEFINITIONS` maps the four redesign zones to source zone letters, main districts, and the existing `wing` values in `src/core/areas.gd`.
- `MECHANIC_DEFINITIONS` stores one quest-specific mechanic record per quest. Each record names the player verbs, sensory channel, object focus, pressure, failure behavior, noncombat resolution, rejected repeated loop, and a compact Thai twist.
- `SIDE_QUESTS` stores twenty ordered quest records. Each record keeps the legacy site ID, redesign scene ID, zone, replaced legacy pattern, Thai title, narrative role, mechanic key, primary NPCs, evidence outcomes, care outcomes, relationship effects, world rewards, renewable loop, and source reference.
- `GLOBAL_RULES` stores the cross-quest rules. Side quests never gate the main truth. Renewable resources stay separate from completion. Players do not confiscate important NPC property. Remote party dialogue uses rendezvous or radio cues.

Outcome fields have precise meanings.

- `required_for_completion` is local to the side quest. It does not make the quest mandatory for the main case.
- `supports_facts` names optional support for canon facts in `src/story/redesign_story.gd`. Empty means the outcome is local evidence or safety proof.
- `epilogue_tag` is the stable tag later ending and ambience code can read.
- `world_rewards` names resource or unlock effects. `renewable_loop` names the repeatable job when the authority grants one.

## Differentiation contract

The old labels `sequence`, `collect`, `defend`, and `purge` appear only in `legacy_pattern_replaced`. They are migration metadata, not valid redesigned mechanic keys.

Validation requires these properties.

- All twenty legacy IDs exist exactly once in the authored order.
- Every redesigned mechanic key is unique and quest-specific.
- Every mechanic has at least three concrete player verbs.
- No two mechanics share the same verb set.
- Pairwise verb overlap stays at two or fewer shared verbs.
- Mechanics span at least twelve sensory channels.
- Every core resolution is noncombat, even when human pursuers or hazards exist.
- Every quest has at least one evidence outcome and one care outcome.
- Every care outcome exposes an epilogue tag.

This does not prove that a future implementation is fun. It prevents the known failure mode where twenty new names hide the same four yard loops.

## Coverage table

| Zone | Legacy ID | Redesign ID | Mechanic key |
|---|---|---|---|
| market | `icehouse` | `SQ-icehouse` | `cold_chain_name_reading` |
| market | `looms` | `SQ-looms` | `weave_thread_ownership` |
| market | `kiln` | `SQ-kiln` | `acoustic_kiln_vent` |
| market | `weighhouse` | `SQ-weighhouse` | `scale_calibration_restitution` |
| market | `shadow` | `SQ-shadow` | `stage_light_false_names` |
| school_temple | `rainlab` | `SQ-rainlab` | `rainfall_gate_timeline` |
| school_temple | `observatory` | `SQ-observatory` | `mirror_reveal_child_witness` |
| school_temple | `botany` | `SQ-botany` | `plant_care_false_ward` |
| school_temple | `typeset` | `SQ-typeset` | `stencil_overlay_erasure` |
| school_temple | `masks` | `SQ-masks` | `mask_provenance_voice` |
| pump | `sluice` | `SQ-sluice` | `downstream_safe_gate_test` |
| pump | `pots` | `SQ-pots` | `trap_current_locket` |
| pump | `paddy` | `SQ-paddy` | `moisture_seedbank_note` |
| pump | `mill` | `SQ-mill` | `machine_noise_witness_rescue` |
| pump | `boatyard` | `SQ-boatyard` | `boat_hull_passenger_check` |
| river_tower | `kites` | `SQ-kites` | `kite_tension_repeater_trace` |
| river_tower | `battery` | `SQ-battery` | `power_load_transmitter_audit` |
| river_tower | `gong` | `SQ-gong` | `bell_timing_live_rescue` |
| river_tower | `relay` | `SQ-relay` | `cable_route_callsign_trace` |
| river_tower | `antenna` | `SQ-antenna` | `radio_source_triangulation` |

## Source references

Each quest stores `heading_line`, `play_line`, and `resolution_line` in the Thai authority file. It also stores the first dialogue line ID, last dialogue line ID, and dialogue count from `10_DIALOGUE_LINES.jsonl`. `tests/redesign_sidequests.gd` reads the real authority file, scene manifest, and dialogue index. The test fails if these references drift.

## Integration notes

1. Keep the twenty legacy IDs in `src/core/areas.gd` for save migration. Replace player-facing titles and mechanics through the redesign records.
2. Treat this module as the side-quest source of truth. `src/story/redesign_story.gd` still has a smaller compatibility table, so the parent integration should either consume this module there or keep that table generated from it.
3. Use `legacy_wing_for_legacy_id` when connecting redesign zones to the existing side-yard `wing` values.
4. Load spoken lines by scene ID and line range from `10_DIALOGUE_LINES.jsonl` or a generated runtime dialogue table. Do not copy the lines into quest logic.
5. Treat `supports_facts` as optional corroboration. Do not add side quests to mandatory scene requirements.
6. Connect care epilogue tags to ending epilogues and village ambience after the main ending system accepts side-content inputs.
7. Connect `world_rewards` and `renewable_loop` to the resource system with caps and timers. Do not create infinite rare medicine, fuel, proof, or ritual materials.
8. Implement the quests in zone batches after the integration layer exists. The batch order can follow the table order because each zone already has five independent quests.
9. Preserve the safety rules in the authority. Dangerous electrical, machinery, and hydrology work stays abstracted. Rescue living people before ghost resolution.

## Verification

Run this command from the project root.

```sh
build/tools/Godot_v4.7.2-stable_win64_console.exe --headless --path . --fixed-fps 60 --script res://tests/redesign_sidequests.gd
```

The test prints one line per check and ends with `REDESIGN SIDEQUEST CHECKS done`. A zero exit code means all checks passed.
