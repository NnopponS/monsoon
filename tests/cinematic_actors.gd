extends SceneTree
## Minimal rig fixtures for the additive cinematic actor layer. No main scene,
## save file, network room or project data is mutated by this test.
const CA := preload("res://src/story/cinematic_actors.gd")
const AV := preload("res://src/systems/coop_avatar.gd")
const VILLAGE := preload("res://src/world/village_npcs.gd")

var checks := 0
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL: " + label)

func vec_close(a: Vector3, b: Vector3, tolerance: float = 0.0001) -> bool:
	return a.distance_to(b) <= tolerance

func transform_close(a: Transform3D, b: Transform3D, tolerance: float = 0.0001) -> bool:
	return vec_close(a.origin, b.origin, tolerance) and vec_close(a.basis.x, b.basis.x, tolerance) and vec_close(a.basis.y, b.basis.y, tolerance) and vec_close(a.basis.z, b.basis.z, tolerance)

func skeleton_pose(skeleton: Skeleton3D) -> Array:
	var rows: Array = []
	if not is_instance_valid(skeleton): return rows
	for i in range(skeleton.get_bone_count()):
		rows.append([skeleton.get_bone_pose_position(i), skeleton.get_bone_pose_rotation(i), skeleton.get_bone_pose_scale(i)])
	return rows

func pose_close(a: Array, b: Array, tolerance: float = 0.0001) -> bool:
	if a.size() != b.size(): return false
	for i in range(a.size()):
		if not vec_close(a[i][0], b[i][0], tolerance): return false
		var qa: Quaternion = a[i][1]
		var qb: Quaternion = b[i][1]
		if absf(qa.dot(qb)) < 1.0 - tolerance: return false
		if not vec_close(a[i][2], b[i][2], tolerance): return false
	return true

func find_skeleton(node: Node) -> Skeleton3D:
	if node is Skeleton3D: return node
	var direct: Variant = node.get("body")
	if direct is Skeleton3D: return direct
	var queue: Array = [node]
	while not queue.is_empty():
		var current: Node = queue.pop_front()
		for child: Node in current.get_children():
			if child is Skeleton3D: return child
			if child is Node3D: queue.append(child)
	return null

func base_scene() -> Dictionary:
	return {
		"schema_version": 1,
		"scene_id": "actors_contract_scene",
		"duration": 4.0,
		"actor_presence": [
			{"actor": "ton", "kind": "party", "source": "spawn", "required": true, "at": [-1.5, 0.0, 0.0], "yaw": 0.0},
			{"actor": "khim", "kind": "party", "source": "spawn", "required": true, "at": [0.0, 0.0, 0.0], "yaw": 0.0},
			{"actor": "aom", "kind": "party", "source": "spawn", "required": true, "at": [1.5, 0.0, 0.0], "yaw": 0.0},
			{"actor": "ek", "kind": "party", "source": "spawn", "required": true, "at": [3.0, 0.0, 0.0], "yaw": 0.0},
			{"actor": "yaem", "kind": "npc", "source": "placeholder", "at": [-2.5, 0.0, -1.2], "yaw": 0.4},
			{"actor": "mali", "kind": "merchant", "source": "spawn", "at": [2.5, 0.0, -2.0], "yaw": -0.5},
			{"actor": "ghost", "kind": "echo", "source": "spawn", "at": [0.0, 0.0, 2.5], "yaw": PI}
		],
		"shots": [
			{"id": "arrival_wide", "start": 0.0, "end": 1.8},
			{"id": "tape_close", "start": 1.8, "end": 4.0}
		],
		"lines": [
			{"actor": "khim", "start": 0.2, "end": 1.4, "text": "The tape is still turning."},
			{"actor": "yaem", "start": 2.0, "end": 3.0, "text": "Listen before you answer it."}
		],
		"tracks": [
			{"actor": "khim", "animation": "locomote", "start": 0.0, "end": 1.8, "from": [0.0, 0.0, 0.0], "to": [0.0, 0.0, 1.6], "speed": 2.4},
			{"actor": "khim", "animation": "talk", "start": 1.8, "end": 4.0},
			{"actor": "ton", "animation": "idle_breathe", "start": 0.0, "end": 4.0},
			{"actor": "aom", "animation": "gesture", "start": 0.2, "end": 2.2},
			{"actor": "ek", "animation": "repair_tie", "start": 0.2, "end": 2.4},
			{"actor": "yaem", "animation": "listen", "start": 0.1, "end": 2.5},
			{"actor": "ghost", "animation": "ghost_emerge_submerge", "start": 0.0, "end": 2.0},
			{"actor": "ghost", "animation": "scare_burst", "start": 2.2, "end": 3.4}
		]
	}

