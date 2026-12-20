extends Node
## Cinematic presentation layer for canon dialogue scenes:
## letterbox bars, authored-feeling camera shots per line, slow push-in.

var top_bar: ColorRect
var bottom_bar: ColorRect
var _ui_root: Control
var _frame: Control = null
var _active := false
var _shot_origin := Vector3.ZERO
var _shot_look := Vector3.ZERO
var _push := 0.0
var _hidden_photobombers: Array = []
var _bar_tweens: Array = []

const ACTOR_KEYS := {
	"khim": "party_khim", "aom": "party_aom", "ek": "party_ek",
	"mali": "mali", "ton": "", "ghost": "ghost",
	"fon": "npc_fon", "chuen": "npc_chuen", "rit": "npc_rit",
	"yaem": "npc_yaem", "kwan": "npc_khwan", "ot": "npc_oat",
	"kla": "party_ek",
}

func setup(ui_root: Control, frame: Control = null) -> void:
	_ui_root = ui_root
	_frame = frame
	top_bar = _bar(true)
	bottom_bar = _bar(false)
	_wire_resize()
	if not ui_root.tree_entered.is_connected(_wire_resize):
		ui_root.tree_entered.connect(_wire_resize)

func _bar(top: bool) -> ColorRect:
	var b := ColorRect.new()
	b.color = Color(0.0, 0.0, 0.0, 1.0)
	b.anchor_left = 0.0
	b.anchor_right = 1.0
	b.offset_left = 0
	b.offset_right = 0
	if top:
		b.anchor_top = 0.0
		b.anchor_bottom = 0.0
		b.offset_top = 0
		b.offset_bottom = 0
	else:
		b.anchor_top = 1.0
		b.anchor_bottom = 1.0
		b.offset_top = 0
		b.offset_bottom = 0
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.z_index = 30
	_ui_root.add_child(b)
	return b

func _wire_resize() -> void:
	var vp: Viewport = _ui_root.get_viewport() if is_instance_valid(_ui_root) else null
	if vp and not vp.size_changed.is_connected(reset_bars):
		vp.size_changed.connect(reset_bars)

func _kill_bar_tweens() -> void:
	for tw in _bar_tweens:
		if is_instance_valid(tw): tw.kill()
	_bar_tweens.clear()

func _bar_tween() -> Tween:
	var tw: Tween = top_bar.create_tween()
	_bar_tweens.append(tw)
	return tw

func enter() -> void:
	_active = true
	# rapid advance must never leave two generations of tweens fighting over the
	# same bar offsets: kill the previous batch before starting this one
	_kill_bar_tweens()
	# dialogue must never lose to the letterbox: the frame draws above the bars
	if _frame: _frame.z_index = 31
	var vp := _ui_root.get_viewport_rect().size
	var h := vp.y * 0.11
	var tw := _bar_tween()
	tw.tween_property(top_bar, "offset_bottom", h, 0.45).set_trans(Tween.TRANS_CUBIC)
	var tw2 := _bar_tween()
	tw2.tween_property(bottom_bar, "offset_top", -h, 0.45).set_trans(Tween.TRANS_CUBIC)
	if _frame:
		var twf: Tween = _frame.create_tween()
		twf.tween_property(_frame, "offset_bottom", -h - 6.0, 0.45).set_trans(Tween.TRANS_CUBIC)

func exit() -> void:
	_active = false
	_kill_bar_tweens()
	for a in _hidden_photobombers:
		if is_instance_valid(a): a.visible = true
	_hidden_photobombers.clear()
	if _frame: _frame.z_index = 0
	var tw: Tween = _bar_tween()
	tw.tween_property(top_bar, "offset_bottom", 0.0, 0.4)
	var tw2: Tween = _bar_tween()
	tw2.tween_property(bottom_bar, "offset_top", 0.0, 0.4)
	if _frame:
		var twf: Tween = _frame.create_tween()
		twf.tween_property(_frame, "offset_bottom", 0.0, 0.4)

func reset_bars() -> void:
	# resize/rotate or an interrupted transition: bars belong fully offscreen
	# unless a cinematic is active, in which case they snap to the new height
	_kill_bar_tweens()
	var vp := _ui_root.get_viewport_rect().size
	var h: float = vp.y * 0.11 if _active else 0.0
	top_bar.offset_bottom = h
	bottom_bar.offset_top = -h if _active else 0.0
	if _frame: _frame.offset_bottom = -h - 6.0 if _active else 0.0

func is_active() -> bool:
	return _active

