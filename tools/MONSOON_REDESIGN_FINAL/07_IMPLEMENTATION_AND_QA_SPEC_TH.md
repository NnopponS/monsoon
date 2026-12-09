# MONSOON — GODOT IMPLEMENTATION & QA SPECIFICATION
## Handoff requirements for coding AI, animators, writers, technical artists and playtesters

**Project:** `https://github.com/NnopponS/monsoon` (verify present branch and API before editing). **Status:** Technical production specification; not evidence code has been modified. Original dialogue/source references in appended `SOURCE_ORIGINAL_2026-12-08.txt`. Commit all changes in reviewable phases; do not delete old files before migration/rollback.

---
# 1. Data model and dialogue scene system

## 1.1 Canonical identifiers

Characters: `ton` (male), `khim` (female), `aom` (female), `ek` (male). Critical NPCs: `fon`, `kla`, `somphon`, `rit`, `mali`, `yaem`, `chuap`, `det`, `pheng`, `nop`, `sek`, `kwan`, `chuen`, `manat`, `phanom`. Locale master `th_TH`. Keep source-visible names stable across audio, subtitles, save snapshots, player portraits and voice bank. Character (`ton`) ≠ Class build (`tape` affinity) ≠ player network ID.

Main scene IDs as authored in file 03; side quest IDs in file 04 preserve original stable IDs for migration; endings file 06.

## 1.2 Dialogue asset schema suggestion

```json
{
  "scene_id":"SCN-PM03",
  "trigger":{"all":["PUMP_ENTERED","EVID_P_BYPASS"]},
  "mode":"shared_party_cinematic",
  "requires_party_ready":true,
  "actor_presence":["ton","khim","aom","ek","rit"],
  "lines":[
    {"id":"SCN-PM03-001","speaker":"ton","text_th":"ลุงบอกตำรวจว่าเห็นพ่อผมอยู่หน้าแผง","anim":"confront"},
    {"id":"SCN-PM03-002","speaker":"rit","text_th":"เห็นจริง","anim":"avoid_eye_contact"}
  ],
  "choices":[{"id":"FORGIVE_LATER","text_th":"เล่าให้หมดก่อน","sets":["TRUST_TON_RIT_MORE_OPEN"]}],
  "on_complete":["RIT_STATEMENT_PARTIAL_PROVEN"]
}
```

This is an **illustrative target schema**; create actual Godot `.tres/.res` or JSON import pipeline from parsed markdown and assign full lines. Dynamic line variants by relationship/speaker state should use conditional priorities; avoid overlapping voice lines, keep captions synced; real-player owned characters remain authoritative for player input without making bot-specific decisions for them.

## 1.3 Single playthrough completeness

At least these **mandatory facts** are obtainable by player any character in a single run:
`M_EVAC_NOT_COMPLETE`, `S_HOUSES_EXIST`, `P_ALTERNATE_CONTROL`, `FATHER_ORDER_OPEN`, `R_EDITED_KLA_TAPE`, `FON_PROTECT_WITNESS`, `RIT_PARTIAL_TESTIMONY`, `SEK_MANIPULATED`, `PHENG_BOUND_DEAD`, `NOP_MISTAKE`, `KLA_ALIVE`, `FATHER_MURDER`, `DET_COVERUP`, `CHUAP_DIVERSION`, `FLOOD_REDIVERSION_STOPPED`.

Do not hide any of these behind replay with a second hero, paywall, lethal choice, rare chance, arbitrary combat performance or all-20-side-quests completion.

## 1.4 Nonlinear district dialogue

Use independent per-district core state `MARKET_DONE`, `SCHOOL_DONE`, `PUMP_DONE`, `RIVER_DONE` and `CORE_COMPLETE_COUNT` 0–4. Every district is self-contained and can play first, 2nd, 3rd, 4th. Midpoint triggers *after* any two districts without assuming exactly which two; optional cross-district banter uses `has_evidence` flags. MAIN gate after four complete. Side quests survive any flood phase via a reachable alternate route. Make all mandatory text skippable with a scene recap and playable objective recheck.

