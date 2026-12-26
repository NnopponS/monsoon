extends SceneTree
## Phase 9 Comprehensive Overhaul Verification Test.
## Checks:
##  1. UI zero-overlap between subtitles (caption) & HUD across 1280x720, 960x540, 390x844 (desktop & touch)
##  2. Female Fon (npc_fon.glb, 19 bones, label "ฝน" + BILLBOARD_FIXED_Y) & female villager cloth
##  3. Scary ghost GLBs (<=4,500 tris, boat_hauler 19 bones, ghost_corpse_light shadow_enabled=false)
##  4. 4 new house GLBs + multi-elevation world (>=3.2m span, West Hilltop, East Basin, Watchtower, Red Mound Summit, north bridges, Ta Lang sheds/west hamlet, climb_points >= 26)
##  5. Hidden loot stashes (>=26) + cursed stashes + 5 beacons + 5 totems + flare_shell craft + Echo Trace stash ping + v2 save round-trip
##  6. PartyAI autonomous behaviors (Khim auto-heal & bell-peel, Aom spot/warn, Ek intercept/clang, state_label)

const RPGStateScript = preload("res://src/rpg_state.gd")

var passed := 0
var failed := 0

func _initialize() -> void:
	call_deferred("run")

func ck(ok: bool, msg: String) -> void:
	if ok:
		passed += 1
	else:
		failed += 1
		printerr("PHASE9 FAIL: ", msg)

func _ray_y(sp: PhysicsDirectSpaceState3D, x: float, z: float, y_top: float = 8.0) -> float:
	var q := PhysicsRayQueryParameters3D.create(Vector3(x, y_top, z), Vector3(x, -4.0, z), 1)
	var h: Dictionary = sp.intersect_ray(q)
	return (h["position"] as Vector3).y if not h.is_empty() else -99.0

func _glb_stats(path: String) -> Dictionary:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {"ok": false}
	var raw := f.get_buffer(f.get_length())
	f.close()
	var jlen := raw.decode_u32(12)
	var jstr := raw.slice(20, 20 + jlen).get_string_from_utf8()
	var parsed = JSON.parse_string(jstr)
	if typeof(parsed) != TYPE_DICTIONARY:
		return {"ok": false}
	var j: Dictionary = parsed
	var tris := 0
	for m in j.get("meshes", []):
		for pr in m.get("primitives", []):
			if pr.has("indices"):
				tris += int(j["accessors"][int(pr["indices"])]["count"]) / 3
	var skins: Array = j.get("skins", [])
	var bones := int(skins[0]["joints"].size()) if skins.size() > 0 else 0
	return {"ok": true, "tris": tris, "skins": skins.size(), "bones": bones}

func _check_caption_overlap(g, label: String, touch_mode: bool) -> void:
	var cap: Label = g.ui.caption
	cap.text = "ทดสอบข้อความซับไตเติลยาว ๆ เพื่อตรวจว่าไม่มีปุ่มหรือ HUD มาทับข้อความ"
	cap.visible = true
	g.ui.set_subtitle_layout(touch_mode)
	g.rpg_ui._relayout()
	g.rpg_ui._process(0.05)
	await process_frame
	await process_frame
	var crect := cap.get_global_rect()
	var cap_sb := cap.get_theme_stylebox("normal")
	ck(cap_sb is StyleBoxFlat, label + " caption has StyleBoxFlat pill")
	if g.rpg_ui.party_strip and g.rpg_ui.party_strip.visible:
		ck(not crect.intersects(g.rpg_ui.party_strip.get_global_rect()), label + " caption clear of party_strip (%s vs %s)" % [crect, g.rpg_ui.party_strip.get_global_rect()])
	if g.rpg_ui.hotbar and g.rpg_ui.hotbar.visible:
		ck(not crect.intersects(g.rpg_ui.hotbar.get_global_rect()), label + " caption clear of hotbar (%s vs %s)" % [crect, g.rpg_ui.hotbar.get_global_rect()])
	if g.rpg_ui.weapon_badge and g.rpg_ui.weapon_badge.visible and g.rpg_ui.weapon_badge.text != "":
		ck(not crect.intersects(g.rpg_ui.weapon_badge.get_global_rect()), label + " caption clear of weapon_badge")
	if g.ui.inv_box and g.ui.inv_box.visible and g.ui.inv_box.text != "":
		ck(not crect.intersects(g.ui.inv_box.get_global_rect()), label + " caption clear of inv_box")
	if g.ui.prompt and g.ui.prompt.visible and g.ui.prompt.text != "":
		ck(not crect.intersects(g.ui.prompt.get_global_rect()), label + " caption clear of prompt")

