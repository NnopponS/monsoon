extends SceneTree
## Captures live rendered gameplay frames from main.tscn into /tmp/monsoon_showcase_frames/
## plus 4 hero frames for the 2x2 README collage.
## Run under xvfb-run with OpenGL3 and isolated profile!

const OUT_DIR := "/tmp/monsoon_showcase_frames"
var frame_idx: int = 0
var g = null
var hero_imgs: Array = []

func _initialize() -> void:
	call_deferred("run")

func _save_frame(save_hero: bool = false) -> Image:
	RenderingServer.force_draw(false)
	var img: Image = root.get_texture().get_image()
	img.save_png("%s/f_%04d.png" % [OUT_DIR, frame_idx])
	frame_idx += 1
	if save_hero:
		hero_imgs.append(img.duplicate())
	return img

func _capture_frames(count: int, step_frames: int = 2, hero_at: int = -1) -> void:
	for i in count:
		for _s in step_frames:
			await process_frame
		_save_frame(i == hero_at)

func run() -> void:
	preload("res://tests/profile_guard.gd").enforce(self)
	DirAccess.make_dir_recursive_absolute(OUT_DIR)
	root.size = Vector2i(960, 540)

	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	g.quality_step = 1
	g.apply_quality()
	await _capture_frames(8, 1, 4)  # Scene 1: Title screen (rain + logo)

	# Scene 2: Prologue room (Ton's desk, tape recorder, envelope)
	g.act("begin")
	await _capture_frames(6, 1, 3)
	# Advance past opening prologue straight into the market street
	await preload("res://tests/support/ch1_enter_market.gd").proceed(g)
	g.sheet("shutter")
	g.act("lift")
	for _i in 12:
		await process_frame

	# Scene 3: Khlong Tan Market Aisle + Glowing Neon Arch Sign + String-Lights + Flashlight Arm
	var cam: Camera3D = g.p.cam
	g.p.locked = true
	g.ui.clear_modal()
	g.ui.hud.show()
	g.opening = null
	g.page = ""
	g.ensure_viewmodel()
	for i in 12:
		var t: float = float(i) / 11.0
		g.p.global_position = Vector3(lerpf(0.25, -0.5, t), 0.14, lerpf(1.2, 3.8, t))
		g.p.yaw = lerpf(PI - 0.10, PI + 0.08, t)
		g.p.pitch = 0.04
		g.p.rotation.y = g.p.yaw
		cam.rotation.x = g.p.pitch
		cam.current = true
		g.pose_viewmodel()
		await process_frame
		_save_frame(i == 6)

	# Scene 3b: Brief flash of the Field Dossier (open-world map/RPG UI)
	if g.rpg_ui != null:
		g.rpg_ui.open_dossier("map")
		await _capture_frames(6, 1, -1)
		g.rpg_ui.close_dossier()
		for _s in 2:
			await process_frame

	# Scene 4: Village road + Utility Poles + Lit Houses + Ghost + Flanged Pipe-Wrench Viewmodel
	if not g.ui.inv_items.has("item_pipe"):
		g.ui.inv_items["item_pipe"] = true
	g.ensure_viewmodel()
	if g.actors.has("ghost") and is_instance_valid(g.actors.ghost):
		g.actors.ghost.visible = true
		g.actors.ghost.global_position = Vector3(0.0, 0.05, 34.2)
	for i in 12:
		var t: float = float(i) / 11.0
		g.p.global_position = Vector3(lerpf(-0.9, 0.7, t), 0.14, lerpf(27.0, 30.8, t))
		g.p.yaw = lerpf(PI - 0.14, PI + 0.12, t)
		g.p.pitch = 0.03
		g.p.rotation.y = g.p.yaw
		cam.rotation.x = g.p.pitch
		g.pose_viewmodel()
		await process_frame
		_save_frame(i == 6)

	# Scene 5: Ta Lang flood settlement (neon pier sign, string-lights, sheds, Takhian tree, sala, painted trees)
	var tl: Node3D = g.world.find_child("TaLang", true, false) as Node3D
	if tl:
		tl.visible = true
	for i in 12:
		var t: float = float(i) / 11.0
		g.p.global_position = Vector3(lerpf(1.4, 3.4, t), 1.55, lerpf(66.2, 73.8, t))
		g.p.yaw = lerpf(PI + 0.44, PI + 0.58, t)
		g.p.pitch = -0.06
		g.p.rotation.y = g.p.yaw
		cam.rotation.x = g.p.pitch
		g.pose_viewmodel()
		await process_frame
		_save_frame(false)

	# Build crisp 2x2 1600x900 hero collage from title, market aisle, village/pipe/spirit, and Ta Lang
	var pick: Array = []
	if hero_imgs.size() >= 4:
		pick = [hero_imgs[0], hero_imgs[2], hero_imgs[3]]
	else:
		pick = hero_imgs.duplicate()
	var tl_last: Image = _save_frame(false)
	pick.append(tl_last)
	if pick.size() >= 4:
		var collage := Image.create(1600, 900, false, Image.FORMAT_RGB8)
		collage.fill(Color("#0e1819"))
		for k in 4:
			var im: Image = pick[k]
			im.convert(Image.FORMAT_RGB8)
			im.resize(792, 442, Image.INTERPOLATE_BILINEAR)
			var ox: int = (k % 2) * 800 + 4
			var oy: int = (k / 2) * 450 + 4
			collage.blit_rect(im, Rect2i(0, 0, 792, 442), Vector2i(ox, oy))
		collage.save_png("res://docs/media/gameplay-showcase.png")
		print("Saved res://docs/media/gameplay-showcase.png")

	print("SHOWCASE CAPTURE COMPLETE: ", frame_idx, " frames")
	g.queue_free()
	quit(0)