# 2. Save/state and checkpoint model

Suggested schema:

```json
{
  "schema_version": 3,
  "campaign_id": "uuid",
  "episode": "ACT_III",
  "world": {"flood_phase": 2, "time_phase": "night", "weather":"storm", "scene_tags":[]},
  "story": {"evidence":[], "completed_scenes":[], "finished_side_quests":[], "dialogue_choices":{}, "relationship_flags":{}, "released_spirits":[], "anchor_states":{}, "ending_available":["E1","E2","E3","E4"]},
  "party": [{"character":"ton","owner":"human-or-bot","hp":100,"downed":false,"inventory":{}},{"character":"khim","owner":"bot","hp":100,"downed":false,"inventory":{}},{"character":"aom","owner":"bot","hp":100,"downed":false,"inventory":{}},{"character":"ek","owner":"bot","hp":100,"downed":false,"inventory":{}}],
  "gameplay": {"checkpoint_id":"CP_FLOOD_02", "vehicles":[], "vendors":{}, "renewable_jobs":{}, "boss_states":{}},
  "player_preferences": "saved-separately"
}
```

**Checkpoint contract:** Atomic host-authoritative save before major gate/boss, after quest result, camp rest, after safely entering new flood phase; store exact coherent world + resources snapshot. On wipe (`all 4 hp downed and no valid revive window`) all-party restores nearest checkpoint, not title/newgame. Keep one safe slot and backup prior checkpoint. Save version migration tests from prior `progress.class` and existing inventory IDs. Never duplicate quest rewards after restore or charge player for materials consumed *after* saved snapshot. Disconnected humans become Bot before checkpoint to avoid ownership deadlocks.

# 3. Four fixed party members, live humans 1–4

## 3.1 Player assignment

- Character selected in creation screen (`ton`, `khim`, `aom`, `ek`) unique across party. If solo, 3 vacant roles become Bot. Co-op lobby shows claims with ready state and portrait; no login required nickname, room code/public lobby according to existing product design.
- Join-in-progress at safe rally or camp: newly connected human takes only chosen vacant Bot seat with persistent story role, inventory and HP. No sudden teleport to dead position, no overwriting host campaign.
- Leave/disconnect: instant safe server authority transfer back to deterministic Bot agent. Rejoin reclaims same role when possible, not new fifth avatar.
- Every canonical cutscene includes four character roles even when 1 player. Avoid lines tagged 'ton.player' that incorrectly disappear if Ton is Bot; all character role lines are scripted, while interactive decisions are addressed to active humans collectively.

## 3.2 AI behavior and command wheel

Bot blackboard: `current_goal`, `focus_target`, `distance_to_leader`, `danger_level`, `party_damage`, `resource_reserve`, `urgent_story_gate`, `stuck_duration`, `water_nav_mode`. Behavior priority: hazard avoid > imminent ally death reasonable rescue > obey explicit temporary command > role duties > path-follow/idle. Bot doesn't spend last essential story item, doesn't trigger cinematic, doesn't solve evidence puzzle by itself. Bots can drag/Revive downed partner if safe; Khim has highest effective healing but everyone carries basic first aid.

Wheel commands: `FOLLOW`, `HOLD`, `AID`, `INVESTIGATE`, `DEFEND_HERE`, `FOCUS_TARGET`, `RETREAT`, `CONSERVE`. Controlled via keyboard/mouse, Xbox/PlayStation gamepads; icons + short tooltip; allow individual or all-bots target; visual acknowledgement if Bot cannot obey, never fake success.

**No switching player to a different character in Solo**: user chose smart AI + command wheel, not the option with character swapping. Hero chosen once for role identity; character changes only by explicit campaign restart or planned free swap outside canon if later requested.

## 3.3 Fight balancing for Bot/human composition

Scale aggressiveness, simultaneous telegraphs, revive window, ammo drops based on human count while keeping 4 story characters and consistent story boss actions. Baseline test group: 1 human + 3 AI, 2+2, 3+1, 4+0. Bots have imperfect but fair skill cooldown and cannot be immortal or generate ammo. Host controls damage and inventory authority; no client-only damage or secret ghost states.

