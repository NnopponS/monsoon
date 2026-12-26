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

const VIB_STRENGTH_STEPS: Array[float] = [0.55, 1.0, 1.35]

var glyph_mode: String = "auto"  # "auto" | "xbox" | "ps"
var detected_family: String = "xbox"
var last_device: int = 0
var last_device_name: String = ""
var deadzone_step: int = 1
var invert_y: bool = false
var vibration: bool = true
var joy_vibration: bool = true
var phone_vibration: bool = true
var vibration_step: int = 1
var phone_haptics_active: bool = false

var _active_until_msec: int = 0
var _active_priority: int = 0
var _last_tap_msec: int = 0
var rumble_count: int = 0
var phone_vibrate_count: int = 0
var last_rumble_weak: float = 0.0
var last_rumble_strong: float = 0.0
var last_rumble_ms: int = 0
var last_phone_ms: int = 0
var last_phone_amp: float = 0.0
var last_pattern: PackedInt32Array = PackedInt32Array()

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


func vibration_scale() -> float:
	return VIB_STRENGTH_STEPS[clampi(vibration_step, 0, VIB_STRENGTH_STEPS.size() - 1)]


func cycle_vibration_strength() -> int:
	vibration_step = (vibration_step + 1) % VIB_STRENGTH_STEPS.size()
	return vibration_step


func vibration_mode() -> String:
	if not vibration:
		return "off"
	if joy_vibration and phone_vibration:
		return "both"
	if joy_vibration:
		return "pad"
	if phone_vibration:
		return "phone"
	return "off"


func cycle_vibration_mode() -> String:
	var order: Array[String] = ["both", "pad", "phone", "off"]
	var nxt: String = order[(order.find(vibration_mode()) + 1) % order.size()]
	match nxt:
		"both":
			vibration = true
			joy_vibration = true
			phone_vibration = true
		"pad":
			vibration = true
			joy_vibration = true
			phone_vibration = false
		"phone":
			vibration = true
			joy_vibration = false
			phone_vibration = true
		"off":
			vibration = false
			stop_rumble()
	return nxt


func should_vibrate_phone() -> bool:
	return vibration and phone_vibration and (OS.has_feature("mobile") or OS.has_feature("android") or OS.has_feature("ios") or OS.has_feature("web") or DisplayServer.is_touchscreen_available() or phone_haptics_active)


func _trigger_web_gamepad(weak: float, strong: float, dur_ms: int) -> void:
	var js := "(function(){try{if(!navigator||typeof navigator.getGamepads!=='function')return;var pads=navigator.getGamepads();for(var i=0;i<pads.length;i++){var g=pads[i];if(!g)continue;var va=g.vibrationActuator;if(va&&typeof va.playEffect==='function'){var kind=(va.effects&&va.effects.indexOf('dual-rumble')>=0)?'dual-rumble':(va.type||'dual-rumble');va.playEffect(kind,{startDelay:0,duration:%d,weakMagnitude:%.3f,strongMagnitude:%.3f}).catch(function(){});}else if(g.hapticActuators&&g.hapticActuators.length>0&&typeof g.hapticActuators[0].pulse==='function'){g.hapticActuators[0].pulse(%.3f,%d).catch(function(){});}}}catch(e){}})()" % [dur_ms, weak, strong, maxf(weak, strong), dur_ms]
	JavaScriptBridge.eval(js, true)


func _trigger_web_phone(dur_ms: int, pattern: PackedInt32Array) -> void:
	var arg := str(dur_ms)
	if not pattern.is_empty():
		var parts: Array[String] = []
		for v in pattern:
			parts.append(str(int(v)))
		arg = "[" + ",".join(parts) + "]"
	JavaScriptBridge.eval("try{if(navigator&&typeof navigator.vibrate==='function'){navigator.vibrate(%s);}}catch(e){}" % arg, true)


func rumble(weak: float, strong: float, duration: float, priority: int = 1, allow_phone: bool = true) -> void:
	rumble_pulse(weak, strong, duration, PackedInt32Array(), priority, allow_phone)


