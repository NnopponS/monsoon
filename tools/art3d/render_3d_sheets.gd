extends SceneTree
## Renders 4 in-engine Godot OpenGL3 contact sheets to /tmp/monsoon_3d_sheets/
## Run with:
##   xvfb-run -a -s "-screen 0 960x640x24" godot --rendering-driver opengl3 --audio-driver Dummy --script tools/art3d/render_3d_sheets.gd --path .

const OUT_DIR := "/tmp/monsoon_3d_sheets"

var stage: Node3D
var cam: Camera3D
var holder: Node3D


func _initialize() -> void:
	call_deferred("run")


func _setup_studio() -> void:
	DirAccess.make_dir_recursive_absolute(OUT_DIR)
	root.size = Vector2i(640, 480)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#1d2829")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#c8d4d2")
	env.ambient_light_energy = 0.45
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	var we := WorldEnvironment.new()
	we.environment = env
	root.add_child(we)

	stage = Node3D.new()
	root.add_child(stage)

	var key := DirectionalLight3D.new()
	key.light_color = Color("#ffe7c2")
	key.light_energy = 1.05
	key.rotation_degrees = Vector3(-32, 35, 0)
	stage.add_child(key)

	var fill := DirectionalLight3D.new()
	fill.light_color = Color("#9cc4cb")
	fill.light_energy = 0.45
	fill.rotation_degrees = Vector3(-18, -135, 0)
	stage.add_child(fill)

	var rim := DirectionalLight3D.new()
	rim.light_color = Color("#e3be8a")
	rim.light_energy = 0.38
	rim.rotation_degrees = Vector3(-10, 175, 0)
	stage.add_child(rim)

	cam = Camera3D.new()
	cam.fov = 38.0
	stage.add_child(cam)
	cam.make_current()

	holder = Node3D.new()
	stage.add_child(holder)


func _clear_holder() -> void:
	while holder.get_child_count() > 0:
		var ch := holder.get_child(0)
		holder.remove_child(ch)
		ch.queue_free()


func _snap(path: String, target: Vector3, offset: Vector3) -> Image:
	cam.global_position = target + offset
	cam.look_at(target, Vector3.UP)
	for i in 4:
		await process_frame
	RenderingServer.force_draw(false)
	var img := root.get_texture().get_image()
	img.save_png(OUT_DIR + "/" + path + ".png")
	return img


func _stitch(name: String, imgs: Array, labels: Array, cols: int, tw: int = 384, th: int = 288) -> void:
	var rows := int(ceil(float(imgs.size()) / float(cols)))
	var sheet := Image.create(cols * tw, rows * th, false, Image.FORMAT_RGB8)
	sheet.fill(Color("#151f20"))
	for i in imgs.size():
		var im: Image = imgs[i]
		im.convert(Image.FORMAT_RGB8)
		im.resize(tw - 6, th - 6, Image.INTERPOLATE_BILINEAR)
		var ox := (i % cols) * tw + 3
		var oy := (i / cols) * th + 3
		sheet.blit_rect(im, Rect2i(0, 0, im.get_width(), im.get_height()), Vector2i(ox, oy))
	var out_path := OUT_DIR + "/" + name + ".png"
	sheet.save_png(out_path)
	print("Saved sheet: ", out_path, " labels=", labels)


func _load_inst(res_path: String, outline: bool = true) -> Node3D:
	var ps := load(res_path) as PackedScene
	if ps == null:
		push_error("Failed to load " + res_path)
		return Node3D.new()
	var n := ps.instantiate() as Node3D
	holder.add_child(n)
	PbdStyle.apply_tree(n, 0.005 if outline else 0.0, outline)
	return n


