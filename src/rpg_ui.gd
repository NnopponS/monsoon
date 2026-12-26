extends CanvasLayer
## Unified 2004 Thai Flood Noir Open World RPG Interface:
##  - Top-center compass strip with pinned objective & district/weather/flood badge
##  - Bottom-left party cards (Ton HP/Stamina/Dread/Lv + Khim/Aom/Ek portraits, trust & orders)
##  - Bottom-right 4-tool signature hotbar (Tape, Bell, Lantern, Sacred Thread)
##  - 8-sector Radial Party Command Wheel ([C])
##  - 5-Tab Field Dossier ([Tab] / [M] / [J] / [I] / [K] / [B]):
##      Map (Fast Travel), Quests, Inventory & Craft, Party & 36-Skill Trees, Evidence & Bestiary
##  - District discovery & level-up editorial toast banner
## Strictly stays hidden during ui.modal / canon / title / opening / done screens.

const RPGStateScript = preload("res://src/rpg_state.gd")
const RelicUpgrades = preload("res://src/relic_upgrades.gd")

const INK := Color("#172627")
const DEEP := Color("#0e1819")
const TEAL := Color("#316360")
const OXIDE := Color("#9c4831")
const BRASS := Color("#d79841")
const PAPER := Color("#e0cba0")
const IVORY := Color("#f5ecd4")
const MIST := Color("#7ba8b0")

const WORLD_X_MIN := -48.0
const WORLD_X_MAX := 54.0
const WORLD_Z_MIN := -46.0
const WORLD_Z_MAX := 126.0

var FONT_DISPLAY: Font
var FONT_BODY: Font
var FONT_MONO: Font

var host = null
var root := Control.new()

# HUD nodes
var hud_layer := Control.new()
var compass := Control.new()
var compass_label := Label.new()
var district_badge := Label.new()
var party_strip := VBoxContainer.new()
var hotbar := HBoxContainer.new()
var toast_panel := PanelContainer.new()
var toast_label := Label.new()
var toast_age := 0.0

# Radial Command Wheel
var wheel_open := false
var wheel_overlay := Control.new()
var wheel_canvas := Control.new()
var wheel_hover := 0

# Field Dossier
var dossier_open := false
var dossier_tab := "map"
var dossier_sub := "evidence"  # evidence | bestiary
var selected_member := "ton"
var selected_ghost := "g01"
var dossier_backdrop := ColorRect.new()
var dossier_panel := PanelContainer.new()
var dossier_tabs_bar := HFlowContainer.new()
var dossier_content := ScrollContainer.new()
var dossier_body := VBoxContainer.new()
var dossier_title := Label.new()
var dossier_close := Button.new()
var dossier_msg := Label.new()
var _prev_locked := false
var _prev_mouse := Input.MOUSE_MODE_VISIBLE

# Cached textures
var _portrait_cache: Dictionary = {}
var _icon_cache: Dictionary = {}
var _bestiary_cache: Dictionary = {}
var _map_tex: Texture2D = null
var _map_ctrl: Control = null
var _last_hud_sync := 0.0
var _hud_members: Dictionary = {}
var _tool_btns: Dictionary = {}
var _utility_btns: Array[Button] = []
var _last_touch_hud := false


func setup(game) -> void:
	host = game
	layer = 12
	FONT_DISPLAY = _load_font("res://assets/fonts/Norasi-Bold.ttf")
	FONT_BODY = _load_font("res://assets/fonts/Laksaman.ttf")
	FONT_MONO = _load_font("res://assets/fonts/TlwgTypewriter.ttf")
	if ResourceLoader.exists("res://assets/ui/world_map.png"):
		_map_tex = load("res://assets/ui/world_map.png")

	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var th := Theme.new()
	th.default_font = FONT_BODY
	th.default_font_size = 15
	root.theme = th

	_build_hud()
	_build_toast()
	_build_command_wheel()
	_build_dossier()
	get_viewport().size_changed.connect(_relayout)
	_relayout()


func _load_font(path: String) -> Font:
	if ResourceLoader.exists(path):
		return load(path)
	return load("res://assets/fonts/Waree.ttf")


func _get_portrait(cid: String) -> Texture2D:
	if _portrait_cache.has(cid):
		return _portrait_cache[cid]
	var p := "res://assets/ui/portraits/%s.png" % cid
	if not ResourceLoader.exists(p):
		p = "res://assets/ui/portraits/villager.png"
	var t: Texture2D = load(p) if ResourceLoader.exists(p) else null
	_portrait_cache[cid] = t
	return t


func _get_icon(name: String) -> Texture2D:
	if _icon_cache.has(name):
		return _icon_cache[name]
	var p := "res://assets/ui/icons/%s.svg" % name
	var t: Texture2D = load(p) if ResourceLoader.exists(p) else null
	_icon_cache[name] = t
	return t


func _get_bestiary_tex(gid: String) -> Texture2D:
	if _bestiary_cache.has(gid):
		return _bestiary_cache[gid]
	var p := "res://assets/ui/bestiary/%s.png" % gid
	var t: Texture2D = load(p) if ResourceLoader.exists(p) else null
	_bestiary_cache[gid] = t
	return t


func _box(bg: Color, border: Color, bw: int = 2, pad: int = 10) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(maxi(2, bw))
	s.shadow_color = Color(0.03, 0.05, 0.06, 0.92)
	s.shadow_size = 1
	s.shadow_offset = Vector2(3, 3)
	s.content_margin_left = pad
	s.content_margin_right = pad
	s.content_margin_top = pad * 0.7
	s.content_margin_bottom = pad * 0.7
	return s


func _style_btn(b: Button, active: bool = false, compact: bool = false) -> void:
	b.focus_mode = Control.FOCUS_ALL
	b.add_theme_stylebox_override("normal", _box(Color("#b8432b") if active else Color(0.08, 0.14, 0.15, 0.96), Color("#f4c24f") if active else Color("#080d0e"), 2, 7 if compact else 10))
	b.add_theme_stylebox_override("hover", _box(Color("#2d736e"), Color("#f4c24f"), 2, 7 if compact else 10))
	b.add_theme_stylebox_override("pressed", _box(Color("#c94a30"), IVORY, 3, 7 if compact else 10))
	b.add_theme_stylebox_override("focus", _box(Color(0.18, 0.36, 0.34, 0.98), Color("#ffe57f"), 3, 7 if compact else 10))
	b.add_theme_color_override("font_color", IVORY if active else PAPER)
	b.add_theme_color_override("font_hover_color", IVORY)
	b.add_theme_font_size_override("font_size", 13 if compact else 15)
	b.custom_minimum_size.y = 34 if compact else 40


func _build_hud() -> void:
	root.add_child(hud_layer)
	hud_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE

	# Top-center compass bar
	compass.name = "CompassStrip"
	compass.mouse_filter = Control.MOUSE_FILTER_IGNORE
	compass.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	compass.offset_left = 260
	compass.offset_right = -260
	compass.offset_top = 8
	compass.offset_bottom = 46
	compass.draw.connect(_draw_compass)
	hud_layer.add_child(compass)

	district_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	district_badge.add_theme_font_override("font", FONT_MONO)
	district_badge.add_theme_font_size_override("font_size", 12)
	district_badge.add_theme_color_override("font_color", PAPER)
	district_badge.add_theme_color_override("font_shadow_color", DEEP)
	district_badge.add_theme_constant_override("shadow_offset_y", 1)
	district_badge.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	district_badge.offset_top = 42
	district_badge.offset_bottom = 62
	district_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_layer.add_child(district_badge)

	# Upper-left Party Strip (below quest HUD, clear of subtitles and touch stick)
	party_strip.name = "PartyStrip"
	party_strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	party_strip.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	party_strip.offset_left = 14
	party_strip.offset_top = 74
	party_strip.offset_right = 208
	party_strip.offset_bottom = 204
	party_strip.alignment = BoxContainer.ALIGNMENT_BEGIN
	party_strip.add_theme_constant_override("separation", 3)
	hud_layer.add_child(party_strip)

	for mid in ["ton", "khim", "aom", "ek"]:
		var card := Control.new()
		card.custom_minimum_size = Vector2(192 if mid == "ton" else 170, 44 if mid == "ton" else 24)
		card.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.draw.connect(func(): _draw_party_card(card, mid))
		party_strip.add_child(card)
		_hud_members[mid] = card

	# Bottom-right 4-Tool Tactical Hotbar
	hotbar.name = "ToolHotbar"
	hotbar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hotbar.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	hotbar.offset_right = -12
	hotbar.offset_bottom = -12
	hotbar.offset_top = -60
	hotbar.offset_left = -290
	hotbar.alignment = BoxContainer.ALIGNMENT_END
	hotbar.add_theme_constant_override("separation", 4)
	hud_layer.add_child(hotbar)

	var tools := [
		["tape", "1", "tool_tape"],
		["bell", "2", "tool_bell"],
		["lantern", "3", "tool_lantern"],
		["thread", "4", "tool_thread"],
	]
	for tspec in tools:
		var tid: String = tspec[0]
		var slot := Button.new()
		slot.focus_mode = Control.FOCUS_NONE
		slot.custom_minimum_size = Vector2(46, 46)
		slot.icon = _get_icon(tspec[2])
		slot.expand_icon = true
		slot.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		slot.pressed.connect(func():
			if host and host.rpg:
				if host.rpg.active_tool == tid:
					host.rpg.use_active_tool(host)
				else:
					host.rpg.select_tool(tid, host)
				refresh_hud()
		)
		var lbl := Label.new()
		lbl.name = "Qty"
		lbl.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
		lbl.offset_left = -44
		lbl.offset_top = -16
		lbl.offset_right = -2
		lbl.offset_bottom = -1
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		lbl.add_theme_font_override("font", FONT_MONO)
		lbl.add_theme_font_size_override("font_size", 10)
		lbl.add_theme_color_override("font_color", IVORY)
		lbl.add_theme_color_override("font_shadow_color", DEEP)
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot.add_child(lbl)
		var keyl := Label.new()
		keyl.text = tspec[1]
		keyl.position = Vector2(3, 1)
		keyl.add_theme_font_override("font", FONT_MONO)
		keyl.add_theme_font_size_override("font_size", 9)
		keyl.add_theme_color_override("font_color", BRASS)
		keyl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot.add_child(keyl)
		hotbar.add_child(slot)
		_tool_btns[tid] = slot

	# Quick Dossier & Command Wheel pill buttons
	_utility_btns.clear()
	for extra in [["wheel", "C", "tab_party"], ["dossier", "TAB", "tab_map"]]:
		var eb := Button.new()
		eb.focus_mode = Control.FOCUS_NONE
		eb.custom_minimum_size = Vector2(38, 46)
		eb.icon = _get_icon(extra[2])
		eb.expand_icon = true
		eb.tooltip_text = extra[1]
		var act_id: String = extra[0]
		eb.pressed.connect(func():
			if act_id == "wheel": toggle_command_wheel()
			else: open_dossier("map")
		)
		var kl := Label.new()
		kl.text = extra[1]
		kl.position = Vector2(2, 1)
		kl.add_theme_font_override("font", FONT_MONO)
		kl.add_theme_font_size_override("font_size", 8)
		kl.add_theme_color_override("font_color", PAPER)
		kl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		eb.add_child(kl)
		_style_btn(eb, false, true)
		eb.custom_minimum_size = Vector2(38, 46)
		hotbar.add_child(eb)
		_utility_btns.append(eb)


