# Investigation workspace notes

## Data shape

The reusable evidence workspace is a serializable JSON-safe dictionary fragment owned by `src/world/market_documents.gd`:

```gdscript
{
    "pins": [
        {"id": "pin-000001", "document": "bus_strip", "at": [0.5, 0.5], "zoom": 1.25}
    ],
    "workspace": {
        "version": 1,
        "phase": "desk", # desk | inspect | compare
        "active_document": "",
        "lens": {"bus_strip": {"zoom": 1.0, "center": [0.5, 0.5]}},
        "selected_pins": [],
        "comparisons": ["pin-000001|pin-000002"],
        "revision": 0,
        "next_pin": 2
    }
}
```

`pins` remains top-level in the market deduction save for version-1 compatibility. The nested `workspace` owns explicit inspection mode, per-document lens state, comparison selection, recorded pin pairs, revision count, and deterministic pin ID allocation. Positions are normalized document UV coordinates, never screen coordinates.

## Interaction contract

- Pinning is precise evidence placement. It is not a correctness cue.
- In close inspection, tapping paper pins the corresponding normalized document position; tapping an existing pin removes it.
- The strict workspace reducer pins only in `inspect` phase. The deduction reducer keeps a compatibility pin path for old saves and tests.
- Close-inspection zoom and pan are serialized per document. The reading aid transcribes print only at `READ_ZOOM` or higher; zooming is a readability aid, not hidden evidence validation.
- Comparison is explicit. The player selects two pins and records their pair; a deduction choice unlocks only after a cross-document comparison connects contributing evidence.
- Selecting a conclusion only records the choice. The separate confirmation action evaluates it, success feedback requires an explicit Continue input, and filing remains a separate final choice.
- Removing a pin removes its comparison links, clears any pending deduction selection, and increments `revision`.
- `revise` leaves evidence intact, clears the active conclusion, closes the comparison board, and increments `revision`.
- Wrong confirmation feedback identifies the kind of evidentiary failure without stating the correct deduction.
- After verification the evidence chain is immutable; later inspection may continue, but pins, broad marks, comparison links, and the selected conclusion cannot be rewritten underneath the verdict.
- Version-1 saves without workspace data migrate conservatively. Legacy broad document marks still count, but never mint a verdict by themselves.
- A verified-but-unfiled legacy checkpoint resumes at explicit post-confirmation feedback so the player can still continue to the separated filing choice.
