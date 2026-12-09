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