func _build_toast() -> void:
	toast_panel.visible = false
	toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toast_panel.add_theme_stylebox_override("panel", _box(Color(0.08, 0.14, 0.14, 0.94), BRASS, 2, 10))
	toast_panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	toast_panel.offset_left = 340
	toast_panel.offset_right = -340
	toast_panel.offset_top = 86
	toast_panel.offset_bottom = 122
	root.add_child(toast_panel)
	toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	toast_label.add_theme_font_override("font", FONT_DISPLAY)
	toast_label.add_theme_font_size_override("font_size", 16)
	toast_label.add_theme_color_override("font_color", IVORY)
	toast_panel.add_child(toast_label)


func show_toast(text: String, kind: String = "xp") -> void:
	toast_label.text = text
	var bcol := BRASS if kind == "district" else (Color("#a8d4a0") if kind == "level" else MIST)
	toast_panel.add_theme_stylebox_override("panel", _box(Color(0.08, 0.14, 0.14, 0.95), bcol, 2, 12))
	toast_panel.visible = true
	toast_age = 3.4


func _build_command_wheel() -> void:
	wheel_overlay.visible = false
	wheel_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	wheel_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(wheel_overlay)

	var bg := ColorRect.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.03, 0.06, 0.06, 0.55)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wheel_overlay.add_child(bg)

	wheel_canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	wheel_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wheel_canvas.draw.connect(_draw_wheel)
	wheel_overlay.add_child(wheel_canvas)
	wheel_overlay.gui_input.connect(_on_wheel_input)


func _build_dossier() -> void:
	dossier_backdrop.visible = false
	dossier_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dossier_backdrop.color = Color(0.04, 0.07, 0.07, 0.86)
	dossier_backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(dossier_backdrop)

	dossier_panel.visible = false
	dossier_panel.add_theme_stylebox_override("panel", _box(Color("#162323"), BRASS, 2, 14))
	root.add_child(dossier_panel)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	dossier_panel.add_child(col)

	# Header row
	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 8)
	col.add_child(hdr)
	dossier_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dossier_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dossier_title.add_theme_font_override("font", FONT_DISPLAY)
	dossier_title.add_theme_font_size_override("font_size", 24)
	dossier_title.add_theme_color_override("font_color", IVORY)
	hdr.add_child(dossier_title)
	dossier_close.text = "✕"
	dossier_close.custom_minimum_size = Vector2(44, 38)
	_style_btn(dossier_close, false, true)
	dossier_close.pressed.connect(close_dossier)
	hdr.add_child(dossier_close)

	# Tabs row
	dossier_tabs_bar.add_theme_constant_override("h_separation", 5)
	dossier_tabs_bar.add_theme_constant_override("v_separation", 4)
	col.add_child(dossier_tabs_bar)

	# Status feedback strip
	dossier_msg.visible = false
	dossier_msg.add_theme_font_override("font", FONT_MONO)
	dossier_msg.add_theme_font_size_override("font_size", 13)
	dossier_msg.add_theme_color_override("font_color", BRASS)
	col.add_child(dossier_msg)

	# Scrollable body
	dossier_content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	dossier_content.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	dossier_content.follow_focus = true
	col.add_child(dossier_content)
	dossier_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dossier_body.add_theme_constant_override("separation", 8)
	dossier_content.add_child(dossier_body)


func _relayout() -> void:
	var area := root.get_viewport_rect().size
	var narrow := area.x < 640.0
	var compact_h := area.y <= 450.0 and not narrow
	compass.offset_left = 20 if narrow else (220 if compact_h else 260)
	compass.offset_right = -64 if narrow else (-220 if compact_h else -260)
	# Party strip lives upper-left below quest HUD
	party_strip.visible = true
	party_strip.offset_left = 10 if narrow else 14
	party_strip.offset_top = 66 if narrow else (62 if compact_h else 74)
	party_strip.offset_right = (172 if narrow else (182 if compact_h else 208))
	party_strip.offset_bottom = party_strip.offset_top + (38 if narrow else (106 if compact_h else 128))
	party_strip.size.y = party_strip.offset_bottom - party_strip.offset_top
	var ton_sz := Vector2(160, 36) if narrow else (Vector2(166, 38) if compact_h else Vector2(192, 44))
	var ally_sz := Vector2(148, 20) if compact_h else Vector2(170, 24)
	for mid in _hud_members:
		var mc := _hud_members[mid] as Control
		mc.visible = true if mid == "ton" else (not narrow)
		mc.custom_minimum_size = ton_sz if mid == "ton" else ally_sz
		mc.queue_redraw()
	# Hotbar sizing & weapon badge stacked right above it
	var t_sz := 38.0 if compact_h else 46.0
	var u_w := 32.0 if compact_h else 38.0
	var h_pad := 10.0 if compact_h else 12.0
	var sep := 3 if compact_h else 4
	hotbar.add_theme_constant_override("separation", sep)
	for tid in _tool_btns:
		var sb := _tool_btns[tid] as Button
		sb.custom_minimum_size = Vector2(t_sz, t_sz)
	for ub in _utility_btns:
		ub.custom_minimum_size = Vector2(u_w, t_sz)
	var hb_w := 4.0 * t_sz + 2.0 * u_w + 5.0 * float(sep) + 8.0
	hotbar.offset_right = -h_pad
	hotbar.offset_bottom = -h_pad
	hotbar.offset_top = -(h_pad + t_sz + 4.0)
	hotbar.offset_left = -(area.x - 16.0) if narrow else -(h_pad + hb_w)
	if weapon_badge.get_parent() != null:
		weapon_badge.offset_right = -h_pad
		weapon_badge.offset_left = -h_pad
		weapon_badge.offset_bottom = -(h_pad + t_sz + 6.0)
		weapon_badge.offset_top = -(h_pad + t_sz + 28.0)
	toast_panel.offset_left = 18 if narrow else clampf(area.x * 0.24, 140, 340)
	toast_panel.offset_right = -18 if narrow else -clampf(area.x * 0.24, 140, 340)
	toast_panel.offset_top = 72 if compact_h else 86
	toast_panel.offset_bottom = 104 if compact_h else 122
	var pad := 10.0 if narrow else 32.0
	dossier_title.add_theme_font_size_override("font_size", 17 if narrow else 24)
	dossier_panel.add_theme_stylebox_override("panel", _box(Color("#162323"), BRASS, 2, 10 if narrow else 14))
	dossier_panel.custom_minimum_size = Vector2.ZERO
	dossier_panel.position = Vector2(pad, 10 if narrow else 24)
	dossier_panel.size = Vector2(area.x - pad * 2.0, area.y - (20 if narrow else 48))
	if wheel_open:
		wheel_canvas.queue_redraw()


var _last_pad_mode := false
var _last_pad_sig := ""
var reticle_layer := Control.new()
var weapon_badge := Label.new()
var fps_label := Label.new()
var stability_panel := PanelContainer.new()
var stability_lbl := Label.new()
var stability_bar := ProgressBar.new()
var save_badge := Label.new()
var breath_panel := PanelContainer.new()
var breath_bar := ProgressBar.new()
var breath_lbl := Label.new()
var dossier_sp_badge := Label.new()
var _saved_t := 0.0
var show_fps := false
var _fps_clock := 0.0
var _hit_confirm_t := 0.0
var _hit_confirm_heavy := false
var _hp_trail := 1.0
var _st_trail := 1.0

func notify_saved() -> void:
	_saved_t = 1.6

