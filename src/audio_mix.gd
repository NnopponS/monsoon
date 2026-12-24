class_name AudioMix
extends Node
## Central audio bus router and smooth non-stacking VO ducking controller.

const ROUTING_PATH := "res://data/vo_routing.json"
const DUCK_ATTACK_DB_S := 28.0
const DUCK_RELEASE_DB_S := 12.0

static var _routing_loaded := false
static var _routing: Dictionary = {}

var canon_duck: bool = false
var vo_active: bool = false
var _bgm_duck_db: float = 0.0
var _amb_duck_db: float = 0.0

static func bus_name(target: String) -> StringName:
	if AudioServer.get_bus_index(target) >= 0:
		return StringName(target)
	return &"Master"

static func _ensure_routing() -> void:
	if _routing_loaded:
		return
	_routing_loaded = true
	if not FileAccess.file_exists(ROUTING_PATH):
		return
	var f: FileAccess = FileAccess.open(ROUTING_PATH, FileAccess.READ)
	if f == null:
		return
	var parsed = JSON.parse_string(f.get_as_text())
	if typeof(parsed) == TYPE_DICTIONARY:
		_routing = parsed

static func reload_routing() -> void:
	_routing_loaded = false
	_routing = {}
	_ensure_routing()

static func vo_bus_for_line(line_id: String) -> StringName:
	_ensure_routing()
	var chan: String = str(_routing.get(line_id, "clean"))
	match chan:
		"radio", "tape":
			return bus_name("VO_Radio")
		"ghost":
			return bus_name("VO_Ghost")
		_:
			return bus_name("VO")

func set_canon_duck(on: bool) -> void:
	canon_duck = on

func set_vo_playing(on: bool) -> void:
	vo_active = on

func tick(dt: float) -> void:
	var target_bgm: float = -5.5 if vo_active else (-3.5 if canon_duck else 0.0)
	var target_amb: float = -4.5 if vo_active else (-2.5 if canon_duck else 0.0)
	var step_bgm: float = (DUCK_ATTACK_DB_S if target_bgm < _bgm_duck_db else DUCK_RELEASE_DB_S) * dt
	var step_amb: float = (DUCK_ATTACK_DB_S if target_amb < _amb_duck_db else DUCK_RELEASE_DB_S) * dt
	_bgm_duck_db = move_toward(_bgm_duck_db, target_bgm, step_bgm)
	_amb_duck_db = move_toward(_amb_duck_db, target_amb, step_amb)
	var bgm_idx: int = AudioServer.get_bus_index("BGM")
	if bgm_idx >= 0:
		AudioServer.set_bus_volume_db(bgm_idx, _bgm_duck_db)
	var amb_idx: int = AudioServer.get_bus_index("Ambience")
	if amb_idx >= 0:
		AudioServer.set_bus_volume_db(amb_idx, _amb_duck_db)

func reset_duck() -> void:
	canon_duck = false
	vo_active = false
	_bgm_duck_db = 0.0
	_amb_duck_db = 0.0
	var bgm_idx: int = AudioServer.get_bus_index("BGM")
	if bgm_idx >= 0:
		AudioServer.set_bus_volume_db(bgm_idx, 0.0)
	var amb_idx: int = AudioServer.get_bus_index("Ambience")
	if amb_idx >= 0:
		AudioServer.set_bus_volume_db(amb_idx, 0.0)

func _exit_tree() -> void:
	reset_duck()
