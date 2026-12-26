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
var _hill_preta: Node3D = null
var _motes: GPUParticles3D = null
var _stash_glints: Dictionary = {}
var _stash_nodes: Dictionary = {}
var _padlock_nodes: Dictionary = {}
var _beacon_lights: Dictionary = {}
var _beacon_nodes: Dictionary = {}
var beacon_cranking: Dictionary = {}
var _totem_nodes: Dictionary = {}
var _totem_embers: Dictionary = {}
var _watchtower_node: Node3D = null
var _watchtower_spot: SpotLight3D = null
var _sun_ref: DirectionalLight3D = null
var _hill_preta_seen := false


func setup(game) -> void:
	host = game
	if host.world:
		for node in host.world.find_children("*", "WorldEnvironment", true, false):
			_env_mat = (node as WorldEnvironment).environment
			break
		_sun_ref = host.world.get("_sun") as DirectionalLight3D if "_sun" in host.world else null
		if _sun_ref == null:
			for dl in host.world.find_children("*", "DirectionalLight3D", true, false):
				_sun_ref = dl as DirectionalLight3D
				break
	_spawn_lore_notes()
	_spawn_supply_stations()
	_spawn_house_stashes()
	_spawn_sanctuary_beacons()
	_spawn_cursed_totems()
	_spawn_watchtower_lamp()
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
	if ResourceLoader.exists("res://assets/models/enemies/ghosts/g02_preta.glb"):
		_hill_preta = (load("res://assets/models/enemies/ghosts/g02_preta.glb") as PackedScene).instantiate()
		_hill_preta.name = "hill_preta"
		_hill_preta.position = Vector3(-37.5, 2.75, -1.5)
		_hill_preta.rotation.y = 0.65
		_hill_preta.visible = false
		host.world.add_child(_hill_preta)


func _spawn_house_stashes() -> void:
	if host == null or host.world == null:
		return
	var anchors: Array = host.world.find_children("loot_stash_*", "Node3D", true, false)
	var extra_spots := [
		Vector3(-12.2, 0.92, -3.4), # Mali backroom shelf
		Vector3(7.4, 0.45, 47.0),   # Temple stupa niche
		Vector3(14.8, 0.55, 52.8),  # School teacher's desk
	]
	var chest_mat := StandardMaterial3D.new()
	chest_mat.albedo_color = Color("#5a3e28")
	chest_mat.roughness = 0.85
	var band_mat := StandardMaterial3D.new()
	band_mat.albedo_color = Color("#c89844")
	band_mat.metallic = 0.55
	band_mat.roughness = 0.45
	var cursed_mat := StandardMaterial3D.new()
	cursed_mat.albedo_color = Color("#6e2922")
	cursed_mat.roughness = 0.88
	var glint_mat := StandardMaterial3D.new()
	glint_mat.albedo_color = Color("#ffd166")
	glint_mat.emission_enabled = true
	glint_mat.emission = Color("#ffbd44")
	glint_mat.emission_energy_multiplier = 1.9

	var positions: Array[Vector3] = []
	for a in anchors:
		if a is Node3D and is_instance_valid(a):
			positions.append((a as Node3D).global_position)
	for ep in extra_spots:
		positions.append(ep)

	var iron_mat := StandardMaterial3D.new()
	iron_mat.albedo_color = Color("#24292e")
	iron_mat.metallic = 0.78
	iron_mat.roughness = 0.38
	for i in positions.size():
		var sid := "stash_%02d" % i
		var cursed := (i % 4 == 3)
		var padlocked := (i % 7 == 5)
		var holder := Node3D.new()
		holder.name = sid
		holder.position = positions[i]
		holder.set_meta("stash_idx", i)
		holder.set_meta("cursed", cursed)
		holder.set_meta("padlocked", padlocked)
		var body := MeshInstance3D.new()
		var bm := BoxMesh.new(); bm.size = Vector3(0.42, 0.24, 0.30)
		body.mesh = bm
		body.material_override = cursed_mat if cursed else chest_mat
		body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		holder.add_child(body)
		var strap := MeshInstance3D.new()
		var sm := BoxMesh.new(); sm.size = Vector3(0.44, 0.06, 0.32)
		strap.mesh = sm
		strap.material_override = iron_mat if padlocked else band_mat
		strap.position.y = 0.05
		strap.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		holder.add_child(strap)
		if padlocked:
			var lock_mi := MeshInstance3D.new()
			var lm := BoxMesh.new(); lm.size = Vector3(0.09, 0.11, 0.06)
			lock_mi.name = "Padlock"
			lock_mi.mesh = lm
			lock_mi.material_override = iron_mat
			lock_mi.position = Vector3(0.0, 0.02, 0.18)
			lock_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			holder.add_child(lock_mi)
			_padlock_nodes[sid] = lock_mi
		var glint := MeshInstance3D.new()
		var gm := SphereMesh.new(); gm.radius = 0.042; gm.height = 0.084
		glint.mesh = gm
		glint.material_override = glint_mat.duplicate()
		glint.position = Vector3(0.0, 0.24, 0.0)
		glint.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		holder.add_child(glint)
		host.world.add_child(holder)
		host.marks[sid] = holder
		_stash_nodes[sid] = holder
		_stash_glints[sid] = glint


