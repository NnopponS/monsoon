# Implementation Notes

Combined project reference. Sections preserve the former document content; original split files were consolidated to reduce documentation drift.

---

## Former `redesign-story-notes.md`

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

---

## Former `graphics-settings-notes.md`

# Graphics settings module notes

`src/systems/graphics_settings.gd` is now wired into `main.gd`, `hud.gd`, `weather.gd`, `world.gd`, and `district_detail.gd`. The game loads it before boot construction, reapplies it after weather/world installation, exposes preset cycling on title/pause, persists to `user://monsoon_display.cfg`, and samples adaptive frame time during play.

## Shape

Use it through a preload rather than an autoload:

```gdscript
const GRAPHICS_SETTINGS = preload("res://src/systems/graphics_settings.gd")
var graphics = GRAPHICS_SETTINGS.new()  # platform-dependent default
```

Presets are plain serializable dictionaries: `low`, `balanced`, `high`, and `adaptive` (`LOW`, `BALANCED`, `HIGH`, and `ADAPTIVE` aliases are also exposed). `resolution_scale` is the configured baseline; `render_scale` is the effective scale currently applied. Only the adaptive preset changes `render_scale` after initialization.

Platform defaults are deliberately conservative because no GPU benchmark is available at startup: web/mobile start at `low`; desktop starts at `balanced`.

## Applying

```gdscript
graphics.apply_to(
    get_tree().root,
    world_environment_node,   # optional; may be a WorldEnvironment-like object
    sun_light,                # optional; may be a DirectionalLight-like object
    {
        "camera": camera,                  # optional far-plane hook
        "weather": weather_node,           # optional generic quality target
        "detail_nodes": detail_geometry,   # optional Array or single object
        "materials": materials,            # optional Array or single material
        "quality_targets": quality_nodes,  # optional generic callbacks/properties
    }
)
```

All target arguments are optional. Missing, freed, or wrong-shaped values are skipped and reported instead of treated as errors. The application layer uses property/method reflection so callers do not need project-specific types.

Generic targets may implement any of these one-argument methods:

- `apply_graphics_settings(settings: Dictionary)`
- `set_detail_density(value: float)`
- `set_weather_detail(value: float)`
- `set_view_distance(value: float)`
- `set_render_scale(value: float)`

If a method is absent, same-named properties are used when they already exist. Detail geometry also receives `visibility_range_end`; a camera receives `far`; materials receive BaseMaterial3D-compatible `texture_filter` integer values.

The WorldEnvironment path deliberately stays within Compatibility-safe environment state: it toggles glow and sets an idempotent glow intensity from detail/weather richness. It does not touch renderer-exclusive environment features. The viewport path uses bilinear 3D scaling and 3D MSAA only. Vsync is feature-gated; `mailbox` is represented as enabled on this compatibility-focused path.

## Persistence and migration

Pure helpers:

- `GRAPHICS_SETTINGS.build_snapshot(settings) -> Dictionary`
- `GRAPHICS_SETTINGS.restore_snapshot(snapshot, platform_hint := "") -> Dictionary`
- `GRAPHICS_SETTINGS.flatten_for_config(settings) -> Dictionary`
- `graphics.snapshot() -> Dictionary`
- `graphics.restore_from_snapshot(snapshot)`

File helpers are also available through `save_to_file`/`load_from_file` and the static `save_settings_to_file`/`load_settings_from_file`. The default path is `user://graphics_settings.cfg`; callers can provide another path.

The old boolean config migrates as follows:

- `enhanced: true` -> `balanced`
- `enhanced: false` -> `low`

This intentionally does not map the old boolean to `high`: the legacy toggle only controlled supplemental detail, while `high` now also enables costlier shadows, resolution, filtering, and MSAA state.

## Adaptive feedback

The runtime does not sample frames by itself. The integration layer owns timing and feeds measured milliseconds:

