extends RefCounted
# Central input registry: every gameplay and menu action lives here with its
# default keyboard/mouse and gamepad bindings. Gameplay reads these InputMap
# actions instead of scattered raw JOY_BUTTON/KEY constants, which is what makes
# rebinding, prompt display and per-device settings possible at all.
# Bindings persist to user://monsoon-controls.cfg independently of expedition saves.

const CONFIG_PATH := "user://monsoon-controls.cfg"

# action -> {keys:[physical keycodes], pad:[JOY_BUTTON_*], joy_axes:[[axis,sign]], mouse:[mouse buttons]}
# Axis entries produce InputEventJoypadMotion bindings; sign -1 binds the negative direction.
const ACTIONS := {
	"move_forward": {"keys": [KEY_W, KEY_UP], "pad": [], "axes": [[JOY_AXIS_LEFT_Y, -1.0]]},
	"move_back": {"keys": [KEY_S, KEY_DOWN], "pad": [], "axes": [[JOY_AXIS_LEFT_Y, 1.0]]},
	"move_left": {"keys": [KEY_A], "pad": [], "axes": [[JOY_AXIS_LEFT_X, -1.0]]},
	"move_right": {"keys": [KEY_D], "pad": [], "axes": [[JOY_AXIS_LEFT_X, 1.0]]},
	"look_up": {"keys": [], "pad": [], "axes": [[JOY_AXIS_RIGHT_Y, -1.0]]},
	"look_down": {"keys": [], "pad": [], "axes": [[JOY_AXIS_RIGHT_Y, 1.0]]},
	"look_left": {"keys": [], "pad": [], "axes": [[JOY_AXIS_RIGHT_X, -1.0]]},
	"look_right": {"keys": [], "pad": [], "axes": [[JOY_AXIS_RIGHT_X, 1.0]]},
	"jump": {"keys": [KEY_SPACE], "pad": [JOY_BUTTON_A]},
	"dodge": {"keys": [KEY_SHIFT], "pad": [JOY_BUTTON_B]},
	"interact": {"keys": [KEY_E], "pad": [JOY_BUTTON_X]},
	"skills": {"keys": [KEY_K, KEY_TAB], "pad": [JOY_BUTTON_Y]},
	"pulse": {"keys": [KEY_F], "pad": [JOY_BUTTON_RIGHT_SHOULDER], "trigger": true},
	"wheel_hold": {"keys": [KEY_I], "pad": [JOY_BUTTON_LEFT_SHOULDER]},
	"cycle_next": {"keys": [KEY_Q], "pad": [JOY_BUTTON_DPAD_RIGHT]},
	"cycle_prev": {"keys": [], "pad": [JOY_BUTTON_DPAD_LEFT]},
	"refit": {"keys": [KEY_R], "pad": [JOY_BUTTON_DPAD_DOWN]},
	"map": {"keys": [KEY_M], "pad": [JOY_BUTTON_BACK]},
	"pause": {"keys": [KEY_ESCAPE], "pad": [JOY_BUTTON_START]},
}

# Analog tunables, persisted beside the bindings.
const DEFAULTS := {
	"move_deadzone": 0.24,
	"look_deadzone": 0.28,
	"look_sensitivity": 1.0,
	"invert_x": false,
	"invert_y": false,
	"trigger_threshold": 0.55,
	"vibration": true,
	"vibration_strength": 1.0,
	"prompt_style": "auto",  # auto | xbox | ps | generic
}

static func ensure_actions() -> void:
	for action: String in ACTIONS:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		if InputMap.action_get_events(action).is_empty():
			for ev: InputEvent in default_events(action):
				InputMap.action_add_event(action, ev)

static func default_events(action: String) -> Array[InputEvent]:
	var spec: Dictionary = ACTIONS.get(action, {})
	var out: Array[InputEvent] = []
	for keycode: int in spec.get("keys", []):
		# Physical and logical key events are separate bindings because a binding
		# with both fields set requires both fields on the incoming event. Desktop
		# feeds normally carry both, while tests and some browser paths carry one.
		var physical := InputEventKey.new()
		physical.physical_keycode = keycode
		out.append(physical)
		var logical := InputEventKey.new()
		logical.keycode = keycode
		out.append(logical)
	for button: int in spec.get("pad", []):
		var ev := InputEventJoypadButton.new()
		ev.button_index = button
		out.append(ev)
	for pair: Array in spec.get("axes", []):
		var ev := InputEventJoypadMotion.new()
		ev.axis = pair[0]
		ev.axis_value = pair[1]
		out.append(ev)
	return out

static func load_settings() -> Dictionary:
	var settings := DEFAULTS.duplicate()
	var cfg := ConfigFile.new()
	if cfg.load(CONFIG_PATH) != OK:
		return settings
	for key: String in DEFAULTS:
		settings[key] = cfg.get_value("analog", key, settings[key])
	return settings

