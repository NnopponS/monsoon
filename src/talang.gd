extends Node3D
# Ta Lang (ตาล่าง) — the lower-pier settlement south of the temple, chapter 2
# act 1 stage. Patched boat-sheds, a plank bridge, the old teak where the
# name-waiter stands, and a row of graves with no names. Geometry only here;
# canon triggers wire in main.gd.

var _rng := RandomNumberGenerator.new()

func _pboxmat(col: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = 0.95
	return m

func _pbox(parent: Node3D, pos: Vector3, size: Vector3, mat: Material, ry: float = 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new(); bm.size = size
	mi.mesh = bm; mi.material_override = mat
	mi.position = pos; mi.rotation.y = ry
	parent.add_child(mi)
	return mi

func _pcyl(parent: Node3D, pos: Vector3, r: float, h: float, mat: Material, tilt: float = 0.0, axis: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = r; cm.bottom_radius = r; cm.height = h; cm.radial_segments = 10
	mi.mesh = cm; mi.material_override = mat
	mi.position = pos
	if axis != Vector3.ZERO:
		mi.rotation = axis * tilt
	parent.add_child(mi)
	return mi

func _solid(parent: Node3D, pos: Vector3, size: Vector3) -> void:
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new(); bs.size = size
	cs.shape = bs
	body.add_child(cs)
	body.position = pos
	parent.add_child(body)

func build(world: Node3D) -> void:
	_rng.seed = 2547
	var root := Node3D.new()
	root.name = "TaLang"
	world.add_child(root)
	var wood := _pboxmat(Color(0.20, 0.14, 0.09))
	var wood2 := _pboxmat(Color(0.26, 0.19, 0.12))
	var darkwood := _pboxmat(Color(0.15, 0.10, 0.06))
	var mudm := _pboxmat(Color(0.16, 0.12, 0.08))
	var zinc := _pboxmat(Color(0.30, 0.31, 0.33))
	var rust := _pboxmat(Color(0.28, 0.16, 0.10))

	# --- ground: the district slab, z 62..100, plus canal cut visual banks.
	# khlong_tan safety slabs stop at z62 — this continues the world south.
	_solid(root, Vector3(8.0, -0.56, 81.0), Vector3(44.0, 0.28, 38.0))
	# canal strip: the narrowed southern khlong runs x 1.5..5.5 from z 55 to z 95.
	# water visual — same body colour as the northern current, no lamp trails this far down.
	var water := ShaderMaterial.new()
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode cull_disabled;
uniform float surge=0.0;
varying vec3 wp;
void vertex(){wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){
 vec2 p=wp.xz;
 float phase=dot(p,vec2(.41,4.9))+.55*sin(p.x*1.9+p.y*.47)+TIME*(.66+surge*2.0);
 float wave=sin(phase)+.45*sin(dot(p,vec2(-1.4,8.1))-TIME*(.44+surge*1.3));
 float ripple=smoothstep(.86-surge*.28,1.36,wave)*.5;
 vec3 body=mix(vec3(.014,.038,.05),vec3(.033,.064,.076),.48+.22*wave);
 // surge floodwater: silt-choked, dark, torn foam on the crests
 body=mix(body,vec3(.048,.034,.02),surge*.6);
 ALBEDO=body; EMISSION=ripple*vec3(.018,.034,.042)+surge*ripple*vec3(.026,.028,.026);
 ROUGHNESS=.64-.1*ripple; METALLIC=.03;
 NORMAL=normalize(NORMAL+vec3(.016*cos(phase),.0,.024*sin(p.y*3.9+TIME)));
}"""
	water.shader = shader
	var wp := MeshInstance3D.new()
	var wplane := PlaneMesh.new(); wplane.size = Vector2(5.5, 86.0)
	wp.mesh = wplane
	wp.material_override = water
	wp.name = "TaLang_current"
	wp.position = Vector3(2.0, -0.38, 55.0)
	root.add_child(wp)
	# mud banks sloping into the canal — visual only, cheap tilted boxes
	for bz in range(14, 98, 4):
		var west := _pbox(root, Vector3(0.6, -0.5, float(bz)), Vector3(1.8, 0.3, 4.2), mudm)
		west.rotation.z = 0.28
		var east := _pbox(root, Vector3(6.3, -0.5, float(bz)), Vector3(1.8, 0.3, 4.2), mudm)
		east.rotation.z = -0.28
	# canal collision walls so the player can't walk on water
	_solid(root, Vector3(-0.9, -0.2, 55.0), Vector3(0.4, 1.6, 84.0))
	# east bank stays open — the pier is there; water itself is a fall-guard by depth.

	# --- the pier: plank deck on creosoted stilts reaching over the water ---
	var pier_z := 76.0
	for px in range(4):
		for pz2 in [-1.2, 1.2]:
			_pcyl(root, Vector3(2.2 + px * 0.9, -0.45, pier_z + pz2), 0.07, 1.3, darkwood)
	_pbox(root, Vector3(3.6, 0.12, pier_z), Vector3(4.4, 0.08, 2.8), wood)
	for pi in range(7):
		_pbox(root, Vector3(1.7 + pi * 0.62, 0.18, pier_z + 0.02 * sin(pi * 2.1)), Vector3(0.5, 0.03, 2.7), wood2, 0.02 * sin(pi * 1.3))
	# walkable deck collision
	_solid(root, Vector3(3.6, 0.05, pier_z), Vector3(4.4, 0.12, 2.8))
	# mooring post with a rope coil
	_pcyl(root, Vector3(4.9, 0.4, pier_z - 1.1), 0.06, 0.8, darkwood)
	var ropem := _pboxmat(Color(0.42, 0.35, 0.22))
	var coil := MeshInstance3D.new()
	var torus := TorusMesh.new(); torus.inner_radius = 0.06; torus.outer_radius = 0.12
	coil.mesh = torus; coil.material_override = ropem
	coil.position = Vector3(4.9, 0.45, pier_z - 1.1)
	coil.rotation.x = PI / 2
	root.add_child(coil)

	# --- three patched boat-shed houses on the east bank ---
	var sheds := [
		{"pos": Vector3(8.5, -0.42, 70.5), "ry": -0.35, "w": 3.6, "d": 3.0},
		{"pos": Vector3(9.5, -0.42, 76.8), "ry": 0.15, "w": 3.2, "d": 2.8},
		{"pos": Vector3(8.0, -0.42, 83.5), "ry": -0.1, "w": 3.8, "d": 3.2},
	]
	for sh in sheds:
		var shed := Node3D.new()
		shed.position = sh["pos"]
		shed.rotation.y = sh["ry"]
		root.add_child(shed)
		var w: float = sh["w"]; var dd: float = sh["d"]
		# stilted floor barely above mud — Ta Lang is poor even by Khlong Tan measure
		for sx in [-w / 2 + 0.3, w / 2 - 0.3]:
			for sz in [-dd / 2 + 0.3, dd / 2 - 0.3]:
				_pcyl(shed, Vector3(sx, 0.35, sz), 0.07, 0.9, darkwood)
		_pbox(shed, Vector3(0, 0.82, 0), Vector3(w, 0.08, dd), wood)
		# walls: woven bamboo panels with gaps — patched plank over the worst holes
		_pbox(shed, Vector3(0, 1.85, -dd / 2), Vector3(w, 2.0, 0.06), wood2)
		_pbox(shed, Vector3(-w / 2, 1.85, 0), Vector3(0.06, 2.0, dd), wood2)
		_pbox(shed, Vector3(w / 2, 1.85, 0), Vector3(0.06, 2.0, dd), wood2)
		_pbox(shed, Vector3(-w / 4 - 0.2, 1.85, dd / 2), Vector3(w / 2 - 0.4, 2.0, 0.06), wood2)
		_pbox(shed, Vector3(w / 4 + 0.35, 1.85, dd / 2), Vector3(w / 2 - 0.7, 2.0, 0.06), wood2)
		# patch plates: zinc and rust squares nailed over leaks — no two alike
		_pbox(shed, Vector3(-w / 4, 1.5, -dd / 2 - 0.04), Vector3(0.5, 0.6, 0.02), zinc, 0.06)
		_pbox(shed, Vector3(w / 3, 2.1, 0.03 + dd / 2), Vector3(0.4, 0.5, 0.02), rust, -0.04)
		# roof: low sagging zinc, one edge propped with a pole
		var roof := _pbox(shed, Vector3(0, 3.0, 0), Vector3(w + 0.6, 0.05, dd + 0.8), zinc)
		roof.rotation.x = 0.06
		roof.rotation.z = 0.04
		# collision: walls + floor
		_solid(shed, Vector3(0, 0.8, 0), Vector3(w, 0.1, dd))
		_solid(shed, Vector3(0, 1.85, -dd / 2), Vector3(w, 2.0, 0.12))
		_solid(shed, Vector3(-w / 2, 1.85, 0), Vector3(0.12, 2.0, dd))
		_solid(shed, Vector3(w / 2, 1.85, 0), Vector3(0.12, 2.0, dd))
	# a beached patched boat by the first shed, hull-up for repair
	if ResourceLoader.exists("res://assets/models/props/boat_hull.glb"):
		var hp: PackedScene = load("res://assets/models/props/boat_hull.glb")
		var hull: Node3D = hp.instantiate()
		hull.rotation.z = PI * 0.92
		hull.rotation.y = 0.4
		hull.position = Vector3(7.2, -0.1, 67.8)
		root.add_child(hull)

	# --- plank bridge west across the canal at z 74 — narrow, one-plank-plus-rail
	for bx in range(6):
		_pbox(root, Vector3(1.2 + bx * 0.95, 0.1 + 0.02 * sin(bx), 74.0), Vector3(0.9, 0.06, 0.5), wood, 0.03 * sin(bx * 3.0))
	_solid(root, Vector3(3.4, 0.02, 74.0), Vector3(5.6, 0.14, 0.55))
	_pcyl(root, Vector3(1.0, 0.5, 74.3), 0.05, 1.1, darkwood)
	_pcyl(root, Vector3(5.9, 0.5, 74.3), 0.05, 1.1, darkwood)
	_pbox(root, Vector3(3.45, 0.85, 74.3), Vector3(5.0, 0.05, 0.04), wood2)

	# --- the old teak (ต้นตะเคียน): thick gnarled trunk, wide dark canopy ---
	var teak := Node3D.new()
	teak.name = "TaLang_teak"
	teak.position = Vector3(10.5, -0.42, 88.5)
	root.add_child(teak)
	var bark := _pboxmat(Color(0.19, 0.13, 0.08))
	_pcyl(teak, Vector3(0, 1.6, 0), 0.55, 3.4, bark)
	_pcyl(teak, Vector3(0.5, 3.3, 0.2), 0.3, 2.2, bark, 0.5, Vector3(0, 0, 1))
	_pcyl(teak, Vector3(-0.4, 3.2, -0.3), 0.26, 2.0, bark, -0.45, Vector3(1, 0, 0))
	# root flares gripping the bank
	for ri in range(5):
		var ang := ri * TAU / 5.0
		var flare := _pbox(teak, Vector3(cos(ang) * 0.6, 0.25, sin(ang) * 0.6), Vector3(0.9, 0.5, 0.18), bark, ang)
		flare.rotation.z = 0.3
	# canopy: overlapping dark leaf masses
	var leafm := _pboxmat(Color(0.10, 0.16, 0.07))
	for ci in range(6):
		var ang2 := ci * TAU / 6.0 + 0.3
		var cn := MeshInstance3D.new()
		var cmesh := SphereMesh.new(); cmesh.radius = 1.6 + 0.4 * sin(ci * 2.0); cmesh.height = 2.2
		cn.mesh = cmesh; cn.material_override = leafm
		cn.position = Vector3(cos(ang2) * 1.6, 4.6 + 0.3 * sin(ci), sin(ang2) * 1.6)
		cn.scale.y = 0.55
		teak.add_child(cn)
	_solid(teak, Vector3(0, 1.6, 0), Vector3(1.1, 3.2, 1.1))
	# offerings at the teak foot — the name-waiter is fed, not feared
	var paper := _pboxmat(Color(0.55, 0.52, 0.44))
	_pbox(teak, Vector3(0.8, 0.06, 0.5), Vector3(0.2, 0.1, 0.2), _pboxmat(Color(0.35, 0.25, 0.15)))
	_pbox(teak, Vector3(0.8, 0.13, 0.5), Vector3(0.12, 0.03, 0.12), paper)
	for ii in range(3):
		_pcyl(teak, Vector3(0.65 + ii * 0.08, 0.2, 0.62), 0.005, 0.22, _pboxmat(Color(0.5, 0.2, 0.1)))

	# --- graves without names: wooden markers in a row, some tilted, one fresh ---
	var graves_z := 92.5
	for gi in range(6):
		var gx := 7.0 + gi * 1.4
		var gz := graves_z + 0.4 * sin(gi * 1.7)
		# mound
		var mound := MeshInstance3D.new()
		var mm := SphereMesh.new(); mm.radius = 0.5; mm.height = 0.9
		mound.mesh = mm; mound.material_override = mudm
		mound.position = Vector3(gx, -0.45, gz)
		mound.scale.y = 0.4
		root.add_child(mound)
		# plain wooden cross-marker, no inscription — that is the point
		var mk := _pbox(root, Vector3(gx, 0.15, gz - 0.55), Vector3(0.06, 0.7, 0.04), darkwood)
		mk.rotation.z = 0.08 * sin(gi * 2.3)
		mk.rotation.x = -0.06
		_pbox(root, Vector3(gx, 0.32, gz - 0.55), Vector3(0.34, 0.06, 0.04), darkwood).rotation.z = 0.08 * sin(gi * 2.3)

	# --- the sala by the pier: open shelter where the party sleeps act 1 ---
	var sala := Node3D.new()
	sala.position = Vector3(7.6, -0.42, 77.8)
	sala.rotation.y = 0.2
	root.add_child(sala)
	for sx2 in [-1.4, 1.4]:
		for sz2 in [-1.0, 1.0]:
			_pcyl(sala, Vector3(sx2, 1.1, sz2), 0.09, 2.4, darkwood)
	_pbox(sala, Vector3(0, 0.25, 0), Vector3(3.2, 0.1, 2.4), wood)
	var sroof := _pbox(sala, Vector3(0, 2.45, 0), Vector3(3.8, 0.06, 3.0), zinc)
	sroof.rotation.x = 0.08
	_solid(sala, Vector3(0, 0.2, 0), Vector3(3.2, 0.12, 2.4))
	# hurricane lamp inside — the one warm light in the settlement
	var lamp := MeshInstance3D.new()
	var lm := CylinderMesh.new(); lm.top_radius = 0.05; lm.bottom_radius = 0.07; lm.height = 0.22
	lamp.mesh = lm
	lamp.material_override = _pboxmat(Color(0.3, 0.25, 0.15))
	lamp.position = Vector3(0.9, 0.42, 0.4)
	sala.add_child(lamp)
	var glow := OmniLight3D.new()
	glow.light_color = Color(1.0, 0.72, 0.42)
	glow.light_energy = 0.9
	glow.omni_range = 5.5
	glow.position = Vector3(0.9, 0.6, 0.4)
	sala.add_child(glow)

	# --- scatter: crates, baskets, nets, a dog asleep by the pier ladder ---
	for si in range(10):
		var sx3 := 6.5 + _rng.randf() * 5.0
		var sz3 := 68.0 + _rng.randf() * 18.0
		_pbox(root, Vector3(sx3, -0.28, sz3), Vector3(0.3 + _rng.randf() * 0.2, 0.25, 0.3), wood if si % 2 else wood2, _rng.randf() * 1.5)
	# fishing nets drying on a rack
	_pcyl(root, Vector3(6.2, 0.4, 80.5), 0.04, 1.2, darkwood)
	_pcyl(root, Vector3(7.4, 0.4, 80.5), 0.04, 1.2, darkwood)
	var netm := _pboxmat(Color(0.35, 0.33, 0.25))
	var net := _pbox(root, Vector3(6.8, 0.5, 80.5), Vector3(1.1, 0.7, 0.02), netm)
	net.rotation.z = 0.05

	# --- the red-dirt mound: higher ground east of the settlement, where chapter 2
	# act 3 moves the nameless dead. red earth, stepped path, name boards appearing
	# as the village remembers (two carved by the caretaker's own hand in ch3) ---
	var redm := _pboxmat(Color(0.42, 0.22, 0.13))
	var darkwood2 := _pboxmat(Color(0.23, 0.16, 0.11))
	var freshwood := _pboxmat(Color(0.55, 0.42, 0.28))
	# mound body: two stacked slabs give a readable silhouette without a mesh sculpt
	_pbox(root, Vector3(16.5, 0.05, 92.0), Vector3(9.0, 1.3, 10.0), redm)
	_pbox(root, Vector3(16.8, 0.85, 92.3), Vector3(6.5, 0.7, 7.5), redm)
	# access ramp from the grave row: planks on the west face
	for ri in range(5):
		var plank := _pbox(root, Vector3(12.4 - ri * 0.02, -0.28 + ri * 0.26, 88.6 + ri * 0.8), Vector3(1.5, 0.08, 0.9), darkwood2)
		plank.rotation.x = -0.18
	# grave plots on the flat top — the row from below, moved up. first two carry
	# carved boards (Namwan, the great-grandmother); the rest still bare crosses
	for gi2 in range(6):
		var mx := 14.6 + (gi2 % 3) * 2.1
		var mz := 90.4 + (gi2 / 3) * 3.2
		var mm2 := SphereMesh.new(); mm2.radius = 0.5; mm2.height = 0.5
		var mound2 := MeshInstance3D.new()
		mound2.mesh = mm2; mound2.material_override = redm
		mound2.scale = Vector3(1.0, 0.45, 1.4)
		mound2.position = Vector3(mx, 1.28, mz)
		root.add_child(mound2)
		# marker post + crossbar
		_pbox(root, Vector3(mx, 1.85, mz - 0.7), Vector3(0.09, 1.0, 0.09), darkwood2)
		_pbox(root, Vector3(mx, 2.05, mz - 0.7), Vector3(0.55, 0.09, 0.09), darkwood2)
		if gi2 < 2:
			# carved name board under the crossbar — pale fresh wood against the red
			_pbox(root, Vector3(mx, 1.62, mz - 0.7), Vector3(0.7, 0.28, 0.05), freshwood)
	# small open shelter at the mound's edge: the caretaker's work roof
	for px2 in [Vector2(-1.2, -1.0), Vector2(1.2, -1.0), Vector2(-1.2, 1.0), Vector2(1.2, 1.0)]:
		_pbox(root, Vector3(19.5 + px2.x, 2.0, 95.5 + px2.y), Vector3(0.12, 1.7, 0.12), darkwood2)
	var roofm := _pboxmat(Color(0.3, 0.24, 0.18))
	var mroof := _pbox(root, Vector3(19.5, 3.0, 95.5), Vector3(3.2, 0.1, 2.8), roofm)
	mroof.rotation.x = 0.1
	# shade trees: two sparse canopies so the mound reads as a cared-for place
	for tp in [Vector3(14.0, 1.3, 95.8), Vector3(19.8, 1.3, 89.6)]:
		_pcyl(root, tp + Vector3(0, 0.9, 0), 0.14, 1.8, darkwood2)
		for ci in range(3):
			var cm2 := SphereMesh.new(); cm2.radius = 0.9 - ci * 0.15
			var can := MeshInstance3D.new()
			can.mesh = cm2
			can.material_override = _pboxmat(Color(0.16, 0.24, 0.12))
			can.position = tp + Vector3(0.3 * sin(ci * 2.1), 2.1 + ci * 0.35, 0.25 * cos(ci * 1.7))
			root.add_child(can)
	# collision so the player can actually climb and stand on the mound
	_solid(root, Vector3(16.5, 0.05, 92.0), Vector3(9.0, 1.3, 10.0))
	_solid(root, Vector3(16.8, 0.85, 92.3), Vector3(6.5, 0.7, 7.5))
	# --- the name-waiter: a motionless grey figure facing the teak, present from
	# the party's first arrival until the naming releases it. translucent, no
	# animation, no threat — canon says it only waits. main.gd drives visibility ---
	var apparition := Node3D.new()
	apparition.name = "name_waiter"
	var am := StandardMaterial3D.new()
	am.albedo_color = Color(0.55, 0.6, 0.62, 0.35)
	am.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	am.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	am.no_depth_test = false
	var atorso := MeshInstance3D.new()
	var atm := CapsuleMesh.new(); atm.radius = 0.15; atm.height = 0.9
	atorso.mesh = atm; atorso.material_override = am
	atorso.position = Vector3(0, 0.8, 0)
	apparition.add_child(atorso)
	var ahead := MeshInstance3D.new()
	var ahm := SphereMesh.new(); ahm.radius = 0.1; ahm.height = 0.18
	ahead.mesh = ahm; ahead.material_override = am
	ahead.position = Vector3(0, 1.38, 0)
	apparition.add_child(ahead)
	# feet dissolve — the lower half fades out entirely, the classic thai apparition cut
	var afade := MeshInstance3D.new()
	var afm := CylinderMesh.new(); afm.top_radius = 0.13; afm.bottom_radius = 0.02; afm.height = 0.5
	afade.mesh = afm; afade.material_override = am
	afade.position = Vector3(0, 0.25, 0)
	apparition.add_child(afade)
	apparition.position = Vector3(9.9, -0.42, 87.6)
	apparition.rotation.y = 0.5
	root.add_child(apparition)
	# --- boundary: the playable bowl ends at the mound back, the east tree line
	# and the south canal fade — invisible walls keep the player inside the fiction
	_solid(root, Vector3(23.5, 1.0, 82.0), Vector3(1.0, 4.0, 40.0))
	_solid(root, Vector3(14.0, 1.0, 99.5), Vector3(20.0, 4.0, 1.0))
	_solid(root, Vector3(14.0, 1.0, 63.5), Vector3(20.0, 4.0, 1.0))
	_solid(root, Vector3(21.5, 1.0, 92.0), Vector3(1.0, 4.0, 16.0))
	print("TaLang built: pier, sheds, bridge, teak, graves, sala")
