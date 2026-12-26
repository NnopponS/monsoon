class_name TouchControls
extends CanvasLayer
## Playable mobile touchscreen controls + interactive in-game Button Layout Editor.
## Features virtual analog joystick, action/combat/tool/utility buttons, 3 presets
## (Default / Lefty / Compact), drag-to-reposition, resize, opacity, optional hide/show,
## and ConfigFile persistence.

const INK := Color("#172627")
const DEEP := Color("#0e1819")
const TEAL := Color("#316360")
const OXIDE := Color("#9c4831")
const BRASS := Color("#d79841")
const PAPER := Color("#e0cba0")
const IVORY := Color("#f5ecd4")
const MIST := Color("#7ba8b0")

const CONTROL_META: Array[Dictionary] = [
	{"id": "joystick", "th": "จอยเดิน", "en": "Move Stick", "short_th": "", "short_en": "", "size": Vector2(136, 136), "required": true, "kind": "stick"},
	{"id": "interact", "th": "สำรวจ / ยืนยัน", "en": "Interact", "short_th": "สำรวจ", "short_en": "USE", "size": Vector2(82, 82), "required": true, "kind": "button"},
	{"id": "strike", "th": "ฟาด / ตีระฆัง", "en": "Strike / Bell", "short_th": "ฟาด", "short_en": "HIT", "size": Vector2(72, 72), "required": false, "kind": "button"},
	{"id": "brace", "th": "ยันตัว / วางยันต์", "en": "Brace / Ward", "short_th": "ยัน", "short_en": "WARD", "size": Vector2(68, 68), "required": false, "kind": "button"},
	{"id": "tool", "th": "ใช้อุปกรณ์", "en": "Use Tool", "short_th": "ใช้", "short_en": "TOOL", "size": Vector2(68, 68), "required": false, "kind": "button"},
	{"id": "tool_cycle", "th": "สลับอุปกรณ์", "en": "Next Tool", "short_th": "สลับ", "short_en": "NEXT", "size": Vector2(54, 54), "required": false, "kind": "button"},
	{"id": "sprint", "th": "วิ่ง (สลับเปิด/ปิด)", "en": "Sprint Toggle", "short_th": "วิ่ง", "short_en": "RUN", "size": Vector2(60, 60), "required": false, "kind": "button"},
	{"id": "flare", "th": "ยิงพลุ", "en": "Flare", "short_th": "พลุ", "short_en": "FLARE", "size": Vector2(56, 56), "required": false, "kind": "button"},
	{"id": "heal", "th": "รักษา", "en": "Heal", "short_th": "ยา", "short_en": "HEAL", "size": Vector2(56, 56), "required": false, "kind": "button"},
	{"id": "evade", "th": "กลิ้งหลบ", "en": "Evade", "short_th": "หลบ", "short_en": "DODGE", "size": Vector2(56, 56), "required": false, "kind": "button"},
	{"id": "weapon_cycle", "th": "สลับอาวุธ", "en": "Cycle Weapon", "short_th": "อาวุธ", "short_en": "WEAP", "size": Vector2(52, 52), "required": false, "kind": "button"},
	{"id": "quick_turn", "th": "หันหลัง 180°", "en": "Quick Turn 180°", "short_th": "180°", "short_en": "180°", "size": Vector2(50, 50), "required": false, "kind": "button"},
	{"id": "wheel", "th": "วงล้อทีม", "en": "Command Wheel", "short_th": "ทีม", "short_en": "CMD", "size": Vector2(56, 56), "required": false, "kind": "button"},
	{"id": "dossier", "th": "แฟ้ม/แผนที่", "en": "Map / Dossier", "short_th": "แฟ้ม", "short_en": "MAP", "size": Vector2(56, 56), "required": false, "kind": "button"},
	{"id": "pause", "th": "พักเกม", "en": "Pause", "short_th": "II", "short_en": "II", "size": Vector2(52, 52), "required": true, "kind": "button"},
]

var host = null
var touch_mode: String = "auto"  # "auto" | "on" | "off"
var edit_mode: bool = false
var selected_id: String = "interact"
var layout: Dictionary = {}

var _touch_seen: bool = false
var _backup_layout: Dictionary = {}
var _return_page: String = ""

var _stick_finger: int = -1
var _stick_mouse_active: bool = false
var _stick_vec: Vector2 = Vector2.ZERO
var _btn_fingers: Dictionary = {}  # finger_idx -> control_id
var _pressed_ids: Dictionary = {}  # control_id -> true
var _strike_finger: int = -1
var _strike_mouse_hold: bool = false
var _strike_hold_t: float = 0.0
var _stick_edge_latched: bool = false
var _strike_charge_pulsed: bool = false
var _drag_finger: int = -1
var _drag_mouse: bool = false