```gdscript
var feedback: Dictionary = graphics.adaptive_feedback(frame_time_ms, delta)
if feedback.get("changed", false):
    graphics.apply_to(get_tree().root, world_environment_node, sun_light)
```

The returned dictionary is plain data containing `active`, `accepted`, `action`, `direction`, `reason`, measured/smoothed frame times, previous/current scales, and sample count. Scale movement is clamped by `adaptive_min_scale`/`adaptive_max_scale`; `adaptive_smoothing` controls response lag with hysteresis around the target frame budget.

## Verification

Run:

```bash
build/tools/Godot_v4.7.2-stable_win64_console.exe --headless --path . --fixed-fps 60 --script res://tests/graphics_settings.gd
```

The current test covers preset schema and purity, platform defaults, clamping, legacy migration, snapshot round-trips, compatibility API exclusions, adaptive decisions, and tolerant runtime application.

## Runtime integration verification

`tests/graphics_integration.gd` verifies the running game owns the service, viewport scale follows preset cycling, title remains on title after cycling, pause exposes the control and scale, adaptive selection applies, and weather receives the practical-light budget. Latest local result: 11 checks, 0 failures.

---

## Former `party-bots-notes.md`

# Party bots module notes

`src/systems/party_bots.gd` is now partially wired into `main.gd`: solo expeditions spawn three visible canonical bot avatars, bots follow the player, enemies can target/down them, bots can distract and deal low damage, and support events can heal the player. Co-op seat ownership/reclaim, full party HUD, and multi-human down/revive rules remain incomplete.

## Shape

Use it through a preload rather than an autoload:

```gdscript
const PARTY_BOTS = preload("res://src/systems/party_bots.gd")

var roster: Array[Dictionary] = PARTY_BOTS.derive_roster({
    "host": {"character": "ton", "tool": "recorder"},
    "p1": "khim",
})
var party = PARTY_BOTS.new()
party.configure(roster)
# Or in one step:
party = PARTY_BOTS.make_runtime({"host": "ton", "p1": "khim"})
```

The canonical character set is exactly `ton`, `khim`, `aom`, and `ek`. Preferred tools are `recorder`, `lantern`, `thread`, and `bell` in that same character order. Tool overrides accept any valid `gear.gd` tool for any character; preferred tools only receive the small affinity factor used by autonomous bot assistance. `character_for_preferred_tool` is available when adapting older tool/role picker data.

`derive_roster` always keeps `host` human, accepts claims for `host`/`p1`/`p2`/`p3`, resolves duplicate or unknown claims deterministically, and fills every vacant network seat with a bot. Thus solo produces one human plus three bots, while one to four human seats produce three to zero bots. There is no fifth playable character and no Kla party slot.

## Human-only rules

Pure helpers operate on roster or snapshot rows without mutating them:

- `team_failed(rows)` ignores bots entirely and is true only when at least one human exists and every human is downed/dead.
- `count_human_votes`, `votes_required`, and `vote_passes` count human seats/characters only.
- `count_gate_presence`, `gate_count`, and `gate_open` count human seats/characters only.

Bots are filler helpers. They may be downed and recover, but they are never a human life, vote, gate participant, or wipe condition.

## Runtime tick

The script itself is the `RefCounted` runtime. It is deterministic and rendering-independent: no wall clock, random numbers, scene nodes, physics, or rendering state are used.

```gdscript
var events: Array = party.tick(1.0 / 30.0, {
    "humans": [
        {"character": "ton", "position": [0, 0, 0], "hp": 72.0},
        {"character": "khim", "position": [1, 0, 0], "hp": 0.0, "downed": true},
    ],
    "enemies": [
        {"id": "echo-1", "position": [4, 0, 0], "hp": 30.0},
    ],
    "investigations": [
        {"id": "cache-0", "position": [5, 0, 2], "radius": 2.2},
    ],
})
```

