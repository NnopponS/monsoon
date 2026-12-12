extends Node3D
## Outskirts: distant mountain ridges, dense treelines hiding the world edge,
## extended vegetation and ambient villager NPCs. Purely visual/atmospheric —
## no gameplay collision beyond what the market already has.

var _rng := RandomNumberGenerator.new()
var villagers: Array = []

func build(world: Node3D) -> void:
	_rng.seed = 2547
	_mountains(world)
	_treeline(world)
	_paddy_and_scrub(world)
	_villagers(world)

# ---------- distant mountains: two layered silhouette rings ----------
func _mountains(world: Node3D) -> void:
	for ring in 2:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var radius: float = 190.0 + ring * 110.0
		var base_col: Color = [Color("#26343f"), Color("#1d2a35")][ring]
		var peaks := 26 + ring * 8
		for i in peaks:
			var a0 := TAU * i / peaks
			var a1 := TAU * (i + 1) / peaks
			var cx := cos((a0 + a1) * 0.5) * radius
			var cz := sin((a0 + a1) * 0.5) * radius - 15.0
			var w := radius * (a1 - a0) * 1.35
			var h := (26.0 + 22.0 * _rng.randf()) * (1.0 - ring * 0.25)
			var skew := (_rng.randf() - 0.5) * w * 0.4
			var tangent := Vector3(-sin((a0 + a1) * 0.5), 0, cos((a0 + a1) * 0.5))
			var p0 := Vector3(cx, -4.0, cz) - tangent * w * 0.5
			var p1 := Vector3(cx, -4.0, cz) + tangent * w * 0.5
			var top := Vector3(cx, -4.0, cz) + tangent * skew + Vector3.UP * h
			# shoulder ridges: two tris per peak give a faceted silhouette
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

# ---------- dense treeline ring: trunks + canopy blobs as multimesh ----------
func _treeline(world: Node3D) -> void:
	var count := 240
	var trunk_mesh := CylinderMesh.new()
	trunk_mesh.top_radius = 0.14
	trunk_mesh.bottom_radius = 0.24
	trunk_mesh.height = 1.0
	trunk_mesh.radial_segments = 6
	var trunk_mm := MultiMesh.new()
	trunk_mm.transform_format = MultiMesh.TRANSFORM_3D
	trunk_mm.mesh = trunk_mesh
	trunk_mm.instance_count = count
	var canopy_mesh := SphereMesh.new()
	canopy_mesh.radius = 1.0
	canopy_mesh.height = 2.0
	canopy_mesh.radial_segments = 8
	canopy_mesh.rings = 4
	var canopy_mm := MultiMesh.new()
	canopy_mm.transform_format = MultiMesh.TRANSFORM_3D
	canopy_mm.use_colors = true
	canopy_mm.mesh = canopy_mesh
	canopy_mm.instance_count = count * 2
	var idx := 0
	for i in count:
		var ang := TAU * i / count + _rng.randf() * 0.08
		var rad := 52.0 + _rng.randf() * 34.0
		var x := cos(ang) * rad
		var z := sin(ang) * rad - 15.0
		# keep the canal mouth open to the north (negative z beyond pier)
		if z < -45.0 and absf(x) < 14.0:
			z -= 40.0
		var h := 5.5 + _rng.randf() * 6.5
		var lean := (_rng.randf() - 0.5) * 0.14
		var basis := Basis(Vector3.FORWARD, lean).scaled_local(Vector3(1, h, 1))
		trunk_mm.set_instance_transform(i, Transform3D(basis, Vector3(x, h * 0.5 - 0.4, z)))
		for k in 2:
			var cr := (2.6 + _rng.randf() * 2.8) * (1.0 - k * 0.3)
			var cy := h - 0.6 + k * (1.1 + _rng.randf() * 0.8)
			var off := Vector3((_rng.randf() - 0.5) * 1.6, 0, (_rng.randf() - 0.5) * 1.6)
			var cb := Basis.IDENTITY.scaled_local(Vector3(cr, cr * 0.78, cr))
			canopy_mm.set_instance_transform(idx, Transform3D(cb, Vector3(x, cy, z) + off))
			var shade := 0.75 + _rng.randf() * 0.55
			var hue_shift := _rng.randf() * 0.14
			canopy_mm.set_instance_color(idx, Color(0.30 + hue_shift, 0.42 * shade + hue_shift * 0.4, 0.26 * shade, 1.0))
			idx += 1
	var trunks := MultiMeshInstance3D.new()
	trunks.multimesh = trunk_mm
	var tm := StandardMaterial3D.new()
	tm.albedo_color = Color("#4a3d2e")
	tm.roughness = 0.95
	trunks.material_override = tm
	trunks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	trunks.name = "Outskirts_trunks"
	world.add_child(trunks)
	var canopies := MultiMeshInstance3D.new()
	canopies.multimesh = canopy_mm
	var cm := StandardMaterial3D.new()
	cm.albedo_color = Color("#ffffff")
	cm.vertex_color_use_as_albedo = true
	cm.roughness = 0.9
	canopies.material_override = cm
	canopies.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	canopies.name = "Outskirts_canopies"
	world.add_child(canopies)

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
 vec3 wet = vec3(0.14,0.17,0.12);
 vec3 moss = vec3(0.23,0.29,0.18);
 vec3 stubble = vec3(0.32,0.31,0.20);
 vec3 c = mix(wet,moss,smoothstep(0.25,0.62,n));
 c = mix(c,stubble,smoothstep(0.68,0.9,n)*0.7);
 // paddy field gridlines: low bunds every ~9m
 vec2 g = abs(fract(wp/9.0)-0.5);
 float bund = smoothstep(0.46,0.5,max(g.x,g.y));
 c = mix(c,vec3(0.20,0.18,0.13),bund*0.8);
 ALBEDO = c;
 ROUGHNESS = 0.95;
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
	scm.albedo_color = Color("#42543a")
	scm.roughness = 1.0
	sc.material_override = scm
	sc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sc.name = "Outskirts_scrub"
	world.add_child(sc)