var _font_display: Font
var _font_body: Font
var _font_mono: Font

var _root := Control.new()
var _canvas := Control.new()
var _toolbar := PanelContainer.new()
var _tb_title := Label.new()
var _tb_stats := Label.new()
var _tb_vis_btn := Button.new()
var _tb_focus_btn: Button = null


func _init() -> void:
	layout = preset_layout("default")


func setup(game) -> void:
	host = game
	layer = 13
	_font_display = _load_font("res://assets/fonts/Norasi-Bold.ttf")
	_font_body = _load_font("res://assets/fonts/Laksaman.ttf")
	_font_mono = _load_font("res://assets/fonts/TlwgTypewriter.ttf")

	add_child(_root)
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE

	_canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.draw.connect(_draw_canvas)
	_root.add_child(_canvas)

	_build_toolbar()
	get_viewport().size_changed.connect(_position_toolbar)


func _load_font(path: String) -> Font:
	if ResourceLoader.exists(path):
		return load(path)
	return load("res://assets/fonts/Waree.ttf")


func _box(bg: Color, border: Color, bw: int = 2, pad: int = 8) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(bw)
	s.content_margin_left = pad
	s.content_margin_right = pad
	s.content_margin_top = pad * 0.6
	s.content_margin_bottom = pad * 0.6
	return s


func _style_btn(b: Button, active: bool = false) -> void:
	b.focus_mode = Control.FOCUS_ALL
	b.add_theme_stylebox_override("normal", _box(OXIDE if active else Color(0.11, 0.17, 0.17, 0.96), BRASS if active else Color("#5e6d68"), 2 if active else 1, 6))
	b.add_theme_stylebox_override("hover", _box(TEAL, BRASS, 2, 6))
	b.add_theme_stylebox_override("pressed", _box(OXIDE, IVORY, 2, 6))
	b.add_theme_stylebox_override("focus", _box(Color(0.20, 0.34, 0.32, 0.96), Color("#ffe5a3"), 2, 6))
	b.add_theme_color_override("font_color", IVORY if active else PAPER)
	b.add_theme_font_size_override("font_size", 12)
	b.custom_minimum_size.y = 34


func _build_toolbar() -> void:
	_toolbar.visible = false
	_toolbar.add_theme_stylebox_override("panel", _box(Color(0.08, 0.13, 0.13, 0.94), BRASS, 2, 8))
	_root.add_child(_toolbar)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 5)
	_toolbar.add_child(col)

	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 10)
	col.add_child(hdr)

	_tb_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tb_title.add_theme_font_override("font", _font_display)
	_tb_title.add_theme_font_size_override("font_size", 15)
	_tb_title.add_theme_color_override("font_color", IVORY)
	hdr.add_child(_tb_title)

	_tb_stats.add_theme_font_override("font", _font_mono)
	_tb_stats.add_theme_font_size_override("font_size", 11)
	_tb_stats.add_theme_color_override("font_color", BRASS)
	hdr.add_child(_tb_stats)

	var row1 := HFlowContainer.new()
	row1.add_theme_constant_override("h_separation", 4)
	row1.add_theme_constant_override("v_separation", 4)
	col.add_child(row1)

	var actions := [
		["sz_m", "Size -", "ขนาด -", func(): adjust_scale(-0.10)],
		["sz_p", "Size +", "ขนาด +", func(): adjust_scale(0.10)],
		["al_m", "Alpha -", "ความโปร่ง -", func(): adjust_alpha(-0.10)],
		["al_p", "Alpha +", "ความโปร่ง +", func(): adjust_alpha(0.10)],
		["vis", "Show/Hide", "แสดง/ซ่อน", func(): toggle_selected_visible()],
		["p_def", "Default", "ค่ามาตรฐาน", func(): apply_preset("default")],
		["p_left", "Lefty", "มือซ้าย", func(): apply_preset("lefty")],
		["p_comp", "Compact", "กะทัดรัด", func(): apply_preset("compact")],
		["reset", "Reset", "รีเซ็ต", func(): apply_preset("default")],
		["cancel", "Cancel", "ยกเลิก", func(): close_editor(false)],
		["save", "Save", "บันทึก", func(): close_editor(true)],
	]
	for sp in actions:
		var aid: String = sp[0]
		var b := Button.new()
		b.text = sp[1]
		b.set_meta("en_label", sp[1])
		b.set_meta("th_label", sp[2])
		_style_btn(b, aid == "save")
		var cb: Callable = sp[3]
		b.pressed.connect(cb)
		row1.add_child(b)
		if aid == "vis":
			_tb_vis_btn = b
		if aid == "save":
			_tb_focus_btn = b