func rumble_pulse(weak: float, strong: float, duration: float, phone_pattern: PackedInt32Array = PackedInt32Array(), priority: int = 1, allow_phone: bool = true) -> void:
	if not vibration:
		return
	var now := Time.get_ticks_msec()
	if now < _active_until_msec and priority < _active_priority:
		return
	var scale := vibration_scale()
	var w := clampf(weak * scale, 0.0, 1.0)
	var s := clampf(strong * scale, 0.0, 1.0)
	var dur := clampf(duration, 0.02, 1.2)
	var dur_ms := int(round(dur * 1000.0))
	_active_until_msec = now + dur_ms
	_active_priority = priority
	if joy_vibration:
		var ids := Input.get_connected_joypads()
		if not ids.is_empty():
			var dev: int = last_device if last_device in ids else ids[0]
			Input.start_joy_vibration(dev, w, s, dur)
			rumble_count += 1
			last_rumble_weak = w
			last_rumble_strong = s
			last_rumble_ms = dur_ms
		if OS.has_feature("web") and DisplayServer.get_name() != "headless":
			_trigger_web_gamepad(w, s, dur_ms)
	if allow_phone and should_vibrate_phone():
		var amp := clampf(maxf(s, w * 0.85), 0.15, 1.0)
		var p_ms := clampi(int(round(dur_ms * (0.65 + amp * 0.45))), 14, 420)
		var scaled_pat := PackedInt32Array()
		for i in phone_pattern.size():
			var seg := int(phone_pattern[i])
			if i % 2 == 0:
				scaled_pat.append(clampi(int(round(seg * clampf(scale, 0.72, 1.25))), 12, 320))
			else:
				scaled_pat.append(clampi(seg, 15, 250))
		phone_vibrate_count += 1
		last_phone_ms = p_ms
		last_phone_amp = amp
		last_pattern = scaled_pat
		if DisplayServer.get_name() != "headless":
			if OS.has_feature("web"):
				_trigger_web_phone(p_ms, scaled_pat)
			else:
				Input.vibrate_handheld(p_ms, amp)


func vibrate_tap(strength: float = 0.24, duration_ms: int = 16) -> void:
	if not vibration:
		return
	var now := Time.get_ticks_msec()
	if now - _last_tap_msec < 45:
		return
	if now < _active_until_msec and _active_priority >= 1:
		return
	_last_tap_msec = now
	rumble_pulse(strength * 0.55, strength * 0.35, float(duration_ms) / 1000.0, PackedInt32Array([clampi(duration_ms, 10, 45)]), 0, true)


func test_vibration() -> void:
	if not vibration:
		return
	_active_until_msec = 0
	_active_priority = 0
	var prev_active := phone_haptics_active
	if phone_vibration:
		phone_haptics_active = true
	rumble_pulse(0.65, 0.80, 0.22, PackedInt32Array([75, 55, 130]), 3, true)
	phone_haptics_active = prev_active


func stop_rumble() -> void:
	_active_until_msec = 0
	_active_priority = 0
	for id in Input.get_connected_joypads():
		Input.stop_joy_vibration(id)
	if OS.has_feature("web") and DisplayServer.get_name() != "headless":
		JavaScriptBridge.eval("(function(){try{if(navigator&&typeof navigator.vibrate==='function')navigator.vibrate(0);if(navigator&&typeof navigator.getGamepads==='function'){var pads=navigator.getGamepads();for(var i=0;i<pads.length;i++){var g=pads[i];if(g&&g.vibrationActuator&&typeof g.vibrationActuator.reset==='function'){g.vibrationActuator.reset().catch(function(){});}}}}catch(e){}})()", true)


func save_to_config(cfg: ConfigFile) -> void:
	cfg.set_value("controller", "glyph_mode", glyph_mode)
	cfg.set_value("controller", "deadzone_step", clampi(deadzone_step, 0, DEADZONE_STEPS.size() - 1))
	cfg.set_value("controller", "invert_y", invert_y)
	cfg.set_value("controller", "vibration", vibration)
	cfg.set_value("controller", "joy_vibration", joy_vibration)
	cfg.set_value("controller", "phone_vibration", phone_vibration)
	cfg.set_value("controller", "vibration_step", clampi(vibration_step, 0, VIB_STRENGTH_STEPS.size() - 1))
	for a in ACTIONS:
		var aid := str(a["id"])
		cfg.set_value("pad_bindings", aid, str(bindings.get(aid, a["default_pad"])))


func load_from_config(cfg: ConfigFile) -> void:
	var gm := str(cfg.get_value("controller", "glyph_mode", "auto"))
	glyph_mode = gm if gm in ["auto", "xbox", "ps"] else "auto"
	deadzone_step = clampi(int(cfg.get_value("controller", "deadzone_step", 1)), 0, DEADZONE_STEPS.size() - 1)
	invert_y = bool(cfg.get_value("controller", "invert_y", false))
	vibration = bool(cfg.get_value("controller", "vibration", true))
	joy_vibration = bool(cfg.get_value("controller", "joy_vibration", true))
	phone_vibration = bool(cfg.get_value("controller", "phone_vibration", true))
	vibration_step = clampi(int(cfg.get_value("controller", "vibration_step", 1)), 0, VIB_STRENGTH_STEPS.size() - 1)
	reset_defaults()
	if cfg.has_section("pad_bindings"):
		for a in ACTIONS:
			var aid := str(a["id"])
			var tok := str(cfg.get_value("pad_bindings", aid, a["default_pad"]))
			if is_valid_token(tok):
				rebind(aid, tok)