func _ensure_aaa_overlays() -> void:
	if reticle_layer.get_parent() != null:
		return
	reticle_layer.name = "ReticleLayer"
	reticle_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	reticle_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	reticle_layer.draw.connect(_draw_reticle)
	root.add_child(reticle_layer)
	weapon_badge.name = "WeaponBadge"
	weapon_badge.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	weapon_badge.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	weapon_badge.offset_right = -12
	weapon_badge.offset_left = -12
	weapon_badge.offset_bottom = -64
	weapon_badge.offset_top = -86
	weapon_badge.autowrap_mode = TextServer.AUTOWRAP_OFF
	weapon_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var badge_sb := StyleBoxFlat.new()
	badge_sb.bg_color = Color("#0c1416", 0.80)
	badge_sb.border_color = Color("#c99b44")
	badge_sb.set_border_width_all(1)
	badge_sb.set_corner_radius_all(4)
	badge_sb.content_margin_left = 8
	badge_sb.content_margin_right = 8
	badge_sb.content_margin_top = 3
	badge_sb.content_margin_bottom = 3
	weapon_badge.add_theme_stylebox_override("normal", badge_sb)
	weapon_badge.add_theme_font_override("font", FONT_MONO)
	weapon_badge.add_theme_font_size_override("font_size", 11)
	weapon_badge.add_theme_color_override("font_color", Color("#ffd257"))
	weapon_badge.add_theme_color_override("font_shadow_color", DEEP)
	weapon_badge.add_theme_constant_override("shadow_offset_y", 1)
	weapon_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_layer.add_child(weapon_badge)

	# Spirit Stability Bar (top-center below compass, shown only during nearby spirit engagement)
	stability_panel.name = "SpiritStability"
	stability_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stability_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	stability_panel.offset_left = -132; stability_panel.offset_right = 132
	stability_panel.offset_top = 68; stability_panel.offset_bottom = 102
	stability_panel.add_theme_stylebox_override("panel", _box(Color(0.06, 0.10, 0.11, 0.86), OXIDE, 1, 4))
	var stab_col := VBoxContainer.new()
	stab_col.add_theme_constant_override("separation", 2)
	stability_panel.add_child(stab_col)
	stability_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stability_lbl.add_theme_font_override("font", FONT_MONO)
	stability_lbl.add_theme_font_size_override("font_size", 10)
	stability_lbl.add_theme_color_override("font_color", IVORY)
	stab_col.add_child(stability_lbl)
	stability_bar.max_value = 100.0; stability_bar.value = 100.0
	stability_bar.custom_minimum_size = Vector2(220, 7)
	stability_bar.show_percentage = false
	stability_bar.modulate = Color("#5ee3e8")
	stab_col.add_child(stability_bar)
	stability_panel.visible = false
	hud_layer.add_child(stability_panel)

	# Auto-Save Badge (tucked cleanly top-right beside pause button)
	save_badge.name = "SaveBadge"
	save_badge.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	save_badge.offset_left = -180; save_badge.offset_right = -64
	save_badge.offset_top = 18; save_badge.offset_bottom = 42
	save_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	save_badge.add_theme_font_override("font", FONT_MONO)
	save_badge.add_theme_font_size_override("font_size", 11)
	save_badge.add_theme_color_override("font_color", Color("#9ecaa0"))
	save_badge.add_theme_color_override("font_shadow_color", DEEP)
	save_badge.add_theme_constant_override("shadow_offset_y", 1)
	save_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	save_badge.visible = false
	root.add_child(save_badge)

	# Hide-mode Breath Gauge (only visible when hidden_in != "")
	breath_panel.name = "BreathGauge"
	breath_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	breath_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	breath_panel.offset_left = -110; breath_panel.offset_right = 110
	breath_panel.offset_top = -188; breath_panel.offset_bottom = -152
	breath_panel.add_theme_stylebox_override("panel", _box(Color(0.05, 0.10, 0.11, 0.86), MIST, 1, 4))
	var b_col := VBoxContainer.new()
	b_col.add_theme_constant_override("separation", 2)
	breath_panel.add_child(b_col)
	breath_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	breath_lbl.add_theme_font_override("font", FONT_MONO)
	breath_lbl.add_theme_font_size_override("font_size", 10)
	breath_lbl.add_theme_color_override("font_color", PAPER)
	b_col.add_child(breath_lbl)
	breath_bar.max_value = 100.0; breath_bar.value = 100.0
	breath_bar.custom_minimum_size = Vector2(180, 6)
	breath_bar.show_percentage = false
	breath_bar.modulate = Color("#7ef4ff")
	b_col.add_child(breath_bar)
	breath_panel.visible = false
	hud_layer.add_child(breath_panel)

	# +N SP pill badge on the Dossier hotbar button
	if _utility_btns.size() >= 2 and dossier_sp_badge.get_parent() == null:
		var d_btn := _utility_btns[1] as Button
		dossier_sp_badge.name = "SpBadge"
		dossier_sp_badge.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
		dossier_sp_badge.offset_left = -28; dossier_sp_badge.offset_right = 4
		dossier_sp_badge.offset_top = -6; dossier_sp_badge.offset_bottom = 10
		dossier_sp_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var sp_sb := StyleBoxFlat.new()
		sp_sb.bg_color = OXIDE
		sp_sb.border_color = BRASS
		sp_sb.set_border_width_all(1)
		sp_sb.set_corner_radius_all(6)
		dossier_sp_badge.add_theme_stylebox_override("normal", sp_sb)
		dossier_sp_badge.add_theme_font_override("font", FONT_MONO)
		dossier_sp_badge.add_theme_font_size_override("font_size", 9)
		dossier_sp_badge.add_theme_color_override("font_color", Color("#ffe5a3"))
		dossier_sp_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		dossier_sp_badge.visible = false
		d_btn.add_child(dossier_sp_badge)

	_relayout()
	fps_label.name = "FpsOverlay"
	fps_label.position = Vector2(14, 10)
	fps_label.add_theme_font_override("font", FONT_MONO)
	fps_label.add_theme_font_size_override("font_size", 12)
	fps_label.add_theme_color_override("font_color", Color("#7ef4ff"))
	fps_label.add_theme_color_override("font_shadow_color", DEEP)
	fps_label.add_theme_constant_override("shadow_offset_y", 1)
	fps_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fps_label.visible = false
	root.add_child(fps_label)

func toggle_fps_overlay() -> void:
	_ensure_aaa_overlays()
	show_fps = not show_fps
	fps_label.visible = show_fps

func flash_hit_confirm(heavy: bool = false) -> void:
	_hit_confirm_t = 0.22 if heavy else 0.16
	_hit_confirm_heavy = heavy

func _draw_reticle() -> void:
	if host == null: return
	var ctr := reticle_layer.size * 0.5
	var ink := Color("#080d0e")
	var has_target: bool = str(host.get("nearest")) != ""
	var spread := 9.0 if has_target else 5.0
	var col := Color("#ffd257") if has_target else Color(0.92, 0.94, 0.88, 0.72)
	# Crisp center dot + subtle bracket reticle
	reticle_layer.draw_circle(ctr, 2.5, ink)
	reticle_layer.draw_circle(ctr, 1.5, col)
	if has_target:
		for s in [-1.0, 1.0]:
			reticle_layer.draw_line(ctr + Vector2(s * spread, -5), ctr + Vector2(s * spread, 5), col, 2.0)
	# Heavy smash charge arc
	var chg: float = float(host.get("melee_charge_t")) if host.get("melee_charge_t") != null else 0.0
	if chg > 0.05:
		var frac := clampf(chg / 0.32, 0.0, 1.0)
		var cc := Color("#ff6b35") if frac >= 1.0 else Color("#ffd257")
		reticle_layer.draw_arc(ctr, 16.0, -PI * 0.5, -PI * 0.5 + TAU * frac, 20, cc, 2.6)
	# Hit-confirm X flash
	if _hit_confirm_t > 0.0:
		var a := clampf(_hit_confirm_t / 0.18, 0.0, 1.0)
		var hc := Color(1.0, 0.32, 0.22, a) if _hit_confirm_heavy else Color(1.0, 0.88, 0.42, a)
		var r1 := 5.0
		var r2 := 13.0 if _hit_confirm_heavy else 10.0
		for d in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
			reticle_layer.draw_line(ctr + d * r1, ctr + d * r2, hc, 2.8 if _hit_confirm_heavy else 2.0)
	# Directional threat / damage edge arc
	var hr = host.get("horror")
	if hr != null:
		var ti: float = float(hr.threat_intensity)
		var dt_d: float = float(hr.damage_dir_t)
		if ti > 0.12 or dt_d > 0.02:
			var ang: float = float(hr.damage_angle) if dt_d > 0.02 else float(hr.threat_angle)
			var screen_ang := ang - PI * 0.5
			var arc_col := Color(0.95, 0.24, 0.18, clampf(dt_d * 1.4, 0.0, 0.85)) if dt_d > 0.02 else Color(0.45, 0.88, 0.94, ti * 0.52)
			var rad := minf(reticle_layer.size.x, reticle_layer.size.y) * 0.24
			reticle_layer.draw_arc(ctr, rad, screen_ang - 0.36, screen_ang + 0.36, 18, arc_col, 4.5 if dt_d > 0.02 else 3.0)

func _process(dt: float) -> void:
	if host == null:
		return
	_ensure_aaa_overlays()
	if _hit_confirm_t > 0.0:
		_hit_confirm_t = maxf(0.0, _hit_confirm_t - dt)
	if _saved_t > 0.0:
		_saved_t = maxf(0.0, _saved_t - dt)
		save_badge.visible = true
		save_badge.text = host.t("● บันทึกแล้ว", "● SAVED")
		save_badge.modulate.a = clampf(_saved_t * 1.2, 0.0, 1.0)
	elif save_badge.visible:
		save_badge.visible = false
	var hp_f0 := clampf(float(host.hp) / maxf(1.0, float(host.hp_max)), 0.0, 1.0)
	var st_f0 := clampf(float(host.stamina) / maxf(1.0, float(host.stamina_max)), 0.0, 1.0)
	_hp_trail = hp_f0 if hp_f0 > _hp_trail else lerpf(_hp_trail, hp_f0, minf(1.0, dt * 2.2))
	_st_trail = st_f0 if st_f0 > _st_trail else lerpf(_st_trail, st_f0, minf(1.0, dt * 3.0))
	if show_fps:
		_fps_clock -= dt
		if _fps_clock <= 0.0:
			_fps_clock = 0.25
			var qname: String = ["LOW", "STD", "HIGH"][clampi(int(host.quality_step), 0, 2)]
			var fps := Engine.get_frames_per_second()
			var ms := 1000.0 / maxf(1.0, float(fps))
			fps_label.text = "%d FPS · %.1f ms · %s" % [fps, ms, qname]
	var touch_play: bool = host.get("touch_controls") != null and host.touch_controls.is_play_hud_active()
	if touch_play != _last_touch_hud:
		_last_touch_hud = touch_play
		if host.ui != null and host.ui.has_method("set_subtitle_layout"):
			host.ui.set_subtitle_layout(touch_play)
	var show_hud: bool = not host.ui.modal and host.canon == null and host.page not in ["cover", "online", "p00", "done"] and not dossier_open and not wheel_open and host.inv.stage not in ["", "entry"]
	hud_layer.visible = show_hud
	hotbar.visible = not touch_play
	reticle_layer.visible = show_hud and str(host.get("hidden_in")) == ""
	if reticle_layer.visible:
		reticle_layer.queue_redraw()
	var is_hid := show_hud and str(host.get("hidden_in")) != "" and host.p != null
	breath_panel.visible = is_hid
	if is_hid:
		breath_bar.value = float(host.p.breath_left)
		var hb_on: bool = bool(host.p.holding_breath)
		breath_bar.modulate = Color("#ffd257") if hb_on else Color("#7ef4ff")
		breath_lbl.text = host.t("กลั้นหายใจ... [Shift/Space]" if hb_on else "ลมหายใจ · [Shift/Space] กลั้น", "HOLDING BREATH..." if hb_on else "BREATH · Hold [Shift/Space]")
	if wheel_open:
		var ids := Input.get_connected_joypads()
		if not ids.is_empty():
			var sv := Vector2(Input.get_joy_axis(ids[0], JOY_AXIS_LEFT_X), Input.get_joy_axis(ids[0], JOY_AXIS_LEFT_Y))
			if sv.length() < 0.35:
				sv = Vector2(Input.get_joy_axis(ids[0], JOY_AXIS_RIGHT_X), Input.get_joy_axis(ids[0], JOY_AXIS_RIGHT_Y))
			if sv.length() >= 0.45:
				var ang := fposmod(atan2(sv.y, sv.x) + PI * 0.5 + TAU / 16.0, TAU)
				var nh := int(floor(ang / (TAU / 8.0))) % 8
				if nh != wheel_hover:
					wheel_hover = nh
					wheel_canvas.queue_redraw()
	if dossier_open:
		var ids2 := Input.get_connected_joypads()
		if not ids2.is_empty():
			var ry := Input.get_joy_axis(ids2[0], JOY_AXIS_RIGHT_Y)
			var dz: float = host.input_cfg.deadzone() if host.get("input_cfg") != null else 0.15
			if absf(ry) > dz:
				dossier_content.scroll_vertical = maxi(0, dossier_content.scroll_vertical + int(round(ry * dt * 520.0)))
	if toast_age > 0.0:
		toast_age -= dt
		toast_panel.modulate.a = clampf(toast_age * 1.4, 0.0, 1.0)
		if toast_age <= 0.0:
			toast_panel.visible = false
	if show_hud:
		_last_hud_sync += dt
		if _last_hud_sync >= 0.08:
			_last_hud_sync = 0.0
			refresh_hud()


