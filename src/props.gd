extends Node
## Physical puzzle props: small takeable world items with simple authored meshes.
## Each item is a Node3D registered in the host's marks dict.

static func make_item(id: String) -> Node3D:
	var root := Node3D.new()
	root.name = id
	# Blender-authored weapons replace primitive compositions
	var glb_map := {"item_pipe": "res://assets/models/props/club.glb", "item_flaregun": "res://assets/models/props/flaregun.glb", "item_knife": "res://assets/models/props/knife.glb",
		"item_oil": "res://assets/models/props/oilcan.glb", "item_candle": "res://assets/models/props/candle.glb", "item_incense": "res://assets/models/props/incense.glb",
		"item_battery": "res://assets/models/props/battery.glb", "item_tape_small": "res://assets/models/props/cassette.glb",
		"item_kite": "res://assets/models/props/kite.glb", "item_trap": "res://assets/models/props/trap.glb",
		"item_flowers": "res://assets/models/props/flowers.glb", "item_heal": "res://assets/models/props/herbs.glb", "item_heal2": "res://assets/models/props/herbs.glb", "item_heal3": "res://assets/models/props/herbs.glb", "item_heal4": "res://assets/models/props/herbs.glb", "item_heal5": "res://assets/models/props/herbs.glb"}
	if glb_map.has(id) and ResourceLoader.exists(glb_map[id]):
		var wscene: PackedScene = load(glb_map[id])
		var w := wscene.instantiate()
		if id in ["item_pipe", "item_knife", "item_flaregun"]:
			w.rotation.x = PI * 0.5  # lay flat for the ground pickup
		root.add_child(w)
		return root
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
		"item_flowers":
			# jasmine garland: a ring of small pale spheres on a string
			for i in 10:
				var bud := MeshInstance3D.new()
				var bs := SphereMesh.new()
				bs.radius = 0.022; bs.height = 0.04
				bud.mesh = bs
				bud.material_override = _mat("#e8e4cf", 0.9, 0.2)
				var ang := TAU * i / 10.0
				bud.position = Vector3(cos(ang) * 0.055, 0.03, sin(ang) * 0.055)
				root.add_child(bud)
			var center := MeshInstance3D.new()
			var cs := SphereMesh.new()
			cs.radius = 0.02; cs.height = 0.035
			center.mesh = cs
			center.material_override = _mat("#c94f42", 0.8, 0.25)
			center.position.y = 0.03
			root.add_child(center)
		"item_incense":
			# bundle of thin sticks in a paper wrap
			for i in 5:
				var stick := MeshInstance3D.new()
				var st := CylinderMesh.new()
				st.top_radius = 0.004; st.bottom_radius = 0.004; st.height = 0.18
				stick.mesh = st
				stick.material_override = _mat("#8a5b3c", 0.85, 0.15)
				stick.position = Vector3((i - 2) * 0.012, 0.09, (i % 2) * 0.01)
				stick.rotation.z = (i - 2) * 0.04
				root.add_child(stick)
			var wrap := MeshInstance3D.new()
			var wb := BoxMesh.new()
			wb.size = Vector3(0.07, 0.05, 0.03)
			wrap.mesh = wb
			wrap.material_override = _mat("#d8c99b", 0.9, 0.1)
			wrap.position.y = 0.03
			root.add_child(wrap)
		"item_tape_small":
			# palm-sized cassette tape — the hidden transmitter tape
			var shell := MeshInstance3D.new()
			var sm := BoxMesh.new()
			sm.size = Vector3(0.1, 0.065, 0.014)
			shell.mesh = sm
			shell.material_override = _mat("#2c2c30", 0.55, 0.1)
			shell.position.y = 0.035
			root.add_child(shell)
			for hx in [-0.024, 0.024]:
				var hub := MeshInstance3D.new()
				var hm := CylinderMesh.new()
				hm.top_radius = 0.011; hm.bottom_radius = 0.011; hm.height = 0.016
				hub.mesh = hm
				hub.material_override = _mat("#b8b0a0", 0.6, 0.1)
				hub.position = Vector3(hx, 0.035, 0.008)
				root.add_child(hub)
		"item_battery":
			# heavy round battery terminal pack from the loudspeaker tower
			var cell := MeshInstance3D.new()
			var bm := CylinderMesh.new()
			bm.top_radius = 0.05; bm.bottom_radius = 0.05; bm.height = 0.11
			cell.mesh = bm
			cell.material_override = _mat("#5a3d31", 0.6, 0.15)
			cell.position.y = 0.055
			root.add_child(cell)
			var cap := MeshInstance3D.new()
			var cb := CylinderMesh.new()
			cb.top_radius = 0.018; cb.bottom_radius = 0.018; cb.height = 0.02
			cap.mesh = cb
			cap.material_override = _mat("#b8b8b8", 0.35, 0.6)
			cap.position.y = 0.12
			root.add_child(cap)
		"item_flaregun":
			# boatman's flare pistol: fat barrel, wooden grip
			var barrel := MeshInstance3D.new()
			var bm := CylinderMesh.new()
			bm.top_radius = 0.024; bm.bottom_radius = 0.028; bm.height = 0.22
			barrel.mesh = bm
			barrel.material_override = _mat("#7a6a55", 0.55, 0.6)
			barrel.position = Vector3(0, 0.16, 0)
			barrel.rotation.x = PI / 2
			root.add_child(barrel)
			var grip2 := MeshInstance3D.new()
			var gm2 := BoxMesh.new()
			gm2.size = Vector3(0.03, 0.11, 0.045)
			grip2.mesh = gm2
			grip2.material_override = _mat("#4a3626", 0.85, 0.0)
			grip2.position = Vector3(0, 0.07, 0.05)
			grip2.rotation.x = 0.28
			root.add_child(grip2)
		"item_flare_a", "item_flare_b":
			# red flare shell: stubby cardboard tube with brass base
			var shell := MeshInstance3D.new()
			var sm := CylinderMesh.new()
			sm.top_radius = 0.018; sm.bottom_radius = 0.018; sm.height = 0.12
			shell.mesh = sm
			shell.material_override = _mat("#a03028", 0.7, 0.1)
			shell.position = Vector3(0, 0.06, 0)
			root.add_child(shell)
			var base := MeshInstance3D.new()
			var bbm := CylinderMesh.new()
			bbm.top_radius = 0.019; bbm.bottom_radius = 0.019; bbm.height = 0.02
			base.mesh = bbm
			base.material_override = _mat("#c8a850", 0.35, 0.8)
			base.position = Vector3(0, 0.01, 0)
			root.add_child(base)
		"item_pipe":
			# heavy bamboo-yard pipe: rusted iron tube with tape grip
			var tube := MeshInstance3D.new()
			var tm := CylinderMesh.new()
			tm.top_radius = 0.022; tm.bottom_radius = 0.022; tm.height = 0.78
			tube.mesh = tm
			tube.material_override = _mat("#6a5f52", 0.5, 0.55)
			tube.position = Vector3(0, 0.06, 0)
			tube.rotation.z = PI / 2.1
			root.add_child(tube)
			var grip := MeshInstance3D.new()
			var gm := CylinderMesh.new()
			gm.top_radius = 0.026; gm.bottom_radius = 0.026; gm.height = 0.16
			grip.mesh = gm
			grip.material_override = _mat("#3d3a33", 0.8, 0.05)
			grip.position = Vector3(0.22, 0.06, 0.02)
			grip.rotation.z = PI / 2.1
			root.add_child(grip)
		"item_trap":
			# bamboo fish trap (lob) with ominous black thread bound around the neck
			var cage := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = 0.05; cm.bottom_radius = 0.11; cm.height = 0.3; cm.radial_segments = 8
			cage.mesh = cm
			cage.material_override = _mat("#9a7d4f", 0.85, 0.05)
			cage.position.y = 0.15
			root.add_child(cage)
			for ri in range(3):
				var ring := MeshInstance3D.new()
				var rm := TorusMesh.new()
				rm.inner_radius = 0.055 + 0.02 * ri; rm.outer_radius = 0.062 + 0.02 * ri
				ring.mesh = rm
				ring.material_override = _mat("#7d6538", 0.85, 0.05)
				ring.position.y = 0.06 + 0.1 * ri
				ring.rotation.x = PI / 2.0
				root.add_child(ring)
			var thread := MeshInstance3D.new()
			var tm := TorusMesh.new()
			tm.inner_radius = 0.052; tm.outer_radius = 0.056
			thread.mesh = tm
			thread.material_override = _mat("#151313", 0.6, 0.0)
			thread.position.y = 0.27
			thread.rotation.x = PI / 2.0
			root.add_child(thread)
		"item_kite":
			# kid's diamond kite — red/yellow paper with a tail
			var paper := MeshInstance3D.new()
			var tri := PrismMesh.new()
			tri.size = Vector3(0.34, 0.02, 0.42)
			paper.mesh = tri
			paper.material_override = _mat("#c8452f", 0.7, 0.2)
			paper.position.y = 0.05
			paper.rotation.z = 0.35
			root.add_child(paper)
			var spar := MeshInstance3D.new()
			var sb := BoxMesh.new()
			sb.size = Vector3(0.02, 0.015, 0.46)
			spar.mesh = sb
			spar.material_override = _mat("#8a6d3f", 0.8, 0.1)
			spar.position.y = 0.065
			spar.rotation.z = 0.35
			root.add_child(spar)
			for ti in range(3):
				var tail := MeshInstance3D.new()
				var tb := BoxMesh.new()
				tb.size = Vector3(0.03, 0.01, 0.09)
				tail.mesh = tb
				tail.material_override = _mat("#e8d35a", 0.7, 0.2)
				tail.position = Vector3(0.02 * ti, 0.04, 0.24 + 0.1 * ti)
				root.add_child(tail)
		"item_candle":
			# squat yellow votive candle with a wick
			var body := MeshInstance3D.new()
			var bc := CylinderMesh.new()
			bc.top_radius = 0.028; bc.bottom_radius = 0.03; bc.height = 0.09
			body.mesh = bc
			body.material_override = _mat("#e3c96f", 0.7, 0.3)
			body.position.y = 0.045
			root.add_child(body)
			var wick := MeshInstance3D.new()
			var wc := CylinderMesh.new()
			wc.top_radius = 0.002; wc.bottom_radius = 0.002; wc.height = 0.02
			wick.mesh = wc
			wick.material_override = _mat("#2c2418", 0.9, 0.1)
			wick.position.y = 0.1
			root.add_child(wick)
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
