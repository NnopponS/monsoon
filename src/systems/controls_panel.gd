extends Control
# Settings -> Controls: every gameplay action with its keyboard and gamepad
# bindings, live capture rebinding with conflict detection, per-action and
# full resets, and the analog tuning sliders. Bindings persist through
# controls.gd independently of expedition saves. Fully navigable by pad:
# buttons take focus and ui_accept/ui_cancel drive them.

signal closed

const CONTROLS = preload("res://src/systems/controls.gd")

signal ui_tone(kind: String)

# Every button in the panel gets the shared menu language: quiet hover tick and
# a confirm press. main.gd connects this signal onto the same sound bus as the
# HUD's own ui_tone.

var thai := false
var font: Font
var settings: Dictionary = {}
var capturing_for := ""
var capture_keyboard := true
var pending_signature := ""
var pending_conflict := ""
var status_label: Label
var rows_box: VBoxContainer
var analog_box: VBoxContainer

const ACTION_NAMES := {
	"move_forward": ["Move forward", "เดินไปข้างหน้า"],
	"move_back": ["Move back", "ถอยหลัง"],
	"move_left": ["Move left", "เดินซ้าย"],
	"move_right": ["Move right", "เดินขวา"],
	"jump": ["Jump / confirm", "กระโดด / ยืนยัน"],
	"dodge": ["Dodge / dash", "พุ่งหลบ"],
	"interact": ["Interact", "สำรวจ / คุย"],
	"skills": ["Talents", "พรสวรรค์"],
	"pulse": ["Pulse", "ปล่อยคลื่น"],
	"wheel_hold": ["Equipment wheel (hold)", "วงล้ออุปกรณ์ (กดค้าง)"],
	"cycle_next": ["Next equipment", "อุปกรณ์ถัดไป"],
	"cycle_prev": ["Previous equipment", "อุปกรณ์ก่อนหน้า"],
	"refit": ["Refit cell", "เปลี่ยนเซลล์"],
	"map": ["Map", "แผนที่"],
	"pause": ["Pause", "พัก"],
}
const ORDER := ["move_forward","move_back","move_left","move_right","jump","dodge","interact","pulse","wheel_hold","cycle_next","cycle_prev","refit","skills","map","pause"]

func _ready() -> void:
	settings = CONTROLS.load_settings()
	_build()

func _t(en: String, th: String) -> String:
	return th if thai else en

func _build() -> void:
	# Same darkened-page furniture as the other menu screens, so the bindings
	# read against a calm backing instead of the moving scene.
	var dark := ColorRect.new()
	dark.color = Color("#07141cdb")
	add_child(dark)
	dark.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var margins := MarginContainer.new()
	add_child(margins)
	margins.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side: String in ["margin_left", "margin_right"]:
		margins.add_theme_constant_override(side, 64)
	for side: String in ["margin_top", "margin_bottom"]:
		margins.add_theme_constant_override(side, 40)
	var paper := PanelContainer.new()
	margins.add_child(paper)
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#10232aee")
	style.border_color = Color("#3d5a52")
	style.set_border_width_all(1)
	style.set_corner_radius_all(8)
	style.content_margin_left = 28
	style.content_margin_right = 28
	style.content_margin_top = 20
	style.content_margin_bottom = 20
	paper.add_theme_stylebox_override("panel", style)
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 8)
	paper.add_child(root)
	var head := HBoxContainer.new()
	root.add_child(head)
	var title := Label.new()
	title.text = _t("Controls", "การควบคุม")
	if font: title.add_theme_font_override("font", font)
	title.add_theme_font_size_override("font_size", 26)
	title.add_theme_color_override("font_color", Color("#e8d9b8"))
	head.add_child(title)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(spacer)
	var reset_all := Button.new()
	reset_all.text = _t("Reset all", "คืนค่าทั้งหมด")
	reset_all.pressed.connect(_on_reset_all)
	head.add_child(reset_all)
	var done := Button.new()
	done.text = _t("Done", "เสร็จสิ้น")
	done.pressed.connect(func(): closed.emit())
	head.add_child(done)
	var hint := Label.new()
	hint.text = _t("Select a binding, then press the key or pad button to use. Esc cancels. A conflicting input is cleared from the action that held it.", "เลือกปุ่มที่ต้องการ แล้วกดปุ่มใหม่ Esc ยกเลิก ถ้าปุ่มซ้ำระบบจะเคลียร์จากปุ่มเดิม")
	hint.add_theme_font_size_override("font_size", 13)
	hint.add_theme_color_override("font_color", Color("#9fb8b0"))
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	root.add_child(hint)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(scroll)
	var cols := VBoxContainer.new()
	cols.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cols.add_theme_constant_override("separation", 10)
	scroll.add_child(cols)
	rows_box = VBoxContainer.new()
	rows_box.add_theme_constant_override("separation", 2)
	cols.add_child(rows_box)
	_rebuild_rows()
	_build_analog(cols)
	status_label = Label.new()
	status_label.text = ""
	status_label.add_theme_font_size_override("font_size", 14)
	status_label.add_theme_color_override("font_color", Color("#9fd8cc"))
	root.add_child(status_label)
	call_deferred("_focus_first")