static func preset_layout(preset_name: String) -> Dictionary:
	var d := {
		"joystick":   {"nx": 0.13, "ny": 0.77, "scale": 0.95, "alpha": 0.78, "visible": true},
		"sprint":     {"nx": 0.11, "ny": 0.54, "scale": 0.92, "alpha": 0.78, "visible": true},
		"interact":   {"nx": 0.89, "ny": 0.74, "scale": 1.0, "alpha": 0.88, "visible": true},
		"strike":     {"nx": 0.77, "ny": 0.82, "scale": 0.94, "alpha": 0.85, "visible": true},
		"brace":      {"nx": 0.77, "ny": 0.62, "scale": 0.92, "alpha": 0.82, "visible": true},
		"tool":       {"nx": 0.90, "ny": 0.54, "scale": 0.92, "alpha": 0.82, "visible": true},
		"tool_cycle": {"nx": 0.93, "ny": 0.37, "scale": 0.90, "alpha": 0.78, "visible": true},
		"flare":        {"nx": 0.65, "ny": 0.84, "scale": 0.90, "alpha": 0.78, "visible": true},
		"heal":         {"nx": 0.65, "ny": 0.66, "scale": 0.90, "alpha": 0.78, "visible": true},
		"evade":        {"nx": 0.65, "ny": 0.48, "scale": 0.88, "alpha": 0.80, "visible": true},
		"weapon_cycle": {"nx": 0.54, "ny": 0.84, "scale": 0.86, "alpha": 0.78, "visible": true},
		"quick_turn":   {"nx": 0.25, "ny": 0.84, "scale": 0.86, "alpha": 0.78, "visible": true},
		"wheel":        {"nx": 0.77, "ny": 0.11, "scale": 0.88, "alpha": 0.82, "visible": true},
		"dossier":      {"nx": 0.86, "ny": 0.11, "scale": 0.88, "alpha": 0.82, "visible": true},
		"pause":        {"nx": 0.94, "ny": 0.11, "scale": 0.90, "alpha": 0.88, "visible": true},
	}
	if preset_name == "lefty":
		for cid in d:
			d[cid]["nx"] = clampf(1.0 - float(d[cid]["nx"]), 0.05, 0.95)
	elif preset_name == "compact":
		for cid in d:
			d[cid]["scale"] = 0.82
		d["flare"]["visible"] = false
		d["heal"]["visible"] = false
		d["evade"]["visible"] = false
		d["weapon_cycle"]["visible"] = false
		d["quick_turn"]["visible"] = false
	return d


func meta_of(cid: String) -> Dictionary:
	for m in CONTROL_META:
		if str(m["id"]) == cid:
			return m
	return {}


func note_touch() -> void:
	_touch_seen = true
	if host != null and host.get("input_cfg") != null:
		host.input_cfg.phone_haptics_active = true


func cycle_touch_mode() -> String:
	var order: Array[String] = ["auto", "on", "off"]
	touch_mode = order[(order.find(touch_mode) + 1) % order.size()]
	return touch_mode


func should_show_play_hud() -> bool:
	if host == null:
		return false
	if edit_mode:
		return false
	if touch_mode == "off":
		return false
	if touch_mode == "auto":
		var has_touch: bool = DisplayServer.is_touchscreen_available() or OS.has_feature("mobile") or _touch_seen
		if not has_touch:
			return false
	if host.ui.modal or host.canon != null:
		return false
	if host.get("rpg_ui") != null and (host.rpg_ui.dossier_open or host.rpg_ui.wheel_open):
		return false
	if host.get("controls_ui") != null and host.controls_ui.is_open:
		return false
	if host.page in ["cover", "online", "p00", "done"]:
		return false
	if host.inv.stage == "":
		return false
	return true


func is_play_hud_active() -> bool:
	return should_show_play_hud()


func _control_rect(cid: String) -> Rect2:
	var area := _root.get_viewport_rect().size
	var m := meta_of(cid)
	var item: Dictionary = layout.get(cid, {})
	var base: Vector2 = m.get("size", Vector2(60, 60))
	var sc := clampf(float(item.get("scale", 1.0)), 0.65, 1.50)
	# Keep buttons comfortably scaled on very short/narrow phone screens
	var vp_fit := clampf(minf(area.x / 844.0, area.y / 390.0), 0.66, 1.05)
	var sz := base * sc * vp_fit
	var center := Vector2(float(item.get("nx", 0.5)) * area.x, float(item.get("ny", 0.5)) * area.y)
	return Rect2(center - sz * 0.5, sz)


