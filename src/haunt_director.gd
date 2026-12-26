class_name HauntDirector
extends Node
## Multi-Ghost Territory Haunting Director (Phase 10).
## Brings all 10 Thai folklore spirits to life across Chapters 1-4 and expansion zones,
## with terrain ground-snapping, Expose -> Stagger -> Banish stability combat,
## G03 decoy traps, G05 Krahang storm swoops, G06 Phi Am sleep paralysis,
## lightning silhouettes, active incense decoys, and Ch4 ceremonial lantern bowls.

const GHOST_DIR := "res://assets/models/enemies/ghosts/"
const ACTIVE_STAGES := ["investigate", "compare", "decide", "listen", "act3", "rally", "ch2a1", "ch2a2", "ch2a3", "ch3", "ch4"]

var host = null
var spirits: Array[Dictionary] = []
var main_stability := 100.0
var main_exposed_t := 0.0
var main_banish_cd := 0.0
var _main_snap_clock := 0.0
var _main_y_target := 0.0

var _sil_node: Node3D = null
var _sil_t := 0.0
var _sil_cd := 18.0
var _hands_cd := 22.0
var _hands_vis_t := 0.0
var _krahang_state := 0  # 0 glide, 1 telegraph, 2 swoop, 3 recover
var _krahang_clock := 8.0
var _krahang_target := Vector3.ZERO
var _decoy_pos := Vector3.ZERO
var _decoy_t := 0.0
var _decoy_node: Node3D = null
var _ride_stalker: Node3D = null
var _ride_repelled := false
var _ch4_lanterns: Dictionary = {}
var _ch4_lit: Dictionary = {}
var _ch4_spawned := false
var _spirits_root: Node3D = null

var phi_am_active := false
var phi_am_t := 0.0
var phi_am_cd := 0.0
var phi_am_base_yaw := 0.0


func setup(game) -> void:
	host = game
	if host == null or host.world == null:
		return
	_spirits_root = Node3D.new()
	_spirits_root.name = "HauntSpirits"
	host.world.add_child(_spirits_root)
	_spawn_territory_spirits()
	_spawn_lightning_silhouette()
	if host.ambience != null and host.ambience.has_signal("lightning_flashed"):
		if not host.ambience.is_connected("lightning_flashed", on_lightning_flash):
			host.ambience.connect("lightning_flashed", on_lightning_flash)


func _make_ghost_node(glb_name: String, node_name: String, light_col: Color = Color("#6fb2a4")) -> Node3D:
	var path := GHOST_DIR + glb_name
	var nd: Node3D = null
	if ResourceLoader.exists(path):
		nd = (load(path) as PackedScene).instantiate() as Node3D
	else:
		nd = Node3D.new()
	nd.name = node_name
	nd.visible = false
	var gl := OmniLight3D.new()
	gl.name = "ghost_corpse_light"
	gl.light_color = light_col
	gl.light_energy = 1.15
	gl.omni_range = 6.5
	gl.omni_attenuation = 1.35
	gl.shadow_enabled = false
	gl.position = Vector3(0.0, 1.4, 0.0)
	nd.add_child(gl)
	if is_instance_valid(_spirits_root):
		_spirits_root.add_child(nd)
	else:
		host.world.add_child(nd)
	PbdStyle.apply_tree(nd, 0.011, true)
	return nd


func _register_spirit(spec: Dictionary) -> void:
	var nd: Node3D = _make_ghost_node(str(spec["glb"]), str(spec["id"]), spec.get("color", Color("#6fb2a4")))
	nd.global_position = spec["home"]
	var entry := {
		"id": str(spec["id"]),
		"gid": str(spec["gid"]),
		"node": nd,
		"weak_tool": str(spec["weak_tool"]),
		"home": spec["home"],
		"alt_home": spec.get("alt_home", spec["home"]),
		"radius": float(spec.get("radius", 16.0)),
		"stability": 100.0,
		"max_stability": 100.0,
		"exposed_t": 0.0,
		"banish_cd": 0.0,
		"knock_cd": float(randf_range(4.0, 9.0)),
		"snap_clock": 0.0,
		"y_target": (spec["home"] as Vector3).y,
		"name_th": str(spec["name_th"]),
		"name_en": str(spec["name_en"]),
		"kind": str(spec.get("kind", "patrol")),
		"totem_id": str(spec.get("totem_id", "")),
		"attack_cd": 0.0,
		"alert_pos": Vector3.ZERO,
		"alert_t": 0.0,
	}
	spirits.append(entry)


