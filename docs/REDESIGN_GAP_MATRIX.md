# MONSOON Redesign Gap Matrix

This is the current production gap matrix against `tools/MONSOON_REDESIGN_FINAL`. It separates canon correctness from gameplay completeness.

| Redesign area | Current state | Gap | Next production unit |
|---|---|---|---|
| Fixed party Ton/Khim/Aom/Ek | Canonical roster and bot seats exist | Personalities, visible tool use, natural movement | Companion behavior module and integration |
| Humans-only failure | Implemented | Needs long-session browser proof | Co-op hardening tests |
| Rice canon | Player-facing rice evidence implemented | Some internal legacy IDs remain | Keep compatibility IDs; do not rename blindly |
| Fifteen facts / E1-E5 | State logic exists | Scenes are granted in compressed batches | Scene-by-scene runtime |
| Investigation | Rice ledger first pass is interactive | Other proofs can still become simple choice panels | Reusable evidence workspace |
| Combat | Tools differ mostly by pulse stats | Shallow one-note combat, weak monster pressure | Tactical combat model and enemy defenses |
| Monsters | Detailed procedural echoes exist | Behavior/silhouettes/counters not distinct enough | Monster AI and visual archetype pass |
| Bots | Follow/defend/aid/investigate foundation exists | Robotic presence, weak animation/personality | Companion locomotion/action/personality pass |
| Cinematics | Procedural skeletal actors and canonical lines exist | Orientation, blocking, shot choreography | Actor staging validation and choreography pass |
| Twenty side quests | Legacy IDs/mechanics preserved | Not re-authored as redesign quests | Side-quest domain model then five-zone batches |
| Endings | E1-E5 selectable | Epilogues compressed | Full ending scenes and epilogue tags |
| NPC barks/party variants | Some dialogue exists | Redesign coverage mostly missing | Conditional bark/variant system |
| Living monsoon world | Weather/flood foundation exists | Village routines, flood pressure, traversal depth | Living-world simulation pass |
| Vehicles | Not redesign-complete | Boat/motorbike expectations unresolved | Scope decision then implementation |
| Enterable buildings | Some interiors exist | Not every meaningful building enterable | Interior expansion pass |
| Controller/keybinding | Partial support exists | Remapping/full controller proof missing | Input/accessibility pass |
| Localization | Thai canon strongest | English redesign text incomplete | Localization pipeline |
| Performance/web | Presets/adaptive scale exist | Real low-end evidence missing | Hardware/profile optimization |
| Co-op | Join/move/replicate proven | Reconnect, seat reclaim, scare replication, long sessions unproven | Co-op hardening browser suite |
| Release QA | Strong automated baseline | Latest gameplay changes need repeated end-to-end proof | Full native/browser/Pages verification after each wave |

## Immediate wave order

1. Tactical combat foundation.
2. Companion bot behavior.
3. Investigation workspace depth.
4. Cinematic orientation/choreography.
5. Side-quest domain foundation.
6. Parent integration and real-game verification.
7. Scene-by-scene campaign runtime.
8. Twenty side-quest content batches.
9. Living world, vehicles, endings, barks, localization.
10. Co-op, input, accessibility, performance hardening.