func refresh_hud() -> void:
	if host == null or host.rpg == null:
		return
	compass.queue_redraw()
	var d: Dictionary = host.rpg.district_at(host.p.global_position)
	var w_lbl := "ฝนปรอย" if host.ui.th else "Rain"
	if host.get("open_world") != null:
		var wi: Dictionary = host.open_world.current_weather()
		w_lbl = wi["th"] if host.ui.th else wi["en"]
	var fl_lbl := ("น้ำระดับ %d" if host.ui.th else "Flood Lv.%d") % host.rpg.flood_phase
	district_badge.text = "%s  ·  %s  ·  %s" % [host.t(d["th"], d["en"]), w_lbl, fl_lbl]
	var wk: String = str(host.get("vm_kind"))
	var wname := ""
	match wk:
		"club": wname = "ประแจท่อ" if host.ui.th else "PIPE WRENCH"
		"knife": wname = "มีดอีโต้" if host.ui.th else "E-TO MACHETE"
		"flaregun":
			var fc := int(host.ui.inv_items.has("item_flare_a")) + int(host.ui.inv_items.has("item_flare_b")) + int(host.ui.inv_items.has("item_flare_c"))
			wname = ("ปืนพลุ x%d" if host.ui.th else "FLARE GUN x%d") % fc
		"pbd_flashlight": wname = "ไฟฉาย" if host.ui.th else "FLASHLIGHT"
	weapon_badge.text = ("%s · [V]" % wname) if wname != "" else ""
	if dossier_sp_badge.get_parent() != null:
		var sp_n: int = int(host.rpg.skill_points)
		dossier_sp_badge.visible = sp_n > 0
		dossier_sp_badge.text = "+%d" % sp_n
	var hd = host.get("haunt_director")
	if hd != null and host.p != null and stability_panel.get_parent() != null:
		var sp_info: Dictionary = hd.nearest_engaging_spirit(host.p.global_position, 14.0)
		if sp_info.is_empty():
			stability_panel.visible = false
		else:
			stability_panel.visible = true
			var exp_b: bool = bool(sp_info.get("exposed", false))
			var snm := str(sp_info["name_th"] if host.ui.th else sp_info["name_en"])
			var wt := str(sp_info.get("weak_tool", "tape")).to_upper()
			stability_lbl.text = ("%s · [%s]" % [snm, wt]) + (("  ★ " + host.t("เปิดจุดอ่อน!", "EXPOSED!")) if exp_b else "")
			stability_bar.max_value = maxf(1.0, float(sp_info.get("max_stability", 100.0)))
			stability_bar.value = float(sp_info.get("stability", 100.0))
			stability_bar.modulate = Color("#ffd257") if exp_b else Color("#5ee3e8")
	for mid in _hud_members:
		(_hud_members[mid] as Control).queue_redraw()
	var ic = host.get("input_cfg")
	var pad_on: bool = bool(host.combat_pad) and ic != null
	var psig: String = (ic.resolved_family() + ":" + ic.binding_of("command_wheel") + ":" + ic.binding_of("dossier")) if pad_on else "kb"
	if pad_on != _last_pad_mode or psig != _last_pad_sig:
		_last_pad_mode = pad_on
		_last_pad_sig = psig
		var children := hotbar.get_children()
		if children.size() >= 6:
			var w_btn := children[4] as Button
			var d_btn := children[5] as Button
			for ch in w_btn.get_children():
				if ch is Label:
					(ch as Label).text = ic.token_label(ic.binding_of("command_wheel")) if pad_on else "C"
			for ch in d_btn.get_children():
				if ch is Label and ch != dossier_sp_badge:
					(ch as Label).text = ic.token_label(ic.binding_of("dossier")) if pad_on else "TAB"
	for tid in _tool_btns:
		var btn: Button = _tool_btns[tid]
		var active: bool = host.rpg.active_tool == tid
		var cd := float(host.rpg.tool_cd.get(tid, 0.0))
		btn.add_theme_stylebox_override("normal", _box(Color("#316360") if active else Color(0.08, 0.13, 0.13, 0.88), BRASS if active else Color("#52635e"), 2 if active else 1, 6))
		btn.modulate.a = 0.55 if cd > 0.0 else 1.0
		var ql: Label = btn.get_node("Qty")
		match tid:
			"tape": ql.text = "%d" % host.rpg.batteries if cd <= 0 else "%.0fs" % cd
			"bell": ql.text = "●" if cd <= 0 else "%.0fs" % cd
			"lantern": ql.text = "%d%%" % int(round(host.rpg.lamp_oil))
			"thread": ql.text = "%d/%d" % [host.rpg.sacred_thread, host.rpg.copper_wire]


func _draw_compass() -> void:
	if host == null or host.p == null:
		return
	var w := compass.size.x
	var ink := Color("#080d0e")
	compass.draw_rect(Rect2(3, 7, w, 28), Color(0.03, 0.05, 0.06, 0.90), true)
	compass.draw_rect(Rect2(0, 4, w, 28), Color(0.06, 0.11, 0.12, 0.92), true)
	compass.draw_rect(Rect2(0, 4, w, 28), ink, false, 2.5)
	compass.draw_line(Vector2(0, 32), Vector2(w, 32), Color("#f4c24f"), 2.0)
	var yaw := float(host.p.yaw)
	var cardinals := [["น" if host.ui.th else "N", 0.0], ["อ" if host.ui.th else "E", -PI * 0.5], ["ต" if host.ui.th else "S", PI], ["ตต" if host.ui.th else "W", PI * 0.5]]
	for c in cardinals:
		var rel := wrapf(float(c[1]) - yaw, -PI, PI)
		if absf(rel) < 1.35:
			var x := w * 0.5 - (rel / 1.35) * (w * 0.45)
			compass.draw_line(Vector2(x, 5), Vector2(x, 12), PAPER, 2.0)
			compass.draw_string(FONT_MONO, Vector2(x - 9, 27), str(c[0]), HORIZONTAL_ALIGNMENT_CENTER, 20, 12, ink)
			compass.draw_string(FONT_MONO, Vector2(x - 10, 26), str(c[0]), HORIZONTAL_ALIGNMENT_CENTER, 20, 12, IVORY)
	var tid := ""
	if host.has_method("pinned_target"):
		tid = host.pinned_target()
	if tid == "" and host.guide != null:
		tid = host.guide.pick_target(host.inv.stage, host.inv, host.marks)
	if tid != "" and host.marks.has(tid):
		var target_pos: Vector3 = host.marks[tid].global_position
		var delta: Vector3 = target_pos - host.p.global_position
		var dist := Vector2(delta.x, delta.z).length()
		var ang := atan2(-delta.x, -delta.z)
		var rel2 := clampf(wrapf(ang - yaw, -PI, PI), -1.3, 1.3)
		var qx := w * 0.5 - (rel2 / 1.35) * (w * 0.45)
		var tri := PackedVector2Array([Vector2(qx, 7), Vector2(qx + 7, 15), Vector2(qx, 23), Vector2(qx - 7, 15)])
		compass.draw_colored_polygon(tri, Color("#ffd257"))
		compass.draw_polyline(PackedVector2Array([tri[0], tri[1], tri[2], tri[3], tri[0]]), ink, 2.0)
		compass.draw_string(FONT_MONO, Vector2(qx - 22, 31), "%dm" % int(round(dist)), HORIZONTAL_ALIGNMENT_CENTER, 44, 10, IVORY)
	compass.draw_line(Vector2(w * 0.5, 1), Vector2(w * 0.5, 10), Color("#ff5538"), 3.0)