func _spawn_territory_spirits() -> void:
	_register_spirit({
		"id": "basin_phrai",
		"gid": "g01",
		"glb": "g01_phrai_nam.glb",
		"weak_tool": "tape",
		"home": Vector3(24.0, -0.92, 24.0),
		"alt_home": Vector3(3.6, -0.1, 76.0),
		"radius": 18.0,
		"name_th": "พรายน้ำแอ่งตะวันออก",
		"name_en": "Basin Phrai Nam",
		"kind": "water",
		"color": Color("#64b4b0"),
	})
	_register_spirit({
		"id": "ridge_preta",
		"gid": "g02",
		"glb": "g02_preta.glb",
		"weak_tool": "bell",
		"home": Vector3(-33.0, 2.75, 4.0),
		"alt_home": Vector3(-12.0, 2.15, 50.0),
		"radius": 18.0,
		"name_th": "เปรตสันเขาตะวันตก",
		"name_en": "Ridge Preta",
		"kind": "watcher",
		"color": Color("#9db8aa"),
	})
	_register_spirit({
		"id": "house_hands",
		"gid": "g04",
		"glb": "g04_shadow_many_hands.glb",
		"weak_tool": "lantern",
		"home": Vector3(6.5, 1.35, 17.5),
		"radius": 12.0,
		"name_th": "เงาหลายมือในบ้านมืด",
		"name_en": "Wall-Shadow Hands",
		"kind": "house",
		"color": Color("#8b90ad"),
	})
	_register_spirit({
		"id": "teak_guard",
		"gid": "g08",
		"glb": "g03_drowned_stepsire.glb",
		"weak_tool": "bell",
		"home": Vector3(10.5, 0.0, 88.5),
		"radius": 12.0,
		"name_th": "วิญญาณเฝ้าต้นตะเคียน",
		"name_en": "Teak Bound Spirit",
		"kind": "teak",
		"color": Color("#709fb8"),
	})
	# Bind a guardian spirit to each of the 5 cursed totems
	if host.open_world != null:
		var tdefs := [
			["totem_west_orchard", Vector3(-26.2, 1.35, 23.0), "g04_shadow_many_hands.glb", "g04"],
			["totem_east_basin", Vector3(24.8, -0.92, 31.2), "g03_drowned_stepsire.glb", "g08"],
			["totem_north_bank", Vector3(-14.2, 0.85, -31.0), "g03_drowned_stepsire.glb", "g08"],
			["totem_temple_ridge", Vector3(-14.5, 2.15, 55.8), "g02_preta.glb", "g02"],
			["totem_talang_mound", Vector3(24.0, 2.85, 91.5), "g03_drowned_stepsire.glb", "g08"],
		]
		for td in tdefs:
			var tid := str(td[0])
			var tpos: Vector3 = host.world.get_meta("exp_" + tid, td[1])
			_register_spirit({
				"id": "guard_" + tid,
				"gid": str(td[3]),
				"glb": str(td[2]),
				"weak_tool": "thread",
				"home": tpos + Vector3(1.8, 0.0, 1.2),
				"radius": 10.0,
				"name_th": "ผู้เฝ้าเสาอาคม",
				"name_en": "Totem Guardian",
				"kind": "totem",
				"totem_id": tid,
				"color": Color("#c87562"),
			})


func _spawn_lightning_silhouette() -> void:
	_sil_node = _make_ghost_node("belle.glb", "lightning_silhouette", Color("#9cc2d4"))
	_sil_node.visible = false
	var gl := _sil_node.find_child("ghost_corpse_light", true, false) as OmniLight3D
	if gl:
		gl.light_energy = 0.0


func snap_y(space: PhysicsDirectSpaceState3D, pos: Vector3, fallback_y: float) -> float:
	if space == null:
		return fallback_y
	var q := PhysicsRayQueryParameters3D.create(
		Vector3(pos.x, pos.y + 3.5, pos.z),
		Vector3(pos.x, pos.y - 4.0, pos.z),
		1
	)
	var hit: Dictionary = space.intersect_ray(q)
	if not hit.is_empty():
		return (hit["position"] as Vector3).y
	return fallback_y


func is_under_roof(pos: Vector3) -> bool:
	# Mali's shop interior
	if pos.x < -8.2 and pos.x > -16.6 and pos.z < -0.2 and pos.z > -5.4:
		return true
	# Elevated stilt-house / shed interiors near registered climb points
	if host != null and host.world != null:
		var cps: Array = host.world.get_meta("climb_points", [])
		for cp in cps:
			if cp is Dictionary and cp.has("in"):
				var ip: Vector3 = cp["in"]
				if absf(pos.y - ip.y) < 1.2 and Vector2(pos.x - ip.x, pos.z - ip.z).length() < 3.4:
					return true
	# Sala roof / temple eaves
	if pos.x > 5.0 and pos.x < 10.5 and pos.z > 75.5 and pos.z < 80.5:
		return true
	if pos.x > 5.5 and pos.x < 12.0 and pos.z > 43.0 and pos.z < 49.0:
		return true
	return false


func active_ghost_nodes() -> Array:
	var out: Array = []
	for sp in spirits:
		var nd := sp["node"] as Node3D
		if is_instance_valid(nd) and nd.visible:
			out.append(nd)
	if is_instance_valid(_ride_stalker) and _ride_stalker.visible:
		out.append(_ride_stalker)
	return out


func is_any_ghost_close(pos: Vector3, max_d: float = 8.5) -> bool:
	if host != null and host.actors.has("ghost") and is_instance_valid(host.actors["ghost"]) and host.actors["ghost"].visible:
		if host.actors["ghost"].global_position.distance_to(pos) < max_d:
			return true
	for sp in spirits:
		var nd := sp["node"] as Node3D
		if is_instance_valid(nd) and nd.visible and nd.global_position.distance_to(pos) < max_d:
			return true
	return false


func alert_noise(pos: Vector3, radius: float = 26.0) -> void:
	for sp in spirits:
		if float(sp["banish_cd"]) > 0.0:
			continue
		var nd := sp["node"] as Node3D
		if is_instance_valid(nd) and nd.global_position.distance_to(pos) <= radius:
			sp["alert_pos"] = pos
			sp["alert_t"] = 10.0


