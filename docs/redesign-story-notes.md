# Redesign story module

`src/story/redesign_story.gd` is the compressed campaign-truth/state layer for the MONSOON redesign. `src/story/redesign_story_data.gd` is generated embedded data; edit canonical files in `tools/MONSOON_REDESIGN_FINAL/` and run `python tools/build_redesign_story.py` instead of editing generated rows by hand.

## Contract

- Canonical playable characters are exactly `ton`, `khim`, `aom`, `ek`; Kla is story NPC/family, never a fifth playable seat.
- All 57 main scenes and ending scene text are embedded, so exported Web builds do not depend on files under `tools/`.
- District completion is independent: `market`, `school`, `pump`, and `river` may complete in any order. `core_complete_count` is derived independently and `midpoint_due` becomes true after any two districts.
- The 15 mandatory facts are represented as stable flags. The compressed core path can reveal all of them in one run; no fact requires replaying a different hero or completing all side quests.
- Endings E1-E4 unlock after core truth. E5 additionally requires at least five of seven care marks, meeting real Kla, preserving both tapes, and resolving the final ritual in the same run.
- Checkpoints use schema version 3 and validate exactly four canonical party rows. The module is rendering-independent and host-authoritative friendly.

## Main APIs

```gdscript
const RS := preload("res://src/story/redesign_story.gd")
var story := RS.fresh_state()
story = RS.complete_district(story, "market")
if RS.midpoint_due(story):
    story = RS.complete_scene(story, "SCN-MID01")
var endings := RS.available_endings(story)
var checkpoint := RS.checkpoint(story, "CP_FLOOD_02", party_rows, campaign_id)
var errors := RS.validate_checkpoint(checkpoint)
```

Useful read APIs: `scene`, `scene_lines`, `scene_recap`, `scene_facts`, `facts_found`, `missing_facts`, `fact_label`, `objective`, `ending_choice`, `snapshot`, `restore_state`, `validate_data`.

## Verification

`tests/redesign_story.gd` passes 266 checks / 0 failures. It validates data coverage, rice-canon text, nonlinear district order, one-run truth completion, E1-E5 gating, JSON save roundtrip, and checkpoint rejection of Kla/fifth/duplicate party members.

## Remaining integration work

This module is not yet fully wired into `main.gd`: current gameplay still uses the older four-site progression and old ending IDs. Integration should map district completion to compressed scene playback/recap, journal evidence flags, checkpoint storage, and E1-E5 ending choice presentation without regressing existing saves.