func _draw_party_card(c: Control, mid: String) -> void:
	if host == null or host.rpg == null:
		return
	var is_ton := mid == "ton"
	var w := c.size.x
	var h := c.size.y
	var ink := Color("#080d0e")
	c.draw_rect(Rect2(2, 2, w - 2, h - 2), Color(0.03, 0.05, 0.06, 0.86), true)
	c.draw_rect(Rect2(0, 0, w - 2, h - 2), Color(0.07, 0.12, 0.13, 0.90), true)
	c.draw_rect(Rect2(0, 0, 4, h - 2), Color("#ffd257") if is_ton else Color("#3b968e"), true)
	c.draw_rect(Rect2(0, 0, w - 2, h - 2), ink, false, 2.0)
	var ptex := _get_portrait(mid)
	var ps := maxf(14.0, h - 6.0)
	if ptex:
		c.draw_rect(Rect2(6, 2, ps, ps), ink, false, 1.5)
		c.draw_texture_rect(ptex, Rect2(6, 2, ps, ps), false)
	var tx := ps + 11.0
	var meta: Dictionary = RPGStateScript.PARTY_META[mid]
	var name_s := str(meta["name_th"] if host.ui.th else meta["name_en"])
	if is_ton:
		var ty := roundf(h * 0.31)
		c.draw_string(FONT_DISPLAY, Vector2(tx + 1, ty + 1), "%s Lv.%d" % [name_s, host.rpg.level], HORIZONTAL_ALIGNMENT_LEFT, w - tx - 44, 12, ink)
		c.draw_string(FONT_DISPLAY, Vector2(tx, ty), "%s Lv.%d" % [name_s, host.rpg.level], HORIZONTAL_ALIGNMENT_LEFT, w - tx - 44, 12, IVORY)
		if host.rpg.skill_points > 0:
			c.draw_string(FONT_MONO, Vector2(w - 48, ty), "+%dSP" % host.rpg.skill_points, HORIZONTAL_ALIGNMENT_RIGHT, 40, 10, Color("#ffd257"))
		var hp_f := clampf(float(host.hp) / maxf(1.0, float(host.hp_max)), 0.0, 1.0)
		var st_f := clampf(float(host.stamina) / maxf(1.0, float(host.stamina_max)), 0.0, 1.0)
		var dr_f := clampf(float(host.horror.dread), 0.0, 1.0) if host.horror else 0.0
		var bw := maxf(24.0, w - tx - 9.0)
		var y_hp := roundf(h * 0.42)
		var h_hp := maxf(5.0, roundf(h * 0.16))
		var y_st := roundf(h * 0.64)
		var h_st := maxf(4.0, roundf(h * 0.12))
		var y_dr := roundf(h * 0.81)
		var h_dr := maxf(3.0, roundf(h * 0.10))
		# HP bar with smooth delayed damage trail
		c.draw_rect(Rect2(tx, y_hp, bw, h_hp), Color("#1f0f0d"), true)
		c.draw_rect(Rect2(tx, y_hp, bw * maxf(hp_f, _hp_trail), h_hp), Color("#ffd257"), true)
		c.draw_rect(Rect2(tx, y_hp, bw * hp_f, h_hp), Color("#e64833"), true)
		c.draw_rect(Rect2(tx, y_hp, bw, h_hp), ink, false, 1.2)
		# Stamina bar with delayed spend trail
		c.draw_rect(Rect2(tx, y_st, bw, h_st), Color("#0d2224"), true)
		c.draw_rect(Rect2(tx, y_st, bw * maxf(st_f, _st_trail), h_st), Color("#b4f6fa"), true)
		c.draw_rect(Rect2(tx, y_st, bw * st_f, h_st), Color("#5ee3e8"), true)
		c.draw_rect(Rect2(tx, y_st, bw, h_st), ink, false, 1.2)
		# Dread bar (fiery marigold)
		c.draw_rect(Rect2(tx, y_dr, bw, h_dr), Color("#19140d"), true)
		c.draw_rect(Rect2(tx, y_dr, bw * dr_f, h_dr), Color("#ffd257"), true)
		c.draw_rect(Rect2(tx, y_dr, bw, h_dr), ink, false, 1.0)
	else:
		var tval := int(host.rpg.member_trust.get(mid, 50))
		var band: Dictionary = host.rpg.trust_band(tval)
		var base_y := roundf(h * 0.68)
		c.draw_string(FONT_BODY, Vector2(tx, base_y), name_s, HORIZONTAL_ALIGNMENT_LEFT, 54, 11, IVORY)
		c.draw_circle(Vector2(w - 12, h * 0.48), 5.0, ink)
		c.draw_circle(Vector2(w - 12, h * 0.48), 3.4, Color(str(band["col"])))
		var status_s := ""
		if host.get("party_ai") != null and host.party_ai.has_method("state_label"):
			status_s = str(host.party_ai.state_label(mid, host.ui.th))
		if status_s == "":
			status_s = str(host.rpg.member_order.get(mid, "follow")).to_upper().left(6)
		c.draw_string(FONT_MONO, Vector2(tx + 44, base_y), status_s, HORIZONTAL_ALIGNMENT_LEFT, maxf(32.0, w - tx - 62.0), 9, Color("#7ef4ff"))


# ---------- 8-Way Radial Command Wheel ----------
func toggle_command_wheel() -> void:
	if dossier_open:
		return
	if wheel_open:
		close_command_wheel()
		return
	if host == null or host.ui.modal or host.canon != null or host.inv.stage in ["", "entry", "fight"]:
		return
	wheel_open = true
	_prev_locked = host.p.locked
	_prev_mouse = Input.mouse_mode
	host.p.locked = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	wheel_overlay.visible = true
	wheel_canvas.queue_redraw()


func close_command_wheel() -> void:
	if not wheel_open:
		return
	wheel_open = false
	wheel_overlay.visible = false
	if host and host.p:
		host.p.locked = _prev_locked
		Input.mouse_mode = _prev_mouse


func _on_wheel_input(ev: InputEvent) -> void:
	if not wheel_open:
		return
	var center := wheel_overlay.size * 0.5
	if ev is InputEventMouseMotion:
		var d: Vector2 = ev.position - center
		if d.length() > 28.0:
			var ang := fposmod(atan2(d.y, d.x) + PI * 0.5 + TAU / 16.0, TAU)
			wheel_hover = int(floor(ang / (TAU / 8.0))) % 8
			wheel_canvas.queue_redraw()
	elif ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
		_commit_wheel_order(wheel_hover)
	elif ev is InputEventScreenDrag:
		var d2: Vector2 = ev.position - center
		if d2.length() > 24.0:
			var ang2 := fposmod(atan2(d2.y, d2.x) + PI * 0.5 + TAU / 16.0, TAU)
			wheel_hover = int(floor(ang2 / (TAU / 8.0))) % 8
			wheel_canvas.queue_redraw()
	elif ev is InputEventScreenTouch:
		var d3: Vector2 = ev.position - center
		var r_out := minf(wheel_overlay.size.x, wheel_overlay.size.y) * 0.38
		if d3.length() > 24.0 and d3.length() <= r_out:
			var ang3 := fposmod(atan2(d3.y, d3.x) + PI * 0.5 + TAU / 16.0, TAU)
			wheel_hover = int(floor(ang3 / (TAU / 8.0))) % 8
			wheel_canvas.queue_redraw()
			if not ev.pressed:
				_commit_wheel_order(wheel_hover)
		elif ev.pressed and d3.length() > r_out:
			close_command_wheel()
	elif ev is InputEventKey and ev.pressed and not ev.echo:
		handle_wheel_key(ev.keycode)


func handle_wheel_pad(action_id: String, ev: InputEvent) -> bool:
	if not wheel_open:
		return false
	if action_id in ["back", "command_wheel"]:
		close_command_wheel()
		return true
	if action_id == "interact":
		_commit_wheel_order(wheel_hover)
		return true
	if ev is InputEventJoypadButton and ev.pressed:
		var bi := int((ev as InputEventJoypadButton).button_index)
		if bi == JOY_BUTTON_DPAD_RIGHT or bi == JOY_BUTTON_DPAD_DOWN:
			wheel_hover = (wheel_hover + 1) % 8
			wheel_canvas.queue_redraw()
			return true
		elif bi == JOY_BUTTON_DPAD_LEFT or bi == JOY_BUTTON_DPAD_UP:
			wheel_hover = posmod(wheel_hover - 1, 8)
			wheel_canvas.queue_redraw()
			return true
	return false


func handle_wheel_key(keycode: int) -> bool:
	if not wheel_open:
		return false
	if keycode == KEY_ESCAPE or keycode == KEY_C:
		close_command_wheel()
		return true
	if keycode >= KEY_1 and keycode <= KEY_8:
		_commit_wheel_order(keycode - KEY_1)
		return true
	return false


func _commit_wheel_order(idx: int) -> void:
	var ord: Dictionary = RPGStateScript.COMMAND_ORDERS[clampi(idx, 0, 7)]
	if host and host.rpg:
		host.rpg.set_order(str(ord["id"]), host)
		show_toast(host.t("คำสั่งทีม: %s" % ord["th"], "ORDER: %s" % ord["en"]), "xp")
	close_command_wheel()


func _draw_wheel() -> void:
	var c := wheel_canvas.size * 0.5
	var r_out := minf(wheel_canvas.size.x, wheel_canvas.size.y) * 0.34
	var r_in := r_out * 0.38
	var ink := Color("#080d0e")
	wheel_canvas.draw_circle(c + Vector2(4, 4), r_out + 15, Color(0.03, 0.05, 0.06, 0.85))
	wheel_canvas.draw_circle(c, r_out + 13, Color(0.05, 0.10, 0.11, 0.94))
	wheel_canvas.draw_arc(c, r_out + 15, 0, TAU, 48, ink, 5.0)
	wheel_canvas.draw_arc(c, r_out + 12, 0, TAU, 48, Color("#ffd257"), 2.4)
	wheel_canvas.draw_circle(c, r_in, INK)
	wheel_canvas.draw_arc(c, r_in + 2, 0, TAU, 36, ink, 4.0)
	wheel_canvas.draw_arc(c, r_in, 0, TAU, 36, PAPER, 1.8)
	for i in 8:
		var a0 := -PI * 0.5 + i * (TAU / 8.0) - TAU / 16.0
		var a_mid := -PI * 0.5 + i * (TAU / 8.0)
		var ord: Dictionary = RPGStateScript.COMMAND_ORDERS[i]
		var is_sel := i == wheel_hover
		var p := c + Vector2(cos(a_mid), sin(a_mid)) * ((r_in + r_out) * 0.52)
		if is_sel:
			wheel_canvas.draw_circle(p + Vector2(2, 2), 44, Color(0.03, 0.05, 0.06, 0.85))
			wheel_canvas.draw_circle(p, 42, Color(0.82, 0.28, 0.18, 0.78))
			wheel_canvas.draw_arc(p, 44, 0, TAU, 24, ink, 4.0)
			wheel_canvas.draw_arc(p, 42, 0, TAU, 24, Color("#ffd257"), 2.4)
		var ic := _get_icon(str(ord["icon"]))
		if ic:
			wheel_canvas.draw_texture_rect(ic, Rect2(p - Vector2(16, 22), Vector2(32, 32)), false)
		var lbl := str(ord["th"] if host and host.ui.th else ord["en"])
		wheel_canvas.draw_string(FONT_BODY, p + Vector2(-45, 23), lbl, HORIZONTAL_ALIGNMENT_CENTER, 92, 13, ink)
		wheel_canvas.draw_string(FONT_BODY, p + Vector2(-46, 22), lbl, HORIZONTAL_ALIGNMENT_CENTER, 92, 13, IVORY if is_sel else PAPER)
		var line_end := c + Vector2(cos(a0), sin(a0)) * r_out
		var line_st := c + Vector2(cos(a0), sin(a0)) * r_in
		wheel_canvas.draw_line(line_st, line_end, ink, 2.5)
	var sel_ord: Dictionary = RPGStateScript.COMMAND_ORDERS[wheel_hover]
	wheel_canvas.draw_string(FONT_DISPLAY, c + Vector2(-69, 7), str(sel_ord["th"] if host and host.ui.th else sel_ord["en"]), HORIZONTAL_ALIGNMENT_CENTER, 140, 17, ink)
	wheel_canvas.draw_string(FONT_DISPLAY, c + Vector2(-70, 6), str(sel_ord["th"] if host and host.ui.th else sel_ord["en"]), HORIZONTAL_ALIGNMENT_CENTER, 140, 17, IVORY)
	if host != null and bool(host.combat_pad) and host.get("input_cfg") != null:
		var ic = host.input_cfg
		var hint := "%s %s  ·  %s %s" % [ic.glyph_for("interact"), host.t("ยืนยัน", "Confirm"), ic.glyph_for("back"), host.t("ปิด", "Close")]
		wheel_canvas.draw_string(FONT_MONO, Vector2(c.x - 160, c.y + r_out + 34), hint, HORIZONTAL_ALIGNMENT_CENTER, 320, 13, PAPER)


