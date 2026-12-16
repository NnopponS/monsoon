extends Node
## The underground service room beneath the pump house — acts 3-4.
## Canon: a maintenance room someone repurposed to store the bound belongings
## of the drowned. Concrete, seep-water, candle light, too many small bundles.

static func build(world: Node3D) -> void:
	var root := Node3D.new()
	root.name = "ServiceChamber"
	root.position = Vector3(-12.5, -6.2, -6.0) # directly below the pump house
	world.add_child(root)

	var concrete := StandardMaterial3D.new()
	concrete.albedo_color = Color("#4e4a44")
	concrete.roughness = 0.93
	var dark_concrete := StandardMaterial3D.new()
	dark_concrete.albedo_color = Color("#3a3733")
	dark_concrete.roughness = 0.96
	var rust := StandardMaterial3D.new()
	rust.albedo_color = Color("#5d4530")
	rust.roughness = 0.7
	rust.metallic = 0.35

	# room shell: 7 x 3.2 x 5 meters, entered by stairs descending from the hatch end
	_box(root, Vector3(0, -0.15, 0), Vector3(7.0, 0.3, 5.0), dark_concrete, true) # floor
	_box(root, Vector3(0, 3.1, 0), Vector3(7.0, 0.3, 5.0), dark_concrete, false) # ceiling
	_box(root, Vector3(-3.5, 1.5, 0), Vector3(0.3, 3.2, 5.0), concrete, true) # west
	_box(root, Vector3(3.5, 1.5, 0), Vector3(0.3, 3.2, 5.0), concrete, true) # east
	_box(root, Vector3(0, 1.5, -2.5), Vector3(7.0, 3.2, 0.3), concrete, true) # north
	_box(root, Vector3(0, 1.5, 2.5), Vector3(7.0, 3.2, 0.3), concrete, true) # south

	# water seep sheet on the floor — thin reflective plane
	var seep := MeshInstance3D.new()
	var sp := PlaneMesh.new()
	sp.size = Vector2(6.4, 4.4)
	seep.mesh = sp
	var water := StandardMaterial3D.new()
	water.albedo_color = Color("#20262a")
	water.metallic = 0.5
	water.roughness = 0.18
	water.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	water.albedo_color.a = 0.55
	seep.material_override = water
	seep.position = Vector3(0, 0.02, 0)
	root.add_child(seep)

	# shelving along the north wall: three plank tiers crowded with bound bundles
	var plank := StandardMaterial3D.new()
	plank.albedo_color = Color("#5a4632")
	plank.roughness = 0.9
	for tier in 3:
		_box(root, Vector3(0, 0.75 + tier * 0.62, -2.15), Vector3(6.0, 0.06, 0.55), plank, false)
	# the bound belongings: small cloth-wrapped bundles, each tied — some with names
	var cloths := [Color("#8a7a68"), Color("#6d5f50"), Color("#7a6a55"), Color("#93857a")]
	var rng := RandomNumberGenerator.new()
	rng.seed = 406
	for i in 26:
		var tier := i % 3
		var bundle := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(rng.randf_range(0.14, 0.24), rng.randf_range(0.10, 0.17), rng.randf_range(0.12, 0.2))
		bundle.mesh = bm
		var cm := StandardMaterial3D.new()
		cm.albedo_color = cloths[i % cloths.size()].lerp(Color("#2c2c30"), rng.randf() * 0.4)
		cm.roughness = 0.95
		bundle.material_override = cm
		bundle.position = Vector3(-2.7 + (i / 3) * 0.62 + rng.randf_range(-0.08, 0.08), 0.78 + tier * 0.62 + bm.size.y / 2, -2.15 + rng.randf_range(-0.06, 0.06))
		bundle.rotation.y = rng.randf_range(-0.35, 0.35)
		root.add_child(bundle)
		# black binding thread: thin dark band around each bundle
		var band := MeshInstance3D.new()
		var bb := BoxMesh.new()
		bb.size = Vector3(bm.size.x + 0.012, 0.015, bm.size.z + 0.012)
		band.mesh = bb
		var dk := StandardMaterial3D.new()
		dk.albedo_color = Color("#151312")
		band.material_override = dk
		band.position = bundle.position
		band.rotation.y = bundle.rotation.y
		root.add_child(band)

	# cassette tapes stacked on a crate — the recordings of the dead
	for i in 7:
		var tape := MeshInstance3D.new()
		var tm := BoxMesh.new()
		tm.size = Vector3(0.11, 0.018, 0.07)
		tape.mesh = tm
		var tmat := StandardMaterial3D.new()
		tmat.albedo_color = Color("#2a2a2e") if i % 3 else Color("#4a3a30")
		tape.material_override = tmat
		tape.position = Vector3(-1.4 + (i % 3) * 0.13, 0.06 + (i / 3) * 0.02, -1.7)
		tape.rotation.y = rng.randf_range(-0.4, 0.4)
		root.add_child(tape)

	# candles: clusters of warm light — the only illumination besides seep reflections
	for c in [Vector3(-2.2, 0.02, -1.6), Vector3(1.8, 0.02, -1.9), Vector3(2.6, 0.02, 1.4), Vector3(-2.9, 0.02, 1.8), Vector3(0.4, 0.79, -2.1)]:
		var candle := MeshInstance3D.new()
		var cm2 := CylinderMesh.new()
		cm2.top_radius = 0.018; cm2.bottom_radius = 0.022; cm2.height = 0.09
		candle.mesh = cm2
		var wax := StandardMaterial3D.new()
		wax.albedo_color = Color("#d8c9a8")
		candle.material_override = wax
		candle.position = c + Vector3(0, 0.045, 0)
		root.add_child(candle)
		var glow := OmniLight3D.new()
		glow.light_color = Color("#ff9a3c")
		glow.light_energy = 0.55
		glow.omni_range = 3.2
		glow.position = c + Vector3(0, 0.16, 0)
		glow.name = "chamber_candle_glow"
		root.add_child(glow)

	# the main valve wheel on the east wall pipe — the act-4 objective
	var pipe := MeshInstance3D.new()
	var pm := CylinderMesh.new()
	pm.top_radius = 0.09; pm.bottom_radius = 0.09; pm.height = 3.0
	pipe.mesh = pm
	pipe.material_override = rust
	pipe.position = Vector3(3.15, 1.5, 0.8)
	root.add_child(pipe)
	var valve := MeshInstance3D.new()
	var vm := TorusMesh.new()
	vm.inner_radius = 0.16; vm.outer_radius = 0.22
	valve.mesh = vm
	valve.material_override = rust
	valve.position = Vector3(3.15, 1.15, 0.8)
	valve.rotation.x = PI / 2
	valve.name = "main_valve_visual"
	root.add_child(valve)
	# spokes
	for sp_i in 3:
		var spoke := MeshInstance3D.new()
		var sm := BoxMesh.new()
		sm.size = Vector3(0.4, 0.025, 0.025)
		spoke.mesh = sm
		spoke.material_override = rust
		spoke.position = valve.position
		spoke.rotation.y = sp_i * PI / 3
		root.add_child(spoke)

	# interaction marks
	for mk in {"chamber_valve": Vector3(3.0, 1.0, 0.8), "chamber_bundles": Vector3(0.0, 0.9, -1.9), "chamber_tapes": Vector3(-1.4, 0.3, -1.7), "chamber_exit": Vector3(2.6, 0.3, 2.0)}:
		var m := Node3D.new()
		m.name = mk
		m.position = {"chamber_valve": Vector3(3.0, 1.0, 0.8), "chamber_bundles": Vector3(0.0, 0.9, -1.9), "chamber_tapes": Vector3(-1.4, 0.3, -1.7), "chamber_exit": Vector3(2.6, 0.3, 2.0)}[mk]
		root.add_child(m)

static func _box(parent: Node3D, pos: Vector3, size: Vector3, mat: Material, solid: bool) -> void:
	var b := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	b.mesh = bm
	b.material_override = mat
	b.position = pos
	parent.add_child(b)
	if solid:
		var body := StaticBody3D.new()
		body.collision_layer = 1
		var shape := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = size
		shape.shape = bs
		body.add_child(shape)
		body.position = pos
		parent.add_child(body)