static func save_settings(settings: Dictionary) -> void:
	var cfg := ConfigFile.new()
	cfg.load(CONFIG_PATH)  # keep binding sections written by the rebind UI
	for key: String in DEFAULTS:
		cfg.set_value("analog", key, settings.get(key, DEFAULTS[key]))
	cfg.save(CONFIG_PATH)

static func persist_bindings() -> void:
	var cfg := ConfigFile.new()
	cfg.load(CONFIG_PATH)
	for action: String in ACTIONS:
		var events: Array = []
		for ev: InputEvent in InputMap.action_get_events(action):
			var row := {}
			if ev is InputEventKey:
				row = {"type": "key", "keycode": ev.keycode, "physical_keycode": ev.physical_keycode}
			elif ev is InputEventJoypadButton:
				row = {"type": "pad", "button": ev.button_index}
			elif ev is InputEventJoypadMotion:
				row = {"type": "axis", "axis": ev.axis, "value": ev.axis_value}
			else:
				continue
			events.append(row)
		cfg.set_value("bindings", action, events)
	cfg.save(CONFIG_PATH)

static func restore_bindings() -> void:
	# Returns true when any custom binding was applied. Corrupt or obsolete
	# entries fall back to defaults rather than leaving the game uncontrollable.
	var cfg := ConfigFile.new()
	if cfg.load(CONFIG_PATH) != OK:
		return
	for action: String in ACTIONS:
		if not cfg.has_section_key("bindings", action):
			continue
		var rows: Array = cfg.get_value("bindings", action, [])
		var rebuilt: Array[InputEvent] = []
		for row: Variant in rows:
			if not row is Dictionary:
				continue
			match str(row.get("type", "")):
				"key":
					var ev := InputEventKey.new()
					ev.keycode = int(row.get("keycode", 0))
					ev.physical_keycode = int(row.get("physical_keycode", row.get("keycode", 0)))
					if ev.keycode != 0 or ev.physical_keycode != 0: rebuilt.append(ev)
				"pad":
					var ev := InputEventJoypadButton.new()
					ev.button_index = int(row.get("button", -1))
					if ev.button_index >= 0: rebuilt.append(ev)
				"axis":
					var ev := InputEventJoypadMotion.new()
					ev.axis = int(row.get("axis", -1))
					ev.axis_value = clampf(float(row.get("value", 0.0)), -1.0, 1.0)
					if ev.axis >= 0 and absf(ev.axis_value) > 0.1: rebuilt.append(ev)
		# Never apply an empty binding set: the player must always keep a way
		# to navigate menus and restore defaults.
		if not rebuilt.is_empty():
			InputMap.action_erase_events(action)
			for ev: InputEvent in rebuilt:
				InputMap.action_add_event(action, ev)

static func reset_action(action: String) -> void:
	if not InputMap.has_action(action):
		return
	InputMap.action_erase_events(action)
	for ev: InputEvent in default_events(action):
		InputMap.action_add_event(action, ev)

static func reset_all() -> void:
	for action: String in ACTIONS:
		reset_action(action)

# Human-readable prompt for the first binding of an action, split by device.
static func prompt_for(action: String, pad: bool, ps: bool) -> String:
	const PAD_XBOX := {
		JOY_BUTTON_A: "A", JOY_BUTTON_B: "B", JOY_BUTTON_X: "X", JOY_BUTTON_Y: "Y",
		JOY_BUTTON_LEFT_SHOULDER: "LB", JOY_BUTTON_RIGHT_SHOULDER: "RB",
		JOY_BUTTON_BACK: "View", JOY_BUTTON_START: "Menu",
		JOY_BUTTON_DPAD_UP: "D-pad up", JOY_BUTTON_DPAD_DOWN: "D-pad down",
		JOY_BUTTON_DPAD_LEFT: "D-pad left", JOY_BUTTON_DPAD_RIGHT: "D-pad right",
		JOY_BUTTON_LEFT_STICK: "L3", JOY_BUTTON_RIGHT_STICK: "R3",
	}
	const PAD_PS := {
		JOY_BUTTON_A: "Cross", JOY_BUTTON_B: "Circle", JOY_BUTTON_X: "Square", JOY_BUTTON_Y: "Triangle",
		JOY_BUTTON_LEFT_SHOULDER: "L1", JOY_BUTTON_RIGHT_SHOULDER: "R1",
		JOY_BUTTON_BACK: "Create", JOY_BUTTON_START: "Options",
		JOY_BUTTON_DPAD_UP: "D-pad up", JOY_BUTTON_DPAD_DOWN: "D-pad down",
		JOY_BUTTON_DPAD_LEFT: "D-pad left", JOY_BUTTON_DPAD_RIGHT: "D-pad right",
		JOY_BUTTON_LEFT_STICK: "L3", JOY_BUTTON_RIGHT_STICK: "R3",
	}
	for ev: InputEvent in InputMap.action_get_events(action):
		if pad and ev is InputEventJoypadButton:
			return str((PAD_PS if ps else PAD_XBOX).get(ev.button_index, "pad " + str(ev.button_index)))
		if not pad and ev is InputEventKey:
			return OS.get_keycode_string(ev.physical_keycode)
	return ""
