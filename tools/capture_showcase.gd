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
	await _capture_frames(18, 2, 10)  # Scene 1: Title screen (rain + logo)

	# Scene 2: Prologue room (Ton's desk, tape recorder, envelope)
	g.act("begin")
	await _capture_frames(16, 2, 8)
	# Advance past opening prologue straight into the market street
	await preload("res://tests/support/ch1_enter_market.gd").proceed(g)
	g.sheet("shutter")
	g.act("lift")
	for _i in 24:
		await process_frame

	# Scene 3: Khlong Tan Market Aisle + Mali's Shop + RPG HUD
	var cam: Camera3D = g.p.cam
	g.p.locked = true
	g.ui.clear_modal()
	g.ui.hud.show()
	for i in 22:
		var t: float = float(i) / 21.0
		g.p.global_position = Vector3(lerpf(0.2, -1.8, t), 0.12, lerpf(6.5, -2.5, t))
		g.p.yaw = lerpf(0.08, 0.55, t)
		g.p.pitch = -0.04
		g.p.rotation.y = g.p.yaw
		cam.rotation.x = g.p.pitch
		cam.current = true
		for _s in 2:
			await process_frame
		_save_frame(i == 12)

	# Scene 3b: Brief flash of the new Field Dossier (open-world map/RPG UI)
	if g.rpg_ui != null:
		g.rpg_ui.open_dossier("map")
		await _capture_frames(12, 2, -1)
		g.rpg_ui.close_dossier()
		for _s in 4:
			await process_frame

	# Scene 4: Village road & Spirit Shrine / Ghost encounter
	if g.actors.has("ghost") and is_instance_valid(g.actors.ghost):
		g.actors.ghost.visible = true
		g.actors.ghost.global_position = Vector3(0.0, 0.05, 34.2)
	for i in 20:
		var t: float = float(i) / 19.0
		g.p.global_position = Vector3(lerpf(-1.6, 1.4, t), 0.12, lerpf(28.5, 31.8, t))
		g.p.yaw = lerpf(0.18, -0.22, t)
		g.p.pitch = 0.04
		g.p.rotation.y = g.p.yaw
		cam.rotation.x = g.p.pitch
		for _s in 2:
			await process_frame
		_save_frame(i == 10)

	# Scene 5: Ta Lang flood settlement (pier, sheds, Takhian tree, sala, storm rain)
	var tl: Node3D = g.world.find_child("TaLang", true, false) as Node3D
	if tl:
		tl.visible = true
	for i in 24:
		var t: float = float(i) / 23.0
		g.p.global_position = Vector3(lerpf(1.5, 4.8, t), 1.35, lerpf(66.5, 76.5, t))
		g.p.yaw = lerpf(-0.52, -0.78, t)
		g.p.pitch = -0.05
		g.p.rotation.y = g.p.yaw
		cam.rotation.x = g.p.pitch
		for _s in 2:
			await process_frame
		_save_frame(-1)

	# Build crisp 2x2 1600x900 hero collage from title, market aisle, village/spirit, and Ta Lang
	var pick: Array = []
	if hero_imgs.size() >= 4:
		pick = [hero_imgs[0], hero_imgs[2], hero_imgs[3]]
	else:
		pick = hero_imgs.duplicate()
	# Grab latest Ta Lang frame as 4th panel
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