func _focus_first() -> void:
	if rows_box.get_child_count() > 0:
		var first := rows_box.get_child(0)
		if first is Container and first.get_child_count() > 2:
			var b := first.get_child(1)
			if b is Button: b.grab_focus()

func _binding_text(action: String, want_pad: bool) -> String:
	var names: Array[String] = []
	for ev: InputEvent in InputMap.action_get_events(action):
		if ev is InputEventJoypadButton and want_pad:
			names.append(_pad_name(ev.button_index))
		elif ev is InputEventJoypadMotion and want_pad:
			names.append(_axis_name(ev.axis, ev.axis_value))
		elif ev is InputEventKey and not want_pad:
			names.append(OS.get_keycode_string(ev.physical_keycode))
	return " / ".join(names) if not names.is_empty() else _t("(unbound)", "(ว่าง)")

func _pad_name(button: int) -> String:
	var ps := str(settings.get("prompt_style", "auto")) == "ps"
	const XBOX := {JOY_BUTTON_A:"A",JOY_BUTTON_B:"B",JOY_BUTTON_X:"X",JOY_BUTTON_Y:"Y",JOY_BUTTON_LEFT_SHOULDER:"LB",JOY_BUTTON_RIGHT_SHOULDER:"RB",JOY_BUTTON_BACK:"View",JOY_BUTTON_START:"Menu",JOY_BUTTON_DPAD_UP:"DP↑",JOY_BUTTON_DPAD_DOWN:"DP↓",JOY_BUTTON_DPAD_LEFT:"DP←",JOY_BUTTON_DPAD_RIGHT:"DP→",JOY_BUTTON_LEFT_STICK:"L3",JOY_BUTTON_RIGHT_STICK:"R3"}
	const PS := {JOY_BUTTON_A:"Cross",JOY_BUTTON_B:"Circle",JOY_BUTTON_X:"Square",JOY_BUTTON_Y:"Triangle",JOY_BUTTON_LEFT_SHOULDER:"L1",JOY_BUTTON_RIGHT_SHOULDER:"R1",JOY_BUTTON_BACK:"Create",JOY_BUTTON_START:"Options",JOY_BUTTON_DPAD_UP:"DP↑",JOY_BUTTON_DPAD_DOWN:"DP↓",JOY_BUTTON_DPAD_LEFT:"DP←",JOY_BUTTON_DPAD_RIGHT:"DP→",JOY_BUTTON_LEFT_STICK:"L3",JOY_BUTTON_RIGHT_STICK:"R3"}
	return str((PS if ps else XBOX).get(button, "pad" + str(button)))

func _axis_name(axis: int, value: float) -> String:
	var base: String = str({JOY_AXIS_LEFT_X:"L-stick",JOY_AXIS_LEFT_Y:"L-stick",JOY_AXIS_RIGHT_X:"R-stick",JOY_AXIS_RIGHT_Y:"R-stick",JOY_AXIS_TRIGGER_LEFT:"LT",JOY_AXIS_TRIGGER_RIGHT:"RT"}.get(axis, "axis" + str(axis)))
	var dir: String = str({JOY_AXIS_LEFT_X:"<" if value < 0 else ">",JOY_AXIS_LEFT_Y:"^" if value < 0 else "v",JOY_AXIS_RIGHT_X:"<" if value < 0 else ">",JOY_AXIS_RIGHT_Y:"^" if value < 0 else "v"}.get(axis, "+" if value > 0 else "-"))
	return base + dir

func _rebuild_rows() -> void:
	for child in rows_box.get_children():
		rows_box.remove_child(child)
		child.queue_free()
	for action: String in ORDER:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		rows_box.add_child(row)
		var name_label := Label.new()
		var names: Array = ACTION_NAMES.get(action, [action, action])
		name_label.text = str(names[1] if thai else names[0])
		name_label.custom_minimum_size.x = 190
		name_label.add_theme_font_size_override("font_size", 15)
		name_label.add_theme_color_override("font_color", Color("#e8d9b8"))
		row.add_child(name_label)
		var key_button := _menu_button()
		key_button.text = _binding_text(action, false)
		key_button.custom_minimum_size.x = 150
		key_button.pressed.connect(_start_capture.bind(action, true))
		row.add_child(key_button)
		var pad_button := _menu_button()
		pad_button.text = _binding_text(action, true)
		pad_button.custom_minimum_size.x = 150
		pad_button.pressed.connect(_start_capture.bind(action, false))
		row.add_child(pad_button)
		var reset := _menu_button()
		reset.text = _t("Reset", "คืนค่า")
		reset.pressed.connect(_on_reset_one.bind(action))
		row.add_child(reset)