func drop_incense_decoy(pos: Vector3) -> void:
	_decoy_pos = pos
	_decoy_t = 12.0
	if _decoy_node == null or not is_instance_valid(_decoy_node):
		_decoy_node = Node3D.new()
		_decoy_node.name = "IncenseDecoy"
		var stick := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.025; cm.bottom_radius = 0.04; cm.height = 0.28
		stick.mesh = cm
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color("#d96c3b")
		mat.emission_enabled = true
		mat.emission = Color("#ff8f42")
		mat.emission_energy_multiplier = 2.4
		stick.material_override = mat
		stick.position.y = 0.14
		_decoy_node.add_child(stick)
		var l := OmniLight3D.new()
		l.light_color = Color("#ff9b4a")
		l.light_energy = 1.6
		l.omni_range = 6.0
		l.shadow_enabled = false
		l.position.y = 0.35
		_decoy_node.add_child(l)
		if is_instance_valid(_spirits_root):
			_spirits_root.add_child(_decoy_node)
		else:
			host.world.add_child(_decoy_node)
	_decoy_node.global_position = pos
	_decoy_node.visible = true
	alert_noise(pos, 22.0)


func on_lightning_flash(is_close: bool) -> void:
	if host == null or host.p == null or host.ui == null or host.ui.modal or host.canon != null:
		return
	if host.horror == null or float(host.horror.dread) < 0.32 or float(host.horror.respite) > 0.0:
		return
	if _sil_cd > 0.0 or _sil_node == null or not is_instance_valid(_sil_node):
		return
	_sil_cd = 45.0
	_sil_t = 0.85
	var fwd := Vector3(sin(host.p.yaw), 0.0, cos(host.p.yaw)) * -1.0
	var side := Vector3(-fwd.z, 0.0, fwd.x) * (1.0 if randi() % 2 == 0 else -1.0)
	var dist := 13.5 if is_close else 19.5
	var at: Vector3 = host.p.global_position + fwd * dist + side * randf_range(1.2, 4.5)
	var sp: PhysicsDirectSpaceState3D = host.get_world_3d().direct_space_state if host.is_inside_tree() else null
	at.y = snap_y(sp, at, host.p.global_position.y)
	_sil_node.global_position = at
	var tp: Vector3 = host.p.global_position - at
	_sil_node.rotation.y = atan2(tp.x, tp.z)
	_sil_node.visible = true
	host.horror.dread = minf(1.0, float(host.horror.dread) + 0.08)


func _find_entry_for_node(node: Node3D) -> Dictionary:
	for sp in spirits:
		if sp["node"] == node:
			return sp
	return {}


func expose_near(pos: Vector3, range_m: float, tool_id: String, g) -> int:
	var count := 0
	# Main listen ghost
	if g != null and g.actors.has("ghost") and is_instance_valid(g.actors["ghost"]) and g.actors["ghost"].visible:
		if g.actors["ghost"].global_position.distance_to(pos) <= range_m:
			if tool_id in ["tape", "bell", "lantern", "thread"]:
				main_exposed_t = 6.0
				count += 1
				if g.rpg != null and g.rpg.has_method("mark_hint_once"):
					g.rpg.mark_hint_once("hint_expose", g, g.t("ศัตรูเปิดจุดอ่อนแล้ว! ฟาดด้วยท่อหรือยิงพลุเพื่อขับไล่", "SPIRIT EXPOSED! Strike hard or fire a flare to banish!"))
	# Dispel G03 Phi Khomot decoys with Echo Trace or Dazzle
	if g != null and g.open_world != null and tool_id in ["tape", "lantern"]:
		for w in g.open_world._decoy_lights:
			if is_instance_valid(w) and (w as Node3D).visible and (w as Node3D).global_position.distance_to(pos) <= (14.0 if tool_id == "tape" else 8.5):
				(w as Node3D).visible = false
				(w as Node3D).set_meta("respawn_t", 90.0)
				count += 1
				if g.rpg != null:
					g.rpg.discover_bestiary("g03", g)
					g.rpg.add_xp(35, g, g.t("ลบล้างไฟลวงผีโขมด", "Phi Khomot Dispelled"))
				g.ui.say(g.t("เสียงย้อนฉีกม่านไฟลวงของผีโขมดแตกดับ!", "The false flame of Phi Khomot shatters in the rain!"))
	# Repel boat-ride stalker with Dazzle / Flare / Bell
	if is_instance_valid(_ride_stalker) and _ride_stalker.visible and _ride_stalker.global_position.distance_to(pos) <= maxf(range_m, 11.0):
		repel_ride_stalker(g)
		count += 1
	# Territory spirits
	for sp in spirits:
		var nd := sp["node"] as Node3D
		if not is_instance_valid(nd) or not nd.visible:
			continue
		if nd.global_position.distance_to(pos) <= range_m:
			if str(sp["weak_tool"]) == tool_id or tool_id == "bell" or (tool_id == "lantern" and str(sp["gid"]) == "g04"):
				sp["exposed_t"] = 6.0
				nd.set_meta("flash_t", 0.55)
				count += 1
				if g != null and g.rpg != null:
					g.rpg.discover_bestiary(str(sp["gid"]), g)
					if g.rpg.has_method("mark_hint_once"):
						g.rpg.mark_hint_once("hint_expose", g, g.t("ศัตรูเปิดจุดอ่อนแล้ว! ฟาดด้วยท่อหรือยิงพลุเพื่อขับไล่", "SPIRIT EXPOSED! Strike hard or fire a flare to banish!"))
	return count