const DOSSIER_TAB_ORDER: Array[String] = ["map", "quests", "inventory", "party", "evidence"]

func handle_dossier_pad(action_id: String) -> bool:
	if not dossier_open:
		return false
	if action_id in ["back", "dossier"]:
		close_dossier()
		return true
	if action_id == "brace_ward":
		var idx := posmod(DOSSIER_TAB_ORDER.find(dossier_tab) - 1, DOSSIER_TAB_ORDER.size())
		dossier_tab = DOSSIER_TAB_ORDER[idx]
		dossier_msg.visible = false
		_rebuild_dossier()
		return true
	if action_id == "command_wheel":
		var idx := (DOSSIER_TAB_ORDER.find(dossier_tab) + 1) % DOSSIER_TAB_ORDER.size()
		dossier_tab = DOSSIER_TAB_ORDER[idx]
		dossier_msg.visible = false
		_rebuild_dossier()
		return true
	if action_id == "interact":
		var focused := get_viewport().gui_get_focus_owner()
		if focused is Button:
			(focused as Button).pressed.emit()
			return true
	return false


func _find_first_enabled_btn(n: Node) -> Button:
	for ch in n.get_children():
		if ch is Button and not (ch as Button).disabled and (ch as Button).is_visible_in_tree():
			return ch as Button
		var sub := _find_first_enabled_btn(ch)
		if sub != null:
			return sub
	return null


# ---------- 5-Tab Field Dossier ----------
func open_dossier(tab: String = "map") -> void:
	if host == null or host.inv.stage in ["", "entry"] or host.page in ["cover", "online", "p00", "done"]:
		return
	if wheel_open:
		close_command_wheel()
	if not dossier_open:
		_prev_locked = host.p.locked
		_prev_mouse = Input.mouse_mode
	dossier_open = true
	dossier_tab = tab
	host.p.locked = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	dossier_backdrop.visible = true
	dossier_panel.visible = true
	dossier_msg.visible = false
	_relayout()
	_rebuild_dossier()


func close_dossier() -> void:
	if not dossier_open:
		return
	dossier_open = false
	dossier_backdrop.visible = false
	dossier_panel.visible = false
	if host and host.p and not host.ui.modal and host.canon == null:
		host.p.locked = false
		if not DisplayServer.is_touchscreen_available():
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	refresh_hud()


func _dossier_note(msg: String) -> void:
	dossier_msg.text = msg
	dossier_msg.visible = true


func _clear_node(n: Node) -> void:
	while n.get_child_count() > 0:
		var ch := n.get_child(0)
		n.remove_child(ch)
		ch.queue_free()


func _rebuild_dossier() -> void:
	dossier_title.text = host.t("แฟ้มภาคสนาม · คลองตาล ๒๕๔๗", "FIELD DOSSIER · KHLONG TAN 2004")
	_clear_node(dossier_tabs_bar)
	_clear_node(dossier_body)

	var tabs := [
		["map", "แผนที่", "Map", "tab_map"],
		["quests", "ภารกิจ", "Quests", "tab_quests"],
		["inventory", "กระเป๋า/คราฟต์", "Gear & Craft", "tab_inventory"],
		["party", "ทีม/สกิล", "Party & Skills", "tab_party"],
		["evidence", "หลักฐาน/ผี", "Clues & Ghosts", "tab_evidence"],
	]
	var narrow_tabs := dossier_panel.size.x < 560.0
	var active_tab_btn: Button = null
	for tb in tabs:
		var tid: String = tb[0]
		var b := Button.new()
		b.text = host.t(tb[1], tb[2])
		if not narrow_tabs:
			b.icon = _get_icon(tb[3])
			b.expand_icon = false
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_style_btn(b, dossier_tab == tid, true)
		if dossier_tab == tid:
			active_tab_btn = b
		b.pressed.connect(func():
			if host != null and host.get("ambience") != null and host.ambience.has_method("play_sfx"):
				host.ambience.play_sfx("res://assets/audio/ui_click.ogg", -14.0, 0.04, 0.03)
			dossier_tab = tid
			dossier_msg.visible = false
			_rebuild_dossier()
		)
		dossier_tabs_bar.add_child(b)

	match dossier_tab:
		"map": _render_map_tab()
		"quests": _render_quests_tab()
		"inventory": _render_inventory_tab()
		"party": _render_party_tab()
		"evidence": _render_evidence_tab()

	var fb := _find_first_enabled_btn(dossier_body)
	if fb != null:
		_focus_later.call_deferred(fb)
	elif active_tab_btn != null:
		_focus_later.call_deferred(active_tab_btn)


func _focus_later(b: Button) -> void:
	if is_instance_valid(b) and b.is_inside_tree() and b.is_visible_in_tree() and dossier_open:
		b.grab_focus()


func _render_map_tab() -> void:
	var narrow := dossier_panel.size.x < 680
	var layout := BoxContainer.new()
	layout.vertical = narrow
	layout.add_theme_constant_override("separation", 12)
	dossier_body.add_child(layout)

	# Interactive Survey Map
	var mc := Control.new()
	mc.custom_minimum_size = Vector2(minf(380.0, maxf(220.0, root.get_viewport_rect().size.x - 56.0)), 475 if not narrow else 340)
	mc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mc.draw.connect(func(): _draw_survey_map(mc))
	_map_ctrl = mc
	layout.add_child(mc)

	# District Fast-Travel Ledger
	var side := VBoxContainer.new()
	side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	side.add_theme_constant_override("separation", 6)
	layout.add_child(side)
	var hdr := Label.new()
	hdr.text = host.t("เขตพื้นที่และการเดินทางเร็ว (%d / %d)" % [host.rpg.discovered_districts.size(), RPGStateScript.DISTRICTS.size()], "DISTRICTS & FAST TRAVEL (%d / %d)" % [host.rpg.discovered_districts.size(), RPGStateScript.DISTRICTS.size()])
	hdr.add_theme_font_override("font", FONT_DISPLAY)
	hdr.add_theme_font_size_override("font_size", 18)
	hdr.add_theme_color_override("font_color", BRASS)
	side.add_child(hdr)

	for d in RPGStateScript.DISTRICTS:
		var did: String = d["id"]
		var found: bool = host.rpg.discovered_districts.has(did)
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", _box(Color("#1e2e2d") if found else Color("#141c1c"), TEAL if found else Color("#354240"), 1, 9))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		card.add_child(row)
		var tx := VBoxContainer.new()
		tx.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(tx)
		var nm := Label.new()
		nm.text = host.t(d["th"], d["en"]) if found else host.t("??? (ยังไม่ค้นพบ)", "??? (Undiscovered)")
		nm.add_theme_font_override("font", FONT_DISPLAY)
		nm.add_theme_font_size_override("font_size", 16)
		nm.add_theme_color_override("font_color", IVORY if found else Color("#6e7a78"))
		tx.add_child(nm)
		var ds := Label.new()
		ds.text = host.t(d["desc_th"], d["desc_en"]) if found else host.t("เดินสำรวจเพื่อปลดล็อกจุดเดินทาง", "Explore this area to unlock fast travel.")
		ds.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ds.add_theme_font_size_override("font_size", 12)
		ds.add_theme_color_override("font_color", PAPER)
		tx.add_child(ds)
		var btn := Button.new()
		btn.text = host.t("เดินทาง", "Travel")
		btn.disabled = not found
		_style_btn(btn, found, true)
		btn.pressed.connect(func():
			var gate: Dictionary = host.rpg.can_fast_travel(did, host)
			if gate["ok"]:
				host.rpg.fast_travel(did, host)
				close_dossier()
			else:
				_dossier_note(host.t(gate["reason_th"], gate["reason_en"]))
		)
		row.add_child(btn)
		side.add_child(card)


func _draw_survey_map(mc: Control) -> void:
	if _map_tex == null:
		return
	var r := Rect2(Vector2.ZERO, mc.size)
	# Preserve aspect ratio
	var aspect := float(_map_tex.get_width()) / float(_map_tex.get_height())
	var dw := minf(r.size.x, r.size.y * aspect)
	var dh := dw / aspect
	var ox := (r.size.x - dw) * 0.5
	var oy := (r.size.y - dh) * 0.5
	var mrect := Rect2(ox, oy, dw, dh)
	mc.draw_texture_rect(_map_tex, mrect, false)
	mc.draw_rect(mrect, BRASS, false, 2.0)

	# Helper to project world XZ -> map pixels
	var proj := func(wp: Vector3) -> Vector2:
		var u := clampf((wp.x - WORLD_X_MIN) / (WORLD_X_MAX - WORLD_X_MIN), 0.0, 1.0)
		var v := clampf((wp.z - WORLD_Z_MIN) / (WORLD_Z_MAX - WORLD_Z_MIN), 0.0, 1.0)
		return Vector2(mrect.position.x + u * mrect.size.x, mrect.position.y + v * mrect.size.y)

	# District discovery badges
	for d in RPGStateScript.DISTRICTS:
		var dp: Vector2 = proj.call(d["travel"])
		var found: bool = host.rpg.discovered_districts.has(d["id"])
		mc.draw_circle(dp, 6.0, TEAL if found else Color(0.15, 0.2, 0.2, 0.6))
		mc.draw_arc(dp, 6.0, 0, TAU, 16, IVORY if found else PAPER, 1.4)

	# Sanctuary beacons & cursed totems
	for mk in host.marks:
		var ks := str(mk)
		if ks.begins_with("lamp_gen_"):
			var bp: Vector2 = proj.call(host.marks[mk].global_position)
			var lit: bool = host.rpg.lit_beacons.has(ks)
			mc.draw_circle(bp, 5.2, Color("#ffcf66") if lit else Color("#3b4444"))
			mc.draw_arc(bp, 5.2, 0, TAU, 12, IVORY if lit else BRASS, 1.4)
		elif ks.begins_with("totem_") and not host.rpg.purged_totems.has(ks):
			var tp: Vector2 = proj.call(host.marks[mk].global_position)
			mc.draw_colored_polygon(PackedVector2Array([tp + Vector2(0, -6), tp + Vector2(6, 5), tp + Vector2(-6, 5)]), Color("#c84332"))
			mc.draw_polyline(PackedVector2Array([tp + Vector2(0, -6), tp + Vector2(6, 5), tp + Vector2(-6, 5), tp + Vector2(0, -6)]), IVORY, 1.2)
		elif ks.begins_with("stash_") and float(host.rpg.survey_reveal_t) > 0.0 and not host.rpg.looted_stashes.has(ks):
			var sp2: Vector2 = proj.call(host.marks[mk].global_position)
			mc.draw_rect(Rect2(sp2 - Vector2(3.5, 3.5), Vector2(7.0, 7.0)), Color("#ffd166"), true)
			mc.draw_rect(Rect2(sp2 - Vector2(3.5, 3.5), Vector2(7.0, 7.0)), INK, false, 1.0)
	if float(host.rpg.survey_reveal_t) > 0.0 and host.get("haunt_director") != null:
		for sm in host.haunt_director.survey_markers():
			var gp: Vector2 = proj.call(sm["pos"])
			var gc := Color("#ff5b3b") if bool(sm.get("active", false)) else Color("#6ff2ea")
			mc.draw_arc(gp, 6.5, 0, TAU, 14, gc, 1.8)

	# Active objective pin
	var tid := ""
	if host.has_method("pinned_target"):
		tid = host.pinned_target()
	if tid == "" and host.guide != null:
		tid = host.guide.pick_target(host.inv.stage, host.inv, host.marks)
	if tid != "" and host.marks.has(tid):
		var qp: Vector2 = proj.call(host.marks[tid].global_position)
		mc.draw_colored_polygon(PackedVector2Array([qp + Vector2(0, -10), qp + Vector2(8, 0), qp + Vector2(0, 10), qp + Vector2(-8, 0)]), OXIDE)
		mc.draw_arc(qp, 11.0, 0, TAU, 20, IVORY, 1.5)

	# Player position + facing marker
	if host.p != null:
		var pp: Vector2 = proj.call(host.p.global_position)
		mc.draw_circle(pp, 7.5, BRASS)
		mc.draw_arc(pp, 7.5, 0, TAU, 18, INK, 2.0)
		var fwd := Vector2(-sin(host.p.yaw), -cos(host.p.yaw)) * 15.0
		mc.draw_line(pp, pp + fwd, INK, 2.6)


