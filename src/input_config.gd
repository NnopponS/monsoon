class_name InputConfig
extends RefCounted
## Single source of truth for Xbox / PlayStation controller detection,
## remappable bindings, trigger hysteresis, stick settings, haptics, and persistence.

const DEADZONE_STEPS: Array[float] = [0.10, 0.15, 0.22]

const ACTIONS: Array[Dictionary] = [
	{"id": "interact", "th": "สำรวจ / ยืนยัน / ปีน", "en": "Interact / Confirm / Climb", "default_pad": "btn:0", "kb": "E"},
	{"id": "back", "th": "ย้อนกลับ / ยกเลิก / ปิด", "en": "Back / Cancel / Close", "default_pad": "btn:1", "kb": "Esc"},
	{"id": "bell_strike", "th": "ตีระฆัง (ต่อสู้) / ฟาด", "en": "Ring Bell (Fight) / Strike", "default_pad": "btn:2", "kb": "LMB / F"},
	{"id": "use_tool", "th": "ใช้อุปกรณ์ที่เลือก", "en": "Use Active Tool", "default_pad": "btn:3", "kb": "F"},
	{"id": "brace_ward", "th": "ยันตัว (ต่อสู้) / วางยันต์ / แท็บก่อน", "en": "Brace / Ward / Prev Tab", "default_pad": "btn:9", "kb": "RMB / G"},
	{"id": "command_wheel", "th": "วงล้อคำสั่งทีม / แท็บถัดไป", "en": "Command Wheel / Next Tab", "default_pad": "btn:10", "kb": "C"},
	{"id": "flare", "th": "ยิงพลุสัญญาณ", "en": "Fire Flare Gun", "default_pad": "axis:4", "kb": "RMB"},
	{"id": "melee", "th": "ฟาดอาวุธ / เคาะจังหวะเทป", "en": "Melee Swing / Tape Tap", "default_pad": "axis:5", "kb": "LMB / Space"},
	{"id": "sprint", "th": "วิ่งเร็ว (กดค้าง)", "en": "Sprint (Hold)", "default_pad": "btn:7", "kb": "Shift"},
	{"id": "heal", "th": "ใช้สมุนไพรรักษา", "en": "Heal with Herbs", "default_pad": "btn:11", "kb": "H"},
	{"id": "tool_prev", "th": "อุปกรณ์ก่อนหน้า", "en": "Previous Tool", "default_pad": "btn:13", "kb": "1–4"},
	{"id": "tool_next", "th": "อุปกรณ์ถัดไป", "en": "Next Tool", "default_pad": "btn:14", "kb": "1–4"},
	{"id": "dossier", "th": "แฟ้มภาคสนาม / แผนที่", "en": "Field Dossier / Map", "default_pad": "btn:4", "kb": "Tab / M"},
	{"id": "pause", "th": "พักเกม", "en": "Pause Menu", "default_pad": "btn:6", "kb": "Esc"},
]

const XBOX_LABELS: Dictionary = {
	"btn:0": "A",
	"btn:1": "B",
	"btn:2": "X",
	"btn:3": "Y",
	"btn:4": "View",
	"btn:5": "Guide",
	"btn:6": "Menu",
	"btn:7": "LS",
	"btn:8": "RS",
	"btn:9": "LB",
	"btn:10": "RB",
	"btn:11": "D-Up",
	"btn:12": "D-Down",
	"btn:13": "D-Left",
	"btn:14": "D-Right",
	"btn:15": "Share",
	"axis:4": "LT",
	"axis:5": "RT",
}

const PS_LABELS: Dictionary = {
	"btn:0": "✕",
	"btn:1": "○",
	"btn:2": "□",
	"btn:3": "△",
	"btn:4": "Create",
	"btn:5": "PS",
	"btn:6": "Options",
	"btn:7": "L3",
	"btn:8": "R3",
	"btn:9": "L1",
	"btn:10": "R1",
	"btn:11": "D-Up",
	"btn:12": "D-Down",
	"btn:13": "D-Left",
	"btn:14": "D-Right",
	"btn:15": "Mute",
	"axis:4": "L2",
	"axis:5": "R2",
}

