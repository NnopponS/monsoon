class_name PartyAI
extends RefCounted
## Tactical Companion AI for MONSOON (Phase 9).
## Features 3-whisker obstacle steering, stuck-recovery breadcrumbs, throttled
## 0.12s elevation climbing, camera-cone clearance, strict -Z facing, and
## autonomous role behaviors for Khim (medic/bell), Aom (lantern/spotter/warning),
## and Ek (intercept/pipe-clang/doorway watch).

var _follower_meshes: Dictionary = {}
var _follower_anims: Dictionary = {}
var _y_clock: Dictionary = {}
var _y_target: Dictionary = {}
var _stuck_t: Dictionary = {}
var _stuck_anchor: Dictionary = {}
var _states: Dictionary = {"khim": "follow", "aom": "follow", "ek": "follow"}

var _khim_heal_cd := 0.0
var _khim_bell_cd := 0.0
var _aom_spot_cd := 0.0
var _aom_warn_cd := 0.0
var _ek_clang_cd := 0.0
var _aom_lamp: OmniLight3D = null
var _shaken_t: Dictionary = {"khim": 0.0, "aom": 0.0, "ek": 0.0}


func clear_panic() -> void:
	for k in _shaken_t:
		_shaken_t[k] = 0.0
		if str(_states.get(k, "")) == "shaken":
			_states[k] = "follow"


func state_label(mid: String, th: bool) -> String:
	var st: String = str(_states.get(mid, "follow"))
	match st:
		"shaken": return "ตื่นตระหนก" if th else "SHAKEN"
		"healing": return "รักษา" if th else "HEAL"
		"peeling": return "ตีระฆัง" if th else "BELL"
		"warding": return "ชะลอเงา" if th else "WARD"
		"spotting": return "ชี้ของ" if th else "LOOT"
		"warning": return "ระวังหลัง" if th else "WARN"
		"intercepting": return "กันหน้า" if th else "GUARD"
		"watching": return "เฝ้าประตู" if th else "WATCH"
		"hold": return "รอจุดนี้" if th else "HOLD"
		"defend": return "คุ้มกัน" if th else "DEF"
		"attack": return "ล่อเงา" if th else "ENG"
		"retreat": return "ถอย" if th else "FALL"
		_: return "ตามมา" if th else "FOLLOW"


func _is_inside_house(host) -> bool:
	if host == null or host.p == null:
		return false
	var gp: Vector3 = host.p.global_position
	# Inside Mali's shop or elevated stilt-house interior floor (~1.7m above ground)
	if gp.x < -8.3 and gp.x > -16.5 and gp.z < -0.3 and gp.z > -5.3:
		return true
	var cps: Array = host.world.get_meta("climb_points", []) if host.world != null else []
	for cp in cps:
		if cp is Dictionary and cp.has("in"):
			var ip: Vector3 = cp["in"]
			if absf(gp.y - ip.y) < 0.85 and Vector2(gp.x - ip.x, gp.z - ip.z).length() < 3.0:
				return true
	return false


func _steer_whiskers(space: PhysicsDirectSpaceState3D, origin: Vector3, dir: Vector3) -> Vector3:
	if space == null or dir.length_squared() < 0.01:
		return dir
	var w_orig := origin + Vector3(0.0, 0.85, 0.0)
	var fwd := dir.normalized()
	var left := fwd.rotated(Vector3.UP, deg_to_rad(32.0))
	var right := fwd.rotated(Vector3.UP, deg_to_rad(-32.0))
	var h_f := space.intersect_ray(PhysicsRayQueryParameters3D.create(w_orig, w_orig + fwd * 0.85, 1))
	if h_f.is_empty():
		return fwd
	var h_l := space.intersect_ray(PhysicsRayQueryParameters3D.create(w_orig, w_orig + left * 0.75, 1))
	var h_r := space.intersect_ray(PhysicsRayQueryParameters3D.create(w_orig, w_orig + right * 0.75, 1))
	if h_l.is_empty() and not h_r.is_empty():
		return left
	if h_r.is_empty() and not h_l.is_empty():
		return right
	if h_l.is_empty() and h_r.is_empty():
		var wn: Vector3 = h_f["normal"]
		wn.y = 0.0
		if wn.length_squared() > 0.01:
			var tang := Vector3(-wn.z, 0.0, wn.x).normalized()
			return left if tang.dot(left) >= tang.dot(right) else right
		return left
	var wn2: Vector3 = h_f["normal"]
	wn2.y = 0.0
	if wn2.length_squared() > 0.01:
		wn2 = wn2.normalized()
		var tang2 := Vector3(-wn2.z, 0.0, wn2.x)
		if tang2.dot(fwd) < 0.0:
			tang2 = -tang2
		return (tang2 * 0.82 + wn2 * 0.42).normalized()
	return fwd


