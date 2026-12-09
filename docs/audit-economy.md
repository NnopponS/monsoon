# MONSOON finite weapon-resource economy audit

Audit snapshot: evidence was collected on 2026-12-09 before any economy implementation in this pass. This audit writes only this report. Unless a section explicitly says otherwise, line citations refer to the pre-implementation working tree at audit time. Because `src/core/main.gd` is actively integrated by the parent, citations are evidence anchors for the audited baseline rather than permanent line numbers.

## Executive findings

1. **There is no finite ammunition economy.** Every tool has a percentage charge, the active cell regenerates at `rate × 0.40` per second, inactive cells regenerate at `rate × 0.12`, and the manual 1.45 s “refit” fills the active cell to 100 without consuming any inventory item (`src/systems/field_cells.gd:30-50`, wired at `src/core/main.gd:2321-2324`).
2. **The only combat resource sink is a per-shot percentage cost.** Tool costs are 18/31/32/11 charge for recorder/bell/lantern/thread (`src/systems/gear.gd:3-8`); `_pulse` silently refuses to fire while refitting or when charge is insufficient, otherwise subtracts the cost (`src/core/main.gd:1829-1846`). There is no melee or low-power fallback branch after that refusal.
3. **Free refill sources overwhelm the sink.** Camp rest sets `energy = 100.0` (`src/core/main.gd:1406-1410`), each restored receiver sets it to 100 again (`src/core/main.gd:1583-1588`), Mali sells an unlimited full refill for four fragments (`src/world/merchant.gd:5-10`, purchased at `src/core/main.gd:2072-2093`), and the manual refit is free. Scavenging is therefore optional even though the fiction already says Mali stocks batteries (`src/world/merchant.gd:16`).
4. **Scavenged cache rewards do not contain power.** The twelve field stashes are physical tape fragments/cases (`src/core/main.gd:1173-1182`); taking one records the stash and calls `rpg.award_encounter`, whose reward is XP/fragments/relics, not a cell (`src/core/main.gd:1497-1507`, `src/core/rpg.gd:73-90`). Sealed cases are only mechanism variations (`src/systems/salvage.gd:6-13`).
5. **The save format already has a safe additive seam.** RPG state stores arbitrary run-local data under `extra` (`src/core/rpg.gd:156-169`) and returns that dictionary without destructive validation (`src/core/rpg.gd:179-220`). The current expedition writes `cells` as a map of tool IDs to charge percentages (`src/core/main.gd:1022-1024`) and restores only those numeric tool keys (`src/systems/field_cells.gd:9-16`, called at `src/core/main.gd:1009-1013`). No reserve-cell count, merchant stock, scavenged-cell ledger, or fallback state exists.
6. **Difficulty data defines exactly one economy-relevant multiplier, but it is not wired.** `energy_rate_mult` is 1.15/1.00/0.80 in Story/Standard/Survival (`src/systems/difficulty.gd:21-25`, `src/systems/difficulty.gd:50-54`, `src/systems/difficulty.gd:79-83`) and is part of the validated schema (`src/systems/difficulty.gd:97-113`). No production call site outside `difficulty.gd` references `energy_rate_mult` or `regen_mult`; the frame update passes only class `energy_rate` into `cells.advance` (`src/core/main.gd:2321-2324`).
7. **Co-op already validates remote shots host-side but mirrors the same infinite economy.** The host keeps a per-guest `field_cells` instance, advances it with the guest role's energy rate, rejects firing during refit or when charge is insufficient, and decrements the mirrored charge after validation (`src/systems/coop_game.gd:425-487`). World replication intentionally sends public expedition facts while the host retains inventory (`src/systems/coop_game.gd:494-524`). Guests cannot use merchant/camp/finale interactions through the host (`src/systems/coop_game.gd:300-336`).
8. **The player-facing UI cannot communicate scarcity.** The HUD derives only “shots left in the current percentage cell” and “shots per 100 charge” (`src/core/main.gd:2274-2280`), then prints `Tool cell x/y` plus a percentage signal meter (`src/core/hud.gd:485-497`). It appears mainly during danger, near-empty, refit, or recent spend (`src/core/hud.gd:427-455`). The equipment wheel likewise paints only per-tool percentages (`src/core/main.gd:839-843`, `src/systems/gear_wheel.gd:82-88`). There is no reserve count, merchant-stock count, cell-spend warning, or fallback readiness state.
9. **The market deduction is a narrative/evidence surface, not an economy surface.** Its own contract says the pure object never updates XP, quest flags, or stance (`src/world/market_deduction.gd:1-4`), and the integration explicitly says no rewards are minted before a real deduction is filed (`src/core/main.gd:906-918`). It should remain unedited; economy hooks belong around the integration boundary, not inside `market_deduction.gd`.
10. **The fiction and props already support a salvage economy.** Mali's dialogue says Fon came for batteries and knocked a particular cadence (`src/world/merchant.gd:16`), the counter model physically includes “two spare cells” beside the tally ledger (`src/world/merchant.gd:482-492`), and the existing shop row is literally “Spare dry cells” (`src/world/merchant.gd:5-10`). The correct implementation is to make those existing objects finite and meaningful, not to invent an unrelated ammo fiction.

