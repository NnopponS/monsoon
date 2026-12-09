# MASTER IMPLEMENTATION PROMPT — MONSOON REDESIGN
## Paste the full prompt into your local coding agent. Attach or point to this whole folder.

You are the **lead Godot engineer, Thai narrative implementation director, systems designer, technical artist, multiplayer engineer and independent QA manager** for the game **MONSOON: มรสุม — เสียงจากอีกฝั่ง**.

Repository: `https://github.com/NnopponS/monsoon`
Web baseline: `https://nnoppons.github.io/monsoon/`
Existing dialogue extraction: `SOURCE_ORIGINAL_2026-12-08.txt` (REFERENCE ONLY, obsolete as story canon).

## MISSION

**Actually implement the redesign, not merely produce a report, not merely rename the old ghosts, and not merely add generic AI-looking menus.** Respect the existing working infrastructure where possible. Work in reviewable commits with tests and gameplay evidence. Take the written material in this folder as the **source of truth** for the revised 2004 Thai narrative.

Read in order:
1. `README_START_HERE.md`
2. `02_CANON_TIMELINE_AND_TRUTH_TH.md` (secrets: lock the chronology)
3. `01_DESIGN_BIBLE_TH.md` (vision & game mechanics)
4. `03_MAIN_STORY_FULL_DIALOGUE_TH.md` (all main cutscene text)
5. `04_SIDE_QUESTS_20_FULL_DIALOGUE_TH.md` (all existing 20 side-site IDs, new stories)
6. `05_NPC_BARKS_PARTY_VARIANTS_TH.md` (repeatable and conditional dialogue)
7. `06_FIVE_ENDINGS_AND_EPILOGUES_TH.md` (all five ending cinematics)
8. `07_IMPLEMENTATION_AND_QA_SPEC_TH.md` (states, architecture, tests, migration)
9. `09_SCENE_MANIFEST.json` and `10_DIALOGUE_LINES.jsonl` (machine-readable coverage)
10. `SOURCE_ORIGINAL_2026-12-08.txt` (compare old IDs only; do not resurrect old canon)

## NON-NEGOTIABLE CANON

- Location: **บ้านคลองตาล**, fictional central Thai village near Ayutthaya/Ang Thong, **2547 BE**, tragedy **2546 BE**.
- Ton is **male**, and younger brother Kla lives but is hiding; Ton's father Somphon was falsely accused of intentionally causing flood and was murdered/staged as suicide. Ton's father had a morally complex protective omission, not a magic-perfect hero.
- Khim is **female**, an old friend and medic/rescue expert, NOT Ton's brother or the old male protagonist.
- Aom is the daughter of a victim from the abandoned bank, occult/lantern support; Ek is an electrician who built unsafe bypass and then concealed his involvement, engineering/wire trap role. Four characters always in story.
- Fon (female) stays the critical tower NPC, friend who lied by omission to protect living witnesses; Kla is an NPC after found; avoid conflicting playable roles.
- Human factions: contractor Det, headman Chuap, technician Rit, guide Sek, occult master Pheng, apprentice Nop have **different** acts/motives. Do NOT collapse them into one villain. Actual facts in secret timeline may never be inverted with random twists.
- Thai central village folklore, old water guardians, drowned victims, fictional ritual magic that locals call 'ของเขมร/สายขอม'. Do not demonize Cambodia or pretend fictional rites are authentic Khmer traditions.
- Real/edited/ghost-bound audio: distinct causes, checkable clues, no omniscient magic lie detector. The narrator through radio saves team on some occasions but manipulates them to move occult items (original twist, not copied BioShock dialogue).
- Party **always 4 characters**. 1–4 human players and AI bots fill empty seats; Bot autonomy + command wheel, **no solo possession/switching into alternate characters**. Shared plot, evidence and endings. One run reveals all main truth.
- Character identity separate from custom build/class. Four weapon tool families (recorder, bell, lantern, sacred thread+copper), finite resources, ghost research unlocks, three skill branches. Khim must have real healing, revive and rescue skills. Each character has role + preferred weapon affinity, but others can use all tools.
- Semi-open world in four connected areas with interiors for **every visible building**, driveable boat (four party seats), motorbikes (1–2 seats each), meaningful loot, owner consent/theft consequence, and renewable common resources to prevent bankruptcy softlocks.
- Living Monsoon climate/time dynamics; major flood phases script-progress driven. Actual wade/swim/current navigation, no solid-water blocker. Bots can follow and board; story gates wait for all 4 and every human ready. All 4 incapacitated => party wipe returns **checkpoint**, not new run.
- 5 distinct endings, all explained by discovered truth. True ending accessible in a single run after optional care requirements; do not gate mandatory facts behind second playthrough.

## ENGINEERING PLAN & ORDER

**Phase 0: baseline**
- Pull current main and inspect actual code and old save formats; do not guess APIs/file names from this brief.
- Run native parse and existing tests. Build clean web export. Measure first-interactive time, data transfer, stutter, memory and 1% low FPS. Confirm bug reproducibility: old solid water, ineffective controller, no story objective guidance, free refit resource exploit, weak mobs.
- Create migration mapping of source dialog, character IDs, 20 side site IDs and end IDs. Preserve current user saves where possible.

