# Cinematic choreography notes

## Purpose

`src/story/cinematic.gd` composes the deterministic cast scenes consumed by `src/story/cinematic_actors.gd`. The cast layer owns procedural skeletal animation and actor handback. The film layer owns canonical Thai dialogue selection, shot metadata, staging positions, speaker/listener intent, and per-line action tracks.

The goal is directed staging without changing film flow. Camera rails, durations, subtitle selection, canonical Thai text, skip behavior, reduced-motion behavior, and ending route behavior remain in `cinematic.gd`.

## Orientation contract

Godot 3D forward is local `-Z`. Do not use `atan2(d.x, d.z)` for actor yaw. The shared helpers in `cinematic_actors.gd` are the contract.

- `forward_for_yaw(yaw)` returns the flat forward vector for a yaw.
- `yaw_to_face(from_position, target_position)` returns `atan2(-offset.x, -offset.z)` after flattening the offset.
- `actor_forward(node)` reads `-node.global_transform.basis.z` and flattens it.

Presence rows may use `yaw`, `rotation`, `face`, or `face_actor`. Explicit `yaw` and `rotation` win. When only `face` or `face_actor` is supplied, the cast layer resolves the initial yaw before spawning or borrowing the actor. Track rows may use `yaw`, `from_yaw`/`to_yaw`, or `face`. Track-level `face` eases over a short turn instead of snapping at the first frame. Movement tracks can set `orient_to_motion` to face along their translation.

At runtime, dialogue orientation is a group constraint. The cast sampler first resolves every actor root for the current elapsed time. The active speaker then turns toward the explicit or inferred listener, and the other visible participants turn toward the speaker. The turn blends in over a short interval. A movement track with `orient_to_motion` owns facing while that movement is active.

## Scene composition

`_actor_scene(kind, duration, route)` no longer places actors on a fixed offset grid. It builds layout beats from the same locations and camera rails used by the film. After the first rendered audit, the lanes are also scaled by cast size so large testimony scenes do not collapse into one shoulder-to-shoulder line.

Each beat has an anchor, camera position, focus position, and time span. `_layout_positions` derives a flat camera-to-focus forward vector and a right vector, then composes the cast in a widened shallow semicircle with staggered depth.

- Party members hold the far semicircle in canonical `ton`, `khim`, `aom`, `ek` order.
- The primary NPC or merchant holds the near answer lane.
- Additional canonical speakers alternate near lanes rather than piling onto one grid line.
- Echo performers receive side lanes so they do not share the exact speaker/listener axis.
- Actors open toward one another. Line tracks refine that base blocking.

Pump and tower films have two beats because their existing films cut between distinct locations. Blocking tracks use layer `-1`. Each beat opens with a short `locomote` row from an outward entrance mark into the composed mark, then a zero-amount `turn_step` row holds the final position. Hard location cuts may still teleport the cast because the camera cut hides the transition; inside the visible shot the entrance must be real root motion. The normal skeletal layers remain available for idle, listening, evidence actions, speech, and echo actions.

The generated scene carries shot metadata that mirrors the `_stage()` camera rails. Shots can carry `coverage:false` when the film intentionally uses a non-spatial overlay, such as the market memory comic. Coverage validation ignores those shots.

## Runtime staging boundary

`_stage()` evaluates the cast for the current elapsed time before choosing subtitle text or drawing the overlay. Do not evaluate actors only in `_process()`: manual frame capture, validation, pause stepping, and live playback must all observe the same deterministic pose for a given elapsed time.

Gameplay objective glyphs are hidden while a film runs and restored when it ends. They are interaction UI in the world, not cinematic props; leaving them visible put large orange marker rings inside otherwise authored shots.

## Dialogue choreography

Canonical dialogue still comes from `REDESIGN_STORY`. `_story_dialogue_rows` preserves the selected Thai `text_th` and channel unchanged. It now also carries `source_scene` and `line_index` metadata so staging can infer conversational relationships without copying or rewriting canonical text.

Each generated line has a present `listener` when the cast contains another participant. The inference order is deliberate.

1. The next different speaker in the same canonical scene, if present in the film cast.
2. The previous different speaker in that scene, if present.
3. For a party speaker, the first non-party cast member.
4. For a non-party speaker, Ton when present.
5. Any other cast member.

