extends SceneTree
## Phase 7 AAA Gameplay, Performance Culling, Caching & Polish Verification.
var asserts := 0
var errors: Array[String] = []

func _initialize() -> void:
	call_deferred("run")

func ck(v: bool, label: String) -> void:
	asserts += 1
	if not v:
		errors.append(label)
		push_error("FAIL: " + label)

func _drain_canon(g) -> void:
	for _i in 170:
		if g.page != "canon":
			break
		if g.ui.buttons.get_child_count() == 0:
			break
		var cb: Button = g.ui.buttons.get_child(0)
		if cb.get_meta("choice") != "canon_next":
			break
		cb.pressed.emit()

func run() -> void:
	preload("res://tests/profile_guard.gd").enforce(self)
	if FileAccess.file_exists("user://khlong_tan_options.cfg"):
		DirAccess.remove_absolute("user://khlong_tan_options.cfg")
	if FileAccess.file_exists("user://monsoon_save.json"):
		DirAccess.remove_absolute("user://monsoon_save.json")
	var packed = load("res://main.tscn")
	ck(packed != null, "main.tscn loads")
	if packed == null:
		quit(2)
		return
	var g = packed.instantiate()
	root.add_child(g)
	await physics_frame
	await physics_frame
	g.reopen_world()
	g.inv.stage = "listen"
	for _i in 6:
		await process_frame
	_drain_canon(g)
	for _i in 4:
		await process_frame

	# 1. Scene hierarchy & culling
	var talang_count := 0
	for ch in g.world.get_children():
		if ch.name == "TaLang" or str(ch.name).begins_with("TaLang@"):
			talang_count += 1
		if str(ch.name).begins_with("@Node3D@") and ch.find_child("TaLang_banks", true, false) != null:
			talang_count += 1
	ck(talang_count == 1, "exactly one TaLang node under world (got %d)" % talang_count)
	var outsk: Node = g.world.find_child("Outskirts", true, false)
	ck(outsk != null and outsk.get_child_count() > 0, "Outskirts container populated")

	var chamber: Node3D = g.world.find_child("ServiceChamber", true, false) as Node3D
	g.p.global_position = Vector3(-7.0, 0.2, 5.0)
	g._cull_clock = 0.0
	g._update_chamber_glows(0.25)
	ck(chamber != null and not chamber.visible, "ServiceChamber hidden on surface")
	g.p.global_position = Vector3(-7.0, -2.0, -2.0)
	g._cull_clock = 0.0
	g._update_chamber_glows(0.25)
	ck(chamber != null and chamber.visible, "ServiceChamber visible underground")
	g.p.global_position = Vector3(-7.0, 0.2, 5.0)
	g._cull_clock = 0.0
	g._update_chamber_glows(0.25)
	ck(chamber != null and not chamber.visible, "ServiceChamber hidden again on surface")

	var tl: Node3D = g.world.find_child("TaLang", true, false) as Node3D
	g.boat_riding = false
	g.p.global_position = Vector3(0.0, 0.2, 5.0)
	g._cull_clock = 0.0
	g._update_chamber_glows(0.25)
	ck(tl != null and not tl.visible, "TaLang culled at z=5")
	g.p.global_position = Vector3(0.0, 0.2, 50.0)
	g._cull_clock = 0.0
	g._update_chamber_glows(0.25)
	ck(tl != null and tl.visible, "TaLang visible at z=50")
	g.p.global_position = Vector3(0.0, 0.2, 5.0)
	g.boat_riding = true
	g._cull_clock = 0.0
	g._update_chamber_glows(0.25)
	ck(tl != null and tl.visible, "TaLang visible during boat_riding")
	g.boat_riding = false

	var house_ints: Array = g.world.find_children("HouseInterior", "MeshInstance3D", true, false)
	var school_ints: Array = g.world.find_children("SchoolInterior", "MeshInstance3D", true, false)
	ck(house_ints.size() >= 10, "batched HouseInterior meshes exist (%d)" % house_ints.size())
	ck(school_ints.size() >= 1, "batched SchoolInterior mesh exists (%d)" % school_ints.size())
	if not house_ints.is_empty():
		var h0: MeshInstance3D = house_ints[0] as MeshInstance3D
		g.p.global_position = h0.global_position + Vector3(0.0, 0.0, 40.0)
		g._cull_clock = 0.0
		g._update_chamber_glows(0.25)
		ck(not h0.visible, "HouseInterior culled beyond 18m")

	g.p.global_position = Vector3(0.0, 0.2, 14.0)
	g.quality_step = 2
	g.apply_quality()
	g._shadow_clock = 0.0
	g._update_chamber_glows(0.30)
	var omni_shadows := 0
	for n in g.world.find_children("*", "OmniLight3D", true, false):
		if (n as OmniLight3D).shadow_enabled:
			omni_shadows += 1
	ck(omni_shadows <= 2, "High quality caps OmniLight3D shadows <= 2 (got %d)" % omni_shadows)

	# 2. Perf caches
	ck(g.canon_scene_exists("SCN-M01"), "canon_scene_exists finds SCN-M01")
	ck(g._canon_cache_loaded, "canon scene cache loaded")
	ck(not g.canon_scene_exists("DOES_NOT_EXIST"), "canon_scene_exists rejects unknown scene")
	g.inv.trust = 2
	ck(not g.has_skill(0), "has_skill(0) false at trust 2")
	g.inv.trust = 3
	ck(g.has_skill(0), "has_skill(0) true at trust 3")
	g.inv.trust = 5
	ck(not g.has_skill(4), "has_skill(4) false at trust 5")
	g.inv.trust = 6
	ck(g.has_skill(4), "has_skill(4) true at trust 6")

	# 3. Combat, Evade, Weapons, Flares, Party, Audio, HUD
	g.stamina = 100.0
	g.p.locked = false
	g.p.carrying_heavy = false
	g.p.evade_cd = 0.0
	var ev_ok: bool = g.p.try_evade(Vector2(1.0, 0.0))
	ck(ev_ok, "player try_evade succeeds")
	ck(g.p.is_evading(), "player is_evading active after dodge")
	ck(is_equal_approx(g.stamina, 84.0), "try_evade drains 16 stamina (got %.1f)" % g.stamina)

	g.ui.add_inventory("item_pipe", "pipe")
	g.ui.add_inventory("item_knife", "knife")
	g.ui.add_inventory("item_flaregun", "flaregun")
	g.ui.add_inventory("item_flare_a", "flare")
	g.opening = null
	g.page = ""
	var ow: Array[String] = g.owned_weapons()
	ck(ow.has("club") and ow.has("knife") and ow.has("flaregun") and ow.has("pbd_flashlight"), "owned_weapons lists all 4")
	g.equipped_weapon = "club"
	g.ensure_viewmodel()
	var w_next: String = g.cycle_weapon(1)
	ck(w_next == "knife" and g.equipped_weapon == "knife" and g.vm_kind == "knife", "cycle_weapon advances club -> knife (%s)" % w_next)
	g.cycle_weapon(-1)
	ck(g.equipped_weapon == "club" and g.vm_kind == "club", "cycle_weapon reverses knife -> club")

	# Heavy smash + damped knockback + rush break
	var ghost: Node3D = g.actors.ghost
	ghost.visible = true
	var fwd: Vector3 = Vector3(sin(g.p.yaw), 0.0, cos(g.p.yaw)) * -1.0
	ghost.global_position = g.p.global_position + fwd * 2.4
	var g_start: Vector3 = ghost.global_position
	g.stamina = 100.0
	g.swing_cd = 0.0
	g.swing_anim = 0.0
	g.rush_state = 1
	g.try_melee_swing(true)
	ck(g.heavy_swing_active, "heavy melee sets heavy_swing_active")
	ck(is_equal_approx(g.stamina, 84.0), "heavy melee drains 16 stamina (got %.1f)" % g.stamina)
	g.swing_hit_pending = false
	g.resolve_melee_hit()
	ck(float(ghost.get_meta("knock_t", 0.0)) > 0.0, "heavy hit sets damped knock_t")
	ck(g.rush_state == 0, "heavy hit breaks rush_state 1 -> 0")
	for _i in 20:
		g._tick_ghost_knockback(0.02)
	ck(ghost.global_position.distance_to(g_start) > 1.2, "damped knockback smoothly repels ghost")

	# Buffered swing during cooldown (clear prior heavy hitstop so tick_melee advances cooldown)
	if g.has_meta("hitstop_t"):
		g.remove_meta("hitstop_t")
	g.swing_cd = 0.05
	g.swing_anim = 0.0
	g.stamina = 100.0
	var prev_combo: int = g.combo_idx
	g.try_melee_swing(false)
	ck(g.has_meta("melee_buffer"), "swing during cooldown sets melee_buffer")
	g.tick_melee(0.08)
	ck(g.stamina < 100.0 and g.combo_idx != prev_combo, "buffered swing fires via tick_melee and advances combo")

	# Arcing flare projectile
	g._active_flares.clear()
	ghost.global_position = g.p.global_position + fwd * 4.5
	var f_g_start: Vector3 = ghost.global_position
	g.try_fire_flare()
	ck(g._active_flares.size() == 1, "try_fire_flare spawns ActiveFlare")
	if g._active_flares.size() == 1:
		var f0: Dictionary = g._active_flares[0]
		ck((f0["vel"] as Vector3).y > 0.0, "flare launches upward in parabolic arc")
		var fp0: Vector3 = f0["pos"] as Vector3
		g._tick_active_flares(0.05)
		ck((g._active_flares[0]["pos"] as Vector3).distance_to(fp0) > 0.2, "flare moves on _tick_active_flares")
		for _i in 15:
			g._tick_ghost_knockback(0.02)
		ck(ghost.global_position.distance_to(f_g_start) > 0.8, "flare repels nearby ghost")

	# Flashlight dazzle
	g.torch_dazzle_cd = 0.0
	g.torch_dazzle_t = 0.0
	g.stamina = 100.0
	ghost.global_position = g.p.global_position + fwd * 5.0
	var d_ok: bool = g.try_flashlight_dazzle()
	ck(d_ok and g.torch_dazzle_t > 0.0, "try_flashlight_dazzle activates torch_dazzle_t")
	ck(float(ghost.get_meta("knock_t", 0.0)) > 0.0, "dazzle sets ghost knock_t")

	# Tactical party orders
	g.p.evade_grace_t = 0.0
	g.downed = false
	g.hp = 100.0
	g.party_order("follow")
	g.damage_player(20.0)
	var follow_loss: float = 100.0 - g.hp
	g.hp = 100.0
	g.party_order("defend")
	g.damage_player(20.0)
	var defend_loss: float = 100.0 - g.hp
	ck(defend_loss < follow_loss * 0.80, "defend order cuts damage by 25%% (%.2f vs %.2f)" % [defend_loss, follow_loss])
	if g.actors.has("party_ek") and is_instance_valid(g.actors["party_ek"]):
		g._ek_taunt_cd = 0.0
		g.party_order("attack")
		ghost.visible = true
		ghost.global_position = g.p.global_position + fwd * 4.0
		ghost.remove_meta("knock_t")
		g.update_party_followers(0.05)
		ck(g._ek_taunt_cd > 0.0, "attack order triggers Ek pipe-bang cooldown")
		ck(float(ghost.get_meta("knock_t", 0.0)) > 0.0, "attack order applies ghost knockback")

	# Ambience mood crossfade + sting
	if g.ambience != null:
		g.ambience.set_mood("dread")
		g.ambience.set_mood("calm")
		g.ambience.set_mood("dread")
		ck(g.ambience._mood == "dread", "ambience transitions dread->calm->dread")
		g.ambience.sting()
		ck(true, "ambience sting executes cleanly")
	else:
		ck(false, "ambience node present")

	# FPS overlay toggle
	ck(g.rpg_ui != null, "rpg_ui present")
	if g.rpg_ui != null:
		ck(not g.rpg_ui.show_fps and not g.rpg_ui.fps_label.visible, "FPS overlay defaults hidden")
		g.rpg_ui.toggle_fps_overlay()
		ck(g.rpg_ui.show_fps and g.rpg_ui.fps_label.visible, "FPS overlay toggles ON")
		g.rpg_ui.toggle_fps_overlay()
		ck(not g.rpg_ui.show_fps and not g.rpg_ui.fps_label.visible, "FPS overlay toggles OFF")

	print("AAA_GAMEPLAY_PERF: %d/%d passed (%d failed)" % [asserts - errors.size(), asserts, errors.size()])
	quit(1 if errors.size() > 0 else 0)
