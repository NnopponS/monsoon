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

	# Helper to instantiate a bespoke Ta Lang GLB cleanly
	var place_glb := func(parent: Node3D, path: String, pos: Vector3, ry: float = 0.0, node_name: String = "") -> Node3D:
		if not ResourceLoader.exists(path):
			return null
		var inst: Node3D = (load(path) as PackedScene).instantiate()
		if node_name != "":
			inst.name = node_name
		inst.position = pos
		inst.rotation.y = ry
		parent.add_child(inst)
		return inst

	# --- the pier: bespoke hand-painted plank deck on creosoted stilts ---
	var pier_z := 76.0
	place_glb.call(root, "res://assets/models/talang/talang_pier.glb", Vector3(3.6, 0.0, pier_z), 0.0, "TaLang_pier")
	# walkable deck collision
	_solid(root, Vector3(3.6, 0.05, pier_z), Vector3(4.4, 0.12, 2.8))

	# --- three patched boat-shed houses on the east bank ---
	var sheds := [
		{"glb": "res://assets/models/talang/talang_shed_a.glb", "pos": Vector3(8.5, -0.42, 70.5), "ry": -0.35, "w": 3.6, "d": 3.0},
		{"glb": "res://assets/models/talang/talang_shed_b.glb", "pos": Vector3(9.5, -0.42, 76.8), "ry": 0.15, "w": 3.2, "d": 2.8},
		{"glb": "res://assets/models/talang/talang_shed_c.glb", "pos": Vector3(8.0, -0.42, 83.5), "ry": -0.1, "w": 3.8, "d": 3.2},
	]
	for sh in sheds:
		var shed := Node3D.new()
		shed.position = sh["pos"]
		shed.rotation.y = sh["ry"]
		root.add_child(shed)
		var w: float = sh["w"]; var dd: float = sh["d"]
		place_glb.call(shed, str(sh["glb"]), Vector3.ZERO, 0.0)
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

	# --- lashed bamboo & plank bridge west across the canal at z 74 ---
	place_glb.call(root, "res://assets/models/talang/talang_bridge.glb", Vector3(3.4, 0.0, 74.0), 0.0, "TaLang_bridge")
	_solid(root, Vector3(3.4, 0.02, 74.0), Vector3(5.6, 0.14, 0.55))

	# --- the old teak (ต้นตะเคียน): fluted trunk, buttress roots, sacred silk ribbons ---
	var teak := Node3D.new()
	teak.name = "TaLang_teak"
	teak.position = Vector3(10.5, -0.42, 88.5)
	root.add_child(teak)
	place_glb.call(teak, "res://assets/models/talang/talang_teak.glb", Vector3.ZERO, 0.0)
	_solid(teak, Vector3(0, 1.6, 0), Vector3(1.1, 3.2, 1.1))

	# --- graves without names: sculpted mud mounds & chamfered timber markers ---
	var graves_z := 92.5
	for gi in range(6):
		var gx := 7.0 + gi * 1.4
		var gz := graves_z + 0.4 * sin(gi * 1.7)
		place_glb.call(root, "res://assets/models/talang/talang_grave.glb", Vector3(gx, -0.42, gz), 0.08 * sin(gi * 2.1))

	# --- the sala by the pier: riverside timber pavilion with hurricane lamp ---
	var sala := Node3D.new()
	sala.position = Vector3(7.6, -0.42, 77.8)
	sala.rotation.y = 0.2
	root.add_child(sala)
	place_glb.call(sala, "res://assets/models/talang/talang_sala.glb", Vector3.ZERO, 0.0)
	_solid(sala, Vector3(0, 0.2, 0), Vector3(3.2, 0.12, 2.4))
	# hurricane lamp light — the one warm beacon in the settlement
	var glow := OmniLight3D.new()
	glow.light_color = Color(1.0, 0.72, 0.42)
	glow.light_energy = 1.15
	glow.omni_range = 6.2
	glow.position = Vector3(0.9, 0.65, 0.4)
	sala.add_child(glow)

	# --- scatter: crates, drying net rack ---
	for si in range(10):
		var sx3 := 6.5 + _rng.randf() * 5.0
		var sz3 := 68.0 + _rng.randf() * 18.0
		_pbox(root, Vector3(sx3, -0.28, sz3), Vector3(0.3 + _rng.randf() * 0.2, 0.25, 0.3), wood if si % 2 else wood2, _rng.randf() * 1.5)
	_pcyl(root, Vector3(6.2, 0.4, 80.5), 0.04, 1.2, darkwood)
	_pcyl(root, Vector3(7.4, 0.4, 80.5), 0.04, 1.2, darkwood)
	var netm := _pboxmat(Color(0.35, 0.33, 0.25))
	var net := _pbox(root, Vector3(6.8, 0.5, 80.5), Vector3(1.1, 0.7, 0.02), netm)
	net.rotation.z = 0.05

	# --- the red-dirt mound: higher ground east of the settlement ---
	var redm := _pboxmat(Color(0.39, 0.21, 0.13))
	var darkwood2 := _pboxmat(Color(0.23, 0.16, 0.11))
	_pbox(root, Vector3(16.5, 0.05, 92.0), Vector3(9.0, 1.3, 10.0), redm)
	_pbox(root, Vector3(16.8, 0.85, 92.3), Vector3(6.5, 0.7, 7.5), redm)
	for ri in range(5):
		var plank := _pbox(root, Vector3(12.4 - ri * 0.02, -0.28 + ri * 0.26, 88.6 + ri * 0.8), Vector3(1.5, 0.08, 0.9), darkwood2)
		plank.rotation.x = -0.18
	for gi2 in range(6):
		var mx := 14.6 + (gi2 % 3) * 2.1
		var mz := 90.4 + (gi2 / 3) * 3.2
		var gpath := "res://assets/models/talang/talang_grave_named.glb" if gi2 < 2 else "res://assets/models/talang/talang_grave.glb"
		place_glb.call(root, gpath, Vector3(mx, 1.24, mz), 0.0)
	# caretaker's timber & zinc work shelter on the mound
	place_glb.call(root, "res://assets/models/talang/talang_mound_shelter.glb", Vector3(19.5, 1.2, 95.5), 0.0)
	# shade trees
	for tp in [Vector3(14.0, 1.3, 95.8), Vector3(19.8, 1.3, 89.6)]:
		_pcyl(root, tp + Vector3(0, 0.9, 0), 0.14, 1.8, darkwood2)
		for ci in range(3):
			var cm2 := SphereMesh.new(); cm2.radius = 0.9 - ci * 0.15
			var can := MeshInstance3D.new()
			can.mesh = cm2
			can.material_override = _pboxmat(Color(0.14, 0.23, 0.17))
			can.position = tp + Vector3(0.3 * sin(ci * 2.1), 2.1 + ci * 0.35, 0.25 * cos(ci * 1.7))
			root.add_child(can)
	# collision so the player can actually climb and stand on the mound
	_solid(root, Vector3(16.5, 0.05, 92.0), Vector3(9.0, 1.3, 10.0))
	_solid(root, Vector3(16.8, 0.85, 92.3), Vector3(6.5, 0.7, 7.5))

	# --- the name-waiter (G10 Unnamed Watcher): translucent elder woodworker GLB ---
	var apparition: Node3D = place_glb.call(root, "res://assets/models/enemies/ghosts/g10_unnamed_watcher.glb", Vector3(9.9, -0.42, 87.6), 0.5, "name_waiter")
	if apparition == null:
		apparition = Node3D.new()
		apparition.name = "name_waiter"
		apparition.position = Vector3(9.9, -0.42, 87.6)
		apparition.rotation.y = 0.5
		root.add_child(apparition)

	# --- boundary collision walls ---
	_solid(root, Vector3(23.5, 1.0, 82.0), Vector3(1.0, 4.0, 40.0))
	_solid(root, Vector3(14.0, 1.0, 99.5), Vector3(20.0, 4.0, 1.0))
	_solid(root, Vector3(14.0, 1.0, 63.5), Vector3(20.0, 4.0, 1.0))
	_solid(root, Vector3(21.5, 1.0, 92.0), Vector3(1.0, 4.0, 16.0))
	print("TaLang built: pier, sheds, bridge, teak, graves, sala")
