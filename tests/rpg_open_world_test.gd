extends SceneTree
## Phase 1 Open World RPG regression test:
## verifies RPGState, OpenWorld props/discovery/resupply, crafting/healing,
## Command Wheel, Field Dossier layout (1280x720 + 390x844, TH/EN), and save v2 round-trip.

const RPGStateScript = preload("res://src/rpg_state.gd")

var asserts := 0
var errors: Array[String] = []


func _initialize() -> void:
	call_deferred("run")


func ck(v: bool, label: String) -> void:
	asserts += 1
	if not v:
		errors.append(label)
		push_error("FAIL: " + label)


func run() -> void:
	preload("res://tests/profile_guard.gd").enforce(self)
	for p in ["user://monsoon_save.json", "user://monsoon_save_slot2.json", "user://monsoon_save_slot3.json"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)

	var packed = load("res://main.tscn")
	ck(packed != null, "main.tscn loads")
	if packed == null:
		quit(2)
		return
	var game = packed.instantiate()
	root.add_child(game)
	await process_frame
	await process_frame

	# Enter free-roam state cleanly
	game.ui.clear_modal()
	game.ui.modal = false
	game.page = ""
	game.inv.stage = "investigate"
	game.p.locked = false
	await process_frame

	# 1. Core RPG wiring & canonical counts
	var rpg = game.rpg
	var ow = game.open_world
	var rui = game.rpg_ui
	ck(rpg != null and ow != null and rui != null, "rpg, open_world, rpg_ui instantiated")
	ck(RPGStateScript.PARTY_ORDER.size() == 4, "4 party members present")
	var skill_total := 0
	for m in RPGStateScript.PARTY_ORDER:
		var arr: Array = rpg.all_skills_for(m)
		ck(arr.size() == 9, "member %s has 9 skills" % m)
		skill_total += arr.size()
	ck(skill_total == 36, "36 total skills across party")
	ck(RPGStateScript.DISTRICTS.size() == 7, "7 open-world districts defined")
	ck(RPGStateScript.BESTIARY.size() == 10, "10 canon ghosts in bestiary")
	var lore_count := 0
	var supply_count := 0
	for k in game.marks.keys():
		var ks := str(k)
		if ks.begins_with("lore_"):
			lore_count += 1
		elif ks.begins_with("supply_"):
			supply_count += 1
	ck(lore_count == 14, "14 lore_* markers spawned (got %d)" % lore_count)
	ck(supply_count == 3, "3 supply_* markers spawned (got %d)" % supply_count)

	# 2. XP, leveling, prerequisites, and stat effects
	ck(not rpg.can_unlock_skill("khim_tri_2"), "tier-2 skill blocked before prerequisite")
	var lv0: int = rpg.level
	var sp0: int = rpg.skill_points
	rpg.add_xp(120, game, "test_xp")
	ck(rpg.level == lv0 + 1, "add_xp(120) advances level 1 -> 2")
	ck(rpg.skill_points == sp0 + 1, "level up grants +1 skill point")
	ck(rpg.unlock_skill("khim_tri_1", game), "unlock khim_tri_1 succeeds")
	ck(is_equal_approx(game.hp_max, 115.0), "khim_tri_1 raises hp_max to 115")
	ck(rpg.unlock_skill("ek_eng_1", game), "unlock ek_eng_1 succeeds")
	ck(is_equal_approx(game.stamina_max, 120.0), "ek_eng_1 raises stamina_max to 120")
	rpg.add_xp(250, game, "test_xp_2")
	var base_pw: float = game.melee_power()
	ck(rpg.unlock_skill("ek_trap_1", game), "unlock ek_trap_1 succeeds")
	ck(game.melee_power() > base_pw, "ek_trap_1 boosts melee_power()")

	# 3. Four signature tools + cooldowns + supply station resupply
	var bat0: int = rpg.batteries
	rpg.select_tool("tape", game)
	var r_tape: Dictionary = rpg.use_active_tool(game)
	ck(bool(r_tape.get("ok", false)), "tape tool activates")
	ck(rpg.batteries == bat0 - 1, "tape consumes 1 battery")
	ck(float(rpg.tool_cd["tape"]) > 0.0, "tape sets cooldown")

	rpg.select_tool("bell", game)
	var r_bell: Dictionary = rpg.use_active_tool(game)
	ck(bool(r_bell.get("ok", false)), "bell tool activates")
	ck(float(rpg.tool_cd["bell"]) > 0.0, "bell sets cooldown")

	rpg.select_tool("lantern", game)
	var r_lant: Dictionary = rpg.use_active_tool(game)
	ck(bool(r_lant.get("ok", false)) and rpg.lantern_high_beam, "lantern toggles high beam")
	ck(float(rpg.tool_cd["lantern"]) > 0.0, "lantern sets cooldown")

	var thr0: int = rpg.sacred_thread
	rpg.select_tool("thread", game)
	var r_thr: Dictionary = rpg.use_active_tool(game)
	ck(bool(r_thr.get("ok", false)), "sacred thread tool activates")
	ck(rpg.sacred_thread == thr0 - 1, "sacred thread consumes 1 thread")
	ck(float(rpg.tool_cd["thread"]) > 0.0, "sacred thread sets cooldown")

	rpg.resupply_cd = 0.0
	var bat_pre_supply: int = rpg.batteries
	ck(ow.try_interact("supply_market"), "supply_market resupply succeeds")
	ck(rpg.batteries > bat_pre_supply, "supply_market restores batteries")

	# 4. Crafting & healing (including crafted poultice)
	rpg.sacred_thread = maxi(rpg.sacred_thread, 2)
	rpg.copper_wire = maxi(rpg.copper_wire, 2)
	ck(rpg.craft("ward_bundle", game), "craft ward_bundle succeeds")
	ck(game.ui.inv_items.has("item_ward"), "ward_bundle adds item_ward")

	rpg.lamp_oil = 40.0
	rpg.lamp_oil_unit = maxi(rpg.lamp_oil_unit, 1)
	ck(rpg.craft("lantern_refill", game), "craft lantern_refill succeeds")
	ck(is_equal_approx(rpg.lamp_oil, 90.0), "lantern_refill restores +50% lamp oil")

	rpg.herbs_stock = maxi(rpg.herbs_stock, 2)
	game.hp = 40.0
	var c0: int = rpg.crafted_count
	ck(rpg.craft("herbal_poultice", game), "craft herbal_poultice succeeds")
	ck(rpg.crafted_count == c0 + 1, "crafted_count incremented")
	ck(game.hp > 40.0, "crafting poultice heals player")
	var has_poultice := false
	for k in game.ui.inv_items.keys():
		if str(k).begins_with("item_poultice_"):
			has_poultice = true
			break
	ck(has_poultice, "crafted poultice added to inventory")
	game.hp = 50.0
	game.try_heal()
	ck(game.hp > 50.0, "try_heal() consumes crafted poultice and heals")

	# 5. Lore pickup & bestiary discovery
	var xp_tot_before: int = rpg.level * 1000 + rpg.insight_xp
	ck(ow.try_interact("lore_waterline"), "lore_waterline readable")
	ck(rpg.lore_found.has("lore_waterline"), "lore_waterline recorded in lore_found")
	ck(rpg.discovered_bestiary.has("g01"), "lore_waterline discovers bestiary g01")
	ck(rpg.level * 1000 + rpg.insight_xp > xp_tot_before, "lore read grants XP")

	# 6. District discovery & fast travel gating
	ck(not bool(rpg.can_fast_travel("talang", game)["ok"]), "undiscovered talang blocked for fast travel")
	rpg.check_discovery(Vector3(6.8, 0.2, 43.2), game)
	ck(rpg.discovered_districts.has("temple"), "entering temple rect discovers temple district")
	if game.actors.has("ghost") and is_instance_valid(game.actors.ghost):
		game.actors.ghost.global_position = Vector3(50, 0, 50)
	game.set_meta("zdone_z_temple", true)
	ck(rpg.fast_travel("temple", game), "fast travel to discovered temple succeeds")
	ck(game.p.global_position.distance_to(Vector3(6.8, 0.2, 43.2)) < 0.5, "player relocated to temple travel point")

	# 7. Command Wheel open + key selection
	rui.toggle_command_wheel()
	ck(rui.wheel_open, "command wheel opens")
	ck(rui.handle_wheel_key(KEY_4), "KEY_4 handled by command wheel")
	ck(not rui.wheel_open, "command wheel closes on commit")
	ck(rpg.active_order == "investigate", "KEY_4 sets active_order to investigate")
	ck(rpg.member_order.get("khim", "") == "investigate", "member_order[khim] updated to investigate")
	if game.actors.has("party_khim") and is_instance_valid(game.actors.party_khim):
		ck(str(game.actors.party_khim.get_meta("order", "")) == "investigate", "party_khim actor meta updated")

	# 8. Field Dossier layout checks across 5 tabs + bestiary sub-tab at 1280x720 & 390x844, TH/EN
	for dims in [Vector2i(1280, 720), Vector2i(390, 844)]:
		root.size = dims
		game.sync_scale()
		await process_frame
		await process_frame
		var film: Rect2 = rui.root.get_global_rect()
		for lang in [true, false]:
			game.ui.th = lang
			for tab in ["map", "quests", "inventory", "party", "evidence"]:
				rui.open_dossier(tab)
				for i in 3:
					await process_frame
				var ctx := "%s TH=%s tab=%s" % [str(dims), str(lang), tab]
				var prect: Rect2 = rui.dossier_panel.get_global_rect()
				ck(rui.dossier_open, ctx + " dossier open")
				ck(film.grow(2).encloses(prect), ctx + " dossier_panel inside viewport (panel=%s film=%s)" % [str(prect), str(film)])
				for ch in rui.dossier_tabs_bar.get_children():
					var br: Rect2 = (ch as Control).get_global_rect()
					ck(br.position.x >= prect.position.x - 2.0 and br.end.x <= prect.end.x + 2.0, ctx + " tab button fits horizontally (%s)" % (ch as Button).text)
				if tab == "evidence":
					rui.dossier_sub = "bestiary"
					rui._rebuild_dossier()
					await process_frame
					await process_frame
					ck(rui.dossier_body.get_child_count() >= 10, ctx + " bestiary renders 10 ghost cards")
					rui.dossier_sub = "evidence"
	rui.close_dossier()
	await process_frame
	ck(not rui.dossier_open, "close_dossier closes panel")
	ck(not game.p.locked, "close_dossier unlocks player (modal=%s canon=%s)" % [str(game.ui.modal), str(game.canon)])

	# 9. Save/restore round-trip preserving version 2
	var exp_lv: int = rpg.level
	var exp_order: String = rpg.active_order
	game.save_slot = 1
	game.save_game()
	ck(FileAccess.file_exists("user://monsoon_save.json"), "save file written")
	var raw: Variant = JSON.parse_string(FileAccess.open("user://monsoon_save.json", FileAccess.READ).get_as_text())
	ck(typeof(raw) == TYPE_DICTIONARY and int(raw.get("version", 0)) == 2, "save retains version 2")
	ck(typeof(raw) == TYPE_DICTIONARY and raw.has("rpg"), "save includes rpg payload")

	# Reset RPG state and restore
	rpg.deserialize({
		"level": 1, "insight_xp": 0, "skill_points": 0,
		"unlocked_skills": [], "lore_found": [],
		"discovered_districts": ["market"], "discovered_bestiary": ["g07"],
		"active_order": "follow",
	})
	rpg.apply_stat_bonuses(game)
	ck(rpg.level == 1 and not rpg.has_skill_id("khim_tri_1"), "live rpg state cleared before restore")
	ck(await game.restore_save(), "restore_save succeeds")
	ck(rpg.level == exp_lv, "restored rpg level matches")
	ck(rpg.has_skill_id("khim_tri_1"), "restored unlocked skill khim_tri_1")
	ck(is_equal_approx(game.hp_max, 115.0), "restored hp_max reflects skill bonus")
	ck(rpg.lore_found.has("lore_waterline"), "restored lore_found")
	ck(rpg.discovered_districts.has("temple"), "restored discovered_districts")
	ck(rpg.discovered_bestiary.has("g01"), "restored discovered_bestiary")
	ck(rpg.active_order == exp_order, "restored active_order")
	ck(rpg.member_order.get("khim", "") == exp_order, "restored member_order synced")

	print("RPG OPEN WORLD TEST: %d/%d passed (%d failed)." % [asserts - errors.size(), asserts, errors.size()])
	quit(1 if errors.size() > 0 else 0)