func run() -> void:
	_setup_studio()
	await process_frame

	# 1. Characters contact sheet (bust close-ups facing camera)
	var chars := [
		["mali", "res://assets/models/characters/mali.glb", Vector3(0, 1.44, 0), Vector3(0.18, 0.08, -1.05)],
		["player", "res://assets/models/characters/player.glb", Vector3(0, 1.46, 0), Vector3(0.18, 0.08, -1.05)],
		["party_aom", "res://assets/models/characters/party_aom.glb", Vector3(0, 1.42, 0), Vector3(0.22, 0.08, -1.05)],
		["party_khim", "res://assets/models/characters/party_khim.glb", Vector3(0, 1.38, 0), Vector3(0.45, 0.12, -1.0)],
		["party_ek", "res://assets/models/characters/party_ek.glb", Vector3(0, 1.48, 0), Vector3(0.20, 0.08, -1.08)],
		["villager_a", "res://assets/models/characters/villager_a.glb", Vector3(0, 1.36, 0), Vector3(0.20, 0.08, -1.08)],
		["villager_b", "res://assets/models/characters/villager_b.glb", Vector3(0, 1.56, 0), Vector3(0.24, 0.10, -1.2)],
		["villager_c", "res://assets/models/characters/villager_c.glb", Vector3(0, 1.32, 0), Vector3(0.48, 0.12, -1.02)],
	]
	var c_imgs := []
	var c_lbls := []
	for sp in chars:
		_clear_holder()
		await process_frame
		_load_inst(sp[1], true)
		c_imgs.append(await _snap("char_" + sp[0], sp[2], sp[3]))
		c_lbls.append(sp[0])
	_stitch("characters_sheet", c_imgs, c_lbls, 4)

	# 2. Ghosts contact sheet (full silhouettes — Blender export faces +Z)
	var ghosts := [
		["g01_phrai", "res://assets/models/enemies/ghosts/g01_phrai_nam.glb", Vector3(0, 0.92, 0), Vector3(0.45, 0.15, 2.9)],
		["g02_preta", "res://assets/models/enemies/ghosts/g02_preta.glb", Vector3(0, 1.55, 0), Vector3(0.75, 0.25, 4.9)],
		["g03_stepsire", "res://assets/models/enemies/ghosts/g03_drowned_stepsire.glb", Vector3(0, 0.94, 0), Vector3(0.5, 0.15, 2.9)],
		["g03_khomot", "res://assets/models/enemies/ghosts/g03_phi_khomot.glb", Vector3(0, 0.45, 0), Vector3(0.55, 0.25, 1.75)],
		["g04_hands", "res://assets/models/enemies/ghosts/g04_shadow_many_hands.glb", Vector3(0, 1.18, 0), Vector3(0.55, 0.15, 3.6)],
		["g05_krahang", "res://assets/models/enemies/ghosts/g05_krahang.glb", Vector3(0, 1.25, 0), Vector3(0.75, 0.25, 4.2)],
		["g07_guardian", "res://assets/models/enemies/ghosts/g07_mae_ya_nang.glb", Vector3(0, 1.10, 0), Vector3(0.45, 0.15, 3.2)],
		["g09_hauler", "res://assets/ch1_boatman/boat_hauler.glb", Vector3(0, 0.95, 0), Vector3(0.48, 0.2, -3.0)],
		["belle", "res://assets/models/enemies/ghosts/belle.glb", Vector3(0, 0.92, 0), Vector3(0.45, 0.15, 2.9)],
		["g10_watcher", "res://assets/models/enemies/ghosts/g10_unnamed_watcher.glb", Vector3(0, 0.94, 0), Vector3(0.45, 0.15, 2.9)],
	]
	var g_imgs := []
	var g_lbls := []
	for sp in ghosts:
		_clear_holder()
		await process_frame
		_load_inst(sp[1], true)
		g_imgs.append(await _snap("ghost_" + sp[0], sp[2], sp[3]))
		g_lbls.append(sp[0])
	_stitch("ghosts_sheet", g_imgs, g_lbls, 5)

	# 3. Houses contact sheet (3/4 hero angle showing -Z front)
	var houses := [
		["stilt_house", "res://assets/models/props/stilt_house.glb"],
		["house_v0", "res://assets/models/props/house_v0.glb"],
		["house_v1", "res://assets/models/props/house_v1.glb"],
		["house_v2", "res://assets/models/props/house_v2.glb"],
		["house_v3", "res://assets/models/props/house_v3.glb"],
	]
	var h_imgs := []
	var h_lbls := []
	for sp in houses:
		_clear_holder()
		await process_frame
		_load_inst(sp[1], false)
		h_imgs.append(await _snap("house_" + sp[0], Vector3(0, 2.3, -1.2), Vector3(5.6, 3.8, -8.5)))
		h_lbls.append(sp[0])
	_stitch("houses_sheet", h_imgs, h_lbls, 3)

	# 4. Ta Lang contact sheet
	var tl_specs := [
		["pier", "res://assets/models/talang/talang_pier.glb", Vector3(0, 0.2, 0), Vector3(4.5, 2.8, 5.2)],
		["shed_a", "res://assets/models/talang/talang_shed_a.glb", Vector3(0, 1.5, 0), Vector3(4.8, 2.4, 5.5)],
		["shed_b", "res://assets/models/talang/talang_shed_b.glb", Vector3(0, 1.5, 0), Vector3(-4.5, 2.2, 5.2)],
		["shed_c", "res://assets/models/talang/talang_shed_c.glb", Vector3(0, 1.5, 0), Vector3(4.9, 2.4, 5.6)],
		["sala", "res://assets/models/talang/talang_sala.glb", Vector3(0, 1.6, 0), Vector3(4.8, 2.6, 5.0)],
		["teak", "res://assets/models/talang/talang_teak.glb", Vector3(0, 2.8, 0), Vector3(6.8, 2.5, 7.6)],
		["bridge", "res://assets/models/talang/talang_bridge.glb", Vector3(0, 0.4, 0), Vector3(4.5, 2.2, 5.8)],
		["grave_named", "res://assets/models/talang/talang_grave_named.glb", Vector3(0, 0.3, 0), Vector3(1.6, 0.9, 2.0)],
		["mound_shelter", "res://assets/models/talang/talang_mound_shelter.glb", Vector3(0, 1.0, 0), Vector3(4.2, 2.0, 4.6)],
	]
	var t_imgs := []
	var t_lbls := []
	for sp in tl_specs:
		_clear_holder()
		await process_frame
		_load_inst(sp[1], false)
		t_imgs.append(await _snap("talang_" + sp[0], sp[2], sp[3]))
		t_lbls.append(sp[0])
	_stitch("talang_sheet", t_imgs, t_lbls, 3)

	# 5. Unified world, landmarks, Phase 6 PBD props & hero weapon showcase sheet
	var world_specs := [
		["stilt_house", "res://assets/models/props/stilt_house.glb", Vector3(0, 2.3, -1.2), Vector3(5.6, 3.8, -8.5), false],
		["temple", "res://assets/models/props/temple.glb", Vector3(0, 2.8, 0), Vector3(10.5, 5.5, 11.5), false],
		["school", "res://assets/models/props/school.glb", Vector3(0, 2.2, 0), Vector3(9.5, 4.8, 10.5), false],
		["pump_house", "res://assets/models/props/pump_house.glb", Vector3(0, 1.8, 0), Vector3(6.2, 3.2, 6.8), false],
		["talang_pier", "res://assets/models/talang/talang_pier.glb", Vector3(0, 0.2, 0), Vector3(4.5, 2.8, 5.2), false],
		["talang_teak", "res://assets/models/talang/talang_teak.glb", Vector3(0, 2.8, 0), Vector3(6.8, 2.5, 7.6), false],
		["palm_v0", "res://assets/models/flora/palm_v0.glb", Vector3(0, 3.8, 0), Vector3(7.5, 2.2, 8.2), false],
		["pbd_market_sign", "res://assets/models/props/pbd_neon_sign_market.glb", Vector3(0, 0.0, 0), Vector3(0.8, 0.3, 4.6), false],
		["pbd_pole", "res://assets/models/props/pbd_utility_pole.glb", Vector3(0, 2.8, 0), Vector3(4.8, 1.5, 5.6), false],
		["pbd_barricade", "res://assets/models/props/pbd_zinc_barricade.glb", Vector3(0, 0.7, 0), Vector3(2.4, 0.9, 3.2), false],
		["pbd_tarp_drums", "res://assets/models/props/pbd_market_tarp.glb", Vector3(0, 1.4, 0), Vector3(3.8, 1.6, 4.2), false],
		["club_pipe", "res://assets/models/props/club.glb", Vector3(0, 0.24, 0), Vector3(0.75, 0.30, 0.85), true],
	]
	var w_imgs := []
	var w_lbls := []
	for sp in world_specs:
		_clear_holder()
		await process_frame
		_load_inst(sp[1], sp[4])
		w_imgs.append(await _snap("world_" + sp[0], sp[2], sp[3]))
		w_lbls.append(sp[0])
	_stitch("world_sheet", w_imgs, w_lbls, 4)

	print("RENDER SHEETS COMPLETE")
	quit(0)
