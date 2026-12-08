# Water, terrain collision, and swimming audit

Scope: read-only audit of the current browser RPG water/collision implementation, with a concrete implementation design for physically coherent canals, wading/swimming, exits, stamina/oxygen, routing, AI, saves, boats, drifting supplies, and flooded routes. No source files were changed for this audit.

## 1. Executive summary

The two canals are currently **paint, not water**. `World.CANALS` contains only centerline x and width pairs (`[-46,7]`, `[147,10]`) at `src/core/world.gd:17`. The playable terrain underneath them is one continuous flat box whose top is y=0 (`src/core/world.gd:275-276`), while canal banks, shallows, deep color, glints, and the animated water surface are separate quads a few centimeters above that plane (`src/core/world.gd:284-300`, `src/systems/weather.gd:265-273`). The file header explicitly documents this: land and shallow canals share one traversable plane and crossings are visual navigation rather than collision bottlenecks (`src/core/world.gd:3-4`). Consequently, the player can walk dry-shod straight across either canal today.

The route system already treats canals as obstacles, but only in the 2D guide graph. Grid nodes inside canal bands are omitted (`src/systems/field_route.gd:75-79`, `src/systems/field_route.gd:105-108`), arbitrary straight water crossings are rejected (`src/systems/field_route.gd:118-145`), and surveyed road/bridge lanes are the only legal crossings. This means physics and navigation currently disagree: the guide believes water is blocking, while the CharacterBody can simply walk through it.

There is no water locomotion at all. The player is a vertically oriented capsule with gravity, flat-ground jumping, dash movement, footstep emission only when `is_on_floor()`, and a y<-15 fallback teleport (`src/core/player.gd:42-55`, `src/core/player.gd:223-244`). There is no wading resistance, swimming state, buoyancy, stamina, oxygen, water entry/exit assist, water footstep surface, or underwater presentation.

Enemies are also flat-ground characters. Echoes seek the target in the XZ plane, apply gravity, and call `move_and_slide()` without sampling water (`src/core/echo.gd:178-268`). Their warning decals are projected to whatever ground collider lies below (`src/core/echo.gd:378-386`). Civilian NPCs are static visual actors and deliberately nonblocking (`src/world/village_npcs.gd:1-5`), so they do not path, but their placement tests assume nearby flat floor.

Water implementation therefore cannot be a small visual patch. The minimum coherent feature is an atomic foundation consisting of:

1. a canonical waterway/terrain-height data model;
2. carved visual and physical canal cross-sections, replacing the continuous ground lid inside canal corridors;
3. real bridge/deck/boat collision;
4. a player wading/swimming state machine with buoyancy, currents, stamina, oxygen, and exits;
5. routing/AI/save/co-op updates in the same feature branch.

## 2. Current implementation

### 2.1 Renderer and water presentation constraints

The project uses Godot 4.3 features with the GL Compatibility renderer (`project.godot:9`, `project.godot:19-20`). The existing canal shader is already appropriate for this target: it is `unshaded`, evaluates four analytic sine waves, computes a normal analytically, and fakes fresnel/moon/lamp reflections without screen-space reads, reflection probes, tessellation, or a fluid simulation (`assets/weather/canal-surface.gdshader:1-53`). New water work should remain in that cost class.

`Weather` creates one flat `PlaneMesh` per canal, sized to the nominal water width and 399 m long, at y=0.023 (`src/systems/weather.gd:265-273`), after being invoked for x=-46 width 7 and x=147 width 10 (`src/systems/weather.gd:95-100`). Puddle generation explicitly skips those canal x-bands so the canal surface remains clean (`src/systems/weather.gd:288-289`).

### 2.2 Terrain and canal collision

`World` stores blockers in one `StaticBody3D` (`src/core/world.gd:43`) named `GroundAndBuildings` during construction (`src/core/world.gd:77-78`). The helper `_collider()` only creates axis-aligned `BoxShape3D` children (`src/core/world.gd:225-231`); there is no heightmap or terrain mesh collider.

The ground is:

- one painted 440 x 440 m soil quad at y=-0.006 (`src/core/world.gd:275`);
- one continuous 420 x 1.5 x 420 m box centered at y=-0.75, so its walkable top is exactly y=0 (`src/core/world.gd:276`);
- perimeter wall boxes at x/z +/-201 (`src/core/world.gd:277-279`).

Because the ground box spans the canal corridors, canals have no depression, water volume, current, or depth. The canal treatment in `_ground()` is a stack of painted strips: bank tint at y=0.012, river skin at y=0.018, shallow strips at y=0.019-0.020, a central thread at y=0.0205, lamp glints at y=0.024, and random highlights at y=0.022 (`src/core/world.gd:284-300`). The nearby comment explicitly says this geometry is never a collider (`src/core/world.gd:287-288`).

The generated bridge boards in `_add_road()` are also visual-only: `_box()` merely emits mesh quads (`src/core/world.gd:196-202`). When a road segment crosses a canal centerline, boards and rails are drawn flush with the gameplay plane (`src/core/world.gd:375-394`), but no collider is created for the deck or rails. `_river_approaches()` repeats the same assumption: visual grades rise only 13 cm while collision remains the existing plane (`src/core/world.gd:1418-1420`). The boardwalk strips at x=-41.2, -50.6, 140.6, and 153.8 are painted thin planks/boxes, not navigational colliders (`src/core/world.gd:1445-1454`).

The only real bridge colliders found are the two `EastCrossing` decks instantiated at z=-122 and z=104 (`src/core/main.gd:271-277`). `EastCrossing` draws a timber deck and creates one transparent box collider plus rail blockers (`src/systems/field_route.gd:294-342`); the deck collider is the transparent solid at `src/systems/field_route.gd:313`, and rail colliders at `src/systems/field_route.gd:318`. Even here the collider top is only approximately flush with the old flat plane.

### 2.3 Existing boats, runoff, and decorative floodwater

Three tethered skiffs are drawn in the west canal at z=-7, 4, and 11 (`src/core/world.gd:666-667`). `_boat()` is entirely visual geometry: hull quads, benches, motor, beams, and ribbons are generated at `src/core/world.gd:673-706`, with no collision body. Once water becomes traversable, players would swim through these hulls unless collision or explicit floating-object behavior is added.

There is one useful collision precedent: the hauled-out rescue long-tail at the relief pier deliberately creates a `BoatHull` `StaticBody3D` with three short box sections rather than one large invisible courtyard box (`src/world/district_detail.gd:326-334`). Its test verifies both road clearance and player blocking (`tests/relief_pier.gd:31-40`).

Other water-looking surfaces are intentionally non-simulated:

- the landing storm garden says its water is above the underlying game ground and retained by the parapet (`src/world/floodworks.gd:28-42`);
- market runoff is explicitly “not a water simulator” (`src/world/market_runoff.gd:1-4`), with restoration only animating a shader `flow` parameter (`src/world/market_runoff.gd:59-72`).

These are good future consumers of a shared shallow-water volume API, but they are not water gameplay today.

### 2.4 Player movement

The player is a `CharacterBody3D` on collision layer/mask 1 with `floor_snap_length=0.3` (`src/core/player.gd:42-45`). Its capsule is height 1.7, radius 0.28, centered at y=0.88 (`src/core/player.gd:46-52`), so the capsule bottom is approximately 0.03 above the body origin. The camera is at y=1.61 (`src/core/player.gd:53-55`).

Jumping simply sets `velocity.y=5.3` when active and on the floor (`src/core/player.gd:82-85`). Normal movement is horizontal acceleration toward `flat * speed`, dash multiplies speed by 2.4, gravity is fixed at 17.2 m/s², and movement resolves through one `move_and_slide()` (`src/core/player.gd:223-235`). Footsteps accumulate only while `is_on_floor()` and emit every 3.8 m (`src/core/player.gd:237-241`). The only out-of-world recovery is a teleport from y<-15 to y=2 (`src/core/player.gd:242-244`). No water state exists anywhere in this controller.

Input already has rebindable `jump`, `dodge`, and `interact` actions (`src/systems/controls.gd:21-23`), so swimming can be implemented without adding a new input surface: movement plus camera pitch can control dive direction, `jump` can be a surface stroke/climb assist, `dodge` can be a stamina-costly kick, and `interact` can confirm dock/ladder exits.

