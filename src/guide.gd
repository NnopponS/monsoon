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
var _path: Array = []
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
	mat.albedo_color = Color(0.58, 0.72, 0.5, 0.13)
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
	dm.albedo_color = Color(0.68, 0.85, 0.58, 0.8)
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

var forced_target := ""

func pick_target(stage: String, inv, marks: Dictionary) -> String:
	if forced_target != "": return forced_target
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

# walkable waypoint graph: nodes on probed-clear corridors, edges validated by
# raycast at first use — blocked edges drop out instead of misleading the player.
# straight-line guidance through the market stalls was the #1 playtest failure.
var _wnodes := [
	Vector3(0, 0.5, 10.3),   # 0 market gate
	Vector3(0, 0.5, 4.0),    # 1 lane mid
	Vector3(0, 0.5, -2.5),   # 2 lane south — the west turn for the shop
	Vector3(0, 0.5, -8.0),   # 3 lane far south
	Vector3(-7.6, 0.5, -2.9),# 4 shop door
	Vector3(-2.0, 0.5, -12.0),# 5 pier mid
	Vector3(-6.0, 0.5, -6.5),# 6 west crossing
	Vector3(1.5, 0.5, -9.0), # 7 pier north-east approach
	Vector3(0, 0.1, 14.5),   # 8 village lane entry
	Vector3(0, 0.1, 20.0),   # 9 village lane mid
	Vector3(0, 0.1, 26.0),   # 10 village lane far
	Vector3(0, 0.1, 32.0),   # 11 village lane deep
	Vector3(2.5, 0.1, 38.0), # 12 temple approach bend
	Vector3(-10.5, 0.5, -7.2), # 13 pump house / hatch approach
	Vector3(-9.6, 0.5, -3.4),  # 14 shop interior — the south aisle past the counter
]
var _wedges := [[0,1],[1,2],[2,3],[2,4],[3,5],[4,6],[6,5],[3,7],[7,5],[6,2],[0,8],[8,9],[9,10],[10,11],[11,12],[1,8],[6,13],[5,13],[4,14]]
var _wvalid := {}

func _edge_clear(a: Vector3, b: Vector3) -> bool:
	var key := str(a) + "|" + str(b)
	if _wvalid.has(key):
		return _wvalid[key]
	if not is_inside_tree():
		return true
	var space := get_world_3d().direct_space_state
	var clear := true
	# capsule-width validation: a zero-width ray threads BETWEEN stall posts and
	# table corners, so the router declared beelines clear that a body cannot walk.
	# three parallel rays at shoulder width — center plus ±0.3m perpendicular.
	var dir := Vector3(b.x - a.x, 0, b.z - a.z)
	var perp := Vector3.ZERO
	if dir.length() > 0.01:
		var dn := dir.normalized()
		perp = Vector3(-dn.z, 0, dn.x) * 0.3
	for h in [0.55, 1.2]:
		for off in [Vector3.ZERO, perp, -perp]:
			var qa := Vector3(a.x + off.x, h, a.z + off.z)
			var qb := Vector3(b.x + off.x, h, b.z + off.z)
			var q := PhysicsRayQueryParameters3D.create(qa, qb, 1)
			if not space.intersect_ray(q).is_empty():
				clear = false
				break
		if not clear:
			break
	_wvalid[key] = clear
	return _wvalid[key]

func _nearest_node(pos: Vector3) -> int:
	var best := 0
	var bd := INF
	for i in _wnodes.size():
		var d := Vector2(_wnodes[i].x - pos.x, _wnodes[i].z - pos.z).length()
		if d < bd:
			bd = d
			best = i
	return best

var _cached_route_pos := Vector3(9999, 0, 9999)
var _cached_route_target := Vector3(9999, 0, 9999)
var _cached_route: Array = []

