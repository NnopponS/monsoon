# Redesign story canon module notes

`src/story/redesign_story.gd` is a self-contained, pure-data Thai-first canon module for the compressed campaign spine. It intentionally does not depend on gameplay scenes, UI nodes, central campaign state, or legacy story scripts. All exported records are plain dictionaries/arrays suitable for save-data inspection and future host integration.

## Coverage

- 50 compressed scene records covering the package/opening tape, party assembly, market rice proof, pump/father proof, river/tower tape splice, hidden vault, betrayal/Kla truth, final water-gate crisis, and pre-ending choice.
- 30 evidence records and the 15 mandatory causal facts.
- Four unordered core districts (`market`, `school_temple`, `pump`, `river_tower`) with internal scene order and district completion flags.
- Story gates, pre-ending checkpoint requirements, five endings (`E1`-`E5`), seven spirit-care marks, and compatibility metadata for legacy side-site IDs.
- Legacy migration helpers for old loadout IDs, market receipt aliases, and old side-site completions.

The module is compressed-complete rather than a copy of the full 214-section/851-line screenplay. Folded source scenes are named in `compressed_from` metadata where applicable.

## Public API surface

Canonical/reference data:

- `schema_version()`, `canon_summary()`
- `party_characters()`, `mandatory_facts()`, `care_mark_ids()`
- `fact_definitions()`, `fact_definition(fact_id)`
- `evidence_definitions()`, `evidence_definition(evidence_id)`
- `district_metadata()`, `legacy_side_site_compatibility()`
- `scene_records()`, `scene_record(scene_id)`, `scene_ids()`, `compressed_scene_order()`, `scenes_in_compressed_order()`
- `story_gates()`, `checkpoint_requirements()`
- `ending_definitions()`, `ending_definition(ending_id)`

State/progression helpers:

- `new_campaign_state()`, `restore_campaign_state(raw)`
- `missing_scene_requirements(state, scene_id)`, `can_play_scene(state, scene_id)`
- `apply_scene_completion(state, scene_id)`
- `grant_care_mark(state, care_mark)`
- `available_endings(state)`, `ending_requirement_status(state, ending_id)`, `choose_ending(state, ending_id)`

Migration/validation helpers:

- `migrate_legacy_identity(raw_id)`
- `migrate_legacy_evidence_id(raw_id)`, `migrate_legacy_evidence_ids(raw_ids)`
- `migrate_legacy_side_site_id(raw_id)`, `migrate_legacy_progress(raw_progress)`
- `validate_schema()`, `validate_campaign_graph()`

## Integration notes

- Treat all returned dictionaries/arrays as read-only snapshots and duplicate them before merging into host state.
- Use `compressed_scene_order()` only as a deterministic validation/order authoring aid. In gameplay, the four core districts are unordered after `SCN-P06`; any two districts can trigger the midpoint branch and all four open the main gate.
- Do not count bots as human players. `GATE_VAULT_ENTRY` requires all four canonical character seats (`ton`, `khim`, `aom`, `ek`) but explicitly keeps `bots_count_as_human_confirmation` false.
- The exact rice wording is `ข้าวสารสามกระสอบ`. IDs such as `ice_receipt` and `icehouse` are retained only in legacy migration metadata and must never be shown as player-facing cargo.
- Endings `E1`-`E4` become available after the shared base truth/final-state requirements. `E5` additionally requires at least five of seven care marks. The pre-ending checkpoint contract supports returning to the same run; no NG+ dependency is represented.
- This file does not integrate with `src/core/main.gd`, HUD, save files, or scene flow. Integration should be done by the host owner after merging worker outputs.
- The repository also contains a pre-existing generated `src/story/redesign_story_data.gd`; this replacement intentionally leaves it untouched and keeps the owned implementation self-contained. If the integrator prefers the generated 57-scene rows as the scene-text source, they can reconcile that data behind the same public contract without changing gameplay call sites.

## Validation

Native headless validation is in `tests/redesign_story.gd` and is run with:

```powershell
build/tools/Godot_v4.7.2-stable_win64_console.exe --headless --path . --fixed-fps 60 --script res://tests/redesign_story.gd
```

The current validation covers schema purity, Thai-first text, exact mandatory fact IDs, reachable one-run truth, no hero-only/side-quest-gated core facts, canonical character presence, rice-vs-legacy-ice separation, nonlinear district metadata, ending distinctness/availability, checkpoint requirements, and legacy migration.