func _hit_test(pos: Vector2, include_hidden: bool = false) -> String:
	for i in range(CONTROL_META.size() - 1, -1, -1):
		var cid := str(CONTROL_META[i]["id"])
		var item: Dictionary = layout.get(cid, {})
		if not include_hidden and not bool(item.get("visible", true)):
			continue
		var r := _control_rect(cid)
		var c := r.get_center()
		var rad := maxf(r.size.x, r.size.y) * 0.54
		if pos.distance_to(c) <= rad:
			return cid
	return ""


func _process(dt: float) -> void:
	if host == null:
		return
	var play_vis := should_show_play_hud()
	if host.get("input_cfg") != null and (_touch_seen or play_vis):
		host.input_cfg.phone_haptics_active = true
	_canvas.visible = edit_mode or play_vis
	_toolbar.visible = edit_mode
	if host.p != null:
		host.p.external_touch_pad = play_vis
	if play_vis:
		if host.ui != null:
			host.ui.pause_button.visible = false
		if _strike_finger != -1 or _strike_mouse_hold:
			_strike_hold_t = minf(1.2, _strike_hold_t + dt)
			host.melee_charging = true
			host.melee_charge_t = _strike_hold_t
			if _strike_hold_t >= 0.32 and not _strike_charge_pulsed:
				_strike_charge_pulsed = true
				if host.get("input_cfg") != null:
					host.input_cfg.rumble(0.32, 0.48, 0.10, 1)
	elif not edit_mode:
		_release_play_touches()
	if edit_mode or play_vis:
		_canvas.queue_redraw()


func _release_play_touches() -> void:
	if _stick_finger != -1 or _stick_mouse_active or not _pressed_ids.is_empty() or _strike_finger != -1 or _strike_mouse_hold:
		_stick_finger = -1
		_stick_mouse_active = false
		_stick_vec = Vector2.ZERO
		_stick_edge_latched = false
		_strike_finger = -1
		_strike_mouse_hold = false
		_strike_hold_t = 0.0
		_strike_charge_pulsed = false
		_btn_fingers.clear()
		_pressed_ids.clear()
		if host != null:
			host.melee_charging = false
			host.melee_charge_t = 0.0
			if host.p != null:
				host.p.stick = Vector2.ZERO


func trigger_action(cid: String) -> void:
	if host == null:
		return
	match cid:
		"interact":
			if host.page == "shutter":
				host.act("lift")
			elif host.page == "canon":
				host.act("canon_next")
			else:
				host.interact()
		"strike":
			if host.inv.stage == "fight":
				host.combat_action("bell")
			else:
				host.try_melee_swing()
		"brace":
			if host.inv.stage == "fight":
				host.combat_action("guard")
			else:
				host.try_place_ward()
		"tool":
			if host.rpg != null:
				host.rpg.use_active_tool(host)
				if host.rpg_ui != null:
					host.rpg_ui.refresh_hud()
		"tool_cycle":
			if host.rpg != null:
				var order := ["tape", "bell", "lantern", "thread"]
				var idx := order.find(host.rpg.active_tool)
				host.rpg.select_tool(order[(idx + 1) % order.size()], host)
				if host.rpg_ui != null:
					host.rpg_ui.refresh_hud()
		"sprint":
			if host.p != null:
				host.p.touch_sprint = not host.p.touch_sprint
		"flare":
			host.try_fire_flare()
		"heal":
			host.try_heal()
		"evade":
			if host.p != null:
				host.p.try_evade(host.p.stick)
		"weapon_cycle":
			host.cycle_weapon(1)
		"quick_turn":
			if host.p != null:
				host.p.start_quick_turn()
		"wheel":
			if host.rpg_ui != null:
				host.rpg_ui.toggle_command_wheel()
		"dossier":
			if host.rpg_ui != null:
				host.rpg_ui.open_dossier("map")
		"pause":
			host.request_pause()


# ---------- Layout Editor API ----------
func open_editor(return_sheet: String = "") -> void:
	if host == null:
		return
	_return_page = return_sheet
	_backup_layout = layout.duplicate(true)
	_release_play_touches()
	edit_mode = true
	selected_id = "interact"
	_drag_finger = -1
	_drag_mouse = false
	host.p.locked = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	host.ui.frame.hide()
	_canvas.visible = true
	_toolbar.visible = true
	_refresh_toolbar()
	_position_toolbar()
	if is_instance_valid(_tb_focus_btn):
		_focus_later.call_deferred(_tb_focus_btn)


func _focus_later(b: Button) -> void:
	if is_instance_valid(b) and b.is_inside_tree() and b.is_visible_in_tree() and edit_mode:
		b.grab_focus()


