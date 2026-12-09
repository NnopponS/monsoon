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
- Encounter-yard geometry is seed-independent, packed into two vertex-colored material batches, and intended to be nonblocking decoration over the existing terrain/building collision model (`docs/AREAS.md:32-36`).
- The documented stage probe requires empty capsule space at every center, station and encounter-spawn sample, plus traversable terrain beneath each sample (`docs/AREAS.md:106-116`).
- All pairwise site anchors must remain more than 18 m apart (`docs/AREAS.md:117-119`).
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
