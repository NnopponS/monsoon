extends Node3D
const VillagerBody = preload("res://assets/models/characters/player.glb")
const VillagerA = preload("res://assets/models/characters/villager_a.glb")
const VillagerB = preload("res://assets/models/characters/villager_b.glb")
const VillagerC = preload("res://assets/models/characters/villager_c.glb")
const NpcFonGlb = preload("res://assets/models/characters/npc_fon.glb")
const SchoolGlb = preload("res://assets/models/props/school.glb")
const TempleGlb = preload("res://assets/models/props/temple.glb")
const PumpGlb = preload("res://assets/models/props/pump_house.glb")
const TowerGlb = preload("res://assets/models/props/loudspeaker_tower.glb")
## Outskirts: distant mountain ridges, dense treelines hiding the world edge,
## extended vegetation and ambient villager NPCs. Purely visual/atmospheric —
## no gameplay collision beyond what the market already has.

var _rng := RandomNumberGenerator.new()
var villagers: Array = []

var _meta_world: Node3D = null
var _shared_vc_mat: StandardMaterial3D = null

func _vc_mat() -> StandardMaterial3D:
	if _shared_vc_mat == null:
		_shared_vc_mat = StandardMaterial3D.new()
		_shared_vc_mat.vertex_color_use_as_albedo = true
		_shared_vc_mat.roughness = 0.90
	return _shared_vc_mat

func _st_box(st: SurfaceTool, xf: Transform3D, size: Vector3, col: Color) -> void:
	var h := size * 0.5
	var c := [
		Vector3(-h.x, -h.y, -h.z), Vector3(h.x, -h.y, -h.z),
		Vector3(h.x, h.y, -h.z), Vector3(-h.x, h.y, -h.z),
		Vector3(-h.x, -h.y, h.z), Vector3(h.x, -h.y, h.z),
		Vector3(h.x, h.y, h.z), Vector3(-h.x, h.y, h.z),
	]
	var faces := [
		[4, 5, 6, 7, Vector3(0, 0, 1)],
		[1, 0, 3, 2, Vector3(0, 0, -1)],
		[5, 1, 2, 6, Vector3(1, 0, 0)],
		[0, 4, 7, 3, Vector3(-1, 0, 0)],
		[7, 6, 2, 3, Vector3(0, 1, 0)],
		[0, 1, 5, 4, Vector3(0, -1, 0)],
	]
	var nb := xf.basis.orthonormalized()
	for f in faces:
		var n: Vector3 = nb * (f[4] as Vector3)
		st.set_color(col)
		st.set_normal(n)
		for idx in [0, 1, 2, 0, 2, 3]:
			st.add_vertex(xf * (c[f[idx]] as Vector3))

func _st_box_p(st: SurfaceTool, pos: Vector3, size: Vector3, col: Color, ry: float = 0.0, rz: float = 0.0) -> void:
	var b := Basis.IDENTITY
	if ry != 0.0: b = b.rotated(Vector3.UP, ry)
	if rz != 0.0: b = b.rotated(Vector3.FORWARD, rz)
	_st_box(st, Transform3D(b, pos), size, col)

func _st_cyl(st: SurfaceTool, pos: Vector3, r: float, h: float, col: Color, segs: int = 8) -> void:
	var hy := h * 0.5
	for i in segs:
		var a0 := TAU * float(i) / float(segs)
		var a1 := TAU * float(i + 1) / float(segs)
		var p0 := Vector3(cos(a0) * r, -hy, sin(a0) * r) + pos
		var p1 := Vector3(cos(a1) * r, -hy, sin(a1) * r) + pos
		var p2 := Vector3(cos(a1) * r, hy, sin(a1) * r) + pos
		var p3 := Vector3(cos(a0) * r, hy, sin(a0) * r) + pos
		var n := Vector3(cos((a0 + a1) * 0.5), 0.0, sin((a0 + a1) * 0.5))
		st.set_color(col); st.set_normal(n)
		st.add_vertex(p0); st.add_vertex(p1); st.add_vertex(p2)
		st.add_vertex(p0); st.add_vertex(p2); st.add_vertex(p3)
		st.set_normal(Vector3.UP)
		st.add_vertex(Vector3(pos.x, pos.y + hy, pos.z))
		st.add_vertex(p3); st.add_vertex(p2)

func build(world: Node3D, meta_world: Node3D = null) -> void:
	_rng.seed = 2547
	_meta_world = meta_world if meta_world != null else world
	_mountains(world)
	_treeline(world)
	_paddy_and_scrub(world)
	_villagers(world)
	_districts(world)

# ---------- semi-open districts: school/temple south-east, pump west, tower far bank ----------
func _weather_whites(node: Node) -> void:
	# Gentle monsoon rain-aging that preserves vibrant painted landmark readability
	for mi in node.find_children("*","MeshInstance3D",true,false):
		for si in (mi as MeshInstance3D).get_surface_override_material_count():
			var m: Material = (mi as MeshInstance3D).get_active_material(si)
			if m is StandardMaterial3D:
				var sm: StandardMaterial3D = (m as StandardMaterial3D).duplicate()
				var a:=sm.albedo_color
				var mname:=sm.resource_name.to_lower()
				if ("cement" in mname or "stucco" in mname) and sm.albedo_texture!=null:
					sm.albedo_color=a*Color(0.86,0.85,0.80)
					(mi as MeshInstance3D).set_surface_override_material(si, sm)
					continue
				if sm.albedo_texture!=null:
					if a.r>0.92 and a.g>0.92 and a.b>0.92:
						sm.albedo_color=Color(0.86,0.84,0.78)
						(mi as MeshInstance3D).set_surface_override_material(si, sm)
					continue
				if a.r>0.70 and a.g>0.68 and a.b>0.62 and absf(a.r-a.g)<0.1 and absf(a.g-a.b)<0.12:
					sm.albedo_color = a.lerp(Color("#aba18c"), 0.45)
					(mi as MeshInstance3D).set_surface_override_material(si, sm)
				elif a.r>0.45 and a.g<0.35 and a.b<0.25:
					sm.albedo_color = a.lerp(Color("#9e4a32"), 0.45)
					(mi as MeshInstance3D).set_surface_override_material(si, sm)

func _bbox_mesh(parent:Node3D,mesh_name:String)->AABB:
	for mi in parent.find_children("*","MeshInstance3D",true,false):
		if mesh_name in String((mi as MeshInstance3D).name):
			return (mi as MeshInstance3D).get_aabb()
	return AABB()

func _dbox(parent:Node3D,p:Vector3,size:Vector3,hex:String)->MeshInstance3D:
	var mi:=MeshInstance3D.new()
	var bm:=BoxMesh.new(); bm.size=size; mi.mesh=bm
	mi.material_override=_flat(hex)
	mi.position=p
	parent.add_child(mi)
	return mi

func _dress_hall(node:Node3D,seed:int)->void:
	var bb:=_bbox_mesh(node,"Walls")
	if bb.size==Vector3.ZERO: return
	var c:Vector3=bb.get_center()
	var sx:float=bb.size.x; var sy:float=bb.size.y; var sz:float=bb.size.z
	var wy:float=bb.position.y+sy*0.55
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var col_win := Color("#26343a")
	var col_slat := Color("#7a6a52")
	var col_sill := Color("#8a7a5e")
	var col_trim := Color("#6a5a44")
	var col_grime := Color("#4a4640")
	# shuttered windows spaced along both long faces, louvered like Thai halls
	var long_x:bool=sx>=sz
	var span:float=(sx if long_x else sz)-2.0
	var count:int=maxi(2,int(span/1.9))
	for side in [-1,1]:
		for wi in range(count):
			var t:float=(float(wi)+0.5)/float(count)-0.5
			var off:float=t*span
			var wp:Vector3
			var wsize:Vector3
			if long_x:
				wp=Vector3(c.x+off,wy,c.z+side*sz*0.5)
				wsize=Vector3(0.62,0.95,0.10)
			else:
				wp=Vector3(c.x+side*sx*0.5,wy,c.z+off)
				wsize=Vector3(0.10,0.95,0.62)
			_st_box_p(st,wp,wsize,col_win)
			for li in range(3):
				var ly:float=wy-0.28+float(li)*0.28
				var lp:Vector3=wp; lp.y=ly
				if long_x:
					lp.z+=side*0.04
					_st_box_p(st,lp,Vector3(0.54,0.07,0.05),col_slat)
				else:
					lp.x+=side*0.04
					_st_box_p(st,lp,Vector3(0.05,0.07,0.54),col_slat)
			var sp:Vector3=wp; sp.y=wy-0.55
			if long_x: sp.z+=side*0.05; _st_box_p(st,sp,Vector3(0.72,0.08,0.09),col_sill)
			else: sp.x+=side*0.05; _st_box_p(st,sp,Vector3(0.09,0.08,0.72),col_sill)
	# corner trim boards — break the box silhouette edges
	for cx2 in [-1,1]:
		for cz2 in [-1,1]:
			_st_box_p(st,Vector3(c.x+cx2*sx*0.5,bb.position.y+sy*0.5,c.z+cz2*sz*0.5),Vector3(0.14,sy*0.96,0.14),col_trim)
	# grimed rain streaks bleeding down from the roof line
	for gi in range(3+seed%3):
		var gx:float=c.x-sx*0.3+float((seed*7+gi*13)%int(maxf(sx*10.0,10.0)))*0.1*0.6
		_st_box_p(st,Vector3(gx-sx*0.1,bb.position.y+sy*0.85,c.z+sz*0.5+0.02),Vector3(0.06+float(gi%2)*0.05,sy*0.5,0.03),col_grime)
	var trim_mi := MeshInstance3D.new()
	trim_mi.name = "HallTrim"
	trim_mi.mesh = st.commit()
	trim_mi.material_override = _vc_mat()
	node.add_child(trim_mi)