func _spawn_watchtower_lamp() -> void:
	if host == null or host.world == null:
		return
	var pos := Vector3(41.5, 3.60, -14.5)
	_watchtower_node = Node3D.new()
	_watchtower_node.name = "watchtower_lamp"
	_watchtower_node.position = pos
	var pole_mat := StandardMaterial3D.new()
	pole_mat.albedo_color = Color("#343c3d"); pole_mat.metallic = 0.5; pole_mat.roughness = 0.65
	var pole := MeshInstance3D.new()
	var pm := CylinderMesh.new(); pm.top_radius = 0.06; pm.bottom_radius = 0.08; pm.height = 3.0; pm.radial_segments = 8
	pole.mesh = pm; pole.position.y = 1.5; pole.material_override = pole_mat
	pole.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_watchtower_node.add_child(pole)
	var head := MeshInstance3D.new()
	var hm := BoxMesh.new(); hm.size = Vector3(0.46, 0.28, 0.34)
	head.mesh = hm; head.position.y = 3.05; head.material_override = pole_mat
	head.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_watchtower_node.add_child(head)
	_watchtower_spot = SpotLight3D.new()
	_watchtower_spot.name = "WatchtowerSearchlight"
	_watchtower_spot.position = Vector3(0.0, 3.05, 0.0)
	_watchtower_spot.light_color = Color("#ffd68a")
	_watchtower_spot.spot_range = 32.0
	_watchtower_spot.spot_angle = 36.0
	_watchtower_spot.light_energy = 0.0
	_watchtower_spot.shadow_enabled = false
	_watchtower_spot.rotation_degrees = Vector3(-22.0, -35.0, 0.0)
	_watchtower_node.add_child(_watchtower_spot)
	host.world.add_child(_watchtower_node)
	host.marks["watchtower_lamp"] = _watchtower_node


func _spawn_sanctuary_beacons() -> void:
	if host == null or host.world == null:
		return
	var defs := [
		["lamp_gen_west_hill", "exp_beacon_west_hill", Vector3(-33.8, 2.75, 7.2)],
		["lamp_gen_east_levee", "exp_beacon_east_levee", Vector3(36.8, 1.85, 24.5)],
		["lamp_gen_north_hill", "exp_beacon_north_hill", Vector3(22.2, 2.10, -26.8)],
		["lamp_gen_temple_hill", "exp_beacon_temple_hill", Vector3(-9.5, 2.15, 44.8)],
		["lamp_gen_talang_west", "exp_beacon_talang_west", Vector3(-6.8, 0.95, 77.5)],
	]
	var pole_mat := StandardMaterial3D.new()
	pole_mat.albedo_color = Color("#3b4444"); pole_mat.roughness = 0.72; pole_mat.metallic = 0.45
	var gen_mat := StandardMaterial3D.new()
	gen_mat.albedo_color = Color("#7d4029"); gen_mat.roughness = 0.78
	var bulb_mat := StandardMaterial3D.new()
	bulb_mat.albedo_color = Color("#ffe088"); bulb_mat.emission_enabled = true; bulb_mat.emission = Color("#ffb64c"); bulb_mat.emission_energy_multiplier = 2.0
	for d in defs:
		var bid := str(d[0])
		var pos: Vector3 = host.world.get_meta(str(d[1]), d[2])
		var node := Node3D.new()
		node.name = bid
		node.position = pos
		var gen := MeshInstance3D.new()
		var gm := BoxMesh.new(); gm.size = Vector3(0.58, 0.56, 0.44)
		gen.mesh = gm; gen.position.y = 0.28; gen.material_override = gen_mat
		gen.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.add_child(gen)
		var pole := MeshInstance3D.new()
		var pm := CylinderMesh.new(); pm.top_radius = 0.05; pm.bottom_radius = 0.07; pm.height = 3.2; pm.radial_segments = 8
		pole.mesh = pm; pole.position.y = 1.6; pole.material_override = pole_mat
		pole.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.add_child(pole)
		var head := MeshInstance3D.new()
		var hm := BoxMesh.new(); hm.size = Vector3(0.38, 0.22, 0.22)
		head.mesh = hm; head.position.y = 3.15; head.material_override = bulb_mat.duplicate()
		head.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.add_child(head)
		var ol := OmniLight3D.new()
		ol.name = "BeaconGlow"
		ol.light_color = Color("#ffbf6a")
		ol.omni_range = 16.0
		ol.omni_attenuation = 1.15
		ol.shadow_enabled = false
		ol.position.y = 3.0
		ol.light_energy = 2.4 if (host.rpg != null and host.rpg.lit_beacons.has(bid)) else 0.0
		node.add_child(ol)
		host.world.add_child(node)
		host.marks[bid] = node
		_beacon_nodes[bid] = node
		_beacon_lights[bid] = ol


