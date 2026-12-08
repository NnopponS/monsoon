extends CanvasLayer
## First-night field tutorial. The controller only reacts to real movement,
## looking, dodges, completed interactions, pulses and objective arrival; it
## never advances itself on a timer. The card is visual-only and never consumes
## gameplay input.

signal step_completed(id: String)
signal step_changed(id: String, index: int)
signal finished(reason: String)

const THAI_FONT := preload("res://assets/NotoSansThai-Regular.ttf")
const SAVE_VERSION := 1
const STEP_ORDER := ["look", "move", "dodge", "interact", "pulse", "route"]
const STEP_COPY := {
	"look": ["มองรอบตัว", "Look around"],
	"move": ["เดิน", "Move"],
	"dodge": ["พุ่งหลบ", "Dodge"],
	"interact": ["สำรวจ", "Investigate"],
	"pulse": ["อุปกรณ์และคลื่น", "Equipment pulse"],
	"route": ["ตามเส้นทาง", "Follow the route"],
}
const LOOK_GOAL := 0.55
const LOOK_LIMIT := 8.0
const MOVE_GOAL := 3.8
const MOVE_LIMIT := 40.0
const SKIP_SECONDS := 1.20
const ACTIVE_TIME_TARGET := 170.0
const OBSERVE_MOVE_LIMIT := 4.0
const OBSERVE_LOOK_LIMIT := 1.2
const INK := Color("#101d24")
const PAPER := Color("#fff1d5")
const MIST := Color("#b6ceca")
const GOLD := Color("#ffce7d")
const SEA := Color("#70ddd0")
const PAD_XBOX := {
	JOY_BUTTON_A: "A", JOY_BUTTON_B: "B", JOY_BUTTON_X: "X", JOY_BUTTON_Y: "Y",
	JOY_BUTTON_LEFT_SHOULDER: "LB", JOY_BUTTON_RIGHT_SHOULDER: "RB",
	JOY_BUTTON_BACK: "View", JOY_BUTTON_START: "Menu",
	JOY_BUTTON_LEFT_STICK: "L3", JOY_BUTTON_RIGHT_STICK: "R3",
}
const PAD_PS := {
	JOY_BUTTON_A: "Cross", JOY_BUTTON_B: "Circle", JOY_BUTTON_X: "Square", JOY_BUTTON_Y: "Triangle",
	JOY_BUTTON_LEFT_SHOULDER: "L1", JOY_BUTTON_RIGHT_SHOULDER: "R1",
	JOY_BUTTON_BACK: "Create", JOY_BUTTON_START: "Options",
	JOY_BUTTON_LEFT_STICK: "L3", JOY_BUTTON_RIGHT_STICK: "R3",
}
const PAD_GENERIC := {
	JOY_BUTTON_A: "bottom face button", JOY_BUTTON_B: "right face button",
	JOY_BUTTON_X: "left face button", JOY_BUTTON_Y: "top face button",
	JOY_BUTTON_LEFT_SHOULDER: "left shoulder", JOY_BUTTON_RIGHT_SHOULDER: "right shoulder",
	JOY_BUTTON_BACK: "left menu button", JOY_BUTTON_START: "right menu button",
	JOY_BUTTON_LEFT_STICK: "left stick click", JOY_BUTTON_RIGHT_STICK: "right stick click",
}

var lang := "th"
var prompt_style := "keyboard"
var status := "idle"
var step_index := 0
var look_total := 0.0
var move_total := 0.0
var dodge_count := 0
var interact_count := 0
var pulse_count := 0
var objective_reached := false
var active_elapsed := 0.0
var observed: Node3D

var root_control: Control
var card: PanelContainer
var title_label: Label
var body_label: Label
var progress_label: Label
var skip_label: Label
var skip_bar: ProgressBar
var ui_font: Font

var _observe_ready := false
var _last_position := Vector3.ZERO
var _last_yaw := 0.0
var _last_pitch := 0.0
var _skip_keyboard := false
var _skip_touch := false
var _skip_touch_index := -1
var _skip_pad: Dictionary = {}
var _skip_hold := 0.0

static func _finite_number(value: Variant, fallback: float) -> float:
	if (value is float or value is int) and is_finite(float(value)):
		return float(value)
	return fallback

