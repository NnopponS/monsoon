# Audit Archive

Combined project reference. Sections preserve the former document content; original split files were consolidated to reduce documentation drift.

---

## Former `audit-combat.md`

# MONSOON combat audit

Audit snapshot: evidence was collected on 2026-12-08. This was a read-only audit; the only file written by this audit is this report. Unless a section explicitly says “concurrent” or “at finalization,” line citations refer to the committed pre-implementation baseline at finalization. Combat implementation files appearing concurrently are annotated in section 7 rather than treated as part of the audited baseline.

## Executive findings

1. **The codebase has six numeric enemy forms total, not six regular species plus a separate boss.** `kind` is clamped to `0..5`, and the six titles are Splice moth, Reel skater, Carrier shell, The dead channel, Dial sentinel, and Flood ribbon (`src/core/echo.gd:24`, `src/core/echo.gd:91-95`). The Dead Channel (`kind == 3`) is both the finale boss and a high-tier enemy in four side sites. If the mission literally expects six non-boss species plus a boss, one regular species is missing from the current game.
2. **The automatic 10-HP kill heal is one unconditional line in the shared defeat path:** `hp = minf(hp+10, max_hp)` at `src/core/main.gd:1786`. Every normal, boss, side-site, and Far Shore kill routed through `_defeated` receives it; it is not difficulty-aware.
3. **The combat core already has a strong readable foundation:** committed telegraph geometry, one-hit-per-attack state, a Sentinel timing counter, and a two-phase boss transition. Those are assets to preserve, not evidence that a rewrite is needed (`src/core/echo.gd:388-468`, `src/core/echo.gd:122-153`, `src/core/echo.gd:314-324`).
4. **There is no difficulty system.** Enemy HP/speed/damage/cooldowns are hardcoded in `echo.gd`; RPG stats and class modifiers affect only the player (`src/core/echo.gd:95`, `src/core/echo.gd:221`, `src/core/echo.gd:467`, `src/core/echo.gd:482-483`; `src/core/rpg.gd:118-125`; `src/systems/classes.gd:76-86`). `docs/STATUS.md:63-69` tracks the mission items and their implementation status.
5. **Group coordination is emergent only.** Enemies do not collide with one another (`src/core/echo.gd:78-89`), use direct steering rather than navigation (`src/core/echo.gd:217-235`, `src/core/echo.gd:269-270`), and have no shared attack tokens, role assignments, focus-fire protection, or squad positions. The one deliberate stagger is localized to the Far Shore trial (`src/systems/field_ambush.gd:95-97`).
6. **The boss currently has two phases, but phase two is primarily the same two attacks with larger/faster parameters.** There is a safe transition pose, yet no positive damage vulnerability, no third distinct pattern set, and no environmental interaction (`src/core/echo.gd:20-22`, `src/core/echo.gd:326-348`, `src/core/echo.gd:388-430`, `src/core/echo.gd:470-484`).
7. **Incidental integration defect found during the audit, now repaired in the working tree:** the audit snapshot had `_pulse`/dash calls to a missing `player.rumble`, which put a runtime error directly on the combat input path. The current tree implements the helper at `src/core/player.gd:42-50`, while the calls remain at `src/core/main.gd:152` and `src/core/main.gd:1828`. Keep the pulse smoke check as a permanent acceptance gate, but do not count this repair as combat redesign work.

---

## 1. Shared combat model

### 1.1 Stats and scaling

Enemy health is assigned in `setup` from base HP plus strength scaling. Regular forms gain 8 HP per strength step and the Dead Channel gains 12, both capped at `strength - 1 == 20`; the Dead Channel is additionally multiplied by party-size factors `[1.00, 1.38, 1.72, 2.00]` (`src/core/echo.gd:91-100`, factors at `src/core/echo.gd:20-22`).

| Kind | Title | Base HP | HP scaling | Base speed | Speed scaling | Base damage | Damage scaling |
|---:|---|---:|---|---:|---|---:|---|
| 0 | Splice moth | 27 | `+8 × min(strength-1,20)` | 3.45 | `+min(1.15, 0.11 × (strength-1))` | 6 | `+min(12, 1.2 × (strength-1))` |
| 1 | Reel skater | 33 | same | 2.45 | same | 8 | same |
| 2 | Carrier shell | 53 | same | 2.15 | same | 11 | same |
| 3 | The dead channel | 112 | `+12 × min(strength-1,20)`, then party multiplier | 3.15 | same | 14 | same, plus +2 in charged phase |
| 4 | Dial sentinel | 44 | regular +8 formula | 2.65 | regular formula | 10 | regular formula |
| 5 | Flood ribbon | 39 | regular +8 formula | 4.15 | regular formula | 8 | regular formula |

Evidence: HP table at `src/core/echo.gd:95`, speed table at `src/core/echo.gd:221`, damage table at `src/core/echo.gd:464-468`, party HP scaling at `src/core/echo.gd:96-100`. Tests explicitly pin solo/party boss HP `[136,188,234,272,272]` and verify that party size does not increase damage (`tests/echo_finale.gd:201-225`).

### 1.2 State machine and hit resolution

The AI has four synchronized states: `SEEK`, `WARN`, `DIVE`, `REST` (`src/core/echo.gd:12-14`).

- In `SEEK`, the enemy selects an attack, computes its reach, steers toward/around the target, and starts `WARN` only when `_delay <= 0`, the target is inside reach, and `_clear_line()` succeeds (`src/core/echo.gd:217-237`).
- `WARN` commits the attack. Dash patterns enter `DIVE`; non-dash patterns hit once at wind-up end if the target remains inside the locked shape and line of sight remains clear (`src/core/echo.gd:238-248`).
- `DIVE` moves along the committed `_aim`; wall contact, spending the hit, completing the lane, or timeout ends the attack (`src/core/echo.gd:249-257`).
- `REST` returns to `SEEK` when `_clock` expires (`src/core/echo.gd:258-261`).
- `_spent` prevents multiple damage instances from one attack, and damage is emitted through the `strike` signal (`src/core/echo.gd:464-468`).
- `_finish_attack` hides the marker, enters `REST`, sets a species-specific rest `_clock` and attack-gate `_delay`, and flips the future orbit side (`src/core/echo.gd:470-484`). The `_delay` is measured from attack end; because it is longer than `_clock`, enemies can move for a while before they are allowed to wind up again.

Telegraphs are world-locked at `_begin_warn`: direction is captured in `_aim`, origin is the caster except for Reel Mark (which locks the target position), and shape/extent/clock are assigned before `apply_warning` (`src/core/echo.gd:388-429`). The hit tests exactly match the normalized lane, fan, annulus, or circle geometry (`src/core/echo.gd:443-457`). Dash contact additionally requires the runner to have reached the target horizontally (`src/core/echo.gd:459-462`).

The warning meshes are deliberately redundant with color: lane chevrons, fan ribs, and an unpainted safe inner disk for annuli (`src/core/echo.gd:516-568`). The lens and side charge tabs turn on during warning (`src/core/echo.gd:1066-1070`, animation at `src/core/echo.gd:1421-1429`). There is, however, no temporal fill/countdown in the floor geometry; the player must infer remaining time from the fixed wind-up and body motion.

### 1.3 Line of sight, steering, and pathfinding

There is no navigation mesh or path solver. Movement is direct heading plus a tangent/weave term; hitting a wall in `SEEK` starts a short `_detour` along the tangent (`src/core/echo.gd:217-235`, `src/core/echo.gd:269-270`). `_clear_line` is a chest-height ray that treats only the target or its child as a valid intervening collider (`src/core/echo.gd:359-365`).

Enemies use collision layer 2 and mask 1 (`src/core/echo.gd:78-89`). Consequently they do not collide with other layer-2 enemies. There is also no soft separation force, so independent pursuit can stack several attackers in the same lane.

Wake logic uses a 52 m base radius with a 14 m hysteresis once awake. Ordinary district patrols can be recalled home without healing when abandoned; the boss, room actors, finale waves, and the Far Shore trial are excluded (`src/core/echo.gd:26-28`, `src/core/echo.gd:155-176`). The regression tests intentionally pin this behavior (`tests/echo_finale.gd:91-185`).

### 1.4 Player offense, defense, and movement

- Pulse input is emitted from mouse/controller/InputMap paths in `src/core/player.gd:157-168` and `src/core/player.gd:203-218`.
- `_pulse` checks screen/cooldown/refit/energy, spends the tool cost, computes cooldown, then selects targets by range, aim cone, and occlusion ray. Hits deal `stats.damage × tool.power` (`src/core/main.gd:1810-1852`).
- Tool costs/ranges/cones/powers/target limits are defined in `src/systems/gear.gd:3-8`; class modifications are applied in `src/systems/classes.gd:90-100`.

  | Tool | Cost | Range m | Aim cosine | Power | Cooldown factor | Target limit |
  |---|---:|---:|---:|---:|---:|---:|
  | Reel Recorder | 18 | 36 | .92 | 1.00 | 1.00 | 1 |
  | Storm Bell | 31 | 15 | .65 | .76 | 1.25 | 4 |
  | Mirror Lantern | 32 | 57 | .972 | 1.86 | 1.60 | 1 |
  | Jade Spool | 11 | 20 | .87 | .62 | .64 | 1 |

- Base RPG stats before role modifiers are 100 HP, 20 damage, 6.0 speed, 2.0 s dash cooldown, 0.65 s pulse cooldown, zero regen, zero ward, and 24 m scan radius (`src/core/rpg.gd:118-125`). Role modifiers are exact rather than difficulty-dependent (`src/systems/classes.gd:7-56`, application at `src/systems/classes.gd:76-86`):

  | Role | HP delta | Speed × | Damage × | Armor + | Regen + | Dash × | Energy rate | Signature-tool modification |
  |---|---:|---:|---:|---:|---:|---:|---:|---|
  | Signal Engineer | 0 | 1.00 | 1.20 | 0 | .20 | 1.00 | 27 | Recorder cost ×.82, range ×1.16 |
  | Photographer | +4 | 1.00 | 1.03 | .04 | .24 | .92 | 25 | Lantern range ×1.18, power ×1.07, aim −.009 |
  | Mechanic | +24 | .90 | .96 | .15 | .45 | 1.09 | 21 | Bell range ×1.14, cooldown factor ×.94, +1 target |
  | River Scout | −16 | 1.18 | .94 | 0 | .10 | .66 | 22 | Thread cost ×.87, cooldown factor ×.86 |

  At zero skills/relics, single-target damage per hit is therefore 24.0 for the Engineer recorder, about 41.0 for the Photographer lantern, 14.6 per target for the Mechanic bell, and 11.7 for the Scout thread. Signature ranges become 41.76 m for the Engineer recorder and 67.26 m for the Photographer lantern. Against strength-1 kinds 0/1/2/4/5, zero-progression hits-to-kill are therefore Engineer [2,2,3,2,2] and Photographer [1,1,2,2,1], before cooldown or energy constraints. Also note that the Mechanic's ×.90 nominal speed is mostly erased at baseline because `_apply_stats` clamps the result to at least 6.0 (`src/core/main.gd:2092-2096`).
- Incoming damage is reduced multiplicatively by `ward` but always costs at least 1 HP; there is no invulnerability window, hit-stun protection, or simultaneous-hit compression (`src/core/main.gd:1799-1808`).
- Passive regeneration is continuous whenever `regen` is nonzero (`src/core/main.gd:2302`). `mend`, relics, armor, max HP, damage, speed, and cooldown progression are fixed RPG stats (`src/core/rpg.gd:118-125`) and class modifiers (`src/systems/classes.gd:76-86`).
- The player moves at `player.speed` with acceleration and can dash at `2.4×` speed for 0.23 s (`src/core/player.gd:105-117`, `src/core/player.gd:233-241`). `_apply_stats` clamps speed to at least 6.0 (`src/core/main.gd:2092-2096`). Because regular enemies move at roughly 2.15-4.15 plus at most 1.15 from strength (`src/core/echo.gd:221`), open-field kiting is heavily favored.
- Induction cells are not a long-term finite resource. Active cells recover at `rate × 0.40` per second, inactive cells at `rate × 0.12`, and a 1.45 s manual refit refills the active cell to 100 (`src/systems/field_cells.gd:30-50`; passive advance is wired at `src/core/main.gd:2296-2302`). This is relevant because firing discipline currently carries little long-term cost.
- Co-op host-side guest shots use a fixed base damage of 20 times role/tool modifiers rather than the full RPG-stat damage path used by the host (`src/systems/coop_game.gd:449-487`). Separately, `remote_hurt` mirrors guest HP using only base role armor (`_role(row.role).armor`), while the guest's own `_damage` uses full `game_stats.ward`, including skill/relic modifiers (`src/systems/coop_game.gd:657-669`, `src/core/main.gd:1799-1802`). Those parallel calculations can diverge and must be reconciled before difficulty scaling is added.
- **Range mismatch:** regular enemies cannot begin attacks beyond 9.65 m (the Reel skater reach at `src/core/echo.gd:339-348`), while player tools reach 15, 20, 36, or 57 m depending on equipment (`src/systems/gear.gd:3-8`). Enemy ranged pressure is an instantaneous shape test after a lock-on telegraph, not a projectile, persistent zone, or area-denial attack (`src/core/echo.gd:238-248`). Combined with the speed mismatch, this makes open-field retreat an unusually dominant strategy.

---

## 2. Exact archetype inventory

### 2.1 Splice moth (`kind 0`)

- **Stats:** 27 base HP, 3.45 base speed, 6 base damage; scaling table above (`src/core/echo.gd:95`, `src/core/echo.gd:221`, `src/core/echo.gd:467`).
- **Attack:** always `MOTH_DART` (`src/core/echo.gd:326-329`). Reach 5.45 (`src/core/echo.gd:339-342`). It is a dash pattern (`src/core/echo.gd:350-357`) with default dash speed 10.5.
- **Telegraph:** lane; half-width 0.90, warning 0.76 s. Lane length is target distance +0.28 clamped to 1.65..reach+0.48, with an extra 0.80 m elastic tip in the hit extent (`src/core/echo.gd:405-412`, `src/core/echo.gd:23`).
- **Movement:** fastest generic weaving pursuit; generic heading plus sinusoidal tangent amplitude 0.27 (`src/core/echo.gd:230-231`).
- **Recovery/cadence:** rest 0.78 s; next-attack gate 2.12 s (`src/core/echo.gd:482-483`).
- **Counterplay:** committed lane can be sidestepped. It has no active interrupt beyond normal damage; `_impact` is cosmetic (`src/core/echo.gd:122-138`, `src/core/echo.gd:1425-1428`).

### 2.2 Reel skater (`kind 1`)

- **Stats:** 33 base HP, 2.45 base speed, 8 base damage.
- **Attack:** always `REEL_MARK` (`src/core/echo.gd:326-330`). Reach 9.65 (`src/core/echo.gd:339-343`).
- **Telegraph:** target-centered circle, radius 1.55, warning 1.16 s. The origin is locked to the target position when the warning begins (`src/core/echo.gd:370-372`, `src/core/echo.gd:400`, `src/core/echo.gd:413-414`).
- **Movement:** inside 10.5 m it orbits while trying to hold roughly 6.8 m range (`src/core/echo.gd:228-229`). This is the main existing ranged-pressure positioning behavior.
- **Recovery/cadence:** rest 0.71 s; next-attack gate 2.35 s (`src/core/echo.gd:482-483`).
- **Counterplay:** move out of the locked circle or break line of sight. No projectile or persistent zone exists; damage is evaluated only at wind-up end (`src/core/echo.gd:246-248`).

### 2.3 Carrier shell (`kind 2`)

- **Stats:** 53 base HP, 2.15 base speed, 11 base damage.
- **Attack:** always `SHELL_WAVE` (`src/core/echo.gd:326-330`). Reach 3.80 (`src/core/echo.gd:339-344`).
- **Telegraph:** self-centered circle radius 3.95, warning 1.27 s (`src/core/echo.gd:370-374`, `src/core/echo.gd:415-416`).
- **Movement:** slow direct/generic pursuit with only 0.08 tangent weave (`src/core/echo.gd:230-231`).
- **Recovery/cadence:** rest 1.03 s; next-attack gate 2.66 s (`src/core/echo.gd:482-483`).
- **Counterplay:** stay outside the short radius, use vertical/obstacle line-of-sight play, or punish the long recovery. There is no armor/vector interaction: player pulses do full normal damage at all times.

### 2.4 The dead channel (`kind 3`, current boss form)

- **Stats:** 112 base HP +12 per strength step, then party scaling. Finale setup uses strength 3 and passes party size; ordinary side-site use does not pass party size and therefore defaults to solo scaling (`src/core/main.gd:1760-1768`, `src/core/main.gd:1933`). Base speed 3.15; base damage 14 plus strength scaling, plus +2 when `_charged_phase` is true (`src/core/echo.gd:464-468`).
- **Attack selection:** phase one alternates ring/rush. Phase two uses ring → rush → rush because `_choose_attack` returns ring when `_cycle % 3 == 0` (`src/core/echo.gd:326-337`). The regression test pins that cadence (`tests/echo_finale.gd:270-278`).
- **Reach:** ring 4.80 in phase one and 5.65 in phase two; rush 6.45 in phase one and 7.20 in phase two (`src/core/echo.gd:339-348`).
- **Ring:** annulus radius 5.0/6.20, warning 1.24/1.34 s. The inner safe radius is 46% of the outer radius (`src/core/echo.gd:370-376`, `src/core/echo.gd:424-426`, `src/core/echo.gd:453-456`).
- **Rush:** lane half-width 1.16/1.40, warning 0.93/1.10 s, dash speed 11.8/14.0 (`src/core/echo.gd:405-412`, `src/core/echo.gd:353-357`).
- **Recovery/cadence:** rest 1.25/1.18 s; next-attack gate 1.91/1.72 s (`src/core/echo.gd:474-480`).
- **Phase transition:** at or below 55% HP, but only between attacks or while seeking/resting. The transition resets `_cycle`, forces `REST` for at least 1.85 s, hides the warning/charge visuals, delays the next attack by another 0.25 s, and emits `boss_phase_changed` (`src/core/echo.gd:20-22`, `src/core/echo.gd:211-212`, `src/core/echo.gd:314-324`, `src/core/echo.gd:479-480`).
- **Vulnerability reality:** the transition is safe from boss attacks and the boss can be damaged, but damage is not increased. The test explicitly verifies that a 4-point hit removes exactly 4 HP during the phase breath (`tests/echo_finale.gd:247-250`). The comment at `src/core/echo.gd:6-7` also warns that other yard enemies remain active during this “safe” window.
- **Presentation:** rest/exposure uses a green-blue bead and lowered pose (`src/core/echo.gd:1455-1474`). Ring/rush audio cues are emitted at `src/core/echo.gd:429` and connected for the finale boss at `src/core/main.gd:1765-1767`.

### 2.5 Dial sentinel (`kind 4`)

- **Stats:** 44 base HP, 2.65 base speed, 10 base damage.
- **Attack:** always `DIAL_BEAM` (`src/core/echo.gd:326-331`). Reach 8.90 (`src/core/echo.gd:339-345`).
- **Telegraph:** lane half-width 0.91, length 9.25, warning 1.48 s (`src/core/echo.gd:417-420`).
- **Movement:** orbiting keeper behavior: strong tangential component plus inward/outward correction around a 7.1 m preferred range (`src/core/echo.gd:223-224`).
- **Counter mechanic:** during the final 0.62 s of beam warning, `sentinel_beat() == 1`; the white latch ring appears and a `switch` cue is emitted. A non-lethal hit in that window finishes the attack without a strike, sets broken rest to 1.38 s, delays the next attack further, emits `cassette`, and shows the slumped broken pose (`src/core/echo.gd:16-17`, `src/core/echo.gd:122-138`, `src/core/echo.gd:208-210`, `src/core/echo.gd:278-297`).
- **Recovery/cadence:** normal rest 0.89 s; next-attack gate 2.47 s. Broken rest is 1.38 s and the next gate is at least 1.83 s from the break (`src/core/echo.gd:131-136`, `src/core/echo.gd:482-483`).
- **Counterplay evidence:** tests pin early-shot failure, sidestep independence, exact latch timing, no stun-chain, unbroken-beam damage, and cosmetic replication (`tests/sentinel_counter.gd:34-87`).

### 2.6 Flood ribbon (`kind 5`)

- **Stats:** 39 base HP, 4.15 base speed, 8 base damage.
- **Attack alternation:** even cycles use `FLOOD_DART`, odd cycles use `FLOOD_FAN` (`src/core/echo.gd:326-332`). The opener is therefore dart; tests pin the alternation (`tests/echo_finale.gd:208-217`).
- **Dart:** reach 4.40, lane half-width 0.72, warning 0.77 s, dash speed 12.70 (`src/core/echo.gd:339-347`, `src/core/echo.gd:353-356`, `src/core/echo.gd:405-412`).
- **Fan:** reach 3.25, radius 3.65, half-angle `FAN_HALF = 0.96` rad (about 55°), warning 0.91 s (`src/core/echo.gd:18`, `src/core/echo.gd:339-346`, `src/core/echo.gd:370-375`, `src/core/echo.gd:421-423`, `src/core/echo.gd:451-452`).
- **Movement:** fastest enemy. Inside 8.5 m it uses a strong orbit (`tangent × .71`) with approach weight .65 when fan is next and .39 when dart is next (`src/core/echo.gd:225-227`).
- **Recovery/cadence:** rest 0.68 s; next-attack gate 2.27 s (`src/core/echo.gd:482-483`).
- **Counterplay:** high mobility but short range; both attacks are committed and single-hit. No active interrupt exists.

### 2.7 Cross-archetype counterplay gap

`Echo.hit` subtracts health and starts only a 0.18 s visual impact for all forms. The sole non-lethal mechanical branch is the Dial Sentinel latch break; no other species is slowed, interrupted, exposed, or disarmed by a well-timed pulse (`src/core/echo.gd:122-138`). Consequently, outside the Sentinel encounter, the dominant input is usually “shoot on cooldown while moving out of the shape,” not a species-specific timing decision. This is the main regular-combat counterplay gap even though the underlying dodge geometry is honest.

---

## 3. Encounter wiring inventory

### 3.1 Main receiver encounters and finale

The six landmark anchors are in `src/core/main.gd:34-39`. District patrols spawn once when the player comes within 26 m of an incomplete receiver: 2 enemies at market/school, 3 at pump/tower (`src/core/main.gd:2318-2322`). Receiver defense packs are spawned after the investigation is solved (`src/core/main.gd:1555-1561`).

`_spawn_pack`:

- places enemies radially around the receiver at radius 6.5 plus a random 0-2 m (`src/core/main.gd:1747-1754`);
- connects every enemy to the shared `_defeated` and `_enemy_hit` handlers (`src/core/main.gd:1758-1759`);
- makes finale wave 3 index 0 the boss, tower index 0 a Sentinel, pump index 0 a Ribbon, and all other forms random among kinds 0-2 (`src/core/main.gd:1760-1768`);
- uses strength 3 for the boss, 2 for tower/finale enemies, 1 otherwise (`src/core/main.gd:1768`).

The only normal-pack timing variation is incidental: Echo setup derives `_phase` from home coordinates and sets an initial `_delay` of 0.45-0.89 s (`src/core/echo.gd:114-117`). It is not role-aware, target-aware, or squad-coordinated.

The finale starts only after all four signals are restored. Waves contain 3, 4, and 5 enemies respectively; wave 3 therefore contains the boss plus four regular enemies under current rules (`src/core/main.gd:1727-1740`, `src/core/main.gd:1760-1768`). This many simultaneous regular attackers directly conflicts with the mission demand for readable boss patterns.

### 3.2 Twenty authored side sites

`areas.gd` defines twenty sites (`src/core/areas.gd:6-27`). Their combat compositions are:

| Wing / lines | Site | Objective type | Tier | Foes by kind | Hold |
|---|---|---:|---:|---|---:|
| market, `areas.gd:7-11` | icehouse | sequence | 1 | [0] | 0 |
|  | looms | collect | 2 | [0,1] | 0 |
|  | kiln | defend | 3 | [1,0,0] | 12 |
|  | weighhouse | sequence | 4 | [1,2,0] | 0 |
|  | shadow | purge | 5 | [0,1,2,3] | 0 |
| school, `areas.gd:12-16` | rainlab | collect | 1 | [0,1] | 0 |
|  | observatory | sequence | 2 | [1,0] | 0 |
|  | botany | defend | 3 | [0,2,1] | 14 |
|  | typeset | collect | 4 | [2,0,1,0] | 0 |
|  | masks | purge | 5 | [2,1,0,3] | 0 |
| pump, `areas.gd:17-21` | sluice | sequence | 1 | [1,1] | 0 |
|  | pots | collect | 2 | [0,1,2] | 0 |
|  | paddy | defend | 3 | [2,1,1] | 15 |
|  | mill | sequence | 4 | [2,1,2,0] | 0 |
|  | boatyard | purge | 5 | [1,2,1,3] | 0 |
| tower, `areas.gd:22-26` | kites | collect | 1 | [0,0] | 0 |
|  | battery | sequence | 2 | [1,2] | 0 |
|  | gong | defend | 3 | [2,0,2] | 16 |
|  | relay | collect | 4 | [1,2,0,1] | 0 |
|  | antenna | purge | 5 | [0,2,2,3] | 0 |

Across these 59 side-site enemies, the raw counts are kind 0 ×19, kind 1 ×20, kind 2 ×16, kind 3 ×4. No side site uses kind 4 or 5. The four kind-3 appearances are full Dead Channel actors, including the 55% phase transition, but `_begin_area` does not connect boss audio signals or pass a party size (`src/core/main.gd:1908-1934`). Because side sites use tier as strength, these are strength-5 Dead Channels: 160 HP and 18.8 uncharged damage before multiplication/armor, versus the strength-3 finale boss at 136 solo HP and 16.4 uncharged damage before party HP scaling. That inversion further weakens the finale boss's uniqueness.

Side-site spawning is a fixed 5 m ring around the site center, not per-archetype placement (`src/core/main.gd:1920-1934`). Progress requires all listed kills plus kind-specific objective completion (`src/core/areas.gd:74-97`). Defend progress accumulates merely while the player is within 7 m of the site anchor (`src/core/main.gd:2292-2295`). The construction path creates visual site meshes and rings but no collision shapes in `areas.gd` (`src/core/areas.gd:118-136`; grep found no `CollisionShape3D` or `StaticBody3D` in that file), so side-site set dressing currently provides little physical cover or environmental counterplay.

`tests/field_sites.gd:26-50` verifies that each of the twenty sites spawns its authored foe list and can be completed; it does not verify combat quality, spacing, or difficulty.

### 3.3 Far Shore overload trial

The optional pump trial has two authored waves: `[0,0,1]` and `[5,0,1]` at fixed positions (`src/systems/field_ambush.gd:9-13`). It is solo-only, aborted without rewards if the player leaves the 27 m yard, and gives a 26-charge refund between waves (`src/systems/field_ambush.gd:34-47`, `src/systems/field_ambush.gd:52-82`).

This is the only encounter with explicit attack stagger: `foe._delay = .12 + .34 × index` (`src/systems/field_ambush.gd:95-97`). It also has a wave breather of 0.85 s (`src/systems/field_ambush.gd:71-73`). The test suite treats movement through the authored yard, held-pulse repetition, wave spacing, tool swapping, completion persistence, and abort-without-award as intended behavior (`tests/field_ambush.gd:53-97`). This is the best existing prototype for group coordination, but it is local and hardcoded.

### 3.4 Encounter audio/readability support

The encounter-specific audio set contains only `signal_cast`, `signal_hit`, and `threat_scrape` (`src/systems/atmosphere.gd:8`; documented in `docs/PRODUCTION_GUIDE.md:5-10`). Boss cue keys are registered in the general `FIELD_KEYS` list (`src/systems/atmosphere.gd:13`) and are connected only for the finale boss (`src/core/main.gd:1765-1767`). Sentinels get directional cues in main packs (`src/core/main.gd:1763-1764` in the current tree); `_begin_area` also contains Sentinel cue wiring, but it is currently dormant because no authored side site uses kind 4 (`src/core/main.gd:1931-1933`, compositions at `src/core/areas.gd:6-26`). Regular moth/skater/shell/ribbon attacks have no unique audio telegraph.

The audio test validates clip duration, captions, stereo directionality, falloff, and accessibility events (`tests/encounter_audio.gd:41-64`). It does not validate gameplay timing or species-specific attack cues.

---

## 4. The automatic 10-HP kill heal

### Exact implementation

`src/core/main.gd:1777-1793` is the shared defeat handler. In order, it:

1. rejects invalid or already-marked enemies (`1778-1779`);
2. advances side-site kill progress (`1780-1781`);
3. awards XP/fragments/relics through `rpg.award_encounter` (`1783`; implementation at `src/core/rpg.gd:73-90`);
4. sends nearby co-op XP notices (`1784`; implementation at `src/systems/coop_game.gd:671-675`);
5. recomputes player stats (`1785`);
6. **heals exactly 10 HP at `1786`**;
7. counts down finale waves (`1787-1791`);
8. plays audio and updates the HUD (`1792-1793`).

The enemy-side `defeated` signal is emitted once, after health reaches zero and collision/physics are disabled (`src/core/echo.gd:139-153`). Every production spawn path connects to this handler: normal/finale packs at `src/core/main.gd:1758`, side sites at `src/core/main.gd:1929`, and Far Shore at `src/systems/field_ambush.gd:92-93`.

### What depends on it

Nothing depends on the healing itself as a progression signal. It is independent of XP, fragments, relics, site completion, finale wave advancement, and audio/HUD updates. The same function must remain; only the heal expression should become difficulty-aware or be removed.

Important adjacent healing sources remain available and are more decision-driven:

- shelter rest fills HP and energy (`src/core/main.gd:1387-1390`);
- receiver restoration grants +42 HP and full energy (`src/core/main.gd:1564-1568`);
- Mali sells a +60 HP heal for fragments (`src/core/main.gd:2066-2067`; catalog entry at `src/world/merchant.gd:5-7`);
- skill purchase currently grants an incidental +8 HP regardless of skill (`src/core/main.gd:523-527`);
- `mend`, relics, and class passives provide continuous regeneration (`src/core/rpg.gd:118-125`, `src/core/main.gd:2302`).

No test directly asserts the +10 kill heal. `tests/field_sites.gd:38-49` and `tests/expedition.gd:57-60` kill enemies through the real path but make no HP assertion, so removing the heal should not require weakening their intended contracts. New tests should still be added because those integration paths can currently mask damage taken before kills.

Co-op is inconsistent: the heal affects only the host player's `hp` in `_defeated`; guests receive only XP notices from `coop.reward` (`src/systems/coop_game.gd:671-675`). Thus the current mechanic is not even a party-wide rule.

---

## 5. Boss phase structure vs. mission requirement

### What exists

- Two numeric phases with a 55% threshold (`src/core/echo.gd:20`, `src/core/echo.gd:298-324`).
- A safe, non-canceling transition that waits until the current attack resolves (`src/core/echo.gd:211-212`, `src/core/echo.gd:479-480`; tested at `tests/echo_finale.gd:233-246`).
- Distinct numerical escalation: larger ring, wider/faster rush, slightly shorter recovery (`src/core/echo.gd:339-348`, `src/core/echo.gd:353-357`, `src/core/echo.gd:405-426`, `src/core/echo.gd:474-480`).
- A readable scripted cadence in phase two: ring → rush → rush (`tests/echo_finale.gd:270-278`).
- Replicated phase/warning state for co-op guests (`src/systems/coop_game.gd:502-524`, `src/systems/coop_game.gd:610-625`).

### What is missing

| Mission requirement | Current gap |
|---|---|
| Distinct boss phases | Two phases exist, but both use the same two attacks. Phase two is an intensified version, not a distinct moveset. There is no phase three. `apply_boss_phase` and co-op replication also clamp phases to 1..2 (`src/core/echo.gd:309-312`, `src/systems/coop_game.gd:610-614`). |
| Readable attack patterns | Geometry is honest, but wave 3 adds four regular enemies to the boss (`src/core/main.gd:1727-1740`, `src/core/main.gd:1760-1768`), making the pattern hard to read. Regular enemies have no unique attack audio. There is no temporal countdown in floor telegraphs. |
| Vulnerability windows | The transition is safe but not mechanically rewarding beyond normal damage; ordinary post-attack recovery is also just a firing window. No damage multiplier, counter state, or script-completion exposure exists (`tests/echo_finale.gd:247-266`). |
| Environmental interaction | `DIVE` already stops on wall contact (`src/core/echo.gd:249-257`) but treats it as an ordinary attack end. No stagger, destructible object, conductive water, arena trigger, or positional punishment exists. The finale dressing has tall posts, lamps, pavilion geometry, and runoff visuals (`src/core/world.gd:998-1024`), but `_finale` does not call `_collider`; those arena objects are visual rather than local rush-breaking colliders. The world does support collision volumes elsewhere (`src/core/world.gd:225-231`). |
| Difficulty profiles | None. Boss HP is scaled only by party size; damage intentionally does not scale (`tests/echo_finale.gd:219-225`). |
| Decision-making rather than damage spikes | The player's normal movement outruns every enemy's normal pursuit speed, while uncoordinated simultaneous enemy attacks can still create spike damage. There is no multi-hit compression (`src/core/main.gd:1799-1808`) and no attack-slot director. |

