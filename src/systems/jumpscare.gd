extends Node
## Authored jumpscare encounter scheduler/presenter.
##
## The module deliberately contains no meshes, audio streams, damage, random jumps,
## or main-game singletons. Integrators provide player context, line-of-sight,
## story flags, actor visibility, audio cue dispatch, and camera impulse handling.
## Timeline advancement is explicit (`step`), deterministic, checkpoint-safe, and
## independent of wall-clock time.
signal scare_started(scare_id: String, summary: Dictionary)
signal scare_phase_changed(scare_id: String, phase: String)
signal scare_event(event: Dictionary)
signal scare_finished(scare_id: String, reason: String)
signal cue_requested(scare_id: String, key: String, position: Vector3, intensity: int)
signal actor_visibility_requested(actor_key: String, visible: bool, scare_id: String, pose: String)
signal camera_impulse_requested(strength: float, duration: float, scare_id: String)

const VERSION := 1
const MAX_COOLDOWN := 3600.0
const MIN_TELEGRAPH_LEAD := 0.45
const MIN_REVEAL_HOLD := 0.45
const MIN_RECOVERY := 0.35
const VALID_ROLES := ["solo","host","guest"]
const VALID_SENDERS := ["host","p1","p2","p3"]
const EVENT_TYPES := ["cue","actor","camera","light","caption"]
const EVENT_PLACES := ["focus","location","player"]

