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

The encounter-specific audio set contains only `signal_cast`, `signal_hit`, and `threat_scrape` (`src/systems/atmosphere.gd:8`; documented in `docs/ENCOUNTER_AUDIO.md:5-10`). Boss cue keys are registered in the general `FIELD_KEYS` list (`src/systems/atmosphere.gd:13`) and are connected only for the finale boss (`src/core/main.gd:1765-1767`). Sentinels get directional cues in main packs (`src/core/main.gd:1763-1764` in the current tree); `_begin_area` also contains Sentinel cue wiring, but it is currently dormant because no authored side site uses kind 4 (`src/core/main.gd:1931-1933`, compositions at `src/core/areas.gd:6-26`). Regular moth/skater/shell/ribbon attacks have no unique audio telegraph.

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
- Extend `boss_attack_telegraphed` beyond the current ring/rush cues (`src/core/echo.gd:429`) with `boss_mark` and `boss_fan`; add caption entries and short local audio in the same pipeline documented by `docs/ENCOUNTER_AUDIO.md:13-23`.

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

**Work:** add a non-color-only temporal indicator to warnings, boss mark/fan cues, and regular species cues. Validate through the pipeline and constraints documented in `docs/ENCOUNTER_AUDIO.md:19-23` and `tests/encounter_audio.gd:41-64`.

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