func _grounds_dressing(world: Node3D) -> void:
	# Batched temple & schoolyard clutter -> 1 single draw call instead of ~55.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for lx in [5.6, 8.9]:
		_st_box_p(st, Vector3(lx, 0.05, 42.6), Vector3(0.22, 0.5, 0.22), Color("#3f4438"))
		_st_box_p(st, Vector3(lx, 0.38, 42.6), Vector3(0.34, 0.16, 0.34), Color("#4a4e42"))
		_st_box_p(st, Vector3(lx, 0.56, 42.6), Vector3(0.2, 0.22, 0.2), Color("#363a30"))
		_st_box_p(st, Vector3(lx + 0.16, -0.02, 42.72), Vector3(0.18, 0.1, 0.16), Color("#41463c"))
		_st_box_p(st, Vector3(lx - 0.14, -0.02, 42.5), Vector3(0.14, 0.08, 0.18), Color("#3a3f34"))
	_st_box_p(st, Vector3(5.0, -0.1, 44.2), Vector3(0.9, 0.4, 0.5), Color("#5c4f42"))
	_st_box_p(st, Vector3(5.0, 0.18, 44.2), Vector3(0.34, 0.22, 0.34), Color("#8a4f3c"))
	for ii in range(4):
		_st_box_p(st, Vector3(4.94 + float(ii) * 0.045, 0.36, 44.16 + float(ii % 2) * 0.06), Vector3(0.015, 0.14, 0.015), Color("#3c3228"))
	var jar_cols := [Color("#4f5a5e"), Color("#5e5648"), Color("#4a4f42")]
	for ji in range(3):
		_st_box_p(st, Vector3(9.8 + float(ji) * 0.55, 0.0, 47.6 + float(ji % 2) * 0.2), Vector3(0.42, 0.62, 0.42), jar_cols[ji])
	_st_box_p(st, Vector3(9.35, 0.3, 43.3), Vector3(0.05, 0.9, 0.05), Color("#7a6a4e"), 0.0, 0.3)
	_st_box_p(st, Vector3(9.3, -0.05, 43.32), Vector3(0.14, 0.3, 0.1), Color("#a89058"))
	for si in range(4):
		_st_box_p(st, Vector3(6.3 + float(si) * 0.3 + float(si % 2) * 0.07, -0.32, 43.7 + float(si % 2) * 0.12), Vector3(0.11, 0.05, 0.28), Color("#6a5a48") if si % 2 == 0 else Color("#4e4438"))
	# Consolidated 2 balanced warm unshadowed practicals (replaces 4 overlapping micro-lights)
	var al := OmniLight3D.new()
	al.light_color = Color("#ffba62")
	al.light_energy = 1.15
	al.omni_range = 8.5
	al.omni_attenuation = 1.35
	al.shadow_enabled = false
	al.position = Vector3(6.2, 1.3, 43.4)
	world.add_child(al)
	var jl := OmniLight3D.new()
	jl.light_color = Color("#f0c888")
	jl.light_energy = 0.95
	jl.omni_range = 8.0
	jl.omni_attenuation = 1.35
	jl.shadow_enabled = false
	jl.position = Vector3(10.4, 1.2, 46.8)
	world.add_child(jl)
	# --- schoolyard (school at 16.5,-0.42,55) ---
	_st_box_p(st, Vector3(13.2, 1.4, 51.6), Vector3(0.07, 3.6, 0.07), Color("#8a8578"))
	_st_box_p(st, Vector3(13.55, 2.9, 51.6), Vector3(0.62, 0.4, 0.03), Color("#8a2020"), 0.0, 0.12)
	for px2 in [13.9, 14.7, 18.4, 19.2]:
		_st_box_p(st, Vector3(px2, -0.18, 52.15), Vector3(0.24, 0.32, 0.24), Color("#4e5248"))
		_st_box_p(st, Vector3(px2, 0.1, 52.15), Vector3(0.18, 0.3, 0.18), Color("#2e3d2a"))
	_st_box_p(st, Vector3(18.6, -0.05, 52.6), Vector3(0.46, 0.66, 0.46), Color("#4f5a5e"))
	_st_box_p(st, Vector3(15.2, -0.16, 57.8), Vector3(1.4, 0.12, 0.4), Color("#6a5a48"))
	for bx in [14.7, 15.7]:
		_st_box_p(st, Vector3(bx, -0.34, 57.8), Vector3(0.12, 0.28, 0.34), Color("#54483c"))
	_st_box_p(st, Vector3(16.5, 1.55, 52.62), Vector3(1.7, 0.34, 0.06), Color("#274a38"))
	_st_box_p(st, Vector3(16.5, 1.55, 52.65), Vector3(1.6, 0.26, 0.04), Color("#e8e2d0"))
	var pcols := [Color("#b8543e"), Color("#3e6a8a"), Color("#c2a24a")]
	for pi3 in range(3):
		var posx: float = 14.6 + float(pi3) * 0.85 + float(pi3 % 2) * 0.2
		_st_box_p(st, Vector3(posx, 1.05 + float(pi3 % 2) * 0.12, 52.6), Vector3(0.34, 0.44, 0.03), pcols[pi3], 0.0, (float(pi3) - 1.0) * 0.06)
	for hi in range(4):
		_st_box_p(st, Vector3(15.4 + float(hi % 2) * 0.4, -0.395, 53.6 + float(hi) * 0.42), Vector3(0.36, 0.012, 0.38), Color("#c8c4b8"))
	for si2 in range(3):
		_st_box_p(st, Vector3(16.1 + float(si2) * 0.26, -0.3, 52.75 + float(si2 % 2) * 0.1), Vector3(0.11, 0.05, 0.27), Color("#5a4c3e"))
	var clutter := MeshInstance3D.new()
	clutter.name = "GroundsClutter"
	clutter.mesh = st.commit()
	clutter.material_override = _vc_mat()
	clutter.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.add_child(clutter)
	var sl := OmniLight3D.new()
	sl.light_color = Color("#ffd9a0")
	sl.light_energy = 1.15
	sl.omni_range = 7.5
	sl.omni_attenuation = 1.4
	sl.shadow_enabled = false
	sl.position = Vector3(16.5, 1.9, 52.9)
	world.add_child(sl)

func _colbox(parent: Node3D, local_pos: Vector3, size: Vector3) -> void:
	var sb := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = size
	cs.shape = bx
	sb.add_child(cs)
	sb.position = local_pos
	parent.add_child(sb)