func apply_stability_damage(node: Node3D, amount: float, g, source: String = "melee") -> Dictionary:
	if node == null or not is_instance_valid(node):
		return {"hit": false, "banished": false}
	if node == _ride_stalker and _ride_stalker.visible:
		repel_ride_stalker(g)
		return {"hit": true, "banished": true}
	var oil_mult := 1.45 if (g != null and g.rpg != null and float(g.rpg.blessed_weapon_t) > 0.0) else 1.0
	var pipe_mult := 1.30 if (source == "club" and g != null and g.rpg != null and g.rpg.unlocked_upgrades.has("upg_pipe")) else 1.0
	var knife_mult := 1.35 if (source in ["knife_crit", "parry"] and g != null and g.rpg != null and g.rpg.unlocked_upgrades.has("upg_knife")) else 1.0
	if g != null and g.actors.has("ghost") and node == g.actors["ghost"]:
		var exp_m := 2.0 if main_exposed_t > 0.0 else 1.0
		var dmg := amount * oil_mult * pipe_mult * knife_mult * exp_m
		main_stability = maxf(0.0, main_stability - dmg)
		if main_stability <= 0.0:
			main_stability = 100.0
			main_exposed_t = 0.0
			main_banish_cd = 25.0
			if g.horror != null:
				g.actors["ghost"].global_position = g.horror.stalk_anchor
				g.horror.dread = maxf(0.0, float(g.horror.dread) - 0.30)
			if g.rpg != null:
				g.rpg.add_xp(45, g, g.t("ขับไล่เงาได้ชั่วคราว", "Spirit Dispersed"))
			if g.ambience and g.ambience.has_method("play_sfx"):
				g.ambience.play_sfx("res://assets/audio/ward_chime.ogg", -4.0, 0.05, 0.08)
			if g.get("rpg_ui") != null and g.rpg_ui.has_method("show_toast"):
				g.rpg_ui.show_toast(g.t("ขับไล่เงาร้ายถอยลับ!", "SPIRIT DISPERSED!"), "level")
			return {"hit": true, "banished": true, "dmg": dmg}
		return {"hit": true, "banished": false, "dmg": dmg, "stability": main_stability}

	var sp := _find_entry_for_node(node)
	if sp.is_empty():
		return {"hit": false, "banished": false}
	var weak_m := 2.0 if float(sp["exposed_t"]) > 0.0 else 1.0
	if source == "flare" and str(sp["gid"]) in ["g04", "g05"]:
		weak_m *= 1.4
	var dmg2 := amount * oil_mult * pipe_mult * knife_mult * weak_m
	sp["stability"] = maxf(0.0, float(sp["stability"]) - dmg2)
	if float(sp["stability"]) <= 0.0:
		_banish_spirit(sp, g)
		return {"hit": true, "banished": true, "dmg": dmg2}
	return {"hit": true, "banished": false, "dmg": dmg2, "stability": float(sp["stability"])}


func _banish_spirit(sp: Dictionary, g) -> void:
	var nd := sp["node"] as Node3D
	if is_instance_valid(nd):
		nd.visible = false
	sp["stability"] = float(sp["max_stability"])
	sp["exposed_t"] = 0.0
	sp["banish_cd"] = 180.0
	if g != null:
		if g.horror != null:
			g.horror.dread = maxf(0.0, float(g.horror.dread) - 0.35)
		if g.get("input_cfg") != null:
			g.input_cfg.rumble_pulse(0.45, 0.60, 0.22, PackedInt32Array([60, 40, 120]), 2)
		if g.ambience and g.ambience.has_method("play_sfx"):
			g.ambience.play_sfx("res://assets/audio/ward_chime.ogg", -4.0, 0.04, 0.08)
		if g.rpg != null:
			var xp_amt := 80 if str(sp["kind"]) == "teak" else (75 if g.inv.stage == "ch3" else 55)
			g.rpg.add_xp(xp_amt, g, g.t("ขับไล่วิญญาณ", "Spirit Banished"))
			g.rpg.discover_bestiary(str(sp["gid"]), g)
			if str(sp["kind"]) == "teak":
				g.rpg.relic_count += 1
			else:
				g.rpg.batteries = mini(g.rpg.max_resource_cap(10), int(g.rpg.batteries) + 1)
				g.rpg.sacred_thread = mini(g.rpg.max_resource_cap(8), int(g.rpg.sacred_thread) + 1)
		if g.get("rpg_ui") != null and g.rpg_ui.has_method("show_toast"):
			g.rpg_ui.show_toast(g.t("ขับไล่ %s สำเร็จ!" % sp["name_th"], "%s BANISHED!" % str(sp["name_en"]).to_upper()), "level")


