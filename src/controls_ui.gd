class_name ControlsUI
extends CanvasLayer
## Full-screen 2004 Thai Flood Noir Controller Remapping & Preferences Overlay.
## Supports Xbox & PlayStation glyph modes, button & trigger remapping with conflict swap,
## deadzone / invert Y / vibration toggles, Right-Stick scrolling, and mobile layout editor launch.

const INK := Color("#172627")
const DEEP := Color("#0e1819")
const TEAL := Color("#316360")
const OXIDE := Color("#9c4831")
const BRASS := Color("#d79841")
const PAPER := Color("#e0cba0")
const IVORY := Color("#f5ecd4")
const MIST := Color("#7ba8b0")

var host = null
var is_open: bool = false
var listening_action: String = ""
var _return_page: String = ""
var _last_focused_action: String = ""

var _font_display: Font
var _font_body: Font
var _font_mono: Font

var _root := Control.new()
var _backdrop := ColorRect.new()
var _panel := PanelContainer.new()
var _title := Label.new()
var _close_btn := Button.new()
var _device_lbl := Label.new()
var _prefs_bar := HFlowContainer.new()
var _banner := Label.new()
var _scroll := ScrollContainer.new()
var _list := VBoxContainer.new()
var _row_buttons: Dictionary = {}
var _focus_first_btn: Button = null


func setup(game) -> void:
	host = game
	layer = 15
	_font_display = _load_font("res://assets/fonts/Norasi-Bold.ttf")
	_font_body = _load_font("res://assets/fonts/Laksaman.ttf")
	_font_mono = _load_font("res://assets/fonts/TlwgTypewriter.ttf")

	add_child(_root)
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.visible = false
	var th := Theme.new()
	th.default_font = _font_body
	th.default_font_size = 15
	_root.theme = th

	_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_backdrop.color = Color(0.03, 0.06, 0.06, 0.88)
	_backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.add_child(_backdrop)

	_panel.add_theme_stylebox_override("panel", _box(Color("#162323"), BRASS, 2, 14))
	_root.add_child(_panel)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	_panel.add_child(col)

	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 8)
	col.add_child(hdr)

	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_title.add_theme_font_override("font", _font_display)
	_title.add_theme_font_size_override("font_size", 22)
	_title.add_theme_color_override("font_color", IVORY)
	hdr.add_child(_title)

	_close_btn.text = "✕"
	_close_btn.custom_minimum_size = Vector2(44, 40)
	_style_btn(_close_btn, false, true)
	_close_btn.pressed.connect(close)
	hdr.add_child(_close_btn)

	_device_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_device_lbl.add_theme_font_override("font", _font_mono)
	_device_lbl.add_theme_font_size_override("font_size", 12)
	_device_lbl.add_theme_color_override("font_color", MIST)
	col.add_child(_device_lbl)

	_prefs_bar.add_theme_constant_override("h_separation", 6)
	_prefs_bar.add_theme_constant_override("v_separation", 5)
	col.add_child(_prefs_bar)

	_banner.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_banner.add_theme_font_override("font", _font_mono)
	_banner.add_theme_font_size_override("font_size", 13)
	_banner.add_theme_color_override("font_color", BRASS)
	col.add_child(_banner)

	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.follow_focus = true
	col.add_child(_scroll)

	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 5)
	_scroll.add_child(_list)

	get_viewport().size_changed.connect(_relayout)
	_relayout()


func _load_font(path: String) -> Font:
	if ResourceLoader.exists(path):
		return load(path)
	return load("res://assets/fonts/Waree.ttf")


func _box(bg: Color, border: Color, bw: int = 2, pad: int = 10) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(bw)
	s.content_margin_left = pad
	s.content_margin_right = pad
	s.content_margin_top = pad * 0.7
	s.content_margin_bottom = pad * 0.7
	return s