---

## 1. Current resource model

### 1.1 Equipment charge and shot economy

`energy` is the charge of the currently equipped tool, while `cells` stores per-tool percentages when switching (`src/core/main.gd:107-112`, `src/core/main.gd:2043-2055`). A fresh run resets the active percentage and cell map (`src/core/main.gd:933-944`). This is a battery-charge model, not an ammunition/reserve model.

Base equipment data:

| Tool | Cost per pulse | Range m | Power | Target limit | Full-cell shots | Active regen seconds per shot at class-neutral 22/s | Inactive regen seconds per shot |
|---|---:|---:|---:|---:|---:|---:|---:|
| Reel Recorder | 18 | 36 | 1.00 | 1 | 5 | 2.05 | 6.82 |
| Storm Bell | 31 | 15 | 0.76 | 4 | 3 | 3.52 | 11.74 |
| Mirror Lantern | 32 | 57 | 1.86 | 1 | 3 | 3.64 | 12.12 |
| Jade Spool | 11 | 20 | 0.62 | 1 | 9 | 1.25 | 4.17 |

Evidence: item data at `src/systems/gear.gd:3-8`; active/inactive rates at `src/systems/field_cells.gd:39-50`. The “shots” column is `floor(100 / cost)`, matching the HUD's own formula (`src/core/main.gd:2274-2280`). Regeneration seconds are `cost / (22 × rate multiplier)`.

Role modifiers already change some costs and all energy rates (`src/systems/classes.gd:7-55`, applied at `src/systems/classes.gd:76-100`):

| Signature pairing | Effective cost | Full-cell shots | Active regen seconds per shot |
|---|---:|---:|---:|
| Signal Engineer + Recorder | 14.76 | 6 | 1.37 |
| Photographer + Lantern | 32.00 | 3 | 3.20 |
| Mechanic + Bell | 31.00 | 3 | 3.69 |
| River Scout + Spool | 9.57 | 10 | 1.09 |

These numbers show why firing discipline currently has little long-term meaning: even before the free manual refit, a Scout recovers one spool shot roughly every second while that tool is active.

### 1.2 Manual refit and passive recovery

`field_cells.begin` only checks that no refit is running, the cell is not already full, and the ID is valid; it never checks or consumes a spare item (`src/systems/field_cells.gd:30-35`). `advance` freezes the current value during the 1.45 s insertion window, then returns exactly 100 (`src/systems/field_cells.gd:39-48`). Switching tools cancels the operation but also has no cost or inventory consequence (`src/systems/field_cells.gd:24-28`).

The operation is surfaced as “refit cell” in the wheel and as a touch button labelled “Recharge the active cell” (`src/core/main.gd:821-824`, `src/core/hud.gd:398-402`). The verbs are diegetic, but the mechanics are presently a free full heal for ammunition.

### 1.3 Firing path and missing fallback

The pulse path is:

1. Ignore input while the wheel/context guards are active or the tool is holstered (`src/core/main.gd:1829-1834`).
2. Resolve the class-adjusted tool spec (`src/core/main.gd:1835-1837`).
3. Handle the school receiver as a special puzzle interaction before energy is checked (`src/core/main.gd:1838-1842`).
4. Return silently if a refit is active or `energy < spec.cost` (`src/core/main.gd:1843`).
5. Subtract the percentage cost and run cooldown, sound, ring visuals, targeting, damage, or guest fire request (`src/core/main.gd:1844-1878`).

There is no `else` branch, no melee substitute, no weak pulse, and no player-facing explanation when dry. The school receiver exception proves that a zero-charge puzzle interaction can exist without breaking progression, but combat itself is hard-stopped until passive regeneration or a free refit becomes available.

### 1.4 Non-combat energy sink