# Five authored beats for the rice/canal Thai-horror redesign. Positions are
# world anchors, not spawn randomization. Every beat has a readable telegraph,
# a bounded reveal, and a recovery tail. `required_flags` are integration
# contract keys supplied by the host; no nested main.gd progress shape is read here.
const AUTHORED: Array[Dictionary] = [
	{
		"id":"water_hand_bridge",
		"title":"Hand at the Bridge",
		"location":Vector3(-46.0,0.02,-53.0),
		"focus":Vector3(-46.0,-0.12,-55.2),
		"regions":["market","west_canal"],
		"trigger_radius":3.2,
		"vertical_range":2.4,
		"max_target_distance":6.0,
		"requires_los":true,
		"requires_facing":true,
		"facing_dot":0.25,
		"required_flags":{},
		"forbidden_flags":{},
		"once_only":true,
		"cooldown":0.0,
		"auto_arm":true,
		"intensity":1,
		"actor_key":"water_hand_bridge_actor",
		"telegraph_time":0.0,
		"reveal_time":0.95,
		"recover_time":1.65,
		"duration":2.35,
		"timeline":[
			{"t":0.0,"type":"cue","key":"scare_water_hand_waterlap","at":"focus","db":-19.0},
			{"t":0.16,"type":"cue","key":"scare_water_hand_waterlap","at":"focus","db":-19.0},
			{"t":0.18,"type":"light","key":"ripple_lantern","intensity":0.35,"at":"focus"},
			{"t":0.32,"type":"cue","key":"scare_water_hand_waterlap","at":"focus","db":-19.0},
			{"t":0.46,"type":"cue","key":"scare_water_hand_cloth_drip","at":"focus","db":-20.0},
			{"t":0.55,"type":"actor","actor":"water_hand_bridge_actor","visible":true,"pose":"submerged_shadow","at":"focus"},
			{"t":0.95,"type":"cue","key":"scare_water_hand_reveal","at":"focus","db":-11.0},
			{"t":0.95,"type":"camera","strength":0.28,"duration":0.16},
			{"t":1.25,"type":"actor","actor":"water_hand_bridge_actor","visible":true,"pose":"hand_on_bridge","at":"focus"},
			{"t":1.55,"type":"actor","actor":"water_hand_bridge_actor","visible":false,"pose":"release","at":"focus"},
			{"t":1.85,"type":"caption","key":"scare_water_hand_recovery","at":"location"}
		],
		"reduced_timeline":[
			{"t":0.0,"type":"cue","key":"scare_water_hand_waterlap_soft","at":"focus","db":-22.0},
			{"t":0.16,"type":"cue","key":"scare_water_hand_waterlap_soft","at":"focus","db":-22.0},
			{"t":0.18,"type":"light","key":"ripple_lantern_soft","intensity":0.20,"at":"focus"},
			{"t":0.32,"type":"cue","key":"scare_water_hand_waterlap_soft","at":"focus","db":-22.0},
			{"t":0.46,"type":"cue","key":"scare_water_hand_cloth_drip_soft","at":"focus","db":-23.0},
			{"t":0.55,"type":"actor","actor":"water_hand_bridge_actor","visible":true,"pose":"submerged_shadow_static","at":"focus"},
			{"t":0.95,"type":"cue","key":"scare_water_hand_reveal_soft","at":"focus","db":-16.0},
			{"t":1.25,"type":"actor","actor":"water_hand_bridge_actor","visible":true,"pose":"hand_on_bridge_static","at":"focus"},
			{"t":1.55,"type":"actor","actor":"water_hand_bridge_actor","visible":false,"pose":"release_static","at":"focus"},
			{"t":1.85,"type":"caption","key":"scare_water_hand_recovery","at":"location"}
		]
	},
	{
		"id":"market_rice_storehouse",
		"title":"Figure Between the Rice Sacks",
		"location":Vector3(-119.0,0.0,-86.0),
		"focus":Vector3(-121.0,0.52,-88.0),
		"regions":["market"],
		"trigger_radius":3.4,
		"vertical_range":2.6,
		"max_target_distance":6.4,
		"requires_los":true,
		"requires_facing":true,
		"facing_dot":0.32,
		"required_flags":{"rice_storehouse_open":true},
		"forbidden_flags":{},
		"once_only":true,
		"cooldown":0.0,
		"auto_arm":true,
		"intensity":2,
		"actor_key":"rice_storehouse_figure_actor",
		"telegraph_time":0.0,
		"reveal_time":1.10,
		"recover_time":1.90,
		"duration":2.75,
		"timeline":[
			{"t":0.0,"type":"cue","key":"scare_rice_sack_shift","at":"focus","db":-18.0},
			{"t":0.15,"type":"light","key":"storehouse_lamp_sway","intensity":0.42,"at":"focus"},
			{"t":0.55,"type":"actor","actor":"rice_storehouse_figure_actor","visible":true,"pose":"silhouette_between_sacks","at":"focus"},
			{"t":1.10,"type":"cue","key":"scare_rice_storehouse_reveal","at":"focus","db":-10.0},
			{"t":1.10,"type":"camera","strength":0.36,"duration":0.20},
			{"t":1.18,"type":"actor","actor":"rice_storehouse_figure_actor","visible":true,"pose":"sudden_turn","at":"focus"},
			{"t":1.66,"type":"actor","actor":"rice_storehouse_figure_actor","visible":false,"pose":"gone","at":"focus"},
			{"t":2.05,"type":"caption","key":"scare_rice_storehouse_recovery","at":"location"}
		],
		"reduced_timeline":[
			{"t":0.0,"type":"cue","key":"scare_rice_sack_shift_soft","at":"focus","db":-22.0},
			{"t":0.15,"type":"light","key":"storehouse_lamp_soft","intensity":0.24,"at":"focus"},
			{"t":0.55,"type":"actor","actor":"rice_storehouse_figure_actor","visible":true,"pose":"silhouette_static","at":"focus"},
			{"t":1.10,"type":"cue","key":"scare_rice_storehouse_reveal_soft","at":"focus","db":-15.0},
			{"t":1.18,"type":"actor","actor":"rice_storehouse_figure_actor","visible":true,"pose":"turn_static","at":"focus"},
			{"t":1.66,"type":"actor","actor":"rice_storehouse_figure_actor","visible":false,"pose":"gone_static","at":"focus"},
			{"t":2.05,"type":"caption","key":"scare_rice_storehouse_recovery","at":"location"}
		]
	},
	{
		"id":"hidden_room_bound_victim",
		"title":"The Bound Survivor in the Hidden Room",
		"location":Vector3(6.4,0.0,-159.2),
		"focus":Vector3(7.1,1.0,-160.0),
		"regions":["finale"],
		"trigger_radius":2.8,
		"vertical_range":2.4,
		"max_target_distance":5.0,
		"requires_los":true,
		"requires_facing":true,
		"facing_dot":0.38,
		"required_flags":{"hidden_room_opened":true},
		"forbidden_flags":{},
		"once_only":true,
		"cooldown":0.0,
		"auto_arm":true,
		"intensity":2,
		"actor_key":"hidden_room_bound_victim_actor",
		"telegraph_time":0.0,
		"reveal_time":1.20,
		"recover_time":2.05,
		"duration":3.00,
		"timeline":[
			{"t":0.0,"type":"cue","key":"scare_hidden_room_rope_creak","at":"focus","db":-19.0},
			{"t":0.35,"type":"light","key":"hidden_room_lantern_lift","intensity":0.34,"at":"focus"},
			{"t":0.70,"type":"actor","actor":"hidden_room_bound_victim_actor","visible":true,"pose":"seated_bound_shadow","at":"focus"},
			{"t":1.20,"type":"cue","key":"scare_hidden_room_bound_mimic_voice","at":"focus","db":-12.0},
			{"t":1.20,"type":"camera","strength":0.22,"duration":0.15},
			{"t":1.34,"type":"actor","actor":"hidden_room_bound_victim_actor","visible":true,"pose":"survivor_looks_up","at":"focus"},
			{"t":2.28,"type":"actor","actor":"hidden_room_bound_victim_actor","visible":false,"pose":"scene_resolves","at":"focus"},
			{"t":2.48,"type":"caption","key":"scare_hidden_room_recovery","at":"location"}
		],
		"reduced_timeline":[
			{"t":0.0,"type":"cue","key":"scare_hidden_room_rope_creak_soft","at":"focus","db":-23.0},
			{"t":0.35,"type":"light","key":"hidden_room_lantern_soft","intensity":0.20,"at":"focus"},
			{"t":0.70,"type":"actor","actor":"hidden_room_bound_victim_actor","visible":true,"pose":"seated_bound_shadow_static","at":"focus"},
			{"t":1.20,"type":"cue","key":"scare_hidden_room_bound_mimic_voice_soft","at":"focus","db":-17.0},
			{"t":1.34,"type":"actor","actor":"hidden_room_bound_victim_actor","visible":true,"pose":"survivor_looks_up_static","at":"focus"},
			{"t":2.28,"type":"actor","actor":"hidden_room_bound_victim_actor","visible":false,"pose":"scene_resolves_static","at":"focus"},
			{"t":2.48,"type":"caption","key":"scare_hidden_room_recovery","at":"location"}
		]
	},
	{
		"id":"radio_mimic_tower",
		"title":"The Radio Answers in Kla's Voice",
		"location":Vector3(95.0,0.0,95.0),
		"focus":Vector3(96.2,1.4,96.4),
		"regions":["tower"],
		"trigger_radius":4.2,
		"vertical_range":3.0,
		"max_target_distance":7.0,
		"requires_los":true,
		"requires_facing":true,
		"facing_dot":0.30,
		"required_flags":{"tower_receiver_armed":true},
		"forbidden_flags":{},
		"once_only":false,
		"cooldown":38.0,
		"auto_arm":true,
		"intensity":2,
		"actor_key":"radio_mimic_actor",
		"telegraph_time":0.0,
		"reveal_time":0.80,
		"recover_time":1.55,
		"duration":2.15,
		"timeline":[
			{"t":0.0,"type":"cue","key":"scare_radio_mimic_static","at":"focus","db":-18.0},
			{"t":0.22,"type":"light","key":"radio_dial_glow","intensity":0.36,"at":"focus"},
			{"t":0.44,"type":"actor","actor":"radio_mimic_actor","visible":true,"pose":"reflection_wrong_mouth","at":"focus"},
			{"t":0.80,"type":"cue","key":"scare_radio_mimic_kla_voice","at":"focus","db":-11.0},
			{"t":0.80,"type":"camera","strength":0.26,"duration":0.16},
			{"t":1.18,"type":"actor","actor":"radio_mimic_actor","visible":false,"pose":"reflection_corrects","at":"focus"},
			{"t":1.55,"type":"caption","key":"scare_radio_mimic_recovery","at":"location"}
		],
		"reduced_timeline":[
			{"t":0.0,"type":"cue","key":"scare_radio_mimic_static_soft","at":"focus","db":-22.0},
			{"t":0.22,"type":"light","key":"radio_dial_glow_soft","intensity":0.20,"at":"focus"},
			{"t":0.44,"type":"actor","actor":"radio_mimic_actor","visible":true,"pose":"reflection_wrong_mouth_static","at":"focus"},
			{"t":0.80,"type":"cue","key":"scare_radio_mimic_kla_voice_soft","at":"focus","db":-16.0},
			{"t":1.18,"type":"actor","actor":"radio_mimic_actor","visible":false,"pose":"reflection_corrects_static","at":"focus"},
			{"t":1.55,"type":"caption","key":"scare_radio_mimic_recovery","at":"location"}
		]
	},
	{
		"id":"finale_water_entity",
		"title":"The Canal Wears a Shape",
		"location":Vector3(0.0,0.0,-155.0),
		"focus":Vector3(0.0,-0.10,-160.5),
		"regions":["finale"],
		"trigger_radius":5.0,
		"vertical_range":3.2,
		"max_target_distance":8.5,
		"requires_los":true,
		"requires_facing":true,
		"facing_dot":0.22,
		"required_flags":{"finale_ready":true},
		"forbidden_flags":{"ending_started":true},
		"once_only":true,
		"cooldown":0.0,
		"auto_arm":true,
		"intensity":3,
		"actor_key":"finale_water_entity_actor",
		"telegraph_time":0.0,
		"reveal_time":1.35,
		"recover_time":2.20,
		"duration":3.20,
		"timeline":[
			{"t":0.0,"type":"cue","key":"scare_finale_water_recedes","at":"focus","db":-17.0},
			{"t":0.28,"type":"light","key":"canal_moonline_warning","intensity":0.40,"at":"focus"},
			{"t":0.65,"type":"actor","actor":"finale_water_entity_actor","visible":true,"pose":"surface_outline","at":"focus"},
			{"t":1.35,"type":"cue","key":"scare_finale_water_entity_rise","at":"focus","db":-8.0},
			{"t":1.35,"type":"camera","strength":0.52,"duration":0.24},
			{"t":1.48,"type":"actor","actor":"finale_water_entity_actor","visible":true,"pose":"upright_water_shape","at":"focus"},
			{"t":2.20,"type":"actor","actor":"finale_water_entity_actor","visible":false,"pose":"shape_returns_to_canal","at":"focus"},
			{"t":2.58,"type":"caption","key":"scare_finale_water_recovery","at":"location"}
		],
		"reduced_timeline":[
			{"t":0.0,"type":"cue","key":"scare_finale_water_recedes_soft","at":"focus","db":-21.0},
			{"t":0.28,"type":"light","key":"canal_moonline_soft","intensity":0.22,"at":"focus"},
			{"t":0.65,"type":"actor","actor":"finale_water_entity_actor","visible":true,"pose":"surface_outline_static","at":"focus"},
			{"t":1.35,"type":"cue","key":"scare_finale_water_entity_rise_soft","at":"focus","db":-14.0},
			{"t":1.48,"type":"actor","actor":"finale_water_entity_actor","visible":true,"pose":"upright_water_shape_static","at":"focus"},
			{"t":2.20,"type":"actor","actor":"finale_water_entity_actor","visible":false,"pose":"shape_returns_to_canal_static","at":"focus"},
			{"t":2.58,"type":"caption","key":"scare_finale_water_recovery","at":"location"}
		]
	}
]