# pick a shot for the current speaker. alternates angles for filmic variety.
func frame_line(cam: Camera3D, canon_id: String, actors: Dictionary, player: Node3D, line_index: int, npcs: Dictionary = {}) -> void:
	var target: Node3D = null
	var key: String = ACTOR_KEYS.get(canon_id, "")
	if canon_id == "ton":
		# the player is first-person: frame whoever they are talking to — nearest party member or npc
		var best_d := 1e9
		for alt in ["party_khim", "party_aom", "party_ek", "mali"]:
			if actors.has(alt) and is_instance_valid(actors[alt]):
				var d: float = actors[alt].global_position.distance_squared_to(player.global_position)
				if d < best_d:
					best_d = d
					target = actors[alt]
	elif key != "":
		if actors.has(key) and is_instance_valid(actors[key]):
			target = actors[key]
		elif npcs.has(key) and is_instance_valid(npcs[key]):
			target = npcs[key]
	if target == null or not is_instance_valid(target):
		# off-screen / radio voices: reaction shot of the nearest companion, never an empty first-person frame
		var best_d2 := 1e9
		for alt2 in ["party_khim", "party_aom", "party_ek"]:
			if actors.has(alt2) and is_instance_valid(actors[alt2]):
				var d2: float = actors[alt2].global_position.distance_squared_to(player.global_position)
				if d2 < best_d2:
					best_d2 = d2
					target = actors[alt2]
	if target == null or not is_instance_valid(target):
		target = player
	var tp: Vector3 = target.global_position + Vector3(0, 1.38, 0)
	# speaker facing direction as base; fall back to facing the player
	var fwd := -target.global_transform.basis.z
	if fwd.length() < 0.1:
		fwd = Vector3.FORWARD
	fwd.y = 0
	fwd = fwd.normalized()
	var side := fwd.rotated(Vector3.UP, PI * 0.5)
	var variant := line_index % 5
	var off := Vector3.ZERO
	match variant:
		0: # medium front three-quarter
			off = fwd * 2.6 + side * 1.0 + Vector3(0, 0.30, 0)
		1: # closeup slight side
			off = fwd * 1.75 + side * 0.55 + Vector3(0, 0.16, 0)
		2: # wider two-shot-ish, higher
			off = fwd * 3.6 - side * 1.4 + Vector3(0, 0.85, 0)
		3: # low angle looking up — weight and dread
			off = fwd * 2.2 - side * 0.7 + Vector3(0, -0.35, 0)
		_: # profile two-shot from the side — conversational
			off = side * 2.7 + fwd * 0.5 + Vector3(0, 0.22, 0)
	_shot_origin = tp + off
	_shot_look = tp - Vector3(0, 0.16, 0)
	# never shoot through walls/stalls: pull the camera in until the sightline clears
	var space := target.get_world_3d().direct_space_state
	for step in 12:
		# extend the probe 0.45m PAST the camera so thin walls/floor the near
		# plane would sit inside still count as blocking
		var probe_end: Vector3 = _shot_origin + (_shot_origin - _shot_look).normalized() * 0.45
		var query := PhysicsRayQueryParameters3D.create(_shot_look, probe_end, 1)
		query.hit_from_inside = true
		var hit := space.intersect_ray(query)
		if hit.is_empty():
			break
		_shot_origin = _shot_origin.lerp(_shot_look, 0.3)
		if _shot_origin.distance_to(_shot_look) < 1.4:
			_shot_origin = _shot_look + (_shot_origin - _shot_look).normalized() * 1.4
	cam.global_position = _shot_origin
	cam.look_at(_shot_look, Vector3.UP)
	cam.current = true
	_push = 0.0
	# photobomb guard: hide party actors pressed against the lens (they are never
	# the intended subject — the camera keeps 1.4m+ from its target by design)
	for k in ["party_khim","party_aom","party_ek"]:
		if not actors.has(k) or not is_instance_valid(actors[k]): continue
		var a: Node3D = actors[k]
		if a == target: continue
		if a.global_position.distance_to(cam.global_position) < 1.0:
			if a.visible: _hidden_photobombers.append(a)
			a.visible = false
		elif a in _hidden_photobombers:
			a.visible = true
			_hidden_photobombers.erase(a)

func tick(cam: Camera3D, dt: float) -> void:
	# slow push-in during the line: 4% closer over time, stops at 6s
	if not _active or cam == null:
		return
	_push += dt
	if _push > 6.0:
		return
	var dir := (_shot_look - _shot_origin).normalized()
	# wall-aware drift: never breathe the camera into geometry — probe before moving
	var next_pos: Vector3 = cam.global_position + dir * dt * 0.030
	var side_dir := dir.cross(Vector3.UP).normalized()
	next_pos += side_dir * sin(_push * 0.45) * dt * 0.022
	next_pos.y += sin(_push * 0.8) * dt * 0.006
	var space := cam.get_world_3d().direct_space_state
	var probe: Vector3 = next_pos + (next_pos - _shot_look).normalized() * 0.35
	var query := PhysicsRayQueryParameters3D.create(_shot_look, probe, 1)
	query.hit_from_inside = true
	if space.intersect_ray(query).is_empty():
		cam.global_position = next_pos
	cam.look_at(_shot_look, Vector3.UP)
