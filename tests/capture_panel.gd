extends SceneTree
var _reset_snapshot = null

# Headless capture-flow verification: instantiate the real panel, simulate
# a binding-button activation, feed a synthetic F9 key event through the
# panel's input path, and verify InputMap actually changed.

var failures := 0
func _check(label: String, cond: bool) -> void:
	if not cond:
		failures += 1
		print("  FAIL ", label)
	else:
		print("  ok ", label)

func _init() -> void:
	var CONTROLS = load("res://src/systems/controls.gd")
	CONTROLS.ensure_actions()
	# The capture flow persists bindings to the real user config; snapshot and
	# restore so the test cannot contaminate the shared input environment.
	var snapshot := {}
	for action: String in CONTROLS.ACTIONS:
		snapshot[action] = InputMap.action_get_events(action).duplicate()
	_reset_snapshot = snapshot
	var panel = load("res://src/systems/controls_panel.gd").new()
	root.add_child(panel)
	panel.thai = false
	await process_frame
	await process_frame
	# find the first row's keyboard binding button and emit its pressed signal
	var row = panel.rows_box.get_child(0)
	var key_button = row.get_child(1)
	key_button.pressed.emit()
	await process_frame
	_check("capture mode entered", panel.capturing_for != "")
	var before: String = panel._binding_text("move_forward", false)
	var ev := InputEventKey.new()
	ev.physical_keycode = KEY_F9
	ev.keycode = KEY_F9
	ev.pressed = true
	panel._input(ev)
	await process_frame
	_check("capture mode cleared", panel.capturing_for == "")
	var after: String = panel._binding_text("move_forward", false)
	print("  before='", before, "' after='", after, "'")
	_check("binding label changed to F9", after == "F9")
	var has_f9 := false
	for e in InputMap.action_get_events(&"move_forward"):
		if e is InputEventKey and e.physical_keycode == KEY_F9: has_f9 = true
	_check("InputMap contains F9", has_f9)
	# conflict path: try binding F9 to move_back — should warn, not apply
	var row2 = panel.rows_box.get_child(1)
	row2.get_child(1).pressed.emit()
	await process_frame
	var ev2 := InputEventKey.new()
	ev2.physical_keycode = KEY_F9
	ev2.keycode = KEY_F9
	ev2.pressed = true
	panel._input(ev2)
	await process_frame
	var back_label: String = panel._binding_text("move_back", false)
	_check("first conflicting press warns but does not apply", not back_label.contains("F9"))
	_check("still capturing for confirmation", panel.capturing_for == "move_back")
	# second press of the SAME input confirms the steal
	panel._input(ev2)
	await process_frame
	var back_after: String = panel._binding_text("move_back", false)
	_check("confirming press applies binding", back_after.contains("F9"))
	var fwd_after: String = panel._binding_text("move_forward", false)
	_check("conflicting binding cleared from move_forward", fwd_after != "F9")
	print("CAPTURE PANEL CHECKS done, failures: ", failures)
	if _reset_snapshot != null:
		var CONTROLS2 = load("res://src/systems/controls.gd")
		for action: String in _reset_snapshot:
			InputMap.action_erase_events(action)
			for saved_ev: InputEvent in _reset_snapshot[action]:
				InputMap.action_add_event(action, saved_ev)
		CONTROLS2.persist_bindings()
	quit(1 if failures else 0)