var definitions: Dictionary = {}
var definition_order: Array[String] = []
var armed: Dictionary = {}
var fired: Dictionary = {}
var cooldown_until: Dictionary = {}
var active: Dictionary = {}
var clock := 0.0
var reduced_motion_default := false
var intensity_limit := 3
var authority_role := "solo"
var host_event_serial := 0
var host_request_nonces: Dictionary = {}
var last_guest_scare_seq := 0

# Optional integration hooks. Signals are always emitted as well; these callables
# are convenient for tests or for a game bootstrap that prefers direct wiring.
var cue_hook := Callable()
var actor_visibility_hook := Callable()
var camera_impulse_hook := Callable()
# Signature: Callable(definition_copy: Dictionary, context_copy: Dictionary) -> bool.
var line_of_sight_solver := Callable()

func _init() -> void:
	for row: Dictionary in AUTHORED:
		add_definition(row)

static func authored_scares() -> Array:
	return AUTHORED.duplicate(true)

static func authored_ids() -> Array[String]:
	var ids: Array[String] = []
	for row: Dictionary in AUTHORED:
		ids.append(String(row.get("id","")))
	return ids

static func _finite_in(value: Variant, low: float, high: float) -> bool:
	return (typeof(value)==TYPE_INT or typeof(value)==TYPE_FLOAT) and is_finite(float(value)) and float(value)>=low and float(value)<=high

static func _integer_in(value: Variant, low: int, high: int) -> bool:
	return _finite_in(value,float(low),float(high)) and is_equal_approx(float(value),floorf(float(value)))

static func _valid_vector(value: Variant) -> bool:
	return value is Vector3 and Vector3(value).is_finite()

static func _valid_token(text: String, max_len: int=64) -> bool:
	if text.is_empty() or text.length()>max_len: return false
	var pattern := RegEx.new()
	pattern.compile("^[a-z0-9_-]+$")
	return pattern.search(text)!=null

static func _looks_like_asset(text: String) -> bool:
	var lower := text.to_lower()
	return lower.begins_with("res://") or lower.begins_with("user://") or lower.ends_with(".ogg") or lower.ends_with(".wav") or lower.ends_with(".mp3")

static func _validate_flag_spec(spec_value: Variant, label: String, errors: Array[String]) -> void:
	if spec_value is Dictionary:
		var spec: Dictionary = spec_value
		for key: Variant in spec.keys():
			if typeof(key)!=TYPE_STRING or not _valid_token(String(key)):
				errors.append(label+":bad-key")
		return
	if spec_value is Array:
		for key: Variant in spec_value:
			if typeof(key)!=TYPE_STRING or not _valid_token(String(key)):
				errors.append(label+":bad-key")
		return
	errors.append(label+":not-dictionary-or-array")