### 2.5 Routing, atlas, audio, and footsteps

`FieldRoute` is a sparse 2D graph, not a navmesh. It places coarse grid nodes outside canal bands and denser nodes near the market (`src/systems/field_route.gd:73-82`), then adds sampled road edges (`src/systems/field_route.gd:83-91`). `_canal_at()` is a simple x-band test (`src/systems/field_route.gd:105-108`). `walkable()` rejects canal crossings unless sampled points are within a surveyed road corridor, then performs horizontal physics raycasts at heights 0.34 and 0.93 (`src/systems/field_route.gd:118-145`). Pathfinding is uniform-cost Dijkstra-like expansion over those edges (`src/systems/field_route.gd:153-205`).

The route trail assumes dry, fairly flat ground: each stamp is positioned by a downward raycast and abandoned if the hit normal has `normal.y<0.8` (`src/systems/field_route.gd:269-292`). In water there will either be no hit at a useful height or a hit on the riverbed far below the surface.

The atlas draws canals as vertical decorative bands directly from the `[x,width]` pairs (`src/systems/field_atlas.gd:119-126`). It has no depth, current, exit, bridge-clearance, or hazard display. Building footprints come from a box-collider survey that only accepts `BoxShape3D` colliders with minimum x/z >=3.2, maximum x/z <=48, and y size >=2.25 (`src/systems/atlas_survey.gd:5-18`); new terrain colliders must not accidentally satisfy this filter and pollute the building survey.

Audio already has a canal bed zone within canal half-width +3.7 m (`src/core/main.gd:2257-2263`). However `_step_surface()` reports canal-adjacent ground as “wood” within half-width +2 m (`src/core/main.gd:2265-2270`), a legacy boardwalk approximation rather than a water/splash surface. Player steps are connected to that surface selector at `src/core/main.gd:150`.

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

The field `extra` currently stores x/y/z, yaw, hp, equipment, cells, route card, holster state, and time (`src/core/main.gd:1001-1003`). But Continue discards saved y entirely and always respawns at y=1.1 with clamped x/z (`src/core/main.gd:984-988`). This is safe only because the terrain is flat. Autosaves occur every 12 seconds (`src/core/main.gd:2326-2328`), including potentially mid-water unless the new state is serialized deliberately.

Co-op is a second compatibility constraint. Pose packets carry position and yaw (`src/systems/coop_game.gd:492-501`), but `_read_pos()` currently rejects y<-1.0 (`src/systems/coop_game.gd:130-133`). A swimmer in a 1.4 m-deep channel will often have a body origin below that limit, so deep-water poses would be dropped. Remote avatars only interpolate position/yaw and infer a walk gait from horizontal speed (`src/systems/coop_avatar.gd:49-61`); they have no swimming pose/state. Guests also snap directly to host-provided positions during reconciliation (`src/systems/coop_game.gd:540-558`).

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
    "mid_bed_y": -0.75,
    "bed_center_y": -1.62,
    "bank_width": 2.4,
    "current": Vector2(0.0, 0.55),
    "surface_swim_blocked_at": [/* bridge z ranges */],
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
| mid-channel shelf, `abs(dx)=half_width*0.55` | bed y=-0.75 |
| centerline | bed y=-1.62 |
| water surface | y=-0.22 |

This makes the nominal width match the visible waterline: bed and surface meet at the shoreline. It gives a zero-depth edge, about 0.53 m of water at the mid-channel shelf, a center depth of 1.40 m, and bed slopes around 19-25 degrees in the narrower west canal (less in the wider east canal). The low bank crest also aligns closely with the existing boardwalk top height of 0.118 (`src/core/world.gd:1445-1454`). Numbers can be tuned, but they should live once in the spec rather than in separate visual/collision constants.

### 3.2 Terrain geometry and collision construction

Replace the single ground lid inside canal corridors. Because both canals are straight north-south strips, simple axis-aligned segmentation is sufficient:

1. Define corridor x-ranges as `center +/- (half_width+bank_width+small_margin)`.
2. Emit the existing flat soil visual/collision as separate land boxes outside those corridors, keeping the y=0 top outside the banks.
3. Generate each canal strip as a low-triangle extruded cross-section mesh covering the full playable z range to the perimeter walls (use z=-200..200 rather than reproducing the legacy 399 m paint length exactly).
4. Use the same generated triangles for static collision, or a small set of convex wedge strips if profiling shows concave-static queries are costly. Segment collision along z into roughly 10-20 m chunks instead of one 400 m long set of razor-thin triangles; this is friendlier to broadphase, raycasts, and floating-point precision. Do not collide the entire painted village mesh.
5. Keep the perimeter walls unchanged (`src/core/world.gd:277-279`).

The painted continuous soil quad at `src/core/world.gd:275` also has to be cut or segmented; otherwise it will remain as a visible horizontal lid across the carved canal. Remove the old y=0.012-0.024 “water” paint layers (`src/core/world.gd:284-300`) and replace them with bed/bank materials plus the existing shader surface repositioned to `water_y` in `Weather._water()` (`src/systems/weather.gd:265-273`).

The construction ordering in `build_steps()` is explicitly load-bearing (`src/core/world.gd:69-73`). Insert water terrain generation immediately after `_ground` and before route/bridge generation so later crossings and placement can query final heights.

### 3.3 Bridge, boardwalk, boat, and bank collision

Add real colliders to every gameplay crossing:

- Generated road crossings from `_add_road()` (`src/core/world.gd:375-394`) need thin oriented deck boxes matching their visual plank runs. The existing `_collider()` helper is axis-aligned (`src/core/world.gd:225-231`), so either extend it to accept yaw or create rotated `StaticBody3D` collision shapes in the same style as floodworks `_block()` (`src/world/floodworks.gd:116-123`).
- Align `EastCrossing`’s transparent deck collider with the visible deck top rather than leaving the current slight offset (`src/systems/field_route.gd:308-318`).
- Add collision to the boardwalk planks at the four canal-bank x positions (`src/core/world.gd:1445-1454`).
- Add narrow hull colliders to the three west-canal skiffs (`src/core/world.gd:666-706`), following the relief-pier precedent of several short sections rather than one large box (`src/world/district_detail.gd:326-334`). Because those skiffs are currently authored around y=0.16 while the proposed water surface is y=-0.22, lower or gently bob the visual hulls and keep colliders registered to the actual waterline; do not leave them hovering above the canal.

Keep terrain, decks, boardwalks, banks, and boat hull blockers on collision layer 1: the player collides with mask 1 (`src/core/player.gd:42-45`) and echoes also use mask 1 even though their own bodies are layer 2 (`src/core/echo.gd:78-81`).

Decision for the first implementation: the existing low decks are **portage barriers**, not swim-under passages. They are only centimeters above the old gameplay plane (`src/core/world.gd:375`, `src/systems/field_route.gd:308-313`), far too low for a vertical-capsule swimmer. A swimmer reaching one must use a nearby bank/deck exit, cross dry, and re-enter. Route data should therefore split surface-swim edges at bridge z-ranges. Do not pretend there is underwater clearance while the collision capsule remains upright. Raising selected bridges later is possible, but it is a separate content/level-design change.

### 3.4 Water sampling API

The sampler should expose at minimum:

```gdscript
func sample_water(pos: Vector3) -> Dictionary
# {
#   volume_id, water_y, bed_y, depth, current:Vector2,
#   bank_distance, in_volume, surface_blocked, exit_candidate
# }

func terrain_height(x: float, z: float) -> float
func water_depth(x: float, z: float) -> float
func nearest_exit(pos: Vector3, radius: float) -> Dictionary
func surface_swim_clear(a: Vector2, b: Vector2) -> bool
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

In `WADING`:

- keep gravity and `move_and_slide()`;
- scale speed by `lerp(1.0, 0.58, clamp((depth-0.12)/0.85, 0, 1))`;
- disallow normal jumps above knee depth (about 0.35 m) and disable dash above waist depth (about 0.75 m);
- emit splash steps from the same `took_step` cadence, with shorter distance in deep wading.

In `SWIMMING`:

- horizontal target speed should be about `min(3.1, speed*0.36)`, before stroke/current modifiers, with acceleration/drag around 24-30 rather than the dry acceleration of 57 (`src/core/player.gd:227-231`);
- forward movement uses camera pitch, so looking down while moving forward dives and looking up ascends; lateral movement stays mostly horizontal;
- `jump` is a surface/upward stroke, not a ground jump;
- `dodge` becomes a short stamina-costly kick rather than the dry 2.4x dash (`src/core/player.gd:227-231`);
- footstep events stop; swim stroke cues use distance or time instead.

### 3.6 Buoyancy, drag, currents, and diving

Use a simple displaced-volume approximation, not rigid-body fluid physics. With capsule height 1.7 and bottom approximately `position.y+0.03` (`src/core/player.gd:46-55`):

```text
submerged = clamp((water_y - bottom_y) / 1.7, 0, 1)
neutral_submerged = 0.74
vertical_accel = 26.0 * (submerged - neutral_submerged)
               - 8.5 * velocity.y
               + stroke_vertical
