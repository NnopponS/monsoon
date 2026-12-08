extends RefCounted
## Pure combat difficulty data. No scene, save, network, or global state lives here.
## Standard is the compatibility baseline for old expeditions and malformed input.
const DEFAULT_ID := "standard"
const IDS := ["story","standard","survival"]

const PROFILES := {
	"story":{
		"enemy_hp_mult":0.85,
		"enemy_damage_mult":0.65,
		"enemy_speed_mult":0.92,
		"telegraph_mult":1.25,
		"recovery_mult":1.20,
		"initial_delay_mult":1.25,
		"wake_distance_mult":0.85,
		"attack_budget_total":1,
		"attack_budget_melee":1,
		"attack_budget_ranged":1,
		"min_attack_gap":0.85,
		"flank_angle_deg":30.0,
		"ranged_delay_mult":1.20,
		"kill_heal":10.0,
		"regen_mult":1.25,
		"energy_rate_mult":1.15,
		"overlap_grace_seconds":0.45,
		"overlap_damage_mult":0.35,
		"counter_recovery_bonus":0.45,
		"boss_hp_mult":0.90,
		"boss_damage_mult":0.70,
		"boss_script_time_mult":1.15,
		"boss_adds_cap":0,
		"vulnerability_damage_mult":1.35,
		"vulnerability_seconds":1.60,
		"environmental_stagger_seconds":2.00,
		"environmental_damage_mult":1.60
	},
	"standard":{
		"enemy_hp_mult":1.00,
		"enemy_damage_mult":1.00,
		"enemy_speed_mult":1.00,
		"telegraph_mult":1.00,
		"recovery_mult":1.00,
		"initial_delay_mult":1.00,
		"wake_distance_mult":1.00,
		"attack_budget_total":2,
		"attack_budget_melee":1,
		"attack_budget_ranged":1,
		"min_attack_gap":0.45,
		"flank_angle_deg":45.0,
		"ranged_delay_mult":1.00,
		"kill_heal":0.0,
		"regen_mult":1.00,
		"energy_rate_mult":1.00,
		"overlap_grace_seconds":0.30,
		"overlap_damage_mult":0.50,
		"counter_recovery_bonus":0.35,
		"boss_hp_mult":1.00,
		"boss_damage_mult":1.00,
		"boss_script_time_mult":1.00,
		"boss_adds_cap":1,
		"vulnerability_damage_mult":1.25,
		"vulnerability_seconds":1.35,
		"environmental_stagger_seconds":1.50,
		"environmental_damage_mult":1.50
	},
	"survival":{
		"enemy_hp_mult":1.05,
		"enemy_damage_mult":1.05,
		"enemy_speed_mult":1.08,
		"telegraph_mult":0.95,
		"recovery_mult":0.90,
		"initial_delay_mult":0.90,
		"wake_distance_mult":1.10,
		"attack_budget_total":3,
		"attack_budget_melee":2,
		"attack_budget_ranged":1,
		"min_attack_gap":0.25,
		"flank_angle_deg":60.0,
		"ranged_delay_mult":0.85,
		"kill_heal":0.0,
		"regen_mult":0.65,
		"energy_rate_mult":0.80,
		"overlap_grace_seconds":0.18,
		"overlap_damage_mult":0.75,
		"counter_recovery_bonus":0.25,
		"boss_hp_mult":1.05,
		"boss_damage_mult":1.00,
		"boss_script_time_mult":0.90,
		"boss_adds_cap":2,
		"vulnerability_damage_mult":1.20,
		"vulnerability_seconds":1.10,
		"environmental_stagger_seconds":1.20,
		"environmental_damage_mult":1.40
	}
}

const POSITIVE_KEYS := [
	"enemy_hp_mult","enemy_damage_mult","enemy_speed_mult","telegraph_mult","recovery_mult",
	"initial_delay_mult","wake_distance_mult","min_attack_gap","flank_angle_deg","ranged_delay_mult",
	"regen_mult","energy_rate_mult","overlap_grace_seconds","overlap_damage_mult","counter_recovery_bonus",
	"boss_hp_mult","boss_damage_mult","boss_script_time_mult","vulnerability_damage_mult","vulnerability_seconds",
	"environmental_stagger_seconds","environmental_damage_mult"
]
const NONNEGATIVE_KEYS := ["kill_heal"]
const TOKEN_KEYS := ["attack_budget_total","attack_budget_melee","attack_budget_ranged"]
const INTEGER_KEYS := ["attack_budget_total","attack_budget_melee","attack_budget_ranged","boss_adds_cap"]
const REQUIRED_KEYS := POSITIVE_KEYS + NONNEGATIVE_KEYS + INTEGER_KEYS
const BASELINE_ONE_KEYS := [
	"enemy_hp_mult","enemy_damage_mult","enemy_speed_mult","telegraph_mult","recovery_mult",
	"initial_delay_mult","wake_distance_mult","ranged_delay_mult","regen_mult","energy_rate_mult",
	"boss_hp_mult","boss_damage_mult","boss_script_time_mult"
]