func _render_quests_tab() -> void:
	var quests: Array = host.rpg.get_quests(host)
	for q in quests:
		var is_main: bool = q["kind"] == "main"
		var done: bool = q["status"] == "done"
		var pinned: bool = host.rpg.pinned_quest_id == q["id"]
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", _box(Color("#253634") if is_main else Color("#1b2928"), BRASS if pinned else (OXIDE if is_main else Color("#4a5d59")), 2 if pinned or is_main else 1, 9))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		card.add_child(row)
		var tx := VBoxContainer.new()
		tx.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(tx)
		var badge := "✓ " if done else ("◆ " if is_main else "◇ ")
		var lbl := Label.new()
		lbl.text = badge + host.t(q["title_th"], q["title_en"])
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl.add_theme_font_override("font", FONT_DISPLAY if is_main else FONT_BODY)
		lbl.add_theme_font_size_override("font_size", 17 if is_main else 15)
		lbl.add_theme_color_override("font_color", Color("#9ecaa0") if done else (IVORY if is_main else PAPER))
		tx.add_child(lbl)
		var dlabel := Label.new()
		dlabel.text = host.t(q["desc_th"], q["desc_en"])
		dlabel.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		dlabel.add_theme_font_size_override("font_size", 13)
		dlabel.add_theme_color_override("font_color", MIST)
		tx.add_child(dlabel)
		if not done and str(q["target"]) != "":
			var pb := Button.new()
			pb.text = host.t("ปักหมุด" if not pinned else "กำลังตาม", "Pin" if not pinned else "Pinned")
			_style_btn(pb, pinned, true)
			pb.pressed.connect(func():
				host.rpg.pinned_quest_id = q["id"]
				_dossier_note(host.t("ปักหมุดเข็มทิศไปยัง: %s" % q["title_th"], "Compass pinned to: %s" % q["title_en"]))
				_rebuild_dossier()
			)
			row.add_child(pb)
		dossier_body.add_child(card)


func _render_inventory_tab() -> void:
	# Tactical Resources Summary
	var res_panel := PanelContainer.new()
	res_panel.add_theme_stylebox_override("panel", _box(Color("#1f2e2d"), BRASS, 1, 10))
	var rl := Label.new()
	rl.text = host.t(
		"เครื่องราง: %d   ·   ถ่าน AA: %d   ·   น้ำมันตะเกียง: %d%% (%d)   ·   สายสิญจน์: %d   ·   ลวดทองแดง: %d   ·   สมุนไพร: %d" % [host.rpg.relic_count, host.rpg.batteries, int(round(host.rpg.lamp_oil)), host.rpg.lamp_oil_unit, host.rpg.sacred_thread, host.rpg.copper_wire, host.rpg.herbs_stock],
		"Relics: %d   ·   Batteries: %d   ·   Lamp Oil: %d%% (%d)   ·   Thread: %d   ·   Copper: %d   ·   Herbs: %d" % [host.rpg.relic_count, host.rpg.batteries, int(round(host.rpg.lamp_oil)), host.rpg.lamp_oil_unit, host.rpg.sacred_thread, host.rpg.copper_wire, host.rpg.herbs_stock]
	)
	rl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rl.add_theme_font_override("font", FONT_MONO)
	rl.add_theme_font_size_override("font_size", 13)
	rl.add_theme_color_override("font_color", IVORY)
	res_panel.add_child(rl)
	dossier_body.add_child(res_panel)

	var h_upg := Label.new()
	h_upg.text = host.t("แท่นอัปเกรดเครื่องราง (Relic Upgrade Bench)", "RELIC UPGRADE BENCH")
	h_upg.add_theme_font_override("font", FONT_DISPLAY)
	h_upg.add_theme_font_size_override("font_size", 18)
	h_upg.add_theme_color_override("font_color", Color("#ffd257"))
	dossier_body.add_child(h_upg)

	for u in RelicUpgrades.all():
		var uid: String = str(u["id"])
		var owned_u: bool = host.rpg.unlocked_upgrades.has(uid)
		var can_u: bool = RelicUpgrades.can_buy(uid, host.rpg)
		var ucard := PanelContainer.new()
		ucard.add_theme_stylebox_override("panel", _box(Color("#243330") if owned_u else Color("#1c2827"), Color("#9ecaa0") if owned_u else (BRASS if can_u else Color("#3b4745")), 1, 8))
		var urow := HBoxContainer.new()
		ucard.add_child(urow)
		var utx := VBoxContainer.new()
		utx.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		urow.add_child(utx)
		var unm := Label.new()
		unm.text = ("✓ " if owned_u else "") + host.t(str(u["th"]), str(u["en"]))
		unm.add_theme_font_override("font", FONT_DISPLAY)
		unm.add_theme_font_size_override("font_size", 16)
		unm.add_theme_color_override("font_color", Color("#9ecaa0") if owned_u else (IVORY if can_u else Color("#8a9592")))
		utx.add_child(unm)
		var uds := Label.new()
		uds.text = host.t(str(u["desc_th"]), str(u["desc_en"])) + "  ·  " + host.t("ใช้ %d เครื่องราง" % int(u["cost"]), "%d Relic(s)" % int(u["cost"]))
		uds.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		uds.add_theme_font_size_override("font_size", 12)
		uds.add_theme_color_override("font_color", PAPER)
		utx.add_child(uds)
		var ub := Button.new()
		ub.text = host.t("มีแล้ว" if owned_u else "อัปเกรด", "Owned" if owned_u else "Upgrade")
		ub.disabled = owned_u or not can_u
		_style_btn(ub, can_u and not owned_u, true)
		ub.pressed.connect(func():
			if RelicUpgrades.buy(uid, host.rpg, host):
				_dossier_note(host.t("อัปเกรดสำเร็จ: %s" % str(u["th"]), "Upgraded: %s" % str(u["en"])))
				_rebuild_dossier()
		)
		urow.add_child(ub)
		dossier_body.add_child(ucard)

	var h_craft := Label.new()
	h_craft.text = host.t("คราฟต์ภาคสนาม (Field Crafting)", "FIELD CRAFTING")
	h_craft.add_theme_font_override("font", FONT_DISPLAY)
	h_craft.add_theme_font_size_override("font_size", 18)
	h_craft.add_theme_color_override("font_color", BRASS)
	dossier_body.add_child(h_craft)

	for r in RPGStateScript.CRAFT_RECIPES:
		var ok: bool = host.rpg.can_craft(r["id"], host)
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", _box(Color("#1b2b29"), TEAL if ok else Color("#3b4745"), 1, 8))
		var row := HBoxContainer.new()
		card.add_child(row)
		var tx := VBoxContainer.new()
		tx.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(tx)
		var nm := Label.new()
		nm.text = host.t(r["th"], r["en"])
		nm.add_theme_font_override("font", FONT_DISPLAY)
		nm.add_theme_font_size_override("font_size", 16)
		nm.add_theme_color_override("font_color", IVORY if ok else Color("#8a9592"))
		tx.add_child(nm)
		var ds := Label.new()
		ds.text = host.t(r["desc_th"], r["desc_en"])
		ds.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ds.add_theme_font_size_override("font_size", 12)
		ds.add_theme_color_override("font_color", PAPER)
		tx.add_child(ds)
		var cb := Button.new()
		cb.text = host.t("สร้าง", "Craft")
		cb.disabled = not ok
		_style_btn(cb, ok, true)
		var rid: String = r["id"]
		cb.pressed.connect(func():
			if host.rpg.craft(rid, host):
				_dossier_note(host.t("สร้างสำเร็จ: %s" % r["th"], "Crafted: %s" % r["en"]))
				_rebuild_dossier()
		)
		row.add_child(cb)
		dossier_body.add_child(card)

	var h_inv := Label.new()
	h_inv.text = host.t("สิ่งของที่พกติดตัว (%d)" % host.ui.inv_items.size(), "CARRIED ITEMS (%d)" % host.ui.inv_items.size())
	h_inv.add_theme_font_override("font", FONT_DISPLAY)
	h_inv.add_theme_font_size_override("font_size", 18)
	h_inv.add_theme_color_override("font_color", BRASS)
	dossier_body.add_child(h_inv)
	if host.ui.inv_items.is_empty():
		var empty := Label.new()
		empty.text = host.t("ยังไม่มีสิ่งของพิเศษในกระเป๋า", "No field items collected yet.")
		empty.add_theme_color_override("font_color", MIST)
		dossier_body.add_child(empty)
	else:
		for iid in host.ui.inv_items:
			var it := Label.new()
			var src_lbl = host.ui.inv_items[iid]
			it.text = "◈  " + (src_lbl.text if src_lbl is Label else str(iid))
			it.add_theme_color_override("font_color", PAPER)
			dossier_body.add_child(it)