func _menu_button() -> Button:
	var b := Button.new()
	b.mouse_entered.connect(func(): ui_tone.emit("hover"))
	b.focus_entered.connect(func(): ui_tone.emit("hover"))
	b.pressed.connect(func(): ui_tone.emit("confirm"))
	return b

func _start_capture(action: String, keyboard: bool) -> void:
	capturing_for = action
	capture_keyboard = keyboard
	status_label.text = _t("Press an input for ", "กดปุ่มใหม่สำหรับ ") + str(ACTION_NAMES[action][1] if thai else ACTION_NAMES[action][0]) + _t("  ·  Esc cancels", "  ·  Esc ยกเลิก")

func _input(event: InputEvent) -> void:
	if capturing_for.is_empty():
		return
	var finished := false
	var new_event: InputEvent = null
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_ESCAPE:
			capturing_for = ""
			pending_signature = ""
			pending_conflict = ""
			status_label.text = _t("Rebind cancelled.", "ยกเลิกการตั้งค่า")
			accept_event()
			return
		if capture_keyboard:
			new_event = event.duplicate()
			finished = true
	elif event is InputEventJoypadButton and event.pressed and not capture_keyboard:
		new_event = event.duplicate()
		finished = true
	elif event is InputEventJoypadMotion and not capture_keyboard and absf(event.axis_value) > 0.6:
		new_event = event.duplicate()
		new_event.axis_value = signf(event.axis_value)
		finished = true
	accept_event()
	if not finished:
		return
	# Conflict confirmation: if this input clashes with another action, the
	# first press only warns; pressing the SAME input again confirms the steal.
	var signature := _signature(new_event)
	var conflict := _conflict_for(capturing_for, signature)
	if not conflict.is_empty() and pending_signature != signature:
		pending_signature = signature
		pending_conflict = conflict
		status_label.text = _event_label(new_event) + _t(" already used by ", " ถูกใช้โดย ") + conflict + _t("  ·  press again to confirm, Esc cancels", "  ·  กดอีกครั้งเพื่อยืนยัน Esc ยกเลิก")
		return
	_apply_binding(capturing_for, new_event, capture_keyboard)
	capturing_for = ""
	pending_signature = ""
	pending_conflict = ""

func _conflict_for(action: String, signature: String) -> String:
	for other: String in CONTROLS.ACTIONS:
		if other == action:
			continue
		for ev: InputEvent in InputMap.action_get_events(other):
			if _signature(ev) == signature:
				var other_names: Array = ACTION_NAMES.get(other, [other, other])
				return str(other_names[1] if thai else other_names[0])
	return ""

func _apply_binding(action: String, new_event: InputEvent, keyboard: bool) -> void:
	for ev: InputEvent in InputMap.action_get_events(action):
		if keyboard and ev is InputEventKey:
			InputMap.action_erase_event(action, ev)
		elif not keyboard and (ev is InputEventJoypadButton or ev is InputEventJoypadMotion):
			InputMap.action_erase_event(action, ev)
	var conflict := ""
	var signature := _signature(new_event)
	for other: String in CONTROLS.ACTIONS:
		if other == action:
			continue
		for ev: InputEvent in InputMap.action_get_events(other):
			if _signature(ev) == signature:
				InputMap.action_erase_event(other, ev)
				var other_names: Array = ACTION_NAMES.get(other, [other, other])
				conflict = str(other_names[1] if thai else other_names[0])
				break
	InputMap.action_add_event(action, new_event)
	CONTROLS.persist_bindings()
	var names: Array = ACTION_NAMES.get(action, [action, action])
	status_label.text = str(names[1] if thai else names[0]) + " <- " + _event_label(new_event)
	if not conflict.is_empty():
		status_label.text += _t("  ·  cleared from ", "  ·  เคลียร์จาก ") + conflict
	_rebuild_rows()

func _signature(ev: InputEvent) -> String:
	if ev is InputEventKey:
		return "key:" + str(ev.physical_keycode)
	if ev is InputEventJoypadButton:
		return "pad:" + str(ev.button_index)
	if ev is InputEventJoypadMotion:
		return "axis:" + str(ev.axis) + ":" + str(signi(ev.axis_value))
	return "?"