# 4. Rally and shared story gating

Story-gated events: vault entry, boss arena, decisive group vote, cinematic trigger, major vehicle/level transition. A story gate begins only when all **four canonical characters** near story point, every connected human has arrived and confirmed, all remaining bots arrived/path recovered, nobody is downed or in a vehicle transit. The game must tell each human who is not ready and show a path. Do NOT advance if one human drives ahead without group.

Edge cases:
- human AFK: group can choose postpone, ping, or offer consensual rescue rally to a safe waypoint; never force teleport a human during danger
- disconnect: Bot takeover then reevaluate gate
- Bot stuck: attempt local route replanning, navmesh link usage (boat ladders/riverbanks), controlled safe reposition outside camera if consistently stuck, with log entry
- all four in two different vehicles: only trigger upon disembark and proximity, never when moving
- joining during cutscene: spectate until safe takeover or after scene, avoid double-voices
- 4 humans attempt conflicting final vote: clear countdown to voluntarily discuss/repoll; if persistent tie, follow previously shown policy (e.g., host tiebreak); avoid surprise forced outcome

# 5. Vehicles, water, and open buildings

## 5.1 Every building enterable

Original 20 locations + all visible buildings in playable cells require enterable interior; building entry may be barred temporarily for an evidenced reason (key, owner permission, water, obstruction), but must have a valid way to access during campaign or free-roam. Signpost current closures and access options. Avoid loading full interior meshes in `_ready`. Each place has owner/inventory/loot classification, possible memory/ghost or job, and a safe extraction route.

## 5.2 Swim/wade and flood

Separate riverside floor from canal/basin collision meshes; channel depth physically meaningful. Character motion states `ON_LAND`, `WADING`, `SWIMMING_SURFACE`, `DIVING_LIMITED`, `CURRENT_DRIFT`, `CLIMBING_OUT`, `IN_BOAT`; full party bots can traverse each. Carry equipment influences movement modestly; no absurd random drowning. Oxygen/stamina optional with clear cues/escape; water current anchored in directed zones, not all water a solid opaque plane. Navmesh with traversable path segments/links and safe fallback, flood phase cell swaps, and underwater path testing. Co-op sync flood phase via host; same water for all.

## 5.3 Boat

Driveable long-tail boat for team 4 (1 pilot + 3 seats) with start/stop, boarding seat assignment, docking, fuel, collision and recovery; Bot boards when commanded or when rallying. Rescue civilians on separate trip/capacity, never hide extra NPCs in seats. Boats don't despawn permanently: broken/stranded boat offers safe return at dock after reasonable recovery or water-safe path. Camera and joystick mappings do not conflict with combat.

## 5.4 Motorbike

Driveable period-appropriate motorbike 1 driver + up to 1 passenger; separate bike or foot/boat Bot navigation for remaining team. Do not assume all 4 can board 1 bike. Breakable/weather-limited routes must show water depth warnings, automatic dismount/return at dangerous water, fuel and safe restart, camera/steering. Test 1P+AI and 4P with mixed vehicles, especially rally boundaries.

# 6. Living Monsoon: weather / time / flood

- `WEATHER`: dynamic rain/sun/wind/fog loop for ambience and stealth. `TIME_PHASE`: day/dusk/night/dawn, advances on gameplay/rest and events; player shouldn't wait hours merely for a one-time ghost clue
- `FLOOD_PHASE`: 0/1/2/3 tied to story gates + limited local reversible variation. Each cell has dry/wade/swim/nav variants with authored alternative; phased water should not clip through houses/props or strand Bots
- Music/foley acoustic layers used for environmental scares: roof rain, frogs, boat motors, electricity buzz, tape transport, distant villagers. Prioritize ghost tells over soundtrack; caption every nonverbal essential tell
- Weather and interiors use adaptive render budget, real precompute/streaming rather than immediate whole-world synchronous generation

# 7. Skills, tool usage, resource economy

## 7.1 Tactical skill tree architecture