```

This yields a stable, near-critically damped surface pose with roughly three quarters of the capsule submerged and the camera a few decimeters above the water. Clamp vertical velocity to about +/-2.2 m/s. Add a very small sinusoidal bob only when reduced motion is off; the existing controller already disables camera bob for reduced motion (`src/core/player.gd:247-266`).

Apply canal current as an XZ acceleration or target-velocity term:

- full current effect while swimming;
- 25-35% effect while wading;
- no effect when standing on a dry deck/bank.

Initial current can be modest, `Vector2(0,0.55)` m/s along +z, tuned per canal. The shader already has a broad down-current sine component (`assets/weather/canal-surface.gdshader:14-20`); align content direction and visual ripple direction rather than adding a costly simulation.

Oxygen is meaningful because camera-pitch swimming allows voluntary diving. Do not attempt horizontal capsule rotation or underwater squeezing in v1; bridge portage remains the rule.

### 3.7 Exit affordances: banks, docks, ladders, decks, boats

Exits must be layered:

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

At stamina 0, do not instantly drown the player. Instead remove burst input, reduce swim speed to about 65%, and lower neutral buoyancy slightly so mistakes become dangerous but recoverable. HP remains owned by `main.gd`; the player can expose `drowning_damage_rate` or emit a signal that `main.gd` applies beside the existing HP regeneration step (`src/core/main.gd:2293-2300`). Stamina/oxygen drain must use the same gameplay tick. Do not implement it solely in `_physics_process()`: the gear wheel currently disables player physics while open (`src/core/main.gd:756-776`), which would otherwise become an exploit that pauses drowning while time, HP regeneration, and autosave continue (`src/core/main.gd:2274-2301`).

Combat/tool rule for v1: a swimmer whose camera/head is above the surface may fire the normal pulse/tool at the normal energy cost; an underwater player cannot fire, refit, or use fixed world interactions until surfacing. Water exits and floating supply interactions are the explicit exceptions. This avoids making every canal crossing a completely defenseless combat deadlock while keeping implementation and prompts simple. The existing rebindable pulse/interact actions remain the input surface (`src/systems/controls.gd:23-25`).

HUD currently merges status and redraws only health/signal resource bars (`src/core/hud.gd:443-481`). Add compact contextual stamina/oxygen bars that appear when in water or below full, using the same throttled `_status()` path rather than a new per-frame UI loop. Include accessible text values, not color-only feedback.

Audio needs new splash/swim cues or carefully reused existing assets. `_step_surface()` should return a real water/splash surface based on player state rather than the current canal-as-wood approximation (`src/core/main.gd:2265-2270`). The canal ambient bed can remain zone-based (`src/core/main.gd:2257-2263`). Underwater presentation should be a cheap fog/color overlay or HUD vignette; do not use screen-space refraction because of the GL Compatibility constraint (`project.godot:19-20`).

### 3.9 Routing, atlas, and route trail

Keep the existing dry `walkable()` semantics for regression and AI. Add an explicit multi-modal API rather than silently turning every canal crossing into a valid walking edge:

```gdscript
enum TraverseMode { DRY, WADE, SWIM }
func walkable(a,b) -> bool          # unchanged dry rule
func swimmable(a,b) -> bool         # continuous water + no surface blocker
func path(from,to,policy) -> Array  # DRY_ONLY default, SWIM_ALLOWED optional
```

Changes needed:

- Include canal-band nodes in a separate water graph or tagged edge set. They are currently omitted at graph construction (`src/systems/field_route.gd:75-79`).
- Cost water edges at least 2.2-2.8x their geometric length so bridges remain preferred when reasonably close. The current path cost is pure distance (`src/systems/field_route.gd:195`).
- Split or reject swim edges across low bridge/portage z-ranges.
- Connect water to land only at natural shallow bank slopes or validated exits.
- Default player guidance remains dry-safe. If the player is already swimming or explicitly chooses a water route, the guide may use swim legs and label them as such. Because the current `path()` result is only `Array[Vector2]`, return a parallel leg-mode array or structured `{point,mode}` entries for presentation; do not infer mode later from whichever point happens to be in the channel.

The atlas should continue drawing canals, but add bridge/exit/hazard affordances instead of implying uniform traversal (`src/systems/field_atlas.gd:119-126`). At minimum, distinguish dry crossings, dock/ladder exits, and water-only legs. The route trail cannot use downward ground stamps in deep water (`src/systems/field_route.gd:284-287`); use a few floating water-surface chevrons for swim legs, or suppress in-water stamps and show a clear exit/landing marker.

Ensure new terrain colliders do not become bogus “building footprints.” The atlas survey only scans box colliders of building-like dimensions (`src/systems/atlas_survey.gd:5-18`), so long strip terrain is naturally excluded, but any smaller bank/retaining-wall boxes should stay below the height threshold or outside the size window.

### 3.10 Enemy and NPC behavior

Do not introduce a navmesh. Extend direct steering with water awareness:

1. Give each echo kind a data-driven water capability. At minimum, Flood ribbon (kind 5; names/kinds are listed at `src/core/echo.gd:13-25`) should be water-capable. Reel skater may be shallow-water capable if desired. Ordinary land echoes should avoid deep water.
2. Before SEEK movement, sample depth one body-length ahead. Land enemies may enter shallow water with a speed penalty but must not walk off the deep slope unless water-capable.
3. If the target is across a canal, non-swimmers steer to the nearest surveyed bridge crossing already present in the road/bridge data rather than moving straight through deep water. Because canals are vertical and few, a simple bank/crossing waypoint rule is enough; no full navigation mesh is needed.
4. Water-capable echoes use buoyancy/vertical locking at the surface and reduced speed. They should not apply ordinary ground gravity while swimming (`src/core/echo.gd:265-268`).
5. Do not let land enemies start ground attacks when either attacker or target is in deep water unless the attack is explicitly water-valid. Water-capable attacks should place telegraphs at the water surface, not on the riverbed. `_floor_point()` currently projects to ground (`src/core/echo.gd:378-386`).
6. Validate encounter spawn points against water depth. The existing pump Far Shore arena is away from canals and should remain unchanged (`src/systems/field_ambush.gd:5-13`), but player kiting across canals must no longer cause enemies to sink or run underwater.

Civilian NPCs remain static/nonblocking. Preserve their deterministic positions (`src/world/village_npcs.gd:5`) unless content design deliberately moves them; they are far enough from canal corridors that no pathing change is needed. Use `terrain_height()` for any future NPC placement rather than fixed y=0.

### 3.11 Co-op replication

Extend pose packets with a compact water/locomotion field, for example `wm` (`0 dry`, `1 wading`, `2 swimming`, maybe `3 exiting`). Position/yaw packets are currently built at `src/systems/coop_game.gd:492-501`; adding one small integer is cheaper than inferring state remotely.

Raise or volume-aware-clamp the y minimum in `_read_pos()` (`src/systems/coop_game.gd:130-133`) after validating against `terrain_height()`/water depth. A hardcoded -1.0 minimum is incompatible with the proposed bed. Continue rejecting impossible poses using elapsed-speed validation (`src/systems/coop_game.gd:284-297`).

Remote avatars need a swim posture/gait branch. They currently interpolate position/yaw and animate walk speed only (`src/systems/coop_avatar.gd:49-61`). A simple horizontal lean/arm stroke is sufficient; do not attempt synchronized procedural swimming deformation.

Guests reconciling to host positions (`src/systems/coop_game.gd:540-558`) must also restore water state, stamina/oxygen locally, and zero vertical velocity so a swimmer does not pop above or sink below the replicated pose.

### 3.12 Flooded routes, drifting supplies, and boats

Use the same water-volume API for environmental gameplay rather than one-off scripts:

- **Flooded routes:** data-driven shallow rectangles/polygons over existing flat ground are enough for monsoon sheet water (0.1-0.5 m). They trigger wading resistance, splash audio, stamina drain, and route cost without terrain carving. For deeper retained basins such as the storm garden (`src/world/floodworks.gd:28-42`), carve or validate a basin before enabling swimming; otherwise treat it as shallow decorative water.
- **Market runoff:** keep the existing shader restoration cue (`src/world/market_runoff.gd:59-72`), but optionally pair it with a shallow volume once restoration makes the channel physically wet. Do not count the opaque visual sheets as swimmable water.
- **Drifting supplies:** implement lightweight `FloatingProp` nodes, not rigid-body fluid physics. Each prop samples current/buoyancy/water depth once per physics tick, drifts along the canal, bobs analytically, collides or stops at bridge/bank blockers, and becomes interactable when close. This is deterministic and cheap enough for GL/browser.
- **Boats:** first make moored skiffs solid and correctly waterlined. Player-controlled boats are not required for the core swimming feature. If added later, treat a boat as a simple kinematic moving platform constrained to the canal axis, with boarding/disembarking implemented through the same exit/mantle validation. Do not use full rigid-body boat simulation.

### 3.13 File-level implementation map

| File | Implementation responsibility |
| --- | --- |
| `src/systems/waterways.gd` (new) | canonical canal/flood specs, cross-section heights, water samples, currents, exits, portage blockers |
| `src/core/world.gd` | segment the flat ground, emit carved bank/bed visual+collision strips, add crossing/boardwalk/skiff colliders, pass waterway data onward |
| `src/systems/weather.gd` | move canal surfaces to canonical `water_y`, keep puddles out of volumes, reuse the existing low-cost shader |
| `src/core/player.gd` | water state machine, wading drag, swimming/buoyancy/currents/dive input, stamina/oxygen state, exit motion |
| `src/core/main.gd` | HP integration, status payload, interaction prompt priority for water exits, save/load fields, water-aware footsteps/audio |
| `src/core/hud.gd` | contextual stamina/oxygen meters and accessible water-state prompts |
| `src/systems/atmosphere.gd` | splash/swim cue registration and canal/underwater level handling |
| `src/systems/field_route.gd` | preserve dry graph, add water-mode edges/costs, portage splitting, water-surface/exit trail presentation |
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

1. Validate x/z against canonical playable bounds and volume definitions. Do not keep the legacy hardcoded +/-185 clamp as silent gameplay behavior: it already discards legitimate positions near the +/-201 perimeter (`src/core/main.gd:984-988`), and swimming along a full-length canal makes that mismatch much more visible. A terrain/volume-aware clamp or safe projection should be used instead.
2. If `water_state` is `swimming` or `wading`, verify that the saved x/z still has compatible depth and a valid bottom/exit. Restore the saved y when it remains physically plausible, but clamp/rebase it against the current water surface and bed so future tuning cannot load a player inside terrain or far above the water.
3. If dry, raycast/sample terrain and place the capsule safely on the surface. The current unconditional y=1.1 restore (`src/core/main.gd:984-988`) is only a flat-world shortcut.
4. Clamp oxygen to at least about 25 on load so an autosave captured at the instant of drowning does not create an unavoidable death loop.
5. Do not save `EXITING` as a stable state; serialize the underlying `WADING`/`SWIMMING` state or defer the 12-second autosave (`src/core/main.gd:2326-2328`) until the exit completes.
6. Preserve the existing atomic save write behavior (`src/core/rpg.gd:156-169`).

For v1 saves there is no water state because players could stand anywhere in the painted canal. Recommended migration:

- if the v1 x/z is outside a water volume, use the existing dry restore path with terrain-corrected y;
- if inside shallow water, spawn `WADING` with full stamina/oxygen;
- if inside deep water, prefer the nearest validated bank/deck exit rather than spawning a confused legacy player in the channel center;
- if a design decision is made to preserve exact position instead, spawn `SWIMMING` with full stamina/oxygen and require a nearby exit. Whichever rule is chosen must be covered by migration tests.

Co-op room progress uses a separate save path (`src/core/main.gd:918`) and should not be forced through the solo RPG migration unless it starts storing swimming state too.

## 5. Test impact and required new coverage

### Existing tests that will fail or need semantic updates

| Test | Current assumption | Required update |
| --- | --- | --- |
| `tests/routes.gd` | downward ray hit must be within +/-0.025 m of y=0 everywhere (`tests/routes.gd:16-19`) and every road lane center/clearance point is flat (`tests/routes.gd:50-56`) | distinguish dry grade, bridge/deck height, bank slopes, and water. Assert no continuous ground lid exists inside canal water. |
| `tests/routes.gd` | exactly two deliberate cross-bank road connections (`tests/routes.gd:45-58`) | keep the count if content is unchanged, but verify real deck colliders and perpendicular approaches. |
| `tests/field_guide.gd` | straight crossing through water is not walkable (`tests/field_guide.gd:42`) | keep for `walkable()` dry mode; add separate assertions for `swimmable()`/multi-modal route behavior. |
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

The native runner enumerates tests explicitly (`tests/run-native.sh:17-19`), so every new water test must be added there.

### New tests to add

1. **`tests/water_volume.gd`** — canonical spec validity, z bounds, monotonic cross-section, depth at edge/center, currents, exits, no overlapping volumes.
2. **`tests/water_terrain.gd`** — raycast/collision height matches `terrain_height()` across a dense x/z sample; no y=0 collider remains inside open canal; land seams outside corridors remain walkable.
3. **`tests/water_player.gd`** — physical walking harness based on `tests/floodworks.gd:41-57`: shallow entry enters `WADING`, deep entry enters `SWIMMING`, speed is reduced, buoyancy stabilizes, current displaces swimmer, stamina/oxygen drain/recover, natural bank and dock/ladder exits succeed.
4. **`tests/water_exit.gd`** — every authored exit has a capsule-free landing, reachable water approach, and no rail/deck clipping; repeated entries/exits do not jitter or teleport.
5. **`tests/water_routes.gd`** — dry guidance still uses bridges; swim-aware routing uses legal water legs; low bridge portage blocks surface swim connectivity; route trail does not stamp riverbed-only paths.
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
5. Add deck/boardwalk/skiff collision and initial exit descriptors.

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

### Phase 4 — environmental gameplay

1. Make moored skiffs correctly waterlined and solid.
2. Add shallow flooded-route volumes using the shared sampler.
3. Add drifting supply props using analytic current/buoyancy.
4. Only after those are stable consider player-boardable boats as kinematic canal platforms.

### Phase 5 — vegetation/polish/performance

1. Make sedge and canal-edge vegetation sample `terrain_height()` and update meadow/verge placement rules.
2. Tune bank detail, water-edge color, splash particles, lamp reflections, and underwater overlay within the existing analytic shader budget.
3. Profile browser frame time before/after; the target is no screen-space water, no fluid simulation, and only a few additional low-triangle collision meshes.

## 7. Key risks and decisions to lock before implementation

1. **Bridge clearance:** this design treats existing low bridges as portage barriers. If design instead requires swimming under them, decks must be raised or the player collision representation must change substantially; that is a larger feature.
2. **Legacy deep-water saves:** choose bank migration versus exact-position swimming. Bank migration is safer for old players; exact-position preservation is more literal but can strand confused players in deep water.
3. **Swim availability:** this design assumes swimming is an innate player ability from the start. If it is progression-gated, route/AI/failure behavior must be redesigned.
4. **Enemy water identity:** water capability should be explicit per echo kind, not inferred from names in scattered logic.
5. **Terrain scope:** only canal corridors should be carved initially. A full heightfield for paddies/verges would be a much larger rewrite and is not necessary for coherent canals.