func _spawn_cursed_totems() -> void:
	if host == null or host.world == null:
		return
	var defs := [
		["totem_west_orchard", "exp_totem_west_orchard", Vector3(-26.2, 1.35, 23.0), "g04"],
		["totem_east_basin", "exp_totem_east_basin", Vector3(24.8, -0.92, 31.2), "g01"],
		["totem_north_bank", "exp_totem_north_bank", Vector3(-14.2, 0.85, -31.0), "g05"],
		["totem_temple_ridge", "exp_totem_temple_ridge", Vector3(-14.5, 2.15, 55.8), "g02"],
		["totem_talang_mound", "exp_totem_talang_mound", Vector3(24.0, 2.85, 91.5), "g08"],
	]
	var stake_mat := StandardMaterial3D.new()
	stake_mat.albedo_color = Color("#2c2422"); stake_mat.roughness = 0.94
	var cloth_mat := StandardMaterial3D.new()
	cloth_mat.albedo_color = Color("#7e261f"); cloth_mat.roughness = 0.88
	var ember_mat := StandardMaterial3D.new()
	ember_mat.albedo_color = Color("#ff5b3b"); ember_mat.emission_enabled = true; ember_mat.emission = Color("#d93622"); ember_mat.emission_energy_multiplier = 2.2
	for d in defs:
		var tid := str(d[0])
		var pos: Vector3 = host.world.get_meta(str(d[1]), d[2])
		var node := Node3D.new()
		node.name = tid
		node.position = pos
		node.set_meta("bestiary", str(d[3]))
		var stake := MeshInstance3D.new()
		var cm := CylinderMesh.new(); cm.top_radius = 0.05; cm.bottom_radius = 0.11; cm.height = 1.95; cm.radial_segments = 7
		stake.mesh = cm; stake.position.y = 0.95; stake.rotation.z = 0.09; stake.material_override = stake_mat
		stake.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.add_child(stake)
		var bar := MeshInstance3D.new()
		var bm := BoxMesh.new(); bm.size = Vector3(0.68, 0.10, 0.08)
		bar.mesh = bm; bar.position.y = 1.48; bar.rotation.z = -0.14; bar.material_override = stake_mat
		bar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.add_child(bar)
		var rib := MeshInstance3D.new()
		var rm := BoxMesh.new(); rm.size = Vector3(0.14, 0.72, 0.03)
		rib.mesh = rm; rib.position = Vector3(0.22, 1.12, 0.05); rib.material_override = cloth_mat
		rib.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.add_child(rib)
		var ember := MeshInstance3D.new()
		var sm := SphereMesh.new(); sm.radius = 0.09; sm.height = 0.18
		ember.mesh = sm; ember.position = Vector3(0.0, 1.72, 0.08); ember.material_override = ember_mat
		ember.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.add_child(ember)
		if host.rpg != null and host.rpg.purged_totems.has(tid):
			node.visible = false
		host.world.add_child(node)
		host.marks[tid] = node
		_totem_nodes[tid] = node
		_totem_embers[tid] = ember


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
	# G05 Krahang glides over eastern paddies & East Sunken Basin/Watchtower during storms or east exploration
	if _krahang != null and is_instance_valid(_krahang):
		var east_visit: bool = host.p != null and host.p.global_position.x > 18.0
		var storm: bool = str(current_weather()["id"]) in ["heavy_rain", "storm_night"] or east_visit
		_krahang.visible = storm
		if storm:
			var kt: float = host.elapsed * 0.25
			var cx: float = 28.0 if east_visit else 18.0
			_krahang.position = Vector3(cx + sin(kt) * 9.0, 5.4 + sin(kt * 2.3) * 0.65, 24.0 + cos(kt * 0.7) * 11.0)
			_krahang.rotation.y = kt + PI * 0.5
			if host.p and (_krahang.global_position.distance_to(host.p.global_position) < 24.0 or host.rpg.echo_pulse_t > 0.0):
				host.rpg.discover_bestiary("g05", host)
	# Hillside Preta silhouette on West Hilltop
	if _hill_preta != null and is_instance_valid(_hill_preta) and not _hill_preta_seen and host.p != null:
		var pd_hp: float = _hill_preta.global_position.distance_to(host.p.global_position)
		_hill_preta.visible = (host.p.global_position.x < -22.0 and pd_hp < 22.0)
		if _hill_preta.visible and pd_hp < 7.5:
			_hill_preta_seen = true
			_hill_preta.visible = false
			host.rpg.discover_bestiary("g02", host)
			if host.horror: host.horror.jumpscare(0.45, "sting")
			host.ui.say(host.t("เงาผีร่างสูงยืนมองมาจากยอดเนินตะวันตก — วูบเดียวก็หายไปกับม่านฝน", "A gaunt silhouette watched from West Hilltop — gone in the blink of the rain."))
	# Hidden house stash glint pulse (brighter during Echo Trace or lantern high-beam)
	var boost_glint: bool = float(host.rpg.echo_pulse_t) > 0.0 or bool(host.rpg.lantern_high_beam)
	for sid in _stash_glints:
		var sg: MeshInstance3D = _stash_glints[sid]
		if not is_instance_valid(sg): continue
		var opened: bool = host.rpg.looted_stashes.has(sid)
		sg.visible = not opened
		if not opened:
			sg.position.y = 0.24 + 0.04 * sin(host.elapsed * (5.2 if boost_glint else 2.2) + float(absi(sid.hash()) % 9))
			var smat := sg.material_override as StandardMaterial3D
			if smat != null:
				smat.emission_energy_multiplier = 3.6 if boost_glint else 1.5
	# Sanctuary Floodlight Beacon safe aura (drain dread, restore stamina, repel ghost) + 2.6s sputter ramp
	for bid in _beacon_lights:
		var bl: OmniLight3D = _beacon_lights[bid]
		var bn: Node3D = _beacon_nodes.get(bid, null) as Node3D
		if not is_instance_valid(bl) or not is_instance_valid(bn): continue
		var is_lit: bool = host.rpg.lit_beacons.has(bid)
		if beacon_cranking.has(bid):
			var rem: float = float(beacon_cranking[bid]) - dt
			if rem <= 0.0:
				beacon_cranking.erase(bid)
			else:
				beacon_cranking[bid] = rem
				var prog_b := 1.0 - (rem / 2.6)
				bl.light_energy = (0.35 + prog_b * 2.0) * (0.45 + 0.55 * absf(sin(host.elapsed * 29.0)))
		else:
			bl.light_energy = (2.35 + 0.15 * sin(host.elapsed * 9.0)) if is_lit else 0.0
		if is_lit and host.p != null and bn.global_position.distance_to(host.p.global_position) <= 8.0:
			if host.horror: host.horror.dread = maxf(0.0, float(host.horror.dread) - 0.18 * dt)
			host.stamina = minf(float(host.stamina_max), float(host.stamina) + 14.0 * dt)
		if is_lit and host.actors.has("ghost") and is_instance_valid(host.actors.ghost) and host.actors.ghost.visible:
			var g_to: Vector3 = host.actors.ghost.global_position - bn.global_position
			g_to.y = 0.0
			if g_to.length() > 0.05 and g_to.length() < 7.0:
				host.actors.ghost.global_position += g_to.normalized() * 3.0 * dt
	# Watchtower searchlight sweep when activated
	if _watchtower_spot != null and is_instance_valid(_watchtower_spot):
		var sr_on: bool = float(host.rpg.survey_reveal_t) > 0.0
		_watchtower_spot.light_energy = lerpf(_watchtower_spot.light_energy, 3.4 if sr_on else 0.0, minf(1.0, dt * 3.0))
		if sr_on:
			_watchtower_spot.rotation_degrees.y = -35.0 + sin(host.elapsed * 0.65) * 48.0
	# Cursed Totem ember pulse
	for tid in _totem_embers:
		var te: MeshInstance3D = _totem_embers[tid]
		var tn: Node3D = _totem_nodes.get(tid, null) as Node3D
		var purged: bool = host.rpg.purged_totems.has(tid)
		if is_instance_valid(tn) and tn.visible == purged:
			tn.visible = not purged
		if is_instance_valid(te) and not purged:
			var ts := 0.85 + 0.25 * sin(host.elapsed * 4.5 + float(absi(tid.hash()) % 7))
			te.scale = Vector3.ONE * ts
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
	# Smooth fog/ambient darkness curve (calm -> storm/hunt -> indoors/chamber) scaled by user brightness
	if _env_mat != null and host.inv.stage not in ["entry"]:
		var w := current_weather()
		var br: float = clampf(float(host.rpg.brightness_mult), 0.75, 1.45)
		var in_chamber: bool = host.p != null and host.p.global_position.y < -1.2
		var under_roof: bool = host.p != null and host.get("haunt_director") != null and host.haunt_director.is_under_roof(host.p.global_position)
		var is_hunt: bool = (host.inv.stage in ["listen", "act3", "rally", "ch2a3"]) or (str(w["id"]) in ["heavy_rain", "storm_night"]) or (int(host.get("rush_state")) > 0)
		var t_amb: float = 0.22 if (in_chamber or under_roof) else (0.28 if is_hunt else 0.48)
		var t_sun: float = 0.15 if (in_chamber or under_roof) else (0.20 if is_hunt else 0.45)
		var t_fog_b: float = 10.0 if (in_chamber or under_roof) else (12.0 if is_hunt else 22.0)
		# Keep Mali's market introduction comfortably readable
		if host.p != null and not is_hunt and not in_chamber and host.p.global_position.z < 5.0 and absf(host.p.global_position.x) < 6.0:
			t_amb = maxf(t_amb, 0.44)
		_env_mat.fog_density = lerpf(_env_mat.fog_density, float(w["fog_d"]), minf(1.0, dt * 0.22))
		_env_mat.fog_light_color = _env_mat.fog_light_color.lerp(w["fog"], minf(1.0, dt * 0.22))
		_env_mat.ambient_light_energy = lerpf(_env_mat.ambient_light_energy, t_amb * br, minf(1.0, dt * 0.45))
		_env_mat.fog_depth_begin = lerpf(_env_mat.fog_depth_begin, t_fog_b, minf(1.0, dt * 0.35))
		if _sun_ref != null and is_instance_valid(_sun_ref):
			_sun_ref.light_energy = lerpf(_sun_ref.light_energy, t_sun * br, minf(1.0, dt * 0.45))