---

## 6. Concrete redesign proposal

### 6.1 Design principles

1. Preserve the already-honest telegraph/hit geometry and the Sentinel latch mechanic.
2. Make difficulty a declarative ruleset, not a collection of hidden conditional edits.
3. Increase pressure through positioning, sequencing, resource choices, and vulnerability decisions—not through large HP sponges or lethal damage jumps.
4. Keep Standard numerically identical to the current baseline wherever possible so regressions are measurable.
5. Implement in small, independently testable units. Do not add a seventh species until the combat director, difficulty profiles, and boss structure are stable.

### 6.2 Difficulty profile structure

Add a pure `src/systems/difficulty.gd` with stable IDs `story`, `standard`, and `survival`. Standard is the default for old saves. Store the chosen ID in the expedition/run state (`progress["difficulty"]`), because combat balance is part of a run; the title/pause setting should affect the next expedition rather than silently rewriting an active one. In co-op the host profile is authoritative and is broadcast to guests.

Exact proposed schema and values:

```gdscript
const PROFILES := {
  "story": {
    "enemy_hp_mult": 0.85,
    "enemy_damage_mult": 0.65,
    "enemy_speed_mult": 0.92,
    "telegraph_mult": 1.25,
    "recovery_mult": 1.20,
    "initial_delay_mult": 1.25,
    "wake_distance_mult": 0.85,
    "attack_budget_total": 1,
    "attack_budget_melee": 1,
    "attack_budget_ranged": 1,
    "min_attack_gap": 0.85,
    "flank_angle_deg": 30.0,
    "ranged_delay_mult": 1.20,
    "kill_heal": 10.0,
    "regen_mult": 1.25,
    "energy_rate_mult": 1.15,
    "overlap_grace_seconds": 0.45,
    "overlap_damage_mult": 0.35,
    "counter_recovery_bonus": 0.45,
    "boss_hp_mult": 0.90,
    "boss_damage_mult": 0.70,
    "boss_script_time_mult": 1.15,
    "boss_adds_cap": 0,
    "vulnerability_damage_mult": 1.35,
    "vulnerability_seconds": 1.60,
    "environmental_stagger_seconds": 2.00,
    "environmental_damage_mult": 1.60
  },
  "standard": {
    "enemy_hp_mult": 1.00,
    "enemy_damage_mult": 1.00,
    "enemy_speed_mult": 1.00,
    "telegraph_mult": 1.00,
    "recovery_mult": 1.00,
    "initial_delay_mult": 1.00,
    "wake_distance_mult": 1.00,
    "attack_budget_total": 2,
    "attack_budget_melee": 1,
    "attack_budget_ranged": 1,
    "min_attack_gap": 0.45,
    "flank_angle_deg": 45.0,
    "ranged_delay_mult": 1.00,
    "kill_heal": 0.0,
    "regen_mult": 1.00,
    "energy_rate_mult": 1.00,
    "overlap_grace_seconds": 0.30,
    "overlap_damage_mult": 0.50,
    "counter_recovery_bonus": 0.35,
    "boss_hp_mult": 1.00,
    "boss_damage_mult": 1.00,
    "boss_script_time_mult": 1.00,
    "boss_adds_cap": 1,
    "vulnerability_damage_mult": 1.25,
    "vulnerability_seconds": 1.35,
    "environmental_stagger_seconds": 1.50,
    "environmental_damage_mult": 1.50
  },
  "survival": {
    "enemy_hp_mult": 1.05,
    "enemy_damage_mult": 1.05,
    "enemy_speed_mult": 1.08,
    "telegraph_mult": 0.95,
    "recovery_mult": 0.90,
    "initial_delay_mult": 0.90,
    "wake_distance_mult": 1.10,
    "attack_budget_total": 3,
    "attack_budget_melee": 2,
    "attack_budget_ranged": 1,
    "min_attack_gap": 0.25,
    "flank_angle_deg": 60.0,
    "ranged_delay_mult": 0.85,
    "kill_heal": 0.0,
    "regen_mult": 0.65,
    "energy_rate_mult": 0.80,
    "overlap_grace_seconds": 0.18,
    "overlap_damage_mult": 0.75,
    "counter_recovery_bonus": 0.25,
    "boss_hp_mult": 1.05,
    "boss_damage_mult": 1.00,
    "boss_script_time_mult": 0.90,
    "boss_adds_cap": 2,
    "vulnerability_damage_mult": 1.20,
    "vulnerability_seconds": 1.10,
    "environmental_stagger_seconds": 1.20,
    "environmental_damage_mult": 1.40
  }
}
```

Field semantics:

- `enemy_hp_mult`, `enemy_damage_mult`, `enemy_speed_mult`: applied after archetype/strength calculation for kinds 0,1,2,4,5.
- `boss_hp_mult`, `boss_damage_mult`: the kind-3 replacements for the generic enemy HP/damage fields; they do not stack with `enemy_hp_mult` or `enemy_damage_mult`. Survival deliberately keeps boss damage at 1.0; pressure comes from scripting, adds, and resources.
- `telegraph_mult`: scales warning clocks only, not hit shape size.
- `recovery_mult`: scales post-attack `_clock` and `_delay`.
- `initial_delay_mult`: scales the spawn/wave wake-up delay.
- `ranged_delay_mult`: additional cadence multiplier for kinds 1 and 4, used to tune ranged pressure without adding projectiles.
- `attack_budget_*` and `min_attack_gap`: inputs to the encounter director below.
- `kill_heal`: exact flat heal in `_defeated`; this is 10 in Story, 0 in Standard, 0 in Survival.
- `regen_mult` and `energy_rate_mult`: player recovery economy, applied at `src/core/main.gd:2297-2302`.
- `overlap_grace_seconds` and `overlap_damage_mult`: if another enemy hit lands within the grace window, multiply the later hit by the overlap multiplier. This compresses accidents without granting invulnerability.
- `counter_recovery_bonus`: extra post-attack recovery earned by hitting a non-boss enemy during `WARN`; it never cancels the attack. Sentinel keeps its stronger specialized break.
- `boss_script_time_mult`: boss-only multiplier applied to scripted warning and recovery durations after the generic telegraph/recovery multipliers. Standard is exactly 1.0; Story is slower, Survival slightly faster.
- `boss_adds_cap`: maximum live non-boss escorts in finale wave 3.
- vulnerability/environment fields are defined in the boss design below.

Profile validation should be pure and testable: finite positive multipliers/times, nonnegative numeric caps and heals, integer token budgets, `melee <= total`, `ranged <= total`, `melee + ranged >= total`, `kill_heal == 0` for Standard/Survival, and exact 1.0 baseline values for Standard enemy parameters.

### 6.3 Boss redesign: three readable phases

Use data-driven scripts built from existing hit patterns. Do not add new `Move` values; the enum is explicitly synchronized for co-op (`src/core/echo.gd:12`). Reusing `REEL_MARK` and `FLOOD_FAN` also reuses existing warning shapes and replication.

| Phase | HP range | Script | Intent |
|---|---:|---|---|
| 1 — Tuning | 100-70% | `CHANNEL_RING → CHANNEL_RUSH` | Teach center-safe annulus and lane sidestep with generous recovery. |
| 2 — Broadcast | 70-40% | `CHANNEL_RING → CHANNEL_RUSH → CHANNEL_RUSH` | Preserve the current phase-two identity; the second rush punishes panic movement in a predictable direction. |
| 3 — Dead air | 40-0% | `CHANNEL_RING → REEL_MARK → CHANNEL_RUSH → FLOOD_FAN` | Force a sequence of distinct decisions: choose inside/outside the annulus, leave the target-locked mark, avoid the committed rush, then decide whether hugging the boss is safe. |

Implementation notes:

- Represent the scripts as constants, e.g. `BOSS_SCRIPTS[phase][script_index]`, rather than modulo arithmetic in `_choose_attack` (`src/core/echo.gd:326-337`). Replace the single `BOSS_PHASE_HP`/`_boss_final` threshold (`src/core/echo.gd:20`, `src/core/echo.gd:298-300`) with ordered thresholds at 70% and 40%.
- Replace the boolean `_charged_phase = phase == 2` coupling (`src/core/echo.gd:392`) with a small per-phase tuning table. Otherwise phase three would silently fall back to phase-one ring size, rush width/speed, damage bonus, and recovery values. Keep phase-two geometry as the validated baseline. Phase three may use the existing Reel/fan dimensions initially; tune only after telemetry/video review.
- Update `apply_boss_phase` and co-op replication from 1..2 to 1..3 (`src/core/echo.gd:309-312`, `src/systems/coop_game.gd:610-614`). Because network state already sends integer phase and transition booleans (`src/systems/coop_game.gd:513`), this is a bounded protocol change but still requires a co-op test.
- Extend the visual phase language at `src/core/echo.gd:1455-1474`: phase two keeps the current open-arm/fast-wheel pose; phase three should reverse or irregularly step the wheel and use a distinct lens pulse. Do not rely on color alone.
- Extend `boss_attack_telegraphed` beyond the current ring/rush cues (`src/core/echo.gd:429`) with `boss_mark` and `boss_fan`; add caption entries and short local audio in the same pipeline documented by `docs/PRODUCTION_GUIDE.md:13-23`.

#### Vulnerability windows

Create three explicit exposure sources:

1. **Phase-shift exposure:** the existing 1.85 s transition remains safe and now counts as exposed. Damage is multiplied by `vulnerability_damage_mult` from the active profile.
2. **Script-completion exposure:** after the final attack in a script resolves, the boss holds recovery for `vulnerability_seconds` and takes `vulnerability_damage_mult` damage. This is the repeatable punishment for learning the pattern.
3. **Environmental break:** if a `CHANNEL_RUSH` collides with a solid arena obstruction, cancel the rush, hold the boss for `environmental_stagger_seconds`, and apply `environmental_damage_mult`.

Implementation can be small:

- Track `_exposure_clock` and `_exposure_mult` on the boss; `hit()` multiplies incoming damage only while either is active (`src/core/echo.gd:122-153` is the single authoritative place).
- Use the existing rest bead/lowered pose for exposure, but make ordinary rests visually dimmer so exposure is unambiguous (`src/core/echo.gd:1455-1474`).
- Detect the wall-break only for kind 3, `DIVE`, `CHANNEL_RUSH`, sufficient travel speed, and a global 8 s environmental-break cooldown. The existing `is_on_wall()` branch at `src/core/echo.gd:249-257` is the integration point.
- The finale arena already has readable vertical posts and lamps near the fight space (`src/core/world.gd:1002-1019`) plus seasonal runoff visuals (`src/core/world.gd:1021-1024`), but they currently have no local collision volumes. Add two or three low, clearly marked collision collars/bollards at those existing visual anchors, then use collision-based baiting around them. Do not attempt water-propagation gameplay in the first environmental unit.

#### Boss-wave composition and adds

Current wave 3 is boss + four random regular enemies drawn from kinds 0-2 (`src/core/main.gd:1727-1740`, `src/core/main.gd:1760-1768`). Change it in two verified steps:

1. **Composition cleanup:** cap initial wave-3 escorts to `boss_adds_cap` (0/1/2 by profile). Prefer one Reel skater in Standard; in Survival use one Reel skater and one Dial sentinel. This converts chaotic melee clutter into readable ranged pressure.
2. **Phase reinforcement:** after composition cleanup is stable, spawn those escorts shortly *after* phase-transition exposure ends rather than at wave start. They must enter the encounter director and respect the same attack budget.

Do not compensate for fewer adds by increasing boss HP. The fight should become clearer and more decision-dense, not longer.

### 6.4 Group coordination and positioning

Add `src/systems/encounter_director.gd` as a small authority-side utility. It should be instantiated per squad key (receiver region, side-site ID, Far Shore wave, finale wave), not globally, so distant encounters cannot consume each other's attack tokens.

#### Attack tokens

Algorithm:

1. Classify kinds 0/2/5 as `melee`, kinds 1/4 as `ranged`, kind 3 as `boss`.
2. When an enemy is in `SEEK`, in range, has line of sight, and its personal `_delay` is zero, it requests a token before `_begin_warn` (`src/core/echo.gd:235-237` is the single gate).
3. Grant the token only if all are true:
   - active total `< attack_budget_total`;
   - active melee `< attack_budget_melee` for a melee attacker;
   - active ranged `< attack_budget_ranged` for a ranged attacker;
   - at least `min_attack_gap` has elapsed since the last granted token in this squad.
4. Release on `_finish_attack`, death, target disconnect/reset, or a conservative timeout. `src/core/echo.gd:470-484` and `src/core/echo.gd:139-153` are the release points.
5. The boss does not consume ordinary fodder tokens, but fodder tokens are still capped while the boss is active. This keeps the boss readable without making it passive.
6. Measure `min_attack_gap` with squad-local time accumulated from physics `dt`, never wall-clock time. This keeps tests deterministic and prevents pause/frame-hitches from changing attack sequencing.

This preserves individual enemy cadence while preventing exact simultaneous wind-ups. It also turns the current Far Shore stagger (`src/systems/field_ambush.gd:95-97`) into a general system.

#### Formation anchors and separation

- Assign each spawned enemy a stable squad slot. Alternate flank sign instead of deriving orbit side only from home-position parity (`src/core/echo.gd:114-117`).
- Melee preferred radius: 4.2 m. Ranged preferred radius: 7.4 m. For zero-based squad slot `i`, compute `side = -1` for even slots and `+1` for odd slots, `ring = floor(i/2)`, and `theta = side × (flank_angle_deg + 65° × ring)`. Measure `theta` from the direction running from the encounter spawn centroid toward the target. This is exact but still steering-only, so enemies can yield rather than rigidly locking to a formation.
- Enemies without attack tokens steer toward their anchor and strafe instead of crowding the target. Token holders commit to pursuit/attack normally.
- Add a soft separation force within a 1.25 m radius. This should be steering-only, not a physics collision-layer change, because co-op replays motion cosmetically (`src/systems/coop_game.gd:592-625`) and browser performance matters.
- Do not implement full navmesh pathfinding in the first pass. Keep the current direct steering plus wall detour (`src/core/echo.gd:217-235`, `src/core/echo.gd:269-270`) and measure whether anchors eliminate the worst stacking. A navmesh is a separate high-risk migration.

#### Ranged pressure without projectiles

- Preserve the existing committed attacks, but use the director to sequence them: ranged attacker begins first, melee follows after `min_attack_gap`, so the player must choose a dodge direction and then decide whether to punish the melee recovery or counter the ranged caster.
- Reel skaters and Sentinels should prefer opposite flanks when both are present. Their existing preferred-range steering (`src/core/echo.gd:223-229`) is a good base; anchor logic should strengthen it rather than replace it.
- Use `ranged_delay_mult` to tune pressure. Do not add homing projectiles or increase ranged damage; that would move the design toward damage spikes.

#### Counterplay and spike compression

- During `WARN`, a non-lethal hit on a non-boss enemy marks that attack as countered. The attack still resolves, but `_finish_attack` adds `counter_recovery_bonus` to the recovery. This rewards timing and ammunition decisions without deleting the incoming threat. Sentinel keeps its existing stronger latch/cancel rules.
- Implement overlap compression in `_damage`: if a hit arrives within `overlap_grace_seconds` of the previous enemy hit, multiply it by `overlap_damage_mult`. This is not invulnerability and does not erase the cost of bad positioning; it only prevents frame-aligned token accidents from becoming unexplained deaths (`src/core/main.gd:1799-1808`).
- Expose waiting/active states visually: active attacker uses the current bright charge tabs (`src/core/echo.gd:1066-1070`); token-waiting enemies should keep a dim lens and continue orbiting. This uses state the player can read rather than hidden RNG.

### 6.5 Cross-cutting implementation constraints

- Existing tests intentionally manipulate private Echo internals (`_begin_warn`, `_clock`, `_mode`, `_attack_extent`) to verify committed telegraphs and boss timing (`tests/echo_finale.gd:233-284`). Either preserve those seams or update tests as a deliberate protocol change; do not treat resulting failures as incidental.
- `tests/echo_skeleton.gd:27-89` pins bone names/counts, shared skinned meshes, world-space copied warnings, and the invariant 0.42×1.64 collision capsule. Visual/counterplay changes must not alter collision bounds or duplicate per-instance mesh assets.
- Co-op guests replay kind, numeric mode, warning shape/transform, boss phase, and Sentinel beat cosmetically (`src/systems/coop_game.gd:502-524`, `src/systems/coop_game.gd:592-625`). Authority-side gameplay state must remain serializable through that channel; avoid changing existing `Move` numeric values (`src/core/echo.gd:12-14`).
- Several encounter tests kill echoes through full integration paths without asserting HP (`tests/field_sites.gd:38-49`, `tests/expedition.gd:57-60`). Add explicit health assertions before relying on them as regression evidence for sustain changes.

---

## 7. Prioritized implementation order and risks

### P0 — Pulse-path repair verification gate (already repaired)

**Status:** the missing `player.rumble` helper found during the audit is now present at `src/core/player.gd:42-50`; the call sites are `src/core/main.gd:152` and `src/core/main.gd:1828`.

**Remaining work:** before any balance measurement, run one smoke check proving that a real pulse spends energy, hits an echo, produces no script error, and still triggers vibration only when a pad and preference allow it. This is a verification gate, not new combat design work.

**Risk:** low now, but it was a useful warning that input/presentation changes can silently break combat measurement. Do not begin tuning while this smoke check fails.

### P1 — Baseline characterization tests

**Status at finalization:** a concurrent implementation pass has already added `tests/echo_characterization.gd` in the working tree (`tests/echo_characterization.gd:1-84`). It pins HP, opener, warning, reach, rest, attack gate, pursuit speed, and damage at strengths 1/2/5. Run and review it before merging rather than duplicating it.

**Remaining work:** keep the test explicitly characterized as a baseline, not immutable design policy; make sure its numbers match the table in section 1.1 and the archetype section before Echo scaling changes land. Keep existing contracts in `tests/echo_finale.gd`, `tests/sentinel_counter.gd`, `tests/field_ambush.gd`, and `tests/field_sites.gd` running.

**Risk:** low. The main risk is over-pinning incidental values and making later intentional tuning noisy.

### P2 — Pure difficulty profile module + Standard kill-heal removal

**Status at finalization:** a concurrent implementation pass has added the pure module and tests (`src/systems/difficulty.gd:1-194`, `tests/difficulty.gd:1-176`) and changed the working-tree defeat line at `src/core/main.gd:1786` to read `kill_heal` from the profile. Do not duplicate that work. It is still incomplete until the player-facing difficulty choice, run snapshot/migration, and co-op broadcast exist; in the audited baseline the same line was the unconditional +10 heal.

**Remaining work:** verify Story kills heal exactly 10 and clamp, Standard/Survival kills heal 0, malformed/missing IDs fall back to Standard, and XP/fragments/finale countdown still occur. Then wire difficulty selection and replication. Do not scale enemy stats in this same unit.

**Risk:** low for the pure module; medium for integration/co-op because the host must broadcast the profile and guests need consistent incoming damage. The current inline `preload(...)` lookup in the defeat path should also be replaced with a single cached/profile helper before it becomes a pattern.

### P3 — Extract Echo scaling without behavior change

**Work:** introduce optional rules/profile input to `Echo.setup`, but set every Standard multiplier to 1.0. Route HP, damage, speed, telegraph, recovery, wake, and initial delay through named helpers. Prove exact numerical parity under Standard. Only then enable Story/Survival multipliers.

**Risk:** medium. The co-op replica path calls `setup` with the existing signature (`src/systems/coop_game.gd:592-600`), so the new parameter must remain optional. Avoid changing the synchronized `Move` enum.

### P4 — Boss scripts, exposure state, and wave-3 composition cleanup

**Work:** first convert the existing phase-one/two modulo cadence to data-driven scripts with identical behavior. Then add script-completion exposure and phase-transition exposure. Reduce wave-3 escorts to the profile cap before attempting phase-triggered reinforcements.

**Risk:** medium-high. `tests/echo_finale.gd:247-266` intentionally asserts current no-multiplier behavior, so it must be updated as an intentional design change. Co-op phase replication is bounded but must be tested. Do not add phase three in this same unit.

### P5 — Encounter director attack tokens

**Work:** implement pure token logic first, then integrate at the `src/core/echo.gd:235-237` attack gate. Use profile budgets. Verify that two same-role enemies cannot wind up inside `min_attack_gap`, tokens release on death/reset, distant squads do not interfere, and Far Shore retains readable pressure.

**Risk:** high. This touches combat timing and can produce passive encounters if tokens leak. Include watchdog release and extensive state-transition tests. In co-op only the host should run the director; replicas remain cosmetic.

### P6 — Formation anchors, separation, and ranged-pressure tuning

**Work:** assign squad slots at all spawn sites, implement soft separation, and steer non-token enemies toward melee/ranged anchors. Tune Reel/Sentinel preferred range using existing behavior. Verify the long-distance patrol/recall tests still pass (`tests/echo_finale.gd:91-185`).

**Risk:** medium-high. Movement changes can create wall jitter, chase degradation, or exploitably passive enemies. Implement separation first, anchors second, and do not combine with token work in one commit.

### P7 — Boss phase three and environmental break

**Work:** add the phase-three script using existing `REEL_MARK`/`FLOOD_FAN`; extend phase replication to 3; implement wall-break exposure at the existing `DIVE` wall branch; add cues/captions.

**Risk:** high but bounded. Reusing existing patterns avoids new collision/hit code. The risky parts are network compatibility, arena-specific wall geometry, and visual readability. Test with an artificial wall before using the finale arena.

### P8 — Hit-overlap compression and counter-recovery bonus

**Work:** add `last_enemy_hit_time` logic to `_damage` and non-boss warning-hit recovery bonuses. Tune only after the director is functioning; otherwise this mechanic may mask coordination bugs.

**Risk:** medium. Too much compression makes crowd attacks inconsequential; too little does not meet the anti-spike mission. The proposed Standard values (0.30 s, 0.50×) are conservative.

### P9 — Telegraph timing/readability and species-specific audio

**Work:** add a non-color-only temporal indicator to warnings, boss mark/fan cues, and regular species cues. Validate through the pipeline and constraints documented in `docs/PRODUCTION_GUIDE.md:19-23` and `tests/encounter_audio.gd:41-64`.

**Risk:** low-medium. Presentation-only, but shared materials can affect all enemies accidentally (`src/core/echo.gd:1004-1010`), so duplicate/instance materials where necessary. Respect reduced-motion mode.

### P10 — Full difficulty matrix and browser verification

**Work:** play/verify Story, Standard, and Survival across a receiver fight, one defend side site, one purge side site containing kind 3, Far Shore, and finale wave 3. Measure deaths, hits taken, time-to-kill, cell consumption, and whether attacks overlap. Only then consider adding the missing sixth non-boss species implied by the mission wording.

**Risk:** medium. Browser performance and input variation can change perceived difficulty. A new species is high cost because it requires art/rig/animation/network/test content, so it should not block the mission-critical combat redesign.

---

## 8. Recommended immediate acceptance criteria

1. Standard difficulty: killing any normal echo does not change HP; Story still heals 10 if that accessibility rule is desired; all non-heal rewards continue exactly once.
2. Standard stat parity: before intentional tuning, every current enemy archetype matches the table in this audit.
3. No two melee enemies in one squad begin warnings within the profile's `min_attack_gap`; token release is guaranteed on death, finish, reset, and timeout.
4. Boss wave 3 contains no more escorts than the profile cap, and the boss script remains uninterrupted and readable.
5. Boss exposure is visible, finite, replicated, and increases incoming damage by exactly the configured multiplier.
6. A rush wall-break can be triggered in a controlled physics test and cannot be chain-triggered more than once per 8 s.
7. Sentinel latch behavior from `tests/sentinel_counter.gd` remains unchanged.
8. Existing patrol recall and player dodge contracts from `tests/echo_finale.gd` remain unchanged.
9. Co-op guests see the same warning shapes/phase states while authority, HP, and damage remain host-owned.
10. Challenge evaluation uses decision metrics—shots chosen during exposure, dodges by shape, refit timing, target prioritization—not raw outgoing/incoming damage inflation.

---

## Former `audit-economy.md`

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

---

## Former `audit-level.md`

# Level / map audit — MONSOON

## 1. Scope and method

This audit covers the generated 400×400 m floodplain village in `D:\Projects\monsoon`: the world builder, districts, road/canal network, encounter yards, route guidance, environmental-story props, vegetation/connective dressing, structural tests, and quest text. Distances and walking-time comparisons in this report were recomputed from the authored coordinates in source; where a number is derived rather than literally stored, it is marked as derived. For readability, this report treats positive Z as “north” and negative Z as “south”; that is an audit convention, not a claim about real-world compass orientation.

Important terminology correction: the world is **procedurally generated as geometry**—its meshes, buildings, signs, foliage and scenery are generated locally in code (`src/core/world.gd:2`) through ordered deterministic build units (`src/core/world.gd:69-94`)—but the high-level layout is **not improvisational procedural generation**. The six major anchors, road polylines, canals and the twenty encounter positions are fixed authored data (`src/core/world.gd:14-17`, `src/core/world.gd:411-428`, `src/core/areas.gd:6-27`). The encounter system itself says the twenty yards are “hand-placed” and that their geometry is authored rather than RNG scatter (`src/core/areas.gd:2-3`). Recommendations therefore use data-driven procedural modules—seeded generators, recipe arrays, constraints and validation—not hand-placed scenes or one-off editor geometry.

## 2. Executive summary

### What is working

1. **A legible macro-shape exists.** A north/south central street, two northern diagonal branches, two southern diagonal branches, and one western levee create a readable hub-and-spoke structure (`src/core/world.gd:411-420`). The first-person spawn at `(0,1.1,12)` faces down the principal street (`src/core/main.gd:949-950`), so the opening view naturally explains the main axis.
2. **The four quest districts are evenly distributed.** Market, school, pump and tower occupy the four quadrants around the hub (`src/core/world.gd:16`), with a fifth/finale anchor to the south. Side content is also balanced numerically: exactly five independent sites per wing, twenty total (`src/core/areas.gd:7-26`; tested in `tests/field_sites.gd:26-37`).
3. **The hub and landmark cores are materially rich.** The landing has Mali’s physically detailed shop, rest shelter, ferry office, street workshops, waterline evidence and garden dressing; market, school, pump, tower and finale each have bespoke tableaux rather than empty quest markers (`src/world/landing_services.gd:1-9`, `src/world/mali_shop_set.gd:31-69`, `src/world/street_art.gd:19-58`, `src/world/district_detail.gd:26-33`).
4. **Environmental storytelling has a coherent theme.** Flood measurement, interrupted work, relay uncertainty, the far bank and the “high road” recur across quest text, physical props and interiors (`src/story/quest_data.gd:6-60`, `src/story/narrative_props.gd:5-13`, `src/world/district_interiors.gd:454-464`).
5. **Production discipline is unusually strong.** Structural tests verify independent building envelopes, collision-free alleys, usable landing services, interactions, encounter completion and save persistence (`tests/building_parcels.gd:43-67`, `tests/landing_services.gd:46-73`, `tests/field_sites.gd:40-61`).

### Main problems

1. **Roads are visually strong but structurally sparse.** The authored network is only about **810 m of lane** (derived from `src/core/world.gd:414-420`). There is one western outer footpath and no equivalent eastern, northern or southern connectors. Cross-district road travel can be dramatically longer than walking across the open flat field: school→tower is about **190 m straight but 347 m by authored road** (derived).
2. **The movement rules contradict the visual logic.** The world explicitly makes land and shallow canals the same traversable plane (`src/core/world.gd:3-4`) and canal water never receives a collider (`src/core/world.gd:280-300`). Yet route guidance treats canals as blocked except over road centerlines (`src/systems/field_route.gd:105-108`, `src/systems/field_route.gd:118-136`). Players can physically wade anywhere while the navigator pretends they cannot.
3. **Most far encounter yards are not connected even visually.** `_river_approaches()` only paints a spur if the yard probe is within 44 m of an existing same-bank road (`src/core/world.gd:1418-1443`). A static reproduction of that rule found only **5 of 20** sites receiving such a spur: Rice Storehouse, Silk Weavers’ Court, Rain Gauge Garden, Tin Roof Observatory and Three-Gate Sluice. The other fifteen rely on HUD guidance, the map, or player guesswork across generic field.
4. **The encounter yards are individually detailed but compositionally repetitive.** Every one uses substantially the same irregular 18–20 m rim, central stone entry lane, front/back oil lamps, equipment concentrated at negative Z, edge rubble/grass and entrance plate (`src/core/areas.gd:324-374`, `src/core/areas.gd:981-1018`, `src/core/areas.gd:1341-1368`). The set pieces differ, but the spatial sentence is repeated twenty times.
5. **Vertical wayfinding is uneven.** The 24 m radio mast and ornate golden finale pavilion are strong long-range silhouettes (`src/core/world.gd:967-1031`), but market, school and pump are mostly low roofs and small signs. The flat terrain, non-shadowed moonlight and fog (`src/core/world.gd:260-270`) make district identity depend too much on the HUD route card.
6. **The middle ground is often scenically thin.** Hinterland houses, crop plots, paddies and vegetation exist (`src/core/world.gd:1090-1157`, `src/core/world.gd:1456-1488`), but they are mostly generic or non-interactive. Large approach corridors—especially west/southwest of Market, north of Pump, east of Tower and across the east canal—have long stretches without a local decision, story beat or distinctive silhouette.
7. **The scale contract is inconsistent.** `HALF := 200.0` exists (`src/core/world.gd:15`); visual soil is 440×440, collision ground is 420×420 and boundary walls sit at ±201 (`src/core/world.gd:273-279`); route sampling uses ±192/±197 (`src/systems/field_route.gd:6-12`, `src/systems/field_route.gd:118-120`); save restore clamps player x/z to ±185 (`src/core/main.gd:986`). These do not break the game, but they make edge behavior difficult to reason about.
8. **The route guide’s initial state is self-contradictory.** The route-card declares itself enabled by default (`src/systems/field_route.gd:13`), but a new game resets it through an empty `load_choice()` call (`src/core/main.gd:929`) that disables it (`src/systems/field_route.gd:32-39`). Physical navigation therefore matters even more than the guidance comments suggest.

## 3. Current map inventory

### 3.1 Scale, ground and boundaries

- Nominal playfield: 400×400 m (`HALF := 200.0`, `src/core/world.gd:15`).
- Visual terrain: one flat 440×440 m plane (`src/core/world.gd:273-275`).
- Walk collision: one 420×420 m ground slab plus four boundary walls at x/z ±201 (`src/core/world.gd:276-279`).
- No meaningful elevation play: all movement uses the same plane; even boardwalks/berms are visual and flush (`src/core/world.gd:3-4`, `src/core/world.gd:1418-1420`).
- Two perfectly straight full-length canals: x=−46, width 7 m; x=147, width 10 m (`src/core/world.gd:17`, `src/core/world.gd:280-300`).
- The enclosing karst is a non-interactive visual ring outside the playable envelope (`src/core/world.gd:303-347`).

### 3.2 Road and crossing network

Authored lanes from `src/core/world.gd:411-428`:

| Lane | Width | Course | Derived length / role |
|---|---:|---|---|
| Central spine | 4.8 m | `(0,27)→(0,0)→(0,-46)→(-6,-68)→(-7,-103)→(0,-155)` | 183 m; arrival, village street, finale |
| Market branch | 3.2 m | `(0,-46)→(-18,-54)→(-36,-53)→(-55,-53)→(-73,-62)→(-85,-85)` | 103 m; southwest/west diagonal |
| School branch | 3.2 m | `(-7,-103)→(21,-109)→(54,-106)→(68,-100)→(85,-95)` | 95 m; southeast/east diagonal |
| Pump branch | 3.15 m | `(0,27)→(-20,36)→(-35,58)→(-56,58)→(-78,64)→(-95,80)` | 116 m; northwest diagonal |
| Tower branch | 3.15 m | `(0,27)→(24,30)→(48,46)→(73,69)→(95,95)` | 121 m; northeast diagonal |
| West levee footpath | 2.3 m | Market→`(-102,-62)→(-108,-17)→(-109,33)→(-103,65)`→Pump | 174 m; only outer loop |
| Records walk | 2.3 m | School→annex porch | 17 m; small local connector |