static func _validate_timeline(events_value: Variant, duration: float, telegraph_time: float, reveal_time: float, prefix: String, reduced: bool, errors: Array[String]) -> void:
	if not events_value is Array:
		errors.append(prefix+":not-array")
		return
	var events: Array = events_value
	if events.is_empty():
		errors.append(prefix+":empty")
		return
	var last_time := -0.001
	var saw_telegraph_cue := false
	var saw_actor_show := false
	for index: int in events.size():
		var event_value: Variant = events[index]
		if not event_value is Dictionary:
			errors.append(prefix+":"+str(index)+":not-dictionary")
			continue
		var event: Dictionary = event_value
		var time_value: Variant = event.get("t",null)
		var event_time := -1.0
		if not _finite_in(time_value,0.0,duration):
			errors.append(prefix+":"+str(index)+":bad-time")
		else:
			event_time=float(time_value)
			if event_time<last_time:
				errors.append(prefix+":unsorted")
			last_time=maxf(last_time,event_time)
		if event.has("damage") or event.has("gore"):
			errors.append(prefix+":"+str(index)+":forbidden-harm")
		var type := str(event.get("type",""))
		if not EVENT_TYPES.has(type):
			errors.append(prefix+":"+str(index)+":bad-type")
			continue
		if event.has("at") and not EVENT_PLACES.has(str(event.get("at",""))):
			errors.append(prefix+":"+str(index)+":bad-place")
		if event.has("offset") and not _valid_vector(event.get("offset")):
			errors.append(prefix+":"+str(index)+":bad-offset")
		if event.has("position") and not _valid_vector(event.get("position")):
			errors.append(prefix+":"+str(index)+":bad-position")
		match type:
			"cue":
				var key := str(event.get("key",""))
				if not _valid_token(key) or _looks_like_asset(key):
					errors.append(prefix+":"+str(index)+":bad-audio-key")
				elif event_time>=telegraph_time-0.001 and event_time<reveal_time-0.001:
					saw_telegraph_cue=true
				if event.has("db") and not _finite_in(event.get("db"),-60.0,0.0):
					errors.append(prefix+":"+str(index)+":bad-db")
			"actor":
				var actor := str(event.get("actor",""))
				if not _valid_token(actor):
					errors.append(prefix+":"+str(index)+":bad-actor")
				if typeof(event.get("visible",null))!=TYPE_BOOL:
					errors.append(prefix+":"+str(index)+":bad-visible")
				elif bool(event.get("visible")):
					saw_actor_show=true
				if event.has("pose") and not _valid_token(str(event.get("pose",""))):
					errors.append(prefix+":"+str(index)+":bad-pose")
			"camera":
				if reduced:
					errors.append(prefix+":"+str(index)+":camera-in-reduced")
				if event_time>=0.0 and event_time<reveal_time-0.001:
					errors.append(prefix+":"+str(index)+":camera-before-reveal")
				if not _finite_in(event.get("strength",null),0.01,1.0):
					errors.append(prefix+":"+str(index)+":bad-camera-strength")
				if not _finite_in(event.get("duration",null),0.05,0.60):
					errors.append(prefix+":"+str(index)+":bad-camera-duration")
			"light":
				if not _valid_token(str(event.get("key",""))):
					errors.append(prefix+":"+str(index)+":bad-light-key")
				if not _finite_in(event.get("intensity",null),0.0,1.2):
					errors.append(prefix+":"+str(index)+":bad-light-intensity")
				if event.has("pulses") and not _integer_in(event.get("pulses"),1,3):
					errors.append(prefix+":"+str(index)+":unsafe-light-pulses")
				if event.has("hz") and not _finite_in(event.get("hz"),0.0,3.0):
					errors.append(prefix+":"+str(index)+":unsafe-light-frequency")
			"caption":
				if not _valid_token(str(event.get("key",""))):
					errors.append(prefix+":"+str(index)+":bad-caption-key")
	if not saw_telegraph_cue:
		errors.append(prefix+":missing-telegraph-cue")
	if not saw_actor_show:
		errors.append(prefix+":missing-actor-show")

static func validate_definition(raw: Variant) -> Array[String]:
	var errors: Array[String] = []
	if not raw is Dictionary:
		return ["definition:not-dictionary"]
	var row: Dictionary = raw
	var id := str(row.get("id",""))
	if not _valid_token(id): errors.append("bad:id")
	if not _valid_vector(row.get("location",null)): errors.append("bad:location")
	if not _valid_vector(row.get("focus",null)): errors.append("bad:focus")
	var regions_value: Variant = row.get("regions",[])
	if not regions_value is Array or Array(regions_value).is_empty():
		errors.append("bad:regions")
	else:
		for region: Variant in regions_value:
			if typeof(region)!=TYPE_STRING or not _valid_token(String(region)):
				errors.append("bad:region-id")
	for numeric_key: String in ["trigger_radius","vertical_range","max_target_distance"]:
		if not _finite_in(row.get(numeric_key,null),0.2,30.0):
			errors.append("bad:"+numeric_key)
	for boolean_key: String in ["requires_los","requires_facing","once_only","auto_arm"]:
		if typeof(row.get(boolean_key,null))!=TYPE_BOOL:
			errors.append("bad:"+boolean_key)
	if not _finite_in(row.get("facing_dot",null),-1.0,1.0): errors.append("bad:facing_dot")
	if not _finite_in(row.get("cooldown",null),0.0,MAX_COOLDOWN): errors.append("bad:cooldown")
	if not _integer_in(row.get("intensity",null),1,3): errors.append("bad:intensity")
	if not _valid_token(str(row.get("actor_key",""))): errors.append("bad:actor_key")
	_validate_flag_spec(row.get("required_flags",{}),"required_flags",errors)
	_validate_flag_spec(row.get("forbidden_flags",{}),"forbidden_flags",errors)
	var telegraph_value: Variant = row.get("telegraph_time",null)
	var reveal_value: Variant = row.get("reveal_time",null)
	var recover_value: Variant = row.get("recover_time",null)
	var duration_value: Variant = row.get("duration",null)
	var telegraph := float(telegraph_value) if _finite_in(telegraph_value,0.0,8.0) else -1.0
	var reveal := float(reveal_value) if _finite_in(reveal_value,0.0,8.0) else -1.0
	var recover := float(recover_value) if _finite_in(recover_value,0.0,10.0) else -1.0
	var duration := float(duration_value) if _finite_in(duration_value,1.0,10.0) else -1.0
	if telegraph<0.0: errors.append("bad:telegraph_time")
	if reveal<0.0: errors.append("bad:reveal_time")
	if recover<0.0: errors.append("bad:recover_time")
	if duration<0.0: errors.append("bad:duration")
	# Allow one millisecond of floating-point slack: an authored boundary value
	# such as exactly MIN_TELEGRAPH_LEAD is valid even though decimal subtraction
	# is not exact in binary floating point.
	if telegraph>=0.0 and reveal>=0.0 and reveal-telegraph<MIN_TELEGRAPH_LEAD-0.001:
		errors.append("unfair:short-telegraph")
	if reveal>=0.0 and recover>=0.0 and recover-reveal<MIN_REVEAL_HOLD-0.001:
		errors.append("unfair:short-reveal")
	if recover>=0.0 and duration>=0.0 and duration-recover<MIN_RECOVERY-0.001:
		errors.append("unfair:no-recovery-tail")
	if recover>=0.0 and duration>=0.0 and recover>duration:
		errors.append("bad:recover-after-duration")
	var timeline: Variant = row.get("timeline",[])
	_validate_timeline(timeline,maxf(duration,0.0),maxf(telegraph,0.0),maxf(reveal,0.0),"timeline",false,errors)
	var has_camera := false
	if timeline is Array:
		for event_value: Variant in timeline:
			if event_value is Dictionary and str(event_value.get("type",""))=="camera": has_camera=true
	var reduced_timeline: Variant = row.get("reduced_timeline",[])
	if reduced_timeline is Array and not Array(reduced_timeline).is_empty():
		_validate_timeline(reduced_timeline,maxf(duration,0.0),maxf(telegraph,0.0),maxf(reveal,0.0),"reduced_timeline",true,errors)
	elif has_camera:
		errors.append("missing:reduced-motion-alternative")
	return errors