Four weapon families available to all characters; **3 axes each** `COMBAT`, `SURVIVAL`, `INVESTIGATION`, suggested 3 tiers each for 9 unlocks/family initially; 4 signature affinities; ghost knowledge (specific type discovered) unlocks specialized node. Upgrade presentation is a meaningful diagram with actual gameplay description, not 40 tiny text cards.

| Character | Role | Passive / Active | Affinity perk | Non-exclusive fallback |
|---|---|---|---|---|
| Ton | Recorder Investigator | Filter familiarity / Echo Trace | Lower recorder battery use + improved splice scrutiny | Any teammate can compare 2 independent pieces of evidence manually |
| Khim | Medic Rescue | Field triage / Field Heal + Last Rescue | Bell interruptions create safe healing window | Others can use common bandages/revive slower; Bots medics remain if no Khim human |
| Aom | Occult & Witness | folklore recall / Remember Their Names | Lantern exposes occult residue longer | Notes/elder NPC/optional recording teach same ghost resolution |
| Ek | Engineer & Trap | repair economy / Emergency Bypass | Wire wards quicker/last longer | Safe lower-tech alternatives via optional repair materials/switch puzzles |

**Health model:** `HP` injury, `DOWNED`, `SPIRIT_AFFLICTION`, `STAMINA` distinct. Khim heals HP, revives downed, removes bleed with field kit, but cannot instantly clear ritual curse; cure affliction via investigation/ward/safe ritual. No infinite 10 HP kill heal from original. Revival time window and resource cost tune for all player counts and mobility. Role identity present even if character becomes Bot.

**Resource model:** `AA_CELLS`, `BLANK_TAPE`, `LAMP_FUEL`, `BELL_STAMINA`, `THREAD_LENGTH`, `COPPER_LENGTH`, `MEDICAL_KIT`, `ENGINE_FUEL`, food/repair. Break original automatic free refill/zero-cost refit behavior. Portable tool resource pools finite; nonlethal tool abilities may have simple free defensive minor action on cooldown to avoid no-action deadlock. Basic resources renew from fair repeatable jobs and vendors; rare ritual relics/story items never random.

## 7.2 Example role combos

- Ton recorder lures ghost to landmark → Aom lantern reveals which personal belonging is bound → Ek lays safe boundary while helper interacts → Khim bell stuns to stop ally from drowning. Solo three bots execute orders with pauses and readable cues; 4 players coordinate voluntarily
- Alternative solo with other hero chosen: Ton Bot makes auditory callout; human Aom/other hero can operate basic recorder with tutorial, no extra playback content missing
- Teamwide combo not an unskippable 4-action simultaneous minigame if bots struggle; allow sequential actions or contextual ally button to complete automatically after correct knowledge

# 8. All 20 side sites as truly distinct content

Preserve `src/core/areas.gd` original IDs to ease save migration, replace old player-facing titles and objectives using `04_SIDE_QUESTS_20_FULL_DIALOGUE_TH.md`. Each site needs authored start/interaction/puzzle/evidence/resolution/reward, NPC ownership, accessible interior, optional ghost encounter or noncombat, replayable base task if applicable, and localized objective text. Do not reimplement old 4 repeated patterns `collect three`, `sequence three`, `hold 15 seconds`, `purge echoes` under new names. Side quest completion does NOT count as the only way to understand main case. Script review by Thai-speaking playtester.

# 9. Ghost AI and boss replacement

Build data-driven ghost archetypes rather than re-skinning the six generic echoes. Minimum 10 archetypes (`G01`–`G10` in bible) with state graph:

`DORMANT -> SENSE/TELEGRAPH -> APPROACH/STALK -> ATTACK -> RECOVERY -> [RETREAT/REBOUND/RESOLVE]`

AI must have per-type sensing and sound behavior: water wakes, shadow-only, room-bound, owner-bound, light-averse, sound-averse, cannot-pass-boundary, etc. Every attack readable with cues, no cheap simultaneous unseen lethal strikes. Boss `G09` has phases and scripted environmental interaction, `G10` is ritual/environment final threat not bullet-sponge. Investigate/appease/memorial or proper conditional containment available for most major spirits. Model directions: folklore-grounded physical silhouette; new sculpt/rig/anim/sound states; distinct art palette, physically plausible wet cloth/water, realistic skin/gear for Thai 2004, no generic neon black humanoid smears. Retire old geometry after replacement passes QA and memory budget.

