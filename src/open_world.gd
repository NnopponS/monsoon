extends Node
## Living Monsoon Open World Director.
## Manages:
##  - Dynamic non-punishing weather/time-of-day cycle (respecting story climaxes)
##  - Flood Phase (0..3) synced to campaign progression
##  - 14 physical environmental-storytelling lore note props across all 7 districts
##  - 3 safe renewable village resupply stations (anti-softlock guarantee)
##  - Sacred Thread ward visual circles on the ground
##  - Outskirts ambient ghost sightings (G03 Phi Khomot decoy lanterns near paddy edge)

const RPGStateScript = preload("res://src/rpg_state.gd")

const WEATHERS := [
	{"id": "monsoon_dusk", "th": "พลบค่ำมรสุม", "en": "Monsoon Dusk", "icon": "weather_rain", "rain": 0.45, "ambient": Color(0.20, 0.27, 0.29), "fog": Color(0.08, 0.12, 0.13), "fog_d": 0.018},
	{"id": "heavy_rain", "th": "ฝนตกหนัก", "en": "Heavy Rain", "icon": "weather_storm", "rain": 0.85, "ambient": Color(0.14, 0.20, 0.23), "fog": Color(0.06, 0.09, 0.11), "fog_d": 0.025},
	{"id": "river_mist", "th": "หมอกคลองลงจัด", "en": "River Mist", "icon": "weather_mist", "rain": 0.25, "ambient": Color(0.21, 0.28, 0.28), "fog": Color(0.13, 0.18, 0.19), "fog_d": 0.032},
	{"id": "storm_night", "th": "พายุกลางดึก", "en": "Storm Night", "icon": "weather_storm", "rain": 0.98, "ambient": Color(0.11, 0.16, 0.20), "fog": Color(0.05, 0.07, 0.09), "fog_d": 0.028},
	{"id": "pre_dawn_drizzle", "th": "ฝนปรอยก่อนสาง", "en": "Pre-Dawn Drizzle", "icon": "weather_rain", "rain": 0.35, "ambient": Color(0.24, 0.29, 0.30), "fog": Color(0.12, 0.16, 0.17), "fog_d": 0.020},
]

const SUPPLY_STATIONS := [
	{"id": "supply_market", "pos": Vector3(-5.8, 0.45, 0.8), "th": "จุดเสบียงร้านป้ามะลิ (ถ่าน/น้ำมัน)", "en": "Mali's Supply Crate (Batteries/Oil)"},
	{"id": "supply_temple", "pos": Vector3(9.0, 0.45, 47.6), "th": "สวนสมุนไพรวัด (ยา/สายสิญจน์)", "en": "Temple Garden Supplies (Herbs/Thread)"},
	{"id": "supply_pump", "pos": Vector3(-10.4, 0.45, -7.2), "th": "กล่องช่างโรงสูบ (ลวดทองแดง/น้ำมัน)", "en": "Pump Workshop Kit (Copper/Oil)"},
]

var host = null
var weather_idx := 0
var weather_clock := 0.0
var _env_mat: Environment = null
var _decoy_lights: Array = []
var _ward_nodes: Array = []
var _lore_glints: Dictionary = {}
var _echo_ring: MeshInstance3D = null
var _krahang: Node3D = null
var _guardian: Node3D = null
var _motes: GPUParticles3D = null


func setup(game) -> void:
	host = game
	if host.world:
		for node in host.world.find_children("*", "WorldEnvironment", true, false):
			_env_mat = (node as WorldEnvironment).environment
			break
	_spawn_lore_notes()
	_spawn_supply_stations()
	_spawn_phi_khomot_decoys()
	_spawn_extra_canon_spirits()
	_setup_ambient_motes()


