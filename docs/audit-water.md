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