The network therefore totals roughly **810 m** of painted lane (derived), but most of it is radial. There is no direct authored lane for school↔tower, pump↔tower, market↔school, market↔finale or school↔finale.

Canal crossings:

- The west canal is crossed by the market branch at approximately `(-46,-53)` and by the pump branch at approximately `(-46,58)`; `_add_road()` automatically lays flush planks, beams and posts where a lane crosses a canal centerline (`src/core/world.gd:374-395`).
- The east canal has no core road crossing. Two independent timber `EastCrossing` instances are added at z≈−122 and z≈104, spanning x≈138.5–156 (`src/core/main.gd:270-275`; construction in `src/systems/field_route.gd:294-321`).
- Mirrored boardwalk strips occupy the same three z-ranges on both canals (`src/core/world.gd:1445-1454`), reinforcing a repeated rather than locally specific canal edge.

### 3.3 Six primary anchors

| Anchor | Position / composition | Current landmark value |
|---|---|---|
| Arrival / central village | `ZONES[0]=(0,0)` (`src/core/world.gd:16`). Working street extends through the center: radio repair shop at `(9.4,-22)`, net loft at `(-9.8,-17.2)`, motorbike, tea stand, flood staffs, power poles and textured footways (`src/world/street_art.gd:19-58`, `src/world/street_art.gd:148-227`, `src/world/street_art.gd:371-384`). Mali/camp anchors are around `(−3.3,1.57,5.92)` and `(3.96,1.07,1.80)` (`src/world/landing_services.gd:1-9`). Ferry office is `(-13,0,6)` (`src/world/district_interiors.gd:18-21`). | Densest and most memorable space. Excellent close-range detail. Verticality is mostly cables, roofs and lamps rather than a single orientation object. |
| Market | `ZONES[1]=(-85,-85)` (`src/core/world.gd:16`). Six stall positions, houses, lamps and sign are built in the market district (`src/core/world.gd:769-779`). Fish-market tableau anchor `(-93.7,0,-98.1)` (`src/world/district_detail.gd:26-33`). Arcade/runoff and drying table cluster around z≈−99..−101 (`src/world/market_runoff.gd:130-224`). | Strong local tableau, but no strong distant silhouette. Reads as a low cluttered court after arrival rather than as a destination visible across fields. |
| School | `ZONES[2]=(85,-95)` (`src/core/world.gd:16`). Large school shell at `(85,-118)`, records annex `(98.5,0,-104.8)`, rain-jar yard `(102.1,0,-96.9)`, gallery tableau `(94,0,-110.3)` (`src/world/district_interiors.gd:18-21`, `src/world/school_grounds.gd:5-31`, `src/world/district_detail.gd:26-33`). Teacher Yaem at `(90.2,0,-88.35)` (`src/world/village_npcs.gd:5`). | Good compound depth and interiors. The flag/rain jars help locally, but the destination is visually similar in mass to ordinary large housing until close. |
| Pump | `ZONES[3]=(-95,80)` (`src/core/world.gd:16`). Pump building center near `(-114,79)`, wheel and tall tank near `(-113,97)`, floodwall/service island/tableau around `(-105,90)` (`src/core/world.gd:944-965`; `src/world/floodworks.gd:14-19`, `src/world/district_detail.gd:26-33`). Uncle Rit at `(-89.3,0,87.1)` (`src/world/village_npcs.gd:5`). | Best industrial identity after the tower: wheel, tank, floodwalls and machinery. However the main building is offset about 19 m west of the quest-zone anchor and much of the silhouette is mid-height. |
| Radio/tower | `ZONES[4]=(95,95)` (`src/core/world.gd:16`). 24 m lattice mast at `(111,0,98)`, house at `(113,114)`, relay tableau `(104.8,0,107)` (`src/core/world.gd:967-997`; `src/world/district_detail.gd:26-33`). Fon at `(102,0,90.4)` (`src/world/village_npcs.gd:5`). | Strongest cardinal landmark in the game. This asymmetry is useful, but it also exposes how weak the other distant silhouettes are. |
| Finale / lower pier | `ZONES[5]=(0,-155)` (`src/core/world.gd:16`). Golden gate/pavilion and palms extend toward z≈−177; landing booth `(9.35,0,-164.9)` and relief pier `(-8.05,0,-151.2)` provide lower-pier/rescue detail (`src/core/world.gd:998-1031`; `src/world/district_detail.gd:26-33`, `src/world/district_detail.gd:435-465`). | Strong axial terminus and narrative importance. The long approach, however, has comparatively few decisions or mid-scale events. |

### 3.4 Twenty encounter sites

The exact authored data are in `src/core/areas.gd:7-26`. Every yard shares the same broad construction rules—irregular rim and central entry stones (`src/core/areas.gd:324-374`), consoles matched to interaction type (`src/core/areas.gd:391-411`), rear/side-heavy dressing (`src/core/areas.gd:413-415`), oil lamps/edge vegetation (`src/core/areas.gd:981-1018`) and an enamel route plate beside the entrance (`src/core/areas.gd:1341-1368`).

| Wing / tier | Site and position | Interaction | Principal contents |
|---|---|---|---|
| Market 1 | Rice Storehouse `(-119,-86)` (`src/core/areas.gd:7`) | sequence; 1 foe | Slate awning/coil box, aqua cooling strips, ice/chute hardware (`src/core/areas.gd:417-424`, `src/core/areas.gd:675-689`). |
| Market 2 | Silk Weavers’ Court `(-135,-58)` (`src/core/areas.gd:8`) | collect; 2 foes | Textile racks, dyed shuttles, cloth-color dressing (`src/core/areas.gd:425-435`, `src/core/areas.gd:690-706`). |
| Market 3 | Dragon Kiln `(-176,-71)` (`src/core/areas.gd:9`) | 12 s defend; 3 foes | Kiln/firing yard, pottery and heat-colored set pieces (`src/core/areas.gd:436-442`, `src/core/areas.gd:707-724`). |
| Market 4 | Rice Weigh House `(-180,-105)` (`src/core/areas.gd:10`) | sequence; 3 foes | Scale, brass weights, ticket press, stacked rice-work dressing (`src/core/areas.gd:443-451`, `src/core/areas.gd:725-735`). |
| Market 5 | Shadow Theatre `(-178,-167)` (`src/core/areas.gd:11`) | purge; 4 foes | Shadow screen, puppet/troupe imagery and theatre backing (`src/core/areas.gd:452-463`, `src/core/areas.gd:736-754`). |
| School 1 | Rain Gauge Garden `(55,-116)` (`src/core/areas.gd:12`) | collect; 2 foes | Three gauges, rain jars, wet garden/scientific measuring furniture (`src/core/areas.gd:464-471`, `src/core/areas.gd:755-764`). |
| School 2 | Tin Roof Observatory `(38,-155)` (`src/core/areas.gd:13`) | sequence; 2 foes | Azimuth arch, lens wheel, eyepiece, tin-roof observatory silhouette (`src/core/areas.gd:472-483`, `src/core/areas.gd:765-776`). |
| School 3 | Orchid Shade House `(81,-164)` (`src/core/areas.gd:14`) | 14 s defend; 3 foes | Mist beds, orchid shade structure and plant benches (`src/core/areas.gd:484-495`, `src/core/areas.gd:777-788`). |
| School 4 | Letterpress Room `(121,-173)` (`src/core/areas.gd:15`) | collect; 4 foes | Printing blocks, type/press furniture, paper/ink detailing (`src/core/areas.gd:496-507`, `src/core/areas.gd:789-799`). |
| School 5 | Mask Workshop `(177,-154)` (`src/core/areas.gd:16`) | purge; 4 foes | Mask stand, carved face/display pieces and workshop backing; east of the east canal (`src/core/areas.gd:508-519`, `src/core/areas.gd:800-812`). |
| Pump 1 | Three-Gate Sluice `(-119,55)` (`src/core/areas.gd:17`) | sequence; 2 foes | Three sluice gates, wheels, channels and water-control hardware (`src/core/areas.gd:520-527`, `src/core/areas.gd:813-823`). |
| Pump 2 | Fish Trap Yard `(-165,64)` (`src/core/areas.gd:18`) | collect; 3 foes | Bamboo creels/traps, tagged pots and woven fishing gear (`src/core/areas.gd:528-540`, `src/core/areas.gd:824-837`). |
| Pump 3 | Terrace Seed Bank `(-178,114)` (`src/core/areas.gd:19`) | 15 s defend; 3 foes | Grain-seal yard, seed storage and terrace/agrarian dressing (`src/core/areas.gd:541-550`, `src/core/areas.gd:838-852`). |
| Pump 4 | River Paddle Mill `(-165,161)` (`src/core/areas.gd:20`) | sequence; 4 foes | Axle, belt, hopper, paddle/mill machinery (`src/core/areas.gd:551-561`, `src/core/areas.gd:853-862`). |
| Pump 5 | Long-tail Dry Dock `(-90,181)` (`src/core/areas.gd:21`) | purge; 4 foes | Boat hulls, dry-dock supports, long-tail repair equipment (`src/core/areas.gd:562-576`, `src/core/areas.gd:863-878`). |
| Tower 1 | Kite Signal Field `(110,124)` (`src/core/areas.gd:22`) | collect; 2 foes | Kite reels, wind pennants, line/signal paraphernalia (`src/core/areas.gd:577-588`, `src/core/areas.gd:879-889`). |
| Tower 2 | Battery Exchange `(155,115)` (`src/core/areas.gd:23`) | sequence; 2 foes | Isolator, cell rack, line contacts, battery/electrical dressing; east of the east canal (`src/core/areas.gd:589-598`, `src/core/areas.gd:890-900`). |
| Tower 3 | Rain Gong Pavilion `(176,151)` (`src/core/areas.gd:24`) | 16 s defend; 3 foes | Resonant gong court, pavilion frame and bronze sound objects; east of the east canal (`src/core/areas.gd:599-608`, `src/core/areas.gd:901-913`). |
| Tower 4 | Wire Spool Depot `(130,173)` (`src/core/areas.gd:25`) | collect; 4 foes | Three cable drums, copper/return/ground leads, spool-yard clutter (`src/core/areas.gd:609-617`, `src/core/areas.gd:914-924`). |
| Tower 5 | Storm Listening Array `(81,184)` (`src/core/areas.gd:26`) | purge; 4 foes | Receiver hub, dish/antenna field and storm-listening equipment (`src/core/areas.gd:618-636`, `src/core/areas.gd:925-939`). |

### 3.5 Narrative and civilian anchors

Seven physical evidence stations are fixed at narrative positions: acknowledgment/pump `(-91.6,74.6)`, far shore `(-76.4,-94.8)`, childhood `(78.6,-100.6)`, Kla `(-92.3,-76.6)`, father `(-105.1,72.3)`, Fon `(90.4,102.1)`, recordings `(6.25,-159.4)` (`src/story/narrative_props.gd:5-13`). The three principal villagers are Teacher Yaem near school, Uncle Rit near pump and Fon near tower (`src/world/village_npcs.gd:5`). The ferry offrice ledger and school annex drawer provide the lower-pier and “not the main landing” clues (`src/world/district_interiors.gd:454-464`).

## 4. Traversal analysis

### 4.1 Movement speeds

Base movement speed is `6.0` before skill modifiers (`src/core/rpg.gd:118-124`). Class multipliers range from 0.9 to 1.18 (`src/systems/classes.gd:17-54`), but the player assignment floors final speed at 6.0 (`src/core/main.gd:2089-2093`). Thus normal walking is effectively **6.0 m/s for most roles** and **7.08 m/s for the River Scout** before upgrades/dashing. Dash can reduce real elapsed times further, but the comparisons below use unassisted walking so they remain stable.

### 4.2 Key route distances

These are derived from the lane polylines in `src/core/world.gd:414-420`. “Road time” uses 6.0 m/s. The route-card graph can cut across open ground, so actual guidance may be shorter than pure road-following; that is part of the problem, because the authored road network is not carrying the navigation load.

| Journey | Straight distance | Straight time @6 m/s | Authored-road distance | Road time @6 m/s | Road/straight penalty |
|---|---:|---:|---:|---:|---:|
| spawn→hub | 12 m | 2.0 s | 12 m | 2.0 s | 1.00× |
| hub→Market | 120 m | 20.0 s | 149 m | 24.8 s | 1.24× |
| hub→School | 128 m | 21.2 s | 199 m | 33.1 s | 1.56× |
| hub→Pump | 124 m | 20.7 s | 143 m | 23.8 s | 1.15× |
| hub→Tower | 134 m | 22.4 s | 148 m | 24.7 s | 1.10× |
| hub→Finale | 155 m | 25.8 s | 156 m | 26.0 s | 1.01× |
| Market↔School | 170 m | 28.4 s | 255 m | 42.6 s | 1.50× |
| Market↔Pump | 165 m | 27.6 s | 174 m | 28.9 s | 1.05× |
| School↔Tower | 190 m | 31.7 s | 347 m | 57.8 s | 1.82× |
| Pump↔Tower | 191 m | 31.8 s | 237 m | 39.5 s | 1.24× |
| School↔Pump | 251 m | 41.8 s | 341 m | 56.9 s | 1.36× |
| Market↔Tower | 255 m | 42.4 s | 297 m | 49.5 s | 1.17× |

Interpretation:

- The main one-way trips from the hub are reasonable in absolute time—about 21–33 seconds—but long enough that an empty or repetitive corridor is noticeable.
- School↔tower is the worst authored-road journey: nearly a minute at default speed despite being only 32 seconds away in a straight line. Because the map is flat and mostly open, players will learn to ignore the road.
- Market↔pump is the one good outer connection because the west levee exists. Its presence proves the value of loops; the rest of the perimeter needs comparable logic.

### 4.3 Side-site travel load

Derived distances from district anchors to tier 1–5 sites:

- Market: 34→32→43→34→62 m, total chain about **206 m** before any return travel.
- School: 37→43→44→41→59 m, total about **223 m**.
- Pump: 35→47→52→49→78 m, total about **260 m**.
- Tower: 33→46→42→51→50 m, total about **221 m**.

At 6 m/s those are **34–43 seconds of continuous movement** in the optimal tier order, excluding fights, interaction, wrong turns and return trips. The largest single legs are Mill→Dry Dock (77.6 m), Weigh House→Shadow Theatre (62.0 m) and Letterpress→Mask Workshop (59.1 m). These legs are exactly where missing visual connectors and sparse middle-ground detail hurt most.

The site distribution is numerically balanced—five per quadrant and distances from wing anchors averaging 74–81 m—but the geometry is effectively a chain/spoke pattern. It rarely forms a loop back to the district anchor, so completion often means retracing the same featureless field.

### 4.4 Canal contradiction

The canal treatment is the largest traversal inconsistency:

- Physical world: shallow water, banks and central thread are painted at centimetre heights and explicitly “never a collider” (`src/core/world.gd:280-300`); the header says crossings and painted routes are visual navigation, not collision bottlenecks (`src/core/world.gd:3-4`).
- Route-card logic: canal cells are omitted (`src/systems/field_route.gd:73-79`), and any segment crossing a canal is walkable only if the crossing remains over a surveyed road (`src/systems/field_route.gd:118-136`).

The result is not a meaningful risk/reward shortcut system. It is simply inconsistent: players can cross wherever they like, while the guide may route them far out of the way. If the design intent is free floodplain traversal, guidance should model shallow-water crossing as slower/less preferred rather than impossible. If the intent is meaningful barriers, the world needs actual deep-channel constraints. Given the explicit one-plane design and existing tests, the former is the safer direction.

## 5. Layout-quality assessment

### 5.1 Sightlines and visual composition

**Strong sightlines**

- The spawn alignment down the central street gives an immediate foreground/midground/background read: planters, hanging lamps, shopfronts, houses and the long road axis (`src/core/world.gd:1211-1216`, `src/world/street_art.gd:19-58`).
- The radio mast is a true macro-landmark. At 24 m it can be used for orientation over roofs and vegetation (`src/core/world.gd:967-980`).
- The finale’s golden gate/pavilion terminates the central southern axis with a distinct color and silhouette (`src/core/world.gd:998-1031`).
- The karst ring encloses the floodplain and prevents a featureless horizon (`src/core/world.gd:303-347`).

**Weak sightlines**

- Market, school and pump do not have comparably legible distant silhouettes. Their signs and tableaux work at 10–30 m, not across 100–200 m approaches.
- The world is flat; there are no legitimate high/low reveals, embanked vistas or compressed/shaded transition spaces. Even berms and boardwalks explicitly remain on the same movement plane (`src/core/world.gd:1418-1420`).
- Fog and moonlight create mood but mute distant color separation (`src/core/world.gd:260-270`). Because shadows are disabled on the directional light (`src/core/world.gd:266-270`), massing and silhouette must do most of the work.
- The karst ring is continuous and radially generated. It encloses, but it is not a reliable compass unless its western/eastern authored differences are visually obvious in play.

### 5.2 Navigation legibility

Positive mechanisms already present:

- A route-card system exists, can be toggled, and can be pinned from the map (`src/core/main.gd:2158-2173`).
- The map receives road/canal data and district/site markers (`src/core/main.gd:2255`).
- Roads have physical signs at landmarks and junction-adjacent buildings; the school records walk even has a bespoke wayboard (`src/core/world.gd:434-493`).
- Every encounter yard has a low physical route plate beside its entrance (`src/core/areas.gd:1341-1368`).

However, physical wayfinding is subordinate to the UI—and the UI guidance has an initial-state contradiction:

- `field_route.gd` declares guidance enabled by default (`src/systems/field_route.gd:13`), but `_new()` calls `route_card.load_choice()` with no data (`src/core/main.gd:929`), and that empty load explicitly sets `enabled=false` (`src/systems/field_route.gd:32-39`). A pin enables it (`src/systems/field_route.gd:44-47`), but a new player who does not understand the map/toggle flow may receive no chevron guidance at all.
- The route trail is intentionally short-range: at most nine brass chevrons, only over the next three path segments and no farther than about 14 m ahead (`src/systems/field_route.gd:240-292`). That is a useful local confirmation, but it cannot substitute for distant landmarks or legible junctions on 100–200 m journeys.
- The route search itself is capped at 480 expansions (`src/systems/field_route.gd:6-12`, `src/systems/field_route.gd:173-200`) and reports “Return to a clear path” when no usable route/current step is found (`src/systems/field_route.gd:217-227`). Long-distance guidance is therefore a service layered over an approximate graph, not a direct consequence of the authored road topology.
- Distant sites frequently have no visual spur at all due to the 44 m cutoff (`src/core/world.gd:1436`).
- Yard route plates identify the destination only once the player is already at the entrance; they do not help the player choose a route across the field.
- The four main branches do not have distinct road-edge languages strong enough to identify them at a glance. Materials differ subtly, but silhouettes and recurring props are not yet district-specific.
- The central street splits in a staggered way: pump/tower choices begin at z=27 while market and school choices occur at z=−46 and z=−103 (`src/core/world.gd:414-418`). That avoids a six-way intersection, but it also means players can travel a long way south before discovering they should have gone north.

### 5.3 Repetitive areas

1. **Encounter-yard grammar.** The same rim dimensions, central lane, two lamps, rear equipment placement, side rubble/grass and entrance plate repeat across all twenty sites (`src/core/areas.gd:324-374`, `src/core/areas.gd:981-1018`). Different set dressing changes the noun, not the sentence structure.
2. **Canal edges.** Both canals use the same three boardwalk z-ranges and mirrored bank x positions (`src/core/world.gd:1445-1454`), despite very different narrative roles: the west canal is village infrastructure; the east canal is the far-bank threshold.
3. **Hinterland vegetation.** Deterministic vegetation excludes roads/sites/centers but otherwise populates broad fields using a small set of palm/tree recipes (`src/core/world.gd:1104-1157`). This creates texture, not orientation.
4. **House kit repetition.** `_house()` variations and composed neighborhoods prevent literal duplication, but most structures share similar stilt-house proportions and roof masses (`src/core/world.gd:1174-1217`). At distance, the residential midground can blur together.

### 5.4 Landmark density

Numerically, the map is not empty. Six primary anchors over a 400×400 m field average one major destination per ~26,700 m², equivalent to a notional 163 m spacing. Adding the twenty encounter yards gives twenty-six gameplay destinations, or one per ~6,150 m², equivalent to a notional 78 m spacing (derived from `src/core/world.gd:16` and `src/core/areas.gd:7-26`). The nearest-neighbor distance between encounter sites ranges from about 32 m to 78 m (derived), which is reasonable for an on-foot RPG.

The experiential density is much lower than those averages suggest:

- The six primary anchors sit 120–155 m from the hub (derived), so many journeys begin with a 20–30 s commitment before reaching new interactive content.
- Side sites are grouped into outer radial chains. Large connective bands between chains have buildings and plants but few readable destinations.
- Most buildings are repeated-use residential shells rather than landmarks. They increase object count without increasing orientation value.
- True high-contrast vertical landmarks are sparse: one dominant radio mast, one golden southern terminus, and a mid-height pump assembly. Market and school have local signs but no equivalent distant shape (`src/core/world.gd:769-797`, `src/core/world.gd:944-1031`).

Thus the issue is not “add more POIs” everywhere. It is uneven **recognition density**: the player often has something physically nearby but nothing that helps them decide where they are or where to go next.

### 5.5 Dead zones and boring stretches

These are not always literally empty; they are **decision-poor** or **story-poor**:

- **Far west/southwest market perimeter:** Kiln, Weigh House and Shadow Theatre extend to x≈−180/z≈−167, but the three farthest receive no `_river_approaches()` spur under the 44 m rule. Hinterland houses exist around `[-155,-132]`, `[-136,-141]`, `[-65,-147]`, `[-57,-161]` (`src/core/world.gd:1090-1098`), yet they are generic shelter shapes rather than navigational episodes.
- **South/southeast school field:** Observatory, Botany, Letterpress and Mask Workshop form a long outward chain. Typeset and masks are 70+ m from the nearest core road in the static reproduction, and masks is across the east canal.
- **Northwest/northern pump perimeter:** Pots, Seed Bank, Mill and Dry Dock spread over a broad arc. There is no northern outer lane; the west levee stops at the pump anchor (`src/core/world.gd:419-420`).
- **Tower far field:** Kites just misses the spur cutoff, while Battery/Gong across the east canal cannot connect to a same-bank core road at all. The east crossings exist, but they are isolated objects rather than part of an authored route system.
- **East–west midfield:** Areas around x≈±50–110, z≈−30..+40 contain paddies, vegetation and scattered neighborhoods (`src/core/world.gd:1456-1488`, `src/core/world.gd:1174-1191`) but few unique uses. They are traversable space rather than memorable space.

### 5.6 Where a new player is likely to get lost or bored

1. **At the first broad objective choice.** The player sees a rich central street but receives four quadrant targets. Without reading the map carefully, “which branch belongs to which district?” is not answered by silhouette.
2. **At the north junction `(0,27)`.** Pump and tower diverge from nearly the same point. If the route card is off or the player is exploring, both diagonals can look similarly residential.
3. **After finishing a tier-1/2 side site.** The next site is often 30–50 m away in open field with no continuous physical trace. Players will follow the HUD chevron, not the world.
4. **On school↔tower or market↔school cross-district travel.** Road-following is inefficient; direct field crossing is faster but visually featureless. Either choice has a cost: time or boredom.
5. **At the east canal.** The player can wade anywhere physically, but the route card treats it as a wall except at crossings. This is especially confusing around Mask Workshop, Battery Exchange and Rain Gong Pavilion.
6. **During the finale approach.** The golden terminus is strong, but the 155 m spine offers few lateral choices after the school junction; the player is mostly executing a straight line.

## 6. Environmental-storytelling assessment

### 6.1 Existing strengths

The project already has a strong narrative-material vocabulary:

- **Flood memory is physical, not just textual.** Mali’s counter carries mineral tide lines and a hand-painted B.E. 2547/2004 high-water benchmark (`src/world/mali_shop_set.gd:31-69`). Flood staffs appear in the street and school area (`src/world/street_art.gd:50-58`, `src/world/street_art.gd:362-367`).
- **Lives continue around the mystery.** Radio repair, net mending, tea, fish baskets, produce, jars, motorbike, power poles and market arcade make the village feel occupied (`src/world/street_art.gd:148-227`, `src/world/market_runoff.gd:130-224`).
- **The main mystery has geographically appropriate evidence.** Far-shore and ice-ledger clues sit near market/canal logic; school photo evidence sits near the records/school cluster; pump/father/reply evidence sits near the pump; Fon and recordings sit near tower/finale (`src/story/narrative_props.gd:5-13`).
- **The lower-pier warning has a real place.** The flood-stained ticket cabinet at the lower pier (`src/world/district_detail.gd:435-465`) and the ferry offrice ledger / annex map clues (`src/world/district_interiors.gd:454-464`) create a satisfying cross-reference.

### 6.2 Missed opportunities

1. **Story beats are points, not trails.** Evidence stations are mostly self-contained pedestals. The game rarely uses mud tracks, cargo traces, cable runs, flood debris or repair marks to lead from one beat to the next.
2. **The “high road” is not yet a spatially meaningful choice.** The finale quest says the correct route is the high road (`src/story/quest_data.gd:50-60`), but the map is flat and route options are radial spokes. There is no legible high/low contrast that a player can understand before being told.
3. **The east/far bank lacks a separate visual identity.** It should feel more uncertain, less maintained and more mythologized than the west village. Currently both canals share repeated boardwalks, while the far bank mostly contains ordinary fields plus three encounter yards.
4. **Side-site stories do not sufficiently leak into their approaches.** Each yard is a complete diorama once arrived at, but there is little evidence leading toward it: no trail of ice melt toward Rice Storehouse, silk threads toward the weavers, type fragments toward Letterpress, or wire offcuts toward the spool depot.
5. **Generic hinterland houses do not participate in the main story.** They could become witness houses, evacuated houses, relay taps, ferry-family homes or flood-refugee shelters through small procedural prop kits.
6. **Canals are infrastructurally underdeveloped.** They have water reflections, reeds and some skiffs/boardwalks, but few mooring cleats, depth staffs, sluice branches, repair plates, delivery landings or flood-sorting debris that would explain how the village uses them.

## 7. Procedural-generation constraints and invariants

Any improvement must respect these existing constraints:

- The build order is load-bearing because later districts use earlier road/zone data (`src/core/world.gd:69-73`).
- Geometry is deterministic under seed 4179 (`src/core/world.gd:76`).
- Geometry is batched; tools/tests inspect committed painted mesh faces rather than node-specific implementation details (`src/core/world.gd:54-61`).
- There are at least 40 independent structural shells; walls and roof/eave envelopes must not intersect (`tests/building_parcels.gd:43-56`).
- Encounter-yard geometry must not intrude into the school shell (`tests/building_parcels.gd:57-62`).
- Real walking must remain possible through the west-bank alley and east rice parcels (`tests/building_parcels.gd:64-67`).
- Landing signs must be physically visible from the fixed entrance eye position; seat collision and walkway clearance are tested (`tests/landing_services.gd:46-58`).
- Mali interaction and the camp shelter must still focus/heal correctly (`tests/landing_services.gd:59-73`).
- Exactly twenty independent site IDs, entrances, authored encounters, completion states and persistence must survive (`tests/field_sites.gd:26-61`).
- Rain Gauge Garden’s trigger, foes, stations, completion and reload persistence are specifically regression-tested (`tests/building_parcels.gd:68-99`).
- Site placement clearance is 22.5 m (`src/core/world.gd:14`), and encounter dressing deliberately keeps hard props outside gameplay lanes/probe points (`src/core/areas.gd:981-984`).
- Encounter-yard geometry is seed-independent, packed into two vertex-colored material batches, and intended to be nonblocking decoration over the existing terrain/building collision model (`docs/PRODUCTION_GUIDE.md:32-36`).
- The documented stage probe requires empty capsule space at every center, station and encounter-spawn sample, plus traversable terrain beneath each sample (`docs/PRODUCTION_GUIDE.md:106-116`).
- All pairwise site anchors must remain more than 18 m apart (`docs/PRODUCTION_GUIDE.md:117-119`).
- Thresholds and boardwalks are intentionally flush with the single movement plane (`src/core/world.gd:3-4`, `src/core/world.gd:1418-1420`).

## 8. Recommended improvements

These recommendations are ordered by design value, not implementation order. Section 9 gives the safest implementation sequence.

### 8.1 Make every district readable at 100–150 m

Add a parametric **district silhouette generator** rather than one-off towers:

- Market: a low but unmistakable ice-house chimney/cooling stack with faint pale vapor geometry, raised ice crane and indigo/white shade cloth.
- School: a taller white/ochre flag-and-bell frame above the records axis, echoing the existing flag/rain-measurement theme.
- Pump: strengthen the existing tank/wheel into a clearer tripod/waterwheel silhouette visible over vegetation.
- Tower: keep the radio mast dominant; do not equalize everything to its height.
- Finale: retain the gold pavilion as the unique southern terminus.

Use recipe tables containing height ranges, material families, prop attachments and clearance pads, then generate through the existing mesh batching path. Validate against `independent_shells` and `SITE_CLEARANCE`. The goal is not uniform height; it is **one readable vertical noun per district**.

### 8.2 Complete the route topology with three procedural connectors

Add generated lanes using the existing `_link_lane()` vocabulary, but solve their polylines against sites, canals, shells and vegetation clearance:

1. **East connector:** school→tower, roughly following the inner east bank but staying west of x=147. This is the highest-value missing link because school↔tower currently has a 1.82× road penalty.
2. **Northern high-road connector:** pump→tower. Make this the physically/story-wise legible “high road” with raised-looking berms, dry stone edging, relay posts and fewer waterlogged patches.
3. **Southern low-road connector:** market→school/finale edge. Let it feel more flood-exposed: damp stones, debris lines, low ferry furniture and occasional canal-side cuts.

These should not become collision walls. They are visual/cognitive routes across the same plane, consistent with the world philosophy (`src/core/world.gd:3-4`). The northern/southern contrast can be conveyed by materials, props and bank treatment without changing player collision.

### 8.3 Turn side-site access into loops, not spokes

Replace the single nearest-road test in `_river_approaches()` (`src/core/world.gd:1418-1443`) with a small **site-access graph generator**:

- For each wing, generate a narrow tier1→tier2→tier3→tier4→tier5 desire path.
- Add a return arc from tier 5 toward the district anchor or a neighboring connector, producing a loop rather than forced backtracking.
- Append the visual spur centerlines to the route-card road data or provide an equivalent guidance layer; currently painted spurs are not real road entries.
- Keep each yard entrance clear and preserve the 22.5 m clearance rule (`src/core/world.gd:14`).
- Treat 25 m as a target maximum gap between a site entrance and the nearest visible route trace.

This can be implemented one wing at a time and verified by counting generated connector segments.

### 8.4 Resolve the canal movement contradiction

Prefer a design consistent with the current flat world:

- Treat shallow canals as **crossable but low-preference** in route guidance, not impossible.
- Add procedural ford/stepping-stone clusters at meaningful locations, especially near the east crossings and near site desire paths.
- Use visual cues—reeds, slick stones, slow-water color, debris—to show why roads remain preferable.
- Keep bridges as orientation objects and story furniture rather than fake gates.

If deep channels are ever desired, make that a separate explicit design change with collision and tests; do not leave the current halfway state.

### 8.5 Differentiate the two canals and break their perfect repetition

Keep centerline data stable, but generate bank variation as visual shells:

- West canal: working village infrastructure—mooring cleats, ferry steps, delivery planks, ice crates, fish baskets, repaired bank stone and small sluice outfalls.
- East canal: far-bank threshold—leaning depth staffs, unclaimed baskets, broken line posts, thicker reeds, fewer maintained boards, older warning markers.
- Vary boardwalk lengths and z positions instead of mirroring the same three spans (`src/core/world.gd:1445-1454`).
- Add bank scallops/width variation as visual strips while preserving the central gameplay plane and route data.

This can be a seeded node generator along the canal at 25–40 m intervals, alternating type and side.

### 8.6 Build story trails through the connective tissue

Create small procedural clue chains, each four to six physical traces long:

- **Ice/far-bank trail:** ice slats, rope fibers, wet coin-like brass tags and basket scuffs from Market toward the west canal and lower crossings.
- **Photograph trail:** cropped print fragments, chalk house marks and child-height drawings leading from School toward the eastern evidence.
- **Relay trail:** ceramic insulators, wire offcuts, coffee-ring-like paper scraps and grounding stakes from Pump toward Tower.
- **High/low route trail:** dry sandals, unspoiled offering bowls and intact lantern paper along the high connector; mudlines, swollen wood and scattered warning paper along the low connector.