static func normalize_id(raw:Variant) -> String:
	if not raw is String: return DEFAULT_ID
	var id:=String(raw).strip_edges().to_lower()
	return id if PROFILES.has(id) else DEFAULT_ID

static func profile_for(raw:Variant=DEFAULT_ID) -> Dictionary:
	var profile:Dictionary=PROFILES[normalize_id(raw)]
	return profile.duplicate(true)

static func _plain_number(value:Variant) -> bool:
	return value is int or value is float

static func _positive_number(value:Variant) -> bool:
	return _plain_number(value) and is_finite(float(value)) and float(value)>0.0

static func _nonnegative_number(value:Variant) -> bool:
	return _plain_number(value) and is_finite(float(value)) and float(value)>=0.0

static func _integer_number(value:Variant) -> bool:
	return _plain_number(value) and is_finite(float(value)) and floorf(float(value))==float(value) and int(value)>=0

static func _token_shape_valid(profile:Dictionary) -> bool:
	var total:=int(profile.get("attack_budget_total",0))
	var melee:=int(profile.get("attack_budget_melee",0))
	var ranged:=int(profile.get("attack_budget_ranged",0))
	return melee<=total and ranged<=total and melee+ranged>=total

static func validate(raw:Variant) -> Array[String]:
	var errors:Array[String]=[]
	if not raw is Dictionary:
		errors.append("profile is not a Dictionary")
		return errors
	var profile:Dictionary=raw
	for key in REQUIRED_KEYS:
		if not profile.has(key): errors.append("missing:"+key)
	for key in profile.keys():
		if not REQUIRED_KEYS.has(String(key)): errors.append("unknown:"+str(key))
	for key in POSITIVE_KEYS:
		if profile.has(key) and not _positive_number(profile[key]): errors.append("not-positive-finite:"+key)
	for key in NONNEGATIVE_KEYS:
		if profile.has(key) and not _nonnegative_number(profile[key]): errors.append("not-nonnegative-finite:"+key)
	var integers_ok:=true
	for key in INTEGER_KEYS:
		if profile.has(key) and not _integer_number(profile[key]):
			errors.append("not-nonnegative-integer:"+key)
			integers_ok=false
	if integers_ok and TOKEN_KEYS.all(func(key:String):return profile.has(key)) and not _token_shape_valid(profile):
		errors.append("attack token budgets cannot represent the total")
	return errors

static func validate_builtin() -> Array[String]:
	var errors:Array[String]=[]
	for id in IDS:
		var profile:Dictionary=PROFILES[id]
		for error in validate(profile): errors.append(id+":"+error)
		if id in ["standard","survival"] and not is_zero_approx(float(profile.get("kill_heal",-1.0))):
			errors.append(id+":kill_heal must remain zero")
		if id=="standard":
			for key in BASELINE_ONE_KEYS:
				if not is_equal_approx(float(profile.get(key,0.0)),1.0): errors.append(id+":baseline is not 1.0:"+key)
	return errors

static func sanitize(raw:Variant, profile_id:Variant=null) -> Dictionary:
	# Without an explicit profile ID this is a neutral field-wise repair of custom
	# rules. Passing an ID additionally enforces that built-in profile's invariants.
	var enforce_profile:=profile_id!=null
	var id:=normalize_id(profile_id) if enforce_profile else DEFAULT_ID
	var clean:=profile_for(id)
	if raw is Dictionary:
		var source:Dictionary=raw
		for key in POSITIVE_KEYS:
			if source.has(key) and _positive_number(source[key]): clean[key]=float(source[key])
		for key in NONNEGATIVE_KEYS:
			if source.has(key) and _nonnegative_number(source[key]): clean[key]=float(source[key])
		for key in INTEGER_KEYS:
			if source.has(key) and _integer_number(source[key]): clean[key]=int(source[key])
		if not _token_shape_valid(clean):
			var fallback:Dictionary=PROFILES[id]
			for key in TOKEN_KEYS: clean[key]=int(fallback[key])
	if enforce_profile and id in ["standard","survival"]:
		clean["kill_heal"]=0.0
	if enforce_profile and id=="standard":
		for key in BASELINE_ONE_KEYS: clean[key]=1.0
	return clean
