# MONSOON Redesign Canon Index

This index makes the redesign package easier to use during implementation. It does not replace the Thai source documents.

## Core canon

- Game title: **MONSOON: มรสุม — เสียงจากอีกฝั่ง**
- Village: **บ้านคลองตาล**, fictional central Thailand between Ayutthaya and Ang Thong
- Present year: **2547 BE / 2004 CE**
- Flood disaster: **2546 BE / 2003 CE**
- Genre target: first-person Thai horror/action investigation with co-op, jumpscares, and grounded human betrayal
- Party: `ton`, `khim`, `aom`, `ek` — always four canonical characters, with bots filling vacant seats
- Critical NPCs include `fon`, `kla`, `somphon`, `rit`, `mali`, `yaem`, `chuap`, `det`, `pheng`, `nop`, `sek`, `kwan`, `chuen`, `manat`, `phanom`

## Required player-facing replacements

- Aunt Mali evidence/cargo: **relief rice**, specifically three sacks of rice / `ข้าวสารสามกระสอบ`
- Internal compatibility IDs may remain `icehouse` / `ice_receipt` until save migration deliberately retires them
- Old village/protagonist naming must not be reintroduced

## Mandatory one-run truth facts

The main campaign must make these facts obtainable in one run by any hero:

- `M_EVAC_NOT_COMPLETE`
- `S_HOUSES_EXIST`
- `P_ALTERNATE_CONTROL`
- `FATHER_ORDER_OPEN`
- `R_EDITED_KLA_TAPE`
- `FON_PROTECT_WITNESS`
- `RIT_PARTIAL_TESTIMONY`
- `SEK_MANIPULATED`
- `PHENG_BOUND_DEAD`
- `NOP_MISTAKE`
- `KLA_ALIVE`
- `FATHER_MURDER`
- `DET_COVERUP`
- `CHUAP_DIVERSION`
- `FLOOD_REDIVERSION_STOPPED`

## Interaction canon added by user direction

Document/ledger/investigation UI is part of the story, not a passive spoiler panel:

- the player inspects and zooms records;
- the player marks/pins/compares suspicious entries;
- the player chooses and confirms a deduction;
- incorrect deductions can fail or give partial feedback without simply revealing the answer;
- the right-hand panel must be a workspace for player action, not a place where the game tells the player what to click or what the answer is.

## Document use guide

- Use `00_SUMMARY_FOR_OWNER_TH.md` for orientation.
- Use `02_CANON_TIMELINE_AND_TRUTH_TH.md` before changing plot logic.
- Use `03_MAIN_STORY_FULL_DIALOGUE_TH.md` for campaign scenes.
- Use `04_SIDE_QUESTS_20_FULL_DIALOGUE_TH.md` for side-site fiction.
- Use `05_NPC_BARKS_PARTY_VARIANTS_TH.md` for repeatable barks and co-op/party variants.
- Use `06_FIVE_ENDINGS_AND_EPILOGUES_TH.md` for ending logic.
- Use `07_IMPLEMENTATION_AND_QA_SPEC_TH.md` for state, checkpoint, party, rally, performance, and QA requirements.
- Use `09`-`11` for machine-readable scene/dialogue coverage.

## Implementation interpretation

The full package contains 214 identified scene sections and 851 structured spoken lines. The first implementation pass should therefore be a **compressed but complete campaign spine**, not a false claim that every line/scene is already shipped. The spine must still include the full causal truth, four canonical characters, Kla/Fon truth, five endings, correct rice evidence, and player-driven investigation.

After the spine is playable, expand toward full coverage rather than rewriting canon.