static func sanitize(data: Variant) -> Dictionary:
	# Null/non-dictionary data means "not present" rather than "start now", so
	# old expedition saves do not gain a tutorial retroactively. A present but
	# damaged dictionary falls back to a fresh active state; valid terminal
	# states are always preserved, even when the version field is damaged.
	var clean := {
		"version": SAVE_VERSION,
		"status": "active",
		"step": 0,
		"look": 0.0,
		"move": 0.0,
		"dodges": 0,
		"interactions": 0,
		"pulses": 0,
		"objective": false,
		"elapsed": 0.0,
	}
	if data == null or not (data is Dictionary):
		clean["status"] = "idle"
		return clean
	var state := str(data.get("status", "active"))
	if state not in ["idle", "active", "done", "skipped"]:
		state = "active"
	clean["status"] = state
	var version_value: Variant = data.get("version", SAVE_VERSION)
	var version_ok := (version_value is int or version_value is float) and is_finite(float(version_value)) and int(version_value) == SAVE_VERSION
	if not version_ok:
		return clean
	var highest_step := STEP_ORDER.size() if state in ["done", "skipped"] else STEP_ORDER.size() - 1
	clean["step"] = clampi(int(_finite_number(data.get("step", 0), 0.0)), 0, highest_step)
	clean["look"] = clampf(_finite_number(data.get("look", 0.0), 0.0), 0.0, LOOK_LIMIT)
	clean["move"] = clampf(_finite_number(data.get("move", 0.0), 0.0), 0.0, MOVE_LIMIT)
	clean["dodges"] = clampi(int(_finite_number(data.get("dodges", 0), 0.0)), 0, 99)
	clean["interactions"] = clampi(int(_finite_number(data.get("interactions", 0), 0.0)), 0, 99)
	clean["pulses"] = clampi(int(_finite_number(data.get("pulses", 0), 0.0)), 0, 99)
	var reached: Variant = data.get("objective", false)
	clean["objective"] = reached if reached is bool else false
	clean["elapsed"] = clampf(_finite_number(data.get("elapsed", 0.0), 0.0), 0.0, 36000.0)
	return clean

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	# Above the field HUD but below sound captions (captions.gd uses layer 31).
	layer = 30
	visible = false
	root_control = Control.new()
	root_control.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_control.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(root_control)
	var composite := FontVariation.new()
	composite.base_font = ThemeDB.fallback_font
	composite.fallbacks = [THAI_FONT]
	ui_font = composite
	card = PanelContainer.new()
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var plate := StyleBoxFlat.new()
	plate.bg_color = Color("#0d2024d9")
	plate.border_color = Color("#b2c7bf88")
	plate.set_border_width_all(1)
	plate.set_corner_radius_all(3)
	plate.content_margin_left = 12
	plate.content_margin_right = 12
	plate.content_margin_top = 8
	plate.content_margin_bottom = 8
	card.add_theme_stylebox_override("panel", plate)
	root_control.add_child(card)
	var lines := VBoxContainer.new()
	lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lines.add_theme_constant_override("separation", 4)
	card.add_child(lines)
	title_label = _make_label("", 14, GOLD)
	lines.add_child(title_label)
	body_label = _make_label("", 16, PAPER, true)
	body_label.accessibility_live = AccessibilityServer.LIVE_POLITE
	lines.add_child(body_label)
	progress_label = _make_label("", 13, SEA)
	lines.add_child(progress_label)
	var skip_row := HBoxContainer.new()
	skip_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	skip_row.add_theme_constant_override("separation", 8)
	lines.add_child(skip_row)
	skip_label = _make_label("", 12, MIST)
	skip_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	skip_row.add_child(skip_label)
	skip_bar = ProgressBar.new()
	skip_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	skip_bar.show_percentage = false
	skip_bar.min_value = 0.0
	skip_bar.max_value = 1.0
	skip_bar.custom_minimum_size = Vector2(68, 4)
	skip_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var trough := StyleBoxFlat.new()
	trough.bg_color = Color("#0d1f23dd")
	trough.border_color = Color("#c6d2cd66")
	trough.set_border_width_all(1)
	trough.set_corner_radius_all(2)
	var fill := StyleBoxFlat.new()
	fill.bg_color = GOLD
	fill.set_corner_radius_all(2)
	skip_bar.add_theme_stylebox_override("background", trough)
	skip_bar.add_theme_stylebox_override("fill", fill)
	skip_row.add_child(skip_bar)
	root_control.resized.connect(_layout_card)
	_layout_card()
	_render()