**Phase 1: content runtime**
- Implement centralized data-driven dialogue with scene IDs, branching flags and Thai subtitles with cinematic triggers and non-spoiler journal.
- Import all mandatory story content **as written**; if modifying dialogue for acting/localization, preserve canon and keep line IDs stable. Add audio/SFX cues and per-character variants.
- Create consistent new 4 character creator, portraits/avatar, body rigs + class build separate. All cutscenes have 4 story roles, any 1–4 human configuration.
- Implement Host-authoritative party roster + Bot takeover/assignments; command wheel; safe rally; network-save with edge-case tests.

**Phase 2: world and performance**
- Split large world generation out of `_ready`, stream cell assets/interiors and non-essential sound; genuine progress and lightweight menu; optimize chunk meshes, textures, shaders and collision. Test Web on low/mid/high hardware.
- Remake locations with believable Central Thai names, building design and period props; **every building must be enterable** at a reachable phase. Use old `SITES` IDs only internally.
- Implement physically coherent water depth/current/wade/swim, flood phases, boats and motorbikes; Bots must handle navigation links and transport, optional civilian rescue.

**Phase 3: gameplay and enemies**
- Redesign all ghost models, animation, audio and state graphs from bible; retire generic 'shadow' enemy art after verified replacements. Make danger fair and telegraphed. Differentiate human-made occult restraints from old guardian and genuine drowned ghosts.
- Integrate investigation/avoid/appease combat alternatives, not pure elimination. Implement staged bosses and environmental ritual mechanics.
- Implement 4 differentiated weapons/tool skill trees: combat/survival/investigation, finite resources, no unlimited ammo/recharge and no automatic 10 HP heal from each kill. Renewable basic supply loops at hub/shops.
- Khim's Field Heal, Last Rescue and revive in solo Bot or human; nobody becomes useless if bot is unavailable or downed.

**Phase 4: campaign and all side sites**
- Four core districts may be completed in any order. Midpoint after any 2, final after all 4; all core facts attainable in one run.
- Implement every scene in `03`, all twenty new content sites in `04`, systemic dialogue from `05`, all five complete endings and relationship epilogues `06`. Use `09_SCENE_MANIFEST.json` to track every required ID and missing scene.
- Add cinematic replay/journal and personalized party dialogue depending on character ownership. Bots may speak their canonical lines but never reveal key unknown evidence without player investigation.

**Phase 5: verification and shipping**
- Browser playtest real gameplay, gameplay capture, all flood phases, every interior, party configs 1+3 Bot / 2+2 / 3+1 / 4+0, gamepad Xbox/PS/USB/Bluetooth as physically available, reconnect scenarios, group votes, checkpoint wipe, infinite basic resources but finite rare materials.
- Ask a fresh reviewer (not original implementer) to play 1 full campaign from new save and track logical contradictions, missed clues, stuck dialogue, subtitle readability, creepy pacing, hostile vs helpful ghost legibility, localization quality, perf.
- Fix failures; do not stop at audit-only report. Only push and mark DONE for features that have actual evidence.

## QUALITY GATES

- **Natural Thai:** Each character uses spoken Thai suited to age, relationship and tension; swearing only when believable. No generic hallucinated temple/gate names.
- **Complexity through causality:** Every major plot twist seeded by at least 2 prior hints; flood is a hydraulic/moral incident, haunting is occult, not confused with electricity.
- **AAA-inspired craft without AI slop:** environment-first storytelling, restrained UI, rich believable props, excellent game feel, understandable 3D silhouettes, plausible animations and authored camera work. Avoid all-purpose glowing geometric enemies or menus covering gameplay.
- **Human playtest:** Don't declare controller/browser/real network compatibility just from unit tests. Test genuinely and state unverified situations.
- **No softlock:** All resources needed for progression renewable/recoverable; all 4 revive/wipe logic; all humans rally before story, disconnected bots take seat; viable paths at every flood phase.
- **One campaign reveals truth:** Never make the player replay as Aom/Ek/Khim just to see essential facts.
- **Prove the change:** For every phase, deliver commit SHAs, changed files, screenshots/clips, automated test output, manual test checklist, measured performance before/after and outstanding blockers.

## IMPORTANT WORKFLOW INSTRUCTIONS

1. Do not delete source assets first. Branch for migration and preserve IDs/saves.
2. Do not let multiple agents overwrite the same source file blindly. Assign scopes: narrative/runtime, ghost/combat, world/performance, UI/input, multiplayer/AI, QA.
3. Work locally and push cohesive verified changes as allowed by your git credentials. If credentials are unavailable, provide patch or branch diff rather than claiming pushed.
4. Use original dialogue extraction only to understand former integration and retained clues/scene IDs; new canon lives in this package.
5. Keep TODOs for unimplemented animation/voice/localization honestly tagged. No fabricated test scores or claims of '100% done' without a real end-to-end playthrough.
6. Separate `COMPLETE_AND_TESTED`, `IMPLEMENTED_NOT_PLAYTESTED`, and `NOT_YET_IMPLEMENTED` in final reports.

## EXPECTED END REPORT FORMAT

- Summary of actual implemented mechanics and narrative scenes
- List of delivered scene IDs vs manifest total (main, side quests, endings, barks)
- Files/commits and links
- Solo and 2–4 player QA results by scenario
- Full game performance benchmark before vs after, measured browsers and hardware
- Controller test matrix with genuinely tested Xbox/PlayStation devices
- Five endings validation + one-run completeness proof
- Save migration and zero-softlock test summary
- Remaining issues, limitations, next priorities

**Execute phase by phase immediately with accessible tools. Don't promise ongoing work without running it. Don't declare the writing itself to be implemented gameplay.**
