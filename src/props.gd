extends Node
## Physical puzzle props: small takeable world items with simple authored meshes.
## Each item is a Node3D registered in the host's marks dict.

static func make_item(id: String) -> Node3D:
	var root := Node3D.new()
	root.name = id
	match id:
		"item_gear":
			var gear := MeshInstance3D.new()
			var torus := TorusMesh.new()
			torus.inner_radius = 0.045
			torus.outer_radius = 0.11
			gear.mesh = torus
			gear.material_override = _mat("#5a5248", 0.55, 0.4)
			gear.rotation.x = PI * 0.5
			root.add_child(gear)
			# teeth
			for i in 8:
				var tooth := MeshInstance3D.new()
				var box := BoxMesh.new()
				box.size = Vector3(0.032, 0.025, 0.045)
				tooth.mesh = box
				tooth.material_override = _mat("#524a40", 0.55, 0.4)
				var a := TAU * i / 8.0
				tooth.position = Vector3(cos(a) * 0.115, 0, sin(a) * 0.115)
				tooth.rotation.y = -a
				gear.add_child(tooth)
				tooth.rotation.x = -PI * 0.5
		"item_oil":
			var can := MeshInstance3D.new()
			var cyl := CylinderMesh.new()
			cyl.top_radius = 0.045
			cyl.bottom_radius = 0.05
			cyl.height = 0.13
			cyl.radial_segments = 8
			can.mesh = cyl
			can.material_override = _mat("#7d3f35", 0.5, 0.5)
			can.position.y = 0.065
			root.add_child(can)
			var spout := MeshInstance3D.new()
			var sp := CylinderMesh.new()
			sp.top_radius = 0.008
			sp.bottom_radius = 0.014
			sp.height = 0.07
			spout.mesh = sp
			spout.material_override = _mat("#676d66", 0.4, 0.6)
			spout.position = Vector3(0.02, 0.15, 0)
			spout.rotation.z = -0.5
			root.add_child(spout)
			var cap := MeshInstance3D.new()
			var cp := CylinderMesh.new()
			cp.top_radius = 0.05
			cp.bottom_radius = 0.05
			cp.height = 0.015
			cap.mesh = cp
			cap.material_override = _mat("#c9b96a", 0.45, 0.5)
			cap.position.y = 0.135
			root.add_child(cap)
	# gentle attention glint: a small emissive disc beneath
	var glow := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 0.13
	disc.bottom_radius = 0.13
	disc.height = 0.005
	disc.radial_segments = 12
	glow.mesh = disc
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(0.72, 0.95, 0.75, 0.22)
	gm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	gm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.material_override = gm
	glow.position.y = 0.004
	glow.name = "glint"
	root.add_child(glow)
	return root

static func _mat(hex: String, rough: float, metal: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(hex)
	m.roughness = rough
	m.metallic = metal
	return m