const PS_KEYWORDS: Array[String] = [
	"ps5", "ps4", "ps3", "dualsense", "dualshock",
	"playstation", "sony", "wireless controller", "054c",
]

var glyph_mode: String = "auto"  # "auto" | "xbox" | "ps"
var detected_family: String = "xbox"
var last_device: int = 0
var last_device_name: String = ""
var deadzone_step: int = 1
var invert_y: bool = false
var vibration: bool = true

var bindings: Dictionary = {}
var _trigger_latched: Dictionary = {}


func _init() -> void:
	reset_defaults()
	refresh_connected()


func reset_defaults() -> void:
	bindings.clear()
	for a in ACTIONS:
		bindings[str(a["id"])] = str(a["default_pad"])


func action_meta(action_id: String) -> Dictionary:
	for a in ACTIONS:
		if str(a["id"]) == action_id:
			return a
	return {}


func binding_of(action_id: String) -> String:
	if bindings.has(action_id):
		return str(bindings[action_id])
	var meta := action_meta(action_id)
	return str(meta.get("default_pad", ""))


func is_valid_token(token: String) -> bool:
	if token.begins_with("btn:"):
		var s := token.substr(4)
		return s.is_valid_int() and s.to_int() >= 0 and s.to_int() <= 31
	if token == "axis:4" or token == "axis:5":
		return true
	return false


func rebind(action_id: String, new_token: String) -> bool:
	if not bindings.has(action_id):
		return false
	if not is_valid_token(new_token):
		return false
	var old_token := str(bindings[action_id])
	if old_token == new_token:
		return true
	for other_id in bindings:
		if other_id != action_id and str(bindings[other_id]) == new_token:
			bindings[other_id] = old_token
			break
	bindings[action_id] = new_token
	return true


static func detect_family_from_name(joy_name: String, guid: String = "") -> String:
	var hay := (joy_name + " " + guid).to_lower()
	for kw in PS_KEYWORDS:
		if kw in hay:
			return "ps"
	return "xbox"


func note_device(dev_id: int) -> void:
	last_device = dev_id
	var jname := Input.get_joy_name(dev_id)
	var jguid := Input.get_joy_guid(dev_id)
	if not jname.is_empty():
		last_device_name = jname
	detected_family = detect_family_from_name(jname, jguid)


func refresh_connected() -> void:
	var ids := Input.get_connected_joypads()
	if ids.is_empty():
		return
	var chosen: int = ids[0]
	if last_device in ids:
		chosen = last_device
	note_device(chosen)


func resolved_family() -> String:
	if glyph_mode == "xbox" or glyph_mode == "ps":
		return glyph_mode
	return detected_family


func cycle_glyph_mode() -> String:
	var order: Array[String] = ["auto", "xbox", "ps"]
	var idx := order.find(glyph_mode)
	glyph_mode = order[(idx + 1) % order.size()]
	return glyph_mode


func deadzone() -> float:
	return DEADZONE_STEPS[clampi(deadzone_step, 0, DEADZONE_STEPS.size() - 1)]


func cycle_deadzone() -> int:
	deadzone_step = (deadzone_step + 1) % DEADZONE_STEPS.size()
	return deadzone_step


func token_label(token: String, fam: String = "") -> String:
	var use_fam := fam if (fam == "xbox" or fam == "ps") else resolved_family()
	var tbl := PS_LABELS if use_fam == "ps" else XBOX_LABELS
	if tbl.has(token):
		return str(tbl[token])
	if token.begins_with("btn:"):
		return "Btn " + token.substr(4)
	if token.begins_with("axis:"):
		return "Axis " + token.substr(5)
	return token


func glyph_for(action_id: String, fam: String = "") -> String:
	var tok := binding_of(action_id)
	if tok == "":
		return ""
	return "[%s]" % token_label(tok, fam)