These should use tiny mesh batches and existing surface materials, be spaced 8–20 m apart, and avoid gameplay probe points. The point is to make navigation itself narratively rewarding.

### 8.7 Vary the twenty-yard spatial grammar

Preserve interaction offsets and gameplay safety, but parameterize the yard shell:

- Rotate or mirror whole yard compositions by 0/90/180/270 degrees or orient entrances toward the local approach path; transform floor dressing, station offsets and encounter-spawn samples together rather than rotating props alone.
- Vary rim radii and the amount of open foreground while retaining a tested clear central interaction area.
- Let some sites have side entrances, some a split foreground, and some a backing structure that partially wraps one flank.
- Keep console/station logical ordering unchanged even when their local coordinates are transformed.

Implement first on one low-risk site family, verify station focus/completion, then generalize. This will make the twenty sites feel less like copies of one arena.

### 8.8 Populate midfield with meaningful micro-landmarks, not random clutter

Use a constrained micro-POI generator along desire lines and connector roads every 35–50 m:

- flood gauge cluster;
- abandoned delivery sled;
- laundry/net drying line;
- small shrine/offerings;
- cable junction/post repair;
- ferry waiting bench;
- collapsed field awning;
- rice-tool cache.

Each recipe should have 2–5 mesh elements, a color/material signature and a story tag. Avoid full interactables unless needed; their role is orientation and narrative density. Cluster recipes differently by quadrant so the player can say “I am on the pump side” before seeing the pump.

### 8.9 Give hinterland settlements micro-identities

The fixed settlements at the map edges (`src/core/world.gd:1090-1098`) already prevent total emptiness. Upgrade a subset with procedural household kits:

- witness house: lamp, taped radio note, drying boots;
- evacuated house: tied shutters, raised objects, missing furniture;
- boat family: hull ribs, oar rack, net floats;
- relay tap house: ceramic insulators and wire entering the wall;
- flood refuge: bedding rolls, raised jars, food tins.

Do this as additive dressing around existing generated houses, preserving shell envelopes and alleys.

### 8.10 Compose junctions as visual decisions

At `(0,27)`, `(0,-46)`, `(-7,-103)` and district turnoffs, generate small “decision frames”:

- paired posts/gate fragments that frame the correct distant landmark;
- a district-colored enamel icon plus one physical object noun (ice block, book/rain gauge, valve wheel, wire insulator);
- a foreground lamp or planter offset that creates depth without blocking movement;
- subtle road-edge prop rhythm that changes after the branch.

The purpose is not more signage text. It is to make the player understand direction through composition.

## 9. Small verified implementation order

This sequence minimizes regression risk and gives each merge a measurable outcome.

1. **Add a map-metrics validation tool/test first.** Report: number of road segments, connector lengths, nearest visual path per site, canal-crossing policy, road/straight ratios, shell intersections and edge-coordinate constants. No visual change. This gives a baseline before moving geometry.
2. **Normalize map-boundary constants and guidance startup.** Decide what “400×400” means for visual ground, collision, route graph, save clamp and boundary walls. In the same small fix, decide whether route guidance really should start enabled; either preserve the declared default or teach/require the toggle explicitly. Verify existing tests unchanged.
3. **Implement the east school↔tower connector as the first route unit.** Target: authored/visual route distance below about 230 m and road/straight penalty under 1.25×, without entering shells or 22.5 m site clearances. Validate `building_parcels` and `field_sites`.
4. **Implement the northern pump↔tower high-road connector.** Introduce only 2–3 high-road material/prop motifs at first. Verify no collision or vegetation regression.
5. **Implement the southern low-road connector.** This should support the finale/high-road story contrast. Verify that the landing walkway and rest-shelter tests remain unchanged.
6. **Upgrade site access one wing at a time.** Start with Market because three of its five sites currently lack spurs. Require every site entrance to be within a defined distance of a visible connector and ensure those connectors are represented in route guidance. Repeat for Pump, School, Tower.
7. **Add the east-canal ford/stepping-stone language.** Do not alter collision. First fix guidance cost/consistency, then add visual nodes around z≈−122 and z≈104.
8. **Add one district silhouette per release step.** Start with Market, then School, then Pump; Tower already has one. After each addition, verify shell envelopes and sightline/collision constraints.
9. **Add junction decision frames.** One junction per step, beginning at `(0,27)`. Confirm they do not intrude into lane width or interaction probes.
10. **Add story trails one chain at a time.** Start with the relay trail because Pump and Tower already have strong thematic machinery. Then ice/far-shore, photograph, and high/low route traces.
11. **Vary yard orientation/composition only after access and metrics are stable.** Prototype on one defend or purge site with a single station, then extend. Re-run interaction completion for all twenty after generalization.
12. **Finally enrich midfield micro-POIs and hinterland identities.** These are highest-content but lowest-system-risk changes; they benefit from the route and silhouette work already being in place.

## 10. Success metrics for future revisions

A revised map should be able to assert or manually demonstrate:

- Every one of the 20 site entrances is within 25 m of a visible connector trace.
- School↔tower, pump↔tower and market↔school each have a meaningful visual route that does not require returning through the hub.
- No uninterrupted approach leg over 50 m lacks a landmark, story trace, vegetation composition or route decision.
- Market, school and pump are identifiable by silhouette before their interaction radii.
- Canal guidance and player movement use the same rules.
- The high road and low road are distinguishable before the finale warning is explicit.
- Existing interaction, collision, shell, landing-service and persistence tests continue to pass (`tests/building_parcels.gd:37-102`, `tests/landing_services.gd:38-77`, `tests/field_sites.gd:15-65`).

## 11. Bottom line

MONSOON already has a solid macro-layout, strong core vignettes and unusually disciplined procedural construction. Its problem is not lack of content; it is that **the connective spatial logic is weaker than the destinations**. The player is often better served by ignoring the roads, but crossing the open fields is less interesting than following them. The twenty sites are rich as objects yet repetitive as places, and the main story’s most important spatial ideas—far bank, lower pier, relay reply and high road—are not yet fully expressed as routes.

The highest-value improvements are therefore not more random props. They are: complete the loop topology, make route guidance consistent with the walkable world, give each district a distant silhouette, connect every side site visibly, and turn the roads/canals themselves into evidence-bearing narrative spaces. All of these can be implemented incrementally through the existing deterministic, batched, test-verified procedural pipeline.

---

## Former `audit-quests.md`

# Quest, narrative, and ending audit

Scope: read-only audit of the current MONSOON quest/narrative structure. This report is design evidence, not implementation. File and line citations refer to the working tree at audit time.

## Executive findings

1. **The authored fiction is already specific, but the campaign skeleton is almost identical in every district.** Each of the four main districts is: approach within 26 m and clear an automatic patrol, collect two radially placed evidence notes, solve a short text-node reconstruction at the receiver, clear a second spawned pack, then activate the receiver again. The shared state and flow are initialized in `src/core/main.gd:935-943`, notes are generated by the same loop in `src/core/main.gd:1143-1151`, evidence writes reconstruction bits in `src/core/main.gd:1398-1409`, the receiver chain is in `src/core/main.gd:1525-1575`, and the automatic approach spawn is in `src/core/main.gd:2315-2319`.
2. **Combat quantity is high even before optional sites.** Normal play makes the arrival patrol effectively mandatory because the two notes sit within 13 m of the receiver and the receiver is refused while any district echo is alive (`src/core/main.gd:1531-1533`). The post-reconstruction defense is also mandatory. That means about 4 market, 5 school, 6 pump, and 6 tower echo defeats before the finale, then 3+4+5 finale-wave enemies (`src/core/main.gd:1557-1562`, `src/core/main.gd:1731-1736`). Across all four districts this is 21 district enemies plus 12 finale enemies.
3. **The reconstruction fiction differs, but the interaction grammar does not.** All four instruments are short branching text menus whose plausible wrong answers merely set a retryable refusal and whose final node always offers the same two exits, `signal` and `seal` (`src/story/quest_routes.gd:6-8`, `src/story/quest_routes.gd:119-140`). Pump has one extra demonstration node; the others are the same three-step shape.
4. **Market already contains the best template for the desired direction.** The physical ledger is real object inspection, citation-gated deduction, explicit wrong-claim feedback, and an immutable editorial filing choice (`src/world/market_deduction.gd:5-28`, `src/world/market_deduction.gd:88-111`; UI flow tested in `tests/market_ledger.gd:73-106`). However, it feeds only one evidence bit and is then duplicated by the simpler market reconstruction menu. It is also disabled in every co-op mode (`src/core/main.gd:837-849`).
5. **Several deep world systems exist but are disconnected from the main investigations.** The ferry office and school annex produce durable evidence (`src/world/district_interiors.gd:454-464`, `src/core/main.gd:1371-1383`) but do not advance any reconstruction. The pump bypass lever is a persistent environmental mechanism (`src/world/pump_gallery.gd:195-213`, `src/core/main.gd:1345-1353`) but only pays a fragment. The Far Shore overload already implements paced two-wave survival with recovery pauses (`src/systems/field_ambush.gd:34-74`, `src/systems/field_ambush.gd:84-112`) but is optional post-pump content.
6. **The twenty side yards are honest encounter yards, not twenty quests.** They use only four grammars: ordered three-station sequence, unordered three-station collect, cumulative hold, and purge. Every kind additionally requires killing every spawned enemy (`src/core/areas.gd:74-97`). `docs/PRODUCTION_GUIDE.md:37` already acknowledges that these are shared encounter grammars, not bespoke minigames.
7. **Wrong choices are mostly recoverable, but consequences are often invisible or incoherent.** Reconstruction refusals, wrong signal cadence, salvage mistakes, and market wrong deductions are safe and explanatory. In contrast, immutable consent decisions can silently close the fifth ending; the reversible Mali stance can be changed at any time; and market's filing policy can contradict the later reconstruction `signal`/`seal` decision because both are stored independently.
8. **The endings are well written, but their mechanical evidence is thin.** Witness is gated only by any four completed yards plus the current Mali stance (`src/story/story_arc.gd:10-20`, `src/core/main.gd:2078-2087`). The mandatory finale never asks the player to relay or verify the high-road warning; it is three combat waves followed by a tape and an editorial choice (`src/core/main.gd:1724-1742`). Epilogues select only one district artifact according to a fixed per-ending priority (`src/story/story_arc.gd:30-45`), so mixed signal/seal decisions are mostly invisible.
9. **No wrong reconstruction or deduction choice appears capable of creating an unwinnable save.** The genuine hard stop is death, which ends the expedition by design (`src/core/main.gd:1796-1805`). The bigger risks are repeated no-reward combat after reload, hidden optional-ending lockout, and save-schema fragility as new mechanics are added.
10. **Recommended direction:** do not add four large new quest systems. Reuse the existing evidence-bit/save shell, the market document-inspection model, the QR reducer pattern, the signal console, echo telegraph/counter mechanics, the pump bypass, the Far Shore wave controller, and the two interiors. Make each district's *means of proof* distinct while preserving the same compact checkpoint contract.

---

## 1. Exact current quest structure

### 1.1 Main campaign state machine

The four main district IDs are `market`, `school`, `pump`, and `tower`; the canal landing is a separate `finale` spot (`src/core/main.gd:34-39`).

For each district `rp`, a fresh run creates:

```gdscript
{"read":[], "solved":false, "challenge":0, "done":false, "spawned":false}
```

at `src/core/main.gd:935-936`. Additional state is stored under dynamic keys:

- `progress["recon_"+rp]`: reducer state for the reconstruction instrument (`src/story/quest_routes.gd:77-87`).
- `progress["market_deduction"]`: versioned market ledger state (`src/world/market_deduction.gd:5-8`, `src/world/market_deduction.gd:38-56`).
- `progress["narrative"]`: versioned optional-clue state (`src/story/narrative_progress.gd:13-15`).
- `progress["districts"]`: side-yard states (`src/core/main.gd:943`, `src/core/areas.gd:74-75`).
- `progress["final_waves_cleared"]`: checkpoint written only after a full finale wave (`src/core/main.gd:1784-1788`).
- `progress["indoor_evidence"]`, `progress["gallery_bypass"]`, `progress["far-shore-overload"]`, `progress["stance"]`, `progress["gear"]`, `progress["records"]`, and `progress["ending"]` for the adjacent systems (`src/core/main.gd:937-943`, `src/core/main.gd:1345-1353`, `src/core/main.gd:1371-1383`, `src/core/main.gd:1885-1897`).

The whole `progress` dictionary is stored inside the RPG save's `extra` object on every write (`src/core/main.gd:1001-1003`). On continue it is restored wholesale, the narrative reducer is migrated, side live state is cleared, `spawned` is reset to false, and finale progress is restored only as fully cleared waves (`src/core/main.gd:960-994`).

### 1.2 Shared district loop

The exact normal loop is:

1. **Approach trigger.** Within 26 m of an incomplete district, if `spawned` is false, a patrol is spawned: 3 echoes for pump/tower, 2 for market/school (`src/core/main.gd:2315-2319`). These enemies are ordinary regional echoes generated by `_spawn_pack` (`src/core/main.gd:1744-1766`).
2. **Two evidence notes.** `_build_markers` places two notes on a 13 m circle around the district center, using only the district index and note index for direction. Both are titled generically as Evidence 1/2 except that market-note-0 is presented as an rice ledger (`src/core/main.gd:1143-1151`, `src/core/main.gd:1269-1273`).
3. **Evidence collection.** Reading a note appends its ID to `progress[rp].read`, grants 24 XP once, plays a clue cue, shows the district `line` or `reveal` text, and writes bit 0 or 1 into `progress["recon_"+rp]` through `QR.observe` (`src/core/main.gd:1398-1409`, `src/story/quest_routes.gd:89-93`). The order of the two notes does not matter.
4. **Receiver access.** The receiver focus is hidden until both notes are read and all live district echoes are dead (`src/core/main.gd:1278-1285`). `_altar` repeats those gates with bilingual feedback (`src/core/main.gd:1525-1533`).
5. **Reconstruction.** `_recon_open` rebuilds the bit mask from the read IDs, opens the text choice panel, and `_recon_answer` writes reducer state after every click (`src/core/main.gd:1577-1604`). Wrong nonterminal answers set `refusal` and prepend explanatory feedback; they do not mutate evidence or resources (`src/story/quest_routes.gd:119-130`). The accepted terminal destination writes `ending` as `signal` or `seal` (`src/story/quest_routes.gd:133-136`).
6. **Physical response.** Completing reconstruction immediately re-enters `_altar` (`src/core/main.gd:1597-1603`). Market/tower set `solved` directly, school first requires a manual pulse, and pump checks/spends energy (`src/core/main.gd:1534-1556`). A post-reconstruction combat pack is spawned before the player leaves the receiver interaction (`src/core/main.gd:1557-1560`).
7. **Final activation.** After that pack is defeated, the player activates the same receiver again. This sets `done`, awards the encounter, heals 42 HP, refills energy to 100, unlocks the Jade Spool at three restored districts, writes the save, and plays a cinematic for market/pump/tower only (`src/core/main.gd:1561-1575`).

The objective strip independently reconstructs this state machine as text: clear interference, inspect clues 0/2, test clues, pulse Side B, or return to the receiver (`src/core/main.gd:2095-2128`). Route guidance can retarget to the first unread note near a district (`src/core/main.gd:2198-2209`).

### 1.3 District-by-district mechanics today

| District | Authored premise | Actual unique mechanics | Reconstruction correct path / terminal | Completion aftermath |
|---|---|---|---|---|
| Market | Read Mali's rice ledger and recover a ferry token (`src/story/quest_data.gd:6-15`) | **Only real deep investigation currently:** solo players must use the physical ledger for `market-note-0`; co-op falls back to the generic note path. The deduction compares three documents, then files `route_only` or `seal_original` (`src/world/market_deduction.gd:5-28`, `src/core/main.gd:837-849`). | `lift → mirror → copy` for signal or `wrap` for seal (`src/story/quest_routes.gd:13-22`); integration uses the same verbs (`tests/integration.gd:47-53`). | 2+2 mandatory echo waves, market runoff visual restoration (`src/core/main.gd:2215-2221`), cinematic, filed-evidence map annotation (`src/core/main.gd:2241-2247`). |
| School | Find the uncropped class negative (`src/story/quest_data.gd:17-26`) | After the text reconstruction, the player must manually pulse the receiver to align Side B (`src/core/main.gd:1540-1546`, `src/core/main.gd:1817-1820`). Yaem verbally points to the records annex (`src/core/main.gd:1425`), but the annex drawer is not quest evidence. | `slide → mast → trace` or `sleeve` (`src/story/quest_routes.gd:28-37`). | 2+3 mandatory echo waves. **No school completion cinematic** because `_film` is limited to market/pump/tower (`src/core/main.gd:1575`). |
| Pump | Recover/understand the relay log (`src/story/quest_data.gd:28-37`) | Energy must be at least 60, then 50 is spent (`src/core/main.gd:1547-1553`). This is resource friction, not an acoustic test. The bypass lever and Far Shore loop exist but are optional/disconnected (`src/world/pump_gallery.gd:195-213`, `src/systems/field_ambush.gd:34-47`). | `far → wait → call` or `log`; optional `loop` node demonstrates local echo (`src/story/quest_routes.gd:43-54`). | 3+3 mandatory echo waves, pump cinematic. Optional post-completion test loop can be started only when pump is done (`src/core/main.gd:1195`). |
| Tower | Recover/splice Fon's route message (`src/story/quest_data.gd:39-48`) | No unique noncombat interaction beyond the themed text instrument. Its spawned combat is more distinct because the first tower echo is a Dial Sentinel (`src/core/main.gd:1757-1765`). Fon becomes visible only after tower completion (`src/core/main.gd:1182-1189`). | `cue → splice → monitor` or `case` (`src/story/quest_routes.gd:60-69`). | 3+3 mandatory echo waves, tower cinematic, Fon actor visible. |

Important details:

- `quest_data.gd` still describes fetch objectives such as “recover the ferry token” and “recover the relay log” (`src/story/quest_data.gd:8`, `src/story/quest_data.gd:30`), but the actual objective strip uses generated state text instead (`src/core/main.gd:2095-2128`). The `item` and `detail` fields are not part of progression, and the audit found no runtime consumer of `Q.ORDER`; district order is instead hardcoded through `PROVINCES` (`src/core/main.gd:34-39`) and fixture/test arrays.
- The market ledger and QR market instrument overlap. Both reconstruct the same bus/ice/lower-landing facts in different granularity (`src/world/market_deduction.gd:9-24`, `src/story/quest_routes.gd:13-22`).
- The market ledger's filing policy and the QR terminal choice are independent save facts. A player can file `route_only` and later choose `seal`, or vice versa. Nothing reconciles that contradiction (`src/world/market_deduction.gd:103-111`, `src/story/quest_routes.gd:20-22`).
- The pump focus rule appears to contain a real defect: `_focus_candidate` checks `progress["recon_pump"].complete` (`src/core/main.gd:1278-1283`), but QR's persisted state has only `district`, `seen`, `node`, `ending`, and `refusal`; `complete` exists only in the transient panel/answer result (`src/story/quest_routes.gd:77-87`, `src/story/quest_routes.gd:95-121`). Thus that hiding rule never fires. The energy refusal still works inside `_altar` (`src/core/main.gd:1547-1550`).

### 1.4 Optional seven-clue chain and private receiver

Seven optional clue IDs are `ack`, `far_shore`, `childhood`, `kla`, `father`, `fon`, and `recordings` (`src/story/narrative_text.gd:3-4`). Each clue has bilingual prop/title/body/subtitle/read text and up to three actions (`listen`, `mark`, plus `seal` for recordings and always-available `rush`) (`src/story/narrative_text.gd:9-80`, `src/story/narrative_text.gd:94-107`).

The reducer contract is unusually clear:

- Optional clues never gate the regular finale (`src/story/narrative_progress.gd:1-4`).
- `listen` normalizes to `care`; `mark` normalizes to `neutral`; `rush` writes nothing and can be revisited (`src/story/narrative_progress.gd:36-41`).
- Committed decisions cannot be overwritten (`src/story/narrative_progress.gd:92-97`).
- At least four clues open the reveal flag (`src/story/narrative_progress.gd:106-115`).
- The exact private reply pattern is `tap, tap, wait, tap`; it is available only after `far_shore`, `childhood`, and `recordings` (`src/story/narrative_progress.gd:9-10`, `src/story/narrative_progress.gd:117-147`).
- Wrong cadence gives explicit feedback and does not commit state (`src/core/main.gd:1672-1686`; tested in `tests/narrative_blackbox.gd:173-179`).
- `last_reply` requires all seven clues, a matched signal, `care` for both `fon` and `recordings`, and at least two additional care decisions (`src/story/narrative_progress.gd:149-159`).

This chain is robust mechanically, but it is invisible as a chain: there is no journal, and STATUS still lists the quest journal as missing (`docs/STATUS.md:17-20`). It is also not a guest-facing co-op system: guests return immediately from `_read_narrative` (`src/core/main.gd:1617-1620`), and the host's world snapshot broadcasts district/cache state but not `progress["narrative"]` (`src/systems/coop_game.gd:516-524`, `src/systems/coop_game.gd:571-582`).

### 1.5 Finale and endings

After `_restored()==4` (`src/core/main.gd:1718-1722`), the landing receiver can be activated. Each activation increments `final_wave` and spawns `2+final_wave` enemies, for waves of 3, 4, and 5. Wave 3's first enemy is the Dead Channel boss (`src/core/main.gd:1724-1736`, `src/core/main.gd:1757-1765`). Only fully cleared waves are persisted (`src/core/main.gd:1784-1788`, `src/core/main.gd:980-983`).

After wave 3, the player activates the receiver again, watches the `last_tape` cinematic once, and receives the ending choice panel (`src/core/main.gd:1738-1742`, `src/story/cinematic.gd:322-343`). The base choices are:

- `broadcast` — A Voice That Carried
- `archive` — Room at the Edges
- `silence` — An Unsent Tape
- `witness` — The Second Frequency, inserted only when at least four side yards are done and current stance is `listen`

(`src/story/story_arc.gd:3-20`). `last_reply` is appended if the hidden-chain predicate passes (`src/core/main.gd:1708-1716`). `_end` revalidates the selected route, and `_net_ending` writes `progress.ending`, banks the run, and plays either the normal ending or reply cinematic (`src/core/main.gd:1876-1897`).

The epilogue evidence system has correct bilingual artifact lines for each district's `signal`/`seal` decision (`src/story/story_arc.gd:24-29`), but it returns only the first matching artifact in a fixed order per final route (`src/story/story_arc.gd:30-45`).

### 1.6 Exact side-site mechanics

The side-yard manifest is `src/core/areas.gd:6-27`. The reducer is `src/core/areas.gd:74-97`; spawning/interactions are `src/core/main.gd:1905-1961`; objective text is `src/core/main.gd:2095-2108`.

| Wing | Site | Kind | Required objective besides killing all foes |
|---|---|---|---|
| Market | Rice Storehouse (`icehouse`) | sequence | coil → wheel → chute; 1 echo |
| Market | Silk Weavers' Court (`looms`) | collect | 3 shuttles any order; 2 echoes |
| Market | Dragon Kiln (`kiln`) | defend | 12 cumulative seconds in radius; 3 echoes |
| Market | Rice Weigh House (`weighhouse`) | sequence | tare → weight → ticket press; 3 echoes |
| Market | Shadow Theatre (`shadow`) | purge | none; 4 echoes including Dead Channel |
| School | Rain Gauge Garden (`rainlab`) | collect | 3 gauges any order; 2 echoes |
| School | Tin Roof Observatory (`observatory`) | sequence | azimuth → lens → eyepiece; 2 echoes |
| School | Orchid Shade House (`botany`) | defend | 14 cumulative seconds; 3 echoes |
| School | Letterpress Room (`typeset`) | collect | 3 printing blocks any order; 4 echoes |
| School | Mask Workshop (`masks`) | purge | none; 4 echoes including Dead Channel |
| Pump | Three-Gate Sluice (`sluice`) | sequence | intake → balance → outflow; 2 echoes |
| Pump | Fish Trap Yard (`pots`) | collect | 3 trap tags any order; 3 echoes |
| Pump | Terrace Seed Bank (`paddy`) | defend | 15 cumulative seconds; 3 echoes |
| Pump | River Paddle Mill (`mill`) | sequence | axle → belt → hopper; 4 echoes |
| Pump | Long-tail Dry Dock (`boatyard`) | purge | none; 4 echoes including Dead Channel |
| Tower | Kite Signal Field (`kites`) | collect | 3 pennants any order; 2 echoes |
| Tower | Battery Exchange (`battery`) | sequence | isolator → cell → line contact; 2 echoes |
| Tower | Rain Gong Pavilion (`gong`) | defend | 16 cumulative seconds; 3 echoes |
| Tower | Wire Spool Depot (`relay`) | collect | 3 cable leads any order; 4 echoes |
| Tower | Storm Listening Array (`antenna`) | purge | none; 4 echoes including Dead Channel |

Mechanical constants:

- Ordered sequences reject any station until all previous bits are set (`src/core/areas.gd:84-88`).
- Hold time accumulates only while the player is within 7 m of the yard center (`src/core/main.gd:2289-2292`), but it continues regardless of whether enemies are alive.
- Kill count increments only by one per defeat event (`src/core/areas.gd:92-94`).
- Completion always requires `kills == foe count`; sequence/collect additionally require all station bits, defend additionally requires hold time, purge requires nothing else (`src/core/areas.gd:96`).
- All enemies are spawned at once when the yard starts (`src/core/main.gd:1913-1931`). Therefore the player can kill every enemy first, then click stations or stand in the ring with no remaining pressure; this is exactly how the native fixture completes sites (`tests/field_sites.gd:37-49`).
- Wrong/repeated sequence interaction produces the same generic message for every site (`src/core/main.gd:1942-1945`).

The total optional-yard combat commitment is 59 enemies if all 20 are completed. The lowest-cost route to any four completions is still several combat encounters plus four objective rituals, because there is no noncombat yard.

---

## 2. Repetition analysis

### 2.1 Main campaign repetition

The shared verbs are:

1. walk to receiver radius,
2. kill patrol,
3. pick up note A/B,
4. activate receiver,
5. choose correct text branches,
6. kill defense,
7. activate receiver again.

The only distinctions are:

- market's genuinely different ledger for one bit;
- school's extra manual pulse;
- pump's energy cost;
- tower's sentinel-heavy combat and receiver text.

These are small variations on the same quest shell. In particular, the school pulse and pump energy cost do not change the *investigation*. They are activation requirements after the deduction is already solved.

Evidence is not artifact-specific either: the toast is selected by how many note IDs are already in `read`, not by which note was found, so either physical note can be “the first clue” with the same text (`src/core/main.gd:1398-1409`). The notes therefore function as two interchangeable pickup bits rather than two distinct observations.

The text itself is much richer than the mechanics. For example, the school instrument already describes mask sliding, layer registration, and a loudspeaker arrow (`src/story/quest_routes.gd:28-37`), while the tower instrument describes cueing tape, room tone, and a private lullaby (`src/story/quest_routes.gd:60-69`). These are natural physical interactions, but today they are only menu labels. Because wrong branches are costless and immediately retryable, the menu can also be brute-forced; the challenge is reading patience rather than deduction.

### 2.2 Combat sandwich and repeat-after-load behavior

Every district has combat both before evidence reconstruction and after it. This creates a predictable “clear → fetch/read → menu → clear” rhythm four times in a row.

The reload behavior can add further no-reward repetition:

- live enemies are not serialized;
- `spawned` is reset false on continue (`src/core/main.gd:972`);
- reward IDs include whether the district was solved at spawn time (`src/core/main.gd:1754`), and one-shot rewards are keyed in `encounters` (`src/core/rpg.gd:73-90`).

Thus a quit after the post-reconstruction wave starts can cause a fresh wave on reload. Because prior reward IDs already exist, some or all of that repeated combat may pay no additional reward. This is not unwinnable, but it is grind without benefit.

A related checkpoint limitation exists in side yards: only the kill *count* is persisted. On restart after a load, `_begin_area` skips that many leading entries in the authored foe array and spawns the suffix (`src/core/main.gd:1913-1927`), even though the player may not have killed those exact leading entries. Completion remains possible because the number of remaining kills matches the number of respawned enemies, but enemy composition and per-index reward IDs can diverge from what actually happened. This is another reason future wave redesign should store additive spawn/defeat bitsets rather than reinterpret `kills`.

### 2.3 Side-site repetition

There are only four grammars across twenty sites:

- 6 sequence sites: Rice Storehouse, Rice Weigh House, Tin Roof Observatory, Three-Gate Sluice, River Paddle Mill, Battery Exchange;
- 6 collect sites: Silk Weavers' Court, Rain Gauge Garden, Letterpress Room, Fish Trap Yard, Kite Signal Field, Wire Spool Depot;
- 4 defend sites: Dragon Kiln, Orchid Shade House, Terrace Seed Bank, Rain Gong Pavilion;
- 4 purge sites: Shadow Theatre, Mask Workshop, Long-tail Dry Dock, Storm Listening Array.

Within each grammar only the skin and order labels change. The sequence order is already printed in the goal text, so the “sequence” is instruction-following rather than deduction. The collect stations are visible markers, so collection is not observation. Defend is a timer after the initial enemies are dead. Purge is ordinary combat with a tier-5 enemy included.

### 2.4 What is already not repetitive

The project does not need a new interaction philosophy; it needs to propagate existing good patterns:

- physical evidence manipulation and citation-based deduction in market (`src/world/market_deduction.gd:88-111`);
- safe, exact wrong-input feedback in salvage (`src/systems/salvage.gd:1-3`, `src/systems/salvage.gd:15-42`);
- paced wave survival with recovery in the optional pump trial (`src/systems/field_ambush.gd:52-74`);
- echo-specific counterplay in the Dial Sentinel's twelve-o'clock latch (`src/core/echo.gd:122-137`);
- optional clue decisions stored as pure data (`src/story/narrative_progress.gd:1-4`);
- walkable interiors with persistent physical evidence (`src/world/district_interiors.gd:454-464`).

---

## 3. Choice, consequence, and feedback audit

### 3.1 Choice types currently present

| Choice | Persistence | Current consequence | Feedback quality |
|---|---|---|---|
| Reconstruction wrong branch | `refusal` string in `recon_*` | None; retryable | Good: exact contradiction is prepended (`src/story/quest_routes.gd:113-130`) |
| Reconstruction `signal`/`seal` | permanent in `recon_*` | One possible epilogue artifact sentence | Weak/opaque; no immediate world or NPC consequence |
| Market deduction wrong conclusion | no state mutation | None; retryable | Strong: explains which evidence contradicts it (`src/world/market_deduction.gd:88-101`) |
| Market filing policy | permanent `market_deduction.policy` | Mali testimony/reaction, map annotation | Moderate; can contradict later QR choice |
| Narrative `listen`/`mark`/`seal` | permanent normalized `care`/`neutral` | Hidden fifth-ending eligibility | Mechanically robust but consequence is invisible |
| Narrative `rush` | not written | Leaves clue available | Good recoverability (`src/story/narrative_progress.gd:36-41`) |
| Signal cadence | pending input local until correct | Hidden fifth-ending prerequisite | Good wrong-cadence feedback, no penalty (`src/core/main.gd:1672-1686`) |
| Mali stance `listen`/`preserve` | overwritable `progress.stance` | Witness gate and Mali line | Weak: can be reselected at any time; no corroborating action (`src/core/main.gd:533-547`, `src/core/main.gd:2084-2087`) |
| Side-yard wrong station | no state mutation | None; retryable | Safe but generic and unhelpful (`src/core/main.gd:1942-1945`) |
| Final ending | ends run | Ending cinematic/epilogue, run over | Strong final consequence, but no explicit confirmation that the expedition is ending |

### 3.2 Unwinnable-save assessment

No wrong deduction, wrong reconstruction branch, wrong cadence, wrong salvage attempt, wrong side-station order, or low-energy pump attempt permanently blocks progress. Energy can be restored by waiting/refitting/merchant/rest; refusal states are informational rather than punitive.

The only meaningful lockouts are intentional end states:

- death ends the active expedition (`src/core/main.gd:1801-1805`);
- choosing any ending ends the active expedition (`src/core/main.gd:1885-1897`);
- immutable consent decisions can make `last_reply` impossible in that run, but the four regular endings remain available. Tests intentionally protect immutability (`tests/narrative_blackbox.gd:170-184`).