func _make_label(text: String, points: int, color: Color, wrap: bool = false) -> Label:
	var label := Label.new()
	label.text = text
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", points)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", INK)
	label.add_theme_constant_override("outline_size", 4)
	if ui_font:
		label.add_theme_font_override("font", ui_font)
	if wrap:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label

func _layout_card() -> void:
	if not is_instance_valid(root_control) or not is_instance_valid(card):
		return
	var narrow := root_control.size.x < 640.0 or root_control.size.x / maxf(1.0, root_control.size.y) < 1.18
	var width := minf(560.0, maxf(300.0, root_control.size.x - 32.0))
	var height := 132.0 if narrow else 108.0
	card.anchor_left = 0.5
	card.anchor_right = 0.5
	card.anchor_top = 0.66 if narrow else 0.68
	card.anchor_bottom = card.anchor_top
	card.offset_left = -width * 0.5
	card.offset_right = width * 0.5
	card.offset_top = 0.0
	card.offset_bottom = height

## Attach the local player. install() uses the existing dashed signal and polls
## yaw/pitch/position deltas, so production wiring does not need extra player.gd
## signals. The public notify methods remain available for tests or custom rigs.
func install(body: Node3D) -> void:
	var callback := Callable(self, "notify_dodged")
	if is_instance_valid(observed) and observed.has_signal("dashed") and observed.is_connected("dashed", callback):
		observed.disconnect("dashed", callback)
	observed = body
	if is_instance_valid(observed) and observed.has_signal("dashed") and not observed.is_connected("dashed", callback):
		observed.connect("dashed", callback)
	_sync_observer()

func set_language(value: String) -> void:
	var next := value if value in ["th", "en"] else "th"
	if next == lang:
		return
	lang = next
	_render()

func set_prompt_style(style: String) -> void:
	var next := style if style in ["keyboard", "xbox", "ps", "generic", "touch"] else "keyboard"
	# Render even when the device style is unchanged: the controls screen can
	# rebind keys underneath us while keyboard/xbox/ps selection stays the same.
	prompt_style = next
	_render()

func begin() -> void:
	status = "active"
	step_index = 0
	look_total = 0.0
	move_total = 0.0
	dodge_count = 0
	interact_count = 0
	pulse_count = 0
	objective_reached = false
	active_elapsed = 0.0
	_clear_skip_input()
	_sync_observer()
	_render()

func serialize() -> Dictionary:
	return {
		"version": SAVE_VERSION,
		"status": status,
		"step": step_index,
		"look": look_total,
		"move": move_total,
		"dodges": dodge_count,
		"interactions": interact_count,
		"pulses": pulse_count,
		"objective": objective_reached,
		"elapsed": active_elapsed,
	}

func restore(data: Variant) -> void:
	var clean := sanitize(data)
	status = str(clean["status"])
	step_index = int(clean["step"])
	look_total = float(clean["look"])
	move_total = float(clean["move"])
	dodge_count = int(clean["dodges"])
	interact_count = int(clean["interactions"])
	pulse_count = int(clean["pulses"])
	objective_reached = bool(clean["objective"])
	active_elapsed = float(clean["elapsed"])
	_clear_skip_input()
	_sync_observer()
	if status == "active":
		_drain_ready_steps()
	_render()

func is_active() -> bool:
	return status == "active"

func is_finished() -> bool:
	return status in ["done", "skipped"]

func current_step() -> String:
	if status != "active" or step_index < 0 or step_index >= STEP_ORDER.size():
		return ""
	return str(STEP_ORDER[step_index])

## Positive yaw/pitch delta in radians. Small deltas accumulate across frames.
func notify_looked(delta: float) -> void:
	if status != "active" or not is_finite(delta):
		return
	var amount := clampf(delta, 0.0, 1.5)
	if amount <= 0.0:
		return
	look_total = minf(LOOK_LIMIT, look_total + amount)
	_drain_ready_steps()

