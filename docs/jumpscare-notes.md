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

Current local result: `JUMPSCARE CHECKS 261 FAILURES 0`. The test is intentionally not added to `tests/run-native.sh` in this worker because that runner is outside the permitted file scope.