Positions may be `Vector3`, `[x, y, z]`, or `{x, y, z}`. Human rows may also be keyed by character/seat in a dictionary. Humans remain host-authoritative; the runtime keeps a deterministic mirror so bot behavior and standalone tests can proceed. Apply emitted `support`/`revive` events in game code, then feed the resulting authoritative vitals back on later ticks.

Event types are plain serializable dictionaries:

- `state` for behavior transitions
- `damage` for low periodic anti-echo damage
- `distract` for a target/distraction window enemy AI may consume
- `support` for low periodic healing from the nearest available bot rather than swarm healing
- `revive` for downed-human recovery progress (`completed` marks the final pulse)
- `investigate` for investigation progress
- `recovered` when a bot finishes self-recovery

Behavior constants are uppercase string IDs: `STATE_FOLLOW`, `STATE_HOLD`, `STATE_AID`, `STATE_INVESTIGATE`, `STATE_DEFEND`, `STATE_DOWNED`, and `STATE_RECOVERED`. The command wheel order is exactly `COMMAND_WHEEL_ORDER == [COMMAND_FOLLOW, COMMAND_HOLD, COMMAND_AID, COMMAND_INVESTIGATE]` with short aliases `FOLLOW`/`HOLD`/`AID`/`INVESTIGATE`; `DEFEND`, `DOWNED`, and `RECOVERED` are autonomous states rather than wheel commands.

Use `set_command(character, command, data)`, `command_all(command, data)`, `update_human`, `set_member_tool`/`set_bot_tool`, and `apply_damage` as integration mutation points. Commands apply only to bot-owned characters. `active_bot_ids()` is the intended enemy/distraction target candidate list; downed bots are omitted until recovery.

## Snapshot and network persistence

```gdscript
var snapshot: Dictionary = party.snapshot() # same shape as save_snapshot/network_snapshot
var json := JSON.stringify(snapshot)

var restored = PARTY_BOTS.new()
if restored.restore_snapshot(JSON.parse_string(json)):
    pass
```

`snapshot()` contains only JSON-safe primitives. `sanitize_snapshot` validates the versioned `monsoon_party_bots` kind, exact canonical membership, unique seats, owner flags, finite numbers, and bounded clocks/positions. `make_from_snapshot` is a convenience constructor. Invalid, fifth-member, wrong-kind, or malformed snapshots are rejected without destroying the receiving runtime.

## Verification

Run:

```bash
build/tools/Godot_v4.7.2-stable_win64_console.exe --headless --path . --fixed-fps 60 --script res://tests/party_bots.gd
```

The black-box headless test covers canonical IDs and affinities, solo and one-to-four-human rosters, duplicate/invalid/Kla claim rejection, human-only wipe/vote/gate accounting, deterministic low damage/distraction/support/revival/investigation, bot downed/recovered behavior, human failure, and exact JSON snapshot round-trips.

## Runtime integration verification

`tests/party_integration.gd` verifies a solo expedition creates the runtime, three visible bot avatars exist, the roster is not failed while the human is healthy, and solo human death still fails even though bots exist. Latest local result: 10 checks, 0 failures.

---

## Former `cinematic-actors-notes.md`

# Cinematic actors module

`src/story/cinematic_actors.gd` is an additive cast/performance layer for the existing camera-led cutscenes. A host integration adds the node under its film rig, spawns or borrows the canonical party plus scene-appropriate NPC/merchant/echo performers, evaluates them at the shared film clock, and restores them through the same skip/completion handback. Full canonical scene-by-scene choreography remains future work.

## Lifecycle

```gdscript
const CINEMATIC_ACTORS := preload("res://src/story/cinematic_actors.gd")

var cast := CINEMATIC_ACTORS.new()
film_rig.add_child(cast)

var ok := cast.begin(scene_data, {
    "party": {"khim": existing_coop_avatar},      # optional
    "npc_manager": village_people,                # optional
    "merchant": merchant,                         # optional
    "reduced_motion": accessibility_reduced_motion
})

# On both host and co-op guests, use the same scene data and film clock.
cast.evaluate("scene_id_from_schema", film.elapsed)

# Completion and user skip share the same restore path.
cast.finish(false) # or cast.skip()
```