func label_for_interact(id: String) -> String:
	for n in RPGStateScript.LORE_NOTES:
		if n["id"] == id:
			return host.t(n["title_th"], n["title_en"])
	for st in SUPPLY_STATIONS:
		if st["id"] == id:
			return host.t(st["th"], st["en"])
	if id == "watchtower_lamp":
		var sr_on: bool = host != null and host.rpg != null and float(host.rpg.survey_reveal_t) > 0.0
		return host.t("เปิดไฟฉายหอสังเกตการณ์ (ส่องแผนที่ 45 วิ)" if not sr_on else "ไฟหอสังเกตการณ์กำลังส่อง", "Activate watchtower searchlight (45s map reveal)" if not sr_on else "Watchtower searchlight sweeping")
	if id.begins_with("stash_"):
		var sn_l: Node3D = _stash_nodes.get(id, null) as Node3D
		if sn_l != null and bool(sn_l.get_meta("padlocked", false)):
			return host.t("ค้นกล่องล็อก (ลวดทองแดง / ทุบ / มีดอัปเกรด)", "Unlock stash (Copper / Smash / Upgraded Knife)")
		return host.t("ค้นของซ่อนในบ้าน", "Search hidden stash")
	if id.begins_with("lamp_gen_"):
		var lit: bool = host != null and host.rpg != null and host.rpg.lit_beacons.has(id)
		return host.t("ไฟสปอตไลต์กันภัย (จุดแล้ว)" if lit else "จุดไฟสปอตไลต์กันภัย", "Sanctuary beacon (Lit)" if lit else "Ignite sanctuary floodlight")
	if id.begins_with("totem_"):
		return host.t("ปลด/ทำลายเสาอาคม", "Unbind cursed totem")
	return ""