The pump receiver requires at least 60 charge and then subtracts 50 (`src/core/main.gd:1569-1575`). Because passive regeneration is continuous and camp/restoration refills are free, this is a temporary gate rather than a resource allocation decision. The interaction prompt suppresses the receiver while charge is below 60 (`src/core/main.gd:1299-1306`), so the player is told to wait rather than make a meaningful expenditure choice.

---

## 2. Sources, sinks, and actual scarcity

### 2.1 Sources

| Source | Current behavior | Finite? | Evidence |
|---|---|---:|---|
| Passive active-cell recovery | `rate × .40` per second, capped at 100 | No | `src/systems/field_cells.gd:49-50` |
| Passive inactive-cell recovery | `rate × .12` per second, capped at 100 | No | `src/systems/field_cells.gd:40-43` |
| Manual refit | 1.45 s animation, then exactly 100 | No | `src/systems/field_cells.gd:30-48` |
| Camp rest | sets active `energy` to 100 | No | `src/core/main.gd:1406-1410` |
| Receiver restoration | sets active `energy` to 100 after each of four sites | No | `src/core/main.gd:1583-1588` |
| Mali “Spare dry cells” | four fragments, sets active `energy` to 100; repeatable while fragments exist | No stock limit | `src/world/merchant.gd:5-10`, `src/core/main.gd:2072-2093` |
| Field caches | XP/fragments/relics through encounter awards | No ammo payload | `src/core/main.gd:1497-1507`, `src/core/rpg.gd:73-90` |

### 2.2 Sinks

| Sink | Current behavior | Evidence |
|---|---|---|
| Tool pulse | subtracts class-adjusted percentage cost | `src/core/main.gd:1843-1846` |
| Pump receiver sync | requires 60 and subtracts 50 once per run | `src/core/main.gd:1569-1575` |

There is no scarcity loop. The player does not decide whether to carry cells, when to use a consumable, whether to spend fragments on ammunition versus gear/healing, or whether to risk melee/fallback combat. The only durable decision is which tool percentage pool to drain first, and even those pools refill while stowed.

### 2.3 Cache and salvage-opportunity inventory

Twelve cache positions are deterministic per run seed, with radius variation only (`src/core/main.gd:1173-1182`). Six even-numbered caches are sealed physical cases (`src/systems/salvage.gd:6-13`) and six are loose pickups. Completed caches are recorded in `progress.records` and cannot reward twice (`src/core/main.gd:1497-1507`). This is the best existing host-authoritative scavenging skeleton: it already has deterministic placement, one-shot persistence, co-op case locking, and tactile fiction.

In co-op, a guest cache award is appended to that guest's `awards` list while the shared `records` list prevents duplication (`src/systems/coop_game.gd:353-361`). The guest later applies the award locally as XP/fragments (`src/systems/coop_game.gd:411-420`). A finite cell payload can follow the same one-shot pattern, but reserve ownership must remain per-player rather than becoming a shared duplicable pool.

---

## 3. Persistence and migration audit

### 3.1 Existing durable keys

A run save currently writes this run-local `extra` dictionary:

- `progress`
- `position`
- `yaw`
- `hp`
- `equipped`
- `cells`
- `route_card`
- `onboarding`
- `field_holstered`
- `time`

Evidence: the exact write is `src/core/main.gd:1022-1024`. Loading reads position/hp/equipped/time and calls `cells.reset(s.get("cells",{}))` (`src/core/main.gd:1004-1014`). `cells.reset` accepts only finite numeric values for the four tool IDs and clamps them to 0..100 (`src/systems/field_cells.gd:9-16`).

The RPG wrapper uses version 1 and keeps all run-specific data in `extra` (`src/core/rpg.gd:1-4`, `src/core/rpg.gd:156-169`). Loading validates the wrapper and core RPG fields but passes `extra` through as a dictionary (`src/core/rpg.gd:179-220`). Therefore nested additive economy keys do not require a save-version bump and do not break old loaders logically, although older binaries would ignore them.

### 3.2 Migration requirement

Old saves can contain `cells` with tool percentages but no reserve inventory. If finite reserves are introduced without migration, an in-progress old expedition can become stranded with low charge in every tool and no legitimate path to ammunition except the fallback. A migration must therefore grant a small one-time reserve when the new nested reserve key is absent. It must be written on the next save so it cannot be repeatedly consumed within the same migrated expedition.

Recommended additive shape:

```text
extra.cells = {
  "recorder": 73.0,
  "bell": 100.0,
  "lantern": 100.0,
  "thread": 41.0,
  "economy_version": 1,
  "reserve": 2,
  "merchant_stock": 3,
  "scavenged": ["stash-0", ...]
}
```

