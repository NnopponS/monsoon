# Party companion behavior contract

This reference describes the deterministic companion model in `src/systems/party_bots.gd` and the cosmetic support in `src/systems/coop_avatar.gd`.

## Runtime data shape

Each bot member carries an `action_state` dictionary. Human members carry an empty dictionary. The shape uses only strings, numbers, and booleans.

| Key | Meaning |
|---|---|
| `kind` | Lowercase bot state, such as `follow` or `defend`. |
| `posture` | Cosmetic posture, such as `scan`, `move`, `aid`, `investigate`, `defend`, `downed`, or `recovered`. |
| `target` | Character, enemy, or site that the action focuses on. Empty when no target exists. |
| `tool` | Tool that the bot visibly carries for the action. |
| `facing` | Body yaw in radians. Use this value for the avatar root yaw. |
| `heading` | Attention yaw in radians. It equals `facing` plus the current scan offset. |
| `scan` | Signed head-scan offset in radians. |
| `scan_phase` | Deterministic scan oscillator phase. |
| `moving` | Whether the model moved during the latest tick. |
| `speed` | Model ground speed during the latest tick. |
| `detail` | Character tendency tag, such as `medic_close` or `bell_point`. |

`character_tendencies(character)` returns the static tendency data for one canonical character. Formation positions are local to the leader. Positive X is the leader's right. Positive Z trails behind the leader.

## Behavior rules

- The party has exactly Ton, Khim, Aom, and Ek. Kla is an NPC and never enters the playable roster.
- Bots fill vacant seats. They do not count as human lives, votes, gate presence, or progress confirmation.
- Khim has the strongest aid tendency. Ek has the strongest defense tendency. Aom has the strongest investigation tendency. Ton favors wide recorder watch scanning.
- Follow positions rotate with the leader's heading. Bots keep personal space without physics or randomness.
- Settled bots keep scanning. `scan_phase` advances only from the fixed simulation step. It never uses wall-clock time or random input.
- Defense turns the bot toward the threat. Investigation bends toward the site. Aid moves beside the human rather than stacking on the human.
- Investigation events are hints only. They set `assistance_only` to `true`, `player_progress` to `false`, and `completed` to `false`.
- Bot investigation progress stops at `BOT_INVESTIGATION_CAP`. Human interaction remains the only completion authority.
- Combat and aid output stay small. Bots can distract, deal low damage, support, and revive, but they do not become extra players.

## Avatar integration

Pass the whole action dictionary with each movement update.

```gdscript
var action:Dictionary=row.get("action_state",{})
avatar.move_to(row.position,float(action.get("facing",row.get("heading",0.0))),action)
```

Use `facing` for the root yaw. The avatar applies `scan` to the neck and head. This separation prevents the whole body from sweeping while the companion scans.

`coop_avatar.gd` exposes three cosmetic APIs.

- `set_action_state(action)` stores normalized action metadata.
- `current_action_state()` returns a copy of that metadata.
- `move_to(position,heading,action)` accepts the metadata as an optional third argument.

The avatar also writes `action_state`, `action_kind`, `action_posture`, and `action_detail` metadata. Postures reuse the existing skeleton. They do not affect collision, targeting, or gameplay authority.

## Replication and save data

Party snapshots include `heading` and `action_state` for every bot. Snapshot version `1` accepts older rows that do not have those fields and fills deterministic defaults.

Compact network rows can carry the same dictionary under the short `a` key. Keep the nested shape unchanged. Do not split it into peer-specific interpretations.

The model is deterministic for the same roster, context sequence, and fixed time steps. Serialization rounds floating-point fields to steps of 0.001.