func token_from_event(ev: InputEvent) -> String:
	if ev is InputEventJoypadButton:
		var jb := ev as InputEventJoypadButton
		if jb.pressed and jb.button_index != JOY_BUTTON_INVALID:
			note_device(jb.device)
			return "btn:%d" % int(jb.button_index)
		return ""
	if ev is InputEventJoypadMotion:
		var jm := ev as InputEventJoypadMotion
		if jm.axis == JOY_AXIS_TRIGGER_LEFT or jm.axis == JOY_AXIS_TRIGGER_RIGHT:
			note_device(jm.device)
			var key := "%d:%d" % [jm.device, int(jm.axis)]
			var latched := bool(_trigger_latched.get(key, false))
			if jm.axis_value >= 0.50 and not latched:
				_trigger_latched[key] = true
				return "axis:%d" % int(jm.axis)
			elif jm.axis_value <= 0.25 and latched:
				_trigger_latched[key] = false
	return ""


func poll_trigger_edges() -> Array[String]:
	var edges: Array[String] = []
	var ids := Input.get_connected_joypads()
	for id in ids:
		for ax in [JOY_AXIS_TRIGGER_LEFT, JOY_AXIS_TRIGGER_RIGHT]:
			var val := Input.get_joy_axis(id, ax)
			var key := "%d:%d" % [id, int(ax)]
			var latched := bool(_trigger_latched.get(key, false))
			if val >= 0.50 and not latched:
				_trigger_latched[key] = true
				note_device(id)
				edges.append("axis:%d" % int(ax))
			elif val <= 0.25 and latched:
				_trigger_latched[key] = false
	return edges


func action_for_token(token: String) -> String:
	if token == "":
		return ""
	for a in ACTIONS:
		var aid := str(a["id"])
		if str(bindings.get(aid, "")) == token:
			return aid
	return ""


func is_held(action_id: String) -> bool:
	var tok := binding_of(action_id)
	if tok == "":
		return false
	var ids := Input.get_connected_joypads()
	if ids.is_empty():
		return false
	if tok.begins_with("btn:"):
		var bidx := tok.substr(4).to_int()
		for id in ids:
			if Input.is_joy_button_pressed(id, bidx):
				return true
	elif tok.begins_with("axis:"):
		var ax := tok.substr(5).to_int()
		for id in ids:
			if Input.get_joy_axis(id, ax) >= 0.45:
				return true
	return false


func rumble(weak: float, strong: float, duration: float) -> void:
	if not vibration:
		return
	var ids := Input.get_connected_joypads()
	if ids.is_empty():
		return
	var dev: int = last_device if last_device in ids else ids[0]
	Input.start_joy_vibration(dev, clampf(weak, 0.0, 1.0), clampf(strong, 0.0, 1.0), maxf(0.02, duration))


func save_to_config(cfg: ConfigFile) -> void:
	cfg.set_value("controller", "glyph_mode", glyph_mode)
	cfg.set_value("controller", "deadzone_step", clampi(deadzone_step, 0, DEADZONE_STEPS.size() - 1))
	cfg.set_value("controller", "invert_y", invert_y)
	cfg.set_value("controller", "vibration", vibration)
	for a in ACTIONS:
		var aid := str(a["id"])
		cfg.set_value("pad_bindings", aid, str(bindings.get(aid, a["default_pad"])))


func load_from_config(cfg: ConfigFile) -> void:
	var gm := str(cfg.get_value("controller", "glyph_mode", "auto"))
	glyph_mode = gm if gm in ["auto", "xbox", "ps"] else "auto"
	deadzone_step = clampi(int(cfg.get_value("controller", "deadzone_step", 1)), 0, DEADZONE_STEPS.size() - 1)
	invert_y = bool(cfg.get_value("controller", "invert_y", false))
	vibration = bool(cfg.get_value("controller", "vibration", true))
	reset_defaults()
	if cfg.has_section("pad_bindings"):
		for a in ACTIONS:
			var aid := str(a["id"])
			var tok := str(cfg.get_value("pad_bindings", aid, a["default_pad"]))
			if is_valid_token(tok):
				rebind(aid, tok)