func nearest_engaging_spirit(pos: Vector3, max_d: float = 14.0) -> Dictionary:
	var best_d := max_d
	var best := {}
	if host != null and host.actors.has("ghost") and is_instance_valid(host.actors["ghost"]) and host.actors["ghost"].visible:
		var gd: float = host.actors["ghost"].global_position.distance_to(pos)
		if gd < best_d:
			best_d = gd
			best = {
				"name_th": "พรายน้ำผู้รอเรือ",
				"name_en": "Waiting Water Spirit",
				"stability": main_stability,
				"max_stability": 100.0,
				"exposed": main_exposed_t > 0.0,
				"weak_tool": "tape",
			}
	for sp in spirits:
		var nd := sp["node"] as Node3D
		if not is_instance_valid(nd) or not nd.visible:
			continue
		var sd: float = nd.global_position.distance_to(pos)
		if sd < best_d:
			best_d = sd
			best = {
				"name_th": str(sp["name_th"]),
				"name_en": str(sp["name_en"]),
				"stability": float(sp["stability"]),
				"max_stability": float(sp["max_stability"]),
				"exposed": float(sp["exposed_t"]) > 0.0,
				"weak_tool": str(sp["weak_tool"]),
			}
	return best


func trigger_phi_am_check(_site_id: String) -> bool:
	if host == null or host.horror == null or phi_am_active or phi_am_cd > 0.0:
		return false
	if float(host.horror.dread) < 0.52:
		return false
	phi_am_active = true
	phi_am_t = 5.0
	phi_am_cd = 180.0
	phi_am_base_yaw = float(host.p.yaw)
	host.p.locked = true
	host.horror.dread = minf(1.0, float(host.horror.dread) + 0.16)
	host.horror.jumpscare(0.45, "whisper")
	if host.get("input_cfg") != null:
		host.input_cfg.rumble_pulse(0.45, 0.75, 0.28, PackedInt32Array([140, 60, 140]), 2)
	host.ui.say(host.t("ผีอำ! ร่างกายขยับไม่ได้ เสียงหายใจชิดหู — กด [F] หรือ [Space] เพื่อตั้งสติ!", "Phi Am! Paralyzed — cold breath beside your ear! Press [F] or [Space] to break free!"))
	return true


func break_phi_am() -> bool:
	if not phi_am_active:
		return false
	phi_am_active = false
	phi_am_t = 0.0
	if host != null:
		host.p.locked = false
		if host.get("input_cfg") != null:
			host.input_cfg.rumble(0.35, 0.45, 0.14, 2)
		if host.horror != null:
			host.horror.dread = maxf(0.0, float(host.horror.dread) - 0.35)
		if host.rpg != null:
			host.rpg.discover_bestiary("g06", host)
			host.rpg.add_xp(50, host, host.t("หลุดพ้นจากผีอำ", "Phi Am Overcome"))
		host.ui.say(host.t("คุณเฮือกหายใจลึกหลุดออกจากเงากดทับ!", "You gasp awake and shatter the waking paralysis!"))
	return true


func spawn_ride_stalker(near_pos: Vector3) -> void:
	if _ride_stalker == null or not is_instance_valid(_ride_stalker):
		_ride_stalker = _make_ghost_node("g01_phrai_nam.glb", "ride_stalker", Color("#64b4b0"))
	_ride_repelled = false
	_ride_stalker.global_position = near_pos
	_ride_stalker.visible = true


func clear_ride_stalker() -> void:
	if is_instance_valid(_ride_stalker):
		_ride_stalker.visible = false
	_ride_repelled = false


func repel_ride_stalker(g) -> void:
	if not is_instance_valid(_ride_stalker) or not _ride_stalker.visible or _ride_repelled:
		return
	_ride_repelled = true
	_ride_stalker.visible = false
	if g != null:
		if g.horror != null:
			g.horror.dread = maxf(0.0, float(g.horror.dread) - 0.15)
		if g.rpg != null:
			g.rpg.add_xp(40, g, g.t("ขับไล่พรายน้ำข้างเรือ", "River Spirit Repelled"))
			g.rpg.discover_bestiary("g01", g)
		if g.ambience and g.ambience.has_method("play_sfx"):
			g.ambience.play_sfx("res://assets/audio/ward_chime.ogg", -5.0, 0.05, 0.08)
		g.ui.say(g.t("แสงจ้าขับพรายน้ำจมหายกลับลงคลอง!", "Bright glare drives the river spirit back beneath the dark canal!"))


func _ensure_ch4_lanterns() -> void:
	if _ch4_spawned or host == null or host.world == null:
		return
	_ch4_spawned = true
	var spots := [
		["ch4_lantern_1", Vector3(-2.4, 0.0, 36.2)],
		["ch4_lantern_2", Vector3(2.8, 0.0, 36.5)],
		["ch4_lantern_3", Vector3(0.4, 0.0, 33.4)],
	]
	var bowl_mat := StandardMaterial3D.new()
	bowl_mat.albedo_color = Color("#5d422d"); bowl_mat.roughness = 0.85
	var flame_mat := StandardMaterial3D.new()
	flame_mat.albedo_color = Color("#ffd57a"); flame_mat.emission_enabled = true; flame_mat.emission = Color("#ffaa3b"); flame_mat.emission_energy_multiplier = 2.6
	for s in spots:
		var lid := str(s[0])
		var n := Node3D.new()
		n.name = lid
		n.position = s[1]
		var bowl := MeshInstance3D.new()
		var cm := CylinderMesh.new(); cm.top_radius = 0.24; cm.bottom_radius = 0.14; cm.height = 0.16; cm.radial_segments = 10
		bowl.mesh = cm; bowl.position.y = 0.08; bowl.material_override = bowl_mat
		n.add_child(bowl)
		var fl := MeshInstance3D.new()
		var sm := SphereMesh.new(); sm.radius = 0.08; sm.height = 0.16
		fl.name = "Flame"; fl.mesh = sm; fl.position.y = 0.22; fl.material_override = flame_mat; fl.visible = false
		n.add_child(fl)
		var ol := OmniLight3D.new()
		ol.name = "Glow"; ol.light_color = Color("#ffba5c"); ol.omni_range = 8.5; ol.shadow_enabled = false; ol.position.y = 0.4; ol.light_energy = 0.0
		n.add_child(ol)
		if is_instance_valid(_spirits_root):
			_spirits_root.add_child(n)
		else:
			host.world.add_child(n)
		host.marks[lid] = n
		_ch4_lanterns[lid] = n