The module has no independent clock and no random input. For a fixed scene dictionary, fixed actor providers, fixed `reduced_motion` value, and the same `scene_id + elapsed`, evaluation writes the same root transforms and skeletal poses on every peer. Elapsed time is clamped to the scene duration. `active_shot` and `active_lines` are refreshed as deterministic metadata during evaluation.

The ID passed to `evaluate()` must be the exact `scene_id` stored in the scene dictionary. For example, a row with `"scene_id":"film_market"` must be evaluated as `cast.evaluate("film_market", elapsed)`, not merely `"market"`; otherwise the call is intentionally rejected as a stale or mismatched co-op packet.

## Schema, version 1

`CinematicActors.schema_template()` returns a small runnable template. The scene dictionary contains:

- `schema_version`: currently `1`.
- `scene_id`: nonempty stable ID. Evaluation rejects mismatched IDs so stale co-op packets cannot pose the wrong scene.
- `duration`: positive seconds.
- `actor_presence`: actors to spawn/borrow/place before tracks start.
- `shots`: timed shot metadata consumed by the integrator. The actor module exposes the active row but does not own cameras.
- `lines`: timed dialogue/caption metadata consumed by the integrator. The actor module exposes active rows but does not own captions.
- `tracks`: timed performance rows.

Example:

```gdscript
{
    "schema_version": 1,
    "scene_id": "market_arrival_v1",
    "duration": 4.0,
    "actor_presence": [
        {"actor":"khim", "kind":"party", "source":"spawn", "required":true, "at":[0,0,0], "yaw":0.0},
        {"actor":"yaem", "kind":"npc", "source":"placeholder", "at":[-1.2,0,-0.8], "yaw":0.4},
        {"actor":"ghost", "kind":"echo", "source":"spawn", "at":[1.5,0,2.0], "yaw":PI}
    ],
    "shots": [
        {"id":"wide", "start":0.0, "end":2.0},
        {"id":"close", "start":2.0, "end":4.0}
    ],
    "lines": [
        {"actor":"khim", "start":0.2, "end":1.4, "text":"The tape is still turning."}
    ],
    "tracks": [
        {"actor":"khim", "animation":"locomote", "start":0.0, "end":1.8,
         "from":[0,0,0], "to":[0,0,1.6], "speed":2.4},
        {"actor":"khim", "animation":"talk", "start":1.8, "end":4.0}
    ]
}
```

Times are seconds. Angles are radians. Vectors can be `Vector3`, `[x,y,z]`, or `{"x":x,"y":y,"z":z}`. Track positions support `at`, `from`/`to`, `yaw`, `from_yaw`/`to_yaw`, `face`, `orient_to_motion`, `ease` (`"smooth"` default or `"linear"`), `speed`, `amount`, `phase`, and `layer`. Later/higher-layer tracks compose after earlier tracks, in stable schema order.

## Canonical character casting

The canonical story IDs are separate from gameplay loadout IDs. The module writes `canonical_character`, `cinematic_visual_only`, and `visual_role_not_loadout` metadata onto spawned party actors.

| Character | Existing visual rig role used for silhouette/handheld |
| --- | --- |
| `ton` | `listener` |
| `khim` | `keeper` |
| `aom` | `runner` |
| `ek` | `warden` |

This is costume/casting only. It does not select a player class, gear, save identity, network seat, stats, or loadout. Existing party instances may be supplied through `providers.party`; otherwise `coop_avatar.gd` is instantiated and its title label hidden. Both paths reuse the existing 19-bone `player_avatar_rig.gd`.

## Actor sources

`source` on an `actor_presence` row controls resolution:

- `auto` (default): use a supplied instance when available, otherwise spawn.
- `borrow` / `existing`: require a supplied instance; failure is a load error.
- `spawn` / `placeholder`: create a cutscene-owned instance even if a provider exists.