func _open_stash(sid: String, smashed_lock: bool = false) -> bool:
	if host == null or host.rpg == null or not _stash_nodes.has(sid):
		return false
	if host.rpg.looted_stashes.has(sid):
		host.ui.say(host.t("กล่องนี้ค้นหมดแล้ว", "This stash is already empty."))
		return false
	var sn: Node3D = _stash_nodes[sid]
	var idx: int = int(sn.get_meta("stash_idx", 0))
	var cursed: bool = bool(sn.get_meta("cursed", false))
	var padlocked: bool = bool(sn.get_meta("padlocked", false))
	var bonus_lock := false
	if padlocked:
		if smashed_lock:
			bonus_lock = true
			sn.set_meta("padlocked", false)
			if _padlock_nodes.has(sid) and is_instance_valid(_padlock_nodes[sid]):
				(_padlock_nodes[sid] as Node3D).visible = false
			if host.get("haunt_director") != null:
				host.haunt_director.alert_noise(sn.global_position, 22.0)
			if host.ambience and host.ambience.has_method("play_sfx"):
				host.ambience.play_sfx("res://assets/audio/pipe_clang.ogg", -5.0, 0.06, 0.04)
		elif host.rpg.unlocked_upgrades.has("upg_knife"):
			bonus_lock = true
			sn.set_meta("padlocked", false)
			if _padlock_nodes.has(sid) and is_instance_valid(_padlock_nodes[sid]):
				(_padlock_nodes[sid] as Node3D).visible = false
			host.ui.say(host.t("มีดอัปเกรดตัดแม่กุญแจออกเงียบกริบ!", "Your upgraded blade snaps the padlock silently!"))
		elif int(host.rpg.copper_wire) >= 1:
			host.rpg.copper_wire -= 1
			bonus_lock = true
			sn.set_meta("padlocked", false)
			if _padlock_nodes.has(sid) and is_instance_valid(_padlock_nodes[sid]):
				(_padlock_nodes[sid] as Node3D).visible = false
			host.ui.say(host.t("ใช้ลวดทองแดงงัดแม่กุญแจออกเงียบๆ", "Picked the padlock silently with copper wire."))
		else:
			host.ui.say(host.t("แม่กุญแจเหล็กล็อกแน่น! ใช้ลวดทองแดงงัด หรือฟาดทุบด้วยอาวุธ", "Padlocked shut! Use copper wire to pick it or smash it open with a melee swing."))
			return false
	host.rpg.looted_stashes[sid] = true
	if _stash_glints.has(sid) and is_instance_valid(_stash_glints[sid]):
		(_stash_glints[sid] as Node3D).visible = false
	var mult := 2 if (cursed or bonus_lock) else 1
	var loot_th := ""
	var loot_en := ""
	match idx % 6:
		0:
			host.rpg.batteries = mini(host.rpg.max_resource_cap(10), host.rpg.batteries + 1 * mult)
			host.rpg.lamp_oil_unit = mini(8, host.rpg.lamp_oil_unit + 1)
			loot_th = "ถ่าน AA +%d · น้ำมัน +1" % mult; loot_en = "+%d AA Battery · +1 Oil" % mult
		1:
			host.rpg.sacred_thread = mini(host.rpg.max_resource_cap(8), host.rpg.sacred_thread + 1 * mult)
			host.rpg.copper_wire = mini(host.rpg.max_resource_cap(8), host.rpg.copper_wire + 1)
			loot_th = "สายสิญจน์ +%d · ทองแดง +1" % mult; loot_en = "+%d Thread · +1 Copper" % mult
		2:
			host.rpg.herbs_stock = mini(10, host.rpg.herbs_stock + 1 * mult)
			host.rpg.lamp_oil = minf(100.0, host.rpg.lamp_oil + 25.0 * mult)
			loot_th = "สมุนไพร +%d · น้ำมันตะเกียง +%d%%" % [mult, 25 * mult]; loot_en = "+%d Herbs · +%d%% Oil" % [mult, 25 * mult]
		3:
			host.rpg.relic_count += 1
			host.inv.trust = mini(8, host.inv.trust + 1)
			host.rpg.batteries = mini(host.rpg.max_resource_cap(10), host.rpg.batteries + 2)
			host.rpg.sacred_thread = mini(host.rpg.max_resource_cap(8), host.rpg.sacred_thread + 2)
			loot_th = "เครื่องรางทองเหลือง +1! (ถ่าน/สายสิญจน์ x2)"; loot_en = "+1 Brass Spirit Relic! (x2 Supplies)"
		4:
			if not host.ui.inv_items.has("item_flare_c"):
				host.ui.add_inventory("item_flare_c", host.t("ลูกพลุสีแดง", "Red Flare Shell"))
				loot_th = "ลูกพลุสีแดง +1!"; loot_en = "+1 Red Flare Shell!"
			else:
				host.rpg.copper_wire = mini(host.rpg.max_resource_cap(8), host.rpg.copper_wire + 2)
				loot_th = "ทองแดง +2"; loot_en = "+2 Copper Wire"
		_:
			host.rpg.herbs_stock = mini(10, host.rpg.herbs_stock + 1 * mult)
			host.rpg.batteries = mini(host.rpg.max_resource_cap(10), host.rpg.batteries + 1)
			loot_th = "สมุนไพร +%d · ถ่าน +1" % mult; loot_en = "+%d Herbs · +1 Battery" % mult
	if bonus_lock:
		host.rpg.relic_count += 1
		loot_th = "เครื่องรางทองเหลือง +1! · " + loot_th
		loot_en = "+1 Spirit Relic! · " + loot_en
	var xp_amt := 75 if bonus_lock else (60 if cursed else 28)
	if cursed:
		if host.horror:
			host.horror.dread = minf(1.0, float(host.horror.dread) + 0.12)
			host.horror.jumpscare(0.28, "sting2")
		var pool := ["g01", "g02", "g03", "g04", "g05", "g08"]
		host.rpg.discover_bestiary(pool[idx % pool.size()], host)
		host.ui.say(host.t("กล่องต้องสาป! ไอเย็นพุ่งใส่หน้า — แต่ได้ของคุ้ม: " + loot_th, "Cursed stash! Cold breath bursts out — double haul: " + loot_en))
	elif bonus_lock:
		host.ui.say(host.t("เปิดกล่องล็อกพิเศษสำเร็จ: " + loot_th, "Opened padlocked bonus stash: " + loot_en))
	else:
		host.ui.say(host.t("พบของซ่อนในบ้าน: " + loot_th, "Found hidden stash: " + loot_en))
	host.rpg.add_xp(xp_amt, host, host.t("ของซ่อน", "Hidden Stash"))
	if smashed_lock and host.get("input_cfg") != null:
		host.input_cfg.rumble(0.42, 0.55, 0.16, 1)
	if host.ambience and host.ambience.has_method("play_sfx"):
		host.ambience.play_sfx("res://assets/audio/pickup_item.ogg", -6.0, 0.06, 0.05)
	if host.get("rpg_ui") != null and host.rpg_ui.has_method("show_toast"):
		host.rpg_ui.show_toast(host.t(("ของต้องสาป! " if cursed else "ได้ของซ่อน: ") + loot_th, ("CURSED! " if cursed else "STASH: ") + loot_en), "loot")
	if host.has_method("save_game"):
		host.save_game()
	return true