func _districts(world: Node3D) -> void:
	# temple ground just past the shrine grove — the road bends east into it
	var temple: Node3D = TempleGlb.instantiate()
	_weather_whites(temple)
	temple.position = Vector3(7.5, -0.42, 46.0)
	temple.rotation.y = -PI / 2 - 0.2
	world.add_child(temple)
	# wat entrance lamp: a rural temple keeps one warm bulb burning through the
	# night rain — without it the hall reads as a flat grey monolith after dark
	var tlamp := OmniLight3D.new()
	tlamp.light_color = Color("#ffca76")
	tlamp.light_energy = 1.95
	tlamp.omni_range = 13.0
	tlamp.omni_attenuation = 1.25
	tlamp.shadow_enabled = false
	tlamp.position = Vector3(0, 2.8, 3.6)
	temple.add_child(tlamp)
	# Phase 6 PBD storytelling props at temple / school / pump districts
	var _pbd_place := func(path: String, pos: Vector3, ry: float = 0.0, sc: float = 1.0) -> void:
		if ResourceLoader.exists(path):
			var nd: Node3D = (load(path) as PackedScene).instantiate()
			nd.position = pos; nd.rotation.y = ry; nd.scale = Vector3.ONE * sc
			world.add_child(nd)
	_pbd_place.call("res://assets/models/props/pbd_utility_pole.glb", Vector3(3.4, -0.42, 41.2), 0.35)
	_pbd_place.call("res://assets/models/props/pbd_utility_pole.glb", Vector3(12.2, -0.42, 50.2), -0.4)
	_pbd_place.call("res://assets/models/props/pbd_water_drum.glb", Vector3(10.8, -0.42, 48.8), 0.9)
	_pbd_place.call("res://assets/models/props/pbd_water_drum.glb", Vector3(19.6, -0.42, 52.8), 2.1)
	_pbd_place.call("res://assets/models/props/pbd_zinc_barricade.glb", Vector3(-11.2, -0.42, -5.2), 0.85, 0.9)
	_pbd_place.call("res://assets/models/props/pbd_sandbag_wall.glb", Vector3(-10.8, -0.42, -8.8), 0.3)
	for bp in [Vector3(2.4, -0.42, 43.2), Vector3(12.6, -0.42, 45.2), Vector3(-12.2, -0.42, -10.4)]:
		_pbd_place.call("res://assets/models/props/pbd_boulder_cluster.glb", bp, bp.z * 0.5, 0.9)
	for ol_cfg in [
		[Vector3(12.6, 3.2, 50.0), Color("#ffc97a"), 1.65, 13.0],
		[Vector3(-12.4, 2.8, -7.2), Color("#6be4f4"), 1.35, 11.5],
	]:
		var ol := OmniLight3D.new()
		ol.position = ol_cfg[0]; ol.light_color = ol_cfg[1]; ol.light_energy = ol_cfg[2]
		ol.omni_range = ol_cfg[3]; ol.shadow_enabled = false
		world.add_child(ol)
	_dress_hall(temple,3)
	# viharn walls (local space): back+two sides, front segments leave the door open
	_colbox(temple, Vector3(-2.1, 2.0, 0), Vector3(0.3, 3.6, 6.2))
	_colbox(temple, Vector3(2.1, 2.0, 0), Vector3(0.3, 3.6, 6.2))
	_colbox(temple, Vector3(0, 2.0, -3.0), Vector3(4.2, 3.6, 0.3))
	_colbox(temple, Vector3(-1.75, 2.0, 3.0), Vector3(1.0, 3.6, 0.3))
	_colbox(temple, Vector3(1.75, 2.0, 3.0), Vector3(1.0, 3.6, 0.3))
	_colbox(temple, Vector3(0, 0.15, 0), Vector3(5.8, 0.34, 7.6))  # platform edge
	# chedi solid
	_colbox(temple, Vector3(4.2, 1.2, -1.0), Vector3(1.0, 2.4, 1.0))
	# school further east along the paddy dike
	var school: Node3D = SchoolGlb.instantiate()
	school.position = Vector3(16.5, -0.42, 55.0)
	school.rotation.y = PI + 0.15
	_dress_hall(school,7)
	_weather_whites(school)
	world.add_child(school)
	# Batched school exterior silhouette breaks (braces, trim, noticeboard, clutter, flag line) -> 1 draw call
	var ext_st := SurfaceTool.new()
	ext_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c_wood := Color(0.20, 0.14, 0.09)
	var c_wood2 := Color(0.26, 0.19, 0.12)
	var c_paper := Color(0.55, 0.52, 0.44)
	var c_cloth := Color(0.4, 0.12, 0.10)
	for bx in [-3.4, -1.2, 1.2, 3.4]:
		_st_box_p(ext_st, Vector3(bx, 0.62, 2.28), Vector3(0.07, 1.5, 0.05), c_wood, 0.0, 0.62)
		_st_box_p(ext_st, Vector3(bx, 0.62, 2.28), Vector3(0.07, 1.5, 0.05), c_wood2, 0.0, -0.62)
	_st_box_p(ext_st, Vector3(0, 3.62, 2.62), Vector3(9.3, 0.16, 0.06), c_wood2)
	_st_cyl(ext_st, Vector3(-3.1, 0.45, 3.1), 0.045, 0.9, c_wood)
	_st_cyl(ext_st, Vector3(-2.3, 0.45, 3.1), 0.045, 0.9, c_wood)
	_st_box_p(ext_st, Vector3(-2.7, 0.78, 3.1), Vector3(0.9, 0.6, 0.05), c_wood2)
	_st_box_p(ext_st, Vector3(-2.85, 0.8, 3.14), Vector3(0.2, 0.28, 0.012), c_paper, 0.05)
	_st_box_p(ext_st, Vector3(-2.55, 0.76, 3.14), Vector3(0.16, 0.22, 0.012), c_paper, -0.08)
	_st_box_p(ext_st, Vector3(1.8, 0.09, 3.6), Vector3(0.17, 0.17, 0.17), Color(0.35, 0.22, 0.12), 0.4, 0.3)
	_st_box_p(ext_st, Vector3(-0.6, 0.03, 3.9), Vector3(0.09, 0.025, 0.24), Color(0.3, 0.2, 0.1), 0.4)
	_st_box_p(ext_st, Vector3(-0.45, 0.03, 4.0), Vector3(0.09, 0.025, 0.24), Color(0.3, 0.2, 0.1), 0.15)
	_st_box_p(ext_st, Vector3(2.8, 2.6, 2.75), Vector3(0.02, 0.02, 2.2), c_wood, 0.35)
	for fi in range(3):
		_st_box_p(ext_st, Vector3(2.35 + fi * 0.32, 2.45 - fi * 0.02, 2.75 + fi * 0.12), Vector3(0.16, 0.22, 0.015), c_cloth if fi % 2 == 0 else c_paper, 0.35)
	var ext_mi := MeshInstance3D.new()
	ext_mi.name = "SchoolExteriorTrim"
	ext_mi.mesh = ext_st.commit()
	ext_mi.material_override = _vc_mat()
	school.add_child(ext_mi)
	# school walls: solid back+sides, front segments leave door/windows as walls too
	_colbox(school, Vector3(-4.5, 2.55, 0), Vector3(0.25, 3.0, 5.0))
	_colbox(school, Vector3(4.5, 2.55, 0), Vector3(0.25, 3.0, 5.0))
	_colbox(school, Vector3(0, 2.55, -2.5), Vector3(9.0, 3.0, 0.25))
	_colbox(school, Vector3(-2.9, 2.55, 2.5), Vector3(3.2, 3.0, 0.25))
	_colbox(school, Vector3(2.9, 2.55, 2.5), Vector3(3.2, 3.0, 0.25))
	# Batched classroom interior -> 1 draw call culled past 24 m
	var int_st := SurfaceTool.new()
	int_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var fy := 1.08
	var c_dark := Color(0.16, 0.11, 0.07)
	_st_box_p(int_st, Vector3(0, fy + 1.15, -2.32), Vector3(3.4, 1.15, 0.06), Color(0.10, 0.14, 0.11))
	_st_box_p(int_st, Vector3(0, fy + 0.55, -2.30), Vector3(3.4, 0.05, 0.09), c_dark)
	_st_box_p(int_st, Vector3(-1.1, fy + 1.2, -2.28), Vector3(1.1, 0.02, 0.02), c_paper)
	_st_box_p(int_st, Vector3(0.8, fy + 1.05, -2.28), Vector3(0.7, 0.02, 0.02), c_paper)
	_st_box_p(int_st, Vector3(0, fy + 0.38, -1.55), Vector3(1.3, 0.07, 0.65), c_wood2)
	for dx in [-0.55, 0.55]:
		for dz in [-0.25, 0.25]:
			_st_box_p(int_st, Vector3(dx, fy + 0.17, -1.55 + dz), Vector3(0.07, 0.36, 0.07), c_dark)
	_st_box_p(int_st, Vector3(-0.3, fy + 0.44, -1.55), Vector3(0.3, 0.03, 0.22), c_paper, 0.12)
	_st_box_p(int_st, Vector3(0.35, fy + 0.44, -1.6), Vector3(0.06, 0.05, 0.06), c_dark)
	_st_box_p(int_st, Vector3(0, fy + 0.25, -2.05), Vector3(0.45, 0.05, 0.45), c_wood)
	for row in range(3):
		for col in [-1.6, 1.6]:
			var dz2 := -0.4 + row * 1.05
			_st_box_p(int_st, Vector3(col, fy + 0.32, dz2), Vector3(1.5, 0.06, 0.45), c_wood2, (row - 1) * 0.02)
			_st_box_p(int_st, Vector3(col, fy + 0.14, dz2 + 0.42), Vector3(1.5, 0.05, 0.28), c_wood)
			for lx in [-0.6, 0.6]:
				_st_box_p(int_st, Vector3(col + lx, fy + 0.15, dz2), Vector3(0.06, 0.32, 0.06), c_dark)
	_st_box_p(int_st, Vector3(0, fy + 2.0, -2.33), Vector3(0.5, 0.65, 0.05), c_dark)
	_st_box_p(int_st, Vector3(0, fy + 2.0, -2.30), Vector3(0.4, 0.55, 0.02), Color(0.5, 0.42, 0.3))
	_st_box_p(int_st, Vector3(-4.32, fy + 1.3, 0.5), Vector3(0.04, 0.8, 0.6), c_paper)
	_st_box_p(int_st, Vector3(4.32, fy + 0.9, -0.8), Vector3(0.25, 0.06, 1.2), c_wood)
	for bk in range(4):
		_st_box_p(int_st, Vector3(4.32, fy + 1.02, -1.25 + bk * 0.28), Vector3(0.18, 0.2, 0.05), c_cloth if bk % 2 == 0 else c_paper)
	var int_mi := MeshInstance3D.new()
	int_mi.name = "SchoolInterior"
	int_mi.mesh = int_st.commit()
	int_mi.material_override = _vc_mat()
	int_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	int_mi.visibility_range_end = 24.0
	school.add_child(int_mi)
	var wood2 := _pboxmat(c_wood2)
	var door_local := Vector3(0, 1.05, 2.5)
	var lipw: Vector3 = school.global_transform * door_local
	var facing: Vector3 = (school.global_transform.basis * Vector3(0, 0, 1))
	facing.y = 0; facing = facing.normalized()
	var footw: Vector3 = lipw + facing * 2.6
	footw.y = -0.42 + 0.15
	var midw: Vector3 = (lipw + footw) * 0.5
	var span2: Vector3 = lipw - footw; span2.y = 0
	var yaw2: float = atan2(span2.x, span2.z)
	var slope_len2: float = (lipw - footw).length() + 0.3
	var ramp_body := StaticBody3D.new()
	world.add_child(ramp_body)
	ramp_body.global_position = Vector3(midw.x, (lipw.y + footw.y) * 0.5 - 0.05, midw.z)
	ramp_body.rotation.y = yaw2
	ramp_body.rotation.x = atan2(lipw.y - footw.y, Vector2(span2.x, span2.z).length())
	var rcs2 := CollisionShape3D.new()
	var rbox2 := BoxShape3D.new(); rbox2.size = Vector3(1.6, 0.1, slope_len2)
	rcs2.shape = rbox2
	ramp_body.add_child(rcs2)
	var rvis := _pbox(world, ramp_body.global_position + Vector3(0, 0.06, 0), Vector3(1.5, 0.05, slope_len2), wood2)
	rvis.rotation.y = yaw2
	rvis.rotation.x = ramp_body.rotation.x
	var mw: Node3D = _meta_world if _meta_world != null else world
	var cp2: Array = mw.get_meta("climb_points", [])
	cp2.append({"foot": footw + Vector3(0, 0.1, 0), "lip": lipw + Vector3(0, 0.1, 0), "in": lipw - facing * 1.6})
	mw.set_meta("climb_points", cp2)
	# pump house west of the sluice, its pipe reaching the canal
	var pump: Node3D = PumpGlb.instantiate()
	pump.position = Vector3(-12.5, -0.35, -6.0)
	pump.rotation.y = PI / 2
	_weather_whites(pump)
	world.add_child(pump)
	# audit offender: utility structures read as clean boxes. a working pump house
	# has pipe runs, a hand-wheel valve, crates and drums at its foot, and a dark
	# oil-stained apron in the mud — all cheap procedural clutter in world space.
	var rust := _pboxmat(Color(0.28, 0.16, 0.10))
	var steel := _pboxmat(Color(0.16, 0.17, 0.18))
	# intake pipe: from the pump's canal face down toward the water line
	_pcyl(world, Vector3(-13.9, -0.42, -6.6), 0.09, 2.6, steel, PI/2.4, Vector3(0, 0, 1))
	# horizontal distribution pipe along the wall, jointed
	_pcyl(world, Vector3(-12.5, 0.15, -7.6), 0.06, 2.2, rust, 0, Vector3(1, 0, 0), PI/2)
	_pcyl(world, Vector3(-11.4, 0.15, -7.6), 0.075, 0.14, steel, 0, Vector3(1, 0, 0), PI/2)
	# valve hand-wheel on the horizontal pipe
	var wheel := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.055; torus.outer_radius = 0.10
	wheel.mesh = torus; wheel.material_override = rust
	wheel.position = Vector3(-11.9, 0.32, -7.6)
	wheel.rotation.x = PI / 2
	wheel.name = "Pump_valve_wheel"
	world.add_child(wheel)
	# crates + an oil drum at the foot
	_pbox(world, Vector3(-11.6, -0.15, -5.0), Vector3(0.5, 0.4, 0.5), _pboxmat(Color(0.24, 0.18, 0.11)), 0.3)
	_pbox(world, Vector3(-11.55, 0.17, -5.05), Vector3(0.4, 0.24, 0.4), _pboxmat(Color(0.20, 0.15, 0.09)), 0.55)
	_pcyl(world, Vector3(-13.2, -0.1, -4.8), 0.21, 0.62, rust)
	# oil-stained apron: a dark damp patch in the mud before the door
	var stain := MeshInstance3D.new()
	var sp := PlaneMesh.new(); sp.size = Vector2(1.7, 1.3)
	stain.mesh = sp
	var stm := StandardMaterial3D.new()
	stm.albedo_color = Color(0.06, 0.05, 0.045, 0.5)
	stm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	stm.roughness = 1.0
	stm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	stain.material_override = stm
	stain.position = Vector3(-12.4, -0.415, -5.2)
	stain.name = "Pump_oil_stain"
	world.add_child(stain)
	# loudspeaker tower on the far bank silhouetted against the rice sky
	var tower: Node3D = TowerGlb.instantiate()
	tower.position = Vector3(14.0, -0.3, -22.0)
	world.add_child(tower)
	_grounds_dressing(world)
	# dirt spurs connecting them: pale worn paths, no fences so the player feels the openness
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var paths := [
		[Vector3(0, -0.40, 38), Vector3(7.0, -0.40, 45.5), 1.6],
		[Vector3(7.0, -0.40, 45.5), Vector3(15.5, -0.40, 53.5), 1.4],
		[Vector3(-6.5, -0.32, -5.5), Vector3(-11.5, -0.33, -6.0), 1.3],
	]
	for seg in paths:
		var a: Vector3 = seg[0]
		var b: Vector3 = seg[1]
		var wdt: float = seg[2]
		var dir := (b - a).normalized()
		var side := Vector3(-dir.z, 0, dir.x) * wdt / 2
		st.set_color(Color("#8a7a58"))
		for pt in [a - side, a + side, b + side]:
			st.add_vertex(pt)
		for pt in [a - side, b + side, b - side]:
			st.add_vertex(pt)
	var mesh := st.commit()
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.95
	mi.material_override = mat
	world.add_child(mi)