func ignite_ch4_lantern(lid: String) -> bool:
	if not _ch4_lanterns.has(lid) or _ch4_lit.has(lid):
		return false
	_ch4_lit[lid] = true
	var n: Node3D = _ch4_lanterns[lid]
	var fl := n.find_child("Flame", true, false) as Node3D
	var ol := n.find_child("Glow", true, false) as OmniLight3D
	if fl: fl.visible = true
	if ol: ol.light_energy = 2.1
	if host != null:
		if host.horror != null:
			host.horror.dread = maxf(0.0, float(host.horror.dread) - 0.18)
		if host.rpg != null:
			host.rpg.add_xp(35, host, host.t("จุดตะเกียงคืนเรียกชื่อ", "Ceremonial Lantern Lit"))
		if host.ambience and host.ambience.has_method("play_sfx"):
			host.ambience.play_sfx("res://assets/audio/ward_chime.ogg", -6.0, 0.04, 0.08)
		alert_noise(n.global_position, 20.0)
		host.ui.say(host.t("จุดตะเกียงคืนเรียกชื่อแล้ว (%d/3)" % _ch4_lit.size(), "Ceremonial bowl lit (%d/3)" % _ch4_lit.size()))
	return true


func survey_markers() -> Array:
	var out: Array = []
	for sp in spirits:
		if float(sp["banish_cd"]) <= 0.0:
			var nd := sp["node"] as Node3D
			if is_instance_valid(nd):
				out.append({"pos": nd.global_position, "gid": str(sp["gid"]), "active": nd.visible})
	return out