## Positive horizontal distance in metres. Small deltas accumulate across frames.
func notify_moved(delta: float) -> void:
	if status != "active" or not is_finite(delta):
		return
	var amount := clampf(delta, 0.0, 10.0)
	if amount <= 0.0:
		return
	move_total = minf(MOVE_LIMIT, move_total + amount)
	_drain_ready_steps()

func notify_dodged() -> void:
	if status != "active":
		return
	dodge_count = mini(99, dodge_count + 1)
	_drain_ready_steps()

## Call only after a non-empty focused interaction is accepted, not on a bare key press.
func notify_interacted() -> void:
	if status != "active":
		return
	interact_count = mini(99, interact_count + 1)
	_drain_ready_steps()

## Call only after the pulse passes gameplay validation and is actually fired.
func notify_pulse() -> void:
	if status != "active":
		return
	pulse_count = mini(99, pulse_count + 1)
	_drain_ready_steps()

func notify_objective_reached() -> void:
	if status != "active":
		return
	objective_reached = true
	# On the final card this is the ordinary route-step completion. Anywhere
	# earlier it is the explicit navigation auto-complete required for explorers.
	if current_step() == "route":
		_drain_ready_steps()
	else:
		_finish("objective")

func skip() -> void:
	if status != "active":
		return
	status = "skipped"
	_clear_skip_input()
	visible = false
	finished.emit("skipped")

func _finish(reason: String) -> void:
	if status != "active":
		return
	status = "done"
	_clear_skip_input()
	visible = false
	finished.emit(reason)

func _step_satisfied(id: String) -> bool:
	match id:
		"look":
			return look_total >= LOOK_GOAL - 0.001
		"move":
			return move_total >= MOVE_GOAL - 0.001
		"dodge":
			return dodge_count > 0
		"interact":
			return interact_count > 0
		"pulse":
			return pulse_count > 0
		"route":
			return objective_reached
	return false

func _drain_ready_steps() -> void:
	while status == "active" and step_index < STEP_ORDER.size() and _step_satisfied(str(STEP_ORDER[step_index])):
		var done_id := str(STEP_ORDER[step_index])
		step_completed.emit(done_id)
		step_index += 1
		if step_index < STEP_ORDER.size():
			step_changed.emit(str(STEP_ORDER[step_index]), step_index)
	if status != "active":
		return
	if step_index >= STEP_ORDER.size():
		_finish("steps")
	else:
		_render()

func _t(thai: String, english: String) -> String:
	# main.gd uses t(thai, english); keep that ordering here. hud.gd's private
	# helper has the inverse parameter order, so copying its signature would be wrong.
	return thai if lang == "th" else english

func _using_pad() -> bool:
	return prompt_style in ["xbox", "ps", "generic"]

func _keyboard_binding(action: String, fallback: String) -> String:
	for event: InputEvent in InputMap.action_get_events(action):
		if event is InputEventKey:
			var code := int(event.physical_keycode) if int(event.physical_keycode) != 0 else int(event.keycode)
			var name := OS.get_keycode_string(code)
			if not name.is_empty():
				return name
	return fallback

func _movement_keys() -> String:
	var keys: Array[String] = []
	for action: String in ["move_forward", "move_left", "move_back", "move_right"]:
		var key := _keyboard_binding(action, "")
		if not key.is_empty() and key not in keys:
			keys.append(key)
	return "/".join(keys) if not keys.is_empty() else "W/A/S/D"

func _pad_button(action: String, fallback_button: int) -> String:
	var button := fallback_button
	for event: InputEvent in InputMap.action_get_events(action):
		if event is InputEventJoypadButton:
			button = event.button_index
			break
	var names: Dictionary = PAD_PS if prompt_style == "ps" else (PAD_GENERIC if prompt_style == "generic" else PAD_XBOX)
	return str(names.get(button, "pad button " + str(button)))