# ---------- distant mountains: two layered silhouette rings ----------
func _mountains(world: Node3D) -> void:
	for ring in 2:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var radius: float = 220.0 + ring * 110.0
		var base_col: Color = [Color("#26343f"), Color("#1d2a35")][ring]
		var peaks := 26 + ring * 8
		for i in peaks:
			var a0 := TAU * i / peaks
			var a1 := TAU * (i + 1) / peaks
			var cx := cos((a0 + a1) * 0.5) * radius
			var cz := sin((a0 + a1) * 0.5) * radius - 15.0
			var w := radius * (a1 - a0) * 2.1
			var tangent := Vector3(-sin((a0 + a1) * 0.5), 0, cos((a0 + a1) * 0.5))
			var bc := Vector3(cx, -4.0, cz)
			# rolling range: 3 overlapping sub-peaks per segment, varied low heights —
			# reads as a distant ridge line, never a single pyramid
			for sub in 3:
				var off := (sub - 1) * 0.28 + (_rng.randf() - 0.5) * 0.12
				var h := (11.0 + 9.0 * _rng.randf()) * (1.0 - ring * 0.25)
				if sub == 1:
					h *= 1.35
				var hw := w * (0.42 + _rng.randf() * 0.18)
				var cc := bc + tangent * (off * w)
				var p0 := cc - tangent * hw
				var p1 := cc + tangent * hw
				var top := cc + tangent * ((_rng.randf() - 0.5) * hw * 0.5) + Vector3.UP * h
				var midl := p0.lerp(top, 0.55) + Vector3.UP * h * 0.06
				var midr := p1.lerp(top, 0.55) - Vector3.UP * h * 0.02
				_tri(st, p0, midl, top, base_col.lightened(0.06))
				_tri(st, midl, midr, top, base_col)
				_tri(st, midl, p0, p1, base_col.darkened(0.05))
				_tri(st, midl, p1, midr, base_col.darkened(0.02))
		var mesh := MeshInstance3D.new()
		mesh.mesh = st.commit()
		var mat := StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo = true
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mat.roughness = 1.0
		mesh.material_override = mat
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mesh.name = "Ridge_ring_%d" % ring
		world.add_child(mesh)

# ---------- dense treeline ring: Blender broadleaf trees, varied scale/rotation ----------
func _treeline(world: Node3D) -> void:
	var count := 240
	# every MeshInstance3D in the source tree matters — bark AND each foliage part.
	# taking only the first child renders bare skeletons once the merged trees
	# split foliage into separate primitives (audit: skeletal treeline regression).
	var part_meshes: Array[Mesh] = []
	for tp in ["res://assets/models/flora/tree_v0.glb","res://assets/models/flora/tree_v1.glb","res://assets/models/flora/tree_v2.glb"]:
		if ResourceLoader.exists(tp):
			var scn: PackedScene = load(tp)
			var inst: Node3D = scn.instantiate()
			for ch in inst.find_children("*", "MeshInstance3D", true, false):
				if (ch as MeshInstance3D).mesh:
					part_meshes.append((ch as MeshInstance3D).mesh)
			if not part_meshes.is_empty():
				break
	if part_meshes.is_empty():
		push_warning("treeline: no blender tree mesh")
		return
	var xf: Array[Transform3D] = []
	for i in count:
		var ang := TAU * i / count + _rng.randf() * 0.08
		var rad_x := 68.0 + _rng.randf() * 34.0
		var rad_z := 98.0 + _rng.randf() * 36.0
		var x := cos(ang) * rad_x + 3.0
		var z := sin(ang) * rad_z + 40.0
		# keep the canal mouth open to the north (negative z beyond pier)
		if z < -54.0 and absf(x) < 16.0:
			z -= 40.0
		var scl := 0.9 + _rng.randf() * 0.9
		var basis := Basis(Vector3.UP, _rng.randf() * TAU).scaled_local(Vector3(scl, scl * (0.9 + _rng.randf() * 0.35), scl))
		xf.append(Transform3D(basis, Vector3(x, -0.3, z)))
	var root := Node3D.new()
	root.name = "Outskirts_trees"
	world.add_child(root)
	for part in part_meshes:
		var tree_mm := MultiMesh.new()
		tree_mm.transform_format = MultiMesh.TRANSFORM_3D
		tree_mm.mesh = part
		tree_mm.instance_count = count
		for i in count:
			tree_mm.set_instance_transform(i, xf[i])
		var trees := MultiMeshInstance3D.new()
		trees.multimesh = tree_mm
		trees.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(trees)