func _setup_ambient_motes() -> void:
	if host == null or host.world == null:
		return
	_motes = GPUParticles3D.new()
	_motes.name = "AmbientMotes"
	_motes.amount = 64
	_motes.lifetime = 4.2
	_motes.visibility_aabb = AABB(Vector3(-18, -3, -18), Vector3(36, 9, 36))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(14.0, 2.5, 14.0)
	pm.direction = Vector3(0.3, 0.25, -0.2)
	pm.spread = 180.0
	pm.initial_velocity_min = 0.08
	pm.initial_velocity_max = 0.28
	pm.gravity = Vector3(0, 0.02, 0)
	pm.scale_min = 0.6
	pm.scale_max = 1.4
	_motes.process_material = pm
	var qm := QuadMesh.new()
	qm.size = Vector2(0.055, 0.055)
	var mt := StandardMaterial3D.new()
	mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mt.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mt.albedo_color = Color(0.95, 0.86, 0.44, 0.55)
	qm.material = mt
	_motes.draw_pass_1 = qm
	_motes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_motes.emitting = false
	host.world.add_child(_motes)


func _spawn_lore_notes() -> void:
	if host.world == null:
		return
	var paper_mat := StandardMaterial3D.new()
	paper_mat.albedo_color = Color("#e0cba0")
	paper_mat.roughness = 0.88
	var seal_mat := StandardMaterial3D.new()
	seal_mat.albedo_color = Color("#9c4831")
	seal_mat.roughness = 0.8
	var glint_mat := StandardMaterial3D.new()
	glint_mat.albedo_color = Color("#d79841")
	glint_mat.emission_enabled = true
	glint_mat.emission = Color("#d79841")
	glint_mat.emission_energy_multiplier = 1.6

	for n in RPGStateScript.LORE_NOTES:
		var nid := str(n["id"])
		var holder := Node3D.new()
		holder.name = nid
		holder.position = n["pos"]
		# Subtle curled rice-paper ledger note with oxide stamp mark
		var sheet := MeshInstance3D.new()
		var sm := BoxMesh.new()
		sm.size = Vector3(0.24, 0.014, 0.30)
		sheet.mesh = sm
		sheet.material_override = paper_mat
		sheet.rotation.y = float(abs(nid.hash()) % 100) * 0.03
		holder.add_child(sheet)
		var seal := MeshInstance3D.new()
		var cm := BoxMesh.new()
		cm.size = Vector3(0.06, 0.018, 0.06)
		seal.mesh = cm
		seal.material_override = seal_mat
		seal.position = Vector3(0.05, 0.004, 0.08)
		holder.add_child(seal)
		var glint := MeshInstance3D.new()
		var gm := SphereMesh.new()
		gm.radius = 0.032
		gm.height = 0.064
		glint.mesh = gm
		glint.material_override = glint_mat
		glint.position = Vector3(0.0, 0.22, 0.0)
		holder.add_child(glint)
		_lore_glints[nid] = glint
		host.world.add_child(holder)
		host.marks[nid] = holder


func _spawn_supply_stations() -> void:
	if host.world == null:
		return
	var box_mat := StandardMaterial3D.new()
	box_mat.albedo_color = Color("#316360")
	box_mat.roughness = 0.78
	var trim_mat := StandardMaterial3D.new()
	trim_mat.albedo_color = Color("#d79841")
	trim_mat.roughness = 0.55
	for st in SUPPLY_STATIONS:
		var sid := str(st["id"])
		var node := Node3D.new()
		node.name = sid
		node.position = st["pos"]
		var crate := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.46, 0.30, 0.34)
		crate.mesh = bm
		crate.material_override = box_mat
		node.add_child(crate)
		var band := MeshInstance3D.new()
		var tm := BoxMesh.new()
		tm.size = Vector3(0.48, 0.05, 0.36)
		band.mesh = tm
		band.material_override = trim_mat
		band.position.y = 0.08
		node.add_child(band)
		host.world.add_child(node)
		host.marks[sid] = node