func close_editor(save_changes: bool) -> void:
	if not edit_mode:
		return
	if not save_changes and not _backup_layout.is_empty():
		layout = _backup_layout.duplicate(true)
	elif save_changes and host != null:
		host.save_options()
	edit_mode = false
	_drag_finger = -1
	_drag_mouse = false
	_toolbar.visible = false
	if host == null:
		return
	if _return_page != "":
		var rp := _return_page
		_return_page = ""
		host.ui.frame.show()
		host.sheet(rp)
	else:
		host.ui.frame.visible = host.ui.modal
		if not host.ui.modal and host.canon == null:
			host.p.locked = false


func select_widget(cid: String) -> void:
	if not layout.has(cid):
		return
	selected_id = cid
	_refresh_toolbar()
	_position_toolbar()
	_canvas.queue_redraw()


func move_widget_norm(cid: String, nx: float, ny: float) -> void:
	if not layout.has(cid):
		return
	layout[cid]["nx"] = clampf(nx, 0.05, 0.95)
	layout[cid]["ny"] = clampf(ny, 0.08, 0.93)
	_position_toolbar()
	_canvas.queue_redraw()


func adjust_scale(delta: float) -> void:
	if not layout.has(selected_id):
		return
	layout[selected_id]["scale"] = clampf(float(layout[selected_id]["scale"]) + delta, 0.65, 1.50)
	_refresh_toolbar()
	_canvas.queue_redraw()


func adjust_alpha(delta: float) -> void:
	if not layout.has(selected_id):
		return
	layout[selected_id]["alpha"] = clampf(float(layout[selected_id]["alpha"]) + delta, 0.30, 1.00)
	_refresh_toolbar()
	_canvas.queue_redraw()


func toggle_selected_visible() -> bool:
	var m := meta_of(selected_id)
	if bool(m.get("required", false)):
		return false
	if not layout.has(selected_id):
		return false
	layout[selected_id]["visible"] = not bool(layout[selected_id]["visible"])
	_refresh_toolbar()
	_canvas.queue_redraw()
	return true


func apply_preset(preset_name: String) -> void:
	layout = preset_layout(preset_name)
	_refresh_toolbar()
	_position_toolbar()
	_canvas.queue_redraw()


func _refresh_toolbar() -> void:
	if host == null:
		return
	var th: bool = host.ui.th
	var m := meta_of(selected_id)
	var item: Dictionary = layout.get(selected_id, {})
	var nm := str(m.get("th" if th else "en", selected_id))
	_tb_title.text = host.t("จัดปุ่มมือถือ: %s" % nm, "Edit Mobile Button: %s" % nm)
	var sc_pct := int(round(float(item.get("scale", 1.0)) * 100.0))
	var al_pct := int(round(float(item.get("alpha", 0.85)) * 100.0))
	var vis_s: String = host.t("แสดง" if bool(item.get("visible", true)) else "ซ่อน", "Shown" if bool(item.get("visible", true)) else "Hidden")
	_tb_stats.text = "%d%% · α%d%% · %s" % [sc_pct, al_pct, vis_s]
	_tb_vis_btn.disabled = bool(m.get("required", false))
	# Localize toolbar buttons
	var stack := _toolbar.get_child(0)
	if stack and stack.get_child_count() > 1:
		for ch in stack.get_child(1).get_children():
			if ch is Button:
				var b := ch as Button
				b.text = str(b.get_meta("th_label" if th else "en_label", b.text))


func _position_toolbar() -> void:
	var area := _root.get_viewport_rect().size
	var w := clampf(area.x - 24.0, 260.0, 660.0)
	_toolbar.size = Vector2(w, 0.0)
	var ny := float(layout.get(selected_id, {}).get("ny", 0.7))
	var top_dock := ny >= 0.30
	_toolbar.position = Vector2((area.x - w) * 0.5, 10.0 if top_dock else maxf(12.0, area.y - _toolbar.size.y - 12.0))


func _toolbar_has_point(pos: Vector2) -> bool:
	return _toolbar.visible and _toolbar.get_global_rect().grow(4.0).has_point(pos)


# ---------- Event Handling ----------
func handle_input(ev: InputEvent) -> bool:
	if edit_mode:
		return _handle_editor_input(ev)
	if not should_show_play_hud():
		return false
	return _handle_play_input(ev)