The tool-percentage keys remain unchanged. `economy_version`, `reserve`, `merchant_stock`, and `scavenged` are additive. Malformed values must clamp rather than inflate: reserve and merchant stock need small integer caps; scavenged IDs must be valid stash IDs intersected with `progress.records` or trusted only after explicit validation. A missing key means legacy migration, not zero.

### 3.3 Exploit-proofing constraints

- Refit must consume the reserve when the insertion starts, not when it completes; otherwise cancel/swap becomes a free no-risk attempt. Cancellation must not refund the cell.
- Cache payload awards must key off the already persisted `progress.records` one-shot fact. Do not pay again after save/load or co-op reconnect.
- Co-op guests must not send a reserve count to the host. The host's mirrored resource state is authoritative for validating guest shots (`src/systems/coop_game.gd:425-487`).
- Merchant stock must be expedition-local and saved. Do not restock merely because the player opens the shop, reloads, or switches language.

---

## 4. Difficulty integration audit

The difficulty module is intentionally pure data and validates exact keys (`src/systems/difficulty.gd:1-3`, `src/systems/difficulty.gd:141-174`). `tests/difficulty.gd` pins the exact schema width and values, so adding economy keys would be a cross-agent schema change, not a local implementation detail. The only already-defined economy-relevant key is `energy_rate_mult`:

| Profile | `energy_rate_mult` | Current production use |
|---|---:|---|
| Story | 1.15 | none |
| Standard | 1.00 | none |
| Survival | 0.80 | none |

`regen_mult` is also defined but concerns health regeneration and is outside this economy pass. The finite implementation should wire `energy_rate_mult` to the always-available fallback/crank recovery rate or another explicitly documented power recovery mechanic. It should **not** secretly change finite ammunition inventory or loot duplication, because the schema name and validation describe rate, not quantity. Additional scarcity tuning (starting reserves, merchant stock, cache yield) should live in economy data until the difficulty schema is deliberately expanded and its exact tests are updated.

---

## 5. Co-op authority and replication audit

The co-op module's header states the intended authority boundary: a guest cannot transition story, manufacture loot, or address another guest (`src/systems/coop_game.gd:1-4`). The current implementation matches that boundary in broad strokes:

- The guest sends only direction and tool ID for a shot (`src/systems/coop_game.gd:643-645`).
- The host validates kit ownership, cooldown, refit state, charge, geometry, and then decrements its mirrored cell (`src/systems/coop_game.gd:449-487`).
- The host's world broadcast sends positions, enemy state, public progress, cache records, cache radii, districts, wave state, and per-player cosmetic signal serials; it does not replicate inventory (`src/systems/coop_game.gd:494-524`).
- The host explicitly rejects guest use of merchant, camp, and finale interactions (`src/systems/coop_game.gd:319-336`).
- Guest cache completion uses host-side one-shot records and a per-guest award list (`src/systems/coop_game.gd:353-361`).

Implications for finite resources:

1. Per-player reserve cells fit the existing architecture: the host has its own local inventory and mirrored guest inventories in `remote_charge`.
2. The network protocol does not need to broadcast reserve counts for correctness. Guest UI can track its own local reserve because the guest already decrements local charge before asking the host (`src/core/main.gd:1843-1857`), but any correction/feedback hook should tolerate host rejection.
3. Cache cell payloads must be deterministic and one-shot. A guest who opens a cache should receive the payload through the existing award path; the host should not also receive it.
4. Merchant supply is currently host-only. Making co-op guests use Mali would require a new validated purchase intent and stock ownership decision. That is an integration hook, not a safe drive-by change in this pass.

---

## 6. UI and bilingual presentation audit

Existing player-facing resource strings are bilingual by construction. Examples: touch pulse/interact labels (`src/core/hud.gd:398-402`), `Tool cell` / `ถ่านอุปกรณ์` and `Charging` / `กำลังชาร์จ` (`src/core/hud.gd:493-497`), equipment names/descriptions (`src/systems/gear.gd:3-8`), and Mali's catalog (`src/world/merchant.gd:21-26`).

However, the current UI is tuned to a regenerating percentage meter:

- visibility is driven by threat, low shots, refit, or recent spend (`src/core/hud.gd:427-455`);
- the meter label is `Signal` / `พลังคลื่น` with a 0..100 percentage (`src/core/hud.gd:485-497`);
- the equipment wheel renders per-tool percentage bars (`src/systems/gear_wheel.gd:82-88`);
- there is no dry warning, reserve count, fallback status, or “reserve consumed” feedback.