func _route_path(player_pos: Vector3, target: Vector3) -> Array:
	if not _cached_route.is_empty() and Vector2(player_pos.x - _cached_route_pos.x, player_pos.z - _cached_route_pos.z).length() < 0.65 and Vector2(target.x - _cached_route_target.x, target.z - _cached_route_target.z).length() < 0.35:
		return _cached_route
	_cached_route_pos = player_pos
	_cached_route_target = target
	var flat_target := Vector3(target.x, 0.5, target.z)
	var start := _nearest_node(player_pos)
	var goal := _nearest_node(flat_target)
	if _edge_clear(Vector3(player_pos.x, 0.5, player_pos.z), flat_target) or start == goal:
		_cached_route = [target]
		return _cached_route
	var prev := {start: -1}
	var queue := [start]
	var found := false
	while not queue.is_empty() and not found:
		var cur: int = queue.pop_front()
		if cur == goal:
			found = true
			break
		for e in _wedges:
			var nb := -1
			if e[0] == cur: nb = e[1]
			elif e[1] == cur: nb = e[0]
			if nb >= 0 and not prev.has(nb) and _edge_clear(_wnodes[cur], _wnodes[nb]):
				prev[nb] = cur
				queue.append(nb)
	if not found and not prev.has(goal):
		return [target]
	var chain: Array = []
	var node := goal
	while node != start and prev.get(node, -1) != -1:
		chain.push_front(node)
		node = prev[node]
	if chain.is_empty():
		return [target]
	# player-leg validation mirrors _route_next: blocked first hop falls back to
	# the nearest spine node unless the player already stands on it
	var first: Vector3 = _wnodes[chain[0]]
	if not _edge_clear(Vector3(player_pos.x, 0.5, player_pos.z), first):
		var spine: Vector3 = _wnodes[start]
		if Vector2(spine.x - player_pos.x, spine.z - player_pos.z).length() < 1.6:
			pass
		elif _edge_clear(Vector3(player_pos.x, 0.5, player_pos.z), spine):
			chain.push_front(start)
		else:
			return [target]
	# hop-skip: drop leading nodes the player already stands on
	while chain.size() > 0 and Vector2(_wnodes[chain[0]].x - player_pos.x, _wnodes[chain[0]].z - player_pos.z).length() < 1.4:
		chain.pop_front()
	var out: Array = []
	for n in chain:
		out.append(_wnodes[n])
	out.append(target)
	return out

func _route_next(player_pos: Vector3, target: Vector3) -> Vector3:
	# BFS over validated edges; returns the next waypoint to walk toward, or the
	# target itself when direct line is clear or no route helps
	var flat_target := Vector3(target.x, 0.5, target.z)
	if _edge_clear(Vector3(player_pos.x, 0.5, player_pos.z), flat_target):
		return target
	var start := _nearest_node(player_pos)
	var goal := _nearest_node(flat_target)
	if start == goal:
		return target
	# BFS
	var prev := {start: -1}
	var queue := [start]
	var found := false
	while not queue.is_empty() and not found:
		var cur: int = queue.pop_front()
		if cur == goal:
			found = true
			break
		for e in _wedges:
			var nb := -1
			if e[0] == cur: nb = e[1]
			elif e[1] == cur: nb = e[0]
			if nb >= 0 and not prev.has(nb) and _edge_clear(_wnodes[cur], _wnodes[nb]):
				prev[nb] = cur
				queue.append(nb)
	if not found and not prev.has(goal):
		return target
	# walk back from goal to the first hop after start
	var node := goal
	while prev.get(node, -1) != start and prev.get(node, -1) != -1:
		node = prev[node]
	if prev.get(node, -1) == -1:
		return target
	var wp: Vector3 = _wnodes[node]
	# the leg from the player to the first hop is not part of any validated edge —
	# a player inside the stall maze gets guided THROUGH the tables to reach the
	# corridor. when that leg is blocked, fall back to the nearest spine node so
	# the beacon at least pulls toward open walking ground.
	if not _edge_clear(Vector3(player_pos.x, 0.5, player_pos.z), wp):
		var spine: Vector3 = _wnodes[start]
		# already standing on the spine node: falling back to it kills the beacon
		# entirely (the guide hides inside 1.35m) — dead guidance strands the player
		# worse than a slightly corner-cutting hop does
		if Vector2(spine.x - player_pos.x, spine.z - player_pos.z).length() < 1.6:
			return wp
		if not _edge_clear(Vector3(player_pos.x, 0.5, player_pos.z), spine):
			return target
		return spine
	# skip the hop when already on top of it — chain forward
	if Vector2(wp.x - player_pos.x, wp.z - player_pos.z).length() < 1.4:
		if node == goal:
			return target
		var nxt := goal
		while prev.get(nxt, -1) != node and prev.get(nxt, -1) != -1:
			nxt = prev[nxt]
		if prev.get(nxt, -1) != -1:
			return _wnodes[nxt]
		return target
	return wp

func _in_shop(pos: Vector3) -> bool:
	# mali's grocery interior volume (world-space, measured from the authored marks)
	return pos.x < -8.3 and pos.x > -16.5 and pos.z < -0.3 and pos.z > -5.3