Provider keys:

- `actors`: generic `{actor_id: Node3D}` map.
- `party`: `{ton/khim/aom/ek: Node3D}` map; `player` is also accepted for `khim`.
- `npc` or `npcs`: `{yaem/rit/fon: Node3D}` maps.
- `npc_manager` / `village_people`: an existing `village_npcs.gd` manager; its skeletal resident instance is borrowed.
- `merchant`: an existing `merchant.gd` instance for `mali`.
- `echo`, `mob`, `mobs`, `ghosts`: existing echo/mob nodes or maps for echo actor IDs.

NPC placeholders are built through `village_npcs.gd` and retain that module's skeletal meshes. `mali` spawning uses the complete existing merchant instance; for most shots it is better to borrow the already placed shop instance. `ghost` is currently cast as the existing flood-ribbon echo form, `mob` as the splice-moth echo form, and the explicit IDs `echo_moth`, `echo_skater`, `echo_shell`, `echo_channel`, `echo_sentinel`, and `echo_ribbon` select forms 0-5.

## Performance keys

All clips are procedural and manipulate existing skeletons/root transforms; no new humanoid mesh system is introduced. Humanoid bone names are adapted across the party rig, village NPC skeletons, and Mali's merchant skeleton. Echo actors additionally use their own `Chassis`, wing, vertebra, tail, foot, and mechanism bones when present.

- `idle_breathe`: low-amplitude breath/head motion.
- `locomote`: deterministic walk cycle and optional root motion.
- `turn_step`: stepping body turn with optional yaw root motion.
- `talk`: speech emphasis, jaw where available, small hand movement.
- `listen`: attentive lean, tilt, slow nod.
- `gesture`: raised expressive hand/wave.
- `use_handheld`: two-handed/tool-forward operating pose.
- `inspect_carry`: carried-object inspection with downward scan.
- `repair_tie`: crouched tying/repair hand cycle.
- `heal_revive`: kneeling assist with a compression/revival pulse.
- `recoil_down_getup`: recoil, downed/crouched beat, then recovery.
- `ghost_emerge_submerge`: emerge envelope, rise/scale, then submerge.
- `ghost_stalk_attack`: slow stalk followed by a committed lunge.
- `ghost_release_dissolve`: upward release, shrinking/dissolving silhouette.
- `scare_burst`: fast high-amplitude burst in normal motion.

For reduced motion, `scare_burst` becomes one slow reach/settle with no oscillatory shake or fast lunge. Pass `"reduced_motion": true` in providers; on web the module also initializes from `prefers-reduced-motion`.

## Restore contract

For borrowed actors the module captures and restores:

- original parent and child index;
- local `Transform3D` and visibility;
- skeletal pose positions/rotations/scales;
- process/physics enabled state;
- collision layer/mask for collision objects.

While borrowed, external idle controllers such as a co-op avatar, merchant, echo body, or village NPC manager are paused so their `_process` writes do not race deterministic evaluation. They are re-enabled after the actor is returned. Owned spawned actors are removed on finish/skip. Validation failure occurs before any actor is prepared in normal schema validation cases; missing provider errors restore already borrowed actors and remove already spawned actors before `begin()` returns `false`.

## Validation

Use `CinematicActors.validate_scene(scene)` before network transport or authoring approval. Errors are human-readable strings and `begin()` refuses invalid scenes. Examples:

- `unknown actor 'nobody' in tracks[3]`
- `unknown animation 'dance' in tracks[1]`
- `duplicate actor 'khim' in actor_presence`
- `end must be greater than start in tracks[0]`

The known actors are `ton`, `khim`, `aom`, `ek`, `yaem`, `rit`, `fon`, `mali`, `ghost`, `mob`, and the six explicit echo IDs. Unknown IDs intentionally fail rather than silently falling back to a misleading body.

## Boundaries