The speaker receives a `talk` track facing the listener. Other participants receive `listen` tracks facing the speaker. The intended listener uses a stronger listen amount than the surrounding group. These are additive skeletal poses layered above idle breathing and below film-specific echo actions. Line windows are clipped before hard blocking cuts so a frozen facing target is not carried into a new location.

## Evidence-selected actions

`_line_action` selects an additional action only where the canonical evidence supports it. The rules are intentionally narrow.

- `radio_live` speech uses `use_handheld`.
- Echo speakers use `ghost_emerge_submerge`, with the ending confrontation scene using `ghost_stalk_attack`.
- Canonical document, photograph, ledger, report, tape, film, or cloth evidence in market, school, tower, and archive scenes can select `inspect_carry`.
- Pump machinery and electrical evidence can select `repair_tie`, especially for Ek.
- Ton's collapse evidence in `SCN-A308` can select `recoil_down_getup` when that canonical line is the selected film row.
- Urgent party dialogue can fall back to `gesture`.

A missing action is valid. Talking and listening are the default because most canonical rows are testimony rather than object manipulation.

## Validation helpers

`validate_scene` still performs the original schema checks, then runs three semantic passes when the schema is otherwise valid.

`validate_orientation` catches these orientation failures.

- An actor whose authored yaw or rotation is backwards from its `face` target.
- An actor whose authored yaw or rotation is backwards from its `face_actor` target.
- A speaker/listener pair that is too close for a meaningful facing direction.

`validate_camera_coverage` uses shots that declare camera data and do not set `coverage:false`. For each visible actor it samples shot start, midpoint, and end positions and checks the actor torso against the camera frustum.

- `actor '<id>' is invisible in every camera-covered shot` means no sampled torso entered a coverage camera.
- `actor '<id>' is backwards to the camera in every visible sample` means the actor was visible only while facing directly away. This catches permanent backwards staging while still permitting legitimate over-the-shoulder or turning moments.
- `actor '<id>' enters the camera safe distance` means the closest visible sample violated the shot's `camera_min_distance` or the default minimum.

`_validate_participants` rejects absent speakers/listeners and invisible required or speaking actors.

These checks are conservative. They sample representative times rather than simulating every frame. A pass does not prove artistic quality; it catches regressions where a performer is geometrically absent, permanently reversed, or too close to the camera.

## Integration notes

1. `_actor_scene` now accepts an optional third `route` argument. Existing two-argument calls remain valid. The film passes its ending route so archive and radio epilogues stage around the correct table.
2. Scene consumers must tolerate the added line fields `listener`, `source_scene`, and `line_index`. They are metadata and do not replace `actor`, `text`, `scene`, or `channel`.
3. Track consumers already need to handle layer ordering. Layer `-1` is reserved for deterministic blocking placement. Layers `2`, `3`, and `4` are used for listen, evidence action, and talk. Layer `5` remains the film-level echo sequence.
4. Shot metadata is a validation and staging contract. If `_stage()` camera rails move, update `_film_shots` and the relevant layout beat in the same change.
5. Do not translate, rewrite, or reorder `text_th` inside the choreography layer. Any canonical wording fix belongs in the story authority data.
6. Validation errors are intentionally strings because tests and tools can surface them without depending on engine-specific error types.

## Verification

Run these commands from the project root.

```sh
build/tools/Godot_v4.7.2-stable_win64_console.exe --headless --path . --fixed-fps 60 --script res://tests/cinematic_actors.gd
build/tools/Godot_v4.7.2-stable_win64_console.exe --headless --path . --fixed-fps 60 --script res://tests/cinematic_focus.gd
build/tools/Godot_v4.7.2-stable_win64_console.exe --headless --path . --fixed-fps 60 --script res://tests/redesign_story_integration.gd
build/tools/Godot_v4.7.2-stable_win64_console.exe --path . --fixed-fps 60 --script res://tests/visual_audit.gd
```

The actor test covers schema validation, runtime facing, deterministic poses, ownership, reduced motion, and cleanup. The focus test covers the live film timing and camera flow. The story integration test validates and runtime-begins every generated film scene, including the reply and routed ending variants, and checks that canonical speakers and listeners are physically represented. The visual audit writes rendered PNGs and `visual-audit.json` under `build/evidence/visual-audit/`; use it before changing framing, orientation, or animation amplitude. The harness now also samples opening fractions so regressions in entrance root motion fail directly.
