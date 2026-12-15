extends Node3D
## Objective guidance: a soft beacon pillar at the current target and a HUD
## arrow that points toward it. Calm, diegetic-friendly, never pulsing neon.

var beacon: MeshInstance3D
var diamond: MeshInstance3D
var arrow: Polygon2D
var dist_label: Label
var _ui_root: Control
var _target := Vector3.ZERO
var _active := false
var _crumbs: Array = []
var _crumb_clock := 0.0

func setup(ui_root: Control) -> void:
	_ui_root = ui_root
	# beacon: tall thin cylinder, unshaded, additive feel via alpha
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.16
	cyl.bottom_radius = 0.30
	cyl.height = 5.0
	cyl.radial_segments = 12
	beacon = MeshInstance3D.new()
	beacon.mesh = cyl
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(0.62, 0.83, 0.66, 0.16)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.no_depth_test = false
	beacon.material_override = mat
	beacon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(beacon)
	beacon.position.y = 2.5
	# floating diamond above head height
	diamond = MeshInstance3D.new()
	var oct := SphereMesh.new()
	oct.radius = 0.09
	oct.height = 0.34
	oct.radial_segments = 4
	oct.rings = 2
	diamond.mesh = oct
	var dm := StandardMaterial3D.new()
	dm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dm.albedo_color = Color(0.72, 0.95, 0.75, 0.85)
	dm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	diamond.material_override = dm
	diamond.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	diamond.position.y = 1.9
	add_child(diamond)
	# HUD arrow: small chevron that rotates toward the target
	arrow = Polygon2D.new()
	arrow.polygon = PackedVector2Array([Vector2(0, -12), Vector2(7, 6), Vector2(0, 2), Vector2(-7, 6)])
	arrow.color = Color(0.72, 0.95, 0.75, 0.8)
	_ui_root.add_child(arrow)
	arrow.z_index = 40
	dist_label = Label.new()
	dist_label.add_theme_font_size_override("font_size", 12)
	dist_label.add_theme_color_override("font_color", Color(0.72, 0.9, 0.72, 0.75))
	dist_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	dist_label.add_theme_constant_override("shadow_offset_y", 1)
	_ui_root.add_child(dist_label)
	dist_label.z_index = 40
	visible = false
	arrow.visible = false
	dist_label.visible = false

func pick_target(stage: String, inv, marks: Dictionary) -> String:
	match stage:
		"entry": return "barrier"
		"meet": return "mali"
		"investigate":
			for k in ["ledger", "notice", "crate"]:
				if not inv.facts.has(k): return k
			return "mali"
		"compare", "decide": return "mali"
		"listen": return "ghost"
		"act3": return "chamber_hatch"
		"rally": return "dock"
	return ""

func _in_shop(pos: Vector3) -> bool:
	# mali's grocery interior volume (world-space, measured from the authored marks)
	return pos.x < -8.4 and pos.x > -13.4 and pos.z < -1.3 and pos.z > -6.0

func _ensure_crumbs() -> void:
	if not _crumbs.is_empty() or get_parent() == null:
		return
	# wayfinding crumbs: small ground-lit markers stepping from the player toward
	# the target — direction alone leaves first-time players guessing at fences
	for i in 10:
		var c := MeshInstance3D.new()
		var oct := SphereMesh.new()
		oct.radius = 0.05
		oct.height = 0.18
		oct.radial_segments = 4
		oct.rings = 2
		c.mesh = oct
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = Color(0.55, 0.85, 0.6, 0.75)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		c.material_override = m
		c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		c.visible = false
		get_parent().add_child(c)
		_crumbs.append(c)

func _update_crumbs(player_pos: Vector3, dt: float) -> void:
	_crumb_clock -= dt
	if _crumb_clock > 0.0:
		return
	_crumb_clock = 0.24
	_ensure_crumbs()
	if _crumbs.is_empty():
		return
	if not _active:
		for c in _crumbs: c.visible = false
		return
	var flat := Vector3(_target.x - player_pos.x, 0, _target.z - player_pos.z)
	var dist := flat.length()
	var dir := flat.normalized()
	var step := 1.7
	var t := Time.get_ticks_msec() * 0.001
	for i in _crumbs.size():
		var c: MeshInstance3D = _crumbs[i]
		var along := step * (i + 1)
		if along >= dist - 0.6 or dist < 2.2:
			c.visible = false
			continue
		var pos := Vector3(player_pos.x, 0, player_pos.z) + dir * along
		c.global_position = Vector3(pos.x, player_pos.y + 0.42 + sin(t * 2.2 + i * 0.8) * 0.07, pos.z)
		c.rotation.y = t * 1.5 + i
		c.visible = true

func update_guide(player_pos: Vector3, cam_yaw: float, stage: String, inv, marks: Dictionary, modal: bool, dt: float, unarmed: bool = false) -> void:
	var key := pick_target(stage, inv, marks)
	# unarmed at listen: the guide points at the dockyard pipe first — the hunt is
	# unfair if the player never learns weapons exist, and the pipe is a small prop
	if unarmed and stage == "listen" and marks.has("item_pipe"):
		key = "item_pipe"
	# act3 inside the chamber: the way is the valve, not the hatch behind you
	if stage == "act3" and player_pos.y < -1.5 and marks.has("chamber_valve"):
		key = "chamber_valve"
	if key == "" or not marks.has(key) or modal:
		_active = false
		visible = false
		if arrow: arrow.visible = false
		if dist_label: dist_label.visible = false
		for c in _crumbs: c.visible = false
		return
	_target = marks[key].global_position
	# door routing: a straight-line beacon through the shop walls taught players to
	# push against the facade for minutes. when the target and the player are on
	# opposite sides of the shop walls, the beacon belongs at the DOOR first.
	if _in_shop(_target) or _in_shop(player_pos):
		var door := Vector3(-8.08, 0.0, -2.9)
		if _in_shop(_target) != _in_shop(player_pos):
			if player_pos.distance_to(door) > 1.6:
				_target = door
	var flat := Vector3(_target.x - player_pos.x, 0, _target.z - player_pos.z)
	var dist := flat.length()
	if dist < 1.35:
		_active = false
		visible = false
		if arrow: arrow.visible = false
		if dist_label: dist_label.visible = false
		for c in _crumbs: c.visible = false
		return
	_active = true
	visible = true
	_update_crumbs(player_pos, dt)
	global_position = Vector3(_target.x, 0, _target.z)
	# gentle breathing bob on the diamond
	diamond.position.y = 1.9 + sin(Time.get_ticks_msec() * 0.0022) * 0.12
	diamond.rotation.y += dt * 1.4
	# HUD arrow: rotate to face target direction relative to camera
	var ang := atan2(flat.x, flat.z) - cam_yaw
	# arrow zero points up(-y); convert world bearing to screen rotation
	arrow.rotation = -ang + PI
	var vp := _ui_root.get_viewport_rect().size
	arrow.position = Vector2(vp.x * 0.5, vp.y - 118)
	arrow.visible = true
	# fade arrow as you close in
	arrow.modulate.a = clampf(dist / 6.0, 0.25, 0.9)
	dist_label.text = "%d m" % int(round(dist))
	dist_label.position = arrow.position + Vector2(12, -8)
	dist_label.visible = true