func _handle_editor_input(ev: InputEvent) -> bool:
	var area := _root.get_viewport_rect().size
	if area.x <= 0.0 or area.y <= 0.0:
		return false
	if ev is InputEventKey and ev.pressed and not ev.echo and ev.keycode == KEY_ESCAPE:
		close_editor(false)
		return true
	if ev is InputEventJoypadButton and ev.pressed:
		var cfg = host.input_cfg if host else null
		var aid: String = cfg.action_for_token("btn:%d" % int(ev.button_index)) if cfg else ""
		if aid == "back" or ev.button_index == JOY_BUTTON_B:
			close_editor(false)
			return true
		if aid == "interact" or ev.button_index == JOY_BUTTON_A:
			var focused := get_viewport().gui_get_focus_owner()
			if focused is Button:
				(focused as Button).pressed.emit()
				return true
		# D-pad nudges selected button cleanly when editing
		var step := 0.025
		if ev.button_index == JOY_BUTTON_DPAD_LEFT:
			move_widget_norm(selected_id, float(layout[selected_id]["nx"]) - step, float(layout[selected_id]["ny"]))
			return true
		elif ev.button_index == JOY_BUTTON_DPAD_RIGHT:
			move_widget_norm(selected_id, float(layout[selected_id]["nx"]) + step, float(layout[selected_id]["ny"]))
			return true
		elif ev.button_index == JOY_BUTTON_DPAD_UP:
			move_widget_norm(selected_id, float(layout[selected_id]["nx"]), float(layout[selected_id]["ny"]) - step)
			return true
		elif ev.button_index == JOY_BUTTON_DPAD_DOWN:
			move_widget_norm(selected_id, float(layout[selected_id]["nx"]), float(layout[selected_id]["ny"]) + step)
			return true
	if ev is InputEventScreenTouch:
		var st := ev as InputEventScreenTouch
		if st.pressed:
			if _toolbar_has_point(st.position):
				return false
			var hit := _hit_test(st.position, true)
			if hit != "":
				_drag_finger = st.index
				select_widget(hit)
				return true
		elif st.index == _drag_finger:
			_drag_finger = -1
			return true
	elif ev is InputEventScreenDrag:
		var sd := ev as InputEventScreenDrag
		if sd.index == _drag_finger:
			move_widget_norm(selected_id, sd.position.x / area.x, sd.position.y / area.y)
			return true
	elif ev is InputEventMouseButton:
		var mb := ev as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				if _toolbar_has_point(mb.position):
					return false
				var hit := _hit_test(mb.position, true)
				if hit != "":
					_drag_mouse = true
					select_widget(hit)
					return true
			elif _drag_mouse:
				_drag_mouse = false
				return true
	elif ev is InputEventMouseMotion and _drag_mouse:
		var mm := ev as InputEventMouseMotion
		move_widget_norm(selected_id, mm.position.x / area.x, mm.position.y / area.y)
		return true
	return false


func _handle_play_input(ev: InputEvent) -> bool:
	if ev is InputEventScreenTouch:
		var st := ev as InputEventScreenTouch
		_touch_seen = true
		if st.pressed:
			var hit := _hit_test(st.position, false)
			if hit == "":
				return false
			if hit == "joystick":
				_stick_finger = st.index
				_update_stick(st.position)
				return true
			_btn_fingers[st.index] = hit
			_pressed_ids[hit] = true
			if host != null and host.get("input_cfg") != null:
				host.input_cfg.phone_haptics_active = true
				host.input_cfg.vibrate_tap(0.24, 16)
			var w_now := str(host.get("equipped_weapon"))
			if w_now == "": w_now = str(host.get("vm_kind"))
			if hit == "strike" and host.inv.stage != "fight" and w_now == "club":
				_strike_finger = st.index
				_strike_hold_t = 0.0
				_strike_charge_pulsed = false
				host.melee_charging = true
				host.melee_charge_t = 0.0
			else:
				trigger_action(hit)
			return true
		else:
			if st.index == _stick_finger:
				_stick_finger = -1
				_stick_vec = Vector2.ZERO
				_stick_edge_latched = false
				if host.p != null:
					host.p.stick = Vector2.ZERO
				return true
			if _btn_fingers.has(st.index):
				var bid := str(_btn_fingers[st.index])
				_btn_fingers.erase(st.index)
				_pressed_ids.erase(bid)
				if st.index == _strike_finger:
					var do_heavy := _strike_hold_t >= 0.32
					_strike_finger = -1
					_strike_hold_t = 0.0
					_strike_charge_pulsed = false
					host.melee_charging = false
					host.melee_charge_t = 0.0
					if host.inv.stage != "fight" and host.canon == null and not host.ui.modal:
						host.try_melee_swing(do_heavy)
				return true
	elif ev is InputEventScreenDrag:
		var sd := ev as InputEventScreenDrag
		if sd.index == _stick_finger:
			_update_stick(sd.position)
			return true
	elif touch_mode == "on" and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		if ev is InputEventMouseButton:
			var mb := ev as InputEventMouseButton
			if mb.button_index == MOUSE_BUTTON_LEFT:
				if mb.pressed:
					var hit := _hit_test(mb.position, false)
					if hit == "":
						return false
					if hit == "joystick":
						_stick_mouse_active = true
						_update_stick(mb.position)
						return true
					_pressed_ids[hit] = true
					if host != null and host.get("input_cfg") != null:
						host.input_cfg.phone_haptics_active = true
						host.input_cfg.vibrate_tap(0.24, 16)
					var w_now2 := str(host.get("equipped_weapon"))
					if w_now2 == "": w_now2 = str(host.get("vm_kind"))
					if hit == "strike" and host.inv.stage != "fight" and w_now2 == "club":
						_strike_mouse_hold = true
						_strike_hold_t = 0.0
						_strike_charge_pulsed = false
						host.melee_charging = true
						host.melee_charge_t = 0.0
					else:
						trigger_action(hit)
					return true
				else:
					if _stick_mouse_active:
						_stick_mouse_active = false
						_stick_vec = Vector2.ZERO
						_stick_edge_latched = false
						if host.p != null:
							host.p.stick = Vector2.ZERO
						return true
					if _strike_mouse_hold:
						var do_heavy2 := _strike_hold_t >= 0.32
						_strike_mouse_hold = false
						_strike_hold_t = 0.0
						_strike_charge_pulsed = false
						host.melee_charging = false
						host.melee_charge_t = 0.0
						_pressed_ids.erase("strike")
						if host.inv.stage != "fight" and host.canon == null and not host.ui.modal:
							host.try_melee_swing(do_heavy2)
						return true
					if not _pressed_ids.is_empty():
						_pressed_ids.clear()
						return true
		elif ev is InputEventMouseMotion and _stick_mouse_active:
			_update_stick((ev as InputEventMouseMotion).position)
			return true
	return false