func _spawn_phi_khomot_decoys() -> void:
	# Canon G03 decoy lanterns drifting along paddy/outskirts edges at night
	if host.world == null:
		return
	var spots := [Vector3(10.5, 1.35, 31.0), Vector3(-12.5, 1.4, 24.5)]
	var khomot_scene: PackedScene = load("res://assets/models/enemies/ghosts/g03_phi_khomot.glb") if ResourceLoader.exists("res://assets/models/enemies/ghosts/g03_phi_khomot.glb") else null
	for i in spots.size():
		var wisp: Node3D
		if khomot_scene != null:
			wisp = khomot_scene.instantiate()
		else:
			var mi := MeshInstance3D.new()
			var sm := SphereMesh.new()
			sm.radius = 0.14
			sm.height = 0.28
			mi.mesh = sm
			wisp = mi
		wisp.name = "phi_khomot_%d" % i
		wisp.position = spots[i]
		wisp.set_meta("base_pos", spots[i])
		wisp.set_meta("phase", i * 2.1)
		host.world.add_child(wisp)
		_decoy_lights.append(wisp)


func _spawn_extra_canon_spirits() -> void:
	if host.world == null:
		return
	if ResourceLoader.exists("res://assets/models/enemies/ghosts/g05_krahang.glb"):
		_krahang = (load("res://assets/models/enemies/ghosts/g05_krahang.glb") as PackedScene).instantiate()
		_krahang.name = "paddy_krahang"
		_krahang.position = Vector3(18.0, 5.2, 34.0)
		_krahang.visible = false
		host.world.add_child(_krahang)
	if ResourceLoader.exists("res://assets/models/enemies/ghosts/g07_mae_ya_nang.glb"):
		_guardian = (load("res://assets/models/enemies/ghosts/g07_mae_ya_nang.glb") as PackedScene).instantiate()
		_guardian.name = "shrine_guardian"
		_guardian.position = Vector3(0.0, -0.36, 37.1)
		_guardian.visible = false
		host.world.add_child(_guardian)


func spawn_ward_visual(pos: Vector3, radius: float) -> void:
	if host == null or host.world == null:
		return
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = maxf(0.5, radius - 0.06)
	torus.outer_radius = radius
	torus.rings = 32
	ring.mesh = torus
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("#e0cba0")
	mat.emission_enabled = true
	mat.emission = Color("#d79841")
	mat.emission_energy_multiplier = 1.4
	ring.material_override = mat
	ring.position = Vector3(pos.x, pos.y + 0.05, pos.z)
	host.world.add_child(ring)
	_ward_nodes.append(ring)


func current_weather() -> Dictionary:
	return WEATHERS[weather_idx % WEATHERS.size()]


func compute_flood_phase(stage: String) -> int:
	if stage in ["ch2a3"]:
		return 3 if host != null and host.surge_clock > 200.0 else 2
	if stage in ["listen", "rally", "fight", "rope", "act3", "ch2a1", "ch2a2", "ch3", "ch4"]:
		return 1
	return 0