# ---------- ambient villager NPCs walking fixed loops ----------
func _villagers(world: Node3D) -> void:
	# market aisle and pier loops — simple procedural figures, bobbing walk
	var routes := [
		[Vector3(-5.6, 0.02, 6.0), Vector3(-5.9, 0.02, -8.5), Vector3(-4.6, 0.02, -9.5), Vector3(-4.9, 0.02, 5.5)],
		[Vector3(5.4, 0.02, 4.0), Vector3(5.7, 0.02, -7.6), Vector3(4.8, 0.02, -8.6), Vector3(4.7, 0.02, 4.6)],
		[Vector3(-2.0, 0.08, -13.6), Vector3(5.8, 0.08, -13.9), Vector3(6.2, 0.08, -13.2), Vector3(-1.6, 0.08, -13.2)],
		[Vector3(1.8, 0.02, 8.6), Vector3(-2.6, 0.02, 8.9), Vector3(-2.9, 0.02, 6.8), Vector3(2.1, 0.02, 6.6)],
		[Vector3(-6.8, 0.02, 0.5), Vector3(-6.9, 0.02, 9.8), Vector3(-6.2, 0.02, 10.4), Vector3(-6.1, 0.02, 1.2)],
	]
	var outfits := [
		{"shirt": "#7a5b74", "wrap": "#41435c"},
		{"shirt": "#5c6e52", "wrap": "#4d3f33"},
		{"shirt": "#8a6d4f", "wrap": "#37424e"},
		{"shirt": "#6b5151", "wrap": "#555f43"},
		{"shirt": "#4e6470", "wrap": "#5e4632"},
	]
	for i in routes.size():
		var v := _make_villager(outfits[i], i)
		v.position = routes[i][0]
		v.set_meta("route", routes[i])
		v.set_meta("leg", 0)
		v.set_meta("t", _rng.randf())
		v.set_meta("speed", 0.55 + _rng.randf() * 0.35)
		v.name = "Villager_%d" % i
		world.add_child(v)
		villagers.append(v)