func try_smash_padlock(pos: Vector3, fwd: Vector3, rng: float) -> bool:
	for sid in _stash_nodes:
		if host.rpg != null and host.rpg.looted_stashes.has(sid):
			continue
		var sn: Node3D = _stash_nodes[sid]
		if not is_instance_valid(sn) or not bool(sn.get_meta("padlocked", false)):
			continue
		var toc: Vector3 = sn.global_position - pos
		toc.y = 0.0
		var dc := toc.length()
		if dc < rng + 0.5 and (dc < 1.2 or fwd.dot(toc.normalized()) > 0.25):
			return _open_stash(sid, true)
	return false


func _ignite_beacon(bid: String) -> bool:
	if host == null or host.rpg == null or not _beacon_lights.has(bid):
		return false
	if host.rpg.lit_beacons.has(bid):
		if host.horror: host.horror.dread = maxf(0.0, float(host.horror.dread) - 0.15)
		host.stamina = float(host.stamina_max)
		host.ui.say(host.t("แสงไฟอุ่นยังส่องสว่างอยู่ — พักหายใจได้ชั่วครู่", "The floodlight burns steady — safe to catch your breath."))
		return true
	host.rpg.lit_beacons[bid] = true
	beacon_cranking[bid] = 2.6
	(_beacon_lights[bid] as OmniLight3D).light_energy = 1.25
	var bn: Node3D = _beacon_nodes.get(bid, null) as Node3D
	if bn != null and host.get("haunt_director") != null:
		host.haunt_director.alert_noise(bn.global_position, 26.0)
	host.inv.trust = mini(8, host.inv.trust + 1)
	if host.horror: host.horror.dread = maxf(0.0, float(host.horror.dread) - 0.20)
	host.rpg.add_xp(45, host, host.t("จุดไฟกันภัย", "Beacon Lit"))
	if host.get("input_cfg") != null:
		host.input_cfg.rumble_pulse(0.42, 0.58, 0.26, PackedInt32Array([55, 35, 55, 35, 95]), 1)
	if host.ambience and host.ambience.has_method("play_sfx"):
		if ResourceLoader.exists("res://assets/audio/boat_engine.ogg"):
			host.ambience.play_sfx("res://assets/audio/boat_engine.ogg", -9.0, 0.03, 0.78)
		host.ambience.play_sfx("res://assets/audio/ward_chime.ogg", -5.0, 0.04, 0.08)
	host.ui.say(host.t("หมุนเครื่องปั่นไฟติด! เสียงดังล่อเงารอบข้าง (%d/5)" % host.rpg.lit_beacons.size(), "Cranked the floodlight generator! The racket may draw spirits (%d/5)" % host.rpg.lit_beacons.size()))
	if host.has_method("save_game"):
		host.save_game()
	return true


