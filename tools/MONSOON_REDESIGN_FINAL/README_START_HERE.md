# MONSOON — มรสุม: เสียงจากอีกฝั่ง
## Complete narrative redesign / handoff package (TH-first)

**Status:** Complete proposed writing package + implementation specifications. This is a **creative redesign**, not a claim that Godot code/assets/AI/vehicle systems have already been implemented or tested.
**Source baseline:** User-supplied 2026-12-08 extraction of existing MONSOON dialogue/story from Godot sources. The old script is retained inside this ZIP for comparison only, NOT as production canon.
**Decisions captured:** Iterative design decisions in the chat through the final Living Village / semi-open-world / party-based RPG decisions.

## File map

- `00_SUMMARY_FOR_OWNER_TH.md` — A concise Thai design/plot summary for the owner.
- `00_COMPLETE_SCRIPT_COMBINED_TH.md` — The **single complete Thai script**, concatenating all playable main scenes, all 20 side sites, systemic NPC speech, and all 5 endings.
- `01_DESIGN_BIBLE_TH.md` — Single source of truth: creative vision, full mechanics, lore, cast, level design, resource, party, AI, vehicles, performance, accessibility.
- `02_CANON_TIMELINE_AND_TRUTH_TH.md` — Secret canonical truth, 2546–2547 chronology, conspirators, radio deception, supernatural rules, evidence matrix, plot consistency guardrails. **MAJOR SPOILERS**.
- `03_MAIN_STORY_FULL_DIALOGUE_TH.md` — Main cutscenes, playable conversations, interactive key scenes, radio transmissions, flashbacks, four main district investigation arcs and final showdown.
- `04_SIDE_QUESTS_20_FULL_DIALOGUE_TH.md` — All 20 original side-site IDs, redesigned grounded locations, distinct quest mechanics, beginning/mid/end dialogue, spooky events and rewards.
- `05_NPC_BARKS_PARTY_VARIANTS_TH.md` — Repeatable NPC conversations, party banter, relationship variants, radio/ghost variations, difficulty/failure, gameplay subtitles and supporting voices.
- `06_FIVE_ENDINGS_AND_EPILOGUES_TH.md` — All 5 endings fully scripted, shared resolution, relationship epilogues, ghost outcome variants, solo/co-op ending rules.
- `07_IMPLEMENTATION_AND_QA_SPEC_TH.md` — Concrete Godot integration, exact state/flag definitions, quest IDs, checkpoint/AI/rally/networking/vehicles/loading tests and migration notes.
- `08_HANDOFF_PROMPT_FOR_CODING_AGENT.md` — Paste into your coding agent (Tony/Codex/Claude/etc.) alongside this whole folder.
- `09_SCENE_MANIFEST.json` — Machine-readable scene coverage, scene IDs, quest IDs, old-area IDs, files, and validation targets.
- `10_DIALOGUE_LINES.jsonl` — Spoken dialogue extracted into one JSON record per speaker line, including a unique line ID and source location.
- `11_DIALOGUE_LINES_TH.csv` — Thai subtitle/voice line spreadsheet-ready interchange for Godot localization pipelines.
- `tools/build_manifest.py` — Regenerates the manifest, JSONL, CSV and combined script after edits.
- `12_VALIDATION_REPORT.md` — Source/coverage validation results and explicit implementation limitations.
- `13_SHA256SUMS.txt` — Checksums of all included handoff source files.
- `SOURCE_ORIGINAL_2026-12-08.txt` — Full original bilingual source extraction (reference ONLY, not new canon).

## Canonical principles

- **Setting:** Fictional **บ้านคลองตาล**, central Thailand between Ayutthaya and Ang Thong, **2547 BE (2004 CE)**; flood disaster happened **2546 BE (2003 CE)**.
- **Party:** Always Ton (male), Khim (female medic), Aom (female victim's daughter), Ek (male electrician). 1–4 humans, bots fill all vacant character slots. NPCs and player-controlled incarnations share dialogue/plot/relationships. **Never require replay with another character to learn main truth.**
- **Fon** is separate critical NPC; **Kla** (Ton's younger brother) is alive but hidden. Father's innocence of the intentional flood diversion does NOT mean he was wholly uninvolved in other concealments.
- **Themes:** Human betrayal, flood inequality, communal silence, Thai central folklore, locally-described “ของเขมร/สายขอม” as characters' interpretation rather than any stereotype of Cambodian people, analogue false recordings, ghost mimicry and the original 'trustworthy guide is manipulating you' inversion.
- **Causal boundary:** Electrical bypass controls water infrastructure; rituals bind the dead/trigger hauntings. Tape machinery helps inspect recordings; it never provides automatic truth.
- **Core gameplay:** Survival + action + investigation; four distinct tool families with finite resources and three skill branches, smart bots + command wheel, checkpoint team-wipe only when all four incapacitated, renewable base resources, accessible buildings, driveable boat and motorbikes, story gate party rally, Living Monsoon world phase changes.
- **All dialogue is written primarily in colloquial Thai** with differentiated voices. Moderate swearing occurs where motivated by character/history. In-game subtitle strings/localization should be driven by structured scene IDs, never cut/pasted randomly into code.

## Scope note for agent

This is a *written production script* covering the main arc, 20 redesigned side quests, systemic NPC lines, multiplayer variations, and five endings. The agent must still implement **gameplay**, **3D animation**, **voiceover**, **English localization**, **accessibility**, **QA**, and **conditional dialogue authoring/export**. Narrative flow and line IDs are authored; literal Godot resources are not yet generated.

## Suggested order

Read `00_SUMMARY_FOR_OWNER_TH.md` first for orientation, `02_CANON_TIMELINE_AND_TRUTH_TH.md` for secret chronology, `01_DESIGN_BIBLE_TH.md` for rules, then `03`–`06` for actual text, and `07`–`11` for integration. For a one-file script, open `00_COMPLETE_SCRIPT_COMBINED_TH.md`. Do not revert characters or plot to the source baseline. Do not revert characters or plot to the source baseline.