func _update_stick(pos: Vector2) -> void:
	var r := _control_rect("joystick")
	var rad := maxf(18.0, r.size.x * 0.44)
	_stick_vec = ((pos - r.get_center()) / rad).limit_length(1.0)
	var slen := _stick_vec.length()
	if slen >= 0.90 and not _stick_edge_latched:
		_stick_edge_latched = true
		if host != null and host.get("input_cfg") != null:
			host.input_cfg.phone_haptics_active = true
			host.input_cfg.vibrate_tap(0.16, 12)
	elif slen < 0.72:
		_stick_edge_latched = false
	if host != null and host.p != null:
		host.p.stick = _stick_vec


# ---------- Rendering ----------
func _draw_canvas() -> void:
	var area := _canvas.size
	if edit_mode:
		_canvas.draw_rect(Rect2(Vector2.ZERO, area), Color(0.03, 0.06, 0.06, 0.36), true)
		var gcol := Color(MIST.r, MIST.g, MIST.b, 0.14)
		for i in range(1, 10):
			var gx := area.x * float(i) / 10.0
			_canvas.draw_line(Vector2(gx, 0), Vector2(gx, area.y), gcol, 1.0)
		for j in range(1, 8):
			var gy := area.y * float(j) / 8.0
			_canvas.draw_line(Vector2(0, gy), Vector2(area.x, gy), gcol, 1.0)

	var th: bool = host != null and host.ui.th
	var in_fight: bool = host != null and host.inv.stage == "fight"
	for m in CONTROL_META:
		var cid := str(m["id"])
		var item: Dictionary = layout.get(cid, {})
		var vis := bool(item.get("visible", true))
		if not edit_mode and not vis:
			continue
		var r := _control_rect(cid)
		var c := r.get_center()
		var rad := minf(r.size.x, r.size.y) * 0.5
		var alpha := clampf(float(item.get("alpha", 0.85)), 0.25, 1.0)
		if edit_mode and not vis:
			alpha *= 0.32
		var is_sel := edit_mode and selected_id == cid
		var is_down: bool = _pressed_ids.has(cid) or (cid == "sprint" and host != null and host.p != null and bool(host.p.touch_sprint))

		if str(m["kind"]) == "stick":
			_canvas.draw_circle(c + Vector2(2.5, 2.5), rad + 2.0, Color(0.03, 0.05, 0.06, 0.72 * alpha))
			_canvas.draw_circle(c, rad, Color(DEEP.r, DEEP.g, DEEP.b, 0.56 * alpha))
			_canvas.draw_arc(c, rad + 2.0, 0.0, TAU, 36, Color(0.03, 0.05, 0.06, 0.92 * alpha), 4.0, true)
			_canvas.draw_arc(c, rad, 0.0, TAU, 36, Color(PAPER.r, PAPER.g, PAPER.b, 0.80 * alpha), 2.2, true)
			_canvas.draw_arc(c, rad * 0.55, 0.0, TAU, 24, Color(MIST.r, MIST.g, MIST.b, 0.36 * alpha), 1.4, true)
			var knob := c + _stick_vec * (rad * 0.52)
			_canvas.draw_circle(knob + Vector2(2, 2), rad * 0.32 + 1.5, Color(0.03, 0.05, 0.06, 0.85 * alpha))
			_canvas.draw_circle(knob, rad * 0.32, Color(TEAL.r, TEAL.g, TEAL.b, 0.92 * alpha))
			_canvas.draw_arc(knob, rad * 0.32 + 1.5, 0.0, TAU, 24, Color(0.03, 0.05, 0.06, 0.95 * alpha), 3.6, true)
			_canvas.draw_arc(knob, rad * 0.32, 0.0, TAU, 24, Color(BRASS.r, BRASS.g, BRASS.b, 0.95 * alpha), 2.2, true)
		else:
			var fill_c := Color("#c94a30") if is_down else (Color("#2c6e69") if cid == "interact" else DEEP)
			_canvas.draw_circle(c + Vector2(2.5, 2.5), rad + 2.0, Color(0.03, 0.05, 0.06, 0.78 * alpha))
			_canvas.draw_circle(c, rad, Color(fill_c.r, fill_c.g, fill_c.b, (0.88 if is_down else 0.68) * alpha))
			_canvas.draw_arc(c, rad + 2.0, 0.0, TAU, 28, Color(0.03, 0.05, 0.06, 0.95 * alpha), 4.0, true)
			_canvas.draw_arc(c, rad, 0.0, TAU, 28, Color(BRASS.r, BRASS.g, BRASS.b, (1.0 if (is_sel or is_down or cid == "interact") else 0.86) * alpha), 2.6 if (is_sel or is_down) else 1.8, true)
			var lbl := str(m["short_th" if th else "short_en"])
			if in_fight and cid == "strike":
				lbl = "ระฆัง" if th else "BELL"
			elif in_fight and cid == "brace":
				lbl = "ยันตัว" if th else "BRACE"
			var fsz := clampi(int(round(rad * 0.42)), 11, 18)
			_canvas.draw_string(_font_body if th else _font_mono, c + Vector2(-rad + 1.5, fsz * 0.36 + 1.5), lbl, HORIZONTAL_ALIGNMENT_CENTER, rad * 2.0, fsz, Color(0.03, 0.05, 0.06, 0.92 * alpha))
			_canvas.draw_string(_font_body if th else _font_mono, c + Vector2(-rad, fsz * 0.36), lbl, HORIZONTAL_ALIGNMENT_CENTER, rad * 2.0, fsz, Color(IVORY.r, IVORY.g, IVORY.b, alpha))

		if is_sel:
			_canvas.draw_arc(c, rad + 6.0, 0.0, TAU, 36, Color(0.03, 0.05, 0.06, 0.92), 5.0, true)
			_canvas.draw_arc(c, rad + 6.0, 0.0, TAU, 36, Color("#ffd257"), 2.6, true)


