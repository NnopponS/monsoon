extends SceneTree
# Rebind-system verification: InputMap mutation, conflict clearing, persistence
# round-trip, corruption sanitizing and the never-empty safety net.

var failures := 0

func check(cond: bool, label: String) -> void:
	if not cond:
		failures += 1
		print("FAIL: ", label)
	else:
		print("ok: ", label)

func _init() -> void:
	var CONTROLS = load("res://src/systems/controls.gd")
	CONTROLS.ensure_actions()
	# 1. all actions exist with events
	var missing: Array = []
	for action: String in CONTROLS.ACTIONS:
		if not InputMap.has_action(action) or InputMap.action_get_events(action).is_empty():
			missing.append(action)
	check(missing.is_empty(), "all actions present with defaults: " + str(missing))
	# 2. keyboard binding of jump includes Space, pad includes A
	var jump_keys := false
	var jump_pad := false
	for ev: InputEvent in InputMap.action_get_events("jump"):
		if ev is InputEventKey and ev.physical_keycode == KEY_SPACE: jump_keys = true
		if ev is InputEventJoypadButton and ev.button_index == JOY_BUTTON_A: jump_pad = true
	check(jump_keys and jump_pad, "jump has Space + pad A")
	# 3. rebind: erase keys, add F2, persist, restore in a fresh pass
	for ev: InputEvent in InputMap.action_get_events("jump"):
		if ev is InputEventKey: InputMap.action_erase_event("jump", ev)
	var f2 := InputEventKey.new()
	f2.physical_keycode = KEY_F2
	f2.keycode = KEY_F2
	InputMap.action_add_event("jump", f2)
	CONTROLS.persist_bindings()
	# stomp in-memory state, then restore from file
	CONTROLS.reset_action("jump")
	InputMap.action_erase_events("jump")
	CONTROLS.restore_bindings()
	var restored := false
	for ev: InputEvent in InputMap.action_get_events("jump"):
		if ev is InputEventKey and ev.physical_keycode == KEY_F2: restored = true
	check(restored, "F2 binding survives persist/restore round-trip")
	# 4. corruption safety: write garbage bindings, restore must not empty the action
	var cfg := ConfigFile.new()
	cfg.load("user://monsoon-controls.cfg")
	cfg.set_value("bindings", "jump", [{"type": "nonsense"}, 42, "bad"])
	cfg.set_value("bindings", "dodge", [])
	cfg.save("user://monsoon-controls.cfg")
	# real boot order: defaults install first, then corrupt entries are ignored
	InputMap.action_erase_events("jump")
	CONTROLS.ensure_actions()
	CONTROLS.restore_bindings()
	check(not InputMap.action_get_events("jump").is_empty(), "corrupt config never leaves jump empty")
	# 5. reset restores defaults
	CONTROLS.reset_all()
	CONTROLS.persist_bindings()
	var space_back := false
	for ev: InputEvent in InputMap.action_get_events("jump"):
		if ev is InputEventKey and ev.physical_keycode == KEY_SPACE: space_back = true
	check(space_back, "reset_all restores Space on jump")
	# 6. settings round-trip
	var settings: Dictionary = CONTROLS.load_settings()
	settings["look_sensitivity"] = 1.75
	settings["invert_y"] = true
	CONTROLS.save_settings(settings)
	var again: Dictionary = CONTROLS.load_settings()
	check(absf(float(again.get("look_sensitivity", 0.0)) - 1.75) < 0.001, "sensitivity persists")
	check(bool(again.get("invert_y", false)), "invert_y persists")
	# 7. sanitize: analog defaults exist for every key
	var full := true
	for key: String in CONTROLS.DEFAULTS:
		if not again.has(key): full = false
	check(full, "all analog keys present after load")
	# clean the test config back to defaults for other tests
	CONTROLS.reset_all()
	CONTROLS.persist_bindings()
	print("REBIND CHECKS done, failures: ", failures)
	quit(failures)