static func validate_authored() -> Array[String]:
	var errors: Array[String] = []
	var seen: Dictionary = {}
	for row: Dictionary in AUTHORED:
		var id := str(row.get("id",""))
		if seen.has(id): errors.append(id+":duplicate")
		seen[id]=true
		for error: String in validate_definition(row):
			errors.append(id+":"+error)
	return errors

func add_definition(raw: Dictionary) -> Array[String]:
	var errors := validate_definition(raw)
	var id := str(raw.get("id",""))
	if definitions.has(id): errors.append("duplicate:id")
	if not errors.is_empty(): return errors
	var copy := raw.duplicate(true)
	definitions[id]=copy
	definition_order.append(id)
	if bool(copy.get("auto_arm",true)): armed[id]=true
	return []

func has_definition(scare_id: String) -> bool:
	return definitions.has(scare_id)

func definition(scare_id: String) -> Dictionary:
	return definitions.get(scare_id,{}).duplicate(true) if definitions.has(scare_id) else {}

func ids() -> Array[String]:
	return definition_order.duplicate()

func arm(scare_id: String) -> bool:
	if not definitions.has(scare_id): return false
	armed[scare_id]=true
	return true

func disarm(scare_id: String) -> bool:
	if not definitions.has(scare_id): return false
	armed.erase(scare_id)
	return true

func is_armed(scare_id: String) -> bool:
	return bool(armed.get(scare_id,false))

func rearm(scare_id: String, clear_fired: bool=false) -> bool:
	if not definitions.has(scare_id): return false
	armed[scare_id]=true
	cooldown_until.erase(scare_id)
	if clear_fired: fired.erase(scare_id)
	return true

func set_intensity_limit(level: int) -> void:
	intensity_limit=clampi(level,1,3)

func set_authority_role(role: String) -> void:
	authority_role=role if VALID_ROLES.has(role) else "solo"

func _auto_arm_defaults() -> void:
	armed.clear()
	for id: String in definition_order:
		var row: Dictionary = definitions[id]
		if bool(row.get("auto_arm",true)): armed[id]=true

func fired_ids() -> Array[String]:
	var out: Array[String] = []
	for id: String in definition_order:
		if fired.has(id): out.append(id)
	return out

func serialize_state() -> Dictionary:
	var remaining_cooldowns: Dictionary = {}
	for id: String in cooldown_until.keys():
		var remaining := float(cooldown_until[id])-clock
		if remaining>0.0: remaining_cooldowns[id]=remaining
	var armed_ids: Array[String] = []
	for id: String in definition_order:
		if bool(armed.get(id,false)): armed_ids.append(id)
	return {"version":VERSION,"fired":fired_ids(),"armed":armed_ids,"cooldowns":remaining_cooldowns}

func restore_state(raw: Variant) -> bool:
	if not raw is Dictionary: return false
	var row: Dictionary = raw
	if not _finite_in(row.get("version",null),1.0,float(VERSION)) or int(row.get("version",0))!=VERSION:
		return false
	if not active.is_empty(): cancel_active("restore")
	fired.clear()
	cooldown_until.clear()
	_auto_arm_defaults()
	var armed_value: Variant = row.get("armed",null)
	if armed_value is Array:
		armed.clear()
		for id: String in definition_order:
			if Array(armed_value).has(id): armed[id]=true
	var fired_value: Variant = row.get("fired",[])
	if fired_value is Array:
		for id: String in definition_order:
			if Array(fired_value).has(id): fired[id]=true
	var cooldowns_value: Variant = row.get("cooldowns",{})
	if cooldowns_value is Dictionary:
		var rows: Dictionary = cooldowns_value
		for id: String in definition_order:
			if rows.has(id) and _finite_in(rows.get(id),0.0,MAX_COOLDOWN) and float(rows[id])>0.0:
				cooldown_until[id]=clock+float(rows[id])
	return true

func _flags_errors(spec_value: Variant, flags: Dictionary, forbidden: bool) -> Array[String]:
	var errors: Array[String] = []
	if spec_value is Dictionary:
		var spec: Dictionary = spec_value
		for key: Variant in spec.keys():
			var name := String(key)
			var expected: Variant = spec[key]
			var actual: Variant = flags.get(name,null)
			if forbidden:
				if actual==expected: errors.append("forbidden-story-flag:"+name)
			elif actual!=expected:
				errors.append("missing-story-flag:"+name)
	elif spec_value is Array:
		for key: Variant in spec_value:
			var name := String(key)
			if forbidden:
				if bool(flags.get(name,false)): errors.append("forbidden-story-flag:"+name)
			elif not bool(flags.get(name,false)):
				errors.append("missing-story-flag:"+name)
	return errors

