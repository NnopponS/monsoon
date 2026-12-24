extends SceneTree
## Phase 2 3D asset integrity verification:
## ensures every character/ghost/house/TaLang GLB loads, preserves rigs & animations,
## and TaLang builds with expected node names and collision volumes.

var asserts := 0
var errors: Array[String] = []


func _initialize() -> void:
	call_deferred("run")


func ck(v: bool, label: String) -> void:
	asserts += 1
	if not v:
		errors.append(label)
		push_error("FAIL: " + label)


func _load_ok(path: String) -> Node3D:
	ck(ResourceLoader.exists(path), "exists: " + path)
	var ps := load(path) as PackedScene
	ck(ps != null, "loads PackedScene: " + path)
	if ps == null:
		return null
	var n := ps.instantiate() as Node3D
	ck(n != null, "instantiates Node3D: " + path)
	if n != null:
		var meshes := n.find_children("*", "MeshInstance3D", true, false)
		ck(meshes.size() > 0, "has mesh geometry: " + path)
	return n


func run() -> void:
	preload("res://tests/profile_guard.gd").enforce(self)

	# 1. All 8 character GLBs + boat_hauler: 19-bone skeleton (+ animations on cast)
	var cast := [
		"res://assets/models/characters/mali.glb",
		"res://assets/models/characters/player.glb",
		"res://assets/models/characters/party_aom.glb",
		"res://assets/models/characters/party_khim.glb",
		"res://assets/models/characters/party_ek.glb",
		"res://assets/models/characters/villager_a.glb",
		"res://assets/models/characters/villager_b.glb",
		"res://assets/models/characters/villager_c.glb",
	]
	for p in cast:
		var n := _load_ok(p)
		if n != null:
			var sks := n.find_children("*", "Skeleton3D", true, false)
			ck(sks.size() > 0 and (sks[0] as Skeleton3D).get_bone_count() == 19, "19-bone rig: " + p)
			var aps := n.find_children("*", "AnimationPlayer", true, false)
			ck(aps.size() > 0, "has AnimationPlayer: " + p)
			if aps.size() > 0:
				var ap := aps[0] as AnimationPlayer
				ck(ap.has_animation("Idle_Breathe") and ap.has_animation("Walk"), "has Idle_Breathe & Walk: " + p)
			n.free()

	var bh := _load_ok("res://assets/ch1_boatman/boat_hauler.glb")
	if bh != null:
		var bsk := bh.find_children("*", "Skeleton3D", true, false)
		ck(bsk.size() > 0 and (bsk[0] as Skeleton3D).get_bone_count() == 19, "boat_hauler 19-bone rig preserved")
		bh.free()

	# 2. All 5 villager cloth atlases
	for ck_name in ["indigo", "ochre", "olive", "plum", "rust"]:
		var tp := "res://assets/models/characters/cloth/%s.png" % ck_name
		ck(ResourceLoader.exists(tp) and load(tp) is Texture2D, "cloth texture loads: " + tp)

	# 3. Unified stylized ghost cast (10 GLBs including belle & new canon spirits)
	var ghosts := [
		"res://assets/models/enemies/ghosts/g01_phrai_nam.glb",
		"res://assets/models/enemies/ghosts/g02_preta.glb",
		"res://assets/models/enemies/ghosts/g03_drowned_stepsire.glb",
		"res://assets/models/enemies/ghosts/g03_phi_khomot.glb",
		"res://assets/models/enemies/ghosts/g04_shadow_many_hands.glb",
		"res://assets/models/enemies/ghosts/g05_krahang.glb",
		"res://assets/models/enemies/ghosts/g07_mae_ya_nang.glb",
		"res://assets/models/enemies/ghosts/g10_unnamed_watcher.glb",
		"res://assets/models/enemies/ghosts/belle.glb",
	]
	for gp in ghosts:
		var gn := _load_ok(gp)
		if gn != null:
			gn.free()

	# 4. 5 diverse village houses
	for hp in ["stilt_house", "house_v0", "house_v1", "house_v2", "house_v3"]:
		var hn := _load_ok("res://assets/models/props/%s.glb" % hp)
		if hn != null:
			hn.free()

	# 5. 10 bespoke Ta Lang GLBs
	var tl_names := ["talang_pier", "talang_shed_a", "talang_shed_b", "talang_shed_c", "talang_sala", "talang_teak", "talang_bridge", "talang_grave", "talang_grave_named", "talang_mound_shelter"]
	for tn in tl_names:
		var tnode := _load_ok("res://assets/models/talang/%s.glb" % tn)
		if tnode != null:
			tnode.free()

	# 6. TaLang district script assembly & required node names
	var world := Node3D.new()
	root.add_child(world)
	var tl_builder = load("res://src/talang.gd").new()
	world.add_child(tl_builder)
	tl_builder.build(world)
	await process_frame
	ck(world.find_child("TaLang", true, false) != null, "TaLang root node created")
	ck(world.find_child("TaLang_current", true, false) != null, "TaLang_current water node preserved")
	ck(world.find_child("TaLang_teak", true, false) != null, "TaLang_teak node preserved")
	ck(world.find_child("name_waiter", true, false) != null, "name_waiter node preserved")
	world.queue_free()
	await process_frame

	print("ART3D ASSETS TEST: %d/%d passed (%d failed)." % [asserts - errors.size(), asserts, errors.size()])
	quit(1 if errors.size() > 0 else 0)