The finite pass must add reserve/fallback information additively to the status dictionary in `src/core/main.gd` and render it in `src/core/hud.gd` without replacing existing keys relied upon by tests or browser tooling.

---

## 7. Market and merchant hooks

Do not edit `src/world/market_deduction.gd`: it is explicitly a pure evidence reducer (`src/world/market_deduction.gd:1-4`) and another agent owns it. The safe hooks are outside that file:

1. **Shop row transformation at the integration boundary.** `merchant.catalog` returns immutable data rows as dictionaries (`src/world/merchant.gd:21-26`). `main._show_shop` already post-processes rows to compute `disabled` (`src/core/main.gd:2063-2070`). It can additively annotate the existing `charge` row with finite stock/reserve-aware bilingual description without touching the merchant model.
2. **Filed deduction reward hook.** `_read_market_ledger` is the point where a verified filing becomes durable (`src/core/main.gd:906-918`). A future quest/economy integrator can unlock a one-time lower-landing supply cache or a small Mali restock there. The deduction reducer itself should remain reward-free.
3. **Battery fiction hook.** Mali's battery anecdote (`src/world/merchant.gd:16`) and physical spare-cell props (`src/world/merchant.gd:482-492`) already justify finite dry-cell stock. No new art is required for v1.
4. **Physical cache hook.** Sealed/loose cache completion is already routed through `_take_salvage` and the guest award path. Cell payloads should be attached there, not in market code.

---

## 8. Implementation order implied by the evidence

### P0 — Pure finite-cell model and migration

Implement the inventory state in the cell/economy layer before changing combat. Required behaviors:

- per-tool inserted charge remains 0..100 and never passively regenerates;
- integer reserve cells have a small cap;
- starting inventory is explicit;
- manual refit consumes one reserve at start and fills the inserted cell after 1.45 s;
- cancellation never refunds;
- save/load accepts old tool-only dictionaries and migrates them once;
- malformed reserve/stock/scavenging data clamps safely.

### P1 — Firing fallback and difficulty wiring

Implement an always-available weak pulse when the inserted cell cannot pay the normal tool cost. It should have reduced range/damage/effectiveness and a cooldown long enough that it never replaces ammunition. Wire the existing `energy_rate_mult` to this fallback/crank rate: Story recovers the fallback faster, Standard is baseline, Survival slower. Do not use the multiplier to duplicate finite inventory.

### P2 — Scavenging and merchant supply

Attach deterministic one-shot dry-cell payloads to existing cache completion. Make Mali's existing “Spare dry cells” row a finite expedition stock item. Keep the purchase meaningful by letting it compete with gear and healing for fragments. Persist stock and reserve in the additive save shape.

### P3 — UI, wheel, and player feedback

Expose inserted charge shots, reserve count, fallback readiness, and refit state in Thai and English. The player should know before firing whether a shot is powered, whether a dry-trigger fallback occurred, and how many refits remain. Keep existing keys (`energy`, `max_energy`, `cell_shots`, `cell_capacity`, `cell_refitting`) for compatibility and add new keys rather than renaming.

### P4 — Co-op reconciliation

Use the same finite model in host-side `remote_charge`. Deterministic cache awards must update the correct owner's mirrored reserve. Do not broadcast or trust client-supplied reserve counts. Document merchant access as a remaining co-op hook unless a validated purchase intent is implemented.

### P5 — Tests

Required coverage:

- no passive regeneration in solo or host-mirrored cells;
- exact finite reserve consumption, completion, cancellation, and no-refund behavior;
- old-save migration and corrupt-save sanitization;
- dry fallback fires at reduced effect and cannot hard-lock progression;
- scavenging is deterministic and one-shot across save/load;
- merchant finite stock persists and cannot be bought past zero;
- difficulty `energy_rate_mult` produces ordered Story/Standard/Survival fallback recovery;
- host rejects guest refit/fire when the mirrored finite inventory cannot pay;
- existing integration, gear wheel, expedition, and field-site tests remain green.

---

## 9. Audit evidence validation

The citations in this report were machine-checked against the pre-implementation working tree with a line-oriented Python verifier before implementation. The verifier checked 101 citation uses (69 unique file/range anchors): every cited file existed, every range was inside the file, and every unique anchor contained its cited evidence strings. Result: 69 semantic citation checks, 0 failures. It did not execute the game and is not a substitute for the runtime tests listed above.