func _line_of_sight_clear(scare_id: String, row: Dictionary, context: Dictionary) -> bool:
	if not bool(row.get("requires_los",true)): return true
	var direct: Variant = context.get("line_of_sight",null)
	if typeof(direct)==TYPE_BOOL: return bool(direct)
	var table_value: Variant = context.get("los",{})
	if table_value is Dictionary:
		var table: Dictionary = table_value
		if table.has(scare_id) and typeof(table.get(scare_id))==TYPE_BOOL:
			return bool(table[scare_id])
	if line_of_sight_solver.is_valid():
		var result: Variant = line_of_sight_solver.call(row.duplicate(true),context.duplicate(true))
		return typeof(result)==TYPE_BOOL and bool(result)
	return false

func validate_trigger(scare_id: String, context: Dictionary={}) -> Dictionary:
	var errors: Array[String] = []
	if not definitions.has(scare_id):
		return {"ok":false,"id":scare_id,"errors":["unknown-id"],"reason":"unknown-id"}
	var row: Dictionary = definitions[scare_id]
	if not bool(armed.get(scare_id,false)): errors.append("disarmed")
	if not active.is_empty(): errors.append("busy")
	if bool(row.get("once_only",false)) and fired.has(scare_id): errors.append("already-fired")
	if float(cooldown_until.get(scare_id,0.0))-clock>0.0001: errors.append("cooling-down")
	var role := str(context.get("role","solo"))
	if not VALID_ROLES.has(role): errors.append("bad-role")
	elif role=="guest": errors.append("guest-not-authoritative")
	if bool(context.get("suppress_scares",false)): errors.append("suppressed")
	if bool(context.get("dead",false)) or bool(context.get("down",false)): errors.append("player-unavailable")
	var region := str(context.get("region",""))
	var regions: Array = row.get("regions",[])
	if not regions.has(region): errors.append("wrong-region")
	var flags_value: Variant = context.get("story_flags",{})
	if not flags_value is Dictionary:
		errors.append("bad-story-flags")
	else:
		var flags: Dictionary = flags_value
		errors.append_array(_flags_errors(row.get("required_flags",{}),flags,false))
		errors.append_array(_flags_errors(row.get("forbidden_flags",{}),flags,true))
	var player_value: Variant = context.get("player_position",null)
	if not _valid_vector(player_value):
		errors.append("bad-player-position")
	else:
		var player_position: Vector3 = player_value
		var location: Vector3 = row.get("location")
		var horizontal := Vector2(player_position.x-location.x,player_position.z-location.z).length()
		if horizontal-float(row.get("trigger_radius",0.0))>0.0001: errors.append("out-of-range")
		if absf(player_position.y-location.y)-float(row.get("vertical_range",0.0))>0.0001: errors.append("out-of-vertical-range")
		if bool(row.get("requires_facing",true)):
			var forward_value: Variant = context.get("player_forward",null)
			if not _valid_vector(forward_value) or Vector3(forward_value).length_squared()<0.0001:
				errors.append("bad-player-forward")
			else:
				var eye_height := float(context.get("eye_height",1.55))
				if not is_finite(eye_height) or eye_height<0.0 or eye_height>3.0:
					errors.append("bad-eye-height")
				else:
					var focus: Vector3 = row.get("focus")
					var to_focus := focus-(player_position+Vector3.UP*eye_height)
					if to_focus.length_squared()<0.0001:
						errors.append("focus-too-close")
					else:
						var dot_value := Vector3(forward_value).normalized().dot(to_focus.normalized())
						if focus.distance_to(player_position)>float(row.get("max_target_distance",0.0))+0.0001:
							errors.append("target-out-of-range")
						if dot_value+0.0001<float(row.get("facing_dot",0.0)):
							errors.append("not-facing")
	if not _line_of_sight_clear(scare_id,row,context): errors.append("los-blocked")
	return {"ok":errors.is_empty(),"id":scare_id,"errors":errors,"reason":"" if errors.is_empty() else errors[0]}

func attempt(context: Dictionary={}) -> Dictionary:
	for scare_id: String in definition_order:
		var verdict := validate_trigger(scare_id,context)
		if bool(verdict.get("ok",false)):
			verdict["summary"]=_start(scare_id,context,false,0)
			verdict["started"]=true
			return verdict
	return {"ok":false,"id":"","errors":["no-eligible-scare"],"reason":"no-eligible-scare","started":false}

func try_trigger(scare_id: String, context: Dictionary={}) -> Dictionary:
	var verdict := validate_trigger(scare_id,context)
	if bool(verdict.get("ok",false)):
		verdict["summary"]=_start(scare_id,context,false,0)
		verdict["started"]=true
	else:
		verdict["started"]=false
	return verdict

func step(dt: float, context: Dictionary={}) -> Dictionary:
	var result := {"started":"","finished":""}
	if is_finite(dt) and dt>0.0: clock+=dt
	if not active.is_empty():
		# Player-relative event anchors follow the latest supplied authoritative
		# context; definition/focus anchors remain fixed. Accessibility and
		# intensity stay frozen for the active beat so presentation cannot mutate
		# halfway through a replicated scare.
		if _valid_vector(context.get("player_position",null)):
			active["player_position"]=context.get("player_position")
		var finished := _advance_active(dt)
		if not finished.is_empty(): result["finished"]=finished
	elif not context.is_empty():
		var verdict := attempt(context)
		if bool(verdict.get("started",false)): result["started"]=String(verdict.get("id",""))
	return result

func advance_time(seconds: float) -> void:
	step(seconds,{})

func _timeline_for(row: Dictionary, reduced: bool) -> Array:
	if reduced:
		var alternate: Variant = row.get("reduced_timeline",[])
		if alternate is Array and not Array(alternate).is_empty(): return alternate
		var safe: Array = []
		for event_value: Variant in row.get("timeline",[]):
			if not event_value is Dictionary: continue
			if str(event_value.get("type",""))=="camera": continue
			var event: Dictionary = event_value.duplicate(true)
			if str(event.get("type",""))=="light": event["intensity"]=minf(float(event.get("intensity",0.0)),0.24)
			safe.append(event)
		return safe
	return row.get("timeline",[])

func _phase_for(row: Dictionary, elapsed: float) -> String:
	if elapsed<float(row.get("telegraph_time",0.0)): return "setup"
	if elapsed<float(row.get("reveal_time",0.0)): return "telegraph"
	if elapsed<float(row.get("recover_time",0.0)): return "reveal"
	if elapsed<float(row.get("duration",0.0)): return "recovery"
	return "finished"

