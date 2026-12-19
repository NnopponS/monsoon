extends SceneTree
## Validate the imported G01 in the real Chapter 1 listening shot.
var failed := 0
var checks := 0
func _initialize() -> void:
	call_deferred("run")
func check(ok: bool, note: String) -> void:
	checks += 1
	if not ok:
		failed += 1
		printerr("FAIL: ", note)
func run() -> void:
	var g = load("res://main.tscn").instantiate()
	root.add_child(g)
	current_scene = g
	await physics_frame
	g.inv.stage = "listen"
	g.sheet("tune")
	await process_frame
	await process_frame
	var spirit: Node3D = g.actors.ghost
	check(spirit.is_visible_in_tree(), "spirit is visible in the actual Chapter 1 listening scene")
	var draws := 0
	var triangles := 0
	for mesh_node in spirit.find_children("*", "MeshInstance3D", true, false):
		var mesh := (mesh_node as MeshInstance3D).mesh as ArrayMesh
		if mesh == null: continue
		for surface in mesh.get_surface_count():
			draws += 1
			triangles += mesh.surface_get_array_index_len(surface) / 3
	check(draws <= 14 and triangles <= 10000, "hero asset stays within its Web mesh budget")
	var source := "res://assets/models/enemies/ghosts/g01_phrai_nam.glb"
	if FileAccess.file_exists(source):
		var raw := FileAccess.open(source, FileAccess.READ)
		check(raw != null and raw.get_length() <= 1000000, "source package below 1 MB")
	var face := spirit.find_child("G01_Face", true, false) as MeshInstance3D
	var dress := spirit.find_child("G01_Wrap", true, false) as MeshInstance3D
	var hair := spirit.find_child("G01_WetLocks", true, false) as MeshInstance3D
	check(face != null and dress != null and hair != null, "detailed face, fabric and hair imported")
	var pivot := spirit.find_child("G01_HeadPivot", true, false) as Node3D
	check(pivot != null and face != null and hair != null and pivot.is_ancestor_of(face) and pivot.is_ancestor_of(hair),
		"face and hair follow the same head pivot")
	var anim: AnimationPlayer = null
	for cand in spirit.find_children("*", "AnimationPlayer", true, false):
		if cand.has_animation("Undertow"):
			anim = cand
			break
	check(anim != null and anim.has_animation("Undertow"), "ambient movement imported with model")
	if face and dress and hair:
		var mat := dress.get_active_material(0) as StandardMaterial3D
		check(mat != null and mat.albedo_texture != null, "weave and flood stains survive the Godot import")
		var low := INF
		var high := -INF
		for part in [face, dress, hair]:
			var b: AABB = part.get_aabb()
			var axis := spirit.to_local(part.to_global(b.position)).y
			var end := spirit.to_local(part.to_global(b.end)).y
			low = minf(low, minf(axis, end))
			high = maxf(high, maxf(axis, end))
		check(low >= -.06 and high >= 1.65 and high <= 1.95, "original world scale and ground anchor retained")
		var cam: Camera3D = g.view_cam
		check(cam.is_position_in_frustum(face.to_global(face.get_aabb().get_center())), "face stays inside authored camera")
	if anim and hair:
		check(anim.current_animation == "Undertow" and anim.get_animation("Undertow").loop_mode == Animation.LOOP_LINEAR, "real dock plays the ambient loop automatically")
		anim.seek(0.0, true)
		var start := hair.rotation
		anim.seek(2.0, true)
		check(not hair.rotation.is_equal_approx(start), "hair moves in the imported clip")
		if pivot:
			anim.seek(0.0, true)
			var head_down := pivot.basis.get_rotation_quaternion()
			anim.seek(2.7, true)
			var head_up := pivot.basis.get_rotation_quaternion()
			var lift := head_down.angle_to(head_up)
			check(lift >= .11 and lift <= .36, "head lifts subtly without a jump cut")
			anim.seek(anim.current_animation_length - .001, true)
			check(head_down.angle_to(pivot.basis.get_rotation_quaternion()) < .012, "ambient head motion loops without snapping")
	g.queue_free()
	await process_frame
	print("G01 dock asset: ", checks-failed, "/", checks)
	quit(int(failed > 0))