func run() -> void:
	var write_free_sources := [
		"res://src/story/cinematic_actors.gd",
		"res://src/systems/player_avatar_rig.gd",
		"res://src/systems/coop_avatar.gd",
		"res://src/systems/classes.gd",
		"res://src/world/village_npcs.gd",
		"res://src/world/merchant.gd",
		"res://src/core/echo.gd"
	]
	var has_write_path := false
	for source_path: String in write_free_sources:
		var source_text := FileAccess.get_file_as_string(source_path)
		for forbidden in ["FileAccess", "DirAccess", "ResourceSaver", "OS.execute", "user://"]:
			if source_text.contains(forbidden): has_write_path = true
	check(not has_write_path, "actor module and its rig dependencies contain no runtime file-write path")
	check(CA.visual_role_for_character("ton") == "listener", "Ton canonical visual is listener rig, not a loadout")
	check(CA.visual_role_for_character("khim") == "keeper", "Khim canonical visual is keeper rig")
	check(CA.visual_role_for_character("aom") == "runner", "Aom canonical visual is runner rig")
	check(CA.visual_role_for_character("ek") == "warden", "Ek canonical visual is warden rig")
	var keys := CA.animation_keys()
	check(keys.size() == 15 and keys.has("scare_burst") and keys.has("ghost_release_dissolve"), "all semantic animation keys are exposed")
	var all_clips_scene := {
		"scene_id": "all_clip_keys",
		"duration": 10.0,
		"actor_presence": [{"actor": "khim"}],
		"tracks": []
	}
	for i in range(keys.size()):
		all_clips_scene.tracks.append({"actor": "khim", "animation": keys[i], "start": float(i) * 0.5, "end": float(i) * 0.5 + 0.4})
	check(CA.validate_scene(all_clips_scene).is_empty(), "schema accepts every semantic clip key")
	var stage := Node3D.new()
	stage.name = "CinematicActorsFixture"
	root.add_child(stage)
	var clip_cast: Node3D = CA.new()
	stage.add_child(clip_cast)
	check(clip_cast.begin(all_clips_scene, {"reduced_motion": false}), "all semantic clips begin in one runtime fixture")
	for i in range(keys.size()):
		check(clip_cast.evaluate("all_clip_keys", float(i) * 0.5 + 0.2), "semantic clip evaluates at runtime: " + keys[i])
	clip_cast.finish()
	check(clip_cast.actor_ids().is_empty(), "all-clips fixture cleans up its owned actor")
	clip_cast.queue_free()
	var scene := base_scene()
	check(CA.validate_scene(scene).is_empty(), "fixture scene validates")
	check(CA.forward_for_yaw(0.0).distance_to(Vector3.FORWARD) < 0.0001, "yaw zero uses Godot forward -Z")
	check(CA.forward_for_yaw(PI).distance_to(Vector3.BACK) < 0.0001, "yaw PI uses Godot back +Z")
	var face_yaw := CA.yaw_to_face(Vector3.ZERO, Vector3(2.0, 0.0, 0.0))
	check(CA.forward_for_yaw(face_yaw).dot(Vector3.RIGHT) > 0.999, "yaw_to_face faces +X without a sign flip")
	var backwards_scene := {
		"schema_version": 1,
		"scene_id": "backwards_orientation_fixture",
		"duration": 1.0,
		"actor_presence": [
			{"actor": "khim", "kind": "party", "source": "spawn", "required": true, "at": [0.0, 0.0, 0.0], "yaw": 0.0, "face": [0.0, 0.0, 2.0]},
			{"actor": "ton", "kind": "party", "source": "spawn", "required": true, "at": [0.0, 0.0, 2.0], "yaw": PI}
		],
		"tracks": []
	}
	var backwards_errors := CA.validate_scene(backwards_scene)
	var has_backwards_error := false
	for error: String in backwards_errors:
		if error.contains("backwards"): has_backwards_error = true
	check(has_backwards_error, "validation catches an actor facing away from its target")
	var invisible_scene := {
		"schema_version": 1,
		"scene_id": "invisible_actor_fixture",
		"duration": 1.0,
		"actor_presence": [{"actor": "khim", "kind": "party", "source": "spawn", "required": true, "at": [0.0, 0.0, 8.0], "yaw": 0.0}],
		"shots": [{"id": "coverage", "start": 0.0, "end": 1.0, "camera": [0.0, 1.5, 5.0], "focus": [0.0, 1.0, 0.0], "fov": 50.0}],
		"tracks": []
	}
	var invisible_errors := CA.validate_scene(invisible_scene)
	var has_invisible_error := false
	for error: String in invisible_errors:
		if error.contains("invisible"): has_invisible_error = true
	check(has_invisible_error, "validation catches an actor outside every camera-covered shot")
	var backwards_to_camera := invisible_scene.duplicate(true)
	backwards_to_camera.scene_id = "backwards_camera_fixture"
	backwards_to_camera.actor_presence[0].at = [0.0, 0.0, 0.0]
	backwards_to_camera.actor_presence[0].yaw = 0.0
	var camera_errors := CA.validate_scene(backwards_to_camera)
	var has_camera_backwards_error := false
	for error: String in camera_errors:
		if error.contains("backwards to the camera"): has_camera_backwards_error = true
	check(has_camera_backwards_error, "validation catches an actor showing its back in every visible sample")
	var unsafe_camera_scene := invisible_scene.duplicate(true)
	unsafe_camera_scene.scene_id = "unsafe_camera_distance_fixture"
	unsafe_camera_scene.actor_presence[0].at = [0.0, 0.0, 4.2]
	unsafe_camera_scene.shots[0].camera_min_distance = 1.0
	var unsafe_errors := CA.validate_scene(unsafe_camera_scene)
	var has_unsafe_camera_error := false
	for error: String in unsafe_errors:
		if error.contains("camera safe distance"): has_unsafe_camera_error = true
	check(has_unsafe_camera_error, "validation catches an actor inside the camera safe distance")
	var close_dialogue_scene := {
		"schema_version": 1,
		"scene_id": "close_dialogue_fixture",
		"duration": 1.0,
		"actor_presence": [
			{"actor": "khim", "kind": "party", "source": "spawn", "required": true, "at": [0.0, 0.0, 0.0], "yaw": 0.0},
			{"actor": "ton", "kind": "party", "source": "spawn", "required": true, "at": [0.2, 0.0, 0.0], "yaw": 0.0}
		],
		"lines": [{"actor": "khim", "listener": "ton", "start": 0.0, "end": 1.0, "text": "Too close."}],
		"tracks": []
	}
	var close_errors := CA.validate_scene(close_dialogue_scene)
	var has_close_dialogue_error := false
	for error: String in close_errors:
		if error.contains("too close to face each other"): has_close_dialogue_error = true
	check(has_close_dialogue_error, "validation catches overlapping speaker/listener blocking")
	var face_runtime_scene := {
		"schema_version": 1,
		"scene_id": "presence_face_runtime_fixture",
		"duration": 0.5,
		"actor_presence": [{"actor": "khim", "kind": "party", "source": "spawn", "required": true, "at": [0.0, 0.0, 0.0], "face": [0.0, 0.0, 2.0]}],
		"tracks": []
	}
	var face_cast: Node3D = CA.new()
	stage.add_child(face_cast)
	check(face_cast.begin(face_runtime_scene, {"reduced_motion": false}), "presence-level face target begins at runtime")
	var faced_node: Node3D = face_cast.actor_node("khim")
	check(is_instance_valid(faced_node) and CA.actor_forward(faced_node).dot(Vector3.BACK) > 0.999, "presence-level face target controls initial actor yaw")
	face_cast.finish()
	face_cast.queue_free()
	var eased_face_scene := {
		"schema_version": 1,
		"scene_id": "eased_face_track_fixture",
		"duration": 1.0,
		"actor_presence": [{"actor": "ton", "kind": "party", "source": "spawn", "required": true, "at": [0.0, 0.0, 0.0], "yaw": 0.0}],
		"tracks": [{"actor": "ton", "animation": "turn_step", "start": 0.0, "end": 1.0, "amount": 0.0, "face": [0.0, 0.0, 2.0]}]
	}
	var eased_cast: Node3D = CA.new()
	stage.add_child(eased_cast)
	check(eased_cast.begin(eased_face_scene, {"reduced_motion": false}), "explicit face track begins at runtime")
	var eased_node: Node3D = eased_cast.actor_node("ton")
	eased_cast.evaluate("eased_face_track_fixture", 0.05)
	check(is_instance_valid(eased_node) and CA.actor_forward(eased_node).dot(Vector3.FORWARD) > 0.90, "explicit face track eases in instead of snapping")
	eased_cast.evaluate("eased_face_track_fixture", 0.50)
	check(is_instance_valid(eased_node) and CA.actor_forward(eased_node).dot(Vector3.BACK) > 0.999, "explicit face track arrives at its target yaw")
	eased_cast.finish()
	eased_cast.queue_free()
	var cast: Node3D = CA.new()
	stage.add_child(cast)
	check(cast.begin(scene, {"reduced_motion": false}), "actors begin from schema")
	check(cast.running and cast.active_scene_id == "actors_contract_scene", "deterministic scene id is active")
	for id in ["ton", "khim", "aom", "ek"]:
		var node: Node3D = cast.actor_node(id)
		check(is_instance_valid(node), "required party actor appears: " + id)
		if is_instance_valid(node):
			check(node.get_meta("canonical_character", "") == id, id + " keeps canonical character metadata")
			check(String(node.get_meta("visual_role_not_loadout", "")) == CA.visual_role_for_character(id), id + " visual role is explicit non-loadout metadata")
			check(node.body is Skeleton3D and node.body.get_bone_count() == 19, id + " uses the existing 19-bone party rig")
			check(node.body.role == CA.visual_role_for_character(id), id + " visual silhouette matches canonical map")
	check(cast.has_required_party(), "all required party actors are present")
	var yaem: Node3D = cast.actor_node("yaem")
	var mali: Node3D = cast.actor_node("mali")
	var ghost: Node3D = cast.actor_node("ghost")
	check(is_instance_valid(yaem) and find_skeleton(yaem) != null, "NPC placeholder is skeletal")
	check(is_instance_valid(mali) and find_skeleton(mali) != null, "merchant actor uses Mali's existing skeletal rig")
	var counter: CollisionObject3D = mali.get_node_or_null("ShopCounterCollision") as CollisionObject3D
	check(counter != null and counter.collision_layer == 0 and counter.collision_mask == 0, "spawned merchant collision is visual-only during the scene")
	check(is_instance_valid(ghost) and find_skeleton(ghost) != null, "echo ghost/mob instance is skeletal")
	var khim: Node3D = cast.actor_node("khim")
	var ton: Node3D = cast.actor_node("ton")
	var ek: Node3D = cast.actor_node("ek")
	var khim_rig: Skeleton3D = khim.body
	var ton_rig: Skeleton3D = ton.body
	var ek_rig: Skeleton3D = ek.body
	check(cast.evaluate("actors_contract_scene", 0.35), "evaluate accepts matching scene id")
	check(not cast.evaluate("wrong_scene", 0.35), "evaluate rejects mismatched scene id")
	check(String(cast.active_shot.get("id", "")) == "arrival_wide", "shot schema resolves at elapsed time")
	check(cast.active_lines.size() == 1 and String(cast.active_lines[0].get("actor", "")) == "khim", "line schema resolves speaker at elapsed time")
	var khim_walk_a := skeleton_pose(khim_rig)
	var ton_idle_a := skeleton_pose(ton_rig)
	var ek_repair_a := skeleton_pose(ek_rig)
	var walk_root_a: Vector3 = khim.position
	cast.evaluate("actors_contract_scene", 0.80)
	var khim_walk_b := skeleton_pose(khim_rig)
	var ton_idle_b := skeleton_pose(ton_rig)
	var ek_repair_b := skeleton_pose(ek_rig)
	check(not pose_close(khim_walk_a, khim_walk_b), "locomote pose changes over time")
	check(not pose_close(ton_idle_a, ton_idle_b), "idle_breathe pose changes over time")
	check(not pose_close(ek_repair_a, ek_repair_b), "repair_tie pose changes over time")
	check(khim.position.z > walk_root_a.z + 0.25, "locomote track moves the actor root deterministically")
	cast.evaluate("actors_contract_scene", 2.55)
	var khim_talk := skeleton_pose(khim_rig)
	check(not pose_close(khim_walk_b, khim_talk), "talk produces a different clip pose from locomote")
	var yaem_to_khim: Vector3 = khim.position - yaem.position
	yaem_to_khim.y = 0.0
	var khim_to_yaem: Vector3 = yaem.position - khim.position
	khim_to_yaem.y = 0.0
	check(CA.actor_forward(yaem).dot(yaem_to_khim.normalized()) > 0.90, "active speaker faces the inferred listener")
	check(CA.actor_forward(khim).dot(khim_to_yaem.normalized()) > 0.90, "listening actor faces the active speaker")
	cast.evaluate("actors_contract_scene", 1.13)
	var deterministic_root_a: Transform3D = khim.transform
	var deterministic_pose_a := skeleton_pose(khim_rig)
	cast.evaluate("actors_contract_scene", 2.90)
	cast.evaluate("actors_contract_scene", 1.13)
	var deterministic_root_b: Transform3D = khim.transform
	var deterministic_pose_b := skeleton_pose(khim_rig)
	check(transform_close(deterministic_root_a, deterministic_root_b, 0.000001), "same scene_id + elapsed restores identical root transform")
	check(pose_close(deterministic_pose_a, deterministic_pose_b, 0.000001), "same scene_id + elapsed restores identical skeletal pose")
	check(is_instance_valid(cast.actor_node("ghost")), "ghost actor exists before scare check")
	cast.evaluate("actors_contract_scene", 2.70)
	var normal_scare_root: Transform3D = ghost.transform
	cast.reduced_motion = true
	cast.evaluate("actors_contract_scene", 2.70)
	var reduced_scare_root: Transform3D = ghost.transform
	check(not transform_close(normal_scare_root, reduced_scare_root, 0.00001), "scare_burst has a reduced-motion alternative")
	cast.finish(true)
	check(not cast.running, "skip finishes the scene")
	check(khim.is_queued_for_deletion() or not is_instance_valid(khim), "owned spawned party actor is removed after skip")
	check(cast.actor_ids().is_empty(), "cast registry is empty after skip")
	# Borrowed party rig and an existing village NPC are returned byte-for-byte
	# to their parent/local transforms and pre-scene skeletal poses.
	var holder := Node3D.new()
	holder.name = "BorrowedActorHome"
	stage.add_child(holder)
	var borrowed: Node3D = AV.new()
	holder.add_child(borrowed)
	borrowed.position = Vector3(3.0, 0.2, 4.0)
	borrowed.rotation.y = 0.42
	borrowed.build("fixture_aom", Color("#c9dda4"), "fixture", "runner")
	var borrowed_collider := StaticBody3D.new()
	borrowed_collider.name = "BorrowedCollisionProbe"
	borrowed_collider.collision_layer = 2
	borrowed_collider.collision_mask = 2
	borrowed.add_child(borrowed_collider)
	var borrowed_rig: Skeleton3D = borrowed.body
	var borrowed_transform_before: Transform3D = borrowed.transform
	var borrowed_pose_before := skeleton_pose(borrowed_rig)
	var borrowed_process_before := borrowed.is_processing()
	var people: Node3D = VILLAGE.new()
	stage.add_child(people)
	people.build()
	var rit: Node3D = people.actor("rit")
	var rit_transform_before: Transform3D = rit.transform
	var rit_pose_before := skeleton_pose(find_skeleton(rit))
	var people_process_before := people.is_processing()
	var borrow_scene := {
		"schema_version": 1,
		"scene_id": "borrow_restore_scene",
		"duration": 1.2,
		"actor_presence": [
			{"actor": "aom", "kind": "party", "source": "borrow", "required": true, "at": [0.0, 0.0, 0.0], "yaw": 0.0},
			{"actor": "rit", "kind": "npc", "source": "borrow", "required": true, "at": [1.0, 0.0, 0.0], "yaw": 0.0}
		],
		"tracks": [
			{"actor": "aom", "animation": "scare_burst", "start": 0.0, "end": 1.0},
			{"actor": "rit", "animation": "use_handheld", "start": 0.0, "end": 1.0}
		]
	}
	var borrow_cast: Node3D = CA.new()
	stage.add_child(borrow_cast)
	check(borrow_cast.begin(borrow_scene, {"party": {"aom": borrowed}, "npc_manager": people, "reduced_motion": false}), "borrowed actor scene begins")
	borrow_cast.evaluate("borrow_restore_scene", 0.55)
	check(not transform_close(borrowed.transform, borrowed_transform_before, 0.00001), "borrowed party actor is placed/posed during scene")
	check(borrowed_collider.collision_layer == 0 and borrowed_collider.collision_mask == 0, "borrowed descendant collision is disabled during scene")
	borrow_cast.skip()
	check(borrowed_collider.collision_layer == 2 and borrowed_collider.collision_mask == 2, "borrowed descendant collision is restored after skip")
	check(borrowed.get_parent() == holder, "borrowed party actor returns to original parent")
	check(transform_close(borrowed.transform, borrowed_transform_before, 0.00001), "borrowed party actor transform is restored")
	check(pose_close(skeleton_pose(borrowed_rig), borrowed_pose_before, 0.00001), "borrowed party skeletal pose is restored")
	check(borrowed.is_processing() == borrowed_process_before, "borrowed party process state is restored")
	check(rit.get_parent() == people, "existing NPC instance returns to village manager")
	check(transform_close(rit.transform, rit_transform_before, 0.00001), "existing NPC transform is restored")
	check(pose_close(skeleton_pose(find_skeleton(rit)), rit_pose_before, 0.00001), "existing NPC skeletal pose is restored")
	check(people.is_processing() == people_process_before, "village NPC manager process state is restored")
	var cleanup_scene := {
		"schema_version": 1,
		"scene_id": "missing_provider_cleanup",
		"duration": 0.8,
		"actor_presence": [
			{"actor": "aom", "kind": "party", "source": "borrow", "required": true},
			{"actor": "ek", "kind": "party", "source": "borrow", "required": true}
		],
		"tracks": []
	}
	var cleanup_cast: Node3D = CA.new()
	stage.add_child(cleanup_cast)
	check(not cleanup_cast.begin(cleanup_scene, {"party": {"aom": borrowed}}), "missing required borrowed actor refuses begin")
	check(not cleanup_cast.running and cleanup_cast.active_scene_id.is_empty(), "missing-provider failure clears the half-active scene state")
	check(cleanup_cast.actor_ids().is_empty(), "missing-provider failure leaves no registered actors")
	check(borrowed.get_parent() == holder, "missing-provider failure returns an earlier borrowed actor")
	check(transform_close(borrowed.transform, borrowed_transform_before, 0.00001), "missing-provider failure restores the earlier borrowed transform")
	cleanup_cast.queue_free()
	var bad_actor_scene := base_scene()
	bad_actor_scene.tracks.append({"actor": "nobody", "animation": "idle_breathe", "start": 0.0, "end": 0.5})
	var actor_errors := CA.validate_scene(bad_actor_scene)
	var has_unknown_actor := false
	for error: String in actor_errors:
		if error.contains("unknown actor 'nobody'"): has_unknown_actor = true
	check(has_unknown_actor, "unknown actor id fails validation")
	var bad_clip_scene := base_scene()
	bad_clip_scene.tracks.append({"actor": "khim", "animation": "dance", "start": 0.0, "end": 0.5})
	var clip_errors := CA.validate_scene(bad_clip_scene)
	var has_unknown_clip := false
	for error: String in clip_errors:
		if error.contains("unknown animation 'dance'"): has_unknown_clip = true
	check(has_unknown_clip, "unknown animation key fails validation")
	var invalid_cast: Node3D = CA.new()
	stage.add_child(invalid_cast)
	check(not invalid_cast.begin(bad_clip_scene, {}), "begin refuses a scene with an unknown animation")
	check(not invalid_cast.validation_errors.is_empty() and invalid_cast.actor_ids().is_empty(), "validation failure spawns no actors")
	invalid_cast.queue_free()
	borrow_cast.queue_free()
	cast.queue_free()
	people.queue_free()
	stage.queue_free()
	print("CINEMATIC ACTORS ", checks, " checks | ", failures, " failures")
	quit(1 if failures else 0)