func _push_ghost(host, node: Node3D, away_vec: Vector3, power: float, dur: float) -> void:
	if away_vec.length_squared() < 0.01:
		return
	node.set_meta("knock_vel", away_vec.normalized() * power)
	node.set_meta("knock_t", dur)
	if node not in host._knockback_targets:
		host._knockback_targets.append(node)


func _find_spot_target(host) -> Dictionary:
	if host == null or host.p == null or host.rpg == null:
		return {}
	var best_d := 11.0
	var best_k := ""
	var best_p := Vector3.ZERO
	var best_kind := ""
	for mk in host.marks:
		var ks := str(mk)
		var kind := ""
		if ks.begins_with("stash_") and not host.rpg.looted_stashes.has(ks):
			kind = "stash"
		elif ks.begins_with("lore_") and not host.rpg.lore_found.has(ks):
			kind = "lore"
		elif ks.begins_with("lamp_gen_") and not host.rpg.lit_beacons.has(ks):
			kind = "beacon"
		if kind == "":
			continue
		var n := host.marks[mk] as Node3D
		if n == null or not is_instance_valid(n):
			continue
		var d: float = n.global_position.distance_to(host.p.global_position)
		if d < best_d:
			best_d = d
			best_k = ks
			best_p = n.global_position
			best_kind = kind
	if best_k == "":
		return {}
	return {"id": best_k, "pos": best_p, "kind": best_kind, "dist": best_d}