func _purge_totem(tid: String, smashed: bool = false) -> bool:
	if host == null or host.rpg == null or not _totem_nodes.has(tid):
		return false
	if host.rpg.purged_totems.has(tid):
		return false
	host.rpg.purged_totems[tid] = true
	var tn: Node3D = _totem_nodes[tid]
	tn.visible = false
	var gid := str(tn.get_meta("bestiary", "g08"))
	host.rpg.discover_bestiary(gid, host)
	host.rpg.sacred_thread = mini(host.rpg.max_resource_cap(8), host.rpg.sacred_thread + 1)
	host.rpg.batteries = mini(host.rpg.max_resource_cap(10), host.rpg.batteries + 1)
	if host.horror: host.horror.dread = maxf(0.0, float(host.horror.dread) - 0.25)
	host.rpg.add_xp(65, host, host.t("ปลดเสาอาคม", "Totem Purged"))
	if host.get("input_cfg") != null:
		host.input_cfg.rumble(0.50, 0.68, 0.20, 2)
	if host.ambience and host.ambience.has_method("play_sfx"):
		host.ambience.play_sfx("res://assets/audio/ward_chime.ogg", -4.0, 0.05, 0.06)
		if smashed:
			host.ambience.play_sfx("res://assets/audio/pipe_clang.ogg", -5.0, 0.06, 0.04)
	host.ui.say(host.t(("ฟาดเสาอาคมแตกกระจาย! " if smashed else "คลายปมเสาอาคมสำเร็จ! ") + "ความหวาดผวาลดฮวบ (+1 สายสิญจน์/ถ่าน, %d/5)" % host.rpg.purged_totems.size(), ("Shattered the cursed totem! " if smashed else "Unbound the cursed totem! ") + "Dread fades (+1 Thread/Battery, %d/5)" % host.rpg.purged_totems.size()))
	if host.has_method("save_game"):
		host.save_game()
	return true