func run() -> void:
	preload("res://tests/profile_guard.gd").enforce(self)
	var g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await physics_frame
	await physics_frame
	await process_frame

	# Enter free-roam cleanly
	g.ui.clear_modal()
	g.ui.modal = false
	g.page = ""
	g.inv.stage = "investigate"
	g.p.locked = false
	await process_frame
	await process_frame

	# 1. UI zero-overlap checks across desktop & mobile aspect ratios
	for dims in [Vector2i(1280, 720), Vector2i(960, 540), Vector2i(390, 844)]:
		root.size = dims
		g.sync_scale()
		await _check_caption_overlap(g, "%s desktop" % str(dims), false)
		await _check_caption_overlap(g, "%s touch" % str(dims), true)
	root.size = Vector2i(1280, 720)
	g.sync_scale()
	await process_frame

	# 2. Female Fon & NPC billboards / female cloth
	var fon_stats := _glb_stats("res://assets/models/characters/npc_fon.glb")
	ck(bool(fon_stats.get("ok", false)) and int(fon_stats.get("bones", 0)) == 19, "npc_fon.glb exists with 19 bones (got %s)" % str(fon_stats))
	var fon_node := g.world.find_child("npc_fon", true, false) as Node3D
	ck(fon_node != null, "npc_fon spawned in world")
	if fon_node != null:
		var l3: Label3D = null
		for c in fon_node.get_children():
			if c is Label3D:
				l3 = c as Label3D
				break
		ck(l3 != null and l3.text == "ฝน", "npc_fon Label3D text is 'ฝน'")
		ck(l3 != null and l3.billboard == BaseMaterial3D.BILLBOARD_FIXED_Y, "npc_fon Label3D uses BILLBOARD_FIXED_Y")
	for fc in ["f_ochre.png", "f_olive.png", "f_plum.png"]:
		ck(ResourceLoader.exists("res://assets/models/characters/cloth/" + fc), "female cloth exists: " + fc)

	# 3. Scary ghost GLBs & corpse light
	for gfile in ["belle.glb", "g01_phrai_nam.glb", "g02_preta.glb", "g03_drowned_stepsire.glb", "g03_phi_khomot.glb", "g04_shadow_many_hands.glb", "g05_krahang.glb", "g07_mae_ya_nang.glb", "g10_unnamed_watcher.glb"]:
		var gs := _glb_stats("res://assets/models/enemies/ghosts/" + gfile)
		ck(bool(gs.get("ok", false)) and int(gs.get("tris", 99999)) <= 4500, "%s tris <= 4500 (got %s)" % [gfile, str(gs.get("tris", -1))])
	var bh_stats := _glb_stats("res://assets/ch1_boatman/boat_hauler.glb")
	ck(bool(bh_stats.get("ok", false)) and int(bh_stats.get("skins", 0)) == 1 and int(bh_stats.get("bones", 0)) == 19, "boat_hauler.glb keeps 1 skin & 19 bones")
	if g.actors.has("ghost") and is_instance_valid(g.actors["ghost"]):
		var gl := g.actors["ghost"].find_child("ghost_corpse_light", true, false) as OmniLight3D
		ck(gl != null and not gl.shadow_enabled, "ghost_corpse_light present with shadow_enabled=false")

	# 4. Four new house GLBs + multi-elevation world probes + bridges + climb_points
	for hf in ["house_shophouse.glb", "house_concrete_mix.glb", "house_boathouse.glb", "house_ruin.glb"]:
		var hs := _glb_stats("res://assets/models/props/" + hf)
		ck(bool(hs.get("ok", false)) and int(hs.get("tris", 99999)) <= 2400, "%s exists & <= 2400 tris (got %s)" % [hf, str(hs)])
	var sp: PhysicsDirectSpaceState3D = g.world.get_world_3d().direct_space_state
	var y_west_hill := _ray_y(sp, -34.0, 8.0)
	var y_basin := _ray_y(sp, 25.0, 30.0)
	var y_watchtower := _ray_y(sp, 44.0, -4.0)
	var y_summit := _ray_y(sp, 26.5, 92.0)
	var y_bridge_w := _ray_y(sp, -5.5, -19.0)
	var y_bridge_e := _ray_y(sp, 6.5, -19.0)
	ck(y_west_hill >= 2.5, "West Hilltop y=%.2f >= 2.5" % y_west_hill)
	ck(y_basin <= -0.7, "East Sunken Basin y=%.2f <= -0.7" % y_basin)
	ck(y_watchtower >= 3.3, "Watchtower Hill y=%.2f >= 3.3" % y_watchtower)
	ck(y_summit >= 2.6, "Ta Lang Red Mound Summit y=%.2f >= 2.6" % y_summit)
	ck(y_bridge_w >= 0.35 and y_bridge_e >= 0.35, "North Canal Footbridges walkable (w=%.2f e=%.2f)" % [y_bridge_w, y_bridge_e])
	ck((y_watchtower - y_basin) >= 3.2, "Terrain elevation span >= 3.2m (got %.2f)" % (y_watchtower - y_basin))
	var cps: Array = g.world.get_meta("climb_points", [])
	ck(cps.size() >= 26, "climb_points >= 26 across village, expansion & Ta Lang sheds (got %d)" % cps.size())
	ck(ResourceLoader.exists("res://assets/ui/world_map.png"), "world_map.png exists")
	ck(g.rpg_ui.WORLD_X_MIN == -48.0 and g.rpg_ui.WORLD_X_MAX == 54.0 and g.rpg_ui.WORLD_Z_MAX == 126.0, "world map bounds expanded")

	# 5. Hidden stashes, beacons, totems, flare_shell craft, Echo Trace ping, save v2
	var stash_ids: Array[String] = []
	var beacon_ids: Array[String] = []
	var totem_ids: Array[String] = []
	for mk in g.marks:
		var ks := str(mk)
		if ks.begins_with("stash_"): stash_ids.append(ks)
		elif ks.begins_with("lamp_gen_"): beacon_ids.append(ks)
		elif ks.begins_with("totem_"): totem_ids.append(ks)
	ck(stash_ids.size() >= 26, "stash_* count >= 26 (got %d)" % stash_ids.size())
	ck(beacon_ids.size() == 5, "lamp_gen_* count == 5 (got %d)" % beacon_ids.size())
	ck(totem_ids.size() == 5, "totem_* count == 5 (got %d)" % totem_ids.size())

	if stash_ids.size() > 0:
		var s0 := stash_ids[0]
		ck(g.open_world.try_interact(s0), "opening stash %s succeeds" % s0)
		ck(g.rpg.looted_stashes.has(s0), "stash recorded in looted_stashes")
		g.p.global_position = (g.marks[s0] as Node3D).global_position
		g.rpg.batteries = maxi(g.rpg.batteries, 2)
		g.rpg.tool_cd["tape"] = 0.0
		g.rpg.select_tool("tape", g)
		var r_echo: Dictionary = g.rpg.use_active_tool(g)
		ck(bool(r_echo.get("ok", false)) and r_echo.has("stashes"), "Echo Trace reports stash count")

	if beacon_ids.size() > 0:
		var b0 := beacon_ids[0]
		ck(g.open_world.try_interact(b0), "igniting beacon %s succeeds" % b0)
		ck(g.rpg.lit_beacons.has(b0), "beacon recorded in lit_beacons")
		var bl := (g.marks[b0] as Node3D).find_child("BeaconGlow", true, false) as OmniLight3D
		ck(bl != null and bl.light_energy > 1.0 and not bl.shadow_enabled, "beacon light turns on without shadow")

	if totem_ids.size() > 0:
		var t0 := totem_ids[0]
		g.horror.dread = 0.8
		ck(g.open_world.try_interact(t0), "purging totem %s succeeds" % t0)
		ck(g.rpg.purged_totems.has(t0), "totem recorded in purged_totems")
		ck(g.horror.dread < 0.7, "purging totem drops dread")

	g.rpg.lamp_oil_unit = maxi(g.rpg.lamp_oil_unit, 1)
	g.rpg.copper_wire = maxi(g.rpg.copper_wire, 1)
	ck(g.rpg.craft("flare_shell", g), "craft flare_shell succeeds")
	ck(g.ui.inv_items.has("item_flare_c") or g.ui.inv_items.has("item_flare_a") or g.ui.inv_items.has("item_flare_b"), "crafted flare shell added to inventory")

	# Save v2 serialize/deserialize round-trip
	g.rpg.relic_count = 3
	var blob: Dictionary = g.rpg.serialize()
	var rpg2 := RPGStateScript.new()
	rpg2.deserialize(blob)
	ck(rpg2.relic_count == 3 and rpg2.looted_stashes.size() == g.rpg.looted_stashes.size() and rpg2.lit_beacons.size() == g.rpg.lit_beacons.size() and rpg2.purged_totems.size() == g.rpg.purged_totems.size(), "RPGState v2 round-trip preserves stashes/beacons/totems/relics")

	# 6. PartyAI autonomous behaviors & state labels
	ck(g.party_ai != null, "game.party_ai instantiated")
	if g.party_ai != null:
		g.order_mode = "follow"
		g.canon = null
		g.ui.modal = false
		g.downed = false
		g.p.global_position = Vector3(0.0, 0.0, 4.0)
		g.p.yaw = 0.0
		g.hp = 40.0
		g.party_ai._khim_heal_cd = 0.0
		g.party_ai.tick(g, 0.05)
		ck(g.hp > 40.0, "PartyAI Khim auto-heals Ton below 60%% HP (hp=%.1f)" % g.hp)
		ck(g.party_ai.state_label("khim", true) == "รักษา" and g.party_ai.state_label("khim", false) == "HEAL", "Khim healing badge TH/EN")

		if g.actors.has("ghost") and is_instance_valid(g.actors["ghost"]):
			var gh: Node3D = g.actors["ghost"]
			gh.visible = true
			gh.global_position = Vector3(0.0, 0.0, 7.5) # behind Ton facing -Z
			g.rush_state = 2
			g.rush_clock = 1.0
			g.party_ai._khim_bell_cd = 0.0
			g.party_ai._aom_warn_cd = 0.0
			g.party_ai._ek_clang_cd = 0.0
			g.party_ai.tick(g, 0.05)
			ck(g.rush_state == 0, "PartyAI Khim bell-peel / Ek clang cancels rush_state")
			ck(g.party_ai.state_label("aom", false) in ["WARN", "WARD"], "Aom reacts to rear ghost (got %s)" % g.party_ai.state_label("aom", false))
			ck(g.party_ai.state_label("ek", false) == "GUARD", "Ek intercepts close ghost")

	print("PHASE9 OVERHAUL TEST: %d/%d passed (%d failed)" % [passed, passed + failed, failed])
	quit(0 if failed == 0 else 1)