The module performs no file, save, network, or persistent-state writes. It owns only visual cast nodes for the duration of the shot. Cameras, captions, audio cues, progression, skip votes, and save data remain the responsibility of the existing cinematic/host systems.

## Integration verification

`tests/cinematic_actors.gd` passes 89/0 with Godot 4.7.2 (`CINEMATIC ACTORS 89 checks | 0 failures`). The separate pre-existing `tests/cinematic_focus.gd` camera rig test also passes 16/0. Exact line-level choreography still needs scene data from the redesign story module.

---

## Former `jumpscare-notes.md`

# Jumpscare director notes

`src/systems/jumpscare.gd` is an additive, self-contained Godot 4.7 scheduler/presenter. It is wired into `main.gd` as a solo/host-authoritative presenter; guests consume replicated state rather than locally authorizing beats. It owns validation, arm/disarm state, deterministic presentation timing, accessibility variants, persistence data, and co-op packet helpers. It does not own meshes, audio assets, damage, physics, captions, or transport.

## Basic use

```gdscript
const JUMPSCARE := preload("res://src/systems/jumpscare.gd")

var scares: Node = JUMPSCARE.new()
add_child(scares)
scares.line_of_sight_solver = func(definition: Dictionary, context: Dictionary) -> bool:
    # Integration-owned physics raycast or cached visibility result.
    return true

# Each gameplay tick while in play:
scares.step(delta, {
    "player_position": player.position,
    "player_forward": -player.camera.global_transform.basis.z,
    "eye_height": 1.55,
    "region": nearest_region,
    "story_flags": flattened_story_flags,
    "line_of_sight": true,                 # or per-id `los` map / solver
    "reduced_motion": player.reduced_motion,
    "dead": hp <= 0.0,
    "role": "solo",                       # solo or host for local authority
})
```

Validation is conservative. A beat fires only when its ID is known and armed, the player is alive, region/story requirements match, horizontal and vertical ranges pass, facing passes, LOS is clear, no other scare is active, once-only history is clear, and cooldown has expired. `validate_trigger(id, context)` returns `{"ok", "errors", "reason"}` without firing; `try_trigger` fires one explicit ID; `step` scans authored IDs in deterministic authored order.

## Presentation integration

The active state moves through `telegraph -> reveal -> recovery -> finished` for the built-in beats. Custom definitions may use a nonzero `telegraph_time`, which adds an initial `setup` state before telegraph. These implementation states map onto the redesign's setup/misdirection/burst/release language as optional `setup`, readable `telegraph` misdirection, `reveal` burst, and `recovery` release. Every built-in has a minimum 0.45 second readable telegraph, a bounded reveal, and a recovery tail. No damage or gore event type exists.

Signals are the integration surface:

- `cue_requested(scare_id, key, position, intensity)` — map cue keys to the audio/caption system. Keys are names only, never `res://` audio assets.
- `actor_visibility_requested(actor_key, visible, scare_id, pose)` — show/hide or pose an integration-owned mesh/actor.
- `camera_impulse_requested(strength, duration, scare_id)` — apply a bounded camera impulse in normal motion only.
- `scare_event(event)` — full deterministic event stream, including light/caption rows.
- `scare_started`, `scare_phase_changed`, `scare_finished` — lifecycle UI/telemetry hooks.

Direct `cue_hook`, `actor_visibility_hook`, and `camera_impulse_hook` callables are also available for bootstrap code that prefers callables. Timeline advancement is explicit (`step(dt)`), so pause, fixed-step tests, and catch-up behavior are deterministic. Event times and phase transitions are merged chronologically; one large catch-up step produces the same ordered event/phase stream as many small steps. Events anchored `at:"player"` use the latest authoritative `player_position` supplied to `step`, while `focus`/`location` anchors remain fixed to the authored definition.

## Accessibility and intensity