func _make_villager(outfit: Dictionary, variant: int) -> Node3D:
	var root := Node3D.new()
	# wrap skirt / sarong
	var lower := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.16
	cyl.bottom_radius = 0.21
	cyl.height = 0.72
	cyl.radial_segments = 8
	lower.mesh = cyl
	lower.material_override = _flat(outfit["wrap"])
	lower.position.y = 0.38
	root.add_child(lower)
	# shirt torso
	var torso := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.34, 0.5, 0.2)
	torso.mesh = box
	torso.material_override = _flat(outfit["shirt"])
	torso.position.y = 1.0
	torso.name = "torso"
	root.add_child(torso)
	# head
	var head := MeshInstance3D.new()
	var sph := SphereMesh.new()
	sph.radius = 0.115
	sph.height = 0.23
	sph.radial_segments = 8
	sph.rings = 4
	head.mesh = sph
	head.material_override = _flat("#8a6844")
	head.position.y = 1.38
	root.add_child(head)
	# hair / headwrap
	var hair := MeshInstance3D.new()
	var cap := SphereMesh.new()
	cap.radius = 0.12
	cap.height = 0.13
	cap.radial_segments = 8
	cap.rings = 3
	hair.mesh = cap
	hair.material_override = _flat("#1c1712" if variant % 2 else "#3a2c1c")
	hair.position.y = 1.44
	root.add_child(hair)
	# arms: simple cylinders hanging
	for s in [-1, 1]:
		var arm := MeshInstance3D.new()
		var ac := CylinderMesh.new()
		ac.top_radius = 0.045
		ac.bottom_radius = 0.038
		ac.height = 0.5
		ac.radial_segments = 6
		arm.mesh = ac
		arm.material_override = _flat(outfit["shirt"])
		arm.position = Vector3(s * 0.22, 0.98, 0)
		arm.name = "arm_%d" % s
		root.add_child(arm)
	# some carry a basket or umbrella
	if variant % 2 == 0:
		var basket := MeshInstance3D.new()
		var bm := CylinderMesh.new()
		bm.top_radius = 0.16
		bm.bottom_radius = 0.11
		bm.height = 0.22
		bm.radial_segments = 8
		basket.mesh = bm
		basket.material_override = _flat("#9c8a5a")
		basket.position = Vector3(0.26, 1.32, 0)
		root.add_child(basket)
	else:
		var pole := MeshInstance3D.new()
		var pm := CylinderMesh.new()
		pm.top_radius = 0.012
		pm.bottom_radius = 0.012
		pm.height = 0.9
		pole.mesh = pm
		pole.material_override = _flat("#5c4a33")
		pole.position = Vector3(-0.25, 1.35, 0)
		root.add_child(pole)
		var canopy := MeshInstance3D.new()
		var cmesh := CylinderMesh.new()
		cmesh.top_radius = 0.02
		cmesh.bottom_radius = 0.46
		cmesh.height = 0.2
		cmesh.radial_segments = 8
		canopy.mesh = cmesh
		canopy.material_override = _flat("#7d3f35")
		canopy.position = Vector3(-0.25, 1.85, 0)
		root.add_child(canopy)
	return root

func _flat(hex: String) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(hex)
	m.roughness = 0.9
	return m

func tick(dt: float) -> void:
	# waypoint walking with a gentle bob; cheap and allocation-free
	for v in villagers:
		if not is_instance_valid(v):
			continue
		var route: Array = v.get_meta("route")
		var leg: int = v.get_meta("leg")
		var t: float = v.get_meta("t")
		var speed: float = v.get_meta("speed")
		var a: Vector3 = route[leg]
		var b: Vector3 = route[(leg + 1) % route.size()]
		var dist := a.distance_to(b)
		t += dt * speed / maxf(dist, 0.01)
		if t >= 1.0:
			t = 0.0
			leg = (leg + 1) % route.size()
			v.set_meta("leg", leg)
		v.set_meta("t", t)
		var pos := a.lerp(b, t)
		pos.y += absf(sin(Time.get_ticks_msec() * 0.006 * speed + leg)) * 0.035
		v.position = pos
		var dir := (b - a).normalized()
		if dir.length() > 0.1:
			v.rotation.y = lerp_angle(v.rotation.y, atan2(dir.x, dir.z), minf(1.0, dt * 6.0))

func _tri(s: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, col: Color) -> void:
	var n: Vector3 = (c - a).cross(b - a).normalized()
	for v in [a, b, c]:
		s.set_normal(n)
		s.set_color(col)
		s.add_vertex(v)