func _start(scare_id: String, context: Dictionary, remote: bool, serial: int) -> Dictionary:
	var row: Dictionary = definitions[scare_id]
	var reduced := bool(context.get("reduced_motion",reduced_motion_default))
	var intensity := clampi(mini(int(row.get("intensity",1)),intensity_limit),1,3)
	var network_intensity := int(context.get("network_intensity",0))
	if network_intensity>=1 and network_intensity<=3:
		intensity=mini(intensity,network_intensity)
	var context_player := Vector3.ZERO
	if _valid_vector(context.get("player_position",null)): context_player=context.get("player_position")
	var initial_phase := "telegraph" if float(row.get("telegraph_time",0.0))<=0.0001 else "setup"
	active={
		"id":scare_id,
		"elapsed":0.0,
		"next_event":0,
		"phase":initial_phase,
		"reduced_motion":reduced,
		"intensity":intensity,
		"remote":remote,
		"serial":serial,
		"participant":str(context.get("participant","")),
		"player_position":context_player,
		"shown":{}
	}
	fired[scare_id]=true
	if float(row.get("cooldown",0.0))>0.0:
		cooldown_until[scare_id]=clock+float(row.get("cooldown",0.0))
	var summary := {
		"id":scare_id,
		"phase":initial_phase,
		"reduced_motion":reduced,
		"intensity":intensity,
		"remote":remote,
		"serial":serial,
		"participant":str(context.get("participant","")),
		"started_at":clock
	}
	scare_started.emit(scare_id,summary.duplicate(true))
	scare_phase_changed.emit(scare_id,initial_phase)
	_process_due_events()
	return summary

func _next_phase_transition(row: Dictionary) -> Dictionary:
	if active.is_empty(): return {}
	match str(active.get("phase","")):
		"setup":
			return {"time":float(row.get("telegraph_time",INF)),"phase":"telegraph"}
		"telegraph":
			return {"time":float(row.get("reveal_time",INF)),"phase":"reveal"}
		"reveal":
			return {"time":float(row.get("recover_time",INF)),"phase":"recovery"}
		"recovery":
			return {"time":float(row.get("duration",INF)),"phase":"finished"}
	return {}

func _advance_active(dt: float) -> String:
	if active.is_empty(): return ""
	var row: Dictionary = definitions[String(active.get("id",""))]
	var duration := float(row.get("duration",0.0))
	var step_time := maxf(0.0,dt) if is_finite(dt) else 0.0
	var target := minf(duration,float(active.get("elapsed",0.0))+step_time)
	var timeline := _timeline_for(row,bool(active.get("reduced_motion",false)))
	# Merge phase thresholds and event times into one chronological stream. This
	# makes a single large catch-up step produce the same signal interleaving as
	# many small fixed-frame steps instead of skipping intermediate states.
	for guard: int in 4096:
		var next_event_time := INF
		var event_index := int(active.get("next_event",0))
		if event_index<timeline.size():
			next_event_time=float(timeline[event_index].get("t",INF))
		var transition := _next_phase_transition(row)
		var next_phase_time := float(transition.get("time",INF))
		var next_phase := str(transition.get("phase",""))
		if next_phase_time<=target+0.0001 and next_phase_time<=next_event_time+0.0001:
			active["elapsed"]=minf(next_phase_time,target)
			active["phase"]=next_phase
			scare_phase_changed.emit(String(active.get("id","")),next_phase)
			continue
		if next_event_time<=target+0.0001:
			active["elapsed"]=minf(next_event_time,target)
			_process_due_events()
			continue
		break
	active["elapsed"]=target
	if float(active.get("elapsed",0.0))>=duration-0.000001:
		var finished := String(active.get("id",""))
		_finish_active("completed")
		return finished
	return ""

func _process_due_events() -> void:
	if active.is_empty(): return
	var scare_id := String(active.get("id",""))
	var row: Dictionary = definitions[scare_id]
	var timeline := _timeline_for(row,bool(active.get("reduced_motion",false)))
	while int(active.get("next_event",0))<timeline.size():
		var event: Dictionary = timeline[int(active.get("next_event",0))]
		if float(event.get("t",INF))>float(active.get("elapsed",0.0))+0.0001: break
		active["next_event"]=int(active.get("next_event",0))+1
		_emit_timeline_event(event,row)

func _event_position(event: Dictionary, row: Dictionary, context_position: Vector3) -> Vector3:
	if _valid_vector(event.get("position",null)): return event.get("position")
	var place := str(event.get("at","focus"))
	var base := context_position
	if place=="focus": base=row.get("focus")
	elif place=="location": base=row.get("location")
	var offset := Vector3.ZERO
	if _valid_vector(event.get("offset",null)): offset=event.get("offset")
	return base+offset

func _emit_actor(actor_key: String, visible: bool, scare_id: String, pose: String) -> void:
	var shown: Dictionary = active.get("shown",{})
	if visible: shown[actor_key]=true
	else: shown.erase(actor_key)
	active["shown"]=shown
	actor_visibility_requested.emit(actor_key,visible,scare_id,pose)
	if actor_visibility_hook.is_valid(): actor_visibility_hook.call(actor_key,visible,scare_id,pose)

func _emit_timeline_event(event: Dictionary, row: Dictionary) -> void:
	if active.is_empty(): return
	var scare_id := String(active.get("id",""))
	var type := str(event.get("type",""))
	if type=="camera" and bool(active.get("reduced_motion",false)): return
	var player_position: Vector3 = active.get("player_position",Vector3.ZERO)
	var out := event.duplicate(true)
	out["id"]=scare_id
	out["phase"]=str(active.get("phase","telegraph"))
	out["scare_intensity"]=int(active.get("intensity",1))
	out["reduced_motion"]=bool(active.get("reduced_motion",false))
	out["position"]=_event_position(event,row,player_position)
	match type:
		"cue":
			var key := str(event.get("key",""))
			cue_requested.emit(scare_id,key,out.get("position",Vector3.ZERO),int(out.get("scare_intensity",1)))
			if cue_hook.is_valid(): cue_hook.call(scare_id,key,out.get("position",Vector3.ZERO),int(out.get("scare_intensity",1)))
		"actor":
			_emit_actor(str(event.get("actor",row.get("actor_key",""))),bool(event.get("visible",false)),scare_id,str(event.get("pose","")))
		"camera":
			var scales := [0.55,0.8,1.0]
			var strength: float = float(event.get("strength",0.0))*float(scales[clampi(int(active.get("intensity",1)),1,3)-1])
			var seconds := float(event.get("duration",0.0))
			out["scaled_strength"]=strength
			camera_impulse_requested.emit(strength,seconds,scare_id)
			if camera_impulse_hook.is_valid(): camera_impulse_hook.call(strength,seconds,scare_id)
	scare_event.emit(out)

