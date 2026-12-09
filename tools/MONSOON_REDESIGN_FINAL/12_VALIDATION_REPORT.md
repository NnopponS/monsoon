# MONSOON Narrative Package — Validation Report

Validation scope: authored file consistency and machine-readable export. **Not** an in-game implementation/playtest, native Godot parse, gamepad hardware test or actual browser benchmark.

## Verified package checks

- New story year 2547 BE; earlier flood year 2546 BE
- Four fixed story characters: Ton (male), Khim (female medic), Aom, Ek
- Four main district storyline systems, midpoint after any 2 and one-run complete mystery
- 20 of 20 legacy site IDs matched to fully authored new quest scripts
- All five ending identifiers (`END-E1` ... `END-E5`) present
- `10_DIALOGUE_LINES.jsonl` source file/line references checked against actual Markdown files
- Same human/bot story roles across solo 1P to co-op 4P
- Radio LIVE / EDITED / BOUND rules tied to verifiable tells
- Controller, vehicle, swimming, resource economy, checkpoint, performance and QA specifications included for later implementation
- All dialogue is written Thai-first; English localization/voice acting remain **future implementation work**

## Counts

Main story / playable scenes: **57**
Side-quest scene sections: **20** (20 original IDs; each with opening/intermediate/outcome dialogue)
Systemic/NPC/party/radio scene sections: **107**
Ending / epilogue scene sections: **30** (five main ending paths)
Total uniquely identified scene sections: **214**
Structured Thai spoken dialogue lines extracted: **851**

Note: 851 counts actor-prefixed spoken lines extracted from the Markdown scripts. Stage directions, environment text, objective texts, unvoiced line variants and scene metadata are additionally in the Markdown. A production V/O script review may split some long lines and assign more granular emotion/camera notes.

## Outstanding implementation and editing work

- No Godot code changes have been made to the repo in this deliverable.
- Build the interactive quests, ghost AI, world streaming/interiors, 3D models, party/co-op/vehicles, cutscenes, tool skills and actual gamepad support.
- Translate/localize English script separately if required; bilingual original script was reference, not ported wholesale because the plot and characters changed.
- Review the fully written Thai script with voice actors and actual Central Thai speakers for pacing, pronunciation, cultural nuance and appropriate level of coarse language.
- Benchmark actual browser load and playtest multiplayer to verify design assumptions.