Therefore future design should preserve “consequential but not save-breaking”: wrong hypotheses should cost time/information or produce a revised epilogue, never consume unique evidence or make the campaign impossible.

### 3.3 Feedback gaps to fix

1. **Hidden consent consequences.** A player who marks Fon or the archive neutrally receives a subtitle but no indication that this was a values decision. Do not spoil the fifth ending directly; instead add a journal/recap line such as “Recorded as a private family matter” versus “Filed as public evidence.”
2. **Terminal reconstruction choices need consequence previews.** The current labels say what physically happens to evidence, not what changes later. Add one sentence: public copy affects the public map/epilogue; private return affects custody/dialogue/epilogue. Neither blocks the finale.
3. **Side sequence errors need diegetic reasons.** “Not next in sequence” is generic. Examples: sluice outflow refuses because the basin is not level; the mill hopper refuses because the belt is slack. This can be pure text and metadata.
4. **The pump focus defect should be fixed.** Use `ending != ""` or persist a real completion field, because `recon_pump.complete` is never in the saved reducer state (`src/core/main.gd:1282`, `src/story/quest_routes.gd:77-87`).
5. **Repeated combat after reload should be bounded.** Add an additive `defense_spawned`/`defense_cleared` checkpoint or reconstruct exact post-solve wave state. Do not change the meaning of existing `spawned`.

---

## 4. Ending-system coherence risks

### 4.1 Witness gate does not prove what the fiction claims

Witness hint/body talk about repaired side channels and letting the other bank decide (`src/story/story_arc.gd:6`). The actual gate is any four completed side yards plus `stance=="listen"` (`src/story/story_arc.gd:10-20`). The test fixture uses Rice Storehouse, Silk Weavers' Court, Dragon Kiln, and Rice Weigh House — four market/community yards, not radio infrastructure (`tests/narrative_blackbox.gd:7`, `tests/narrative_blackbox.gd:87-95`, `tests/narrative_blackbox.gd:164-166`).

Because the stance dialogue remains available and overwrites the stored value whenever the player asks about the tape, the player can choose `listen` at the last moment without performing any listening behavior (`src/core/main.gd:1454-1459`, `src/core/main.gd:2084-2087`, `src/core/main.gd:533-547`).

### 4.2 The mandatory finale omits the mandatory premise

`quest_data` describes the finale as relaying the high-road warning and receiving “The high road” back (`src/story/quest_data.gd:50-59`). The implemented finale has no such interaction. It is only combat waves, then a passive tape cinematic, then an editorial decision (`src/core/main.gd:1724-1742`). This is the largest ending-coherence gap.

### 4.3 District editorial choices barely aggregate

The epilogue system contains good paired evidence lines for all four districts (`src/story/story_arc.gd:24-29`), but returns only one according to fixed per-ending priority (`src/story/story_arc.gd:30-45`). A player who made mixed choices does not see the mixture. Worse, market can contain two contradictory answers to substantially the same editorial question because `market_deduction.policy` and `recon_market.ending` are independent.

### 4.4 The private tape is thematically delicate

The final tape cinematic is explicitly Kla's private recording (`src/story/cinematic.gd:322-325`). The finale always triggers it and sets `final_tape_played` before the decision panel; skipping the cinematic still leaves the verbatim line prepended to that panel (`src/core/main.gd:1738-1742`, `src/core/main.gd:1713-1716`). The story can justify this because one tape is addressed to Khim, but the game does not let the player choose to listen, stop, or defer. Since consent is the core fifth-ending theme, this deserves a deliberate design pass rather than accidental continuation.

### 4.5 School resolution is thinner than the other districts

Market, pump, and tower get completion cinematics; school does not (`src/core/main.gd:1575`). Co-op mirrors the same list (`src/systems/coop_game.gd:26`). The school arc is central to the uncropped-photo/fourth-house theme, so this asymmetry reads as an implementation omission rather than a narrative choice.

### 4.6 Bilingual duplication can drift

The paired core strings inspected for the four reconstruction instruments, seven clues, and four/five endings are semantically aligned in English and Thai; this audit did not find a present meaning reversal or missing locale in those central texts. The main risk is maintenance drift. For example, the exact final Kla sentence exists in `narrative_text.gd` and again in `cinematic.gd`, with a speaker-prefixed hardcoded variant in the ending panel (`src/story/narrative_text.gd:6-7`, `src/story/cinematic.gd:15-16`, `src/core/main.gd:1713-1716`). These match today, and the black-box test depends on the exact Thai line (`tests/narrative_blackbox.gd:6`, `tests/narrative_blackbox.gd:159`, `tests/narrative_blackbox.gd:200`), but duplication makes future bilingual drift likely. New choice feedback should be authored as paired data near the reducer, not as separate hardcoded UI strings.

---

## 5. Concrete per-district deepening design

The goal is not four unrelated minigames. Keep the existing checkpoint shell — evidence bits, receiver confirmation, a compact physical response, `done` — but make the proof mechanic and the echo response specific to each district. Preserve the Thai 2004 setting, the radio premise, and all existing ending IDs.

| Chapter | Distinct observation/deduction | Environmental operation | Signature survival pressure | Durable consequence |
|---|---|---|---|---|
| Market | Compare dated documents; separate delivery evidence from passenger identity | Ferry office/ledger custody and runoff lane | Paper echoes converge along the revealed market lane | Public route copy or sealed original, unified across ledger/reconstruction |
| School | Register negative, mask, and speaker overlay; distinguish crop from surveyed fact | Annex access plus enlarger exposure pulse | Paper/photo echoes during development; light-timed counterplay | Public blind patch or returned full negative |
| Pump | Distinguish local loopback from a far-bank reply by timing | Prime bypass, select NEAR/FAR, manage transmit charge | Two surges during the reply gap, with recovery pauses | Public reply-gap procedure or preserved blank-plus-correction |
| Tower | Match knock and room tone; exclude private lullaby as evidence | Cue/rewind/splice tape physically | Dial Sentinel feedback requiring timed counter-pulses | Listening-desk excerpt or reel returned to Fon |
| Finale | Confirm the high-road warning and listen for repetition | Operate landing receiver between waves | Existing escalating waves protect transmission windows | Unchanged four/five ending decisions |

### 5.1 Market — documentary deduction and custody of evidence

**Use existing systems:** market ledger close-up, `market_deduction` reducer, Mali reactions, ferry-office interior, runoff restoration, map annotation.

**Design:**

1. **Make the physical ledger the canonical market investigation.** Do not repeat the same logic in a simplified QR menu. The QR state can remain as the save/checkpoint wrapper, but its menu should become a short “field notebook confirmation” after the physical deduction rather than a second full puzzle.
2. **Use the ferry office as the second corroborating observation.** Its ledger says “21:18 return ferry. One passenger; the name has been scraped out” (`src/world/district_interiors.gd:454-458`). That evidence is useful precisely because it is insufficient: it suggests presence/movement but cannot identify a passenger. This reinforces the existing wrong conclusion `passengers_confirmed` (`src/world/market_deduction.gd:20-24`, `src/world/market_deduction.gd:99-100`).
3. **Provide two acquisition paths without duplicating rewards:**
   - direct field inspection of Mali's ledger (existing);
   - asking Mali after inspecting the ferry ledger, producing the same evidence bits through the same reducer.
   In co-op, use a simplified host-authored shared inspection rather than the solo-only close-up, but keep the same three-document deduction facts.
4. **Unify editorial state.** Map `route_only` to reconstruction ending `signal` and `seal_original` to `seal`. New runs should not make a contradictory second choice. For old saves, preserve an existing `recon_market.ending`; if absent, derive it from a valid filed policy only when migration can prove both are about the same completed market reconstruction.
5. **Make consequences visible immediately:**
   - `route_only`: public map/copy gains the existing lower-landing annotation; a small paper copy appears in a public place; Mali reacts as she already does.
   - `seal_original`: original remains in Mali's tin; the player notebook still gets a route note; Mali's private response is warmer/more specific.
   Neither path grants more power or blocks an ending.
6. **Replace the generic post-solve wave with a contextual survival beat.** When the public copy/no-copy decision is filed, the draining runoff reveals a lane and paper echoes converge along it. Reuse the two-wave/pause/recover structure from `field_ambush.gd` rather than a static ring. Completion can still require dispersing echoes, but their approach should be spatially tied to the lane and the evidence action.

**Small first implementation unit:** reconcile market policy with `recon_market.ending` and add regression tests. Do not build the survival beat first.

### 5.2 School — photographic registration and light-based deduction

**Use existing systems:** enlarger text in QR, manual pulse gate, school records annex, Yaem NPC, school rain-yard/world dressing, lantern/recorder pulse.

**Design:**

1. **Turn the text enlarger into a physical registration puzzle.** Reuse the market-ledger interaction pattern (close-up stage, keyboard/gamepad equivalents, zoom/turn/mark affordances) rather than inventing a new input model. The player slides the paper mask and transparent speaker diagram until mast/stairs align. Wrong registration shows a visually obvious mismatch and a concise textual explanation.
2. **Use the annex as a real alternate route.** Yaem already tells the player to try the map drawer (`src/core/main.gd:1425`), and the drawer contains Fon's lower-pier annotation (`src/world/district_interiors.gd:459-464`). Let either the annex evidence or the outdoor wall print open the enlarger investigation; both converge on the same two evidence bits.
3. **Make the manual pulse diegetic.** Instead of “pulse Side B” as an abstract extra step, use the pulse as the enlarger flash/exposure that fixes the aligned image. It remains recoverable and should not consume punitive resources; the point is timing/understanding, not resource tax.
4. **Echo response:** paper/photo echoes intrude while the test print develops. Use light as counterplay: a correctly timed pulse while the enlarger lamp is exposed briefly reveals or staggers them. This can reuse existing echo hit/stagger behavior and the sentinel-counter principle without adding a new weapon.
5. **Consequences:**
   - `trace`/signal: the public map gains roofs/arrow with no faces, matching the existing epilogue (`src/story/story_arc.gd:26`).
   - `sleeve`/seal: the full negative is physically returned to the class sleeve; Yaem/Fon receive distinct dialogue.
   Neither affects hidden-ending consent directly.
6. **Add a short school completion cinematic or in-world beat.** The omission is visible because all other districts have one. Even a 5–8 second static camera of the uncropped print appearing beside the cropped wall print would resolve the arc.

**Small first implementation unit:** wire existing annex evidence into the school evidence-bit contract as an alternate source, with save-safe tests, before building any close-up UI.

### 5.3 Pump — acoustic diagnosis, machine preparation, and reply-gap survival

**Use existing systems:** Rit dialogue, return-board QR, pump gallery bypass lever, `ack`/`father` optional clues, energy/cell system, Far Shore wave controller.

**Design:**

1. **Make pump about distinguishing a local loop from a remote reply.** The QR text already contains the correct logic (`src/story/quest_routes.gd:43-54`). Implement it as an interactive receiver test rather than only a menu:
   - select NEAR and observe immediate duplicated taps;
   - select FAR and observe silence;
   - press LOOP and hear the immediate local echo;
   - press RETURN and leave a measured gap for a response.
2. **Reuse the signal-console interaction language, but do not reuse the hidden fifth-ending cadence.** The pump should teach the concept of leaving a gap without exposing `tap,tap,wait,tap`. Wrong tests produce the existing style of safe feedback: “the near speaker clicks; the far bank stays quiet.”
3. **Make the bypass lever a real preparation step.** Priming the gallery bypass (`src/world/pump_gallery.gd:195-213`) should power or stabilize the return board. If an old save already has `gallery_bypass`, it simply satisfies that step. This is a concrete environmental puzzle using existing machinery.
4. **Replace the flat energy gate with diegetic power management.** The current “60 required, spend 50” rule is resource friction (`src/core/main.gd:1547-1553`). A better version lets the test consume charge only while transmitting. If charge runs out, the test pauses and can resume after refit/recharge; it does not erase progress.
5. **Echo response:** while waiting through the reply gap, interference arrives in two staggered surges with a recovery pause. Reuse the exact pacing idea in `field_ambush.gd:52-74`. The existing optional post-pump Far Shore overload can remain as a harder echo of the main test.
6. **Consequences:**
   - `signal`: future public tests visibly/audibly include a reply gap; this should be reflected in the finale and witness epilogue.
   - `seal`: the old blank and new reply are physically archived side by side, matching the epilogue.
   These are editorial/custody consequences, not ending locks.

**Small first implementation unit:** make bypass state a prerequisite/corroborating bit in addition to the two notes, while preserving old completed pump saves as complete. Do not yet replace the QR reducer.

### 5.4 Tower — tape splicing, room-tone comparison, and consent/custody

**Use existing systems:** splicing-block QR, cassette/switch sound cues, Dial Sentinel counter mechanic, Fon visibility, recordings/archive optional clue.

**Design:**

1. **Turn splicing into a close-up tape interaction.** Reuse the physical-inspection framework: cue, rewind, mark, compare, splice. The player aligns the repeated knock and checks the room-tone change before committing. Wrong splices preview why the interpretation is wrong, then rewind safely.
2. **Use bilingual captions as the audio interface.** The project has no voice acting (`docs/STATUS.md:125-129`), so room tone/knocks/lullaby boundaries need caption plus foley representation. This keeps EN/TH coherent and avoids inventing voices.
3. **Keep privacy central.** The lullaby must never be treated as proof of identity. The correct proof is the matching knock/room tone; the lullaby is a separate private recording, exactly as current tower text says (`src/story/quest_routes.gd:63-69`).
4. **Echo response:** tower feedback manifests as Dial Sentinel pressure. The player uses the existing twelve-o'clock pulse counter (`src/core/echo.gd:129-137`) while protecting the splice. This makes tower combat teach and reinforce its unique enemy mechanic rather than merely adding one sentinel to a generic wave.
5. **Consequences:**
   - `monitor`: route excerpt physically appears at the listening desk;
   - `case`: edited route reel physically returns to Fon's case/shelf;
   - both outcomes keep the mother's reel untouched. The epilogue already supports exactly these images (`src/story/story_arc.gd:28`).
6. **Do not let this terminal choice gate `last_reply`.** Hidden-ending consent should remain in the explicit `fon`/`recordings` clue decisions. Otherwise a player could accidentally conflate custody of a public route excerpt with consent to use a family tape.

**Small first implementation unit:** add the physical end-state props/dialogue for the existing `signal`/`seal` result before replacing the menu with a tape close-up.

### 5.5 Finale — keep the endings, add the missing radio act

The finale should remain three defend waves plus the existing ending decision, but each wave should protect an actual transmission step:

1. **Wave 1 — open the channel.** Player starts the receiver; interference attacks.
2. **Interlude — send the route.** Use a simple receiver prompt to choose/repeat the road warning. The correct answer is the high road; wrong answers produce a request to repeat, not failure.
3. **Wave 2 — hold the channel open.** Combat pressure while the far bank has time to answer.
4. **Interlude — leave a reply gap.** A small tap/wait interaction using existing signal-console UI. This is mandatory but forgiving and distinct from the hidden cadence.
5. **Wave 3 — Dead Channel interrupts the reply.** Existing boss structure can remain.
6. **Final tape and editorial choice remain unchanged.**

This directly implements the authored finale premise (`src/story/quest_data.gd:50-59`) without changing the endings. It also makes the combat waves narratively necessary rather than interchangeable arena waves.

---

## 6. Side-site incremental improvement plan

Do not attempt twenty bespoke minigames. Improve the shared grammars in layers, then add one wing-specific artifact/reaction per circuit.

### 6.1 Framework improvements

1. **Stagger enemy pressure.** Do not spawn the full foe list at site start. For sequence/collect, assign foe indexes to station bits; using station 1 wakes/spawns the next pressure group. For defend, spawn at 0%, 33%, and 66% hold thresholds. This prevents the current “kill everything, then perform chores safely” pattern.
2. **Persist wave/spawn checkpoints separately from station/kill progress.** Add additive fields such as `spawned_bits` or `phase`. Existing `bits`, `kills`, `held`, and `done` must keep their exact meanings.
3. **Give sequence refusals diegetic feedback.** Add optional bilingual `refusal` metadata per station. Examples:
   - Sluice outflow: “The basin is not level yet.”
   - Mill hopper: “The belt is still slack.”
   - Battery line contact: “The isolator is still closed.”
   This is small text/data work and preserves recoverability.
4. **Make collection observational.** Keep three stations, but hide exact markers until the player inspects a visible clue or uses scan radius/audio captions. Do not create a pixel hunt: the physical fixture should point to the object (dye color, gauge date, cable braid).
5. **Make defend actual survival.** Staggered waves plus a reason to remain in the circle. Consider pausing hold progression only while an enemy is inside the inner ring, but never reset existing `held`; current docs promise pause rather than reset (`docs/PRODUCTION_GUIDE.md:32-33`).
6. **Give purge sites one environmental counterplay.** Examples: shadow-screen light exposes paper echoes; mask-stand bell interrupts a charge; dry-dock hull resonance staggers flood ribbons; antenna feedback opens a boss vulnerability. Reuse existing hit/telegraph/counter systems rather than new damage types.
7. **Add a micro-fiction artifact per yard.** A single bilingual note/map annotation is enough. The artifact should explain what village activity was interrupted and tie the wing together. It does not need an inventory item.
8. **Add wing-level NPC reaction.** Mali comments on market yards, Yaem on school, Rit on pump, Fon on tower. Use existing dialogue screens and visibility rules; no new NPC system.

### 6.2 Meaningful rewards without power creep

Current rewards are generic one-shot XP/fragments/relic rolls through `award_encounter` (`src/core/main.gd:1954-1961`, `src/core/rpg.gd:73-90`). Better incremental rewards:

- **Per-site:** lore artifact + normal encounter reward.
- **Per wing completion:** one deterministic non-stacking utility or cosmetic-ish relic/upgrade, or a merchant service unlock. Examples:
  - Market circuit: lower-landing supply annotation and a one-time charge refill arrangement with Mali.
  - School circuit: photo/map annotation that reveals safe school/interior pins.
  - Pump circuit: bypass maintenance note that slightly improves field-cell refit in pump wing only, or simply a authored Rit dialogue plus fragments.
  - Tower circuit: side-channel annotation used by the revised witness requirement.
- Avoid stacking stat creep. The RPG already has nine skills, relics, and legacy progression (`src/core/rpg.gd:5-27`); side content should primarily add information, access, and narrative consequence.

### 6.3 Witness coherence using side sites

Recommended new-run rule:

- at least four completed yards total, and
- at least two tower-wing communication/infrastructure yards among `battery`, `relay`, `antenna`, `gong`, or `kites`, and
- stance remains `listen` at the point of the finale.

This makes “repaired side channels” mechanically true while retaining player choice within the tower wing. For existing saves, grandfather the old any-four rule with an additive `witness_legacy` flag during migration; do not silently remove access from a save that already satisfied the documented/tested rule.

---

## 7. Best insertion points for consequential choices

1. **Existing reconstruction terminals (`signal`/`seal`).** Keep the IDs and save values. Add immediate physical evidence placement, NPC reaction, and multi-artifact epilogue aggregation. This is the highest-value/lowest-risk consequence insertion.
2. **Market filing policy.** Unify with market terminal state rather than adding another choice.
3. **Mali stance.** Show the currently recorded stance in dialogue. Allow revision before the finale for recoverability, but lock it once `final_wave>0` or once the finale receiver is first activated. Witness should additionally require the revised side-channel evidence, so stance is necessary but not sufficient.
4. **Optional clue decisions.** Preserve immutability; add journal/recap feedback. `rush` should remain the explicit safe defer option.
5. **Finale transmission answers.** Wrong route/reply answers should be retryable feedback; final editorial ending remains the real irreversible choice.
6. **Side-wing artifact disposition.** At most one small choice per wing, not twenty. Example: leave a recovered artifact in public use or return it to a family/archive. Consequences should be visible props/dialogue/epilogue texture, not power or ending locks.
7. **Ending confirmation.** Because every ending ends the expedition, add a final confirmation line in the choice description or a second confirm step. This does not weaken consequence; it prevents accidental input.

---

## 8. Save-compatibility constraints

### 8.1 Hard constraints from the current save system

- RPG save format is `SAVE_VERSION := 1`; the entire file is rejected if top-level version differs (`src/core/rpg.gd:3`, `src/core/rpg.gd:179-220`).
- `progress` is unversioned data inside `extra`; unknown keys simply ride along because it is saved wholesale (`src/core/main.gd:1001-1003`).
- Save writes must stay below 1 MiB (`src/core/rpg.gd:156-169`).
- JSON numbers may deserialize as floats; existing reducers already accept int/float versions (`src/story/narrative_progress.gd:69-72`, `src/world/market_deduction.gd:45-48`).
- Death/victory set `active=false`; there is no mid-ending resume expectation (`src/core/rpg.gd:127-134`).
- `_continue` performs only a shallow presence check for `market` and `records`, then writes `progress[rp]["spawned"]` for every province (`src/core/main.gd:968-976`). It does not currently prove that every province entry is a dictionary with the expected keys. Any redesign should centralize a tolerant `restore_progress` sanitizer rather than adding more ad hoc nested-key assumptions.

### 8.2 Existing keys whose meanings must not be repurposed

- `progress[rp].read`, `.solved`, `.challenge`, `.done`, `.spawned` for each main district (`src/core/main.gd:935-936`).
- `progress["recon_"+rp].seen/node/ending/refusal` (`src/story/quest_routes.gd:77-87`).
- `progress["market_deduction"].version/seen/verdict/policy` (`src/world/market_deduction.gd:38-56`).
- `progress["narrative"].version/seen/decisions/reveal/signal` (`src/story/narrative_progress.gd:13-15`).
- `progress["districts"][id].bits/kills/held/done` (`src/core/areas.gd:74-97`); native tests compare these exact fields across save/load (`tests/field_sites.gd:52-61`).
- `progress["records"]`, `progress["gear"]`, `progress["stance"]`, `progress["class"]`, `progress["indoor_evidence"]`, `progress["gallery_bypass"]`, `progress["far-shore-overload"]`, `progress["final_waves_cleared"]`, `progress["ending"]`.
- Sparse test fixtures may contain only `{"id":id,"done":true}` for side sites (`tests/narrative_blackbox.gd:87-95`), so future migration must tolerate missing bits/kills/held.

### 8.3 Migration rules for the proposed design

1. **Add, do not rename.** New fields such as `quest_version`, `defense_spawned`, `spawned_bits`, `witness_legacy`, or per-district puzzle state should be additive.
2. **Never reinterpret an existing `done=true` as incomplete.** Completed market/school/pump/tower districts stay complete even if they used the old menu-only investigation.
3. **Preserve completed reconstruction endings.** Existing `ending:"signal"`/`"seal"` values feed epilogues. If a new UI replaces QR, keep those terminal IDs.
4. **Handle in-progress reconstruction nodes.** If a node ID disappears, `_clean` already resets unknown nodes to `start` (`src/story/quest_routes.gd:81-84`), but a deliberate migration should be kinder: map old nodes to equivalent new stages where possible.
5. **Market unification must be conservative.** If both old values exist, keep `recon_market.ending` as the epilogue fact and treat `market_deduction.policy` as historical filing detail. If only policy exists, derive the reconstruction ending only when market reconstruction is otherwise complete.
6. **Witness tightening needs grandfathering.** If an old active save already has four done yards and stance `listen`, write `witness_legacy=true`; new runs use the revised tower-infrastructure rule.
7. **Revised side-site spawning must not duplicate one-shot rewards.** Encounter IDs are one-shot (`src/core/rpg.gd:73-90`). If a changed encounter composition reuses the same ID, old players may receive no reward; if it uses a new ID, old players may receive a second reward. Prefer new IDs only for genuinely new optional rewards, and never retroactively remove completion.
8. **Co-op synchronization must be explicit.** The host currently broadcasts only selected progress keys (`src/systems/coop_game.gd:515-524`) and guests apply them wholesale (`src/systems/coop_game.gd:571-582`). New district puzzle state must either be synchronized intentionally or remain host-only with a co-op-safe simplified path. The existing market ledger is solo-only (`src/core/main.gd:840-841`), so do not make solo-only machinery mandatory in co-op.
9. **No locale strings in save state.** The existing systems correctly save IDs/bitmasks, not labels (`src/story/quest_routes.gd:1-4`, `src/story/narrative_text.gd:1-3`). Continue that pattern.
10. **Pure reducers first.** QR, narrative, market deduction, areas, and salvage all separate state transitions from UI. New puzzle logic should follow this pattern so migration and black-box tests can exercise it without rendering.

### 8.4 Behavioral tests that constrain redesign

- `tests/integration.gd:34-88` and the more input-driven `tests/expedition.gd:94-141` expect two notes per district, the exact correct QR verbs, school pulse, post-solve encounter, finale waves, archive ending, and save/resume.
- `tests/receiver_checkpoint.gd:71-90` explicitly protects current finale checkpoint semantics: an unbeaten wave re-arms from the start, a cleared wave persists, and the tape/choice does not repeat the boss.
- `tests/market_deduction.gd` expects migration to restore only the receipt observation, wrong conclusions to be unsupported with exact explanatory feedback, immutable filing, and unknown versions to grant nothing.
- `tests/market_ledger.gd:73-106` expects real physical inspection, safe early exit, no duplicate note reward, and exact `market-note-0`/recon-bit behavior.
- `tests/narrative_blackbox.gd:153-184` expects exactly four original endings before the hidden chain, direct `last_reply` rejection, wrong-cadence feedback, immutable consent, and market-four-yards witness under the current rule.
- `tests/field_sites.gd:26-61` expects exactly 20 site IDs and persistence of `kills`, `bits`, `held`, and `done`.

These tests should not be treated as untouchable if the design intentionally changes, but every intentional change needs a migration test plus a rewritten black-box expectation in the same unit.

---

## 9. Prioritized implementation order in small verified units

### Priority 0 — characterize before redesign

**Unit 0.1: regression baseline and quest-state inventory test**
- Add a small headless test that snapshots the current keys/flow for one completed district and one completed yard before any redesign.
- Extend, not replace, `tests/integration.gd` and `tests/field_sites.gd`.
- Verify: `godot --headless --path . --script tests/integration.gd`, `tests/field_sites.gd`, `tests/monsoon_narrative_progress.gd`.

**Unit 0.2: fix the pump completion predicate**
- Replace the impossible `recon_pump.complete` check with `ending in ["signal","seal"]` or persist an explicit completion field with migration.
- Add a low-energy focus/altar regression test.
- This is small, safe, and independent.

### Priority 1 — consequence coherence before new puzzles

**Unit 1.1: aggregate epilogue evidence**
- Append all valid district signal/seal artifact sentences, or at least the two most relevant, instead of returning only the first fixed-priority artifact.
- Preserve existing bilingual strings initially; add connective text only after translation review.
- Verify both languages and mixed signal/seal combinations.

**Unit 1.2: reconcile market policy and terminal choice**
- Implement conservative migration/unification described above.
- Extend `tests/market_deduction.gd` and QR integration cases.
- This removes a real narrative contradiction before more market work is added.

**Unit 1.3: stance visibility and finale lock**
- Show current stance in Mali's dialogue; prevent last-minute overwriting after finale start.
- Do not yet tighten witness infrastructure requirements.
- Test both stances, revision before finale, locked state after `final_wave>0`.

**Unit 1.4: school resolution beat**
- Add a short school cinematic or in-world uncropped-print restoration moment and include it in co-op film handling if appropriate.
- Verify solo and co-op cinematic skip/resume behavior.

### Priority 2 — convert existing evidence into alternate investigation routes

**Unit 2.1: school annex evidence integration**
- Let `annex:drawer` count as one school observation through a versioned adapter, while preserving old completed saves and avoiding duplicate XP.
- Add tests for normal, co-op, and legacy paths.

**Unit 2.2: pump bypass integration**
- Make bypass priming a preparation/corroboration step for the pump receiver. Preserve energy recoverability and old `gallery_bypass` saves.
- Test fresh save, legacy bypass already true, low-energy pause/resume.

**Unit 2.3: ferry-office corroboration**
- Use `ticket:ledger` as optional corroboration in the market investigation/deduction feedback. Do not require a fourth document for old version-1 deduction states.
- Test malformed and legacy states exactly as current market tests do.

### Priority 3 — district-specific proof interactions

**Unit 3.1: school registration puzzle**
- Build the smallest close-up registration interaction using market-ledger input conventions.
- Keep old QR reducer as the underlying checkpoint initially; map physical actions to existing node/ending IDs.
- Verify keyboard, mouse, gamepad, reduced motion, EN/TH, save mid-puzzle.

**Unit 3.2: pump acoustic loop test**
- Implement NEAR/FAR/LOOP/RETURN interactive test with safe wrong-cadence feedback.
- Keep pump completion state compatible with existing `far/wait/call` result.
- Verify that wrong input cannot erase evidence or charge beyond recovery.

**Unit 3.3: tower splice/room-tone interaction**
- Implement cue/rewind/compare/splice close-up and physical end-state props.
- Keep `monitor`/`case` terminal IDs.
- Verify privacy text parity in EN/TH and no hidden-ending coupling.

**Unit 3.4: replace double combat with contextual encounters**
- After the investigation mechanics work, remove or reduce automatic arrival/post-solve duplication district by district.
- Use the `field_ambush` wave/pause pattern and echo-specific counterplay.
- Add defense checkpointing so reload does not create unpaid repeated waves.

### Priority 4 — finale radio act

**Unit 4.1: transmission interludes**
- Add forgiving route/reply interactions between existing waves. Preserve `final_waves_cleared` checkpoint semantics for old saves.
- The wrong route must ask for repetition rather than locking the finale.

**Unit 4.2: ending confirmation and private-tape consent presentation**
- Add explicit end-of-expedition confirmation.
- Consider a player-controlled listen/stop/defer beat for Kla's tape, while preserving the existing cinematic content and endings.

### Priority 5 — side-yard framework

**Unit 5.1: side-site metadata and refusal text**
- Add optional per-station refusal lines and artifact text for one pilot wing, preferably pump or tower.
- No spawn changes yet. Verify all 20 existing reducer tests still pass.

**Unit 5.2: staggered spawning**
- Convert one sequence, one collect, and one defend site as pilots. Add additive spawn/phase state.
- Test save/load in progress, sparse legacy entries, no duplicate rewards, co-op host/guest behavior.

**Unit 5.3: wing rewards/NPC reactions**
- Add wing-level artifact/NPC consequence after pilot feedback.
- Then batch the remaining sites by wing, not all twenty at once.

### Priority 6 — witness coherence migration

- Implement tower-infrastructure witness requirement for new runs plus `witness_legacy` grandfathering.
- Rewrite the black-box fixture that currently uses four market yards (`tests/narrative_blackbox.gd:7`, `tests/narrative_blackbox.gd:164-166`) and add explicit migration coverage.
- Update bilingual ending hint text so the requirement is understandable before the finale.

---

## 10. Bottom line

The project already has the pieces needed for deep, respectful investigation design. The strongest asset is not the shared receiver shell; it is the small set of systems that treat evidence as evidence: market's citation-gated documents, QR's recoverable refusals, the private receiver's safe cadence feedback, salvage's no-cost mistakes, the physical interiors, and echo mechanics with readable counterplay.

The fastest meaningful improvement is therefore **not** more quest text or more combat. It is:

1. reconcile existing contradictory choices;
2. make the finale perform the radio act it describes;
3. convert school/pump/tower proof into the physical/acoustic/tape interactions their text already describes;
4. stagger and contextualize combat instead of doubling it;
5. upgrade side yards incrementally through feedback, staggered pressure, artifacts, and NPC reactions;
6. protect every existing completed save through additive, versioned migration.

That path preserves the Thai 2004 flood setting, the radio premise, the existing endings, and bilingual presentation while replacing fetch/clear repetition with observation, deduction, environmental operation, survival, and legible consequences.

---

## Former `audit-sound.md`

# MONSOON sound-design audit

Date: 2026-12-08. Scope: runtime sound architecture, event coverage, shipped asset inventory, mixing, provenance, and the production render pipeline. This audit is read-only apart from this report; no game, test, import, or tool file was changed. Measurements below come from the files currently in `audio/` (`ffprobe`/`ffmpeg` inspection); code citations use the current working tree.

## Executive summary

MONSOON already has a real production-audio foundation rather than a placeholder-only pass: recorded and layered weather beds, three surface footstep sets, mechanical kit foley, positional mono encounter cues, and a licensed five-cue Kevin MacLeod score. The engine layer is small and understandable, with lazy/boot-sliced decoding, bounded voice pools, positional boss warnings, crossfaded music, and Thai/English captions. The documented test harness (`tests/field_audio.gd`, `tests/score_rules.gd`, `tests/listening_mix.gd`, `tests/encounter_audio.gd`) is unusually good for a small Godot project.