func try_smash_totem(pos: Vector3, fwd: Vector3, rng: float) -> bool:
	for tid in _totem_nodes:
		if host.rpg != null and host.rpg.purged_totems.has(tid):
			continue
		var tn: Node3D = _totem_nodes[tid]
		if not is_instance_valid(tn) or not tn.visible:
			continue
		var toc: Vector3 = tn.global_position - pos
		toc.y = 0.0
		var dc := toc.length()
		if dc < rng + 0.5 and (dc < 1.2 or fwd.dot(toc.normalized()) > 0.25):
			return _purge_totem(tid, true)
	return false


func try_interact(id: String) -> bool:
	if host == null or host.rpg == null:
		return false
	if id == "watchtower_lamp":
		host.rpg.survey_reveal_t = 45.0
		host.rpg.add_xp(40, host, host.t("เปิดไฟหอสังเกตการณ์", "Watchtower Activated"))
		if host.ambience and host.ambience.has_method("play_sfx"):
			host.ambience.play_sfx("res://assets/audio/ward_chime.ogg", -4.0, 0.04, 0.08)
		if host.get("haunt_director") != null and _watchtower_node != null:
			host.haunt_director.alert_noise(_watchtower_node.global_position, 24.0)
		host.ui.say(host.t("ไฟฉายหอสังเกตการณ์กวาดทั่วคุ้งคลอง — เปิดตำแหน่งกล่องซ่อนและวิญญาณบนแผนที่ 45 วินาที!", "Watchtower searchlight sweeps the basin — hidden stashes and spirits revealed on map for 45s!"))
		if host.get("rpg_ui") != null and host.rpg_ui.has_method("show_toast"):
			host.rpg_ui.show_toast(host.t("แผนที่สว่าง 45 วิ!", "MAP REVEALED 45s!"), "loot")
		if host.has_method("save_game"):
			host.save_game()
		return true
	for n in RPGStateScript.LORE_NOTES:
		if n["id"] == id:
			return host.rpg.read_lore(id, host)
	for st in SUPPLY_STATIONS:
		if st["id"] == id:
			return host.rpg.resupply_at(id, host)
	if id.begins_with("stash_"):
		return _open_stash(id)
	if id.begins_with("lamp_gen_"):
		return _ignite_beacon(id)
	if id.begins_with("totem_"):
		return _purge_totem(id, false)
	return false
