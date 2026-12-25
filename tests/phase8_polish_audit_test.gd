extends SceneTree
## Phase 8 AAA Polish & Best-Practices Regression Test.
## Verifies house -Z facing/grounding, SpiritShrine & market tarp placement,
## weapon_badge pill styling, NPC/party -Z facing & Idle_Breathe, 18 route heights,
## 8 new foley SFX, loop flags, pooled audio cap, and banter clock sizing.

var passed := 0
var failed := 0

func _initialize() -> void:
	call_deferred("run")

func ck(ok: bool, msg: String) -> void:
	if ok:
		passed += 1
	else:
		failed += 1
		printerr("PHASE8 FAIL: ", msg)

func _ray_y(sp: PhysicsDirectSpaceState3D, x: float, z: float, y_top: float = 2.0) -> float:
	var q := PhysicsRayQueryParameters3D.create(Vector3(x, y_top, z), Vector3(x, -4.0, z), 1)
	var h: Dictionary = sp.intersect_ray(q)
	return (h["position"] as Vector3).y if not h.is_empty() else -99.0

func run() -> void:
	preload("res://tests/profile_guard.gd").enforce(self)
	var g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await physics_frame
	await physics_frame
	await process_frame

	var sp: PhysicsDirectSpaceState3D = g.world.get_world_3d().direct_space_state

	# 1. Village road houses face inward along real -Z fronts
	var west_ok := 0
	var east_ok := 0
	var outer_found := false
	for ch in g.world.get_children():
		if not (ch is Node3D): continue
		var n3 := ch as Node3D
		var sc_path: String = n3.scene_file_path
		if "stilt_house" in sc_path or "house_v" in sc_path:
			var gp: Vector3 = n3.global_position
			var front := Vector3(-sin(n3.rotation.y), 0.0, -cos(n3.rotation.y))
			if gp.z > 14.0 and gp.z < 37.0:
				if gp.x < -3.0:
					ck(front.x > 0.7, "west village house faces +X (got %s at %s)" % [front, gp])
					west_ok += 1
				elif gp.x > 3.0:
					ck(front.x < -0.7, "east village house faces -X (got %s at %s)" % [front, gp])
					east_ok += 1
			if absf(gp.x) < 1.0 and absf(gp.z - (-27.0)) < 1.0:
				outer_found = true
				var fy_outer := _ray_y(sp, gp.x, gp.z, 0.5)
				ck(fy_outer > -1.0, "outer house (0,-27) grounded over solid bank (fy=%.2f)" % fy_outer)
	ck(west_ok >= 3 and east_ok >= 3, "village road houses checked (west=%d east=%d)" % [west_ok, east_ok])
	ck(outer_found, "outer house (0,-27) present")

	# 2. SpiritShrine grounded at y=-0.13 matching floor_y
	var shrine := g.world.find_child("spirit_house", true, false) as Node3D
	ck(shrine != null, "spirit_house found")
	if shrine != null:
		var sfy := _ray_y(sp, shrine.global_position.x, shrine.global_position.z, 1.0)
		ck(absf(shrine.global_position.y - (-0.13)) <= 0.05, "spirit_house y=%.2f near -0.13" % shrine.global_position.y)
		ck(absf(shrine.global_position.y - sfy) <= 0.12, "spirit_house flush with floor_y=%.2f" % sfy)

	# 3. Market tarps clear of market stalls
	var tarp_count := 0
	for ch in g.world.get_children():
		if ch is Node3D and "pbd_market_tarp" in (ch as Node3D).scene_file_path:
			var tn := ch as Node3D
			var tfy := _ray_y(sp, tn.global_position.x, tn.global_position.z, 2.0)
			ck(absf(tn.global_position.y - tfy) <= 0.10 and tfy <= 0.05, "market tarp clear at %s (fy=%.2f)" % [tn.global_position, tfy])
			tarp_count += 1
	ck(tarp_count == 2, "both market tarps present (%d)" % tarp_count)

	# 4. weapon_badge styled with StyleBoxFlat pill & AUTOWRAP_OFF
	var wb: Label = g.rpg_ui.weapon_badge
	ck(wb != null, "weapon_badge is Label")
	if wb != null:
		var sb := wb.get_theme_stylebox("normal")
		ck(sb is StyleBoxFlat, "weapon_badge has StyleBoxFlat normal background")
		ck(wb.autowrap_mode == TextServer.AUTOWRAP_OFF, "weapon_badge has AUTOWRAP_OFF")

	# 5. NPCs: typo fix, Idle_Breathe on static NPCs, ground alignment, TaLang culling sync
	var outsk = g.world.find_child("Outskirts", true, false)
	ck(outsk != null, "Outskirts node found")
	if outsk != null:
		var fon := g.world.find_child("npc_fon", true, false) as Node3D
		ck(fon != null, "npc_fon found")
		if fon != null:
			var lbl := fon.find_child("*", true, false)
			var fon_txt := ""
			for c in fon.get_children():
				if c is Label3D:
					fon_txt = (c as Label3D).text
					break
			ck(fon_txt == "ฝน", "npc_fon label fixed to ฝน (got '%s')" % fon_txt)

		for snm in ["npc_khwan", "npc_oat"]:
			var sn := g.world.find_child(snm, true, false) as Node3D
			ck(sn != null, "%s found" % snm)
			if sn != null:
				var sf := _ray_y(sp, sn.global_position.x, sn.global_position.z, 1.5)
				ck(absf(sn.global_position.y - sf) <= 0.15, "%s grounded (y=%.2f fy=%.2f)" % [snm, sn.global_position.y, sf])
				var sap := sn.get_meta("ap") as AnimationPlayer
				ck(sap != null and sap.current_animation == "Idle_Breathe", "%s starts in Idle_Breathe (got '%s')" % [snm, sap.current_animation if sap else "null"])

		var pn: Node3D = outsk.pray_npc
		ck(pn != null, "pray_npc found")
		if pn != null:
			var pfy := _ray_y(sp, pn.global_position.x, pn.global_position.z, 1.5)
			ck(absf(pn.global_position.y - pfy) <= 0.15, "pray_npc grounded (y=%.2f fy=%.2f)" % [pn.global_position.y, pfy])
			var pap := pn.get_meta("ap") as AnimationPlayer
			ck(pap != null and pap.current_animation == "Idle_Breathe", "pray_npc starts in Idle_Breathe")

		# Verify all 18 route waypoints match floor_y <= 0.15m
		ck(outsk.villagers.size() == 18, "18 villagers present (%d)" % outsk.villagers.size())
		var bad_wp := 0
		for v in outsk.villagers:
			var rt: Array = v.get_meta("route")
			for pt in rt:
				var wfy := _ray_y(sp, pt.x, pt.z, 3.0)
				if absf(wfy - pt.y) > 0.15:
					bad_wp += 1
					printerr("  BAD WP %s %s fy=%.2f" % [v.name, pt, wfy])
		ck(bad_wp == 0, "all villager route waypoints match ground (bad=%d)" % bad_wp)

		# Verify -Z facing along velocity direction after ticking
		var walker: Node3D = outsk.villagers[0]
		walker.remove_meta("pause_left")
		var rt0: Array = walker.get_meta("route")
		var leg0: int = walker.get_meta("leg")
		var wp_a: Vector3 = rt0[leg0]
		var wp_b: Vector3 = rt0[(leg0 + 1) % rt0.size()]
		var wdir: Vector3 = (wp_b - wp_a); wdir.y = 0.0; wdir = wdir.normalized()
		walker.set_meta("t", 0.35)
		for _i in 30:
			outsk.tick(0.05, Vector3(999, 0, 999))
		var wfront := Vector3(-sin(walker.rotation.y), 0.0, -cos(walker.rotation.y))
		ck(wfront.dot(wdir) > 0.7, "villager faces -Z along velocity (dot=%.2f)" % wfront.dot(wdir))

		# Verify TaLang villager visibility mirrors TaLang.visible
		var tl_node := g.world.find_child("TaLang", true, false) as Node3D
		if tl_node != null:
			tl_node.visible = false
			outsk.tick(0.05, Vector3(999, 0, 999))
			ck(not outsk.villagers[16].visible and not outsk.villagers[17].visible, "TaLang villagers hide when TaLang culled")
			tl_node.visible = true
			outsk.tick(0.05, Vector3(999, 0, 999))
			ck(outsk.villagers[16].visible and outsk.villagers[17].visible, "TaLang villagers show when TaLang visible")

	# 6. Party follower -Z facing toward target
	if g.actors.has("party_khim") and is_instance_valid(g.actors["party_khim"]):
		var khim: Node3D = g.actors["party_khim"]
		g.canon = null
		g.ui.modal = false
		g.inv.stage = "investigate"
		g.order_mode = "follow"
		g.p.global_position = Vector3(0.0, 0.0, 2.0)
		g.p.yaw = 0.0
		g.p.rotation.y = 0.0
		khim.global_position = Vector3(0.0, 0.0, 6.5)
		g.set_meta("party_trail", [Vector3(0.0, 0.0, 2.0)])
		for _i in 20:
			g.update_party_followers(0.05)
		var kfront := Vector3(-sin(khim.rotation.y), 0.0, -cos(khim.rotation.y))
		ck(kfront.z < -0.5, "party follower faces -Z toward player (front=%s)" % kfront)

	# 7. New 8 foley SFX exist & load
	for nm in ["step_water.ogg", "evade_whoosh.ogg", "torch_dazzle.ogg", "pipe_clang.ogg", "pickup_item.ogg", "weapon_draw.ogg", "ui_click.ogg", "ward_chime.ogg"]:
		var apath: String = "res://assets/audio/" + str(nm)
		ck(ResourceLoader.exists(apath), "new SFX exists: " + nm)

	# 8. Ambience loops enabled & pool capped at 10
	ck(g.ambience != null, "ambience exists")
	if g.ambience != null:
		ck(g.ambience.rain != null and g.ambience.rain.stream != null and bool(g.ambience.rain.stream.get("loop")), "rain.stream.loop == true")
		ck(g.ambience.wind != null and g.ambience.wind.stream != null and bool(g.ambience.wind.stream.get("loop")), "wind.stream.loop == true")
		for _i in 20:
			g.ambience.play_sfx("res://assets/audio/ui_click.ogg", -20.0, 0.02, 0.0)
		ck(g.ambience._sfx_pool.size() <= 10, "ambience SFX pool capped <= 10 (got %d)" % g.ambience._sfx_pool.size())

	# 9. Banter line clock >= stream length
	g.canon = null
	g.play_banter(0)
	if not g.banter_lines.is_empty():
		var lid0: String = str(g.banter_lines[0].get("id", ""))
		g.tick_banter(0.01)
		var vp0 := "res://vo/%s/%s.ogg" % ["th" if g.ui.th else "en", lid0]
		if ResourceLoader.exists(vp0):
			var st0: AudioStream = load(vp0)
			if st0 != null:
				ck(g.banter_line_clock >= st0.get_length(), "banter_line_clock (%.2f) >= stream length (%.2f)" % [g.banter_line_clock, st0.get_length()])

	print("PHASE8 POLISH AUDIT: %d/%d passed (%d failed)" % [passed, passed + failed, failed])
	quit(0 if failed == 0 else 1)