func _prompt_for(step: String) -> String:
	if prompt_style == "touch":
		match step:
			"look":
				return _t("แผ่นสัมผัสขวา", "the right touch area")
			"move", "route":
				return _t("แผ่นสัมผัสซ้าย", "the left touch area")
			"dodge":
				return _t("ปุ่มพุ่ง", "the Dash button")
			"interact":
				return _t("ปุ่มสำรวจ", "the Interact button")
			"pulse":
				return _t("ปุ่มคลื่น", "the Pulse button")
	elif _using_pad():
		match step:
			"look":
				return _t("สติ๊กขวา", "the right stick")
			"move", "route":
				return _t("สติ๊กซ้าย", "the left stick")
			"dodge":
				return _pad_button("dodge", JOY_BUTTON_B)
			"interact":
				return _pad_button("interact", JOY_BUTTON_X)
			"pulse":
				var button := _pad_button("pulse", JOY_BUTTON_RIGHT_SHOULDER)
				var trigger := "R2" if prompt_style == "ps" else ("right trigger" if prompt_style == "generic" else "RT")
				return button + " / " + trigger
	else:
		match step:
			"look":
				return _t("เมาส์", "the mouse")
			"move", "route":
				return _movement_keys()
			"dodge":
				return _keyboard_binding("dodge", "Shift")
			"interact":
				return _keyboard_binding("interact", "E")
			"pulse":
				return _keyboard_binding("pulse", "F") + _t(" หรือคลิกซ้าย", " or left-click")
	return step

func _guide_prompt() -> String:
	if prompt_style == "touch":
		return _t("ปุ่มเข็มทิศ", "the guide button")
	if _using_pad():
		return "D-pad up"
	return "G"

func _body_for(step: String) -> String:
	var line := ""
	match step:
		"look":
			line = _t("เลื่อน%sเพื่อมองรอบศาลาริมทาง หันไปทางแสงไฟและถนนกลางหมู่บ้าน", "Move %s to look around the roadside shelter. Turn toward the lamps and the village street.")
		"move":
			line = _t("เดินด้วย %s ตามถนนไปสองสามก้าว", "Walk with %s, following the street for a few steps.")
		"dodge":
			line = _t("กด %s เพื่อพุ่งหลบ ใช้หลบเงาหรือเร่งการเดินทาง", "Press %s to dodge. Use it to evade echoes or hurry across open ground.")
		"interact":
			line = _t("เข้าใกล้สัญลักษณ์ หลักฐาน หรือผู้คน แล้วกด %s เพื่อสำรวจ", "Move close to a marker, clue, or villager, then press %s to investigate.")
		"pulse":
			line = _t("กด %s เพื่อปล่อยคลื่นจากอุปกรณ์ที่ใส่อยู่ คลื่นใช้พลังงานและต่อต้านเงา", "Press %s to emit a pulse from the equipped tool. Pulses spend signal charge and repel echoes.")
		"route":
			line = _t("ใช้ %s เดินตามเครื่องหมายทองเหลืองไปยังจุดสัญญาณแรก ถ้าเส้นทางหาย กด %s", "Use %s to follow the brass chevrons to the first signal site. If the trail disappears, press %s.")
			return line % [_prompt_for(step), _guide_prompt()]
	return line % [_prompt_for(step)]

func _progress_for(step: String) -> String:
	if step == "look":
		var amount := roundi(clampf(look_total / LOOK_GOAL, 0.0, 1.0) * 100.0)
		return _t("มองแล้ว %d%%", "Looked %d%%") % [amount]
	if step == "move":
		return _t("ระยะเดิน %0.1f / %0.1f ม.", "Movement %0.1f / %0.1f m") % [minf(move_total, MOVE_GOAL), MOVE_GOAL]
	return ""

func _skip_prompt() -> String:
	if prompt_style == "touch":
		return _t("แตะการ์ดนี้ค้างเพื่อข้าม", "Touch and hold this card to skip")
	var key := "X"
	if prompt_style in ["xbox", "ps"]:
		key = "R3"
	elif prompt_style == "generic":
		key = "right stick click"
	return _t("กด %s ค้างเพื่อข้าม", "Hold %s to skip") % [key]