# ---------- ConfigFile Persistence ----------
func save_to_config(cfg: ConfigFile) -> void:
	cfg.set_value("touch", "mode", touch_mode)
	for m in CONTROL_META:
		var cid := str(m["id"])
		var item: Dictionary = layout.get(cid, {})
		cfg.set_value("touch_layout", cid + "_nx", float(item.get("nx", 0.5)))
		cfg.set_value("touch_layout", cid + "_ny", float(item.get("ny", 0.5)))
		cfg.set_value("touch_layout", cid + "_scale", float(item.get("scale", 1.0)))
		cfg.set_value("touch_layout", cid + "_alpha", float(item.get("alpha", 0.82)))
		cfg.set_value("touch_layout", cid + "_visible", bool(item.get("visible", true)))


func load_from_config(cfg: ConfigFile) -> void:
	var tm := str(cfg.get_value("touch", "mode", "auto"))
	touch_mode = tm if tm in ["auto", "on", "off"] else "auto"
	layout = preset_layout("default")
	if cfg.has_section("touch_layout"):
		for m in CONTROL_META:
			var cid := str(m["id"])
			var def: Dictionary = layout[cid]
			var req := bool(m.get("required", false))
			layout[cid] = {
				"nx": clampf(float(cfg.get_value("touch_layout", cid + "_nx", def["nx"])), 0.05, 0.95),
				"ny": clampf(float(cfg.get_value("touch_layout", cid + "_ny", def["ny"])), 0.08, 0.93),
				"scale": clampf(float(cfg.get_value("touch_layout", cid + "_scale", def["scale"])), 0.65, 1.50),
				"alpha": clampf(float(cfg.get_value("touch_layout", cid + "_alpha", def["alpha"])), 0.30, 1.00),
				"visible": true if req else bool(cfg.get_value("touch_layout", cid + "_visible", def["visible"])),
			}