func _style_btn(b: Button, active: bool = false, compact: bool = false) -> void:
	b.focus_mode = Control.FOCUS_ALL
	b.add_theme_stylebox_override("normal", _box(OXIDE if active else Color(0.11, 0.17, 0.17, 0.94), BRASS if active else Color("#5e6d68"), 2 if active else 1, 7 if compact else 10))
	b.add_theme_stylebox_override("hover", _box(TEAL, BRASS, 2, 7 if compact else 10))
	b.add_theme_stylebox_override("pressed", _box(OXIDE, IVORY, 2, 7 if compact else 10))
	b.add_theme_stylebox_override("focus", _box(Color(0.20, 0.34, 0.32, 0.95), Color("#ffe5a3"), 2, 7 if compact else 10))
	b.add_theme_color_override("font_color", IVORY if active else PAPER)
	b.add_theme_color_override("font_hover_color", IVORY)
	b.add_theme_font_size_override("font_size", 13 if compact else 15)
	b.custom_minimum_size.y = 38 if compact else 44


func _relayout() -> void:
	var area := _root.get_viewport_rect().size
	var narrow := area.x < 640.0
	var pad := 10.0 if narrow else 32.0
	_title.add_theme_font_size_override("font_size", 17 if narrow else 22)
	_panel.add_theme_stylebox_override("panel", _box(Color("#162323"), BRASS, 2, 10 if narrow else 14))
	_panel.position = Vector2(pad, 10.0 if narrow else 22.0)
	_panel.size = Vector2(maxf(260.0, area.x - pad * 2.0), maxf(240.0, area.y - (20.0 if narrow else 44.0)))


func open(return_sheet: String = "") -> void:
	if host == null:
		return
	_return_page = return_sheet
	listening_action = ""
	_last_focused_action = ""
	is_open = true
	host.p.locked = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	host.ui.frame.hide()
	_root.visible = true
	_relayout()
	_rebuild()
	if is_instance_valid(_focus_first_btn):
		_focus_later.call_deferred(_focus_first_btn)

func _focus_later(b: Button) -> void:
	if is_instance_valid(b) and b.is_inside_tree() and b.is_visible_in_tree() and is_open:
		b.grab_focus()


func close() -> void:
	if not is_open:
		return
	is_open = false
	listening_action = ""
	_root.visible = false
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
			if not DisplayServer.is_touchscreen_available() and DisplayServer.get_name() != "headless":
				Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func start_listening(action_id: String) -> void:
	if not is_open:
		return
	listening_action = action_id
	_last_focused_action = action_id
	_rebuild()


func _clear_node(n: Node) -> void:
	while n.get_child_count() > 0:
		var ch := n.get_child(0)
		n.remove_child(ch)
		ch.queue_free()