func _hide_active_actors() -> void:
	if active.is_empty(): return
	var scare_id := String(active.get("id",""))
	var shown: Dictionary = active.get("shown",{})
	for actor_key: Variant in shown.keys():
		_emit_actor(String(actor_key),false,scare_id,"cleanup")
		scare_event.emit({
			"t":float(active.get("elapsed",0.0)),
			"type":"actor",
			"actor":String(actor_key),
			"visible":false,
			"pose":"cleanup",
			"cleanup":true,
			"id":scare_id,
			"phase":str(active.get("phase","")),
			"scare_intensity":int(active.get("intensity",1)),
			"reduced_motion":bool(active.get("reduced_motion",false))
		})

func _finish_active(reason: String) -> void:
	if active.is_empty(): return
	var scare_id := String(active.get("id",""))
	_hide_active_actors()
	active={}
	scare_finished.emit(scare_id,reason)

func cancel_active(reason: String="cancelled") -> bool:
	if active.is_empty(): return false
	_finish_active(reason)
	return true

func reset_ephemeral(reason: String="checkpoint") -> bool:
	return cancel_active(reason)

func _valid_sender(sender: String) -> bool:
	return VALID_SENDERS.has(sender)

func _integer_packet_value(value: Variant, low: int, high: int) -> bool:
	return _integer_in(value,low,high)

func _valid_packet_focus(value: Variant) -> bool:
	if not value is Array or Array(value).size()!=3: return false
	for index: int in 3:
		var low := -10.0 if index==1 else -250.0
		var high := 30.0 if index==1 else 250.0
		if not _finite_in(Array(value)[index],low,high): return false
	return true

func host_validate_scare_request(scare_id: String, sender: String, request: Variant, host_context: Dictionary) -> Dictionary:
	var errors: Array[String] = []
	if authority_role!="host": errors.append("not-host-authority")
	if not _valid_sender(sender): errors.append("invalid-sender")
	if not request is Dictionary:
		errors.append("invalid-request")
		return {"ok":false,"errors":errors,"packet":{}}
	var packet_in: Dictionary = request
	if str(packet_in.get("id",""))!=scare_id or scare_id.is_empty(): errors.append("id-mismatch")
	var nonce := -1
	if packet_in.has("nonce"):
		if not _integer_packet_value(packet_in.get("nonce"),0,1000000):
			errors.append("invalid-nonce")
		else:
			nonce=int(packet_in.get("nonce"))
			if nonce<=int(host_request_nonces.get(sender,-1)): errors.append("stale-nonce")
	var context := host_context.duplicate(true)
	context["role"]="host"
	context["participant"]=sender
	var verdict := validate_trigger(scare_id,context)
	errors.append_array(verdict.get("errors",[]))
	if not errors.is_empty():
		return {"ok":false,"errors":errors,"packet":{},"validation":verdict}
	if nonce>=0: host_request_nonces[sender]=nonce
	host_event_serial+=1
	var summary: Dictionary = _start(scare_id,context,false,host_event_serial)
	var row: Dictionary = definitions[scare_id]
	var focus: Vector3 = row.get("focus")
	var packet := {
		"version":VERSION,
		"id":scare_id,
		"seq":host_event_serial,
		"participant":sender,
		"intensity":int(summary.get("intensity",1)),
		"reduced":bool(summary.get("reduced_motion",false)),
		"host_clock":snappedf(clock,0.001),
		"focus":[focus.x,focus.y,focus.z]
	}
	return {"ok":true,"errors":[],"packet":packet,"summary":summary,"validation":verdict}

func guest_receive_scare_event(packet_value: Variant, local_context: Dictionary={}) -> Dictionary:
	var errors: Array[String] = []
	if authority_role!="guest": errors.append("not-guest-authority")
	if not packet_value is Dictionary:
		errors.append("invalid-packet")
		return {"ok":false,"errors":errors}
	var packet: Dictionary = packet_value
	if not _integer_packet_value(packet.get("version",null),VERSION,VERSION): errors.append("bad-version")
	var scare_id := str(packet.get("id",""))
	if not definitions.has(scare_id): errors.append("unknown-id")
	if not _integer_packet_value(packet.get("seq",null),1,1000000): errors.append("bad-seq")
	elif int(packet.get("seq"))<=last_guest_scare_seq: errors.append("stale-seq")
	if not _valid_sender(str(packet.get("participant",""))): errors.append("bad-participant")
	if not _integer_packet_value(packet.get("intensity",null),1,3): errors.append("bad-intensity")
	if typeof(packet.get("reduced",null))!=TYPE_BOOL: errors.append("bad-reduced")
	if not _finite_in(packet.get("host_clock",null),0.0,1000000.0): errors.append("bad-host-clock")
	if not _valid_packet_focus(packet.get("focus",null)): errors.append("bad-focus")
	if not active.is_empty(): errors.append("busy")
	if definitions.has(scare_id):
		var row: Dictionary = definitions[scare_id]
		if bool(row.get("once_only",false)) and fired.has(scare_id): errors.append("already-fired")
		# The focus is redundant with the authored definition, but comparing it
		# catches corrupted/tampered transport rows before presentation. The exact
		# authored location still drives the local event positions.
		var focus_value: Variant = packet.get("focus",null)
		if _valid_packet_focus(focus_value):
			var focus_array: Array = focus_value
			var packet_focus := Vector3(float(focus_array[0]),float(focus_array[1]),float(focus_array[2]))
			var expected_focus: Vector3 = row.get("focus")
			if packet_focus.distance_squared_to(expected_focus)>0.0001:
				errors.append("focus-mismatch")
	if not errors.is_empty(): return {"ok":false,"errors":errors}
	last_guest_scare_seq=int(packet.get("seq"))
	var context := local_context.duplicate(true)
	context["role"]="guest"
	context["participant"]=str(packet.get("participant",""))
	context["network_intensity"]=int(packet.get("intensity",3))
	var summary: Dictionary = _start(scare_id,context,true,int(packet.get("seq")))
	return {"ok":true,"errors":[],"summary":summary}