The sound design is nevertheless thin at the moment of play. The largest practical problems are:

1. **Combat is under-voiced.** Ordinary enemies have visual telegraphs but no warning sound; only the final boss emits positional telegraph audio. A normal pulse hit reuses the long `shadow` tape-distortion cue at `-20 dB`; the purpose-built `signal_hit` is heard only in the optional far-shore overload loop. Player damage, enemy defeat, and death all reuse unrelated or absent cues.
2. **One-shot semantics are overloaded.** `open` means receiver power, camp rest, door use, lamp use, and finale-wave start; `clue` means evidence, purchase, enemy death, and generic reward; `shadow` means both player injury and hit confirmation. The player cannot learn a reliable audio grammar from these cues.
3. **UI navigation is mostly silent.** There are success/failure sounds in a few flows, but no common hover/move/confirm/back/open/close language. Many invalid actions return silently. This is especially noticeable in the gear wheel, pause/map/help screens, and shop/narrative navigation before an action commits.
4. **The rain world is static despite dynamic visuals.** Visual rain amount falls from `0.76` to `0.19` as dawn approaches (`src/systems/weather.gd:171`, `:186`), while the audio is one of three fixed loops selected by zone. Canal water replaces rain rather than layering with it, frogs are baked into the canal loop, and there are no randomized thunder, drip, runoff, gust, or wildlife one-shots.
5. **The shipped payload carries 1.645 MiB of unreachable legacy MP3s.** Twelve are renderer-generated duplicates of `audio/field/` cues; `frog.mp3` and `score.mp3` have no runtime key at all. That is about 11.7% of the 14.052 MiB media payload.
6. **Looping beds and music have deliberate edge fades.** `looped()` applies a correct equal-power loop crossfade and then applies a 25 ms fade-in and 60 ms fade-out to the whole loop (`tools/render_aaa_audio.py:209-218`). The second fade defeats seamlessness: every loop boundary dips toward silence. The deterministic fade is the primary evidence; spot measurements are consistent with it (`music-monsoon.mp3` end-100 ms RMS ≈0.0169 versus ≈0.0604 in a mid-file 1s window; `tension.ogg` ≈0.0173 versus ≈0.0706). Mid-file RMS varies with musical content, so this should be enforced by a loop-edge regression rather than eyeballed from one pair of windows.

**Overall verdict:** asset quality is no longer the blocker. The next sound pass should prioritize coverage, semantics, dynamic layering, bus/control architecture, loop-boundary cleanup, and payload hygiene before buying or recording more source material.

---

## 1. Complete shipped audio inventory

Sizes are exact bytes from the working tree. Durations/codec/channel counts were measured with `ffprobe`. Every media file also has a Godot `.import` sidecar; there are 49 media files and 49 `.import` files. The `.import` sidecars add 19,118 bytes and are not counted in media totals below.

### 1.1 Totals

| group | files | bytes | MiB | status |
|---|---:|---:|---:|---|
| `audio/field/` production Ogg effects/beds/steps | 25 | 2,283,692 | 2.178 | all registered in `FIELD_KEYS` |
| `audio/kit/` production WAV kit foley | 2 | 98,058 | 0.094 | all registered in `KIT_KEYS` |
| `audio/encounter/` production WAV positional combat foley | 3 | 186,336 | 0.178 | all registered in `ENCOUNTER_KEYS`, but two uses are very narrow |
| `audio/scorepack/` production Ogg score | 4 | 7,560,180 | 7.210 | all reachable through mood mapping |
| `audio/music-monsoon.mp3` production village score | 1 | 2,881,453 | 2.748 | referenced as key `monsoon` |
| legacy root MP3s | 14 | 1,725,305 | 1.645 | unreachable/orphaned in current runtime |
| **all media** | **49** | **14,735,024** | **14.052** | |

### 1.2 Root `audio/`

| file | bytes | duration | codec/ch | audit status |
|---|---:|---:|---|---|
| `audio/music-monsoon.mp3` | 2,881,453 | 120.000s | mp3/stereo | **referenced production score** |
| `audio/cassette.mp3` | 35,151 | 1.390s | mp3/stereo | orphaned duplicate of `field/cassette.ogg` |
| `audio/clue.mp3` | 10,074 | 0.362s | mp3/stereo | orphaned duplicate of `field/clue.ogg` |
| `audio/dash.mp3` | 18,851 | 0.726s | mp3/stereo | orphaned duplicate of `field/dash.ogg` |
| `audio/deny.mp3` | 13,835 | 0.512s | mp3/stereo | orphaned duplicate of `field/deny.ogg` |
| `audio/end.mp3` | 114,145 | 4.700s | mp3/stereo | orphaned duplicate of `field/end.ogg` |
| `audio/frog.mp3` | 433,884 | 18.000s | mp3/stereo | orphaned legacy ambience; no runtime `frog` clip file |
| `audio/open.mp3` | 25,747 | 0.997s | mp3/stereo | orphaned duplicate of `field/open.ogg` |
| `audio/pulse.mp3` | 18,224 | 0.682s | mp3/stereo | orphaned duplicate of `field/pulse.ogg` |
| `audio/rain.mp3` | 793,747 | 33.000s | mp3/stereo | orphaned duplicate of `field/rain.ogg` |
| `audio/reveal.mp3` | 80,918 | 3.300s | mp3/stereo | orphaned duplicate of `field/reveal.ogg` |
| `audio/score.mp3` | 44,555 | 1.800s | mp3/stereo | orphaned legacy cue; no runtime `score` clip key |
| `audio/shadow.mp3` | 116,653 | 4.800s | mp3/stereo | orphaned duplicate of `field/shadow.ogg` |
| `audio/step-gravel0.mp3` | 10,074 | 0.357s | mp3/stereo | orphaned duplicate of `field/step_stone0.ogg` under a legacy name |
| `audio/switch.mp3` | 9,447 | 0.317s | mp3/stereo | orphaned duplicate of `field/switch.ogg` |

The renderer itself proves the duplicate relationship: `render_legacy_mp3s()` loads the field Ogg and re-encodes it as the root MP3 for all twelve duplicate names (`tools/render_aaa_audio.py:369-376`), then separately creates legacy `frog.mp3` and `score.mp3` (`:377-381`).

### 1.3 `audio/field/`

| file | bytes | duration | codec/ch | primary use |
|---|---:|---:|---|---|
| `boss_breath.ogg` | 54,825 | 3.900s | vorbis/stereo | boss phase-change positional cue |
| `boss_ring.ogg` | 51,297 | 3.200s | vorbis/stereo | boss ring-telegraph positional cue |
| `boss_rush.ogg` | 43,250 | 3.000s | vorbis/stereo | boss non-ring telegraph positional cue |
| `canal.ogg` | 750,752 | 39.000s | vorbis/stereo | canal weather/water bed |
| `cassette.ogg` | 22,330 | 1.390s | vorbis/stereo | cassette/tape beats, sentinel counter cue |
| `clue.ogg` | 9,620 | 0.365s | vorbis/stereo | evidence/reward/purchase/enemy-defeat reuse |
| `dash.ogg` | 16,766 | 0.729s | vorbis/stereo | player dash |
| `deny.ogg` | 10,330 | 0.515s | vorbis/stereo | salvage mistake and repeated/invalid station |
| `end.ogg` | 72,003 | 4.700s | vorbis/stereo | ending cue |
| `open.ogg` | 20,911 | 1.000s | vorbis/stereo | receiver/camp/door/lamp/finale reuse |
| `pulse.ogg` | 16,532 | 0.680s | vorbis/stereo | normal player pulse cast |
| `rain.ogg` | 551,366 | 33.000s | vorbis/stereo | outdoor rain bed |
| `rain_eave.ogg` | 422,676 | 24.000s | vorbis/stereo | sheltered/eave rain bed |
| `reveal.ogg` | 58,029 | 3.300s | vorbis/stereo | site-clear/reward reveal |
| `shadow.ogg` | 76,047 | 4.800s | vorbis/stereo | player damage and normal hit-confirm reuse |
| `step_mud0.ogg` | 12,490 | 0.400s | vorbis/stereo | mud footstep variant 0 |
| `step_mud1.ogg` | 11,963 | 0.400s | vorbis/stereo | mud footstep variant 1 |
| `step_mud2.ogg` | 11,802 | 0.400s | vorbis/stereo | mud footstep variant 2 |
| `step_stone0.ogg` | 10,558 | 0.360s | vorbis/stereo | stone/road footstep variant 0 |
| `step_stone1.ogg` | 8,844 | 0.360s | vorbis/stereo | stone/road footstep variant 1 |
| `step_stone2.ogg` | 8,975 | 0.360s | vorbis/stereo | stone/road footstep variant 2 |
| `step_wood0.ogg` | 11,407 | 0.340s | vorbis/stereo | wood/board footstep variant 0 |
| `step_wood1.ogg` | 11,054 | 0.340s | vorbis/stereo | wood/board footstep variant 1 |
| `step_wood2.ogg` | 11,586 | 0.340s | vorbis/stereo | wood/board footstep variant 2 |
| `switch.ogg` | 8,279 | 0.320s | vorbis/stereo | switches/stations/purchases/salvage/cinematic tape clicks |

### 1.4 `audio/kit/`

| file | bytes | duration | codec/ch | primary use |
|---|---:|---:|---|---|
| `cell_seated.wav` | 47,706 | 0.540s | pcm_s16le/mono | refit/cell completion (`src/core/main.gd:2293-2296`) |
| `gear_select.wav` | 50,352 | 0.570s | pcm_s16le/mono | tool equip confirmation (`src/core/main.gd:2020-2031`) |

### 1.5 `audio/encounter/`

| file | bytes | duration | codec/ch | primary use |
|---|---:|---:|---|---|
| `signal_cast.wav` | 57,408 | 0.650s | pcm_s16le/mono | overload-loop cast only (`src/core/main.gd:1824-1828`) |
| `signal_hit.wav` | 65,346 | 0.740s | pcm_s16le/mono | overload-loop positional hit only (`src/systems/field_ambush.gd:124-132`) |
| `threat_scrape.wav` | 63,582 | 0.720s | pcm_s16le/mono | one positional reveal at wave 2 of the optional test loop (`src/systems/field_ambush.gd:100-107`) |

### 1.6 `audio/scorepack/`

| file | bytes | duration | codec/ch | primary use |
|---|---:|---:|---|---|
| `boss.ogg` | 2,174,527 | 120.000s | vorbis/stereo | boss mood |
| `ending.ogg` | 1,882,498 | 126.000s | vorbis/stereo | ending, intentionally non-looping |
| `explore.ogg` | 1,624,032 | 96.000s | vorbis/stereo | exploration mood |
| `tension.ogg` | 1,879,123 | 120.000s | vorbis/stereo | combat mood |

---

## 2. Reference and orphan analysis

### 2.1 What the runtime can load

`src/systems/atmosphere.gd` is the only production clip registry. It maps:

- 25 `FIELD_KEYS` to `res://audio/field/<key>.ogg` (`src/systems/atmosphere.gd:13`, `:22-26`);
- `gear_select` and `cell_seated` to `audio/kit/*.wav` (`:7`, `:26-27`);
- `signal_cast`, `signal_hit`, `threat_scrape` to `audio/encounter/*.wav` (`:8`, `:28-29`);
- only the score key `monsoon` to a root MP3, `res://audio/music-monsoon.mp3` (`:30`);
- the four scorepack paths through `SCORE_FILE` (`:14`).

No root legacy MP3 has a registered runtime path. The compatibility alias in `bed()` maps a caller asking for `frog` to the already-registered `canal` scene (`:142-145`); it does **not** load `audio/frog.mp3`. Stale caption entries for `frog` and `step-gravel0` remain (`src/systems/captions.gd:13-14`), but those keys cannot produce the corresponding MP3s.

### 2.2 Production asset use

All 34 subdirectory production keys (25 field + 2 kit + 3 encounter + 4 scorepack) are technically referenced; the root `music-monsoon.mp3` is also referenced. File-level orphaning is therefore limited to the legacy root MP3s. However, "referenced" hides important narrowness and semantic mismatch:

| asset/key family | current reach | evidence |
|---|---|---|
| rain/eave/canal beds | selected every 0.13s from player zone | `src/core/main.gd:2312`; zone tests in `tests/field_audio.gd` |
| footsteps | `player.took_step` drives `sound.footstep(_step_surface(...))` | `src/core/main.gd:149-150`; step emission in `src/core/player.gd:237-241` |
| dash | direct cue at `-12 dB` | `src/core/main.gd:151` |
| pulse | normal cast at `-6 dB`; overload substitutes `signal_cast` at `-9 dB` | `src/core/main.gd:1824-1828` |
| signal_hit | only when the overload-loop feedback has a first target | `src/systems/field_ambush.gd:124-132` |
| threat_scrape | once at wave 2 of optional field loop | `src/systems/field_ambush.gd:100-107` |
| boss cues | only boss actors connect positional cues | `src/core/main.gd:1757-1764`; emission at `src/core/echo.gd:429` |
| sentinel cassette/switch | sentinel counter/lock only | `src/core/echo.gd:131-137`, `:208-210` |
| clue | evidence, ledger handling, shop purchase, area rewards, enemy defeat | examples: `src/core/main.gd:1403-1407`, `:1789`, `:2066-2068` |
| open | camp rest, restored receiver, finale wave, doors/lamps | `src/core/main.gd:1384-1388`, `:1561-1567`, `:1735`; `src/world/district_interiors.gd:448-451` |
| reveal | site cleared and co-op awards | `src/core/main.gd:1956-1960`; `src/systems/coop_game.gd:418` |
| switch | altar arming, district stations, salvage feedback, cinematics | `src/core/main.gd:1557-1559`, `:1948-1950`; `src/story/cinematic.gd:251-264` |
| cassette | tape-specific cinematic beats plus sentinel counter | `src/story/cinematic.gd:245`, `:333`, `:371`; `src/core/echo.gd:137` |
| deny | salvage wrong move and already-active/out-of-order district point | `src/core/main.gd:1522`, `:1942-1944` |
| end | ending cue | `src/core/main.gd:1885-1893` |
| gear_select / cell_seated | equip completion and cell refit completion only | `src/core/main.gd:2028-2031`, `:2293-2296` |
| scorepack | mood mapping play/explore/combat/boss/ending | `src/systems/atmosphere.gd:14-16`; selection at `src/core/main.gd:2313-2314` |

### 2.3 Dead or misleading cue metadata

`narrative_text.gd` stores per-clue cue metadata, including four cassette rows (`src/story/narrative_text.gd:31`, `:41`, `:61`, `:71`) and exposes it in the returned record (`:94-99`). Runtime `_read_narrative()` ignores that metadata: `ack` always plays `switch`, and every other narrative clue always plays `clue` (`src/core/main.gd:1617-1625`). This makes cassette use narrower than the narrative design implies.

The header comment in `atmosphere.gd` still describes "two offline Bfxr kit cues" (`src/systems/atmosphere.gd:3`), while `docs/PRODUCTION_GUIDE.md:25` correctly says the shipping kit cues are layered mechanical WAVs and that the Bfxr script is historical. The comment is stale.

### 2.4 Legacy root MP3 duplication cost

| legacy file | bytes | production counterpart | counterpart bytes | evidence |
|---|---:|---|---:|---|
| `cassette.mp3` | 35,151 | `field/cassette.ogg` | 22,330 | renderer mapping `tools/render_aaa_audio.py:369-376` |
| `clue.mp3` | 10,074 | `field/clue.ogg` | 9,620 | same |
| `dash.mp3` | 18,851 | `field/dash.ogg` | 16,766 | same |
| `deny.mp3` | 13,835 | `field/deny.ogg` | 10,330 | same |
| `end.mp3` | 114,145 | `field/end.ogg` | 72,003 | same |
| `open.mp3` | 25,747 | `field/open.ogg` | 20,911 | same |
| `pulse.mp3` | 18,224 | `field/pulse.ogg` | 16,532 | same |
| `rain.mp3` | 793,747 | `field/rain.ogg` | 551,366 | same |
| `reveal.mp3` | 80,918 | `field/reveal.ogg` | 58,029 | same |
| `shadow.mp3` | 116,653 | `field/shadow.ogg` | 76,047 | same |
| `step-gravel0.mp3` | 10,074 | `field/step_stone0.ogg` | 10,558 | same; note legacy `gravel` name |
| `switch.mp3` | 9,447 | `field/switch.ogg` | 8,279 | same |
| `frog.mp3` | 433,884 | none as a file; frog material is baked into `field/canal.ogg` | — | `tools/render_aaa_audio.py:377-378`; runtime alias maps `frog` to `canal` |
| `score.mp3` | 44,555 | none | — | `tools/render_aaa_audio.py:379-381`; no `score` runtime key |
| **legacy total** | **1,725,305** | | | **1.645 MiB / 11.7% of media payload** |

---

## 3. Mixing and playback architecture

### 3.1 Bus layout and focus ducking

The engine creates two buses dynamically, `MonsoonWeather` and `MonsoonScore`, by growing the bus count and sending them to `Master` (`src/systems/atmosphere.gd:9-12`, `:77-86`). Ambience players use the weather bus and music players use the score bus (`:103-137`). Focused reading/dialogue screens lower weather to `-9 dB` and score to `-5.5 dB` over 0.38s when entering and 0.88s when leaving (`:88-101`). `main.gd` enables this focus only for `shop`, `dialogue`, `choice`, `ledger`, `skills`, `legacy`, `cinematic`, and `ending` (`src/core/main.gd:365`).

Everything else is effectively on Master:

- the six local `AudioStreamPlayer` effects are not assigned to an effects bus (`src/systems/atmosphere.gd:119-123`);
- the three `AudioStreamPlayer3D` positional voices are not assigned to a positional bus (`:123-129`);
- there is no UI bus and no user volume mixer. The pause action only toggles Master mute (`src/core/main.gd:515-517`).

This is simple and robust, but it prevents independent user control of music/weather/effects/UI and makes combat ducking entirely manual.

### 3.2 Loading and boot cost

Clips are lazily loaded through `_clip()` and cached (`src/systems/atmosphere.gd:32-54`). Essential cues are loaded eagerly, plus rain beds and the village score (`:131-137`). During progressive boot, `main.gd` appends 32 boot units that each warm one clip in a frame (`src/core/main.gd:208-210`). In headless mode all clips load synchronously and mixing is disabled (`src/systems/atmosphere.gd:135-140`). This is a good browser-game pattern: it moves decode cost off the title critical path without changing shipped package size.

### 3.3 Voice pools and stealing

Local effects use six non-positional voices. Keys in `ESSENTIAL` — boss ring/rush/breath, cassette, switch, pulse — may scan voices 0-5 and, if all are busy, stop and steal voice 0. Non-essential cues scan only voices 2-5 and are silently dropped if those four are busy (`src/systems/atmosphere.gd:17`, `:245-262`). Gain is clamped to `-45..-6 dB` and pitch to `0.7..1.45` (`:258-261`).

Consequences:

- footsteps are non-essential, so they cannot steal voice 0/1, but they continuously occupy the shared non-essential pool;
- `threat_scrape`, `signal_cast`, `signal_hit`, `clue`, `reveal`, `open`, `end`, `deny`, `gear_select`, and `cell_seated` are not essential even though several are important feedback events;
- stealing is not age- or priority-aware: a new essential cue always cuts voice 0, even if voice 0 currently carries a more important essential cue.

Directional audio uses three 3D voices with `unit_size=5`, `max_distance=29`, and a 4800 Hz attenuation filter (`src/systems/atmosphere.gd:123-129`). A 160 ms per-key debounce suppresses machine-gun repetition (`:264-270`). If all three directional voices are busy the cue is dropped; there is no priority, no 2D fallback for safety-critical telegraphs, and no occlusion model.

### 3.4 Beds, zones, and crossfades

`bed()` swaps two ambience players and performs an 0.82s equal-power fade (`src/systems/atmosphere.gd:142-166`). Only one scene bed is audible at the end of the crossfade. `main.gd` chooses `rain_eave` indoors/under hard-coded shelters, `canal` near the canal centerlines, otherwise `rain`, and re-evaluates every 0.13s (`src/core/main.gd:2257-2263`, `:2312`).

This zone-switched design is a strong first pass, but it is not a layered ambience model:

- canal water replaces rain instead of sitting underneath it;
- frogs are baked into `canal.ogg` at fixed gain (`tools/render_aaa_audio.py:275-277`);
- eave shelter is a separate loop, not dynamic filtering/occlusion of outdoor rain;
- the bed does not react to weather phase even though visual rain amount is animated (`src/systems/weather.gd:171`, `:186`);
- there are no random thunder, wind-gust, drip, roof-runoff, insect, or distant-water one-shot layers.

### 3.5 Score switching

`TRACK_FOR` maps play→monsoon, explore→explore, combat→tension, boss→boss, ending→ending (`src/systems/atmosphere.gd:15`). Target gains differ by mood (`:16`). Score crossfades are 1.55s equal-power swaps through two music players; ending is the only non-looping cue (`:182-228`). `quiet` fades music out rather than substituting a tape-specific piece (`:187-195`).

Peaceful music alternates mechanically every 85 seconds, with restored-site count flipping the parity (`src/systems/atmosphere.gd:171-173`). Combat music is a boolean: any live enemy in the nearest region, the overload loop, or a nearby co-op replica selects `combat`; only final wave 3 selects `boss` (`src/core/main.gd:2312-2314`). There is no intensity gradient for enemy distance, enemy count, player health, telegraph state, or boss phase.

### 3.6 Captions

Every bed, local cue, footstep, and directional cue emits `heard`; `main.gd` connects this directly to captions (`src/core/main.gd:149`). Captions are bilingual and weighted: weather/steps/dash weight 1, threat/narrative cues weight 3, boss cues weight 4, with per-key debounce (`src/systems/captions.gd:87-103`). This is a real accessibility strength.

Limitations: `main.gd` hides the whole captions layer outside the play screen (`src/core/main.gd:371`), so cinematic tape/switch cues are not captioned even when audible; `signal_hit` is not essential in the audio voice pool; and stale legacy keys remain in the caption dictionary.

### 3.7 Measured level structure

Asset loudness was measured with ffmpeg `loudnorm` and decoded-PCM analysis as a relative sanity check, not as a mastering verdict:

| asset | integrated loudness | true peak | typical playback gain | implication |
|---|---:|---:|---:|---|
| `field/rain.ogg` | -24.6 LUFS | -4.7 dBTP | -22 dB bed level | roughly -46.6 LUFS after gain, about 11 LU under the village score |
| `field/rain_eave.ogg` | -18.5 LUFS | -5.1 dBTP | -21.5 dB bed level | roughly -40.0 LUFS after gain; sheltered rain is closer to the score |
| `field/canal.ogg` | -24.5 LUFS | -4.9 dBTP | -20 dB bed level | roughly -44.5 LUFS after gain; quiet for the main water identity |
| `music-monsoon.mp3` | -25.1 LUFS | -4.4 dBTP | -10.5 dB | roughly -35.6 LUFS after gain; dominant continuous peaceful layer |
| `scorepack/explore.ogg` | -26.9 LUFS | -8.5 dBTP | -12 dB | roughly -38.9 LUFS after gain |
| `scorepack/tension.ogg` | -25.4 LUFS | -4.1 dBTP | -15.5 dB | roughly -40.9 LUFS after gain; combat music is intentionally recessed |
| `scorepack/boss.ogg` | -23.1 LUFS | -10.0 dBTP | -13 dB | roughly -36.1 LUFS after gain, but with large true-peak headroom |
| `field/pulse.ogg` | -13.2 LUFS | -3.5 dBTP | usually -6 dB | roughly -19.2 LUFS after gain; a short transient far above beds/music |
| `field/shadow.ogg` | -23.6 LUFS | -4.7 dBTP | -9 dB as damage, -20 dB as hit feedback | roughly -32.6 LUFS as damage and only -43.6 LUFS as hit feedback |
| `kit/gear_select.wav` | -21.9 LUFS | -4.1 dBTP | -9 dB | roughly -30.9 LUFS after gain; clear mechanical confirmation |
| `encounter/threat_scrape.wav` | -22.5 LUFS | -1.0 dBTP | -21 dB in its only use | roughly -43.5 LUFS after gain; likely subliminal for a threat reveal |

The gains are defensible as a quiet-night aesthetic, but they are not the product of an explicit loudness target or user calibration. `listening_mix.gd` verifies audibility/peak behavior in the real mixer; it does not enforce a target loudness hierarchy.

---

## 4. Event coverage matrix

| event family | current audio | assessment |
|---|---|---|
| walking | 3 variants each for stone/wood/mud; no immediate repeat; pitch 0.95-1.045 (`src/systems/atmosphere.gd:236-240`) | good base, but surface model is too coarse |
| sprint/dash | dash whoosh at -12 dB (`src/core/main.gd:151`) | present |
| jump/landing | none; landing only changes camera shock (`src/core/player.gd:247-258`) and jumping only sets vertical velocity/lens lift (`:82-85`) | missing |
| wading/canal water | canal proximity selects the water bed, while `_step_surface()` maps the same proximity unconditionally to `wood` (`src/core/main.gd:2265-2272`) | missing/wrong: shallow water is traversable (`src/core/world.gd:280-292`) |
| pulse cast | normal `pulse`; overload `signal_cast`; per-tool pitch 0.80/1.0/1.23 (`src/core/main.gd:1824-1828`) | present, but normal cast is same key with pitch only |
| pulse hit, normal combat | long `shadow` cue at -20 dB if any target hit (`src/core/main.gd:1853-1855`) | weak/incorrect duration and semantics |
| pulse hit, overload | purpose-built positional `signal_hit` (`src/systems/field_ambush.gd:131-132`) | good, but confined to optional loop |
| pulse whiff/no energy/cooldown | mostly silent returns (`src/core/main.gd:1813-1822`) | missing negative/soft feedback |
| ordinary enemy telegraphs | visual mesh only; `_begin_warn()` emits audio only when `kind==3` boss (`src/core/echo.gd:388-429`) | major combat readability gap |
| boss telegraphs | positional `boss_ring`/`boss_rush` at -8 dB (`src/core/main.gd:1762-1764`) | good foundation |
| boss phase opening | positional `boss_breath` (`src/core/main.gd:1762-1764`) | good |
| enemy strike impact | `strike` leads to player damage cue `shadow` at -9 dB (`src/core/echo.gd:464-468`; `src/core/main.gd:1792-1805`) | no attack whoosh/impact distinction or direction |
| player death | same damage cue, then death screen; no death sting | missing |
| enemy defeat | `clue` at -14 dB (`src/core/main.gd:1778-1790`) | semantically wrong; sounds like loot/evidence rather than defeat |
| sentinel counter/lock | positional cassette/switch (`src/core/echo.gd:131-137`, `:208-210`) | creative but mechanically cryptic |
| camp rest | receiver `open` (`src/core/main.gd:1384-1388`) | semantic mismatch |
| doors/lamps | same receiver `open` (`src/world/district_interiors.gd:446-451`) | missing door/lamp-specific foley despite latch sources |
| evidence/clues | `clue` | present but overused |
| shop purchase | `clue` (`src/core/main.gd:2066-2068`); insufficient funds/items silently return (`:2053-2060`) | partial; missing error |
| gear equip | `gear_select` only after selection (`src/core/main.gd:2028-2031`) | present; wheel open/move/holster are silent |
| cell refit | only completion `cell_seated`; start/progress silent (`src/core/main.gd:2293-2296`) | partial |
| salvage minigame | `switch` or `deny` per step (`src/core/main.gd:1522`) | basic but present |
| altar/station progress | `switch`, completion `open`/`reveal` (`src/core/main.gd:1557-1567`, `:1948-1960`) | present but generic |
| generic UI navigation | no hover/move/confirm/back/open/close sound set | major gap |
| map/pause/help/gear screens | no screen-specific paper/map/plastic/kit handling sound; they are also excluded from listening-focus ducking (`src/core/main.gd:365`) | missing/inconsistent |
| cinematics | tape-specific cassette/switch beats (`src/story/cinematic.gd:225-228`, `:244-264`, `:327-342`) | strongest narrative audio, but no captions outside play |
| co-op remote players | guest-triggered host-side fire replication plays the avatar gesture and visual ring but no audio (`src/systems/coop_game.gd:449-488`); remote footsteps are absent | missing |
| weather progression | fixed zone loops only | underdeveloped relative to visual storm/dawn simulation |

---

## 5. Quality assessment

### 5.1 Production-quality elements

- **Weather beds:** the rain/eave/canal loops are layered from recorded rain, drips, roof, canal, and frog-night material, filtered and crossfade-looped (`tools/render_aaa_audio.py:263-277`). Durations are long enough to avoid obvious machine-gun repetition: 33s, 24s, and 39s.
- **Footsteps:** real recorded gravel/wood/mud transients are extracted with spacing and per-surface EQ (`:280-289`). Runtime round-robin avoids immediate repeats and pitch-varies each step (`src/systems/atmosphere.gd:236-240`).
- **Kit/encounter foley:** shipping WAVs are layered mechanical/electrical recordings rather than the historical Bfxr/SciPy synth pass (`docs/PRODUCTION_GUIDE.md:25`; `tools/render_aaa_audio.py:331-346`).
- **Score:** all five music cues are recorded Kevin MacLeod performances with documented CC-BY 4.0 provenance and required attribution (`docs/PRODUCTION_GUIDE.md:3-13`). Loop lengths are musically sensible (96-126 seconds).
- **Accessibility:** directional boss captions are actionable ("move to the center", "clear the lane") rather than merely descriptive (`src/systems/captions.gd:10-12`).

### 5.2 Semi-production elements

- **One-shot foley quality is good, but semantic use is not.** `open` is a convincing receiver/latch composite (`tools/render_aaa_audio.py:318`), yet it is used for lamps, doors, rest, and wave start. `clue` is a UI-select composite (`:316`) used for enemy death. `shadow` is a 4.8s suspense/thunder/radio composite (`:322-323`) used as both injury and a quiet hit confirmation.
- **Music is high-quality but not very adaptive.** Broad 1.55s crossfades are clean, yet combat intensity is binary and peaceful alternation is time/parity based rather than scene-aware.
- **Positional audio is useful but sparse.** Bosses and a few sentinel/ambush events use it; ordinary enemies, remote players, water sources, doors, and interactive props do not.

### 5.3 Placeholder-like or legacy leftovers

- The root MP3 set is legacy compatibility output, not current production runtime content. `docs/PRODUCTION_GUIDE.md` already describes root MP3s as compatibility exports; the renderer still regenerates them (`tools/render_aaa_audio.py:369-381`).
- `score.mp3` is explicitly a short magic/click composite, not a music score (`tools/render_aaa_audio.py:379-381`), and no runtime key consumes it.
- `frog.mp3` is an 18s standalone frog loop even though current canal frogs are baked into `canal.ogg` and `bed("frog")` aliases to `canal`.
- The Bfxr script `tools/render_kit_foley.cjs`, SciPy edit `tools/render_encounter_foley.py`, and first-pass `tools/edit_field_recordings.py` are historical. They are not part of the shipping asset pipeline described in `docs/PRODUCTION_GUIDE.md`/`docs/PRODUCTION_GUIDE.md`.

### 5.4 Loop seam defect

The renderer’s loop construction is almost right: it crossfades the loop head with material after the nominal end using equal-power weights (`tools/render_aaa_audio.py:209-217`). But line 218 then calls `fade(out, 0.025, 0.06)`, tapering the loop start and end. At runtime Godot loops the stream (`src/systems/atmosphere.gd:153`, `:214`), so each loop boundary goes through a deliberate low-energy notch. This affects all looped rain beds and all looped score cues. It will not click; it will periodically breathe or drop out, especially in sparse music.

The fix is small: for seamless loops, do not apply whole-file fade-in/out after the crossfade. Keep intentional fades only for true one-shots and the non-looping ending.

### 5.5 Provenance and reproducibility

The current pipeline is well documented: CC0 effect samples through the no-key Lots of Sounds API and CC-BY music copies, followed by offline PCM processing (`docs/PRODUCTION_GUIDE.md:3-7`; `docs/PRODUCTION_GUIDE.md:3-13`). No runtime network access or generation provider is involved.

Two caveats matter for future work:

1. **Render-time network is still required for sample metadata.** Even when a cached MP3 exists, `download_materials()` first calls the Lots of Sounds stream-metadata endpoint for every sample (`tools/render_aaa_audio.py:88-95`); `fetch()` can reuse a cached file only after a stream URL has been resolved (`:74-85`). It is therefore accurate to say "offline processing, no API keys" but not yet "fully offline reproducible from cache."
2. **Loudness control is rudimentary.** The renderer uses peak/RMS matching but not LUFS or true-peak limiting; there is no automated seam-energy or spectral-continuity regression.