func _rebuild() -> void:
	if host == null or host.input_cfg == null:
		return
	var cfg = host.input_cfg
	cfg.refresh_connected()
	_title.text = host.t("ตั้งค่าจอยและการควบคุม (Xbox / PlayStation)", "CONTROLLER & BUTTON REMAPPING (XBOX / PLAYSTATION)")

	var ids := Input.get_connected_joypads()
	var fam_lbl := "PlayStation" if cfg.resolved_family() == "ps" else "Xbox"
	if ids.is_empty():
		_device_lbl.text = host.t(
			"ไม่พบจอยเชื่อมต่อ — โหมดสัญลักษณ์: %s (ปรับแต่งล่วงหน้าได้ทันที)" % fam_lbl,
			"No controller detected — Glyph set: %s (bindings can be pre-configured)" % fam_lbl
		)
	else:
		var dev_name := Input.get_joy_name(ids[0])
		if dev_name.is_empty():
			dev_name = "Gamepad #%d" % ids[0]
		_device_lbl.text = host.t(
			"เชื่อมต่อแล้ว: %s  ·  สัญลักษณ์: %s (%d จอย)" % [dev_name, fam_lbl, ids.size()],
			"Connected: %s  ·  Glyphs: %s (%d pad)" % [dev_name, fam_lbl, ids.size()]
		)

	_clear_node(_prefs_bar)
	_focus_first_btn = null

	var gm_txt: String = {"auto": host.t("อัตโนมัติ", "Auto"), "xbox": "Xbox", "ps": "PlayStation"}[cfg.glyph_mode]
	var dz_pct := int(round(cfg.deadzone() * 100.0))
	var vib_str_lbl: String = [host.t("เบา", "Low"), host.t("ปกติ", "Normal"), host.t("แรง", "Strong")][clampi(cfg.vibration_step, 0, 2)]
	var pref_specs := [
		["glyph", host.t("ปุ่ม: %s" % gm_txt, "Glyphs: %s" % gm_txt), false],
		["dz", host.t("เดดโซน: %d%%" % dz_pct, "Deadzone: %d%%" % dz_pct), false],
		["invy", host.t("กลับแกน Y: %s" % (host.t("เปิด", "On") if cfg.invert_y else host.t("ปิด", "Off")), "Invert Y: %s" % ("On" if cfg.invert_y else "Off")), cfg.invert_y],
		["vib", host.t("สั่น: %s" % (host.t("เปิด", "On") if cfg.vibration else host.t("ปิด", "Off")), "Vibration: %s" % ("On" if cfg.vibration else "Off")), cfg.vibration],
		["phone_vib", host.t("สั่นมือถือ: %s" % (host.t("เปิด", "On") if cfg.phone_vibration else host.t("ปิด", "Off")), "Phone Vib: %s" % ("On" if cfg.phone_vibration else "Off")), cfg.phone_vibration],
		["vib_str", host.t("แรงสั่น: %s" % vib_str_lbl, "Strength: %s" % vib_str_lbl), false],
		["vib_test", host.t("ทดสอบสั่น", "Test Vibrate"), false],
		["touch_ed", host.t("จัดปุ่มมือถือ", "Edit Mobile Buttons"), false],
		["reset", host.t("คืนค่าเริ่มต้น", "Reset Defaults"), false],
	]
	for spec in pref_specs:
		var pid: String = spec[0]
		var b := Button.new()
		b.text = spec[1]
		b.set_meta("pref_id", pid)
		_style_btn(b, bool(spec[2]), true)
		b.pressed.connect(func():
			match pid:
				"glyph":
					cfg.cycle_glyph_mode()
					host.save_options()
					host.refresh_control_prompts()
					_rebuild()
				"dz":
					cfg.cycle_deadzone()
					host.save_options()
					host.refresh_control_prompts()
					_rebuild()
				"invy":
					cfg.invert_y = not cfg.invert_y
					host.save_options()
					host.refresh_control_prompts()
					_rebuild()
				"vib":
					cfg.vibration = not cfg.vibration
					if cfg.vibration:
						if not cfg.joy_vibration and not cfg.phone_vibration:
							cfg.joy_vibration = true
							cfg.phone_vibration = true
						cfg.test_vibration()
					else:
						cfg.stop_rumble()
					host.save_options()
					_rebuild()
				"phone_vib":
					cfg.phone_vibration = not cfg.phone_vibration
					if cfg.phone_vibration and cfg.vibration:
						cfg.test_vibration()
					elif not cfg.phone_vibration and not cfg.joy_vibration:
						cfg.stop_rumble()
					host.save_options()
					_rebuild()
				"vib_str":
					cfg.cycle_vibration_strength()
					if cfg.vibration:
						cfg.test_vibration()
					host.save_options()
					_rebuild()
				"vib_test":
					if cfg.vibration:
						cfg.test_vibration()
						_banner.text = host.t("ส่งสัญญาณสั่นคู่ (จอย + มือถือ) แล้ว", "Sent dual joystick + phone vibration pulse.")
					else:
						_banner.text = host.t("กรุณาเปิด “สั่น” ก่อนทดสอบ", "Enable Vibration first to test.")
				"touch_ed":
					var rp := _return_page
					is_open = false
					listening_action = ""
					_root.visible = false
					if host.touch_controls != null:
						host.touch_controls.open_editor(rp)
				"reset":
					cfg.reset_defaults()
					host.save_options()
					host.refresh_control_prompts()
					_banner.text = host.t("คืนค่าปุ่มเริ่มต้นครบทุกปุ่มแล้ว", "All controller bindings restored to defaults.")
					_rebuild()
		)
		_prefs_bar.add_child(b)
		if _focus_first_btn == null:
			_focus_first_btn = b

	if listening_action != "":
		var meta: Dictionary = cfg.action_meta(listening_action)
		_banner.text = host.t(
			"กดปุ่มหรือไกบนจอยสำหรับ “%s” ... (กด Esc เพื่อยกเลิก)" % str(meta.get("th", listening_action)),
			"Press any controller button or trigger for “%s” ... (Esc to cancel)" % str(meta.get("en", listening_action))
		)
		_banner.add_theme_color_override("font_color", Color("#f7a98d"))
	else:
		_banner.text = host.t(
			"แตะหรือกด [A/✕] ที่แถวเพื่อเปลี่ยนปุ่ม · หากปุ่มซ้ำระบบจะสลับให้อัตโนมัติ",
			"Click or press confirm on any row to rebind · Conflicts swap automatically so nothing stays unmapped."
		)
		_banner.add_theme_color_override("font_color", BRASS)

	_clear_node(_list)
	_row_buttons.clear()
	for a in cfg.ACTIONS:
		var aid: String = str(a["id"])
		var is_listen := (listening_action == aid)
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", _box(Color("#47261f") if is_listen else Color("#1c2b2a"), OXIDE if is_listen else Color("#3c4c49"), 2 if is_listen else 1, 8))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		card.add_child(row)

		var lbl_col := VBoxContainer.new()
		lbl_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(lbl_col)

		var name_l := Label.new()
		name_l.text = host.t(str(a["th"]), str(a["en"]))
		name_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		name_l.add_theme_font_size_override("font_size", 15)
		name_l.add_theme_color_override("font_color", IVORY)
		lbl_col.add_child(name_l)

		var kb_l := Label.new()
		kb_l.text = host.t("คีย์บอร์ด: %s" % str(a["kb"]), "Keyboard: %s" % str(a["kb"]))
		kb_l.add_theme_font_override("font", _font_mono)
		kb_l.add_theme_font_size_override("font_size", 11)
		kb_l.add_theme_color_override("font_color", MIST)
		lbl_col.add_child(kb_l)

		var btn := Button.new()
		btn.custom_minimum_size = Vector2(138, 42)
		btn.text = host.t("กดปุ่ม...", "Press...") if is_listen else cfg.glyph_for(aid)
		_style_btn(btn, is_listen, true)
		btn.pressed.connect(func(): start_listening(aid))
		row.add_child(btn)
		_row_buttons[aid] = btn
		_list.add_child(card)

	if _last_focused_action != "" and _row_buttons.has(_last_focused_action):
		_focus_later.call_deferred(_row_buttons[_last_focused_action] as Button)


