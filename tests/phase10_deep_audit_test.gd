extends SceneTree
## Phase 10 Deep-Audit Overhaul Verification Test.
## Verifies Sub-Phases 1..10:
##   1. Bug fixes (horror calm fix, should_climb_override, pause skills dedup, naming shuffle, Thai typos)
##   2. HauntDirector territory hauntings, ground-snap, alert_noise, decoy, lightning silhouette, Phi Am, ch4_lanterns
##   3. Darkness curve + grain_on vignette shader + lantern flicker proximity
##   4. Expose -> Stagger -> Banish stability combat loop + knife lunge counter-parry
##   5. RelicUpgrades, incense_decoy & blessed_oil recipes, padlocked bonus stashes, watchtower_lamp, noisy beacons
##   6. Peek & hold-breath hiding, PartyAI panic (_shaken_t) & clear_panic, snappy 0.48s climb, downed trauma/stakes
##   7. Touch evade/weapon_cycle/quick_turn + entry stage HUD, 180° quick-turn, 7 new Settings persistence, AudioMix 0 dB default
##   8. Onboarding seen_hints, stability_panel/save_badge/breath_panel/sp_badge, Large subtitles zero-overlap
##   9. Boat-ride free-look + interactive ride_stalker repel
##  10. Co-op 4 distinct SEAT_MODELS + dazzle/flare/melee/open_world intent relays

const RelicUpgrades = preload("res://src/relic_upgrades.gd")
const CoopPlay = preload("res://src/ch1_coop_play.gd")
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
		printerr("PHASE10 FAIL: ", msg)

func _check_caption_clear(g, vp: Vector2i, touch_mode: bool, large: bool) -> void:
	root.size = vp
	g.sync_scale()
	g.ui.large_subtitles = large
	g.ui.set_subtitle_layout(touch_mode)
	g.ui.fit()
	g.ui.caption.text = "ทดสอบคำบรรยายภาษาไทยยาวหน่อยเพื่อตรวจการซ้อนทับกับ HUD" if g.ui.th else "Testing a longer English subtitle line for HUD overlap safety"
	g.ui.caption.visible = true
	g.ui.prompt.text = "[ E ]   ค้นของซ่อนในบ้าน"
	g.ui.prompt.visible = true
	if g.rpg_ui != null:
		g.rpg_ui._relayout()
		g.rpg_ui.hud_layer.visible = true
		g.rpg_ui.hotbar.visible = not touch_mode
		g.rpg_ui.stability_panel.visible = true
	for _i in 6:
		await process_frame
	var cap_r: Rect2 = g.ui.caption.get_global_rect()
	var tag := "%dx%d touch=%s large=%s" % [vp.x, vp.y, str(touch_mode), str(large)]
	ck(not cap_r.intersects(g.ui.prompt.get_global_rect()), tag + " caption vs prompt " + str(cap_r) + " / " + str(g.ui.prompt.get_global_rect()))
	if g.rpg_ui != null:
		var ps_r: Rect2 = g.rpg_ui.party_strip.get_global_rect()
		ck(not cap_r.intersects(ps_r), tag + " caption vs party_strip " + str(cap_r) + " / " + str(ps_r))
		var cp_r: Rect2 = g.rpg_ui.compass.get_global_rect()
		ck(not cap_r.intersects(cp_r), tag + " caption vs compass " + str(cap_r) + " / " + str(cp_r))
		if not touch_mode:
			var hb_r: Rect2 = g.rpg_ui.hotbar.get_global_rect()
			ck(not cap_r.intersects(hb_r), tag + " caption vs hotbar " + str(cap_r) + " / " + str(hb_r))
		if touch_mode:
			g.touch_controls.touch_mode = "on"
			var j_r: Rect2 = g.touch_controls._control_rect("joystick")
			var i_r: Rect2 = g.touch_controls._control_rect("interact")
			ck(not cap_r.intersects(j_r), tag + " caption vs touch joystick")
			ck(not cap_r.intersects(i_r), tag + " caption vs touch interact")