# 10. Controller/keybinding support

Must support Xbox One/Series, DualShock 4, DualSense, generic controllers (where Godot/browser exposed), USB/Bluetooth, device hot swap and disconnection, manual Xbox/PS/Generic prompt override. Godot `InputMap` named actions, no scattered joystick raw indices, allow remap keyboard/mouse/gamepad buttons and axes; deadzones, inverted axes, response sensitivity, vibration if supported, trigger threshold, saved separately from game. Web test real physical devices where available and explicitly mark unverified combinations. Menus, inventory, Command Wheel, vehicles, swimming, story vote and dialogue choices all navigable on controller. Consistent button prompt model, playstation glyphs displayed when chosen. No external app required.

# 11. Performance + Web export budgets

Prior read-only audit (from conversation): late 2026 web package extracted roughly **39.5 MB WASM + 17.1 MB PCK** uncompressed, whereas prior PCK approx **2.35 MB**, with substantial new audio/world assets; synchronous world generation in `_ready` and frequent status scanning plausible bottlenecks. These are not proven timed FPS measurements; reproduce benchmark on representative laptop/phone/browser. Targets are design goals, not claims:
- lightweight title/menu < minimal waiting target appropriate to connection, with genuine progress if initial fetch/download takes time
- world cells stream in without multi-minute input stall; record median/p95 CPU frame time/1% lows, memory, network bytes, first-interactive time, shader spikes
- texture/audio compression, lazy load 3D interiors, LOD/occlusion, pool ghosts, throttle HUD status/evidence checks, reused nav meshes, suspend unvisited cells
- voice/sound preload only immediate scene or nearby radio lines; crossfade weather not dozens of simultaneous Ogg decoders
- measure Xbox/PS input latency and pause menu responsiveness; 4H+Bot scenario with loaded village before adding art layers

# 12. Localization and dialogue delivery

- TH is creative source, consistent central Thai. English `en_US` translation after story pass, preserving meaning and character relationships rather than word-for-word swear translation. No fully authored English dub exists in this package; do not claim it does
- Store speaker, text, semantic emotion, animation, audio ID and SFX cues separately. Caption nonverbal ghost tells and controller transitions; user can disable swearing through a *presentation-safe caption option* where possible without rewriting underlying moral stakes
- Use game UI objective short forms, never put 4 long paragraphs in floating popup. Guide via visual compass/paper map/character VO. Have replay journal/backlog for missed lines, contrast, subtitle size and name tags

# 13. Test plan and proof table

| ID | Test | Pass condition |
|---|---|---|
| QA-01 | New Game 1 human Ton + 3 Bots | 4 roles in opening, no missing dialogue, no bot stalls |
| QA-02 | Solo Khim/Aom/Ek | All core facts and 5 ending options still reachable; Ton NPC participates |
| QA-03 | 2/3/4 humans | unique role claims, dialogue, scene votes, loot replication, skill combo |
| QA-04 | Human disconnect during vault rally | Bot takeover, scene waits/continues safely, rejoin at safe point |
| QA-05 | Four simultaneous downs | checkpoint restores; all four can be revived if one survives beforehand |
| QA-06 | Resource exhaustion before boss | nearby renewable supply job and emergency path, no softlock |
| QA-07 | All 4 district permutations | midpoint after any 2, correct canonical fact ordering, no wrong story assumptions |
| QA-08 | 20 side quests | unique mechanics, proper NPC dialogue, all can complete after flood phase 3 |
| QA-09 | Every rendered building | enterable via intended method, interior loading & extraction, meaningful loot/story |
| QA-10 | Boat | 4 seats, bot board, human disembark, stuck recovery, fuel acquisition |
| QA-11 | Motorbike | 1–2 riders, no 4-on-bike exploit, bot companion follows safely, blocked by flood |
| QA-12 | Water | wading/swimming/current/exit, no solid surface walking across canal |
| QA-13 | Controller tests | Xbox, DS4, DualSense, browser mappings, full rebinding and hot swap actually verified |
| QA-14 | Ghost communication | real/edited/bound voices all have independently checkable cues & restrictions |
| QA-15 | E1–E5 | every ending cinematic with 4 roles, one-run unlock, pre-final checkpoint |
| QA-16 | World phase 0–3 | no unreachable mandatory marker, bots and vehicles route each phase |
| QA-17 | Performance | compare cold-load, memory, frame-time before/after on real browser/device |
| QA-18 | Thai human read | natural spoken Thai, no strange prop names, no forced repeated swear lines |
| QA-19 | Story continuity | truth matrix all supported, father's innocence vs earlier omissions coherent |
| QA-20 | Multiplayer security | server-authoritative progression/resources, no duplicated pickups or premature votes |