func tick(dt: float) -> void:
	if host == null or host.rpg == null:
		return
	# Sync flood phase with canon stage
	host.rpg.flood_phase = compute_flood_phase(host.inv.stage)
	# Cycle weather gently unless a climax locks the storm
	if host.inv.stage not in ["fight", "ch2a3"]:
		weather_clock += dt
		if weather_clock >= 75.0:
			weather_clock = 0.0
			weather_idx = (weather_idx + 1) % WEATHERS.size()
			var w := current_weather()
			host.rpg.weather_id = str(w["id"])
			if host.ambience:
				host.ambience.set_rain_intensity(float(w["rain"]))
	# Subtle bobbing on lore glints & hide once read
	for nid in _lore_glints:
		var g: Node3D = _lore_glints[nid]
		if not is_instance_valid(g):
			continue
		var found: bool = host.rpg.lore_found.has(nid)
		g.visible = not found
		if not found:
			g.position.y = 0.22 + 0.045 * sin(host.elapsed * 2.6 + float(nid.hash() % 7))
	# Drift Phi Khomot decoy lights and unlock G03 when observed up close
	for w in _decoy_lights:
		if not is_instance_valid(w):
			continue
		var bp: Vector3 = w.get_meta("base_pos", w.position)
		var ph: float = float(w.get_meta("phase", 0.0))
		w.position = bp + Vector3(sin(host.elapsed * 0.6 + ph) * 1.1, sin(host.elapsed * 1.4 + ph) * 0.22, cos(host.elapsed * 0.5 + ph) * 0.9)
		if host.p and w.global_position.distance_to(host.p.global_position) < 9.0:
			host.rpg.discover_bestiary("g03", host)
	# G05 Krahang glides over eastern paddies during heavy rain / storm nights
	if _krahang != null and is_instance_valid(_krahang):
		var storm: bool = str(current_weather()["id"]) in ["heavy_rain", "storm_night"]
		_krahang.visible = storm
		if storm:
			var kt: float = host.elapsed * 0.25
			_krahang.position = Vector3(18.0 + sin(kt) * 8.0, 5.2 + sin(kt * 2.3) * 0.65, 34.0 + cos(kt * 0.7) * 9.0)
			_krahang.rotation.y = kt + PI * 0.5
			if host.p and (_krahang.global_position.distance_to(host.p.global_position) < 22.0 or host.rpg.echo_pulse_t > 0.0):
				host.rpg.discover_bestiary("g05", host)
	# G07 Mae Ya Nang shimmers softly behind the tended Crossroads Shrine
	if _guardian != null and is_instance_valid(_guardian):
		var tended: bool = int(host.get_meta("offerings_placed", 0)) >= 3
		_guardian.visible = tended
		if tended:
			_guardian.position.y = -0.34 + 0.05 * sin(host.elapsed * 1.4)
			host.rpg.discover_bestiary("g07", host)
	# Check open-world district discovery
	if host.p and not host.ui.modal and host.inv.stage != "entry":
		host.rpg.check_discovery(host.p.global_position, host)
	# Echo Trace pulse visual ring around Ton
	if host.rpg.echo_pulse_t > 0.0 and host.p:
		if _echo_ring == null or not is_instance_valid(_echo_ring):
			_echo_ring = MeshInstance3D.new()
			var t := TorusMesh.new()
			t.inner_radius = 0.9
			t.outer_radius = 1.0
			_echo_ring.mesh = t
			var rm := StandardMaterial3D.new()
			rm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			rm.albedo_color = Color(0.84, 0.60, 0.25, 0.65)
			rm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			_echo_ring.material_override = rm
			host.world.add_child(_echo_ring)
		_echo_ring.visible = true
		var prog: float = 1.0 - (float(host.rpg.echo_pulse_t) / 3.0)
		var sc: float = lerpf(0.8, 16.0, prog)
		_echo_ring.global_position = host.p.global_position + Vector3(0, 0.15, 0)
		_echo_ring.scale = Vector3(sc, 1.0, sc)
	elif _echo_ring != null and is_instance_valid(_echo_ring):
		_echo_ring.visible = false
	# Ambient firefly/mist motes around player (off on Low/underground/prologue)
	if _motes != null and is_instance_valid(_motes) and host.p:
		var q_step: int = int(host.quality_step) if host.get("quality_step") != null else 1
		var want_motes: bool = (q_step > 0) and (host.p.global_position.y >= -1.2) and (host.page != "p00")
		if _motes.emitting != want_motes:
			_motes.emitting = want_motes
		if want_motes:
			_motes.global_position = host.p.global_position + Vector3(0, 1.4, 0)
			_motes.amount_ratio = 0.45 if q_step == 1 else 1.0
	# Smooth fog/ambient modulation
	if _env_mat != null and host.inv.stage not in ["entry"]:
		var w := current_weather()
		_env_mat.fog_density = lerpf(_env_mat.fog_density, float(w["fog_d"]), minf(1.0, dt * 0.18))
		_env_mat.fog_light_color = _env_mat.fog_light_color.lerp(w["fog"], minf(1.0, dt * 0.18))


func label_for_interact(id: String) -> String:
	for n in RPGStateScript.LORE_NOTES:
		if n["id"] == id:
			return host.t(n["title_th"], n["title_en"])
	for st in SUPPLY_STATIONS:
		if st["id"] == id:
			return host.t(st["th"], st["en"])
	return ""


func try_interact(id: String) -> bool:
	if host == null or host.rpg == null:
		return false
	for n in RPGStateScript.LORE_NOTES:
		if n["id"] == id:
			return host.rpg.read_lore(id, host)
	for st in SUPPLY_STATIONS:
		if st["id"] == id:
			return host.rpg.resupply_at(id, host)
	return false