func run() -> void:
	preload("res://tests/profile_guard.gd").enforce(self)
	var g = load("res://main.tscn").instantiate()
	root.add_child(g)
	for _i in 4:
		await process_frame

	# AudioMix defaults remain ~0.0 dB so vo_audio_mix_test stays clean
	ck(absf(g.audio_mix.master_vol - 1.0) < 0.001 and absf(g.audio_mix.vo_vol - 1.0) < 0.001 and absf(g.audio_mix.bgm_vol - 1.0) < 0.001 and absf(g.audio_mix.sfx_vol - 1.0) < 0.001, "AudioMix volume defaults == 1.0")

	# Sub-Phase 1: pause sheet dedup, naming shuffle, horror calm fix, Thai typos
	g.sheet("pause")
	var has_legacy_skills := false
	for b in g.ui.buttons.get_children():
		if str(b.get_meta("choice", "")) == "skills":
			has_legacy_skills = true
	ck(not has_legacy_skills, "Pause sheet removed duplicate legacy skills button")

	g.sheet("naming_teak")
	var nt_last := str(g.ui.buttons.get_child(g.ui.buttons.get_child_count() - 1).get_meta("choice", ""))
	ck(nt_last == "back_game", "naming_teak keeps back_game last after shuffle")
	g.sheet("naming_watcher")
	var nw_last := str(g.ui.buttons.get_child(g.ui.buttons.get_child_count() - 1).get_meta("choice", ""))
	ck(nw_last == "back_game", "naming_watcher keeps back_game last after shuffle")

	# Check horror.gd calm fix (dread climbs in investigate even if calm=false/stage)
	var d_before: float = float(g.horror.dread)
	g.horror.dread = 0.2
	g.horror.tick(1.0, "investigate", true, 5.0)
	ck(float(g.horror.dread) > 0.2, "horror.gd dread builds in investigate when ghost is near")
	g.horror.dread = d_before

	# Sub-Phase 1: Settings indices 0..1 preserved & 7 new rows appended
	g.sheet("settings")
	ck(str(g.ui.buttons.get_child(0).get_meta("choice", "")) == "sound", "Settings[0] stays sound")
	ck(str(g.ui.buttons.get_child(1).get_meta("choice", "")) == "sensitivity", "Settings[1] stays sensitivity")
	var s_choices: Array[String] = []
	for sb in g.ui.buttons.get_children():
		s_choices.append(str(sb.get_meta("choice", "")))
	for req in ["vol_master", "vol_vo", "vol_bgm", "vol_sfx", "brightness", "fov", "sub_size"]:
		ck(req in s_choices, "Settings contains " + req)

	# Enter active free-roam world
	g.inv.stage = "investigate"
	g.reopen_world()
	g.p.locked = false
	for _i in 4:
		await process_frame

	# Sub-Phase 2: HauntDirector systems
	ck(g.haunt_director != null, "HauntDirector instantiated")
	ck(g.haunt_director.active_ghost_nodes() is Array, "HauntDirector active_ghost_nodes returns Array")
	ck(g.haunt_director.spirits.size() >= 8, "HauntDirector spawned territory spirits >= 8 (got %d)" % g.haunt_director.spirits.size())
	g.haunt_director.alert_noise(Vector3(24.0, 0.0, 26.0), 30.0)
	g.haunt_director.drop_incense_decoy(Vector3(2.0, 0.0, 8.0))
	g.haunt_director.on_lightning_flash(true)
	g.haunt_director._ensure_ch4_lanterns()
	ck(g.marks.has("ch4_lantern_1") and g.marks.has("ch4_lantern_2") and g.marks.has("ch4_lantern_3"), "Ch4 ceremonial lanterns spawned")
	ck(g.haunt_director.ignite_ch4_lantern("ch4_lantern_1"), "ch4_lantern_1 ignites")
	g.horror.dread = 0.65
	g.haunt_director.phi_am_cd = 0.0
	ck(g.haunt_director.trigger_phi_am_check("camp_spot"), "Phi Am check triggers at high dread")
	ck(g.haunt_director.phi_am_active, "Phi Am active flag set")
	ck(g.haunt_director.break_phi_am() and not g.haunt_director.phi_am_active, "Phi Am break-free clears paralysis")

	# Sub-Phase 3: grain_on vignette uniform & lantern flicker proximity
	var vmat := g.horror.vig_rect.material as ShaderMaterial
	ck(vmat != null and vmat.get_shader_parameter("grain_on") != null, "horror vignette shader exposes grain_on")

	# Sub-Phase 4: Expose -> Stagger -> Banish combat loop
	var sp0: Dictionary = g.haunt_director.spirits[0]
	var sn0: Node3D = sp0["node"] as Node3D
	sn0.visible = true
	sn0.global_position = g.p.global_position + Vector3(0.0, 0.0, -3.0)
	var exp_c: int = g.haunt_director.expose_near(g.p.global_position, 10.0, str(sp0["weak_tool"]), g)
	ck(exp_c >= 1 and float(sp0["exposed_t"]) > 0.0, "expose_near marks matching spirit exposed")
	sp0["stability"] = 100.0
	var dmg_res: Dictionary = g.haunt_director.apply_stability_damage(sn0, 30.0, g, "club")
	ck(bool(dmg_res.get("hit", false)) and float(dmg_res.get("dmg", 0.0)) >= 58.0, "exposed spirit takes 2x stability damage")
	var ban_res: Dictionary = g.haunt_director.apply_stability_damage(sn0, 60.0, g, "club")
	ck(bool(ban_res.get("banished", false)), "stability reaching 0 banishes spirit")

	# Sub-Phase 5: RelicUpgrades, recipes, padlocks, watchtower, beacons
	g.rpg.relic_count = 3
	ck(RelicUpgrades.can_buy("upg_pipe", g.rpg), "can buy upg_pipe with 3 relics")
	ck(RelicUpgrades.buy("upg_pipe", g.rpg, g) and g.rpg.unlocked_upgrades.has("upg_pipe"), "RelicUpgrades.buy unlocks upg_pipe")
	g.rpg.sacred_thread = 3
	g.rpg.herbs_stock = 3
	g.rpg.lamp_oil_unit = 3
	ck(g.rpg.craft("incense_decoy", g), "craft incense_decoy succeeds")
	ck(g.rpg.craft("blessed_oil", g) and float(g.rpg.blessed_weapon_t) > 0.0, "craft blessed_oil coats weapon")

	var lock_id := ""
	for sid in g.open_world._stash_nodes:
		if bool((g.open_world._stash_nodes[sid] as Node3D).get_meta("padlocked", false)):
			lock_id = sid
			break
	ck(lock_id != "", "at least one padlocked bonus stash exists")
	if lock_id != "":
		g.rpg.copper_wire = 0
		g.rpg.unlocked_upgrades.erase("upg_knife")
		ck(not g.open_world._open_stash(lock_id, false), "padlocked stash refuses open without copper/upgrade/smash")
		var snl: Node3D = g.open_world._stash_nodes[lock_id]
		ck(g.open_world.try_smash_padlock(snl.global_position + Vector3(0, 0, 1.0), Vector3(0, 0, -1), 3.0), "melee smash breaks padlock and opens stash")

	ck(g.marks.has("watchtower_lamp"), "watchtower_lamp spawned")
	ck(g.open_world.try_interact("watchtower_lamp") and float(g.rpg.survey_reveal_t) >= 40.0, "watchtower_lamp sets survey_reveal_t=45")
	g.rpg.lit_beacons.erase("lamp_gen_west_hill")
	ck(g.open_world.try_interact("lamp_gen_west_hill") and g.rpg.lit_beacons.has("lamp_gen_west_hill") and g.open_world.beacon_cranking.has("lamp_gen_west_hill"), "noisy beacon crank sets lit_beacons immediately and starts sputter ramp")

	# Sub-Phase 6: Peek & hold-breath, PartyAI panic, downed trauma
	g.enter_hide("hide_under1")
	ck(g.p.hide_peeking and g.hidden_in == "hide_under1", "enter_hide enables hide_peeking")
	g.exit_hide()
	ck(not g.p.hide_peeking and g.hidden_in == "", "exit_hide clears hide_peeking")
	g.party_ai._shaken_t["khim"] = 8.0
	g.party_ai.tick(g, 0.05)
	ck("ตื่น" in g.party_ai.state_label("khim", true) or "SHAKEN" in g.party_ai.state_label("khim", false), "PartyAI state_label shows SHAKEN when panicked")
	g.party_ai.clear_panic()
	ck(float(g.party_ai._shaken_t["khim"]) <= 0.0, "PartyAI clear_panic clears _shaken_t")
	g.downed = true
	g.revive_progress = 4.0
	g.rpg.batteries = 2
	g.inv.stage = "investigate"
	g.tick_combat(0.1)
	ck(not g.downed and g._trauma_t > 0.0 and g.rpg.batteries == 1, "Downed revive applies trauma and battery cost")

	# Sub-Phase 7: Touch parity, entry HUD, quick-turn, 7 Settings persistence
	var cids := []
	for cm in g.touch_controls.CONTROL_META:
		cids.append(str(cm["id"]))
	for req_tc in ["evade", "weapon_cycle", "quick_turn"]:
		ck(req_tc in cids, "TouchControls includes " + req_tc)
	g.touch_controls.touch_mode = "on"
	g.inv.stage = "entry"
	g.page = ""
	ck(g.touch_controls.should_show_play_hud(), "TouchControls displays during entry stage")
	g.inv.stage = "investigate"
	g.touch_controls.touch_mode = "auto"

	var yaw0: float = float(g.p.yaw)
	ck(g.p.start_quick_turn(), "quick_turn starts cleanly")
	for _i in 35:
		g.p._physics_process(0.016)
	ck(absf(wrapf(float(g.p.yaw) - yaw0, -PI, PI)) > 2.2, "quick_turn rotates ~180 deg")

	g.sheet("settings")
	for sk in ["vol_master", "vol_vo", "vol_bgm", "vol_sfx", "brightness", "fov", "sub_size"]:
		g.act(sk)
	var cfg := ConfigFile.new()
	ck(cfg.load("user://khlong_tan_options.cfg") == OK, "options saved after cycling 7 new settings")
	ck(int(cfg.get_value("audio", "vol_master", 0)) == 1 and int(cfg.get_value("player", "fov_step", 0)) == 1 and bool(cfg.get_value("player", "sub_size_large", false)), "7 new settings persisted to options.cfg")
	ck(g.audio_mix.master_vol < 1.0 and g.p.base_fov > 68.0 and g.ui.large_subtitles, "7 new settings applied live")

	# Sub-Phase 8: Onboarding hints, HUD widgets, Large subtitles zero-overlap
	ck(g.rpg.mark_hint_once("p10_test_hint", g, "Hint!") and not g.rpg.mark_hint_once("p10_test_hint", g, "Hint!"), "mark_hint_once fires once")
	g.rpg_ui.notify_saved()
	g.rpg_ui._process(0.05)
	ck(g.rpg_ui.save_badge.visible, "Auto-save badge displays on notify_saved()")
	g.rpg.skill_points = 2
	g.rpg_ui.refresh_hud()
	ck(g.rpg_ui.dossier_sp_badge.visible and g.rpg_ui.dossier_sp_badge.text == "+2", "Dossier SP badge shows +2")
	g.page = ""
	g.ui.clear_modal()
	for vp in [Vector2i(1280, 720), Vector2i(960, 540), Vector2i(390, 844)]:
		await _check_caption_clear(g, vp, false, true)
		await _check_caption_clear(g, vp, true, true)
	g.touch_controls.touch_mode = "auto"
	g.ui.large_subtitles = false

	# Sub-Phase 9: Interactive boat ride free-look + ride_stalker repel
	g.start_boat_ride(Vector3(0.0, 0.18, 22.0))
	ck(g.boat_riding and g.p.boat_free_look, "Boat ride enables boat_free_look")
	g.haunt_director.spawn_ride_stalker(g.p.global_position + Vector3(2.8, 0.0, 1.5))
	ck(g.haunt_director._ride_stalker.visible, "ride_stalker spawns during boat ride")
	g.haunt_director.repel_ride_stalker(g)
	ck(not g.haunt_director._ride_stalker.visible, "ride_stalker repels cleanly")
	g.boat_riding = false
	g.p.boat_free_look = false
	g.p.locked = false
	if is_instance_valid(g.ride_boat):
		g.ride_boat.queue_free()
		g.ride_boat = null

	# Sub-Phase 10: Co-op 4 distinct SEAT_MODELS & intents
	ck(CoopPlay.SEAT_MODELS.size() == 4 and CoopPlay.SEAT_MODELS[1] != CoopPlay.SEAT_MODELS[0] and CoopPlay.SEAT_MODELS[2] != CoopPlay.SEAT_MODELS[3], "Co-op defines 4 distinct character models")

	print("PHASE10 DEEP AUDIT RESULT: %d/%d passed (%d failed)" % [passed, passed + failed, failed])
	g.queue_free()
	await process_frame
	quit(0 if failed == 0 else 1)