---

## 6. Prioritized findings

Severity combines player impact, implementation risk, and evidence confidence.

| ID | severity | finding | evidence |
|---|---|---|---|
| F1 | high | Normal combat lacks clear hit, whiff, enemy-attack, and non-boss telegraph audio. | visual-only `_begin_warn()` except boss, `src/core/echo.gd:388-429`; hit fallback `src/core/main.gd:1853-1855` |
| F2 | high | Cue semantics are overloaded, preventing an learnable audio grammar. | `open`/`clue`/`shadow` uses in `src/core/main.gd:1387`, `:1566`, `:1735`, `:1789`, `:1800`, `:1854`, `:2067` |
| F3 | high | UI navigation and negative feedback are mostly silent. | silent buy failures `src/core/main.gd:2053-2060`; only success `clue` at `:2066-2068`; no generic UI registry/calls |
| F4 | high | 14 legacy root MP3s are unreachable and cost 1.645 MiB. | registry `src/systems/atmosphere.gd:22-30`; duplicate renderer `tools/render_aaa_audio.py:369-381` |
| F5 | medium-high | All seamless loops carry a boundary fade/dropout. | `tools/render_aaa_audio.py:209-218`; runtime looping `src/systems/atmosphere.gd:153`, `:214` |
| F6 | medium-high | Rain/water audio is static zone switching while visuals simulate changing rain and shallow water. | visual amount `src/systems/weather.gd:171`, `:186`; shallow canals `src/core/world.gd:280-292` |
| F7 | medium | Footstep surfaces do not match world materials or traversable water. | world asphalt/teak/river/turf materials `src/core/world.gd:273-300`, `:348-376`; only stone/wood/mud step sets |
| F8 | medium | Mixing lacks effects/UI/positional buses and user volume controls; voice stealing is blunt. | bus routing `src/systems/atmosphere.gd:103-129`; stealing `:245-262`; Master mute only `src/core/main.gd:515-517` |
| F9 | medium | Remote co-op players are visually present but sonically absent. | host-side remote fire replication `src/systems/coop_game.gd:449-488` creates gesture/ring but no cue; no remote footstep path |
| F10 | medium | Narrative cassette metadata is dead; cassette cues are less specific than designed. | metadata `src/story/narrative_text.gd:31-71`, hardcoded use `src/core/main.gd:1621-1625` |
| F11 | low-medium | Directional pool can silently drop safety cues and has no occlusion/fallback. | three voices and debounce `src/systems/atmosphere.gd:123-129`, `:264-278` |
| F12 | low | Documentation/comments are partially stale. | Bfxr comment `src/systems/atmosphere.gd:3` vs `docs/PRODUCTION_GUIDE.md:25`; stale caption keys `src/systems/captions.gd:13-14` |
| F13 | low | Renderer is not fully offline-reproducible even with cached materials. | metadata request before cache use `tools/render_aaa_audio.py:88-95` |

---

## 7. Improvement plan in small verified units

The existing offline renderer can produce almost all missing concrete foley without new services. Its sample catalog already includes UI select/error, door and school latches, thunder, canal water, scrape, whoosh/deep whoosh, cinematic whoosh, impact, metal thud, radio static, magic reveal, camera/cassette/switch clicks, and multiple footstep sources (`tools/render_aaa_audio.py:39-56`, `:292-328`). It can crop, EQ, pitch, detect transients, layer, loop, RMS/peak-match, and encode WAV/Ogg/MP3. The main constraint is source licensing/provenance discipline, not tooling.

### Unit 1 — Baseline measurement and hygiene (0.5-1 day)

- Add a small audit script or test utility that reports asset duration, true peak, integrated loudness, loop-edge RMS, referenced/orphan status, and total payload.
- Update the stale Bfxr comment in `atmosphere.gd` and remove stale `frog`/`step-gravel0` caption rows only after confirming no compatibility requirement.
- Decide whether legacy MP3 compatibility is still externally required. If not, stop rendering/shipping the 12 duplicates plus `frog.mp3`/`score.mp3`, or exclude them from the web pck while keeping a regeneration option.
- Verify with `tests/field_audio.gd` and package-size before/after.

**Expected win:** 1.645 MiB smaller media payload and a permanent measurement baseline.

### Unit 2 — Fix loop-boundary fades (small, isolated)

- In `tools/render_aaa_audio.py`, split `looped()` into seamless-loop behavior and intentional fade behavior; remove the final 25/60 ms whole-file fade for loops.
- Re-render only `rain`, `rain_eave`, `canal`, `music-monsoon`, `explore`, `tension`, and `boss`. Do not change the ending fade.
- Add automated checks: first/last 100 ms RMS must be within a target tolerance of body RMS; run `tests/score_rules.gd` and `tests/field_audio.gd`.

**Expected win:** less audible periodic breathing/dropout with no runtime code risk.

### Unit 3 — Introduce explicit buses and user controls (small runtime unit)

- Add `MonsoonSFX`, `MonsoonPositional`, and `MonsoonUI` buses; route existing effect and spatial players without changing cue assets.
- Add separate volume sliders or at least music/weather/effects toggles in pause/settings. Keep Master mute as a global shortcut.
- Extend `tests/listening_mix.gd` to assert bus assignment and non-zero captured output.

**Expected win:** controllable mix and a foundation for combat/weather ducking.

### Unit 4 — Minimum combat readability pass (highest gameplay value)

Render and wire a small set before attempting a large combat redesign:

- `hit_confirm` short transient for normal pulse hits; keep positional overload `signal_hit` as a special layer.
- `player_hurt` short impact/distortion distinct from `shadow`.
- `enemy_defeat` dissolve/receiver-dropout cue distinct from `clue`.
- 2-3 ordinary telegraph cues by shape family (lane, circle/fan, heavy sentinel), positional and captioned.
- optional attack whoosh/impact split for close strikes.

Wire enemy hit feedback where `enemy.hit()` is known (`src/core/main.gd:1848-1855`), player damage in `_damage()` (`:1796-1805`), defeat in `_defeated()` (`:1778-1790`), and telegraphs in `_begin_warn()` (`src/core/echo.gd:388-429`). Verify with `tests/encounter_audio.gd` plus a new non-boss telegraph capture test.

### Unit 5 — Core UI sound language

Use existing `ui_select`, `ui_error`, camera/cassette/switch source material to render short variants:

- `ui_hover` / `ui_move` (very quiet, 40-90 ms)
- `ui_confirm` and `ui_back`
- `ui_error` distinct from diegetic salvage `deny`
- `ui_open` / `ui_close` or screen-specific paper/map/kit handling sounds

Wire centrally where HUD actions are emitted, then suppress duplicates in flows that already play diegetic cues. Keep UI captions optional/weighted low because the UI is visible. Add listening-mix checks for bounded peaks and no overlapping flood when navigating quickly.

### Unit 6 — Interaction-specific foley

- Render door open/close and lamp on/off from existing latch/switch sources; stop using receiver `open` for every physical object.
- Add jump and landing variants by surface; hook the existing ground/landing detection in `player.gd`.
- Add refit-start and refit-loop or a short charging sequence before `cell_seated`.
- Honor `narrative_text.gd` cue metadata in `_read_narrative()` rather than hardcoding `clue` for all non-`ack` clues.
- Verify with `tests/field_audio.gd` and focused runtime tests around interiors/player movement.

### Unit 7 — Surface-aware movement audio

- Add at least `step_water`/`wade` and preferably concrete/asphalt and metal variants. The existing renderer already extracts real transients; additional CC0 sources can be added through the same provenance table.
- Correct surface detection so shallow canal water is water even when a wooden crossing is nearby, while actual teak crossings remain wood.
- Map asphalt roads separately from stone/gravel if the difference is audible; otherwise intentionally document the simplification.
- Extend the existing zone assertions in `tests/field_audio.gd` to canal/wading positions.

### Unit 8 — Layered dynamic ambience

Move from one active bed to independent layers:

1. continuous rain base whose gain follows weather phase;
2. eave/interior occlusion layer or filtered send;
3. positional or distance-blended canal water;
4. sparse random drip/runoff/insect/frog one-shots;
5. rare distant thunder/gust one-shots, weighted carefully for reduced intensity near dawn.

This can begin with two or three players rather than a full procedural system. The critical change is that canal and shelter no longer replace all rain. Verify captured peaks and bed transitions in `tests/listening_mix.gd`; preserve the existing focus duck behavior.

### Unit 9 — Co-op and positional polish

- Replicate remote player pulse cast/hit and footsteps as positional cues at controlled gain.
- Add a directional voice-priority/fallback rule: safety-critical telegraphs should steal the oldest non-boss positional voice or fall back to quiet 2D rather than disappearing.
- Optionally add simple occlusion/low-pass behavior when interiors or walls block line of sight.
- Verify with `tests/encounter_audio.gd` and multiplayer manual QA.

### Unit 10 — Adaptive score refinement (after SFX coverage)

- Replace boolean combat music with intensity states: no threat → explore/play; distant/enemy spawned → low tension; engaged/telegraphing → full tension; boss phase → boss.
- Consider filtered/alternate edits of the licensed cues rather than pretending stems exist. Do not claim interactive stems unless multitracks are actually available.
- Use `tests/score_rules.gd` as the regression harness and extend it for new state transitions.

### Unit 11 — Renderer reproducibility and loudness targets

- Cache the Lots of Sounds stream metadata or record immutable source URLs/hashes so cached renders can run without network metadata resolution.
- Add ffmpeg loudnorm/true-peak measurement to the render report and choose explicit playback loudness targets for beds, UI, footsteps, combat feedback, and score.
- Keep the no-key/public-source approach. Do not add runtime downloads.

---

## 8. Suggested first implementation order

If only the first few items are funded/scheduled, do them in this order:

1. **Unit 4 combat readability** — largest moment-to-moment player benefit.
2. **Unit 2 loop seam fix** — small, low-risk, affects every minute of play.
3. **Unit 5 UI sound language** — makes the game feel finished across menus.
4. **Unit 3 buses/controls** — enables safe mixing growth.
5. **Unit 1 legacy/payload hygiene** — easy packaging win once compatibility is confirmed.
6. **Unit 8 ambience layering** — largest atmospheric upgrade, but should follow measurement/control groundwork.
7. **Units 6-7 interaction and surface detail** — strong polish after the core grammar exists.

This order front-loads player-perceivable coverage while keeping each unit small enough to verify with the existing headless mixer tests.

---

## 9. Verification commands already present in the repository

From `docs/PRODUCTION_GUIDE.md:37-42` and `docs/PRODUCTION_GUIDE.md:19-22`:

```bash
build/tools/Godot_v4.7.2-stable_win64_console.exe --headless --audio-driver Dummy --path . --script res://tests/listening_mix.gd
build/tools/Godot_v4.7.2-stable_win64_console.exe --headless --audio-driver Dummy --path . --script res://tests/encounter_audio.gd
```

Also relevant:

```bash
build/tools/Godot_v4.7.2-stable_win64_console.exe --headless --audio-driver Dummy --path . --script res://tests/field_audio.gd
build/tools/Godot_v4.7.2-stable_win64_console.exe --headless --audio-driver Dummy --path . --script res://tests/score_rules.gd
```

`tests/field_audio.gd` already verifies clip existence/type, distinct beds, rain-zone selection, step-surface selection, and pool sizes. `tests/score_rules.gd` verifies mood-to-track mapping and score lengths. `tests/listening_mix.gd` and `tests/encounter_audio.gd` use the real Godot software mixer and capture buffers rather than merely checking file existence. New sound units should extend these tests instead of relying only on manual listening.

---

## Former `audit-water.md`

# Water, terrain collision, and swimming audit

Scope: read-only audit of the current browser RPG water/collision implementation, with a concrete implementation design for physically coherent canals, wading/swimming, exits, stamina/oxygen, routing, AI, saves, boats, drifting supplies, and flooded routes. This audit changes no source files.

## 1. Executive summary

The two canals are currently **paint, not water**. `World.CANALS` contains only centerline x and width pairs (`[-46,7]`, `[147,10]`) at `src/core/world.gd:17`. The playable terrain underneath them is one continuous flat box whose top is y=0 (`src/core/world.gd:275-276`), while canal banks, shallows, deep color, glints, and the animated water surface are separate quads a few centimeters above that plane (`src/core/world.gd:284-300`, `src/systems/weather.gd:265-273`). The file header explicitly documents this: land and shallow canals share one traversable plane and crossings are visual navigation rather than collision bottlenecks (`src/core/world.gd:3-4`). Consequently, the player can walk dry-shod straight across either canal today.

The route system already treats canals as obstacles, but only in the 2D guide graph. Grid nodes inside canal bands are omitted (`src/systems/field_route.gd:75-79`, `src/systems/field_route.gd:105-108`), arbitrary straight water crossings are rejected (`src/systems/field_route.gd:118-145`), and surveyed road/bridge lanes are the only legal crossings. This means physics and navigation currently disagree: the guide believes water is blocking, while the CharacterBody can simply walk through it.

There is no water locomotion at all. The player is a vertically oriented capsule with gravity, flat-ground jumping, dash movement, footstep emission only when `is_on_floor()`, and a y<-15 fallback teleport (`src/core/player.gd:52-65`, `src/core/player.gd:233-254`). There is no wading resistance, swimming state, buoyancy, stamina, oxygen, water entry/exit assist, water footstep surface, or underwater presentation.

Enemies are also flat-ground characters. Echoes seek the target in the XZ plane, apply gravity, and call `move_and_slide()` without sampling water (`src/core/echo.gd:178-268`). Their warning decals are projected to whatever ground collider lies below (`src/core/echo.gd:378-386`). Civilian NPCs are static visual actors and deliberately nonblocking (`src/world/village_npcs.gd:1-5`), so they do not path, but their placement tests assume nearby flat floor.

Water implementation therefore cannot be a small visual patch. The minimum coherent feature is an atomic foundation consisting of:

1. a canonical waterway/terrain-height data model;
2. carved visual and physical canal cross-sections, replacing the continuous ground lid inside canal corridors;
3. real bridge/deck/boat collision;
4. a player wading/swimming state machine with buoyancy, currents, stamina, oxygen, and exits;
5. routing/AI/save/co-op updates in the same feature branch.

## 2. Current implementation

### 2.1 Renderer and water presentation constraints

The project is tagged for Godot 4.3 feature compatibility and uses the GL Compatibility renderer (`project.godot:9`, `project.godot:19-20`). The existing canal shader is already appropriate for this target: it is `unshaded`, evaluates four analytic sine waves, computes a normal analytically, and fakes fresnel/moon/lamp reflections without screen-space reads, reflection probes, tessellation, or a fluid simulation (`assets/weather/canal-surface.gdshader:1-53`). New water work should remain in that cost class.

`Weather` creates one flat `PlaneMesh` per canal, sized to the nominal water width and 399 m long, at y=0.023 (`src/systems/weather.gd:265-273`), after being invoked for x=-46 width 7 and x=147 width 10 (`src/systems/weather.gd:95-100`). Puddle generation explicitly skips those canal x-bands so the canal surface remains clean (`src/systems/weather.gd:288-289`). The same system already propagates quality and reduced-motion settings into the water/puddle shader materials (`src/systems/weather.gd:165-168`), which is the right integration point for any additional water presentation.

### 2.2 Terrain and canal collision

`World` stores blockers in one `StaticBody3D` (`src/core/world.gd:43`) named `GroundAndBuildings` during construction (`src/core/world.gd:77-78`). The helper `_collider()` only creates axis-aligned `BoxShape3D` children (`src/core/world.gd:225-231`); there is no heightmap or terrain mesh collider.

The ground is:

- one painted 440 x 440 m soil quad at y=-0.006 (`src/core/world.gd:275`);
- one continuous 420 x 1.5 x 420 m box centered at y=-0.75, so its walkable top is exactly y=0 (`src/core/world.gd:276`);
- perimeter wall boxes at x/z +/-201 (`src/core/world.gd:277-279`).

Because the ground box spans the canal corridors, canals have no depression, water volume, current, or depth. The canal treatment in `_ground()` is a stack of painted strips: bank tint at y=0.012, river skin at y=0.018, shallow strips at y=0.019-0.020, a central thread at y=0.0205, lamp glints at y=0.024, and random highlights at y=0.022 (`src/core/world.gd:284-300`). The nearby comment explicitly says this geometry is never a collider (`src/core/world.gd:287-288`).

The generated bridge boards in `_add_road()` are also visual-only: boards use `_path()`, while rails/posts use `_beam()`/`_box()`; those helpers only emit mesh quads (`src/core/world.gd:196-202`, `src/core/world.gd:222-242`). When a road segment crosses a canal centerline, boards and rails are drawn flush with the gameplay plane (`src/core/world.gd:375-394`), but no collider is created for the deck or rails. `_river_approaches()` repeats the same assumption: visual grades rise only 13 cm while collision remains the existing plane (`src/core/world.gd:1418-1420`). The boardwalk strips at x=-41.2, -50.6, 140.6, and 153.8 are painted thin planks/boxes, not navigational colliders (`src/core/world.gd:1445-1454`).

The only real bridge colliders found are the two `EastCrossing` decks instantiated at z=-122 and z=104 (`src/core/main.gd:271-277`). `EastCrossing` draws a timber deck and creates one transparent box collider plus rail blockers (`src/systems/field_route.gd:294-342`); the deck collider is the transparent solid at `src/systems/field_route.gd:315`, and the rail colliders are the transparent solids at `src/systems/field_route.gd:320`. Even here the collider top is only approximately flush with the old flat plane.

### 2.3 Existing boats, runoff, and decorative floodwater

Three tethered skiffs are drawn in the west canal at z=-7, 4, and 11 (`src/core/world.gd:666-667`). `_boat()` is entirely visual geometry: hull quads, benches, motor, beams, and ribbons are generated at `src/core/world.gd:673-706`, with no collision body. Once water becomes traversable, players would swim through these hulls unless collision or explicit floating-object behavior is added.

There is one useful collision precedent: the hauled-out rescue long-tail at the relief pier deliberately creates a `BoatHull` `StaticBody3D` with three short box sections rather than one large invisible courtyard box (`src/world/district_detail.gd:326-334`). Its test verifies both road clearance and player blocking (`tests/relief_pier.gd:31-40`).

Other water-looking surfaces are intentionally non-simulated:

- the landing storm garden says its water is above the underlying game ground and retained by the parapet (`src/world/floodworks.gd:28-42`);
- the pump stormwater race is a flush visual channel whose solid floor intentionally remains flat so the player and echoes can cross it (`src/world/floodworks.gd:269-292`);
- market runoff is explicitly “not a water simulator” (`src/world/market_runoff.gd:1-4`), with restoration only animating a shader `flow` parameter (`src/world/market_runoff.gd:59-72`).

These are good future consumers of a shared shallow-water volume API, but they are not water gameplay today.

### 2.4 Player movement

The player is a `CharacterBody3D` on collision layer/mask 1 with `floor_snap_length=0.3` (`src/core/player.gd:52-55`). Its capsule is height 1.7, radius 0.28, centered at y=0.88 (`src/core/player.gd:56-62`), so the capsule bottom is approximately 0.03 above the body origin. The camera is at y=1.61 (`src/core/player.gd:63-65`).

Jumping simply sets `velocity.y=5.3` when active and on the floor (`src/core/player.gd:92-95`). Normal movement is horizontal acceleration toward `flat * speed`, dash multiplies speed by 2.4, gravity is fixed at 17.2 m/s², and movement resolves through one `move_and_slide()` (`src/core/player.gd:233-245`). Footsteps accumulate only while `is_on_floor()` and emit every 3.8 m (`src/core/player.gd:247-251`). The only out-of-world recovery is a teleport from y<-15 to y=2 (`src/core/player.gd:252-254`). No water state exists anywhere in this controller.

Input already has rebindable `jump`, `dodge`, and `interact` actions (`src/systems/controls.gd:21-23`), so swimming can be implemented without adding a new input surface: movement plus camera pitch can control dive direction, `jump` can be a surface stroke/climb assist, `dodge` can be a stamina-costly kick, and `interact` can confirm dock/ladder exits.

### 2.5 Routing, atlas, audio, and footsteps

`FieldRoute` is a sparse 2D graph, not a navmesh. It places coarse grid nodes outside canal bands and denser nodes near the market (`src/systems/field_route.gd:73-82`), then adds sampled road edges (`src/systems/field_route.gd:83-91`). `_canal_at()` is a simple x-band test (`src/systems/field_route.gd:105-108`). `walkable()` rejects canal crossings unless sampled points are within a surveyed road corridor, then performs horizontal physics raycasts at heights 0.34 and 0.93 (`src/systems/field_route.gd:118-145`). Pathfinding is uniform-cost Dijkstra-like expansion over those edges (`src/systems/field_route.gd:153-205`). Separately, `_river_approaches()` already prefers road attachment points on the same bank when linking sites back to the road network (`src/core/world.gd:1428-1435`), so some content logic is canal-aware even though physics is not.

The route trail assumes dry, fairly flat ground: each stamp is positioned by a downward raycast and abandoned if the hit normal has `normal.y<0.8` (`src/systems/field_route.gd:269-292`). In water there will either be no hit at a useful height or a hit on the riverbed far below the surface.

The status payload still passes the raw `world.CANALS` array to the HUD/atlas (`src/core/main.gd:2258`). The atlas draws canals as vertical decorative bands directly from the `[x,width]` pairs (`src/systems/field_atlas.gd:119-126`). It already overlays roads and simple ink crossing ticks where road segments intersect those bands (`src/systems/field_atlas.gd:133-151`), but has no depth, current, exit, bridge-clearance, dive-gate, or hazard semantics. Building footprints come from a box-collider survey that only accepts `BoxShape3D` colliders with minimum x/z >=3.2, maximum x/z <=48, and y size >=2.25 (`src/systems/atlas_survey.gd:5-18`); new terrain colliders must not accidentally satisfy this filter and pollute the building survey.

Audio already has a canal ambience bed and only stone/wood/mud step variants (`src/systems/atmosphere.gd:6-13`). The canal bed zone is selected within canal half-width +3.7 m (`src/core/main.gd:2260-2266`). However `_step_surface()` reports canal-adjacent ground as “wood” within half-width +2 m (`src/core/main.gd:2268-2275`), a legacy boardwalk approximation rather than a water/splash surface. Player steps are connected to that surface selector at `src/core/main.gd:150`.

### 2.6 NPC and enemy pathing assumptions

Civilian NPCs are static visual rigs. Their fixed positions are all on land (`src/world/village_npcs.gd:5`) and the file states they never add walking/collision bodies (`src/world/village_npcs.gd:1-3`). Tests assert deterministic positions, no collision objects, no overlap with world geometry, and a raycast floor under each NPC (`tests/village_npcs.gd:31-39`). They do not need pathfinding, but any terrain-height change near their positions must preserve those floor assumptions.

Echoes are physically moving enemies with capsules on layer 2/mask 1 (`src/core/echo.gd:78-89`). Their update:

- flattens the target vector to XZ (`src/core/echo.gd:187-189`);
- moves in SEEK/WARN/DIVE/REST without any water query (`src/core/echo.gd:213-268`);
- applies fixed gravity and `move_and_slide()` (`src/core/echo.gd:265-268`);
- resets only if y<-18 (`src/core/echo.gd:271-273`).

Attack telegraphs are ground projections. `_floor_point()` casts down and places the warning slightly above the hit (`src/core/echo.gd:378-386`), while `_inside_telegraph()` rejects targets only when their y differs from the attack origin by more than 2.2 m (`src/core/echo.gd:443-457`). On carved riverbeds this can put warning decals underwater and produce ambiguous hits on swimmers.

The pump’s Far Shore overload has fixed wave offsets and a fixed arena anchor (`src/systems/field_ambush.gd:5-13`). Its test explicitly assumes every spawn can reach the player entrance in a straight pursuit route with a clear aim/sight line (`tests/floodworks.gd:80-89`). There is no navigation mesh anywhere; water-aware enemy behavior must be layered onto direct steering rather than delegated to navmesh pathfinding.

### 2.7 Vegetation and props tied to the flat waterline

`MonsoonVerge` plants sedge exactly at the current canal edge, x=center +/- (half width -0.40), with fixed z clusters (`src/world/monsoon_verge.gd:65-70`). All vegetation positions are emitted at a fixed y=0.032 (`src/world/monsoon_verge.gd:99`). Once banks and beds are carved, these plants either float above the bed or sit at the wrong waterline unless placement samples the same terrain-height function as the generated geometry.

`MonsoonMeadow` excludes meadow grass from canal bands plus margins (`src/world/monsoon_meadow.gd:117-119`) and separately avoids the four boardwalk x positions/spans (`src/world/monsoon_meadow.gd:120-124`). Tests assert sedge follows the waterlines (`tests/monsoon_verge.gd:33-39`) and meadow grass stays out of open canal water and nonblocking (`tests/monsoon_meadow.gd:142-144`). These tests need semantic updates from “flat x-band” to “sampled water/bed/bank region.”

### 2.8 Saves and co-op replication

The RPG save format is currently `SAVE_VERSION := 1` (`src/core/rpg.gd:3`). `save_game()` writes that version plus an unversioned `extra` dictionary (`src/core/rpg.gd:156-169`). `load_game()` rejects any save whose version is not exactly `SAVE_VERSION` (`src/core/rpg.gd:179-192`), so bumping to 2 without a migration path would orphan existing saves.

The field `extra` currently stores x/y/z, yaw, hp, equipment, cells, route card, holster state, and time (`src/core/main.gd:1004-1006`). But Continue discards saved y entirely and always respawns at y=1.1 with clamped x/z (`src/core/main.gd:987-989`). This is safe only because the terrain is flat. Autosaves occur every 12 seconds (`src/core/main.gd:2329-2331`), including potentially mid-water unless the new state is serialized deliberately.

Co-op is a second compatibility constraint. Pose packets carry position and yaw (`src/systems/coop_game.gd:492-501`), but `_read_pos()` currently rejects y<-1.0 (`src/systems/coop_game.gd:130-133`). A swimmer in the proposed roughly 2.1 m-deep channel will usually have a body origin below that limit, so deep-water poses would be dropped. Remote avatars only interpolate position/yaw and infer a walk gait from horizontal speed (`src/systems/coop_avatar.gd:49-61`); they have no swimming pose/state. Guests also snap directly to host-provided positions during reconciliation (`src/systems/coop_game.gd:540-558`).

## 3. Implementation design

### 3.1 Canonical waterway and terrain data

Create a small canonical waterway module, for example `src/systems/waterways.gd`, owned by `World` and passed to player, route, AI, vegetation, tests, and environmental objects. Do not make `Area3D` overlap events the source of truth; analytic sampling is deterministic in headless tests, cheap in the browser, and matches the two straight canals. Areas may still be used later for presentation, but gameplay should query one sampler.

Recommended canal spec fields:

```gdscript
{
    "id": "west_canal",
    "x": -46.0,
    "width": 7.0,
    "z_min": -200.0,
    "z_max": 200.0,
    "water_y": -0.22,
    "shore_bed_y": -0.22,
    "mid_fraction": 0.60,
    "mid_bed_y": -0.75,
    "deep_shoulder_fraction": 0.10,
    "deep_shoulder_y": -2.18,
    "bed_center_y": -2.35,
    "bank_width": 2.4,
    "crest_width": 1.1,
    "current": Vector2(0.0, 0.55),
    "overhead_obstructions": [/* bridge x/z ranges plus underside y */],
    "exits": [/* generated/authored exit descriptors */]
}
```

Keep the legacy `world.CANALS` x/width array temporarily as a compatibility projection because audio, map, route, vegetation, and tests consume it directly. Internally, new code should use the spec API; do not permanently maintain two independent sources of truth.

Use one cross-section function for visual mesh, collision mesh, placement, routing, and tests. Recommended vertical datum:

| Cross-section location | Height |
| --- | ---: |
| outer bank, `abs(dx)=half_width+2.4` | y=0.00 |
| low berm/crest, `abs(dx)=half_width+1.1` | y=+0.10 |
| shoreline, `abs(dx)=half_width` | bed y=-0.22 |
| mid-channel shelf, `abs(dx)=half_width*0.60` | bed y=-0.75 |
| deep shoulder, `abs(dx)=half_width*0.10` | bed y=-2.18 |
| centerline | bed y=-2.35 |
| water surface | y=-0.22 |

Interpolate piecewise-linearly in `abs(dx)` between those control points for both mesh and collision; do not add unsampled noise to the gameplay surface. Small visual irregularities can be separate non-colliding detail. This makes the nominal width match the visible waterline: bed and surface meet at the shoreline. It gives a zero-depth edge, about 0.53 m of water at the mid-channel shelf, a center depth of 2.13 m, and a swimmable central thread roughly 44 percent of the nominal water width. The exit-relevant shore-to-shelf slopes remain around 15-21 degrees; even the deeper underwater transition stays below roughly 40 degrees in the narrower west canal, so it does not become an invisible wall to default `CharacterBody3D` floor/slope behavior. The center depth is deliberate: a 1.7 m capsule can fully submerge while diving, making oxygen meaningful rather than decorative. The low bank crest also aligns closely with the existing boardwalk top height of 0.118 (`src/core/world.gd:1445-1454`). Numbers can be tuned, but they should live once in the spec rather than in separate visual/collision constants.

### 3.2 Terrain geometry and collision construction

Replace the single ground lid inside canal corridors. Because both canals are straight north-south strips, simple axis-aligned segmentation is sufficient:

1. Define corridor x-ranges as `center +/- (half_width+bank_width+small_margin)`.
2. Emit the existing flat soil visual/collision as separate land boxes outside those corridors, keeping the y=0 top outside the banks. Share the exact outer-bank x coordinate or overlap it by a few centimeters so capsule raycasts cannot fall through a seam.
3. Generate each canal strip as a low-triangle extruded cross-section mesh covering the full playable z range to the perimeter walls (use z=-200..200 rather than reproducing the legacy 399 m paint length exactly).
4. Use the same generated triangles in segmented `ConcavePolygonShape3D` static collision, or a small set of convex wedge strips if profiling shows concave-static queries are costly. Segment collision along z into roughly 10-20 m chunks instead of one 400 m long set of razor-thin triangles; this is friendlier to broadphase, raycasts, and floating-point precision. Do not collide the entire painted village mesh.
5. Keep the perimeter walls unchanged (`src/core/world.gd:277-279`).

The painted continuous soil quad at `src/core/world.gd:275` also has to be cut or segmented; otherwise it will remain as a visible horizontal lid across the carved canal. Remove the old y=0.012-0.024 “water” paint layers (`src/core/world.gd:284-300`) and replace them with bed/bank materials plus the existing shader surface repositioned to `water_y` in `Weather._water()` (`src/systems/weather.gd:265-273`). Resize that plane to the canonical z range and keep it marginally inset from the nominal width so its edge does not z-fight the shoreline. The shader surface remains visual-only; swimming interacts with the analytic sampler, not a water-plane collider. The hardcoded puddle exclusion widths (`src/systems/weather.gd:288-289`) must also come from the canonical spec expanded by `bank_width`, rather than remaining separate constants.

The construction ordering in `build_steps()` is explicitly load-bearing (`src/core/world.gd:69-73`). Insert water terrain generation immediately after `_ground` and before route/bridge generation so later crossings and placement can query final heights.

### 3.3 Bridge, boardwalk, boat, and bank collision

Add real colliders to every gameplay crossing:

- Generated road crossings from `_add_road()` (`src/core/world.gd:375-394`) need thin oriented deck boxes matching their visual plank runs, plus narrow rail/post blockers where rails are visibly continuous (leaving deliberate gaps at authored water exits). Trim or suppress the ordinary flat road paint inside the water channel so it does not remain as a second floating ribbon beneath the planks. Recommended v1 deck collision dimensions put the underside at y=0.00 and the top near the visible planks at y=0.06-0.07; that underside is the dive-gate clearance datum. The existing `_collider()` helper is axis-aligned (`src/core/world.gd:225-231`), so either extend it to accept yaw or create rotated `StaticBody3D` collision shapes in the same style as floodworks `_block()` (`src/world/floodworks.gd:116-123`).
- Align `EastCrossing`’s transparent deck collider with the visible deck top rather than leaving the current slight offset (`src/systems/field_route.gd:308-320`).
- Add collision to the boardwalk planks at the four canal-bank x positions (`src/core/world.gd:1445-1454`).
- Add narrow hull colliders to the three west-canal skiffs (`src/core/world.gd:666-706`), following the relief-pier precedent of several short sections rather than one large box (`src/world/district_detail.gd:326-334`). Because those skiffs are currently authored around y=0.16 while the proposed water surface is y=-0.22, lower or gently bob the visual hulls and keep colliders registered to the actual waterline; do not leave them hovering above the canal.

