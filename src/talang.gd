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
	var root: Node3D = self if (get_parent() == world and name == "TaLang") else Node3D.new()
	if root != self:
		root.name = "TaLang"
		world.add_child(root)
	var _ds: Shader = load("res://assets/shaders/detail_surface.gdshader") if ResourceLoader.exists("res://assets/shaders/detail_surface.gdshader") else null
	var _mk_mat := func(col: Color, pw: float = 0.0, rgh: float = 0.88) -> Material:
		if _ds != null:
			var sm := ShaderMaterial.new()
			sm.shader = _ds
			sm.set_shader_parameter("base_color", col)
			sm.set_shader_parameter("plank_width", pw)
			sm.set_shader_parameter("grain_strength", 0.35)
			sm.set_shader_parameter("weathering", 0.28)
			sm.set_shader_parameter("rough", rgh)
			return sm
		return _pboxmat(col)
	var wood: Material = _mk_mat.call(Color("#704c33"), 0.20, 0.80)
	var wood2: Material = _mk_mat.call(Color("#8c6242"), 0.22, 0.78)
	var darkwood: Material = _mk_mat.call(Color("#4e3422"), 0.16, 0.84)
	var mudm: Material = _mk_mat.call(Color("#4c3a2b"), 0.0, 0.90)

	# --- ground: expanded district slab covering West-Bank Hamlet & Red Mound Tier-2 Summit ---
	_solid(root, Vector3(11.0, -0.56, 92.5), Vector3(62.0, 0.28, 59.0))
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
 float ripple=smoothstep(.82-surge*.28,1.34,wave)*.65;
 vec3 body=mix(vec3(.028,.075,.098),vec3(.058,.125,.148),.48+.22*wave);
 body=mix(body,vec3(.078,.055,.034),surge*.6);
 ALBEDO=body; EMISSION=ripple*vec3(.095,.145,.155)+surge*ripple*vec3(.04,.042,.038);
 ROUGHNESS=.52-.14*ripple; METALLIC=.06;
 NORMAL=normalize(NORMAL+vec3(.018*cos(phase),.0,.026*sin(p.y*3.9+TIME)));
}"""
	water.shader = shader
	var wp := MeshInstance3D.new()
	var wplane := PlaneMesh.new(); wplane.size = Vector2(5.5, 96.0)
	wp.mesh = wplane
	wp.material_override = water
	wp.name = "TaLang_current"
	wp.position = Vector3(2.0, -0.38, 60.0)
	root.add_child(wp)
	# Batched textured mud embankments sloping into canal (42 boxes -> 1 draw call)
	var bmm := MultiMesh.new()
	var bmesh := BoxMesh.new(); bmesh.size = Vector3(1.8, 0.3, 4.2)
	bmm.transform_format = MultiMesh.TRANSFORM_3D
	bmm.mesh = bmesh
	var bcount := 0
	for bz in range(14, 98, 4): bcount += 2
	bmm.instance_count = bcount
	var bi_idx := 0
	for bz in range(14, 98, 4):
		bmm.set_instance_transform(bi_idx, Transform3D(Basis.IDENTITY.rotated(Vector3.FORWARD, 0.28), Vector3(0.6, -0.5, float(bz))))
		bmm.set_instance_transform(bi_idx + 1, Transform3D(Basis.IDENTITY.rotated(Vector3.FORWARD, -0.28), Vector3(6.3, -0.5, float(bz))))
		bi_idx += 2
	var banks := MultiMeshInstance3D.new()
	banks.name = "TaLang_banks"
	banks.multimesh = bmm
	banks.material_override = mudm
	root.add_child(banks)
	_solid(root, Vector3(-20.0, 1.0, 92.0), Vector3(1.0, 4.0, 58.0))

	var place_glb := func(parent: Node3D, path: String, pos: Vector3, ry: float = 0.0, node_name: String = "", sc: float = 1.0) -> Node3D:
		if not ResourceLoader.exists(path):
			return null
		var inst: Node3D = (load(path) as PackedScene).instantiate()
		if node_name != "":
			inst.name = node_name
		inst.position = pos
		inst.rotation.y = ry
		if sc != 1.0:
			inst.scale = Vector3.ONE * sc
		parent.add_child(inst)
		return inst

	# --- the pier: bespoke hand-painted plank deck on creosoted stilts ---
	var pier_z := 76.0
	place_glb.call(root, "res://assets/models/talang/talang_pier.glb", Vector3(3.6, 0.0, pier_z), 0.0, "TaLang_pier")
	_solid(root, Vector3(3.6, 0.05, pier_z), Vector3(4.4, 0.12, 2.8))

	# --- three enterable patched boat-shed houses on the east bank (+Z doorway) ---
	var sheds := [
		{"glb": "res://assets/models/talang/talang_shed_a.glb", "pos": Vector3(8.5, -0.42, 70.5), "ry": -0.35, "w": 3.6, "d": 3.0, "id": "shed_a"},
		{"glb": "res://assets/models/talang/talang_shed_b.glb", "pos": Vector3(9.5, -0.42, 76.8), "ry": 0.15, "w": 3.2, "d": 2.8, "id": "shed_b"},
		{"glb": "res://assets/models/talang/talang_shed_c.glb", "pos": Vector3(8.0, -0.42, 83.5), "ry": -0.1, "w": 3.8, "d": 3.2, "id": "shed_c"},
	]
	var cps_tl: Array = world.get_meta("climb_points", [])
	for sh in sheds:
		var shed := Node3D.new()
		shed.position = sh["pos"]
		shed.rotation.y = sh["ry"]
		root.add_child(shed)
		var w: float = sh["w"]; var dd: float = sh["d"]
		place_glb.call(shed, str(sh["glb"]), Vector3.ZERO, 0.0)
		_solid(shed, Vector3(0, 0.8, 0), Vector3(w, 0.1, dd + 0.35))
		_solid(shed, Vector3(0, 1.85, -dd / 2), Vector3(w, 2.0, 0.12))
		_solid(shed, Vector3(-w / 2, 1.85, 0), Vector3(0.12, 2.0, dd))
		_solid(shed, Vector3(w / 2, 1.85, 0), Vector3(0.12, 2.0, dd))
		# Split +Z front wall leaving clear doorway gap [-0.55..+0.63]
		var lw: float = maxf(0.2, w * 0.5 - 0.55)
		var rw: float = maxf(0.2, w * 0.5 - 0.63)
		_solid(shed, Vector3(-w * 0.5 + lw * 0.5, 1.85, dd * 0.5), Vector3(lw, 2.0, 0.12))
		_solid(shed, Vector3(w * 0.5 - rw * 0.5, 1.85, dd * 0.5), Vector3(rw, 2.0, 0.12))
		# Walkable front ramp aligned with +Z steps (-0.42 -> +0.82)
		var ramp_b := StaticBody3D.new()
		var rcs := CollisionShape3D.new()
		var rbs := BoxShape3D.new(); rbs.size = Vector3(1.45, 0.10, 2.55)
		rcs.shape = rbs
		ramp_b.add_child(rcs)
		ramp_b.position = Vector3(0.0, 0.22, dd * 0.5 + 1.05)
		ramp_b.rotation.x = atan2(1.24, 2.2)
		shed.add_child(ramp_b)
		var foot_w: Vector3 = shed.transform * Vector3(0.0, 0.12, dd * 0.5 + 2.15)
		var lip_w: Vector3 = shed.transform * Vector3(0.0, 0.92, dd * 0.2)
		var in_dir := lip_w - foot_w; in_dir.y = 0.0
		cps_tl.append({"foot": foot_w, "lip": lip_w, "in": lip_w + in_dir.normalized() * 1.3})
		# Batched interior + hidden loot stash anchor
		var ist := SurfaceTool.new(); ist.begin(Mesh.PRIMITIVE_TRIANGLES)
		if world.has_method("_st_box"):
			world._st_box(ist, Vector3(-w * 0.28, 1.12, -dd * 0.22), Vector3(0.85, 0.56, 0.52), Color("#5c432d"))
			world._st_box(ist, Vector3(w * 0.28, 1.02, -dd * 0.25), Vector3(0.64, 0.44, 0.48), Color("#4b3c2a"), 0.08)
			world._st_box(ist, Vector3(0.0, 0.88, -dd * 0.30), Vector3(1.2, 0.04, 0.72), Color("#6a5c38"))
		var imi := MeshInstance3D.new()
		imi.name = "HouseInterior"
		imi.mesh = ist.commit()
		if world.has_method("_get_vc_mat"): imi.material_override = world._get_vc_mat()
		imi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		imi.visibility_range_end = 18.0
		shed.add_child(imi)
		var sta := Node3D.new(); sta.name = "loot_stash_a_" + str(sh["id"])
		sta.position = Vector3(-w * 0.26, 1.18, -dd * 0.20)
		shed.add_child(sta)
	world.set_meta("climb_points", cps_tl)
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

	# --- the old teak (ต้นตะเคียน) ---
	var teak := Node3D.new()
	teak.name = "TaLang_teak"
	teak.position = Vector3(10.5, -0.42, 88.5)
	root.add_child(teak)
	place_glb.call(teak, "res://assets/models/talang/talang_teak.glb", Vector3.ZERO, 0.0)
	_solid(teak, Vector3(0, 1.6, 0), Vector3(1.1, 3.2, 1.1))

	# --- graves without names ---
	var graves_z := 92.5
	for gi in range(6):
		var gx := 7.0 + gi * 1.4
		var gz := graves_z + 0.4 * sin(gi * 1.7)
		place_glb.call(root, "res://assets/models/talang/talang_grave.glb", Vector3(gx, -0.42, gz), 0.08 * sin(gi * 2.1))

	# --- the sala by the pier ---
	var sala := Node3D.new()
	sala.position = Vector3(7.6, -0.42, 77.8)
	sala.rotation.y = 0.2
	root.add_child(sala)
	place_glb.call(sala, "res://assets/models/talang/talang_sala.glb", Vector3.ZERO, 0.0)
	_solid(sala, Vector3(0, 0.2, 0), Vector3(3.2, 0.12, 2.4))
	var glow := OmniLight3D.new()
	glow.light_color = Color("#ffba66")
	glow.light_energy = 1.65
	glow.omni_range = 12.0
	glow.shadow_enabled = false
	glow.position = Vector3(0.9, 1.35, 0.4)
	sala.add_child(glow)

	# --- Phase 6 PBD graphic storytelling props, lighting & sculpted embankments ---
	place_glb.call(root, "res://assets/models/props/pbd_neon_sign_pier.glb", Vector3(6.4, 2.75, 74.2), -PI * 0.45, "TaLang_pier_sign", 0.9)
	place_glb.call(root, "res://assets/models/props/pbd_utility_pole.glb", Vector3(6.2, -0.42, 68.4), -PI * 0.5)
	place_glb.call(root, "res://assets/models/props/pbd_utility_pole.glb", Vector3(6.3, -0.42, 81.8), -PI * 0.5)
	place_glb.call(root, "res://assets/models/props/pbd_market_tarp.glb", Vector3(9.8, -0.42, 73.4), -0.25, "", 0.85)
	place_glb.call(root, "res://assets/models/props/pbd_sandbag_wall.glb", Vector3(5.8, -0.42, 71.2), 1.45)
	place_glb.call(root, "res://assets/models/props/pbd_water_drum.glb", Vector3(7.4, -0.42, 80.2), 0.7)
	place_glb.call(root, "res://assets/models/props/pbd_zinc_barricade.glb", Vector3(11.6, -0.42, 79.8), -1.35, "", 0.9)
	for bp in [Vector3(5.9, -0.42, 69.2), Vector3(5.8, -0.42, 78.6), Vector3(5.9, -0.42, 86.2), Vector3(1.1, -0.42, 72.0), Vector3(1.0, -0.42, 80.5)]:
		place_glb.call(root, "res://assets/models/props/pbd_boulder_cluster.glb", bp, bp.z * 0.7, "", 0.95)
	# Overhead glowing warm string-lights linking pier poles (18 meshes -> 2 MultiMeshInstance3Ds)
	var wire_m := _pboxmat(Color("#1d2426"))
	var bulb_m := StandardMaterial3D.new()
	bulb_m.albedo_color = Color("#ffe088")
	bulb_m.emission_enabled = true
	bulb_m.emission = Color("#ffb64c")
	bulb_m.emission_energy_multiplier = 2.4
	var b_mm := MultiMesh.new(); b_mm.transform_format = MultiMesh.TRANSFORM_3D
	var b_sp := SphereMesh.new(); b_sp.radius = 0.08; b_sp.height = 0.16; b_sp.radial_segments = 8; b_sp.rings = 4
	b_mm.mesh = b_sp; b_mm.instance_count = 9
	var w_mm := MultiMesh.new(); w_mm.transform_format = MultiMesh.TRANSFORM_3D
	var w_bx := BoxMesh.new(); w_bx.size = Vector3(0.02, 0.02, 1.75)
	w_mm.mesh = w_bx; w_mm.instance_count = 9
	for bi in range(9):
		var t := float(bi) / 8.0
		var bz := lerpf(68.4, 81.8, t)
		var sag := sin(t * PI) * 0.65
		b_mm.set_instance_transform(bi, Transform3D(Basis.IDENTITY, Vector3(6.25, 3.6 - sag, bz)))
		w_mm.set_instance_transform(bi, Transform3D(Basis.IDENTITY, Vector3(6.25, 3.68 - sag, bz)))
	var b_mmi := MultiMeshInstance3D.new()
	b_mmi.name = "TaLang_FestoonBulbs"; b_mmi.multimesh = b_mm; b_mmi.material_override = bulb_m
	b_mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(b_mmi)
	var w_mmi := MultiMeshInstance3D.new()
	w_mmi.name = "TaLang_FestoonWires"; w_mmi.multimesh = w_mm; w_mmi.material_override = wire_m
	w_mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(w_mmi)
	# Broad warm unshadowed practical lights along Ta Lang pier, sheds, and sacred teak tree
	for pl_cfg in [
		[Vector3(5.0, 3.2, 68.5), Color("#ffbf6a"), 1.55, 13.0],
		[Vector3(5.2, 2.8, 75.8), Color("#6fe8f8"), 1.10, 11.0],
		[Vector3(10.2, 2.8, 86.8), Color("#ffb258"), 1.45, 12.5],
	]:
		var tl := OmniLight3D.new()
		tl.position = pl_cfg[0]
		tl.light_color = pl_cfg[1]
		tl.light_energy = pl_cfg[2]
		tl.omni_range = pl_cfg[3]
		tl.shadow_enabled = false
		root.add_child(tl)

	# --- scatter: crates, drying net rack ---
	for si in range(10):
		var sx3 := 6.5 + _rng.randf() * 5.0
		var sz3 := 68.0 + _rng.randf() * 18.0
		_pbox(root, Vector3(sx3, -0.28, sz3), Vector3(0.3 + _rng.randf() * 0.2, 0.25, 0.3), wood if si % 2 else wood2, _rng.randf() * 1.5)
	_pcyl(root, Vector3(6.2, 0.4, 80.5), 0.04, 1.2, darkwood)
	_pcyl(root, Vector3(7.4, 0.4, 80.5), 0.04, 1.2, darkwood)
	var netm: Material = _mk_mat.call(Color("#6f664b"), 0.08, 0.88)
	var net := _pbox(root, Vector3(6.8, 0.5, 80.5), Vector3(1.1, 0.7, 0.02), netm)
	net.rotation.z = 0.05

	# --- the red-dirt mound: higher ground east of the settlement ---
	var redm: Material = _mk_mat.call(Color("#7a442c"), 0.0, 0.88)
	var darkwood2: Material = _mk_mat.call(Color("#543825"), 0.18, 0.82)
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
	place_glb.call(root, "res://assets/models/talang/talang_mound_shelter.glb", Vector3(19.5, 1.2, 95.5), 0.0)
	# Real hand-painted broadleaf trees replacing primitive SphereMesh balls
	place_glb.call(root, "res://assets/models/flora/tree_v0.glb", Vector3(14.0, 1.15, 95.8), 0.6, "", 0.82)
	place_glb.call(root, "res://assets/models/flora/tree_v1.glb", Vector3(19.8, 1.15, 89.6), 2.1, "", 0.78)
	_solid(root, Vector3(16.5, 0.05, 92.0), Vector3(9.0, 1.3, 10.0))
	_solid(root, Vector3(16.8, 0.85, 92.3), Vector3(6.5, 0.7, 7.5))

	# --- the name-waiter (G10 Unnamed Watcher) ---
	var apparition: Node3D = place_glb.call(root, "res://assets/models/enemies/ghosts/g10_unnamed_watcher.glb", Vector3(9.9, -0.42, 87.6), 0.5, "name_waiter")
	if apparition == null:
		apparition = Node3D.new()
		apparition.name = "name_waiter"
		apparition.position = Vector3(9.9, -0.42, 87.6)
		apparition.rotation.y = 0.5
		root.add_child(apparition)

	# --- Red Mound Tier-2 Summit (+2.85m) with enterable ruin house ---
	var summit_st := SurfaceTool.new(); summit_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	if world.has_method("_terrain_terrace") and world.has_method("_terrain_ramp"):
		# West-Bank Hamlet low levee (+0.95m) linked to TaLang_bridge at z=74
		world._terrain_terrace(root, summit_st, Vector3(-11.0, 0.25, 82.0), Vector3(14.0, 1.4, 30.0), "#4b5a42")
		world._terrain_ramp(root, summit_st, Vector3(0.5, 0.02, 74.0), Vector3(-4.2, 0.95, 74.0), 2.8, "#6e5136")
		world._terrain_ramp(root, summit_st, Vector3(-3.0, -0.42, 86.0), Vector3(-5.0, 0.95, 86.0), 2.8, "#5d4c3b")
		if world.has_method("_shelter"):
			world._shelter(Vector3(-12.5, 0.95, 72.5), 2.4, 1.8, 23, -PI * 0.5, 6, root)
			world._shelter(Vector3(-12.5, 0.95, 83.0), 2.4, 1.8, 24, -PI * 0.5, 5, root)
			world._shelter(Vector3(-12.5, 0.95, 92.5), 2.3, 1.7, 25, -PI * 0.5, 7, root)
		# Red Mound Tier-2 Summit (+2.85m) + ramp from lower mound (+1.20m)
		world._terrain_terrace(root, summit_st, Vector3(26.5, 1.25, 96.5), Vector3(11.0, 3.2, 13.0), "#743f29")
		world._terrain_ramp(root, summit_st, Vector3(18.5, 1.20, 93.0), Vector3(22.5, 2.85, 93.0), 3.0, "#663925")
		if world.has_method("_shelter"):
			world._shelter(Vector3(27.5, 2.85, 97.0), 2.3, 1.7, 26, PI * 0.5, 7, root)
		var smi := MeshInstance3D.new()
		smi.name = "TaLang_ExpansionTerrain"
		smi.mesh = summit_st.commit()
		if world.has_method("_get_vc_mat"): smi.material_override = world._get_vc_mat()
		smi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(smi)
	world.set_meta("exp_beacon_talang_west", Vector3(-6.8, 0.95, 77.5))
	world.set_meta("exp_totem_talang_mound", Vector3(24.0, 2.85, 91.5))

	# --- boundary collision walls (expanded X:-20..42, Z:63.5..122) ---
	_solid(root, Vector3(41.5, 1.5, 92.5), Vector3(1.0, 5.0, 58.0))
	_solid(root, Vector3(11.0, 1.5, 121.5), Vector3(62.0, 5.0, 1.0))
	_solid(root, Vector3(-11.0, 1.5, 63.5), Vector3(18.0, 5.0, 1.0))
	_solid(root, Vector3(27.0, 1.5, 63.5), Vector3(28.0, 5.0, 1.0))
	print("TaLang built: pier, enterable sheds, west hamlet, red mound summit, bridge, teak, graves, sala")
