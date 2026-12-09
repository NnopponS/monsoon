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