# ---------- mid-distance paddy fields and scrub patches ----------
func _paddy_and_scrub(world: Node3D) -> void:
	var mesh := PlaneMesh.new()
	mesh.size = Vector2(420, 420)
	mesh.subdivide_width = 4
	mesh.subdivide_depth = 4
	var ground := MeshInstance3D.new()
	ground.mesh = mesh
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
float hsh(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.55);}
float noise2(vec2 p){
 vec2 d=floor(p);vec2 f=fract(p);f=f*f*(3.-2.*f);
 return mix(mix(hsh(d),hsh(d+vec2(1,0)),f.x),mix(hsh(d+vec2(0,1)),hsh(d+vec2(1,1)),f.x),f.y);
}
void fragment(){
 vec2 wp = (INV_VIEW_MATRIX * vec4(VERTEX,1.0)).xz;
 float n = noise2(wp*0.08)*0.6 + noise2(wp*0.31)*0.3 + noise2(wp*1.7)*0.1;
 // flooded paddy mosaic: dark water-sucked soil, mossy green, pale stubble
 vec3 wet = vec3(0.14,0.18,0.13);
 vec3 moss = vec3(0.22,0.30,0.17);
 vec3 stubble = vec3(0.34,0.30,0.18);
 vec3 c = mix(wet,moss,smoothstep(0.22,0.66,n));
 c = mix(c,stubble,smoothstep(0.70,0.92,n)*0.75);
 // standing rainwater sheets catching monsoon dusk horizon
 c = mix(c,vec3(0.19,0.28,0.33),smoothstep(0.32,0.12,n)*0.65);
 // paddy field gridlines: low bunds every ~9m
 vec2 g = abs(fract(wp/9.0)-0.5);
 float bund = smoothstep(0.46,0.5,max(g.x,g.y));
 c = mix(c,vec3(0.36,0.31,0.21),bund*0.8);
 ALBEDO = c;
 ROUGHNESS = 0.86;
}
"""
	var smat := ShaderMaterial.new()
	smat.shader = shader
	ground.material_override = smat
	ground.position = Vector3(0, -0.62, -15)
	ground.name = "Outskirts_paddy"
	world.add_child(ground)
	# scattered scrub clumps (small canopy spheres at ground level)
	var scrub_mesh := SphereMesh.new()
	scrub_mesh.radius = 1.0
	scrub_mesh.height = 1.2
	scrub_mesh.radial_segments = 7
	scrub_mesh.rings = 3
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = scrub_mesh
	mm.instance_count = 90
	for i in 90:
		var ang := TAU * i / 90.0 + _rng.randf()
		var rad := 34.0 + _rng.randf() * 60.0
		var x := cos(ang) * rad
		var z := sin(ang) * rad - 15.0
		var s := 0.5 + _rng.randf() * 1.6
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled_local(Vector3(s, s * 0.6, s)), Vector3(x, -0.45, z)))
	var sc := MultiMeshInstance3D.new()
	sc.multimesh = mm
	var scm := StandardMaterial3D.new()
	scm.albedo_color = Color("#3e6644")
	scm.roughness = 0.90
	sc.material_override = scm
	sc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sc.name = "Outskirts_scrub"
	world.add_child(sc)
	var blade_mesh := _make_blade_clump()
	var gm := MultiMesh.new()
	gm.transform_format = MultiMesh.TRANSFORM_3D
	gm.use_colors = true
	gm.mesh = blade_mesh
	var spots: Array = []
	var tries := 0
	while spots.size() < 260 and tries < 3000:
		tries += 1
		var gx := -2.0 + _rng.randf() * 24.0
		var gz := 41.5 + _rng.randf() * 20.0
		if gx > 3.5 and gx < 10.5 and gz > 39.5 and gz < 47.5: continue
		if gx > 11.5 and gz > 48.5 and gz < 58.0: continue
		if absf(gx - 8.0) < 1.3 and gz > 44.0 and gz < 52.0: continue
		spots.append(Vector3(gx, 0, gz))
	gm.instance_count = spots.size()
	for i in spots.size():
		var sp: Vector3 = spots[i]
		var sc2 := 0.6 + _rng.randf() * 0.9
		var basis := Basis.IDENTITY.rotated(Vector3.UP, _rng.randf() * TAU).scaled_local(Vector3(sc2, sc2 * (0.8 + _rng.randf() * 0.5), sc2))
		gm.set_instance_transform(i, Transform3D(basis, Vector3(sp.x, -0.42, sp.z)))
		var gv := 0.8 + _rng.randf() * 0.4
		gm.set_instance_color(i, Color(0.24 * gv + 0.08, 0.36 * gv + 0.08, 0.18 * gv, 1.0))
	var grass := MultiMeshInstance3D.new()
	grass.multimesh = gm
	var gmat := StandardMaterial3D.new()
	gmat.vertex_color_use_as_albedo = true
	gmat.roughness = 0.90
	gmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	grass.material_override = gmat
	grass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	grass.name = "Outskirts_nearfield_grass"
	world.add_child(grass)
	var patch_mesh := PlaneMesh.new()
	patch_mesh.size = Vector2(1.0, 1.0)
	var pm2 := MultiMesh.new()
	pm2.transform_format = MultiMesh.TRANSFORM_3D
	pm2.use_colors = true
	pm2.mesh = patch_mesh
	var patches := 0
	pm2.instance_count = 90
	for i in 90:
		var px := -2.0 + _rng.randf() * 24.0
		var pz := 41.5 + _rng.randf() * 20.0
		var ps := 0.5 + _rng.randf() * 1.4
		var basis2 := Basis.IDENTITY.rotated(Vector3.UP, _rng.randf() * TAU).scaled_local(Vector3(ps, 1.0, ps * (0.6 + _rng.randf() * 0.6)))
		pm2.set_instance_transform(i, Transform3D(basis2, Vector3(px, -0.435, pz)))
		if i % 4 == 0:
			pm2.set_instance_color(i, Color(0.28, 0.27, 0.23, 1.0))
		else:
			pm2.set_instance_color(i, Color(0.18, 0.16, 0.13, 1.0))
		patches += 1
	var patch := MultiMeshInstance3D.new()
	patch.multimesh = pm2
	var pmat := StandardMaterial3D.new()
	pmat.vertex_color_use_as_albedo = true
	pmat.roughness = 1.0
	patch.material_override = pmat
	patch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	patch.name = "Outskirts_ground_patches"
	world.add_child(patch)

# ---------- ambient villager NPCs walking fixed loops ----------
func _villagers(world: Node3D) -> void:
	# market aisle and pier loops — simple procedural figures, bobbing walk
	var routes := [
		[Vector3(-5.6, -0.02, 6.0), Vector3(-5.9, -0.02, -8.5), Vector3(-4.6, -0.02, -9.5), Vector3(-4.9, -0.02, 5.5)],
		# npc_kwan: open east market aisle clear of stalls (was clipping stalls at x=2.8..5.7)
		[Vector3(2.0, -0.02, 4.0), Vector3(2.0, -0.02, -7.6), Vector3(2.2, -0.02, -8.6), Vector3(2.4, -0.02, 4.6)],
		[Vector3(-2.0, -0.02, -13.6), Vector3(5.8, -0.02, -13.9), Vector3(6.2, -0.02, -13.2), Vector3(-1.6, -0.02, -13.2)],
		[Vector3(1.8, -0.02, 8.6), Vector3(-2.6, -0.02, 8.9), Vector3(-2.9, -0.02, 6.8), Vector3(2.1, -0.02, 6.6)],
		# npc_yaem (route idx 4): open school yard clear of the hall interior
		[Vector3(14.2, -0.42, 47.6), Vector3(13.2, -0.42, 50.8), Vector3(17.8, -0.42, 47.8), Vector3(15.0, -0.42, 46.8)],
		[Vector3(6.6, -0.02, 8.9), Vector3(6.9, -0.02, -2.5), Vector3(6.1, -0.02, -3.3), Vector3(6.0, -0.02, 8.2)],
		[Vector3(-0.8, -0.02, 3.2), Vector3(2.9, -0.02, -5.6), Vector3(3.6, -0.02, -4.4), Vector3(0.4, -0.02, 3.9)],
		[Vector3(-3.4, -0.02, -13.5), Vector3(-6.8, -0.02, -13.8), Vector3(-7.1, -0.02, -13.1), Vector3(-3.8, -0.02, -12.9)],
		# village road routes — y=-0.13 raised road center south of the market strip
		[Vector3(-1.2, -0.13, 15.0), Vector3(1.0, -0.13, 22.5), Vector3(0.6, -0.13, 30.5), Vector3(-1.0, -0.13, 21.0)],
		[Vector3(1.5, -0.13, 33.5), Vector3(-0.8, -0.13, 27.0), Vector3(-1.3, -0.13, 18.0), Vector3(0.9, -0.13, 28.5)],
		[Vector3(0.2, -0.13, 35.0), Vector3(-1.5, -0.13, 31.0), Vector3(1.2, -0.13, 24.0), Vector3(1.4, -0.13, 34.0)],
		[Vector3(-0.5, -0.13, 17.5), Vector3(1.3, -0.13, 20.0), Vector3(0.2, -0.13, 15.5), Vector3(-1.4, -0.13, 19.5)],
		# temple grounds — worshippers and the caretaker's rounds
		[Vector3(3.5, -0.42, 41.5), Vector3(11.5, -0.42, 43.5), Vector3(10.5, -0.42, 50.5), Vector3(3.0, -0.42, 47.5)],
		[Vector3(8.2, -0.10, 48.5), Vector3(4.0, -0.42, 43.5), Vector3(2.8, -0.42, 45.0), Vector3(8.2, -0.10, 45.5)],
		# school yard — teacher patrol and kids' loop
		[Vector3(14.0, -0.42, 49.0), Vector3(17.5, -0.42, 50.5), Vector3(15.0, -0.42, 51.5), Vector3(12.5, -0.42, 50.0)],
		[Vector3(18.5, -0.42, 51.0), Vector3(13.0, -0.42, 48.5), Vector3(19.0, -0.42, 49.5), Vector3(14.5, -0.42, 51.0)],
		# Ta Lang settlement loops — open canal-side walkway clear of sheds/sala
		[Vector3(5.6, -0.42, 69.2), Vector3(5.8, -0.42, 75.0), Vector3(5.6, -0.42, 82.5), Vector3(6.4, -0.42, 75.8)],
		[Vector3(5.5, -0.42, 72.5), Vector3(6.1, -0.42, 79.0), Vector3(5.8, -0.42, 85.0), Vector3(5.4, -0.42, 77.5)],
	]
	var outfits := [
		{"shirt": "#a05268", "wrap": "#41435c"},
		{"shirt": "#5d7a45", "wrap": "#4d3f33"},
		{"shirt": "#b08548", "wrap": "#37424e"},
		{"shirt": "#8a4a4a", "wrap": "#555f43"},
		{"shirt": "#46718c", "wrap": "#5e4632"},
		{"shirt": "#b8a050", "wrap": "#3f4a3a"},
		{"shirt": "#8a6c38", "wrap": "#513f4e"},
		{"shirt": "#6e6030", "wrap": "#2f3e46"},
		{"shirt": "#96587a", "wrap": "#45423a"},
		{"shirt": "#4a7a76", "wrap": "#594a38"},
		{"shirt": "#a88a3e", "wrap": "#39464f"},
		{"shirt": "#6f6496", "wrap": "#4a3f33"},
		{"shirt": "#7a5a3a", "wrap": "#3c4a42"},
		{"shirt": "#5c6e8c", "wrap": "#4e4238"},
		{"shirt": "#8c7a5c", "wrap": "#37463e"},
		{"shirt": "#6a4e5e", "wrap": "#465242"},
		{"shirt": "#5a6a4a", "wrap": "#3e3630"},
		{"shirt": "#7a6248", "wrap": "#35424a"},
	]
	var names := ["npc_fon","npc_kwan","npc_chuen","npc_rit","npc_yaem","","","","","","",""]
	var display := {"npc_fon":"ฝน","npc_kwan":"ขวัญ","npc_chuen":"ชื่น","npc_rit":"ลุงฤทธิ์","npc_yaem":"ครูแย้ม"}
	for i in routes.size():
		var tag: String = names[i] if i < names.size() else ""
		var v := _make_villager(outfits[i], i, false, tag)
		v.position = routes[i][0]
		v.set_meta("route", routes[i])
		v.set_meta("leg", 0)
		v.set_meta("t", _rng.randf())
		v.set_meta("speed", 0.65 + _rng.randf() * 0.40)
		v.set_meta("cur_speed", 0.0)
		v.set_meta("ground_t", 0.0)
		if i >= 16:
			v.set_meta("district", "talang")
		v.name = tag if tag != "" else "Villager_%d" % i
		if tag != "":
			v.set_meta("npc_tag", tag)
			var label := Label3D.new()
			label.text = display[tag]
			label.font_size = 42
			label.pixel_size = 0.012
			label.position = Vector3(0, 1.95, 0)
			label.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
			label.modulate = Color(0.95, 0.9, 0.75, 0.85)
			label.outline_size = 6
			label.outline_modulate = Color(0.05, 0.05, 0.08, 0.7)
			v.add_child(label)
		world.add_child(v)
		villagers.append(v)
	_animals(world)

func _make_villager(outfit: Dictionary, variant: int, start_idle: bool = false, npc_tag: String = "") -> Node3D:
	# Canonical gender-matched cast models: never put male faces/cloth onto female NPCs.
	var root := Node3D.new()
	var scene_pick: PackedScene = null
	var is_female := false
	var keep_bespoke_tex := false
	var sc := 0.86 + (variant % 6) * 0.04
	match npc_tag:
		"npc_fon":
			scene_pick = NpcFonGlb
			is_female = true
			keep_bespoke_tex = true
			sc = 0.90
		"npc_chuen", "npc_yaem", "npc_kwan":
			scene_pick = VillagerC
			is_female = true
			sc = 0.88 if npc_tag != "npc_chuen" else 0.85
		"npc_rit", "npc_khwan":
			scene_pick = VillagerB
			is_female = false
			sc = 0.95
		"npc_oat":
			scene_pick = VillagerA
			is_female = false
			sc = 0.96
		_:
			if variant % 2 == 1:
				scene_pick = VillagerC
				is_female = true
			else:
				scene_pick = VillagerA if (variant % 4 == 0) else VillagerB
				is_female = false
	var body: Node3D = scene_pick.instantiate()
	body.scale = Vector3(sc, sc * (0.96 + (variant % 3) * 0.03), sc)
	root.add_child(body)
	var tint := Color(outfit["shirt"])
	var cloth_tex: Texture2D = null
	if not keep_bespoke_tex:
		var cloth_keys: Array = ["", "f_plum", "f_ochre", "f_olive"] if is_female else ["", "rust", "indigo", "ochre", "plum", "olive"]
		var ck: String = cloth_keys[(variant * 3 + 1) % cloth_keys.size()]
		if ck != "":
			var cpath := "res://assets/models/characters/cloth/%s.png" % ck
			if ResourceLoader.exists(cpath):
				cloth_tex = load(cpath)
	for mi in body.find_children("*", "MeshInstance3D", true, false):
		var mats := []
		for si in mi.get_surface_override_material_count():
			var m: Material = mi.get_active_material(si)
			if m:
				var dup: Material = m.duplicate()
				if dup is StandardMaterial3D:
					if keep_bespoke_tex:
						dup.albedo_color = Color.WHITE
					else:
						if cloth_tex != null:
							dup.albedo_texture = cloth_tex
							dup.albedo_color = Color(1, 1, 1)
						var depth: float = 0.08 + (variant % 4) * 0.02
						var c2: Color = tint.lerp(Color(outfit["wrap"]), 0.18 * (variant % 3))
						dup.albedo_color = dup.albedo_color.lerp(c2, depth)
				mats.append(dup)
		for si in mats.size():
			mi.set_surface_override_material(si, mats[si])
	var ap: AnimationPlayer = null
	for ch in body.find_children("*", "AnimationPlayer", true, false):
		ap = ch as AnimationPlayer
		break
	if ap:
		if start_idle and ap.has_animation("Idle_Breathe"):
			ap.play("Idle_Breathe")
			ap.seek(_rng.randf() * 1.8, true)
			ap.speed_scale = 0.9 + (variant % 3) * 0.08
		elif ap.has_animation("Walk"):
			ap.play("Walk")
			ap.seek(_rng.randf() * 0.8, true)
			ap.speed_scale = 0.9 + (variant % 3) * 0.1
	root.set_meta("ap", ap)
	# Villager GLBs carry rigged hair/ngob hats/shawls in-model.
	# Attach optional carried basket directly to the spine bone so it moves cleanly with animation.
	if variant % 2 == 0:
		var skel: Skeleton3D = null
		for sn in body.find_children("*", "Skeleton3D", true, false):
			skel = sn as Skeleton3D
			break
		if skel != null and skel.find_bone("spine") >= 0:
			var ba := BoneAttachment3D.new()
			ba.bone_name = "spine"
			skel.add_child(ba)
			var basket := MeshInstance3D.new()
			var bm := CylinderMesh.new()
			bm.top_radius = 0.13
			bm.bottom_radius = 0.095
			bm.height = 0.19
			bm.radial_segments = 8
			basket.mesh = bm
			basket.material_override = _flat("#5e4c34")
			basket.position = Vector3(0.20, 0.02, 0.12)
			ba.add_child(basket)
	return root
var _detail_shader: Shader = null

func _flat(hex: String) -> Material:
	# cloth/props get woven-grain and wear detail instead of flat plastic colour
	if ResourceLoader.exists("res://assets/shaders/detail_surface.gdshader"):
		if _detail_shader == null:
			_detail_shader = load("res://assets/shaders/detail_surface.gdshader")
		if _detail_shader != null:
			var sm := ShaderMaterial.new()
			sm.shader = _detail_shader
			sm.set_shader_parameter("base_color", Color(hex))
			sm.set_shader_parameter("plank_width", 0.0)
			sm.set_shader_parameter("grain_strength", 0.4)
			sm.set_shader_parameter("weathering", 0.3)
			sm.set_shader_parameter("rough", 0.9)
			return sm
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(hex)
	m.roughness = 0.9
	return m


var animals: Array = []

func _animals(world: Node3D) -> void:
	var chicken_spots := [Vector3(-6.2, 0.02, 7.8), Vector3(5.9, 0.02, 7.1), Vector3(-4.9, 0.02, 3.3), Vector3(2.8, 0.02, 9.4)]
	for i in chicken_spots.size():
		var c := _make_chicken(i)
		c.position = chicken_spots[i]
		c.set_meta("home", chicken_spots[i])
		c.set_meta("phase", _rng.randf() * 10.0)
		world.add_child(c)
		animals.append(c)
	var dog := _make_dog()
	dog.position = Vector3(1.2, 0.02, 12.2)
	dog.set_meta("home", Vector3(1.2, 0.02, 12.2))
	dog.set_meta("phase", 0.0)
	world.add_child(dog)
	animals.append(dog)

func _make_chicken(variant: int) -> Node3D:
	var root := Node3D.new()
	root.name = "chicken_%d" % variant
	var body := MeshInstance3D.new()
	var bm := SphereMesh.new()
	bm.radius = 0.09
	bm.height = 0.16
	bm.radial_segments = 7
	bm.rings = 4
	body.mesh = bm
	body.material_override = _flat(["#8a6d4f", "#e0d6c2", "#5c4a33", "#a03831"][variant % 4])
	body.position.y = 0.13
	body.scale = Vector3(1, 0.85, 1.25)
	body.name = "body"
	root.add_child(body)
	var head := MeshInstance3D.new()
	var hm := SphereMesh.new()
	hm.radius = 0.045
	hm.height = 0.08
	hm.radial_segments = 6
	hm.rings = 3
	head.mesh = hm
	head.material_override = body.material_override
	head.position = Vector3(0, 0.24, 0.09)
	head.name = "head"
	root.add_child(head)
	var comb := MeshInstance3D.new()
	var cm2 := BoxMesh.new()
	cm2.size = Vector3(0.015, 0.03, 0.03)
	comb.mesh = cm2
	comb.material_override = _flat("#c33b2e")
	comb.position = Vector3(0, 0.285, 0.09)
	root.add_child(comb)
	var beak := MeshInstance3D.new()
	var bk := CylinderMesh.new()
	bk.top_radius = 0.0
	bk.bottom_radius = 0.015
	bk.height = 0.04
	bk.radial_segments = 4
	beak.mesh = bk
	beak.material_override = _flat("#d8a83c")
	beak.position = Vector3(0, 0.235, 0.135)
	beak.rotation.x = PI * 0.5
	root.add_child(beak)
	var tail := MeshInstance3D.new()
	var tm := BoxMesh.new()
	tm.size = Vector3(0.06, 0.09, 0.02)
	tail.mesh = tm
	tail.material_override = body.material_override
	tail.position = Vector3(0, 0.19, -0.11)
	tail.rotation.x = -0.6
	root.add_child(tail)
	for side in [-1, 1]:
		var leg := MeshInstance3D.new()
		var lm := CylinderMesh.new()
		lm.top_radius = 0.008
		lm.bottom_radius = 0.008
		lm.height = 0.09
		leg.mesh = lm
		leg.material_override = _flat("#c9a03c")
		leg.position = Vector3(side * 0.03, 0.045, 0)
		root.add_child(leg)
	return root

func _make_dog() -> Node3D:
	var root := Node3D.new()
	root.name = "soi_dog"
	var body := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.16, 0.18, 0.42)
	body.mesh = bm
	body.material_override = _flat("#9c8055")
	body.position.y = 0.28
	root.add_child(body)
	var head := MeshInstance3D.new()
	var hm := BoxMesh.new()
	hm.size = Vector3(0.13, 0.13, 0.16)
	head.mesh = hm
	head.material_override = _flat("#9c8055")
	head.position = Vector3(0, 0.42, 0.26)
	head.name = "head"
	root.add_child(head)
	var snout := MeshInstance3D.new()
	var sm := BoxMesh.new()
	sm.size = Vector3(0.07, 0.06, 0.10)
	snout.mesh = sm
	snout.material_override = _flat("#8a6d44")
	snout.position = Vector3(0, 0.39, 0.36)
	root.add_child(snout)
	for side in [-1, 1]:
		var ear := MeshInstance3D.new()
		var em := BoxMesh.new()
		em.size = Vector3(0.035, 0.07, 0.02)
		ear.mesh = em
		ear.material_override = _flat("#7d6540")
		ear.position = Vector3(side * 0.05, 0.51, 0.24)
		ear.rotation.z = side * 0.25
		root.add_child(ear)
	for sx in [-1, 1]:
		for sz in [-1, 1]:
			var leg := MeshInstance3D.new()
			var lm := CylinderMesh.new()
			lm.top_radius = 0.02
			lm.bottom_radius = 0.017
			lm.height = 0.20
			leg.mesh = lm
			leg.material_override = _flat("#8a6d44")
			leg.position = Vector3(sx * 0.055, 0.10, sz * 0.15)
			root.add_child(leg)
	var tail := MeshInstance3D.new()
	var tm := CylinderMesh.new()
	tm.top_radius = 0.012
	tm.bottom_radius = 0.02
	tm.height = 0.22
	tail.mesh = tm
	tail.material_override = _flat("#9c8055")
	tail.position = Vector3(0, 0.40, -0.24)
	tail.rotation.x = 1.0
	tail.name = "tail"
	root.add_child(tail)
	return root

var fireflies: Array = []
var fish: Array = []
var pray_npc: Node3D = null

var _ff_mm: MultiMesh = null

func build_atmosphere(world: Node3D) -> void:
	# clusters: canal lane + temple/school fields + west pump paddies (40 specks -> 1 MultiMesh draw call)
	var clusters := [
		[Vector3(-2.8, 0.5, 27.0), Vector3(0.9, 0.6, 9.0), 14],
		[Vector3(10.0, 0.7, 48.0), Vector3(6.0, 0.8, 6.0), 16],
		[Vector3(-13.0, 0.6, -7.0), Vector3(4.5, 0.7, 4.0), 10],
	]
	var total:int=0
	for cl in clusters: total+=cl[2]
	_ff_mm = MultiMesh.new()
	_ff_mm.transform_format = MultiMesh.TRANSFORM_3D
	var sm := SphereMesh.new(); sm.radius = 0.028; sm.height = 0.056; sm.radial_segments = 6; sm.rings = 3
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(0.92, 1.0, 0.42)
	sm.material = mat
	_ff_mm.mesh = sm
	_ff_mm.instance_count = total
	for i in total:
		var cl:Array=clusters[i%clusters.size()]
		var ctr:Vector3=cl[0]; var ext:Vector3=cl[1]
		var bp:Vector3 = ctr+Vector3(_rng.randf_range(-ext.x,ext.x),_rng.randf_range(-ext.y*0.5,ext.y),_rng.randf_range(-ext.z,ext.z))
		_ff_mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, bp))
		fireflies.append({"idx": i, "seed": _rng.randf() * 100.0, "base": bp})
	var ff_mmi := MultiMeshInstance3D.new()
	ff_mmi.name = "Outskirts_fireflies"
	ff_mmi.multimesh = _ff_mm
	ff_mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.add_child(ff_mmi)
	for i in 3:
		var b := MeshInstance3D.new()
		var bm := BoxMesh.new(); bm.size = Vector3(0.05, 0.03, 0.16)
		bm.material = _flat("#8c9e99"); b.mesh = bm
		b.visible = false
		world.add_child(b)
		fish.append({"n": b, "t": _rng.randf_range(2.0, 9.0), "phase": 0.0, "x": _rng.randf_range(-4.5, -0.5), "z": _rng.randf_range(-14.8, -13.0)})
	var khwan := _make_villager({"shirt": "#4e5e3a", "wrap": "#33384a"}, 2, true, "npc_khwan")
	khwan.name = "npc_khwan"
	khwan.position = Vector3(5.2, -0.02, -13.5)
	khwan.rotation.y = 2.4
	khwan.set_meta("npc_tag", "npc_khwan")
	var khwan_label := Label3D.new()
	khwan_label.text = "ลุงขวัญ"
	khwan_label.font_size = 42
	khwan_label.pixel_size = 0.012
	khwan_label.position = Vector3(0, 1.95, 0)
	khwan_label.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	khwan_label.modulate = Color(0.95, 0.9, 0.75, 0.85)
	khwan_label.outline_size = 6
	khwan_label.outline_modulate = Color(0.05, 0.05, 0.08, 0.7)
	khwan.add_child(khwan_label)
	world.add_child(khwan)
	var oat := _make_villager({"shirt": "#c9852f", "wrap": "#37424e"}, 0, true, "npc_oat")
	oat.name = "npc_oat"
	oat.scale = Vector3(0.72, 0.72, 0.72)
	oat.position = Vector3(1.7, -0.13, 24.5)
	oat.rotation.y = -0.8
	oat.set_meta("npc_tag", "npc_oat")
	var oat_label := Label3D.new()
	oat_label.text = "โอ๊ต"
	oat_label.font_size = 42
	oat_label.pixel_size = 0.012
	oat_label.position = Vector3(0, 2.6, 0)
	oat_label.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	oat_label.modulate = Color(0.95, 0.9, 0.75, 0.85)
	oat_label.outline_size = 6
	oat_label.outline_modulate = Color(0.05, 0.05, 0.08, 0.7)
	oat.add_child(oat_label)
	world.add_child(oat)
	pray_npc = _make_villager({"shirt": "#6b5a70", "wrap": "#3e4454"}, 3, true, "npc_chuen")
	pray_npc.position = Vector3(0.0, -0.13, 36.4)
	pray_npc.rotation.y = PI  # faces south (+Z) toward SpiritShrine
	world.add_child(pray_npc)

func tick_animals(dt: float) -> void:
	for a in animals:
		if not is_instance_valid(a):
			continue
		var home: Vector3 = a.get_meta("home")
		var phase: float = a.get_meta("phase") + dt
		a.set_meta("phase", phase)
		if "chicken" in a.name:
			var wander := Vector3(sin(phase * 0.31), 0, cos(phase * 0.23)) * 0.9
			a.position = home + wander
			var head: Node3D = a.get_node_or_null("head")
			if head:
				var peck := maxf(0.0, sin(phase * 5.2)) * (1.0 if sin(phase * 0.7) > 0.4 else 0.0)
				head.position.y = 0.24 - peck * 0.13
				head.position.z = 0.09 + peck * 0.05
		else:
			var wander := Vector3(sin(phase * 0.13) * 2.2, 0, cos(phase * 0.09) * 1.1)
			a.position = home + wander
			a.rotation.y = atan2(cos(phase * 0.13), -sin(phase * 0.09))
			var tail: Node3D = a.get_node_or_null("tail")
			if tail:
				tail.rotation.z = sin(phase * 6.0) * 0.35

var _talang_ref: Node3D = null

func tick(dt: float, player_pos: Vector3 = Vector3(9999.0, 0.0, 9999.0)) -> void:
	# Smooth waypoint locomotion: accel/decel, stride sync, ground snap, personal-space yield
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state if is_inside_tree() else null
	if _talang_ref == null and get_parent() != null:
		_talang_ref = get_parent().find_child("TaLang", true, false) as Node3D
	var talang_vis: bool = (_talang_ref == null or _talang_ref.visible)
	for v in villagers:
		if not is_instance_valid(v):
			continue
		if v.get_meta("district", "") == "talang":
			v.visible = talang_vis
			if not talang_vis:
				continue
		var route: Array = v.get_meta("route")
		var leg: int = v.get_meta("leg")
		var t: float = v.get_meta("t")
		var base_speed: float = v.get_meta("speed")
		var cur_speed: float = float(v.get_meta("cur_speed", base_speed))
		var ap := v.get_meta("ap") as AnimationPlayer
		# Ground snap on first tick and every 0.25s
		var gt: float = float(v.get_meta("ground_t", 0.0)) - dt
		if gt <= 0.0 and space != null:
			v.set_meta("ground_t", 0.25)
			var gq := PhysicsRayQueryParameters3D.create(
				Vector3(v.position.x, v.position.y + 1.4, v.position.z),
				Vector3(v.position.x, v.position.y - 1.6, v.position.z),
				1
			)
			var gh: Dictionary = space.intersect_ray(gq)
			if not gh.is_empty():
				v.set_meta("ground_y", (gh["position"] as Vector3).y)
		else:
			v.set_meta("ground_t", gt)
		var g_y: float = float(v.get_meta("ground_y", v.position.y))
		# Personal-space yield to player (stop, breathe idle, turn politely toward player)
		var vp: Vector3 = v.position
		var to_p: Vector3 = player_pos - vp
		var p_horiz: float = Vector2(to_p.x, to_p.z).length()
		var yielding: bool = (p_horiz < 1.45 and absf(to_p.y) < 2.0)
		if yielding:
			cur_speed = move_toward(cur_speed, 0.0, 3.0 * dt)
			v.set_meta("cur_speed", cur_speed)
			if p_horiz > 0.15:
				v.rotation.y = lerp_angle(v.rotation.y, atan2(-to_p.x, -to_p.z), minf(1.0, dt * 5.0))
			if ap and ap.has_animation("Idle_Breathe"):
				if ap.current_animation != "Idle_Breathe":
					ap.play("Idle_Breathe", 0.28)
				ap.speed_scale = 1.0
			v.position.y = lerpf(v.position.y, g_y, minf(1.0, dt * 8.0))
			continue
		if v.has_meta("pause_left"):
			var pl: float = v.get_meta("pause_left") - dt
			cur_speed = move_toward(cur_speed, 0.0, 2.2 * dt)
			v.set_meta("cur_speed", cur_speed)
			if pl <= 0.0:
				v.remove_meta("pause_left")
				if ap and ap.has_animation("Walk"):
					ap.play("Walk", 0.24)
			else:
				v.set_meta("pause_left", pl)
				if ap and ap.has_animation("Idle_Breathe"):
					if ap.current_animation != "Idle_Breathe":
						ap.play("Idle_Breathe", 0.28)
					ap.speed_scale = 1.0
				v.position.y = lerpf(v.position.y, g_y, minf(1.0, dt * 8.0))
				continue
		var a: Vector3 = route[leg]
		var b: Vector3 = route[(leg + 1) % route.size()]
		var dist: float = maxf(a.distance_to(b), 0.01)
		var rem_m: float = (1.0 - t) * dist
		var want_speed: float = base_speed
		if rem_m < 1.1:
			want_speed = base_speed * clampf(rem_m / 1.1, 0.35, 1.0)
		cur_speed = move_toward(cur_speed, want_speed, 2.2 * dt)
		v.set_meta("cur_speed", cur_speed)
		t += dt * cur_speed / dist
		if t >= 1.0:
			t = 0.0
			leg = (leg + 1) % route.size()
			v.set_meta("leg", leg)
			var ph: float = float((leg * 7 + int(base_speed * 100)) % 13) / 13.0
			if ph < 0.45:
				v.set_meta("pause_left", 1.2 + ph * 9.0)
				if ap and ap.has_animation("Idle_Breathe"):
					ap.play("Idle_Breathe", 0.28)
					ap.speed_scale = 1.0
		v.set_meta("t", t)
		var pos: Vector3 = a.lerp(b, t)
		v.position.x = pos.x
		v.position.z = pos.z
		v.position.y = lerpf(v.position.y, g_y if v.has_meta("ground_y") else pos.y, minf(1.0, dt * 10.0))
		if ap and not v.has_meta("pause_left") and ap.has_animation("Walk"):
			if ap.current_animation != "Walk":
				ap.play("Walk", 0.24)
			ap.speed_scale = clampf(cur_speed / 1.10, 0.45, 1.50)
		var dir: Vector3 = b - a
		dir.y = 0.0
		if dir.length_squared() > 0.01:
			dir = dir.normalized()
			v.rotation.y = lerp_angle(v.rotation.y, atan2(-dir.x, -dir.z), minf(1.0, dt * 6.0))

func _tri(s: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, col: Color) -> void:
	var n: Vector3 = (c - a).cross(b - a).normalized()
	for v in [a, b, c]:
		s.set_normal(n)
		s.set_color(col)
		s.add_vertex(v)

var ff_clock:=0.0

func tick_atmosphere(dt:float):
	ff_clock+=dt
	if _ff_mm != null:
		for f in fireflies:
			var sd:float=f["seed"]
			var on:bool=(sin(ff_clock*2.2+sd*3.0)>-0.35)
			var p0:Vector3 = (f["base"] as Vector3) + Vector3(sin(ff_clock*0.7+sd)*0.5,sin(ff_clock*1.3+sd*2.0)*0.22,cos(ff_clock*0.5+sd)*0.5)
			var sc:float = 1.0 if on else 0.0
			_ff_mm.set_instance_transform(int(f["idx"]), Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * sc), p0))
	for fs in fish:
		fs["t"]-=dt
		if fs["t"]<=0.0 and fs["phase"]<=0.0:
			fs["phase"]=0.001
		if fs["phase"]>0.0:
			fs["phase"]+=dt*1.6
			var ph:float=fs["phase"]
			if ph>=1.0:
				fs["phase"]=0.0
				fs["t"]=randf_range(4.0,14.0)
				fs["x"]=randf_range(-4.5,-0.5)
				fs["n"].visible=false
			else:
				var n2:Node3D=fs["n"]
				n2.visible=true
				n2.position=Vector3(fs["x"],-0.15+sin(ph*PI)*0.55,fs["z"]+ph*0.7)
				n2.rotation.x=lerpf(-1.1,1.1,ph)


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

func _pcyl(parent: Node3D, pos: Vector3, r: float, h: float, mat: Material, tilt: float = 0.0, axis: Vector3 = Vector3.ZERO, roll: float = 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = r; cm.bottom_radius = r; cm.height = h; cm.radial_segments = 10
	mi.mesh = cm; mi.material_override = mat
	mi.position = pos
	if axis != Vector3.ZERO:
		mi.rotation = axis * tilt
	if roll != 0.0:
		mi.rotation.z = roll
	parent.add_child(mi)
	return mi

func _make_blade_clump() -> ArrayMesh:
	# one clump = 5 bent blades as triangles, vertex-colored dark-to-tip so the
	# multimesh tint multiplies a shaped gradient instead of a flat card
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for b in range(5):
		var ang := b * 1.256 + 0.3
		var dx := cos(ang) * 0.05
		var dz := sin(ang) * 0.05
		var lean := Vector3(cos(ang) * 0.09, 0, sin(ang) * 0.09)
		var h := 0.30 + float(b % 3) * 0.08
		var base := Vector3(dx * 0.5, 0, dz * 0.5)
		var dark := Color(0.55, 0.6, 0.55)
		var lite := Color(1.0, 1.0, 0.9)
		var w := 0.016
		var side := Vector3(-dz, 0, dx).normalized() * w
		# base triangle
		st.set_color(dark)
		st.add_vertex(base - side)
		st.add_vertex(base + side)
		st.set_color(lite)
		st.add_vertex(base + lean + Vector3(0, h, 0))
		# mirrored face so the blade reads from both sides
		st.set_color(dark)
		st.add_vertex(base + side)
		st.add_vertex(base - side)
		st.set_color(lite)
		st.add_vertex(base + lean + Vector3(0, h, 0))
	return st.commit()