func _event_label(ev: InputEvent) -> String:
	if ev is InputEventKey:
		return OS.get_keycode_string(ev.physical_keycode)
	if ev is InputEventJoypadButton:
		return _pad_name(ev.button_index)
	if ev is InputEventJoypadMotion:
		return _axis_name(ev.axis, ev.axis_value)
	return "?"

func _on_reset_one(action: String) -> void:
	CONTROLS.reset_action(action)
	CONTROLS.persist_bindings()
	_rebuild_rows()
	status_label.text = _t("Reset to default.", "คืนค่าเริ่มต้นแล้ว")

func _on_reset_all() -> void:
	CONTROLS.reset_all()
	CONTROLS.persist_bindings()
	_rebuild_rows()
	status_label.text = _t("All controls reset to defaults.", "คืนค่าการควบคุมทั้งหมด")

func _build_analog(parent: VBoxContainer) -> void:
	var head := Label.new()
	head.text = _t("Analog and feel", "แอนะล็อกและความรู้สึก")
	head.add_theme_font_size_override("font_size", 18)
	head.add_theme_color_override("font_color", Color("#e8d9b8"))
	parent.add_child(head)
	analog_box = VBoxContainer.new()
	analog_box.add_theme_constant_override("separation", 4)
	parent.add_child(analog_box)
	_slider("move_deadzone", _t("Move stick deadzone", "เดดโซนสติ๊กเดิน"), 0.05, 0.5)
	_slider("look_deadzone", _t("Look stick deadzone", "เดดโซนสติ๊กมอง"), 0.05, 0.5)
	_slider("look_sensitivity", _t("Camera sensitivity", "ความไวกล้อง"), 0.3, 2.5)
	_slider("trigger_threshold", _t("Trigger activation", "จุดกดทริกเกอร์"), 0.2, 0.9)
	_toggle("invert_x", _t("Invert camera X", "กลับแกน X กล้อง"))
	_toggle("invert_y", _t("Invert camera Y", "กลับแกน Y กล้อง"))
	_toggle("vibration", _t("Vibration", "การสั่น"))
	_slider("vibration_strength", _t("Vibration strength", "แรงสั่น"), 0.2, 1.0)
	# Prompt style: auto detection plus manual override, since browsers often
	# report PlayStation pads as generic or Xbox-compatible devices.
	var row := HBoxContainer.new()
	analog_box.add_child(row)
	var label := Label.new()
	label.text = _t("Button prompt style", "รูปแบบป้ายปุ่ม")
	label.custom_minimum_size.x = 190
	label.add_theme_font_size_override("font_size", 14)
	label.add_theme_color_override("font_color", Color("#cfe0d8"))
	row.add_child(label)
	var cycler := Button.new()
	var styles := ["auto", "xbox", "ps", "generic"]
	var labels := {"auto": _t("Auto-detect", "อัตโนมัติ"), "xbox": "Xbox", "ps": "PlayStation", "generic": _t("Generic", "ทั่วไป")}
	cycler.text = str(labels.get(str(settings.get("prompt_style", "auto")), "Auto"))
	cycler.pressed.connect(func():
		var cur := styles.find(str(settings.get("prompt_style", "auto")))
		var next: String = str(styles[(cur + 1) % styles.size()])
		settings["prompt_style"] = next
		cycler.text = str(labels.get(next, next))
		CONTROLS.save_settings(settings)
		_rebuild_rows())
	row.add_child(cycler)

func _slider(key: String, label_text: String, lo: float, hi: float) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	analog_box.add_child(row)
	var label := Label.new()
	label.text = label_text
	label.custom_minimum_size.x = 190
	label.add_theme_font_size_override("font_size", 14)
	label.add_theme_color_override("font_color", Color("#cfe0d8"))
	row.add_child(label)
	var slider := HSlider.new()
	slider.min_value = lo
	slider.max_value = hi
	slider.step = 0.01
	slider.value = float(settings.get(key, CONTROLS.DEFAULTS[key]))
	slider.custom_minimum_size.x = 200
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(slider)
	var value_label := Label.new()
	value_label.text = "%.2f" % slider.value
	value_label.custom_minimum_size.x = 44
	value_label.add_theme_color_override("font_color", Color("#cfe0d8"))
	row.add_child(value_label)
	slider.value_changed.connect(func(v: float):
		value_label.text = "%.2f" % v
		settings[key] = v
		CONTROLS.save_settings(settings))

func _toggle(key: String, label_text: String) -> void:
	var row := HBoxContainer.new()
	analog_box.add_child(row)
	var check := CheckBox.new()
	check.text = label_text
	check.button_pressed = bool(settings.get(key, CONTROLS.DEFAULTS[key]))
	row.add_child(check)
	check.toggled.connect(func(on: bool):
		settings[key] = on
		CONTROLS.save_settings(settings))