func handle_input(ev: InputEvent) -> bool:
	if not is_open:
		return false
	var cfg = host.input_cfg
	if listening_action != "":
		if ev is InputEventKey and ev.pressed and not ev.echo and ev.keycode == KEY_ESCAPE:
			listening_action = ""
			_rebuild()
			return true
		if ev is InputEventJoypadButton and ev.pressed and ev.button_index != JOY_BUTTON_INVALID:
			var tok := "btn:%d" % int(ev.button_index)
			cfg.note_device(ev.device)
			_apply_rebind(listening_action, tok)
			return true
		if ev is InputEventJoypadMotion and ev.axis in [JOY_AXIS_TRIGGER_LEFT, JOY_AXIS_TRIGGER_RIGHT] and ev.axis_value >= 0.55:
			var tok := "axis:%d" % int(ev.axis)
			cfg.note_device(ev.device)
			_apply_rebind(listening_action, tok)
			return true
		return true

	if ev is InputEventKey and ev.pressed and not ev.echo and ev.keycode == KEY_ESCAPE:
		close()
		return true
	if ev is InputEventJoypadButton and ev.pressed:
		var tok: String = cfg.token_from_event(ev)
		var aid: String = cfg.action_for_token(tok)
		if aid == "back" or ev.button_index == JOY_BUTTON_B:
			close()
			return true
		if aid == "interact" or ev.button_index == JOY_BUTTON_A:
			var focused := get_viewport().gui_get_focus_owner()
			if focused is Button:
				(focused as Button).pressed.emit()
				return true
	return false


func _apply_rebind(action_id: String, token: String) -> void:
	var cfg = host.input_cfg
	cfg.rebind(action_id, token)
	host.save_options()
	host.refresh_control_prompts()
	_last_focused_action = action_id
	listening_action = ""
	cfg.rumble(0.25, 0.15, 0.08)
	_rebuild()


func _process(dt: float) -> void:
	if not is_open or listening_action != "":
		return
	var ids := Input.get_connected_joypads()
	if ids.is_empty():
		return
	var ry := Input.get_joy_axis(ids[0], JOY_AXIS_RIGHT_Y)
	var dz: float = host.input_cfg.deadzone() if host and host.input_cfg else 0.15
	if absf(ry) > dz:
		_scroll.scroll_vertical = maxi(0, _scroll.scroll_vertical + int(round(ry * dt * 560.0)))