func tick(host, dt: float) -> void:
	if host == null or host.p == null:
		return
	_khim_heal_cd = maxf(0.0, _khim_heal_cd - dt)
	_khim_bell_cd = maxf(0.0, _khim_bell_cd - dt)
	_aom_spot_cd = maxf(0.0, _aom_spot_cd - dt)
	_aom_warn_cd = maxf(0.0, _aom_warn_cd - dt)
	_ek_clang_cd = maxf(0.0, _ek_clang_cd - dt)
	if host.get("_ek_taunt_cd") != null:
		_ek_clang_cd = minf(_ek_clang_cd, maxf(0.0, float(host._ek_taunt_cd) - dt))
		host._ek_taunt_cd = _ek_clang_cd

	# Keep camera-proximity transparency fade active in all modes
	for fk in ["party_khim", "party_aom", "party_ek"]:
		if not host.actors.has(fk) or not is_instance_valid(host.actors[fk]):
			continue
		var fol: Node3D = host.actors[fk]
		if not _follower_meshes.has(fk):
			_follower_meshes[fk] = fol.find_children("*", "MeshInstance3D", true, false)
		if not _follower_anims.has(fk):
			_follower_anims[fk] = fol.find_child("AnimationPlayer", true, false)
		var campos: Vector3 = host.p.cam.global_position if is_instance_valid(host.p.cam) else host.p.global_position
		var fd: float = fol.global_position.distance_to(campos)
		var target_t: float = clampf(1.0 - (fd - 1.7) / 1.9, 0.0, 1.0) * 0.94
		var cur: float = lerpf(float(fol.get_meta("fade_t", 0.0)), target_t, minf(1.0, dt * 9.0))
		fol.set_meta("fade_t", cur)
		for fmi in (_follower_meshes[fk] as Array):
			if is_instance_valid(fmi):
				(fmi as MeshInstance3D).transparency = cur

	if host.canon != null or host.inv.stage in ["entry", "fight", "rally"] or host.ui.modal:
		return

	if host.boat_riding or host.moto_riding:
		var seats := {"party_khim": Vector3(-0.45, 0, 0.55), "party_aom": Vector3(0.45, 0, 0.75), "party_ek": Vector3(0, 0, 1.15)}
		for fk2 in seats:
			if not host.actors.has(fk2) or not is_instance_valid(host.actors[fk2]):
				continue
			var fol2: Node3D = host.actors[fk2]
			var off: Vector3 = seats[fk2]
			var yaw: float = host.p.rotation.y
			var rot := Vector3(off.x * cos(yaw) + off.z * sin(yaw), 0, -off.x * sin(yaw) + off.z * cos(yaw))
			fol2.global_position = host.p.global_position + rot + Vector3(0, -0.1, 0)
			fol2.rotation.y = yaw
			var ap_r: AnimationPlayer = _follower_anims.get(fk2, null) as AnimationPlayer
			if ap_r and ap_r.has_animation("Idle_Breathe") and ap_r.current_animation != "Idle_Breathe":
				ap_r.play("Idle_Breathe", 0.28)
		return

	var trail: Array = host.get_meta("party_trail", [])
	if trail.is_empty() or (trail[-1] as Vector3).distance_to(host.p.global_position) > 0.35:
		trail.append(host.p.global_position)
		if trail.size() > 240:
			trail.pop_front()
		host.set_meta("party_trail", trail)

	var order: String = str(host.order_mode)
	var base_state := order if order in ["hold", "defend", "attack", "retreat"] else "follow"
	_states["khim"] = base_state
	_states["aom"] = base_state
	_states["ek"] = base_state

	var ghost: Node3D = host.actors.get("ghost", null) as Node3D
	var ghost_vis: bool = is_instance_valid(ghost) and ghost.visible
	var pfwd := Vector3(sin(host.p.yaw), 0.0, cos(host.p.yaw)) * -1.0
	var ghost_dist: float = ghost.global_position.distance_to(host.p.global_position) if ghost_vis else 999.0
	var ghost_in_front := false
	if ghost_vis:
		var to_g_flat: Vector3 = ghost.global_position - host.p.global_position
		to_g_flat.y = 0.0
		ghost_in_front = to_g_flat.length() > 0.05 and pfwd.dot(to_g_flat.normalized()) > 0.45

	var gaps := {"party_khim": 2.3, "party_aom": 3.4, "party_ek": 4.5}
	if host.hidden_in != "":
		gaps = {"party_khim": 4.5, "party_aom": 6.0, "party_ek": 7.5}
	elif host.p.global_position.x < -8.3 and host.p.global_position.x > -16.5 and host.p.global_position.z < -0.3 and host.p.global_position.z > -5.3:
		gaps = {"party_khim": 3.4, "party_aom": 5.0, "party_ek": 6.6}
	elif order == "defend":
		gaps = {"party_khim": 0.9, "party_aom": 1.3, "party_ek": 1.7}
	elif order == "attack":
		gaps = {"party_khim": 1.1, "party_aom": 1.5, "party_ek": 1.9}
	elif order == "heal":
		gaps = {"party_khim": 1.5, "party_aom": 3.2, "party_ek": 4.2}
		if not host.downed and host.hp < host.hp_max * 0.75:
			host.hp = minf(host.hp_max * 0.75, host.hp + 2.8 * dt)
	elif order == "investigate":
		gaps = {"party_khim": 2.5, "party_aom": 1.8, "party_ek": 3.8}
	elif order == "retreat":
		gaps = {"party_khim": 3.2, "party_aom": 4.2, "party_ek": 5.2}

	for sk_k in _shaken_t:
		if float(_shaken_t[sk_k]) > 0.0:
			_shaken_t[sk_k] = maxf(0.0, float(_shaken_t[sk_k]) - dt)
	var near_beacon := false
	if host.open_world != null and host.rpg != null:
		for bid_p in host.rpg.lit_beacons:
			var bnode_p: Node3D = host.open_world._beacon_nodes.get(bid_p, null) as Node3D
			if is_instance_valid(bnode_p) and bnode_p.global_position.distance_to(host.p.global_position) <= 9.0:
				near_beacon = true
				break
	if near_beacon:
		clear_panic()
	elif host.horror != null and float(host.horror.dread) >= 0.78 and order != "defend":
		for sk_k2 in _shaken_t:
			if float(_shaken_t[sk_k2]) <= 0.0 and randf() < dt * 0.25:
				_shaken_t[sk_k2] = 8.5

	var inside_alone: bool = _is_inside_house(host) or host.p.global_position.y < -1.2

	# --- Autonomous tactical behaviors (active whenever not explicitly Holding) ---
	if order != "hold":
		# 1. KHIM: Auto-heal (<60% HP) & Bell-peel looming/rushing ghost
		if host.actors.has("party_khim") and is_instance_valid(host.actors["party_khim"]):
			if float(_shaken_t["khim"]) > 0.0:
				_states["khim"] = "shaken"
			elif not inside_alone:
				var kh: Node3D = host.actors["party_khim"]
				if not host.downed and float(host.hp) < float(host.hp_max) * 0.60 and _khim_heal_cd <= 0.0:
					_khim_heal_cd = 28.0
					_states["khim"] = "healing"
					host.hp = minf(float(host.hp_max), float(host.hp) + 18.0)
					if host.ambience and host.ambience.has_method("play_sfx"):
						host.ambience.play_sfx("res://assets/audio/ward_chime.ogg", -11.0, 0.04, 0.06)
					host.ui.say(host.t("ขิม: “อย่าฝืนนะ เดี๋ยวฉันทำแผลให้!” (+18 HP)", "Khim: \"Hold still — patching you up!\" (+18 HP)"))
				elif ghost_vis and _khim_bell_cd <= 0.0 and (host.rush_state in [1, 2] or (ghost_dist < 4.5 and not ghost_in_front)):
					_khim_bell_cd = 14.0
					_states["khim"] = "peeling"
					var push_dir: Vector3 = ghost.global_position - kh.global_position
					push_dir.y = 0.0
					ghost.global_position += push_dir.normalized() * 2.8 if push_dir.length_squared() > 0.01 else Vector3.BACK * 2.8
					_push_ghost(host, ghost, push_dir, 4.2, 0.28)
					host.rush_state = 0
					host.rush_clock = maxf(float(host.rush_clock), 10.0)
					if host.ambience and host.ambience.has_method("play_sfx"):
						host.ambience.play_sfx("res://assets/audio/ward_chime.ogg", -5.0, 0.05, 0.08)
					host.ui.say(host.t("ขิมสั่นกระดิ่งขัดจังหวะเงาร้ายให้!", "Khim rings her brass bell, peeling the ghost back!"))

		# 2. AOM: Lantern slow aura (5.5m), stash/lore/beacon spotter (11m), rear-threat warning
		if host.actors.has("party_aom") and is_instance_valid(host.actors["party_aom"]):
			var ao: Node3D = host.actors["party_aom"]
			if _aom_lamp == null or not is_instance_valid(_aom_lamp):
				_aom_lamp = ao.find_child("aom_lantern_light", true, false) as OmniLight3D
			var aom_warding := false
			if float(_shaken_t["aom"]) > 0.0:
				_states["aom"] = "shaken"
			elif not inside_alone:
				if ghost_vis and ghost.global_position.distance_to(ao.global_position) <= 5.5:
					aom_warding = true
					_states["aom"] = "warding"
					ghost.set_meta("aom_slow_t", 0.35)
					if host.rush_state == 2:
						ghost.global_position += (ghost.global_position - ao.global_position).normalized() * 1.4 * dt
				if ghost_vis and ghost_dist < 10.0 and _aom_warn_cd <= 0.0:
					var tg: Vector3 = ghost.global_position - host.p.global_position
					tg.y = 0.0
					if tg.length() > 0.2 and pfwd.dot(tg.normalized()) < -0.2:
						_aom_warn_cd = 16.0
						_states["aom"] = "warning"
						host.ui.say(host.t("อ้อม: “ระวังข้างหลัง! เงามันตามมา!”", "Aom: \"Behind you! The shadow is closing in!\""))
			if _aom_lamp != null:
				_aom_lamp.light_energy = 2.6 if (aom_warding or order == "investigate") else (1.1 if float(_shaken_t["aom"]) > 0.0 else 1.7)

		# 3. EK: Intercept & pipe-clang knockback, or doorway watch when Ton enters a house/chamber
		if host.actors.has("party_ek") and is_instance_valid(host.actors["party_ek"]):
			if float(_shaken_t["ek"]) > 0.0:
				_states["ek"] = "shaken"
			elif inside_alone:
				_states["ek"] = "watching"
			else:
				var ek: Node3D = host.actors["party_ek"]
				var ek_atk: bool = (order == "attack" and ghost_dist < 7.5 and ghost_dist > 1.2)
				if ghost_vis and _ek_clang_cd <= 0.0 and (ek_atk or host.rush_state == 2 or (ghost_dist < 4.8 and not ghost_in_front)):
					_ek_clang_cd = 6.0 if order == "attack" else 13.0
					if host.get("_ek_taunt_cd") != null:
						host._ek_taunt_cd = _ek_clang_cd
					_states["ek"] = "intercepting"
					var ek_away: Vector3 = ghost.global_position - ek.global_position
					ek_away.y = 0.0
					_push_ghost(host, ghost, ek_away, 5.2, 0.32)
					if host.rush_state == 2:
						host.rush_state = 0
						host.rush_clock = maxf(float(host.rush_clock), 12.0)
					if host.ambience and host.ambience.has_method("play_sfx"):
						host.ambience.play_sfx("res://assets/audio/pipe_clang.ogg", -6.0, 0.07, 0.06)
					host.ui.say(host.t("เอก: “ถอยไปต้น ทางนี้ฉันกันเอง!” (เอกฟาดท่อขวางทาง)", "Ek clangs his pipe between you and the ghost!"))
				elif ghost_vis and ghost_dist < 8.0:
					_states["ek"] = "intercepting"
		if inside_alone:
			for m_in in ["khim", "aom", "ek"]:
				if str(_states[m_in]) != "shaken":
					_states[m_in] = "watching"

	var space: PhysicsDirectSpaceState3D = host.get_world_3d().direct_space_state if host.is_inside_tree() else null
	var spot_info: Dictionary = _find_spot_target(host) if (order != "hold" and not inside_alone) else {}
	if not spot_info.is_empty() and _states["aom"] == base_state and _aom_spot_cd <= 0.0:
		_aom_spot_cd = 20.0
		_states["aom"] = "spotting"
		var sk: String = str(spot_info["kind"])
		var msg_th := "อ้อมชี้ไปทางกล่องของซ่อนใกล้ ๆ" if sk == "stash" else ("อ้อมพบบันทึกเก่าอยู่ใกล้ ๆ" if sk == "lore" else "อ้อม: “เสาไฟกันภัยอยู่ตรงนั้น!”")
		var msg_en := "Aom spots a hidden stash nearby." if sk == "stash" else ("Aom spots an unread field note nearby." if sk == "lore" else "Aom: \"There's a floodlight beacon right there!\"")
		host.ui.say(host.t(msg_th, msg_en))

	for k in gaps:
		if not host.actors.has(k):
			continue
		var a: Node3D = host.actors[k]
		if not a.is_inside_tree():
			continue
		if a.get_meta("order", "follow") == "hold" or order == "hold":
			continue
		# Alone-indoors horror beat: keep companions outside houses and underground chambers
		if inside_alone:
			a.set_meta("is_moving", false)
			var ap_w: AnimationPlayer = _follower_anims.get(k, null) as AnimationPlayer
			if ap_w and ap_w.has_animation("Idle_Breathe") and ap_w.current_animation != "Idle_Breathe":
				ap_w.play("Idle_Breathe", 0.28)
			continue
		var target: Vector3 = host.p.global_position
		var need: float = gaps[k]
		var acc := 0.0
		var prev: Vector3 = host.p.global_position
		var found := false
		for i in range(trail.size() - 1, -1, -1):
			var pt: Vector3 = trail[i]
			acc += prev.distance_to(pt)
			prev = pt
			if acc >= need:
				target = pt
				found = true
				break
		if not found and trail.size() > 0:
			target = trail[0]

		# Role-specific destination adjustments
		if k == "party_aom" and not spot_info.is_empty() and (order == "investigate" or float(spot_info["dist"]) < 8.5):
			var toward_s: Vector3 = (spot_info["pos"] as Vector3) - host.p.global_position
			toward_s.y = 0.0
			if toward_s.length() > 0.4:
				target = host.p.global_position + toward_s.normalized() * minf(2.6, toward_s.length() * 0.55)
		elif k == "party_ek" and ghost_vis and ghost_dist < 8.0:
			# Step between Ton and the ghost
			target = host.p.global_position.lerp(ghost.global_position, 0.42)
		elif k == "party_ek" and _states["ek"] == "watching" and trail.size() > 3:
			# Hold near doorway/porch behind Ton
			var bi: int = maxi(0, trail.size() - 4)
			target = trail[bi]
		elif k == "party_khim" and _states["khim"] == "healing":
			target = host.p.global_position - pfwd * 1.35

		var flank := {"party_khim": 0.62, "party_aom": -0.62, "party_ek": 1.05}
		var tdir: Vector3 = host.p.global_position - target
		tdir.y = 0.0
		if tdir.length() > 0.1:
			var perp := Vector3(-tdir.z, 0.0, tdir.x).normalized()
			target += perp * float(flank.get(k, 0.6))

		# Camera-cone clear so companions never stand right in Ton's eyes
		if pfwd.length() > 0.01:
			var rel: Vector3 = a.global_position - host.p.global_position
			rel.y = 0.0
			var rl := rel.length()
			if rl > 0.3 and rl < 4.5:
				var ahead := pfwd.dot(rel / rl)
				if ahead > 0.22:
					var side := Vector3(-pfwd.z, 0.0, pfwd.x)
					var ssign := 1.0 if side.dot(rel) >= 0.0 else -1.0
					target = a.global_position + side * ssign * (ahead * 2.6 + 1.1)

		target.y = a.global_position.y
		var d: float = a.global_position.distance_to(target)
		if d > 9.0:
			a.global_position = target
			a.set_meta("is_moving", false)
			_stuck_t[k] = 0.0
			continue

		var was_moving: bool = bool(a.get_meta("is_moving", false))
		var should_move: bool = (d > 0.22) if was_moving else (d > 0.42)
		if should_move:
			a.set_meta("is_moving", true)
			# Stuck detection & off-camera trail breadcrumb recovery
			var st_anchor: Vector3 = _stuck_anchor.get(k, a.global_position)
			var st_time: float = float(_stuck_t.get(k, 0.0)) + dt
			if st_anchor.distance_to(a.global_position) > 0.30:
				_stuck_anchor[k] = a.global_position
				_stuck_t[k] = 0.0
			elif st_time >= 1.6:
				_stuck_t[k] = 0.0
				_stuck_anchor[k] = a.global_position
				if not trail.is_empty():
					var snap_pt: Vector3 = trail[maxi(0, trail.size() - 3)]
					var rel_cam: Vector3 = snap_pt - host.p.global_position
					if pfwd.dot(rel_cam) < 0.2:
						a.global_position = snap_pt
						continue
			else:
				_stuck_t[k] = st_time

			var flat := Vector3(target.x - a.global_position.x, 0.0, target.z - a.global_position.z)
			var dist := flat.length()
			if dist < 0.04:
				continue
			var dir := flat / dist
			# Separation between companions
			for k2 in gaps:
				if k2 == k or not host.actors.has(k2):
					continue
				var o: Node3D = host.actors[k2]
				if not o.is_inside_tree():
					continue
				var away := Vector3(a.global_position.x - o.global_position.x, 0.0, a.global_position.z - o.global_position.z)
				var od := away.length()
				if od < 0.72 and od > 0.001:
					dir = (dir + away.normalized() * (0.72 - od) * 2.2).normalized()
			# Camera push-away & player buffer
			var cam3d: Camera3D = host.view_cam if (host.view_cam and host.view_cam.current) else (host.p.cam if host.p else null)
			if cam3d:
				var ca := Vector3(a.global_position.x - cam3d.global_position.x, 0.0, a.global_position.z - cam3d.global_position.z)
				var cad := ca.length()
				if cad < 2.1 and cad > 0.001:
					dir = (dir + ca.normalized() * (2.1 - cad) * 3.4).normalized()
			var pa := Vector3(a.global_position.x - host.p.global_position.x, 0.0, a.global_position.z - host.p.global_position.z)
			var pad := pa.length()
			if pad < 1.3 and pad > 0.001:
				dir = (dir + pa.normalized() * (1.3 - pad) * 2.6).normalized()
			var clear_r := 2.4 if host.inv.stage not in ["listen", "act3"] else 3.0
			var cone_dot := 0.25 if host.inv.stage not in ["listen", "act3"] else 0.05
			if pa.length() < clear_r and pa.length() > 0.01 and pfwd.dot(pa.normalized()) > cone_dot:
				var side2 := Vector3(-pfwd.z, 0.0, pfwd.x)
				if side2.dot(pa) < 0.0:
					side2 = -side2
				dir = (dir + (side2 - pfwd * 0.6).normalized() * 1.7).normalized()

			# 3-whisker obstacle steering
			dir = _steer_whiskers(space, a.global_position, dir)
			var speed := clampf(dist * 3.0, 0.9, 5.6)
			a.global_position += dir * speed * dt

			# Throttled 0.12s ground-ray elevation climb onto hills, ramps, stairs, bridges
			var yc: float = float(_y_clock.get(k, 0.0)) - dt
			if yc <= 0.0 and space != null:
				_y_clock[k] = 0.12
				var gq := PhysicsRayQueryParameters3D.create(
					Vector3(a.global_position.x, a.global_position.y + 1.8, a.global_position.z),
					Vector3(a.global_position.x, a.global_position.y - 2.5, a.global_position.z),
					1
				)
				var gh := space.intersect_ray(gq)
				if not gh.is_empty():
					_y_target[k] = (gh["position"] as Vector3).y
			else:
				_y_clock[k] = yc
			if _y_target.has(k):
				a.global_position.y = lerpf(a.global_position.y, float(_y_target[k]), minf(1.0, dt * 8.5))

			# Strict -Z facing along movement direction
			a.rotation.y = lerp_angle(a.rotation.y, atan2(-dir.x, -dir.z), minf(1.0, dt * 10.0))
			var ap: AnimationPlayer = _follower_anims.get(k, null) as AnimationPlayer
			if ap and ap.has_animation("Walk"):
				if ap.current_animation != "Walk":
					ap.play("Walk", 0.22)
				ap.speed_scale = clampf(speed / 1.35, 0.55, 1.95)
		else:
			a.set_meta("is_moving", false)
			_stuck_t[k] = 0.0
			var to_p: Vector3 = host.p.global_position - a.global_position
			to_p.y = 0.0
			if to_p.length() > 0.3 and to_p.length() < 4.5:
				a.rotation.y = lerp_angle(a.rotation.y, atan2(-to_p.x, -to_p.z), minf(1.0, dt * 4.5))
			var ap2: AnimationPlayer = _follower_anims.get(k, null) as AnimationPlayer
			if ap2 and ap2.has_animation("Idle_Breathe"):
				if ap2.current_animation != "Idle_Breathe":
					ap2.play("Idle_Breathe", 0.28)
				ap2.speed_scale = 1.0