func _ensure_crumbs() -> void:
	if not _crumbs.is_empty() or get_parent() == null:
		return
	# wayfinding crumbs: small ground-lit markers stepping from the player toward
	# the target — direction alone leaves first-time players guessing at fences
	for i in 18:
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
	# walk the routed polyline at fixed arc-length intervals: the trail bends
	# through the validated corridor exactly as the player should walk it
	var pts: Array = [Vector3(player_pos.x, 0, player_pos.z)]
	if _path.is_empty():
		pts.append(Vector3(_target.x, 0, _target.z))
	else:
		for w in _path:
			pts.append(Vector3(w.x, 0, w.z))
	var total := 0.0
	var seglens: Array = []
	for pi in range(pts.size() - 1):
		var sl: float = (pts[pi + 1] - pts[pi]).length()
		seglens.append(sl)
		total += sl
	var step := 1.55
	var t := Time.get_ticks_msec() * 0.001
	var space := get_world_3d().direct_space_state if is_inside_tree() else null
	for i in _crumbs.size():
		var c: MeshInstance3D = _crumbs[i]
		var along := step * (i + 1)
		if along >= total - 0.6 or total < 2.2:
			c.visible = false
			continue
		# locate the segment at this arc length
		var acc := 0.0
		var pos := Vector3(pts[0].x, 0, pts[0].z)
		for pi in range(seglens.size()):
			var sl: float = seglens[pi]
			if sl <= 0.001:
				continue
			if along <= acc + sl:
				var frac := (along - acc) / sl
				var p2: Vector3 = pts[pi].lerp(pts[pi + 1], frac)
				pos = Vector3(p2.x, 0, p2.z)
				break
			acc += sl
		var ground_y := player_pos.y
		if space != null:
			var q := PhysicsRayQueryParameters3D.create(Vector3(pos.x, player_pos.y + 1.2, pos.z), Vector3(pos.x, player_pos.y - 1.6, pos.z), 1)
			var hit: Dictionary = space.intersect_ray(q)
			if hit.is_empty():
				c.visible = false
				continue
			ground_y = (hit["position"] as Vector3).y
		c.global_position = Vector3(pos.x, ground_y + 0.38 + sin(t * 2.2 + i * 0.8) * 0.06, pos.z)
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
		else:
			# both inside: the counter splits the interior — route the deep-west targets
			# (hatch corner) through the south aisle entry instead of straight lines
			# that drag crumbs across the counter top.
			var aisle := Vector3(-9.5, 0.0, -4.5)
			if _target.x < -10.4 and player_pos.x > -9.8 and player_pos.distance_to(aisle) > 1.2:
				_target = aisle
	if not _in_shop(player_pos) and not _in_shop(_target):
		_path = _route_path(player_pos, _target)
		_target = _path[0]
	else:
		_path = [_target]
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
	# first activation: teach the wayfinding language once — a diamond in the air,
	# an arrow at the screen bottom, green lights on the ground. players who had to
	# infer all three unaided read them as decoration and wandered the pier instead.
	var host := get_parent()
	if host != null and not modal and not host.has_meta("guide_taught") and host.get("ui") != null:
		host.set_meta("guide_taught", true)
		if host.has_method("t"):
			host.ui.say(host.t("ตามแสงสีเขียวบนพื้นกับเข็มล่างจอไป มันชี้ทางที่เดินได้จริง","Follow the green lights on the ground and the arrow at the bottom of the screen — they mark a path you can actually walk."))
	_update_crumbs(player_pos, dt)
	global_position = Vector3(_target.x, 0, _target.z)
	# gentle breathing bob on the diamond; the beacon pillar breathes too —
	# a static faint pillar blends into rain, a pulsing one reads as intentional
	diamond.position.y = 1.9 + sin(Time.get_ticks_msec() * 0.0022) * 0.12
	diamond.rotation.y += dt * 1.4
	var bm := beacon.material_override as StandardMaterial3D
	if bm != null:
		# close-range fade: a full-strength pillar inside the shop doorway blinds the
		# exact moment the player needs to read the interior
		var near: float = clampf((Vector2(_target.x - player_pos.x, _target.z - player_pos.z).length() - 2.5) / 4.0, 0.25, 1.0)
		bm.albedo_color.a = (0.26 + 0.12 * (0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.0035))) * near
	# HUD arrow: rotate to face target direction relative to camera
	var ang := atan2(flat.x, flat.z) - cam_yaw
	# arrow zero points up(-y); convert world bearing to screen rotation
	arrow.rotation = -ang + PI
	var vp := _ui_root.get_viewport_rect().size
	var top_y: float = 58.0 if (vp.y <= 450.0) else 66.0
	arrow.position = Vector2(vp.x * 0.5 - 18.0, top_y)
	arrow.visible = true
	# fade arrow as you close in
	arrow.modulate.a = clampf(dist / 6.0, 0.25, 0.9)
	dist_label.text = "%d m" % int(round(dist))
	dist_label.position = Vector2(vp.x * 0.5 - 4.0, top_y - 9.0)
	dist_label.visible = true
