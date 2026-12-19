extends SceneTree
## Check the new geometry in the real temple actor, not just the GLB viewer.
var checks := 0
var failures := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, note: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL: ", note)

func run() -> void:
	var g = load("res://main.tscn").instantiate()
	root.add_child(g)
	current_scene = g
	await physics_frame
	var preta: Node3D = g.ghost_extras.get("preta")
	check(preta != null and not preta.visible, "actor is initially hidden")
	if preta:
		var tris := 0
		var draws := 0
		var lo := INF
		var hi := -INF
		var faces := 0
		var textured := 0
		var arms := 0
		for part in preta.find_children("*", "MeshInstance3D", true, false):
			var mesh := part.mesh as ArrayMesh
			if not mesh: continue
			if part.name.ends_with("hollow sockets"): faces += 1
			if "continuous arm" in part.name: arms += 1
			var b: AABB = part.get_aabb()
			for corner in 8:
				var pt := preta.to_local(part.to_global(b.get_endpoint(corner)))
				lo = minf(lo, pt.y)
				hi = maxf(hi, pt.y)
			for surface in mesh.get_surface_count():
				var mat := part.get_active_material(surface) as StandardMaterial3D
				if mat and mat.albedo_texture: textured += 1
				draws += 1
				tris += mesh.surface_get_array_index_len(surface) / 3
		check(faces == 1 and arms == 2, "the sculpted face and both continuous arms are actually imported")
		check(textured >= 2, "materials retained their imported textures")
		check(lo >= -.03 and lo < .03 and hi >= 2.63 and hi <= 2.73, "floor anchor and silhouette height unchanged")
		check(tris >= 4500 and tris <= 11500 and draws <= 28, "pose retains its Web scene budget")
		g.inv.stage = "investigate"
		g.p.global_position = preta.global_position + Vector3(0, 0, 8)
		g.p.yaw = PI
		g.ghost_extras_tick(0.0)
		check(not preta.visible, "temple discovery still gates the appearance")
		g.set_meta("zdone_z_temple",true)
		g.ghost_extras_tick(0.0)
		check(preta.visible, "temple event reveals the model")
		g.ghost_extras_tick(0.0)
		check(preta.visible, "looking away does not dismiss it")
		g.p.yaw = 0.0
		g.ghost_extras_tick(0.0)
		check(not preta.visible and g.has_meta("preta_seen"), "facing the ghost dismisses it")
		g.ghost_extras_tick(0.0)
		check(not preta.visible, "temple event cannot respawn the one-time apparition")
	g.queue_free()
	await process_frame
	print("G02 temple asset: ", checks-failures, "/", checks)
	quit(int(failures > 0))
