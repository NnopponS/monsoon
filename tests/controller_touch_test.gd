extends SceneTree
## Tests 100% Xbox/PlayStation controller support, custom button & trigger remapping,
## full controller UI/gameplay navigation, mobile TouchControls HUD, and Touch Layout Editor persistence.

var checks := 0
var failures := 0

func ck(ok: bool, msg: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL: " + msg)

func _initialize() -> void:
	call_deferred("run")

func pad_btn(g, idx: int) -> void:
	var e := InputEventJoypadButton.new()
	e.button_index = idx
	e.pressed = true
	g._input(e)

func pad_trig(g, axis: int, val: float) -> void:
	var e := InputEventJoypadMotion.new()
	e.axis = axis
	e.axis_value = val
	g._input(e)

func key_ev(g, code: int) -> void:
	var e := InputEventKey.new()
	e.keycode = code
	e.pressed = true
	g._input(e)

func press_choice(g, code: String) -> bool:
	for b in g.ui.buttons.get_children():
		if b.get_meta("choice", "") == code:
			b.pressed.emit()
			return true
	return false

func run() -> void:
	preload("res://tests/profile_guard.gd").enforce(self)
	const InputCfg = preload("res://src/input_config.gd")

	# 1. Xbox / PlayStation family detection & glyphs
	ck(InputCfg.detect_family_from_name("DualSense Wireless Controller") == "ps", "DualSense detected as PS")
	ck(InputCfg.detect_family_from_name("PS4 Controller") == "ps", "PS4 Controller detected as PS")
	ck(InputCfg.detect_family_from_name("Wireless Controller", "030000004c050000cc09000011810000") == "ps", "Sony 054c GUID detected as PS")
	ck(InputCfg.detect_family_from_name("Xbox Series X Controller") == "xbox", "Xbox Series X detected as Xbox")
	ck(InputCfg.detect_family_from_name("Generic XInput Gamepad") == "xbox", "Generic XInput defaults to Xbox")

	var ic := InputCfg.new()
	ck(ic.ACTIONS.size() == 14, "14 remappable controller actions registered")
	ic.glyph_mode = "ps"
	ck(ic.glyph_for("interact") == "[✕]", "PS interact glyph is [✕]")
	ck(ic.glyph_for("back") == "[○]", "PS back glyph is [○]")
	ck(ic.glyph_for("bell_strike") == "[□]", "PS bell_strike glyph is [□]")
	ck(ic.glyph_for("use_tool") == "[△]", "PS use_tool glyph is [△]")
	ck(ic.glyph_for("brace_ward") == "[L1]", "PS brace_ward glyph is [L1]")
	ck(ic.glyph_for("command_wheel") == "[R1]", "PS command_wheel glyph is [R1]")
	ck(ic.glyph_for("flare") == "[L2]", "PS flare glyph is [L2]")
	ck(ic.glyph_for("melee") == "[R2]", "PS melee glyph is [R2]")
	ck(ic.glyph_for("pause") == "[Options]", "PS pause glyph is [Options]")
	ic.glyph_mode = "xbox"
	ck(ic.glyph_for("interact") == "[A]", "Xbox interact glyph is [A]")
	ck(ic.glyph_for("back") == "[B]", "Xbox back glyph is [B]")
	ck(ic.glyph_for("bell_strike") == "[X]", "Xbox bell_strike glyph is [X]")
	ck(ic.glyph_for("use_tool") == "[Y]", "Xbox use_tool glyph is [Y]")
	ck(ic.glyph_for("brace_ward") == "[LB]", "Xbox brace_ward glyph is [LB]")
	ck(ic.glyph_for("command_wheel") == "[RB]", "Xbox command_wheel glyph is [RB]")
	ck(ic.glyph_for("flare") == "[LT]", "Xbox flare glyph is [LT]")
	ck(ic.glyph_for("melee") == "[RT]", "Xbox melee glyph is [RT]")
	ck(ic.glyph_for("pause") == "[Menu]", "Xbox pause glyph is [Menu]")

	# Conflict-swapping rebind + trigger hysteresis
	ck(ic.rebind("interact", "btn:3"), "rebind interact to btn:3 succeeds")
	ck(ic.binding_of("interact") == "btn:3", "interact moved to btn:3")
	ck(ic.binding_of("use_tool") == "btn:0", "conflicting use_tool swapped to btn:0")
	var seen_toks := {}
	for a in ic.ACTIONS:
		var t: String = ic.binding_of(str(a["id"]))
		ck(not seen_toks.has(t), "no duplicate binding token after swap: " + t)
		seen_toks[t] = true
	ic.reset_defaults()
	ck(ic.binding_of("interact") == "btn:0" and ic.binding_of("use_tool") == "btn:3", "reset_defaults restores bindings")

	var tm := InputEventJoypadMotion.new()
	tm.axis = JOY_AXIS_TRIGGER_RIGHT
	tm.axis_value = 0.72
	ck(ic.token_from_event(tm) == "axis:5", "RT pull emits edge")
	ck(ic.token_from_event(tm) == "", "RT held does not double-fire")
	tm.axis_value = 0.12
	ck(ic.token_from_event(tm) == "", "RT release clears latch")
	tm.axis_value = 0.70
	ck(ic.token_from_event(tm) == "axis:5", "RT re-pull emits edge again")

	# 2. Live game scene: Title -> Settings -> ControlsUI rebind -> Legend check -> Persist
	var g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	ck(g.input_cfg != null and g.controls_ui != null and g.touch_controls != null, "main.tscn initializes input_cfg, controls_ui, touch_controls")
	ck(not g.touch_controls.is_play_hud_active(), "TouchControls auto stays hidden on desktop cover")

	ck(press_choice(g, "settings"), "Settings opens from title")
	await process_frame
	ck(g.page == "settings", "on settings sheet")
	ck(press_choice(g, "controller_cfg"), "controller_cfg button exists in settings")
	await process_frame
	ck(g.controls_ui.is_open, "ControlsUI opened")
	g.controls_ui.start_listening("bell_strike")
	ck(g.controls_ui.listening_action == "bell_strike", "listening for bell_strike")
	pad_btn(g, JOY_BUTTON_Y)
	await process_frame
	ck(g.controls_ui.listening_action == "", "listening cleared after button capture")
	ck(g.input_cfg.binding_of("bell_strike") == "btn:3", "bell_strike rebound to Y")
	ck(g.input_cfg.binding_of("use_tool") == "btn:2", "use_tool swapped to X")

	g.controls_ui.start_listening("brace_ward")
	pad_trig(g, JOY_AXIS_TRIGGER_RIGHT, 0.85)
	await process_frame
	ck(g.input_cfg.binding_of("brace_ward") == "axis:5", "brace_ward rebound to RT trigger")
	ck(g.input_cfg.binding_of("melee") == "btn:9", "melee swapped to LB")

	# Reset trigger latch after test motion
	pad_trig(g, JOY_AXIS_TRIGGER_RIGHT, 0.0)
	g.input_cfg.glyph_mode = "ps"
	g.input_cfg.invert_y = true
	g.input_cfg.deadzone_step = 2
	g.save_options()
	g.controls_ui.close()
	await process_frame
	ck(not g.controls_ui.is_open and g.page == "settings", "ControlsUI close returns to settings")
	ck(press_choice(g, "controls"), "controls legend reachable from settings")
	await process_frame
	ck(g.page == "controls" and g.ui.control_legend.visible, "controls legend renders with PS glyphs")
	key_ev(g, KEY_ESCAPE)
	await process_frame

	# Reload fresh main.tscn and verify persistence
	g.queue_free()
	await process_frame
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	ck(g.input_cfg.glyph_mode == "ps", "glyph_mode persisted")
	ck(g.input_cfg.invert_y == true and g.p.invert_y == true, "invert_y persisted & synced to player")
	ck(is_equal_approx(g.p.deadzone, 0.22), "deadzone persisted & synced to player")
	ck(g.input_cfg.binding_of("bell_strike") == "btn:3", "bell_strike rebind persisted")
	ck(g.input_cfg.binding_of("brace_ward") == "axis:5", "brace_ward trigger rebind persisted")

	# Reset back to clean defaults for gameplay test
	g.input_cfg.reset_defaults()
	g.input_cfg.glyph_mode = "xbox"
	g.input_cfg.invert_y = false
	g.input_cfg.deadzone_step = 1
	g.save_options()
	g.refresh_control_prompts()

	# 3. Enter Market and test full controller navigation (Dossier, Wheel, Free-roam, Boatman fight)
	g.act("begin")
	await preload("res://tests/support/ch1_enter_market.gd").proceed(g)
	g.sheet("shutter")
	g.act("lift")
	for _i in 4:
		await process_frame
	g.reopen_world()
	await process_frame
	ck(g.page == "" and not g.p.locked and g.inv.stage != "entry", "entered market free-roam stage=" + str(g.inv.stage))

	# Dossier open with View (btn:4), cycle all 5 tabs with RB (btn:10) & LB (btn:9), close with B (btn:1)
	pad_btn(g, JOY_BUTTON_BACK)
	await process_frame
	ck(g.rpg_ui.dossier_open and g.rpg_ui.dossier_tab == "map", "View button opens Dossier map tab")
	pad_btn(g, JOY_BUTTON_RIGHT_SHOULDER)
	ck(g.rpg_ui.dossier_tab == "quests", "RB cycles to quests tab")
	pad_btn(g, JOY_BUTTON_RIGHT_SHOULDER)
	ck(g.rpg_ui.dossier_tab == "inventory", "RB cycles to inventory tab")
	pad_btn(g, JOY_BUTTON_RIGHT_SHOULDER)
	ck(g.rpg_ui.dossier_tab == "party", "RB cycles to party tab")
	pad_btn(g, JOY_BUTTON_RIGHT_SHOULDER)
	ck(g.rpg_ui.dossier_tab == "evidence", "RB cycles to evidence tab")
	pad_btn(g, JOY_BUTTON_LEFT_SHOULDER)
	ck(g.rpg_ui.dossier_tab == "party", "LB cycles back to party tab")
	pad_btn(g, JOY_BUTTON_B)
	ck(not g.rpg_ui.dossier_open, "B closes Dossier")

	# Command Wheel open with RB, step with D-pad right, confirm with A
	pad_btn(g, JOY_BUTTON_RIGHT_SHOULDER)
	await process_frame
	ck(g.rpg_ui.wheel_open, "RB opens Command Wheel")
	var w0: int = g.rpg_ui.wheel_hover
	pad_btn(g, JOY_BUTTON_DPAD_RIGHT)
	ck(g.rpg_ui.wheel_hover == (w0 + 1) % 8, "D-pad Right rotates Command Wheel sector")
	pad_btn(g, JOY_BUTTON_A)
	ck(not g.rpg_ui.wheel_open, "A confirms Command Wheel order and closes")

	# Tool cycling with D-pad Right / Left
	var tool0: String = g.rpg.active_tool
	pad_btn(g, JOY_BUTTON_DPAD_RIGHT)
	ck(g.rpg.active_tool != tool0, "D-pad Right switches active tool")
	pad_btn(g, JOY_BUTTON_DPAD_LEFT)
	ck(g.rpg.active_tool == tool0, "D-pad Left switches back to previous tool")

	# Free-roam melee via RT trigger & pause via Start
	g.swing_cd = 0.0
	g.swing_anim = 0.0
	g.stamina = 100.0
	pad_trig(g, JOY_AXIS_TRIGGER_RIGHT, 0.85)
	ck(g.swing_anim > 0.0, "RT trigger fires melee swing")
	pad_trig(g, JOY_AXIS_TRIGGER_RIGHT, 0.0)
	pad_btn(g, JOY_BUTTON_START)
	ck(g.page == "pause", "Start pauses from free-roam")
	pad_btn(g, JOY_BUTTON_B)
	ck(g.page == "", "B resumes from pause")

	# Boatman fight prompt shows dynamic remapped glyphs
	g.inv.stage = "fight"
	g.combat_pad = true
	g.boatman.phase = "warning"
	g.combat_hud()
	ck("[LB]" in g.ui.prompt.text, "fight warning shows default [LB] glyph: " + g.ui.prompt.text)
	g.input_cfg.rebind("brace_ward", "btn:3")
	g.input_cfg.rebind("bell_strike", "axis:5")
	g.input_cfg.glyph_mode = "ps"
	g.refresh_control_prompts()
	g.boatman.phase = "warning"
	g.combat_hud()
	ck("[△]" in g.ui.prompt.text, "fight warning updates to remapped PS [△] glyph: " + g.ui.prompt.text)
	g.boatman.phase = "recovery"
	g.p.global_position = g.boatman_view.to_global(g.boatman.POST)
	g.combat_hud()
	ck("[R2]" in g.ui.prompt.text, "fight recovery updates to remapped PS [R2] glyph: " + g.ui.prompt.text)
	g.inv.stage = "market"
	g.input_cfg.reset_defaults()
	g.input_cfg.glyph_mode = "xbox"
	g.refresh_control_prompts()

	# 4. Mobile TouchControls play HUD
	ck(not g.touch_controls.is_play_hud_active(), "Touch HUD auto still hidden on desktop free-roam")
	g.touch_controls.touch_mode = "on"
	await process_frame
	await process_frame
	ck(g.touch_controls.is_play_hud_active(), "Touch HUD active when touch_mode == on")
	ck(g.p.external_touch_pad == true, "Player yields left-thumb grab to TouchControls")
	ck(not g.rpg_ui.hotbar.visible, "Desktop hotbar hidden while Touch HUD active")

	# Virtual joystick drag sets p.stick and resets on release
	var jr: Rect2 = g.touch_controls._control_rect("joystick")
	var t_down := InputEventScreenTouch.new()
	t_down.index = 0
	t_down.pressed = true
	t_down.position = jr.get_center()
	g._input(t_down)
	var t_drag := InputEventScreenDrag.new()
	t_drag.index = 0
	t_drag.position = jr.get_center() + Vector2(jr.size.x * 0.4, 0.0)
	g._input(t_drag)
	ck(g.p.stick.x > 0.5, "Touch joystick drag moves player stick right: " + str(g.p.stick))
	var t_up := InputEventScreenTouch.new()
	t_up.index = 0
	t_up.pressed = false
	t_up.position = t_drag.position
	g._input(t_up)
	ck(g.p.stick.length() < 0.01, "Touch joystick release resets stick to zero")

	# Sprint toggle, tool cycle, wheel, dossier, pause buttons
	g.touch_controls.trigger_action("sprint")
	ck(g.p.touch_sprint == true, "Touch sprint toggles on")
	g.touch_controls.trigger_action("sprint")
	ck(g.p.touch_sprint == false, "Touch sprint toggles off")
	var tt0: String = g.rpg.active_tool
	g.touch_controls.trigger_action("tool_cycle")
	ck(g.rpg.active_tool != tt0, "Touch tool_cycle switches tool")
	g.touch_controls.trigger_action("dossier")
	ck(g.rpg_ui.dossier_open, "Touch dossier opens Field Dossier")
	g.rpg_ui.close_dossier()
	g.touch_controls.trigger_action("wheel")
	ck(g.rpg_ui.wheel_open, "Touch wheel opens Command Wheel")
	g.rpg_ui.close_command_wheel()
	g.touch_controls.trigger_action("pause")
	ck(g.page == "pause", "Touch pause opens pause menu")

	# 5. Mobile Touch Layout Editor (move, scale, alpha, hide optional, protect required, presets, cancel, save & reload)
	g.touch_controls.open_editor("pause")
	await process_frame
	ck(g.touch_controls.edit_mode, "Touch Layout Editor opens")
	var orig_ix: float = g.touch_controls.layout["interact"]["nx"]
	g.touch_controls.select_widget("interact")
	g.touch_controls.move_widget_norm("interact", 0.77, 0.66)
	g.touch_controls.adjust_scale(0.20)
	g.touch_controls.adjust_alpha(-0.20)
	ck(not g.touch_controls.toggle_selected_visible(), "Required interact button refuses to hide")
	g.touch_controls.select_widget("joystick")
	ck(not g.touch_controls.toggle_selected_visible(), "Required joystick refuses to hide")
	g.touch_controls.select_widget("pause")
	ck(not g.touch_controls.toggle_selected_visible(), "Required pause refuses to hide")

	# Cancel reverts
	g.touch_controls.close_editor(false)
	ck(is_equal_approx(float(g.touch_controls.layout["interact"]["nx"]), orig_ix), "Cancel reverts edited interact position")

	# Presets + real custom edit + save
	g.touch_controls.open_editor("pause")
	g.touch_controls.apply_preset("lefty")
	ck(float(g.touch_controls.layout["joystick"]["nx"]) > 0.7, "Lefty preset mirrors joystick to right")
	g.touch_controls.apply_preset("compact")
	ck(g.touch_controls.layout["flare"]["visible"] == false, "Compact preset hides optional flare")
	g.touch_controls.apply_preset("default")
	g.touch_controls.select_widget("flare")
	ck(g.touch_controls.toggle_selected_visible(), "Optional flare button can be hidden")
	ck(g.touch_controls.layout["flare"]["visible"] == false, "Flare visibility is false after toggle")
	g.touch_controls.select_widget("interact")
	g.touch_controls.move_widget_norm("interact", 0.81, 0.64)
	g.touch_controls.adjust_scale(0.20)
	g.touch_controls.adjust_alpha(-0.20)
	g.touch_controls.close_editor(true)
	await process_frame
	ck(not g.touch_controls.edit_mode and g.page == "pause", "Save closes editor back to pause")

	# Reload fresh main.tscn and verify touch layout persistence
	g.queue_free()
	await process_frame
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	ck(g.touch_controls.touch_mode == "on", "touch_mode persisted")
	ck(is_equal_approx(float(g.touch_controls.layout["interact"]["nx"]), 0.81), "interact nx persisted")
	ck(is_equal_approx(float(g.touch_controls.layout["interact"]["ny"]), 0.64), "interact ny persisted")
	ck(is_equal_approx(float(g.touch_controls.layout["interact"]["scale"]), 1.20), "interact scale persisted")
	ck(is_equal_approx(float(g.touch_controls.layout["interact"]["alpha"]), 0.68), "interact alpha persisted")
	ck(g.touch_controls.layout["flare"]["visible"] == false, "flare hidden state persisted")

	# 6. Dual Joystick + Phone Vibration (modes, strength, priority, telemetry, gameplay/horror/touch hooks, UI & persistence)
	var vib_cfg = g.input_cfg
	ck(vib_cfg.vibration_mode() == "both", "default vibration mode is both")
	ck(vib_cfg.cycle_vibration_mode() == "pad", "vibration mode cycles both -> pad")
	ck(vib_cfg.cycle_vibration_mode() == "phone", "vibration mode cycles pad -> phone")
	ck(vib_cfg.cycle_vibration_mode() == "off", "vibration mode cycles phone -> off")
	ck(vib_cfg.cycle_vibration_mode() == "both", "vibration mode cycles off -> both")
	ck(vib_cfg.cycle_vibration_strength() == 2 and is_equal_approx(vib_cfg.vibration_scale(), 1.35), "vibration strength cycles to Strong (1.35)")
	ck(vib_cfg.cycle_vibration_strength() == 0 and is_equal_approx(vib_cfg.vibration_scale(), 0.55), "vibration strength cycles to Low (0.55)")
	ck(vib_cfg.cycle_vibration_strength() == 1 and is_equal_approx(vib_cfg.vibration_scale(), 1.0), "vibration strength cycles back to Normal (1.0)")

	# Settings keeps [0]=sound, [1]=sensitivity and includes vibration row
	g.sheet("settings")
	await process_frame
	ck(str(g.ui.buttons.get_child(0).get_meta("choice", "")) == "sound", "Settings[0] remains sound with vibration row added")
	ck(str(g.ui.buttons.get_child(1).get_meta("choice", "")) == "sensitivity", "Settings[1] remains sensitivity with vibration row added")
	ck(press_choice(g, "vibration"), "Settings contains vibration row")
	await process_frame
	ck(g.input_cfg.vibration_mode() == "pad", "Settings vibration press cycles both -> pad")
	g.input_cfg.cycle_vibration_mode()
	g.input_cfg.cycle_vibration_mode()
	g.input_cfg.cycle_vibration_mode()
	g.input_cfg.vibration_step = 2
	g.save_options()

	# ControlsUI phone_vib, vib_str, vib_test buttons
	g.controls_ui.open("settings")
	await process_frame
	var found_prefs := {}
	for pb in g.controls_ui._prefs_bar.get_children():
		if pb is Button:
			found_prefs[str(pb.get_meta("pref_id", ""))] = pb
	ck(found_prefs.has("phone_vib") and found_prefs.has("vib_str") and found_prefs.has("vib_test"), "ControlsUI exposes phone_vib, vib_str, vib_test")
	var pv_before: int = g.input_cfg.phone_vibrate_count
	(found_prefs["vib_test"] as Button).pressed.emit()
	ck(g.input_cfg.phone_vibrate_count == pv_before + 1, "ControlsUI vib_test fires phone haptic pulse")
	ck(g.input_cfg.last_pattern.size() == 3, "vib_test emits 3-segment double pulse pattern")
	(found_prefs["phone_vib"] as Button).pressed.emit()
	ck(not g.input_cfg.phone_vibration, "ControlsUI phone_vib toggles phone vibration off")
	var pv_off: int = g.input_cfg.phone_vibrate_count
	g.input_cfg.rumble_pulse(0.5, 0.5, 0.15, PackedInt32Array([40]), 3, true)
	ck(g.input_cfg.phone_vibrate_count == pv_off, "phone vibration suppressed when phone_vibration == false")
	g.input_cfg.phone_vibration = true
	g.input_cfg.vibration = false
	g.input_cfg.rumble_pulse(0.5, 0.5, 0.15, PackedInt32Array([40]), 3, true)
	ck(g.input_cfg.phone_vibrate_count == pv_off, "phone vibration suppressed when master vibration == false")
	g.input_cfg.vibration = true
	g.input_cfg.joy_vibration = false
	g.input_cfg.phone_vibration = true
	g.input_cfg.vibration_step = 2
	g.save_options()
	g.controls_ui.close()
	await process_frame

	# Reload and verify dual-vibration preferences persisted
	g.queue_free()
	await process_frame
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	ck(g.input_cfg.joy_vibration == false and g.input_cfg.phone_vibration == true and g.input_cfg.vibration_step == 2, "joy_vibration, phone_vibration, vibration_step persisted")
	g.input_cfg.vibration = true
	g.input_cfg.joy_vibration = true
	g.input_cfg.phone_vibration = true
	g.input_cfg.vibration_step = 1
	g.input_cfg.phone_haptics_active = true
	g.save_options()

	# Priority arbitration: low-priority tap cannot interrupt active higher-priority rumble
	g.input_cfg.stop_rumble()
	var c0: int = g.input_cfg.phone_vibrate_count
	g.input_cfg.rumble(0.7, 0.8, 0.30, 2)
	ck(g.input_cfg.phone_vibrate_count == c0 + 1, "priority-2 impact triggers phone pulse")
	g.input_cfg.vibrate_tap(0.24, 16)
	ck(g.input_cfg.phone_vibrate_count == c0 + 1, "priority-0 tap blocked during active priority-2 impact")

	# Gameplay, horror, lightning/thunder, Phi Am, and touch button hooks
	g.input_cfg.stop_rumble()
	g.downed = false
	g.hp = g.hp_max
	c0 = g.input_cfg.phone_vibrate_count
	g.damage_player(20.0)
	ck(g.input_cfg.phone_vibrate_count > c0, "damage_player triggers vibration")

	g.input_cfg.stop_rumble()
	c0 = g.input_cfg.phone_vibrate_count
	g.horror.jumpscare(0.6, "sting")
	ck(g.input_cfg.phone_vibrate_count > c0 and g.input_cfg.last_pattern.size() == 3, "horror.jumpscare triggers patterned vibration")

	g.ui.modal = false
	g.canon = null
	g.input_cfg.stop_rumble()
	c0 = g.input_cfg.phone_vibrate_count
	g.ambience.thunder_cracked.emit(true)
	ck(g.input_cfg.phone_vibrate_count > c0, "ambience.thunder_cracked triggers close thunder vibration")

	g.horror.dread = 0.70
	g.haunt_director.phi_am_cd = 0.0
	g.haunt_director.phi_am_active = false
	g.input_cfg.stop_rumble()
	c0 = g.input_cfg.phone_vibrate_count
	ck(g.haunt_director.trigger_phi_am_check("camp_spot"), "Phi Am check activates")
	ck(g.input_cfg.phone_vibrate_count > c0, "Phi Am onset triggers vibration")
	g.input_cfg.stop_rumble()
	c0 = g.input_cfg.phone_vibrate_count
	ck(g.haunt_director.break_phi_am(), "Phi Am break succeeds")
	ck(g.input_cfg.phone_vibrate_count > c0, "Phi Am break triggers vibration")

	# Touch button press haptic (wait 60ms so tap cooldown doesn't skip it)
	g.inv.stage = "market"
	g.page = ""
	g.ui.modal = false
	g.touch_controls.touch_mode = "on"
	await process_frame
	g.input_cfg.stop_rumble()
	g.input_cfg._last_tap_msec = 0
	c0 = g.input_cfg.phone_vibrate_count
	var ir: Rect2 = g.touch_controls._control_rect("sprint")
	var bt_down := InputEventScreenTouch.new()
	bt_down.index = 2
	bt_down.pressed = true
	bt_down.position = ir.get_center()
	g._input(bt_down)
	ck(g.input_cfg.phone_vibrate_count > c0 and g.input_cfg.last_phone_ms > 0, "touch button press triggers phone tap haptic")
	var bt_up := InputEventScreenTouch.new()
	bt_up.index = 2
	bt_up.pressed = false
	bt_up.position = ir.get_center()
	g._input(bt_up)

	print("CONTROLLER & TOUCH TEST: ", checks - failures, "/", checks)
	quit(1 if failures else 0)