Built-in intensities cover levels 1-3. `set_intensity_limit(1..3)` caps presentation intensity and scales camera impulse strength without changing timing. `reduced_motion` selects the authored reduced timeline: no camera impulse, static actor poses, softer cue keys, and low non-strobing light intensity. The reduced variant preserves the same gameplay information instead of simply deleting the scare.

Definition validation rejects short telegraphs, missing recovery tails, damage/gore rows, flash/strobe event types, embedded audio file paths, unsafe rapid light pulsing, camera motion inside reduced timelines, and malformed cue/actor keys.

## Authored beats

| ID | Anchor | Region | Story gate | Repeat |
| --- | --- | --- | --- | --- |
| `water_hand_bridge` | west canal bridge `(-46, -53)` | `market` / `west_canal` | none | once-only |
| `market_rice_storehouse` | rice storehouse `(-119, -86)` | `market` | `rice_storehouse_open` | once-only |
| `hidden_room_bound_victim` | hidden far-bank room `(6.4, -159.2)` | `finale` | `hidden_room_opened` | once-only |
| `radio_mimic_tower` | radio tower `(95, 95)` | `tower` | `tower_receiver_armed` | repeatable, 38 s cooldown |
| `finale_water_entity` | canal landing `(0, -155)` | `finale` | `finale_ready`, blocked by `ending_started` | once-only |

The story keys are flat integration contract keys. The future `main.gd` adapter should flatten its authoritative progress/story state into these names rather than letting this module inspect nested save data.

Canon alignment is represented by cue keys and actor poses rather than copied audio: `water_hand_bridge` uses the GHOST-WATER-01 pattern of three reverse water slaps plus a cloth drip before the hand appears; the hidden-room and tower beats use the bound-mimic/Kla-voice motif; the tower beat corresponds to the SCN-R06 transmitter haunt. Caption keys are emitted as integration hooks so the caption/localization owner can supply the exact Thai text.

## Persistence

```gdscript
var saved: Dictionary = scares.serialize_state()
# JSON-safe; store inside the normal checkpoint.
var restored := JUMPSCARE.new()
restored.restore_state(JSON.parse_string(JSON.stringify(saved)))
```

The state stores versioned fired IDs, armed IDs, and remaining cooldown seconds. It intentionally never restores an in-progress presentation. Once-only beats remain fired across death/checkpoint reload. `reset_ephemeral("death")` cleans actors without clearing history. `rearm(id, false)` re-arms/clears cooldown but does not erase once-only history; only the explicit `rearm(id, true)` developer/story operation clears the fired ID.

## Co-op authority

The transport remains integration-owned. Use the helpers at the trust boundary:

```gdscript
# Host, after receiving a guest's request. `host_context` must be built from
# host-authoritative pose/story data for that sender, never client position claims.
scares.set_authority_role("host")
var result: Dictionary = scares.host_validate_scare_request(
    scare_id, sender_peer_id, incoming_request, host_context)
if result.get("ok", false):
    net.send("scare_event", result.packet) # broadcast or address as appropriate

# Guest, after transport delivers the host packet.
scares.set_authority_role("guest")
var received: Dictionary = scares.guest_receive_scare_event(packet, {
    "reduced_motion": player.reduced_motion,
})
```

Host validation checks seat ID, ID match, optional monotonically increasing per-sender nonce, host-side range/facing/LOS/story/cooldown/once-only state, and rejects client-spoofed positions. Guest receive validation checks packet shape, known ID, monotonic sequence, participant, intensity, host clock, focus vector shape plus equality with the authored focus, replay/stale sequence, active-busy state, and once-only history. Guests use the host intensity cap as a cap but keep their own reduced-motion accessibility choice.

## Verification

Owned test:

```bash
build/tools/Godot_v4.7.2-stable_win64_console.exe --headless --path . --fixed-fps 60 --script res://tests/jumpscare.gd
```

Current local result: `JUMPSCARE CHECKS 265 FAILURES 0`. This worker did not edit `tests/run-native.sh`; any runner registration is integration-owned outside this module.
