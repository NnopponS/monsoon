extends SceneTree

const WORLD := preload("res://src/core/world.gd")
const DISTRICTS := ["landing", "market", "school", "pump", "radio", "finale"]
var errors := 0
var checks := 0

func _initialize() -> void:
	run.call_deferred()

func check(condition: bool, reason: String) -> void:
	checks += 1
	if not condition:
		errors += 1
		printerr("FAIL: ", reason)

# Ask the actual GPU-facing resource for each tuft's submitted geometry. Counts
# and spacing from a placement table alone can pass on an invisible meadow.
func inspect_batches(world: Node3D, meadow: Node3D, roots: Array) -> Dictionary:
	var batches := meadow.find_children("*", "MultiMeshInstance3D", true, false)
	check(not batches.is_empty() and batches.size() <= 32, "grass uses a bounded number of independently culled instance batches")
	var expected := {}
	for row: Dictionary in roots:
		var at: Vector2 = row.at
		var cell := Vector2i((at * 100.).round())
		expected[cell] = int(expected.get(cell, 0)) + 1
	var submitted := 0
	var triangles := 0
	var tip_to_road := INF
	var maximum_height := 0.
	var blocks_wayboard := false
	var unmatched := 0
	# Godot Dummy discards instance buffers; this test also runs graphically
	# under Compatibility to check the transforms the player actually sees.
	var rendered := DisplayServer.get_name() != "headless"
	var eye := Vector3(90.8, 1.6, -94.)
	var sign_pos := Vector3(93.4, 1.43, -97.19)
	for batch: MultiMeshInstance3D in batches:
		var mm := batch.multimesh
		check(mm != null and mm.mesh != null, "batch has an actual leaf mesh")
		if mm == null or mm.mesh == null:
			continue
		var mesh := mm.mesh
		check(batch.visible and batch.visibility_range_end > 0. and batch.visibility_range_end <= 80., "a visible local draw has a finite culling distance")
		check(batch.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "grass adds no shadow draw")
		check(mesh.get_surface_count() == 1, "one surface per meadow batch")
		var mat := batch.material_override if batch.material_override != null else mesh.surface_get_material(0)
		check(mat is BaseMaterial3D and mat.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED, "leaf mesh is opaque, not an alpha-blended card")
		var faces := mesh.get_faces()
		check(faces.size() >= 9 and mesh.get_aabb().size.y > .10, "folded blades have geometry and height")
		var verts := {}
		for v: Vector3 in faces:
			verts[v] = true
		var per_batch := mm.instance_count if mm.visible_instance_count < 0 else mm.visible_instance_count
		submitted += per_batch
		triangles += per_batch * (faces.size() / 3)
		if not rendered:
			continue
		for i in per_batch:
			var xform: Transform3D = batch.global_transform * mm.get_instance_transform(i)
			var foot := Vector2(xform.origin.x, xform.origin.z)
			var cell := Vector2i((foot * 100.).round())
			if int(expected.get(cell, 0)) > 0:
				expected[cell] -= 1
			else:
				unmatched += 1
			var box: AABB = xform * mesh.get_aabb()
			maximum_height = maxf(maximum_height, box.size.y)
			# Conservative radial broad phase; visit every blade vertex that
			# can improve the current true distance to any edge of a road.
			var reach := foot.distance_to(Vector2(box.get_center().x, box.get_center().z)) + Vector2(box.size.x, box.size.z).length() * .5
			for road: Array in world.roads:
				var half_width := float(road[2]) * .5
				var on_road := Geometry2D.get_closest_point_to_segment(foot, road[0], road[1])
				if foot.distance_to(on_road) - half_width - reach >= tip_to_road:
					continue
				for v: Vector3 in verts.keys():
					var p: Vector3 = xform * v
					var xz := Vector2(p.x, p.z)
					var closest := Geometry2D.get_closest_point_to_segment(xz, road[0], road[1])
					tip_to_road = minf(tip_to_road, xz.distance_to(closest) - half_width)
			if box.intersects_segment(eye, sign_pos):
				for j in range(0, faces.size(), 3):
					if Geometry3D.segment_intersects_triangle(eye, sign_pos, xform * faces[j], xform * faces[j+1], xform * faces[j+2]) != null:
						blocks_wayboard = true
	check(submitted == roots.size(), "one submitted draw instance per recorded tuft")
	check(triangles > 0 and triangles <= 120000, "total submitted triangle budget, including all copies")
	if rendered:
		check(unmatched == 0, "each GPU transform places the tuft at its recorded world position")
		check(tip_to_road > .10 and is_finite(tip_to_road), "actual leaf geometry stays outside the road")
		check(not blocks_wayboard, "no leaf blocks the walker's view of the school wayboard")
		check(maximum_height > .22, "visible silhouette instead of flat ground paint")
	else:
		print("GPU instance transforms: not tested with Dummy; run this script without --headless to verify.")
	return {"batches": batches.size(), "triangles": triangles, "blade edge clearance": tip_to_road if rendered else null, "tallest tuft": maximum_height if rendered else null}