Keep terrain, decks, boardwalks, banks, and boat hull blockers on collision layer 1: the player collides with mask 1 (`src/core/player.gd:52-55`) and echoes also use mask 1 even though their own bodies are layer 2 (`src/core/echo.gd:78-81`).

Decision for the first implementation: the existing low decks are **dive gates with a dry portage alternative**, not invisible water walls. They are only centimeters above the old gameplay plane (`src/core/world.gd:375`, `src/systems/field_route.gd:308-315`), so surface swimming under them is impossible. With the proposed 2.13 m center depth, however, the upright capsule has a deliberately tight but real underwater window: using the capsule offsets, camera submersion plus underside clearance leaves about 0.55 m of vertical tolerance at mid-channel (about 0.43 m if the whole capsule must be below the surface). A player can dive under a low deck; a player who cannot or does not want to dive uses a nearby bank/deck exit, crosses dry, and re-enters. This only works if deck colliders are aligned precisely to their visible undersides and the bed is not over-tessellated above the canonical depth. Do not raise bridges in v1, and do not add hidden underwater curtains.

### 3.4 Water sampling API

The sampler should expose at minimum:

```gdscript
func sample_water(pos: Vector3) -> Dictionary
# {
#   volume_id, water_y, bed_y, depth, current:Vector2,
#   bank_distance, in_volume, overhead_y, exit_candidate
# }

func terrain_height(x: float, z: float) -> float
func water_depth(x: float, z: float) -> float
func nearest_exit(pos: Vector3, radius: float) -> Dictionary
func surface_swim_clear(a: Vector2, b: Vector2) -> bool
func dive_passage_clear(a: Vector2, b: Vector2) -> bool
```

`terrain_height()` must exactly match the generated visual/collision cross-section. Use it for vegetation roots, exit landing positions, tests, and spawn validation rather than raycast-only ad hoc logic. For future flooded areas, support additional axis-aligned rectangles or triangulated polygons with constant `water_y`, `bed_y`, current, and depth. The canals remain specialized because their bed varies by x.

### 3.5 Player locomotion state machine

Implement the state machine inside `player.gd`, keeping the existing `CharacterBody3D`. A separate water controller component can hold tuning/state, but movement should remain in one physics path so collision response stays deterministic.

States:

| State | Meaning | Important behavior |
| --- | --- | --- |
| `DRY` | water depth below 0.06 m | current movement unchanged |
| `WADING` | depth about 0.06-0.98 m while bottom contact is available | gravity and ground collision remain; speed/jump are depth-limited |
| `SWIMMING` | depth above 0.98 m, or no bottom support in depth above 0.78 m | custom buoyancy, drag, current, stroke movement |
| `EXITING` | short assisted mantle onto bank/dock/ladder/deck | input damped for about 0.3 s; validated movement to a safe stand position |

Use hysteresis to avoid oscillation:

- enter wading at depth >0.12, leave at depth <0.06;
- enter swimming at depth >0.98;
- return to wading only when local standing depth <0.78 and a downward ray/shape query confirms bottom support;
- never enter `EXITING` unless a capsule overlap/sweep validates the landing.

Because the capsule has radius 0.28, do not sample only the center point on sloped banks. Sample the center plus small forward/back or left/right foot offsets and use the deepest sample for entering water and the shallowest supportable sample for leaving it; otherwise the state machine can flicker exactly at the shoreline.

Replace the current y<-15 fallback (`src/core/player.gd:252-254`) with recovery to the last validated dry/exit position, or at least to the canonical water surface with `SWIMMING` state and full oxygen. Resetting to y=2 at the same x/z can otherwise drop the player back into the same deep-canal failure loop.

In `WADING`:

- keep gravity and `move_and_slide()`;
- scale speed by `lerp(1.0, 0.58, clamp((depth-0.12)/0.85, 0, 1))`;
- disallow normal jumps above knee depth (about 0.35 m) and disable dash above waist depth (about 0.75 m);
- emit splash steps from the same `took_step` cadence, with shorter distance in deep wading.

In `SWIMMING`:

- keep `move_and_slide()` for collision response, but disable dry gravity/floor snapping and drive `velocity.y` only from buoyancy, vertical drag, and stroke input;
- horizontal target speed should be about `min(3.1, speed*0.36)`, before stroke/current modifiers, with acceleration/drag around 24-30 rather than the dry acceleration of 57 (`src/core/player.gd:237-241`);
- forward movement uses camera pitch, so looking down while moving forward dives and looking up ascends; lateral movement stays mostly horizontal;
- `jump` is a surface/upward stroke, not a ground jump;
- `dodge` becomes a short stamina-costly kick rather than the dry 2.4x dash (`src/core/player.gd:237-241`);
- footstep events stop; swim stroke cues use distance or time instead.

### 3.6 Buoyancy, drag, currents, and diving

Use a simple displaced-volume approximation, not rigid-body fluid physics. With capsule height 1.7 and bottom approximately `position.y+0.03` (`src/core/player.gd:56-65`):

```text
submerged = clamp((water_y - bottom_y) / 1.7, 0, 1)
neutral_submerged = 0.74
vertical_accel = 26.0 * (submerged - neutral_submerged)
               - 8.5 * velocity.y
               + stroke_vertical
```

Positive `stroke_vertical` is upward. Implement it from the vertical component of pitch-directed forward stroke plus the jump/dodge water actions, not as a separate always-on input. This yields a stable, near-critically damped surface pose with roughly three quarters of the capsule submerged and the camera a few decimeters above the water. Clamp vertical velocity to about +/-2.2 m/s. Add a very small sinusoidal bob only when reduced motion is off; the existing controller already disables camera bob for reduced motion (`src/core/player.gd:257-276`).

Apply canal current as an XZ acceleration or target-velocity term:

- full current effect while swimming;
- 25-35% effect while wading;
- no effect when standing on a dry deck/bank.

Initial current can be modest, `Vector2(0,0.55)` m/s along +z, tuned per canal. The shader already has a broad down-current sine component (`assets/weather/canal-surface.gdshader:14-20`); align content direction and visual ripple direction rather than adding a costly simulation.

Oxygen is meaningful because camera-pitch swimming allows voluntary diving. The downward stroke must be strong enough to overcome reserve buoyancy: with the damping above, allow `stroke_vertical` up to roughly +/-15.0 m/s² while stamina is available, yielding a useful but not fast terminal dive speed around 0.8-1.0 m/s when fully submerged; reduce it sharply at zero stamina. Do not attempt horizontal capsule rotation or underwater squeezing in v1; low decks remain dive gates rather than crawl spaces.

### 3.7 Exit affordances: banks, docks, ladders, decks, boats

Exits must be layered. Use one descriptor shape for all authored/generated exits, for example `{kind:"bank|deck|ladder|boat", position:Vector2, stand_position:Vector3, approach_radius, facing, priority}`; `stand_position.y` is derived from the landing surface, not stored as a second independent truth.

1. **Natural banks:** the sloped cross-section lets players wade out where depth falls below the swim-exit threshold. This is the primary everywhere exit.
2. **Deck/boardwalk exits:** existing boardwalk runs and crossing ends become explicit exit descriptors. Their landing y is sampled/generated, not hardcoded to y=0.
3. **Ladder/dock exits:** add a few visible ladder rails, posts, or lowered planks at the skiff moorings z=-7/4/11 and at strategic east-bank boardwalks. These are low-poly geometry plus data, not new input mechanics.
4. **Boat gunwales:** moored skiffs may provide exit points onto a deck/gunwale only if their colliders and stand positions are validated. Otherwise they are obstacles, not exits.

Assisted exit algorithm:

```text
if SWIMMING and nearest_exit(pos, 1.45m) exists:
    show contextual “climb out” prompt
    if movement points toward it or interact is pressed:
        validate stand_position with the real capsule shape
        # stand_position.y is generated as landing_surface_y - 0.03,
        # matching the capsule bottom offset rather than hardcoding y=0
        enter EXITING for ~0.30-0.38 s
        move along a short upward arc, then restore normal collision/state
```

Use `PhysicsShapeQueryParameters3D` validation, the same style as the existing capsule-clearance tests (`tests/floodworks.gd:18-28`). Never teleport into geometry or through a rail. Do not autoserialize the transient `EXITING` state as a long-term pose.

### 3.8 Stamina, oxygen, health, HUD, and audio

Add player-local meters:

```text
stamina: 0..100
oxygen: 0..100
```

Recommended tuning:

- swimming while moving: -4.5 stamina/s;
- burst kick: -12 stamina per use plus extra drain during the burst;
- treading water: -1.2 stamina/s;
- deep wading: -2.0 stamina/s while moving;
- dry ground recovery: +18 stamina/s;
- shallow stationary wading recovery: +7 stamina/s;
- oxygen drain while camera/head is below water: -10/s;
- oxygen recovery at surface: +22/s;
- at oxygen 0: 7 hp/s drowning damage and a strong involuntary upward buoyancy/stroke penalty.

At stamina 0, do not instantly drown the player. Instead remove burst input, reduce swim speed to about 65%, and lower neutral buoyancy slightly so mistakes become dangerous but recoverable. HP remains owned by `main.gd`; the player can expose `drowning_damage_rate` or emit a signal that `main.gd` applies beside the existing HP regeneration step (`src/core/main.gd:2296-2302`), with damage applied before regeneration so the net rate is explicit and the existing death path remains authoritative. Stamina/oxygen drain must use the same gameplay tick. Do not implement it solely in `_physics_process()`: the gear wheel currently disables player physics while open (`src/core/main.gd:759-779`), which would otherwise become an exploit that pauses drowning while time, HP regeneration, and autosave continue (`src/core/main.gd:2277-2302`).

Combat/tool rule for v1: a swimmer whose camera/head is above the surface may fire the normal pulse/tool at the normal energy cost; an underwater player cannot fire, refit, or use fixed world interactions until surfacing. Water exits and floating supply interactions are the explicit exceptions. This avoids making every canal crossing a completely defenseless combat deadlock while keeping implementation and prompts simple. The existing rebindable pulse/interact actions remain the input surface (`src/systems/controls.gd:23-25`).

HUD currently merges status and redraws only health/signal resource bars (`src/core/hud.gd:443-481`). Add compact contextual stamina/oxygen bars that appear when in water or below full, using the same throttled `_status()` path rather than a new per-frame UI loop. Include accessible text values, not color-only feedback.

Audio needs new splash/swim cues or carefully reused existing assets. `_step_surface()` should return a real water/splash surface based on player state rather than the current canal-as-wood approximation (`src/core/main.gd:2268-2275`). The canal ambient bed can remain zone-based (`src/core/main.gd:2260-2266`). New cues also need bilingual captions in the existing captions table, which already localizes rain/canal/footstep surfaces (`src/systems/captions.gd:3-9`). Underwater presentation should be a cheap fog/color overlay or HUD vignette; do not use screen-space refraction because of the GL Compatibility constraint (`project.godot:19-20`).

### 3.9 Routing, atlas, and route trail

Keep the existing dry `walkable()` semantics for regression and AI. Add an explicit multi-modal API rather than silently turning every canal crossing into a valid walking edge:

```gdscript
enum TraverseMode { DRY, WADE, SWIM, DIVE }
func walkable(a,b) -> bool                         # unchanged dry rule
func swimmable(a,b, allow_dive:=false) -> bool     # continuous water + clearance
func path(from,to,policy) -> Array                 # DRY_ONLY default, SWIM_ALLOWED optional
```

Changes needed:

- Include canal-band nodes in a separate water graph or tagged edge set. They are currently omitted at graph construction (`src/systems/field_route.gd:75-79`). Because the canals are straight, centerline nodes every 6-8 m plus nodes at exits/bridge gates are enough; do not densify the whole water surface like a land grid.
- Cost water edges at least 2.2-2.8x their geometric length so bridges remain preferred when reasonably close. If a leg is directional, use the upstream/slower cost rather than averaging in favorable current. The current path cost is geometric distance plus only a small off-edge penalty (`src/systems/field_route.gd:197`).
- Split swim edges at low bridge/dive-gate z-ranges. For a candidate swim connector, sample water depth at least every metre and require continuous depth above the wade/swim threshold; also sweep or raycast a swimmer-sized volume near `water_y` so decks, hulls, rails, and gratings are real blockers rather than ignored 2D annotations. Where the surface sweep is blocked by a low deck, probe the submerged capsule volume too and mark the edge `requires_dive`; ordinary `SWIM_ALLOWED` routing may include it only when the policy permits diving, otherwise it is treated as blocked and the route uses a portage exit/dry crossing.
- Validate dry bridge crossings with downward deck/ground support probes as well as the existing horizontal blocker rays (`src/systems/field_route.gd:139-145`); after the ground lid is removed, “over a surveyed road” must not be enough to certify an unsupported gap as walkable.
- Connect water to land only at natural shallow bank slopes or validated exits.
- Default player guidance remains dry-safe. If the player is already swimming or explicitly chooses a water route, the guide may use swim legs and label them as such. Because the current `path()` result is only `Array[Vector2]`, return a parallel leg-mode array or structured `{point,mode}` entries for presentation; do not infer mode later from whichever point happens to be in the channel.

The atlas should continue drawing canals, but add bridge/exit/hazard affordances instead of implying uniform traversal (`src/systems/field_atlas.gd:119-126`). At minimum, distinguish dry crossings, dock/ladder exits, and water-only legs. The route trail cannot use downward ground stamps in deep water (`src/systems/field_route.gd:286-289`); use a few floating water-surface chevrons for swim legs, or suppress in-water stamps and show a clear exit/landing marker.

Ensure new terrain colliders do not become bogus “building footprints.” The atlas survey only scans box colliders of building-like dimensions (`src/systems/atlas_survey.gd:5-18`), so long strip terrain is naturally excluded, but any smaller bank/retaining-wall boxes should stay below the height threshold or outside the size window.

### 3.10 Enemy and NPC behavior

Do not introduce a navmesh. Extend direct steering with water awareness:

1. Give each echo kind a data-driven water capability, for example a single `WATER_CAPABILITY` table indexed by kind with `land/shallow/swim` values. At minimum, Flood ribbon (kind 5; names/kinds are listed at `src/core/echo.gd:13-25`) should be water-capable. Reel skater may be shallow-water capable if desired. Ordinary land echoes should avoid deep water.
2. Before SEEK movement, sample depth one body-length ahead. Land enemies may enter shallow water with a simple speed penalty (about 0.65x in knee-deep water) but must not walk off the deep slope unless water-capable.
3. If the target is across a canal, non-swimmers steer to the nearest surveyed bridge crossing already present in the road/bridge data rather than moving straight through deep water. Because canals are vertical and few, a simple bank/crossing waypoint rule is enough; no full navigation mesh is needed.
4. Water-capable echoes use buoyancy/vertical locking at the surface and reduced speed. They should not apply ordinary ground gravity while swimming (`src/core/echo.gd:265-268`).
5. Do not let land enemies start ground attacks when either attacker or target is in deep water unless the attack is explicitly water-valid. Water-capable attacks should place telegraphs at the water surface, not on the riverbed. `_floor_point()` currently projects to ground (`src/core/echo.gd:378-386`). Hit membership must become attack-mode aware too: the fixed 2.2 m vertical tolerance (`src/core/echo.gd:443-457`) is too coarse to let a land attack reach downward into deep water unchanged, and too loose for a surface-lane attack if the player has dived below it. For v1, treat surface attacks as a thin lane around `water_y` (roughly +/-0.65 m against the swimmer torso) and invalidate ordinary ground attacks once local depth exceeds the swim threshold; a deliberately submerged player should therefore evade surface-only telegraphs.
6. Validate encounter spawn points against water depth. The existing pump Far Shore arena is away from canals and should remain unchanged (`src/systems/field_ambush.gd:5-13`), but player kiting across canals must no longer cause enemies to sink or run underwater.

Civilian NPCs remain static/nonblocking. Preserve their deterministic positions (`src/world/village_npcs.gd:5`) unless content design deliberately moves them; they are far enough from canal corridors that no pathing change is needed. Use `terrain_height()` for any future NPC placement rather than fixed y=0.

### 3.11 Co-op replication

Extend pose packets with a compact water/locomotion field, for example `wm` (`0 dry`, `1 wading`, `2 swimming`, maybe `3 exiting`). Position/yaw packets are currently built at `src/systems/coop_game.gd:492-501`; adding one small integer is cheaper than inferring state remotely. If `wm` is absent or malformed, infer once from the canonical water sampler and treat the pose as an older/malformed packet rather than rejecting an otherwise valid swimmer.

Raise or volume-aware-clamp the y minimum in `_read_pos()` (`src/systems/coop_game.gd:130-133`) after validating against `terrain_height()`/water depth. A hardcoded -1.0 minimum is incompatible with the proposed bed; for the v1 canals a sane outer bound is about -3.2, with tighter per-volume validation above the bed. Continue rejecting impossible poses using elapsed-speed validation (`src/systems/coop_game.gd:284-297`).

Remote avatars need a swim posture/gait branch. They currently interpolate position/yaw and animate walk speed only (`src/systems/coop_avatar.gd:49-61`). A simple horizontal lean/arm stroke is sufficient; do not attempt synchronized procedural swimming deformation.

Guests reconciling to host positions (`src/systems/coop_game.gd:540-558`) must also restore the replicated water state, zero vertical velocity, and reconcile local stamina/oxygen with the new medium (for example refill oxygen if the authoritative pose is dry, but never leave a newly submerged swimmer with stale zero oxygen). This prevents a swimmer from popping above or sinking below the replicated pose. Enemy replicas already receive kind and position (`src/systems/coop_game.gd:503-514`); with a shared sampler their guests can infer whether they are surface-swimming, so no separate enemy fluid simulation or replicate-only physics exception is needed.

### 3.12 Flooded routes, drifting supplies, and boats

Use the same water-volume API for environmental gameplay rather than one-off scripts:

- **Flooded routes:** data-driven shallow rectangles/polygons over existing flat ground are enough for monsoon sheet water (0.1-0.5 m). They trigger wading resistance, splash audio, stamina drain, and route cost without terrain carving. The pump stormwater race (`src/world/floodworks.gd:269-292`) is a good shallow-volume candidate because its floor is already flat and crossable. For deeper retained basins such as the storm garden (`src/world/floodworks.gd:28-42`), carve or validate a basin before enabling swimming; otherwise treat it as shallow decorative water.
- **Market runoff:** keep the existing shader restoration cue (`src/world/market_runoff.gd:59-72`), but optionally pair it with a shallow volume once restoration makes the channel physically wet. Do not count the opaque visual sheets as swimmable water.
- **Drifting supplies:** implement lightweight `FloatingProp` nodes, not rigid-body fluid physics. Each prop samples current/buoyancy/water depth once per physics tick, drifts along the canal, bobs analytically, collides or stops at bridge/bank blockers, and becomes interactable when close. This is deterministic and cheap enough for GL/browser.
- **Boats:** first make moored skiffs solid and correctly waterlined. Player-controlled boats are not required for the core swimming feature. If added later, treat a boat as a simple kinematic moving platform constrained to the canal axis, with boarding/disembarking implemented through the same exit/mantle validation. Do not use full rigid-body boat simulation.

### 3.13 File-level implementation map

| File | Implementation responsibility |
| --- | --- |
| `src/systems/waterways.gd` (new) | canonical canal/flood specs, cross-section heights, water samples, currents, exits, overhead/dive-gate metadata |
| `src/core/world.gd` | segment the flat ground, emit carved bank/bed visual+collision strips, add crossing/boardwalk/skiff colliders, pass waterway data onward |
| `src/systems/weather.gd` | move canal surfaces to canonical `water_y`, keep puddles out of volumes, reuse the existing low-cost shader |
| `src/core/player.gd` | water state machine, wading drag, swimming/buoyancy/currents/dive input, stamina/oxygen state, exit motion |
| `src/core/main.gd` | HP integration, status payload, interaction prompt priority for water exits, save/load fields, water-aware footsteps/audio |
| `src/core/hud.gd` | contextual stamina/oxygen meters and accessible water-state prompts |
| `src/systems/atmosphere.gd` | splash/swim cue registration and canal/underwater level handling |
| `src/systems/field_route.gd` | preserve dry graph, add water-mode edges/costs, dive-gate edge classification, water-surface/exit trail presentation |
| `src/systems/field_atlas.gd` | draw dry crossings, exits, water-only legs, and hazard/current annotations without changing paper-map style |
| `src/core/echo.gd` | per-kind water capability, deep-water avoidance/bridge steering, surface telegraphs, swim vertical locking |
| `src/systems/coop_game.gd` / `src/systems/coop_avatar.gd` | replicate water state and valid sub-surface y positions; display a simple remote swim gait |
| `src/core/rpg.gd` | save version acceptance and v1-to-v2 migration hook |
| `src/world/monsoon_verge.gd` / `src/world/monsoon_meadow.gd` | terrain-height-aware planting and revised bank margins |
| `src/world/floodworks.gd` / `src/world/market_runoff.gd` | shallow environmental volume definitions where appropriate; visuals remain separate from gameplay water |
| `tests/` | update existing flat-world assumptions and add the new water regression suites listed below |

## 4. Save migration and compatibility plan

Move to `SAVE_VERSION=2` while explicitly accepting v1 input. The strict equality at `src/core/rpg.gd:192` must become a versioned migration chain, for example:

```text
if version == 1: extra = migrate_water_v1(extra); version = 2
if version != SAVE_VERSION: reject
```

New v2 `extra` fields:

```json
{
  "position": [x, y, z],
  "yaw": 0.0,
  "pitch": 0.0,
  "water_state": "dry|wading|swimming",
  "water_volume": "west_canal|east_canal|flood_id|",
  "stamina": 100.0,
  "oxygen": 100.0
}
```

Restore rules:

1. Validate x/z against canonical playable bounds and volume definitions. Do not keep the legacy hardcoded +/-185 clamp as silent gameplay behavior: it already discards legitimate positions near the +/-201 perimeter (`src/core/main.gd:987-989`), and swimming along a full-length canal makes that mismatch much more visible. A terrain/volume-aware clamp or safe projection should be used instead.
2. If `water_state` is `swimming` or `wading`, verify that the saved x/z still has compatible depth and a valid bottom/exit. Restore the saved y when it remains physically plausible, but clamp/rebase it against the current water surface and bed so future tuning cannot load a player inside terrain or far above the water.
3. If dry, raycast/sample terrain and place the capsule safely on the surface. The current unconditional y=1.1 restore (`src/core/main.gd:987-989`) is only a flat-world shortcut.
4. Clamp oxygen to at least about 25 on load so an autosave captured at the instant of drowning does not create an unavoidable death loop.
5. Do not save `EXITING` as a stable state; serialize the underlying `WADING`/`SWIMMING` state or defer the 12-second autosave (`src/core/main.gd:2329-2331`) until the exit completes.
6. Preserve the existing atomic save write behavior (`src/core/rpg.gd:156-169`).

For v1 saves there is no water state because players could stand anywhere in the painted canal. Recommended migration:

- if the v1 x/z is outside a water volume, use the existing dry restore path with terrain-corrected y;
- if inside shallow water, spawn `WADING` with full stamina/oxygen;
- if inside deep water, prefer the nearest validated bank/deck exit rather than spawning a confused legacy player in the channel center;
- if a design decision is made to preserve exact position instead, spawn `SWIMMING` with full stamina/oxygen and require a nearby exit. Whichever rule is chosen must be covered by migration tests.

Co-op room progress uses a separate save path (`src/core/main.gd:920-921`) and should not be forced through the solo RPG migration unless it starts storing swimming state too.

## 5. Test impact and required new coverage

### Existing tests that will fail or need semantic updates

| Test | Current assumption | Required update |
| --- | --- | --- |
| `tests/routes.gd` | downward ray hit must be within +/-0.025 m of y=0 everywhere (`tests/routes.gd:16-19`) and every road lane center/clearance point is flat (`tests/routes.gd:50-56`) | distinguish dry grade, bridge/deck height, bank slopes, and water. Assert no continuous ground lid exists inside canal water. |
| `tests/routes.gd` | exactly two deliberate cross-bank road connections (`tests/routes.gd:45-58`) | keep the count if content is unchanged, but verify real deck colliders and perpendicular approaches. |
| `tests/field_guide.gd` | straight crossing through water is not walkable (`tests/field_guide.gd:46`) | keep for `walkable()` dry mode; add separate assertions for `swimmable()`/multi-modal route behavior. |
| `tests/field_guide.gd` | east decks are physically open and the real player can walk end-to-end (`tests/field_guide.gd:86-97`) | update start/end y and surface expectations if decks are raised or re-collided; preserve the physical walking proof. |
| `tests/floodworks.gd` | capsule probes are centered at fixed y=1 and walking starts at y≈0.03 (`tests/floodworks.gd:18-57`) | no major change outside canal corridors, but reuse this harness for water entry/exit tests. |
| `tests/floodworks.gd` | straight pursuit lanes and clear sight lines in the pump arena (`tests/floodworks.gd:80-89`) | should continue passing; add separate canal-kiting enemy tests rather than weakening this arena proof. |
| `tests/village_npcs.gd` | fixed NPC positions and raycast floor (`tests/village_npcs.gd:31-39`) | should continue passing; use terrain-height validation if any decorative content moves closer to banks. |
| `tests/monsoon_verge.gd` | sedge distance is measured from flat `[x,width]` waterline and plank overlap uses fixed x strips (`tests/monsoon_verge.gd:27-39`) | measure against sampled water edge/bank and assert roots match terrain height rather than y=0.032. |
| `tests/monsoon_meadow.gd` | grass stays out of flat canal x-bands and nonblocking (`tests/monsoon_meadow.gd:142-144`) | update margin semantics to water volume plus bank crest; grass must not float over carved slopes. |
| `tests/relief_pier.gd` | rescue hull has useful collision and remains off roads (`tests/relief_pier.gd:31-40`) | keep as precedent; extend equivalent collision assertions to floating/moored skiffs. |
| `tests/field_atlas.gd` | live map data uses the exact same roads/canals arrays (`tests/field_atlas.gd:41-44`) | update expected data shape if canonical specs replace raw arrays, or explicitly verify the compatibility projection. |
| `tests/building_parcels.gd` | player walks with starts near y=0.04 (`tests/building_parcels.gd:64-67`) | unaffected on flat parcels, but do not let segmented ground boxes create seams in those lanes. |
| `tests/expedition.gd` / placement probes | capsule placement probes use a fixed floor height y=0.10 before interaction placement (`tests/expedition.gd:21-31`) | keep outside canal corridors; use terrain sampling for any probe inside corridors. |
| `tests/field_audio.gd` | every `FIELD_KEYS` entry has a recorded clip and footsteps are only stone/wood/mud (`tests/field_audio.gd:16-28`) | add/validate splash and swim assets plus captions; change canal footstep expectations from the wood approximation to water-aware surfaces. |
| `tests/hud_smoke.gd` | field vitals contain only health/signal expectations and visibility rules (`tests/hud_smoke.gd:25-42`) | keep dry-land clutter rules unchanged, but add contextual stamina/oxygen visibility, text values, and wheel-open suppression cases. |

The native runner enumerates tests explicitly (`tests/run-native.sh:17-19`), so every new water test must be added there.

### New tests to add

1. **`tests/water_volume.gd`** — canonical spec validity, z bounds, monotonic cross-section, depth at edge/center, currents, exits, no overlapping volumes.
2. **`tests/water_terrain.gd`** — raycast/collision height matches `terrain_height()` across a dense x/z sample; no y=0 collider remains inside open canal; land seams outside corridors remain walkable.
3. **`tests/water_player.gd`** — physical walking harness based on `tests/floodworks.gd:41-57`: shallow entry enters `WADING`, deep entry enters `SWIMMING`, speed is reduced, buoyancy stabilizes, current displaces swimmer, stamina/oxygen drain/recover, natural bank and dock/ladder exits succeed, out-of-world recovery does not loop back into deep water, a surface swimmer is blocked by a low deck, and a correctly pitched submerged swimmer can pass its dive-gate window without clipping.
4. **`tests/water_exit.gd`** — every authored exit has a capsule-free landing, reachable water approach, and no rail/deck clipping; repeated entries/exits do not jitter or teleport.
5. **`tests/water_routes.gd`** — dry guidance still uses bridges; swim-aware routing uses legal water legs; low bridges block surface swim connectivity but are correctly classified as dive gates or portage detours; route trail does not stamp riverbed-only paths.
6. **`tests/water_enemies.gd`** — non-water enemies avoid or route around deep water; water-capable echoes remain surface-locked; telegraphs render at water surface; no enemy reset-loop below the canal.
7. **`tests/water_save.gd`** — v1 deep-canal save migrates to the chosen safe outcome; v2 swimming position/state/stamina/oxygen round-trips; malformed water data falls back safely.
8. **`tests/water_environment.gd`** — moored skiffs block swimming, drifting supplies follow current without leaving the corridor, flooded route volumes cause wading but not unintended swimming.
9. **Co-op coverage** — extend the existing co-op avatar/room tests so y<-1 swimmer poses are accepted when valid, water state replicates, and invalid underwater teleport poses are rejected.

## 6. Prioritized implementation order

### Phase 0 — non-negotiable foundation

1. Add canonical waterway specs and sampling API.
2. Generate carved canal visual/collision strips from the same height function.
3. Segment the continuous ground visual/collider outside canal corridors.
4. Move shader water planes to the canonical `water_y`.
5. Add deck/boardwalk/skiff collision, waterline-align the moored skiffs, and author initial exit descriptors.
6. Update canal-edge vegetation placement enough that existing sedge/grass neither floats above carved slopes nor obstructs exits; detailed polish can wait.

This phase cannot ship alone unless phase 1 follows in the same release; otherwise players fall into carved canals without a way to swim or reliably exit.

### Phase 1 — playable water locomotion

1. Implement `DRY/WADING/SWIMMING/EXITING` in `player.gd`.
2. Implement buoyancy, drag, current, pitch-directed swimming, stroke/burst input, and depth hysteresis.
3. Implement natural-bank exits plus validated dock/ladder/deck mantle assist.
4. Add stamina/oxygen, HP integration, contextual HUD meters, splash/swim audio, and reduced-motion-safe presentation.
5. Verify all bridge/deck crossings physically in the native harness.

### Phase 2 — persistence and multiplayer correctness

1. Implement save v2 schema and v1 migration.
2. Serialize/restore water state, y, stamina, and oxygen.
3. Extend co-op packets and avatar swim poses; fix the hardcoded y<-1 rejection.
4. Add save/co-op regression tests before content expansion.

### Phase 3 — navigation and AI

1. Preserve dry `walkable()` behavior; add tagged water edges/costs and optional swim-aware route policy.
2. Update atlas affordances and in-world route trail behavior for water/exit legs.
3. Add echo water capabilities, avoidance/bridge steering, surface telegraphs, and spawn validation.
4. Verify pump arena behavior remains unchanged.

Phases 0-3 are the minimum coherent public release for core swimming. Phases 4-5 can follow without changing the canonical data or locomotion contracts.

### Phase 4 — environmental gameplay

1. Refine moored-skiff bobbing, gunwale exit interactions, and visual wear around the baseline solid hulls.
2. Add shallow flooded-route volumes using the shared sampler.
3. Add drifting supply props using analytic current/buoyancy.
4. Only after those are stable consider player-boardable boats as kinematic canal platforms.

### Phase 5 — vegetation/polish/performance

1. Refine sedge/meadow density, species placement, and bank detail now that basic terrain-height-aware placement is correct.
2. Tune water-edge color, splash particles, lamp reflections, and underwater overlay within the existing analytic shader budget.
3. Profile browser frame time before/after; the target is no screen-space water, no fluid simulation, and only a few additional low-triangle collision meshes.

## 7. Key risks and decisions to lock before implementation

1. **Bridge clearance:** this design treats existing low bridges as dive gates with dry portage alternatives. The underwater vertical window is intentionally tight, so deck undersides, bed depth, and capsule offsets must be implemented exactly and covered by physical tests. If designers want effortless swim-under passages, decks must be raised or the canal deepened further; do not solve it by shrinking the gameplay capsule.
2. **Legacy deep-water saves:** choose bank migration versus exact-position swimming. Bank migration is safer for old players; exact-position preservation is more literal but can strand confused players in deep water.
3. **Swim availability:** this design assumes swimming is an innate player ability from the start. If it is progression-gated, route/AI/failure behavior must be redesigned.
4. **Enemy water identity:** water capability should be explicit per echo kind, not inferred from names in scattered logic.
5. **Terrain scope:** only canal corridors should be carved initially. A full heightfield for paddies/verges would be a much larger rewrite and is not necessary for coherent canals.
