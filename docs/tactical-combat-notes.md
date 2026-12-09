# Tactical combat foundation

## Data shape

`src/systems/tactical_combat.gd` owns the ordinary-echo combat model. Its state is a plain JSON-safe dictionary:

```gdscript
{
  "v": 1,
  "kind": 0,
  "archetype": "splice_moth",
  "sheath": 0.8,
  "max_sheath": 0.8,
  "rhythm_guard": false,
  "weak_point": true,
  "exposed": false,
  "bind": 0
}
```

`resolve_hit(state, family, amount, context)` is deterministic and does not mutate `state`. It returns the next `state`, numeric `damage`, one `outcome`, stable `tags`, and the normalized `family`. There is no randomness, wall-clock input, object reference, or seed in the resolver.

Outcomes are `resist`, `stagger`, `expose`, `interrupt`, and `damage`. Context currently uses `attack_state` (`seek`, `warn`, `dive`, `rest`), `counter_window`, and `max_health`.

## Tool families

- `recorder`: balanced baseline and precise rhythm-lock interrupt.
- `bell`: best sheath break and broad cue interruption.
- `lantern`: exposes hidden weak points, then receives the largest exposed payoff.
- `thread`: applies `bind = 2`; the next two hits that reach the open body consume the bound state for guard-piercing bonus damage. Hits still absorbed by the sheath do not spend the anchor.
- `generic`: compatibility path for old one-argument `hit(damage)` callers. It can win slowly, but is inefficient against every defense.

The numbers are first-pass tuning data, not final difficulty canon. They are centralized in `SHEATH_RULES` and `OPEN_RULES` so future integration can tune without hunting through echo logic.

## Echo integration

`src/core/echo.gd` now carries `_tactical` state for ordinary kinds and exposes:

- `hit(damage, family = "generic", context = {}) -> bool`
- `hit_with_tool(damage, family, context = {}) -> Dictionary`
- `tactical_snapshot() -> Dictionary`
- `apply_tactical_snapshot(snapshot)`
- `last_hit() -> Dictionary`

A single huge generic hit cannot delete an ordinary echo because sheath leakage is capped as a fraction of max health. First contact is also capped when a tool tears the whole sheath, so even a bell overkill cannot delete a fresh ordinary echo. Later hits can still break through, so debug cleanup and normal defeats remain possible.

The boss (`kind == 3`) bypasses the model completely. Its direct damage, phase transition, replica metadata, and one-hit test-cleanup behavior are unchanged.

The dial sentinel keeps its stricter authored final-beat cassette counter instead of using the generic rhythm-guard interrupt. Other rhythm guards use the generic `interrupt` outcome to cancel a live warning or dive.

## Caller integration notes

The intended call-site contract is small:

- Solo fire passes the equipped family, or `generic` for the emergency fallback pulse.
- Host-side co-op fire passes the validated remote tool id, or `generic` for the emergency fallback pulse.
- Use `hit_with_tool` instead of `hit` when audio, HUD, or combat telemetry needs the outcome in the same frame.

The hit signature is backward compatible, so solo and co-op caller integrations can land independently without changing network messages.

No network schema change is required for compatibility. The host remains authoritative and guests only display cosmetic replicas. If reconnects or host migration later need mid-fight defense state, replicate `e.tactical_snapshot()` as an additive mob field and restore it with `apply_tactical_snapshot` only on the new authority.

Legacy tests or debug helpers that expect one fresh `hit(9999)` call to clear an ordinary echo now encode the old trivial-combat assumption. They should either make repeated hits or use an explicit tool sequence. Boss cleanup remains one direct hit because the boss bypasses this model.

## Verification

Focused test: `tests/tactical_combat.gd`.

Regression test: `tests/echo_finale.gd`. Its existing boss, recall, replica, and reward expectations remain unchanged.