# 14. Suggested incremental phases and strict completion gates

**P0 — Audit & compatibility:** pull repo, branch/backup, inspect current architecture, snapshot existing save tests and web export, get real load stats. Import new bible/scene DB without touching gameplay. Tests must still pass.

**P1 — Story architecture:** rewrite character select/name/roles, centralize dialogue IDs/conditions, 1–4 party characters with Bot seats, host story flags, save migration, simplified playable opening and transcript journal. Test all four solo hero choices.

**P2 — Movement/world:** redesign villages and interior access in streamed cells, hydrology/water, boat/motorbike and bot navigation. Add progressive FLOOD_PHASE and strong loading telemetry. Re-run browser 1–4.

**P3 — Combat/resources:** model/sound/behavior replacement for ghosts, four tool categories & branch skills, Khim heal+revive, finite resource and renewable safety loops. Boss stages. Keep non-combat ghost options.

**P4 — Full campaign:** implement four districts with independent order, post-2 midpoint, room beneath floodgate, betrayal, truth, final, NPC relationship bands, all 20 side quests and 5 full endings. Add independent evidence/puzzle tests.

**P5 — Voice/localization/polish:** Thai spoken performance review, lipsync/camera, audio/music balance, cinematic/fog/Lod QA, controllers (actual hardware), accessibility, co-op soak tests, performance budgets; publication + rollback plan.

**Stop criteria:** do not mark any phase complete solely because code compiles. Verify gameplay with a fresh player/reviewer and captured evidence. If unable to use actual browsers/controllers, label as UNVERIFIED and don't claim ship readiness. Never invent tested results.

# 15. Source migration / important old-system deltas

- Old playable protagonist **ขิม (male)** changes: new **ต้น male**, new **ขิม female companion**, hero selection 4; need update all original strings `ขิม/กล้า/พ่อของขิม`, pronouns, actor refs, avatar roster, self-voice, cutscene and class save
- Old name **บ้านท่าขีด** becomes **บ้านคลองตาล** with natural district names; translate or alias old UI navigation safely
- Keep meaningful original gameplay systems where useful but **replace**: 4 generic 'return signal' chores, repeated 20 same-grammar side yards, six generic echoes, free ammo/refits, continuous solid water, no bottable party, short 7-second objectives, heavy synchronous world boot
- Original 4 role IDs from class system (`listener`, `keeper`, `warden`, `runner`) may be aliased as **old loadout presets** while new characters use separate IDs; migration must not override the newly selected hero sex/name
- Present old Godot files refer to `src/story/*`, `src/core/main.gd`, `src/core/areas.gd`, `src/world/merchant.gd`, `src/systems/classes.gd`, `src/systems/captions.gd`; verify file paths in current branch rather than blindly relying on old extraction

# 16. Definition of done for written content vs shipped feature

**This package gives** story canon, Thai main scripts, side quest scripts, NPC systemic dialogue, five scripted endings and implementation/test checklist. **It does not give** finished authored 3D assets, authored English voice script, baked cutscenes, procedural navigation map, working co-op backend or in-game code integration. Coding AI should implement only what can be confirmed from source and follow the writing as narrative authority, then report incomplete sections transparently.