func _render() -> void:
	if not is_instance_valid(card):
		return
	var show := status == "active" and _gameplay_active() and not current_step().is_empty()
	visible = show
	if status != "active" or current_step().is_empty():
		return
	var id := current_step()
	var copy: Array = STEP_COPY.get(id, [id, id])
	title_label.text = "%d/%d · %s" % [step_index + 1, STEP_ORDER.size(), _t(str(copy[0]), str(copy[1]))]
	body_label.text = _body_for(id)
	progress_label.text = _progress_for(id)
	progress_label.visible = not progress_label.text.is_empty()
	skip_label.text = _skip_prompt()
	skip_bar.value = clampf(_skip_hold / SKIP_SECONDS, 0.0, 1.0)

func _gameplay_active() -> bool:
	if not is_instance_valid(observed):
		return true
	var value: Variant = observed.get("active")
	return true if value == null else bool(value)

func _sync_observer() -> void:
	_observe_ready = is_instance_valid(observed)
	if not _observe_ready:
		return
	_last_position = observed.global_position
	_last_yaw = _finite_number(observed.get("yaw"), 0.0)
	_last_pitch = _finite_number(observed.get("pitch"), 0.0)

func _observe_player() -> void:
	if not _observe_ready or not is_instance_valid(observed):
		return
	var position_now := observed.global_position
	var yaw_now := _finite_number(observed.get("yaw"), _last_yaw)
	var pitch_now := _finite_number(observed.get("pitch"), _last_pitch)
	var travel := position_now - _last_position
	travel.y = 0.0
	var distance := travel.length()
	# Large discontinuities are teleports/loads rather than walking. Small real
	# steps and dodge movement count; the endpoint is always re-anchored.
	if distance > 0.0001 and distance < OBSERVE_MOVE_LIMIT:
		notify_moved(distance)
	var turned := absf(yaw_now - _last_yaw) + absf(pitch_now - _last_pitch)
	if turned > 0.0001 and turned < OBSERVE_LOOK_LIMIT:
		notify_looked(turned)
	_last_position = position_now
	_last_yaw = yaw_now
	_last_pitch = pitch_now

func _clear_skip_input() -> void:
	_skip_keyboard = false
	_skip_touch = false
	_skip_touch_index = -1
	_skip_pad.clear()
	_skip_hold = 0.0
	if is_instance_valid(skip_bar):
		skip_bar.value = 0.0

func _skip_pressed() -> bool:
	if _skip_keyboard or _skip_touch:
		return true
	for held: Variant in _skip_pad.values():
		if bool(held):
			return true
	return false

func _input(event: InputEvent) -> void:
	# Releases are tracked even when play is inactive, preventing a held skip
	# input from sticking across a pause or cinematic.
	if event is InputEventKey and (int(event.physical_keycode) == KEY_X or int(event.keycode) == KEY_X) and not event.echo:
		_skip_keyboard = event.pressed
		if not event.pressed:
			return
	elif event is InputEventJoypadButton and int(event.button_index) == JOY_BUTTON_RIGHT_STICK:
		_skip_pad[event.device] = event.pressed
		if not event.pressed:
			return
	elif event is InputEventScreenTouch:
		if not event.pressed and int(event.index) == _skip_touch_index:
			_skip_touch = false
			_skip_touch_index = -1
			return
	if status != "active" or not _gameplay_active():
		return
	if event is InputEventScreenTouch:
		if event.pressed and visible and is_instance_valid(card) and card.get_global_rect().has_point(event.position):
			_skip_touch = true
			_skip_touch_index = int(event.index)

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_clear_skip_input()

func _process(dt: float) -> void:
	if status != "active":
		if visible:
			visible = false
		return
	var playing := _gameplay_active()
	if visible != playing:
		visible = playing
	if not playing:
		_skip_hold = 0.0
		return
	active_elapsed = minf(36000.0, active_elapsed + maxf(0.0, dt))
	_observe_player()
	if status != "active":
		return
	if _skip_pressed():
		_skip_hold = minf(SKIP_SECONDS, _skip_hold + dt)
	else:
		_skip_hold = maxf(0.0, _skip_hold - dt * 3.0)
	if is_instance_valid(skip_bar):
		skip_bar.value = clampf(_skip_hold / SKIP_SECONDS, 0.0, 1.0)
	if _skip_hold >= SKIP_SECONDS:
		skip()
