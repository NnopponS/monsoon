# Twenty field sites along the floodplain

The twenty sites below are encounter yards on one continuous first-person map. They are not twenty separate worlds or mandatory numbered levels. Look for the smaller site symbols on the field map, walk to the marker in the yard and interact to begin. The six original story locations remain in place. Each of the four surrounding districts has a five-site circuit of increasing encounter strength, ending with a Dead Channel encounter. You can approach circuits in any order.

**How to read a yard**: The setup against the back of each yard tells you which village activity was interrupted. A wheel, shuttle, weight, or gauge is an actual piece of authored geometry, with small lit notches separating the three stations. A single ring replaces the three stations in defense and purge encounters. You still need to clear the site's echoes for every kind of objective.

| District | Yard and set piece | While playing |
|---|---|---|
| Market | Rice Storehouse: ribbed chiller, block stack, discharge pipe | Use the coil, wheel and chute, in order. |
| Market | Silk Weavers' Court: three hanging warps with individual strands and fringe | Recover three colored shuttles, in any order. |
| Market | Dragon Kiln: clay firing dome, glowing firebox and jar racks | Hold the fire yard for 12 cumulative seconds. |
| Market | Rice Weigh House: suspended pans, center pivot, grain sacks | Set tare, place a counterweight, then stamp the docket. |
| Market | Shadow Theatre: an illuminated screen, three jointed puppet silhouettes, benches | Disperse the cast, including the Dead Channel. |
| School | Rain Gauge Garden: three funnel gauges and graduated ruler staffs | Read three rain records, in any order. |
| School | Tin Roof Observatory: tripod, angled telescope barrel and brass lens | Set azimuth, turn the lens, then open the eyepiece. |
| School | Orchid Shade House: shade roofs, suspended pots, leaves and blossoms | Hold the mist beds for 14 cumulative seconds. |
| School | Letterpress Room: platen press, flywheel, rack of printing blocks | Salvage three printing blocks. |
| School | Mask Workshop: five individually colored, crowned theatre masks | Clear the cast and its Dead Channel. |
| Pump | Three-Gate Sluice: individual slat gates, wheels and spillways | Open the intake, equalize, then open the outflow. |
| Pump | Fish Trap Yard: tapered bamboo creels, hand-laid hoops and longitudinal ribs | Recover three trap tags. |
| Pump | Terrace Seed Bank: stilt granaries, wrapped hoops and conical roofs | Keep the grain yard secure for 15 cumulative seconds. |
| Pump | River Paddle Mill: twelve paddles, drive belt, wood axle and hopper | Release the axle, engage the belt, then open the hopper. |
| Pump | Long-tail Dry Dock: two cradled hulls, raised bows and long-tail shafts | Disperse the dock encounter, including the Dead Channel. |
| Tower | Kite Signal Field: four split-panel kites, tied tails and ground tethers | Recover three wind pennants. |
| Tower | Battery Exchange: six cells with terminals, jumpers and busbar | Isolate, insert the cell, then reconnect. |
| Tower | Rain Gong Pavilion: suspended brass gong with raised boss, side drums and mallet | Defend the courtyard for 16 cumulative seconds. |
| Tower | Wire Spool Depot: cable layers, flanged reels and loose grounded ends | Recover three distinct leads. |
| Tower | Storm Listening Array: triangulated dishes, receiver feeds and tripod arms | Clear the chorus and the last Dead Channel. |

## Implementation and QA

- The manifest and authoring code are in `areas.gd`. Every site has a persistent ID, English and Thai names and goals, absolute yard center, specific encounter composition, local station positions, and station names in both languages.
- State changes go through `advance(id, state, event, value)`; it returns a new state. Wrong sequence activations, repeated stations, wrong IDs, unknown events, and nonfinite event values do not grant credit. Kills increment one at a time. Defense seconds advance only when gameplay calls `hold` from within 7 m of its center. Switching to another site or leaving the circle pauses rather than resets the hold.
- District geometry is seed-independent. The same station can be found at the same physical fixture when resuming a run. Two vertex-colored material batches contain the twenty yards (33,363 triangles in total). Decoration is nonblocking; the map's existing terrain, buildings and perimeter still provide physics collisions.
- Native Godot 4.7.2 headless: `godot --headless --path . --script tests/field_sites.gd` passed **123/123** production-controller checks: all twenty markers, start interactions, authored spawn counts, physical use points or timers, completion, and save/load. It accelerates combat through each enemy's normal damage API, rather than pretending to be a person playing at normal speed.
- Separate geometry and rules run below: **643/643** checks, including all 123 center, station, and encounter-spawn probes against the map's physics space, separation of all 190 site pairs, deterministic geometry, order/duplication guards and timer boundaries. This checks sampled positions, not every walkable route or mobile FPS.
- The yards share four encounter grammars and four enemy archetypes. Named tasks use the shared interaction action; they are not twenty bespoke minigames. No hour-long pacing, real-device performance or blind human playthrough is inferred from these tests.