func run() -> void:
	var world := WORLD.new()
	root.add_child(world)
	world.build_world()
	var meadow := world.get_node_or_null("MonsoonMeadow")
	check(meadow != null, "the real village world grows meadow grass across open plains")
	if meadow == null:
		world.free()
		quit(1)
		return
	var groups := {}
	var road_margin := INF
	var water_margin := INF
	for row: Dictionary in meadow.instances:
		var point: Vector2 = row.at
		var key: String = row.district
		if not groups.has(key):
			groups[key] = []
		groups[key].append(point)
		for road: Array in world.roads:
			var nearest := Geometry2D.get_closest_point_to_segment(point, road[0], road[1])
			road_margin = minf(road_margin, point.distance_to(nearest) - float(road[2]) * .5)
		for canal: Array in world.CANALS:
			water_margin = minf(water_margin, absf(point.x - float(canal[0])) - float(canal[1]) * .5)
	var school_open := 0
	for point: Vector2 in groups.get("school", []):
		# Beyond the annex yard at the right of the player's marked view.
		if point.x > 105.0 and point.y > -130.0 and point.y < -82.0:
			school_open += 1
	check(school_open >= 12, "grass reaches the open ground beyond the school entrance")
	var counts := {}
	for key: String in DISTRICTS:
		var points: Array = groups.get(key, [])
		var nearby := 0
		var center: Vector2 = WORLD.ZONES[DISTRICTS.find(key)]
		for point: Vector2 in points:
			if point.distance_to(center) <= 78.:
				nearby += 1
		counts[key] = nearby
		check(nearby >= 16, "%s has an actual stand of grass within the named district" % key)
		if not points.is_empty():
			var bounds := Rect2(points[0], Vector2.ZERO)
			for point: Vector2 in points:
				bounds = bounds.expand(point)
			check(bounds.size.length() > 5., "%s has grass over several meters instead of a single tuft" % key)
	check(road_margin >= .70, "grass roots stay off the road and clear of its playable edges")
	check(water_margin > 0.20, "no meadow grass growing in the open canal")
	check(meadow.find_children("*", "CollisionObject3D", true, false).is_empty(), "grass patches cannot obstruct walking")
	var initial: Array = meadow.instances.duplicate(true)
	var render_details := inspect_batches(world, meadow, initial)
	world.free()
	var fresh := WORLD.new()
	root.add_child(fresh)
	fresh.build_world()
	var rebuilt := fresh.get_node_or_null("MonsoonMeadow")
	check(rebuilt != null and initial == rebuilt.instances, "revisiting the village preserves the planted layout")
	print("MEADOW: ", checks, " checks; ", errors, " failures; instances=", initial.size(), "; nearby districts=", counts, "; school far ground=", school_open, "; road clearance=", road_margin, "; water clearance=", water_margin, "; draw geometry=", render_details)
	fresh.free()
	quit(1 if errors else 0)