func tick(dt: float) -> void:
	if host == null or host.p == null:
		return
	if phi_am_cd > 0.0: phi_am_cd = maxf(0.0, phi_am_cd - dt)
	if main_exposed_t > 0.0: main_exposed_t = maxf(0.0, main_exposed_t - dt)
	if main_banish_cd > 0.0: main_banish_cd = maxf(0.0, main_banish_cd - dt)
	if _sil_cd > 0.0: _sil_cd = maxf(0.0, _sil_cd - dt)
	if _decoy_t > 0.0:
		_decoy_t = maxf(0.0, _decoy_t - dt)
		if _decoy_t <= 0.0 and is_instance_valid(_decoy_node):
			_decoy_node.visible = false
	if _sil_t > 0.0:
		_sil_t = maxf(0.0, _sil_t - dt)
		if _sil_t <= 0.0 and is_instance_valid(_sil_node):
			_sil_node.visible = false

	# Phi Am waking nightmare camera pressure
	if phi_am_active:
		phi_am_t -= dt
		if not host.reduced_motion:
			host.p.yaw = phi_am_base_yaw + sin(host.elapsed * 2.8) * 0.08
			host.p.rotation.y = host.p.yaw
		if phi_am_t <= 0.0:
			break_phi_am()
		return

	if host.ui.modal or host.canon != null or host.boat_riding or host.moto_riding:
		return

	var stage: String = str(host.inv.stage)
	if stage == "ch4":
		_ensure_ch4_lanterns()
	if stage not in ACTIVE_STAGES:
		for sp0 in spirits:
			var n0 := sp0["node"] as Node3D
			if is_instance_valid(n0): n0.visible = false
		return

	var pp: Vector3 = host.p.global_position
	var pfwd := Vector3(sin(host.p.yaw), 0.0, cos(host.p.yaw)) * -1.0
	var space: PhysicsDirectSpaceState3D = host.get_world_3d().direct_space_state if host.is_inside_tree() else null

	# 1. Terrain ground-snap for main actors.ghost + temporary banish hide
	if host.actors.has("ghost") and is_instance_valid(host.actors["ghost"]):
		var mg := host.actors["ghost"] as Node3D
		if main_banish_cd > 0.0:
			mg.visible = false
		elif mg.visible:
			_main_snap_clock -= dt
			if _main_snap_clock <= 0.0:
				_main_snap_clock = 0.15
				_main_y_target = snap_y(space, mg.global_position, mg.global_position.y)
			mg.global_position.y = lerpf(mg.global_position.y, _main_y_target, minf(1.0, dt * 8.0))

	# 2. G03 Phi Khomot decoy danger & respawn
	if host.open_world != null:
		for w in host.open_world._decoy_lights:
			if not is_instance_valid(w): continue
			var wn := w as Node3D
			if not wn.visible:
				var rt := float(wn.get_meta("respawn_t", 0.0)) - dt
				wn.set_meta("respawn_t", rt)
				if rt <= 0.0:
					wn.visible = true
				continue
			if wn.global_position.distance_to(pp) < 3.6 and (host.rpg == null or float(host.rpg.echo_pulse_t) <= 0.0):
				if host.rpg != null:
					host.rpg.lamp_oil = maxf(0.0, float(host.rpg.lamp_oil) - 7.0 * dt)
				if host.horror != null:
					host.horror.dread = minf(1.0, float(host.horror.dread) + 0.18 * dt)
				if float(wn.get_meta("sting_cd", 0.0)) <= 0.0:
					wn.set_meta("sting_cd", 7.0)
					if host.horror != null:
						host.horror.jumpscare(0.35, "sting2")
					host.ui.say(host.t("ไฟลวงผีโขมดสูบน้ำมันตะเกียง! กด [F] ด้วยเครื่องอัดเทปเพื่อลบล้าง", "Phi Khomot drains your lamp oil! Use Tape [F] to dispel the decoy!"))
			wn.set_meta("sting_cd", maxf(0.0, float(wn.get_meta("sting_cd", 0.0)) - dt))

	# 3. G05 Krahang storm swoop-attack if player is exposed on open high ground
	if host.open_world != null and is_instance_valid(host.open_world._krahang):
		var kr: Node3D = host.open_world._krahang
		var exposed_sky: bool = kr.visible and not is_under_roof(pp) and (pp.x > 18.0 or pp.y > 2.2)
		_krahang_clock -= dt
		if _krahang_state == 0 and exposed_sky and _krahang_clock <= 0.0:
			_krahang_state = 1
			_krahang_clock = 1.3
			_krahang_target = pp
			if host.horror != null:
				host.horror.shriek_far(-8.0)
		elif _krahang_state == 1:
			kr.global_position = kr.global_position.lerp(pp + Vector3(0.0, 5.2, 0.0), minf(1.0, dt * 3.0))
			if _krahang_clock <= 0.0:
				_krahang_state = 2
				_krahang_clock = 1.2
		elif _krahang_state == 2:
			kr.global_position = kr.global_position.lerp(_krahang_target + Vector3(0.0, 1.3, 0.0), minf(1.0, dt * 4.5))
			if kr.global_position.distance_to(pp) < 2.2 and not is_under_roof(pp) and not host.is_player_hidden():
				_krahang_state = 3
				_krahang_clock = 14.0
				host.damage_player(18.0)
				if host.horror != null:
					host.horror.blood_flash(0.55)
					host.horror.notify_hit(kr.global_position)
			elif _krahang_clock <= 0.0 or is_under_roof(pp):
				_krahang_state = 3
				_krahang_clock = 12.0
		elif _krahang_state == 3 and _krahang_clock <= 0.0:
			_krahang_state = 0
			_krahang_clock = 10.0

	# 4. House interior ambush check for G04 wall-shadow hands
	if _hands_cd > 0.0: _hands_cd = maxf(0.0, _hands_cd - dt)
	if _hands_vis_t > 0.0: _hands_vis_t = maxf(0.0, _hands_vis_t - dt)

	# 5. Update all territory spirits
	var surge_fast: bool = (stage == "ch2a3" and host.get("surge_clock") != null and float(host.surge_clock) >= 0.0)
	var hidden: bool = host.has_method("is_player_hidden") and host.is_player_hidden()
	var evading: bool = host.p.has_method("is_evading") and host.p.is_evading()
	for sp in spirits:
		var nd := sp["node"] as Node3D
		if not is_instance_valid(nd): continue
		if float(sp["exposed_t"]) > 0.0:
			sp["exposed_t"] = maxf(0.0, float(sp["exposed_t"]) - dt)
		if float(sp["attack_cd"]) > 0.0:
			sp["attack_cd"] = maxf(0.0, float(sp["attack_cd"]) - dt)
		if float(sp["banish_cd"]) > 0.0:
			sp["banish_cd"] = maxf(0.0, float(sp["banish_cd"]) - dt)
			nd.visible = false
			continue
		if float(sp["alert_t"]) > 0.0:
			sp["alert_t"] = maxf(0.0, float(sp["alert_t"]) - dt)

		var kind := str(sp["kind"])
		# Totem guardian vanishes once its totem is purged
		if kind == "totem":
			var tid := str(sp["totem_id"])
			if host.rpg != null and host.rpg.purged_totems.has(tid):
				nd.visible = false
				continue
		# Teak guardian active specifically during Ch2 Act 2 pre-naming defense
		if kind == "teak":
			var teak_on: bool = (stage == "ch2a2" and host.has_meta("canon_C2A2_10") and not host.has_meta("canon_C2A2_12"))
			if not teak_on:
				nd.visible = false
				continue
		# House hands manifest briefly inside dark houses
		if kind == "house":
			if _hands_vis_t > 0.0:
				nd.visible = true
			elif _hands_cd <= 0.0 and is_under_roof(pp) and pp.y > 0.4:
				_hands_cd = 32.0
				_hands_vis_t = 7.5
				var near_beacon := false
				if host.open_world != null and host.rpg != null:
					for bid in host.rpg.lit_beacons:
						var bn: Node3D = host.open_world._beacon_nodes.get(bid, null) as Node3D
						if is_instance_valid(bn) and bn.global_position.distance_to(pp) < 14.0:
							near_beacon = true
							break
				if not near_beacon:
					nd.global_position = pp - pfwd * 2.2 + Vector3(0.0, 0.0, 0.0)
					nd.visible = true
					if host.ambience and host.ambience.has_method("play_sfx"):
						host.ambience.play_sfx("res://assets/audio/door_slam.ogg", -6.0, 0.05, 0.2)
					if host.horror != null:
						host.horror.dread = minf(1.0, float(host.horror.dread) + 0.16)
			else:
				nd.visible = false
				continue

		var anchor: Vector3 = sp["home"]
		if kind == "water" and stage in ["ch2a1", "ch2a2", "ch2a3", "ch3", "ch4"] and pp.z > 55.0:
			anchor = sp["alt_home"]
		elif kind == "watcher" and stage in ["ch3", "ch4"] and pp.z > 34.0:
			anchor = sp["alt_home"]

		var p_dist: float = pp.distance_to(anchor)
		var g_dist: float = nd.global_position.distance_to(pp)
		var max_vis: float = 38.0
		var active_here: bool = (p_dist <= float(sp["radius"]) + 14.0) or (g_dist < 24.0)
		if kind != "house":
			nd.visible = active_here and (g_dist <= max_vis or p_dist <= max_vis)
		if not nd.visible:
			continue

		# Compute steering target (decoy > noise alert > chase/patrol)
		var move_goal: Vector3 = anchor + Vector3(sin(host.elapsed * 0.45 + float(absi(str(sp["id"]).hash()) % 9)) * 4.5, 0.0, cos(host.elapsed * 0.35 + float(absi(str(sp["id"]).hash()) % 7)) * 4.5)
		var spd: float = 1.05
		if _decoy_t > 0.0 and nd.global_position.distance_to(_decoy_pos) < 20.0:
			move_goal = _decoy_pos
			spd = 2.0
		elif float(sp["alert_t"]) > 0.0:
			move_goal = sp["alert_pos"]
			spd = 1.85
		elif not hidden and p_dist <= float(sp["radius"]) + 6.0 and g_dist < 18.0:
			var to_g_norm := (nd.global_position - pp).normalized()
			var watched := pfwd.dot(to_g_norm) > 0.55
			if kind == "watcher" and watched:
				move_goal = nd.global_position
				spd = 0.0
			else:
				move_goal = pp
				spd = (2.35 if kind == "watcher" else 1.55) * (1.28 if surge_fast else 1.0)
		if float(nd.get_meta("aom_slow_t", 0.0)) > 0.0:
			spd *= 0.45
			nd.set_meta("aom_slow_t", maxf(0.0, float(nd.get_meta("aom_slow_t", 0.0)) - dt))

		# Sanctuary Beacon repulsion
		if host.open_world != null and host.rpg != null:
			for bid2 in host.rpg.lit_beacons:
				var bn2: Node3D = host.open_world._beacon_nodes.get(bid2, null) as Node3D
				if is_instance_valid(bn2):
					var baway: Vector3 = nd.global_position - bn2.global_position
					baway.y = 0.0
					if baway.length() > 0.1 and baway.length() < 7.5:
						move_goal = nd.global_position + baway.normalized() * 4.0
						spd = 2.8

		var delta := Vector3(move_goal.x - nd.global_position.x, 0.0, move_goal.z - nd.global_position.z)
		if delta.length() > 0.25 and spd > 0.01:
			var dir := delta.normalized()
			nd.global_position += dir * spd * dt
			nd.rotation.y = lerp_angle(nd.rotation.y, atan2(dir.x, dir.z), minf(1.0, dt * 4.0))

		# Throttled terrain ground-snapping
		sp["snap_clock"] = float(sp["snap_clock"]) - dt
		if float(sp["snap_clock"]) <= 0.0:
			sp["snap_clock"] = 0.15
			sp["y_target"] = snap_y(space, nd.global_position, anchor.y)
		nd.global_position.y = lerpf(nd.global_position.y, float(sp["y_target"]), minf(1.0, dt * 8.0))

		# Water spirit 2-1-3 knock tell
		if kind == "water" and g_dist < 13.0:
			sp["knock_cd"] = float(sp["knock_cd"]) - dt
			if float(sp["knock_cd"]) <= 0.0:
				sp["knock_cd"] = randf_range(9.0, 14.0)
				if host.ambience and host.ambience.has_method("play_sfx_3d"):
					host.ambience.play_sfx_3d("res://assets/audio/step_water.ogg", nd.global_position, -7.0, 0.08, 22.0)

		# Horror micro-twitch & corpse light
		if host.has_method("_tick_ghost_horror"):
			host._tick_ghost_horror(nd, str(sp["id"]), dt, true)

		# Exposed glow override
		if float(sp["exposed_t"]) > 0.0:
			var glx := nd.find_child("ghost_corpse_light", true, false) as OmniLight3D
			if glx:
				glx.light_color = Color("#ffcf6b")
				glx.light_energy = 2.6 + 0.5 * sin(host.elapsed * 18.0)

		# Contact threat
		if g_dist < 1.35 and not hidden and not evading and float(sp["attack_cd"]) <= 0.0:
			sp["attack_cd"] = 2.2
			host.damage_player(16.0 if not surge_fast else 20.0)
			if host.horror != null:
				host.horror.blood_flash(0.50)
				host.horror.notify_hit(nd.global_position)