func _render_party_tab() -> void:
	# Character selector buttons
	var sel_row := HBoxContainer.new()
	sel_row.add_theme_constant_override("separation", 6)
	dossier_body.add_child(sel_row)
	for mid in RPGStateScript.PARTY_ORDER:
		var meta: Dictionary = RPGStateScript.PARTY_META[mid]
		var mb := Button.new()
		mb.text = host.t(meta["name_th"], meta["name_en"])
		mb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_style_btn(mb, selected_member == mid, true)
		var id_cap: String = mid
		mb.pressed.connect(func():
			selected_member = id_cap
			_rebuild_dossier()
		)
		sel_row.add_child(mb)

	# Selected character dossier card
	var m: Dictionary = RPGStateScript.PARTY_META[selected_member]
	var tval := int(host.rpg.member_trust.get(selected_member, 50))
	var band: Dictionary = host.rpg.trust_band(tval)
	var header := PanelContainer.new()
	header.add_theme_stylebox_override("panel", _box(Color("#1d2c2b"), BRASS, 1, 10))
	var hr := HBoxContainer.new()
	hr.add_theme_constant_override("separation", 12)
	header.add_child(hr)
	var port := TextureRect.new()
	port.texture = _get_portrait(selected_member)
	port.custom_minimum_size = Vector2(92, 92)
	port.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	port.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	hr.add_child(port)
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hr.add_child(info)
	var nm := Label.new()
	nm.text = "%s (%d)  —  %s" % [host.t(m["name_th"], m["name_en"]), int(m["age"]), host.t(m["role_th"], m["role_en"])]
	nm.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	nm.add_theme_font_override("font", FONT_DISPLAY)
	nm.add_theme_font_size_override("font_size", 19)
	nm.add_theme_color_override("font_color", IVORY)
	info.add_child(nm)
	var bio := Label.new()
	bio.text = host.t(m["bio_th"], m["bio_en"])
	bio.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	bio.add_theme_font_size_override("font_size", 13)
	bio.add_theme_color_override("font_color", PAPER)
	info.add_child(bio)
	var stats := Label.new()
	stats.text = host.t(
		"ระดับทีม: Lv.%d (%d/%d XP)  ·  แต้มสกิลคงเหลือ: %d  ·  ความไว้ใจ: %d (%s)" % [host.rpg.level, host.rpg.insight_xp, host.rpg.xp_for_next_level(), host.rpg.skill_points, tval, band["th"]],
		"Insight Lv.%d (%d/%d XP)  ·  Skill Points: %d  ·  Trust: %d (%s)" % [host.rpg.level, host.rpg.insight_xp, host.rpg.xp_for_next_level(), host.rpg.skill_points, tval, band["en"]]
	)
	stats.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stats.add_theme_font_override("font", FONT_MONO)
	stats.add_theme_font_size_override("font_size", 12)
	stats.add_theme_color_override("font_color", BRASS)
	info.add_child(stats)
	dossier_body.add_child(header)

	# 3-Branch Skill Tree Grid
	var skills: Array = host.rpg.all_skills_for(selected_member)
	var branches := {}
	for sk in skills:
		var bid := str(sk["branch"])
		if not branches.has(bid):
			branches[bid] = []
		branches[bid].append(sk)
	var grid: BoxContainer = HBoxContainer.new() if dossier_panel.size.x >= 680 else VBoxContainer.new()
	grid.add_theme_constant_override("separation", 8)
	dossier_body.add_child(grid)
	for bid in branches:
		var bcol := VBoxContainer.new()
		bcol.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bcol.add_theme_constant_override("separation", 6)
		grid.add_child(bcol)
		var first_sk: Dictionary = branches[bid][0]
		var bl := Label.new()
		bl.text = host.t(first_sk["b_th"], first_sk["b_en"])
		bl.add_theme_font_override("font", FONT_DISPLAY)
		bl.add_theme_font_size_override("font_size", 16)
		bl.add_theme_color_override("font_color", BRASS)
		bcol.add_child(bl)
		for sk in branches[bid]:
			var sid: String = sk["id"]
			var owned: bool = host.rpg.has_skill_id(sid)
			var ready: bool = host.rpg.can_unlock_skill(sid)
			var scard := PanelContainer.new()
			scard.add_theme_stylebox_override("panel", _box(Color("#254541") if owned else Color("#192625"), BRASS if owned else (MIST if ready else Color("#3c4b49")), 2 if owned or ready else 1, 8))
			var scol := VBoxContainer.new()
			scard.add_child(scol)
			var sn := Label.new()
			sn.text = ("✓ " if owned else ("◆ " if ready else "· ")) + "T%d  %s" % [int(sk["tier"]), host.t(sk["th"], sk["en"])]
			sn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			sn.add_theme_font_size_override("font_size", 14)
			sn.add_theme_color_override("font_color", IVORY if owned or ready else Color("#7d8b88"))
			scol.add_child(sn)
			var sd := Label.new()
			sd.text = host.t(sk["desc_th"], sk["desc_en"])
			sd.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			sd.add_theme_font_size_override("font_size", 11)
			sd.add_theme_color_override("font_color", PAPER)
			scol.add_child(sd)
			if not owned:
				var ub := Button.new()
				ub.text = host.t("ปลดล็อก (1 แต้ม)" if ready else "ต้องปลดล็อกขั้นก่อน/มีแต้ม", "Unlock (1 SP)" if ready else "Locked")
				ub.disabled = not ready
				_style_btn(ub, ready, true)
				ub.pressed.connect(func():
					if host.rpg.unlock_skill(sid, host):
						_dossier_note(host.t("ปลดล็อกสกิล: %s" % sk["th"], "Skill unlocked: %s" % sk["en"]))
						_rebuild_dossier()
				)
				scol.add_child(ub)
			bcol.add_child(scard)


func _render_evidence_tab() -> void:
	var sub := HBoxContainer.new()
	sub.add_theme_constant_override("separation", 6)
	dossier_body.add_child(sub)
	for sp in [["evidence", "กระดานหลักฐาน", "Evidence Board"], ["bestiary", "สารานุกรมผี (G01–G10)", "Ghost Bestiary (G01–G10)"]]:
		var b := Button.new()
		b.text = host.t(sp[1], sp[2])
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_style_btn(b, dossier_sub == sp[0], true)
		var sv: String = sp[0]
		b.pressed.connect(func():
			dossier_sub = sv
			_rebuild_dossier()
		)
		sub.add_child(b)

	if dossier_sub == "evidence":
		var eb: Dictionary = host.rpg.get_evidence_board(host)
		var sum := Label.new()
		sum.text = host.t("บันทึกพื้นที่ที่พบ: %d / %d  ·  เบาะแสขัดแย้งจะถูกเน้นขอบสีแดงอิฐ" % [eb["lore_count"], eb["lore_total"]], "Field Notes Found: %d / %d  ·  Time contradictions highlighted in oxide red." % [eb["lore_count"], eb["lore_total"]])
		sum.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		sum.add_theme_font_override("font", FONT_MONO)
		sum.add_theme_font_size_override("font_size", 12)
		sum.add_theme_color_override("font_color", MIST)
		dossier_body.add_child(sum)
		if (eb["cards"] as Array).is_empty():
			var empty := Label.new()
			empty.text = host.t("ยังไม่มีหลักฐาน — ออกสำรวจร้านป้ามะลิ ท่าเรือ และบันทึกตามหมู่บ้าน", "No clues pinned yet. Explore Mali's shop, the pier, and village lore notes.")
			empty.add_theme_color_override("font_color", PAPER)
			dossier_body.add_child(empty)
		for card_d in eb["cards"]:
			var c := PanelContainer.new()
			var conflict := bool(card_d["conflict"])
			c.add_theme_stylebox_override("panel", _box(Color("#2a221c") if conflict else Color("#1c2b29"), OXIDE if conflict else BRASS, 2 if conflict else 1, 9))
			var v := VBoxContainer.new()
			c.add_child(v)
			var tag := Label.new()
			tag.text = "[%s]  %s" % [card_d["time"], card_d["tag"]]
			tag.add_theme_font_override("font", FONT_MONO)
			tag.add_theme_font_size_override("font_size", 12)
			tag.add_theme_color_override("font_color", Color("#f2a38a") if conflict else BRASS)
			v.add_child(tag)
			var bd := Label.new()
			bd.text = host.t(card_d["th"], card_d["en"])
			bd.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			bd.add_theme_font_size_override("font_size", 14)
			bd.add_theme_color_override("font_color", IVORY)
			v.add_child(bd)
			dossier_body.add_child(c)
	else:
		for g in RPGStateScript.BESTIARY:
			var gid: String = g["id"]
			var known: bool = host.rpg.discovered_bestiary.has(gid)
			var c := PanelContainer.new()
			c.add_theme_stylebox_override("panel", _box(Color("#1d2a29"), BRASS if known else Color("#3c4846"), 1, 9))
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 10)
			c.add_child(row)
			var pic := TextureRect.new()
			pic.texture = _get_bestiary_tex(gid)
			pic.custom_minimum_size = Vector2(128, 80)
			pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			pic.modulate = Color.WHITE if known else Color(0.25, 0.30, 0.30, 0.85)
			row.add_child(pic)
			var v := VBoxContainer.new()
			v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row.add_child(v)
			var title := Label.new()
			title.text = "%s · %s" % [g["code"], host.t(g["th"], g["en"]) if known else host.t("ยังไม่พบข้อมูล", "Undocumented Entity")]
			title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			title.add_theme_font_override("font", FONT_DISPLAY)
			title.add_theme_font_size_override("font_size", 16)
			title.add_theme_color_override("font_color", IVORY if known else Color("#788683"))
			v.add_child(title)
			if known:
				var meta_l := Label.new()
				meta_l.text = host.t(
					"พื้นที่: %s\nสัญญาณเตือน: %s\nวิธีรับมือ: %s\n%s" % [g["zone_th"], g["tell_th"], g["counter_th"], g["lore_th"]],
					"Zone: %s\nTell: %s\nCounter: %s\n%s" % [g["zone_en"], g["tell_en"], g["counter_en"], g["lore_en"]]
				)
				meta_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				meta_l.add_theme_font_size_override("font_size", 12)
				meta_l.add_theme_color_override("font_color", PAPER)
				v.add_child(meta_l)
			else:
				var hint := Label.new()
				hint.text = host.t("สำรวจพื้นที่คลองตาลหรือบันทึกภาคสนามเพื่อเปิดแฟ้ม", "Explore Khlong Tan and inspect field notes to document this entity.")
				hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				hint.add_theme_font_size_override("font_size", 12)
				hint.add_theme_color_override("font_color", MIST)
				v.add_child(hint)
			dossier_body.add_child(c)