<details><summary>Reproduce the geometry and rules probe</summary>

From the repository root, extract the following GDScript and run it against the project:

```sh
sed -n '/^```gdscript$/,/^```$/p' docs/AREAS.md | sed '1d;$d' > /tmp/lastnight-audit.gd
godot --headless --path . --script /tmp/lastnight-audit.gd
```

```gdscript
extends SceneTree
const Site=preload("res://src/core/areas.gd")
const World=preload("res://src/core/world.gd")
var checks:=0
var failures:=0
func _initialize():
	call_deferred("check")
func expect(v:bool, s:String)->void:
	checks+=1
	if not v:
		printerr("FAILED ",s)
		failures+=1
func check():
	var w:=World.new()
	root.add_child(w); w.build_world()
	var a:=Site.new()
	root.add_child(a); a.build_sites(415); a.build_sites(17)
	expect(a.get_child_count()==2,"exactly two material batches without duplicates")
	var mesh_hashes:Array[int]=[]
	var tri_count:=0
	var verts:=0
	for m:MeshInstance3D in a.get_children():
		var arrays:=m.mesh.surface_get_arrays(0)
		mesh_hashes.append(hash(arrays[Mesh.ARRAY_VERTEX]))
		tri_count+=arrays[Mesh.ARRAY_INDEX].size()/3
		verts+=arrays[Mesh.ARRAY_VERTEX].size()
	var b:=Site.new()
	root.add_child(b); b.build_sites(17)
	var batch:=0
	for m:MeshInstance3D in b.get_children():
		expect(hash(m.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX])==mesh_hashes[batch],"deterministic batch "+str(batch)); batch+=1
	await physics_frame
	await physics_frame
	var sp:=w.get_world_3d().direct_space_state
	var capsule:=CapsuleShape3D.new(); capsule.radius=.43; capsule.height=1.7
	var param:=PhysicsShapeQueryParameters3D.new(); param.shape=capsule; param.collision_mask=1
	var anchors:Array[Vector3]=[]
	var tested:=0
	for s in Site.SITES:
		anchors.append(s.position)
		var p:=Site.fresh_progress(s.id)
		expect(not p.done,s.id+" not automatically done")
		expect(p==Site.advance(s.id,p,"defeat",5),s.id+" reject fabricated multi-kill")
		for i in s.foes.size(): p=Site.advance(s.id,p,"defeat",1)
		expect(p.done==(s.kind=="purge"),s.id+" gate after combat")
		if s.kind=="defend":
			p=Site.advance(s.id,p,"hold",s.hold-0.1); expect(not p.done,s.id+" timer threshold")
			p=Site.advance(s.id,p,"hold",0.1)
		elif s.kind in ["sequence","collect"]:
			var wrong:=Site.advance(s.id,p,"interact",2)
			expect(int(wrong.bits)==(0 if s.kind=="sequence" else 4),s.id+" sequence vs collection")
			for j in range(3):
				var prev:=p.duplicate();p=Site.advance(s.id,p,"interact",j)
				expect(int(p.bits)==(1<<(j+1))-1,s.id+" bit "+str(j))
				expect(int(prev.bits)!=(1<<(j+1))-1,s.id+" immutability")
				expect(p==Site.advance(s.id,p,"interact",j),s.id+" duplicate "+str(j))
		expect(p.done,s.id+" terminal")
		var points:Array=[s.position]
		for j in s.stations.size(): points.append(Site.station_position(s.id,j))
		for j in s.foes.size():
			var angle:float=TAU*j/s.foes.size()+.35
			points.append(Vector3(s.position)+Vector3(cos(angle)*5,0,sin(angle)*5))
		for pt:Vector3 in points:
			param.transform=Transform3D(Basis(),pt+Vector3.UP*.94)
			expect(sp.intersect_shape(param,1).is_empty(),s.id+" actor blocked at "+str(pt))
			var ray:=PhysicsRayQueryParameters3D.create(pt+Vector3.UP*.55,pt+Vector3.DOWN*.3,1)
			expect(not sp.intersect_ray(ray).is_empty(),s.id+" not on traversable terrain "+str(pt))
			tested+=1
	for i in anchors.size():
		for j in range(i+1,anchors.size()):
			expect(anchors[i].distance_to(anchors[j])>18.0,"overlapping sites")
	print("Stage audit: ",checks," checks; ",failures," failures; ",tested," player/console/spawn probes; ",tri_count," tris; ",verts," indexed vertices; material batches=2")
	quit(1 if failures else 0)
```

</details>
