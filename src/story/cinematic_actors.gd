extends Node3D
## Deterministic skeletal cast layer for camera-led cutscenes.
##
## This node is deliberately additive: cinematic.gd does not own or know about
## it. A host/future integration adds this node under its film rig, calls
## begin(scene, providers), evaluates with the shared scene_id + elapsed time,
## and calls finish()/skip() before handback. Party visual roles are casting
## costumes only; they are not loadout, class, gear or save identities.
signal scene_started(scene_id: String)
signal scene_finished(scene_id: String, skipped: bool)
signal validation_failed(errors: Array)

const PARTY_RIG := preload("res://src/systems/player_avatar_rig.gd")
const COOP_AVATAR := preload("res://src/systems/coop_avatar.gd")
const ROLE_DATA := preload("res://src/systems/classes.gd")
const VILLAGE_NPCS := preload("res://src/world/village_npcs.gd")
const MERCHANT := preload("res://src/world/merchant.gd")
const ECHO := preload("res://src/core/echo.gd")

const SCHEMA_VERSION := 1
# Canonical cast ids are stable story identifiers. The role strings on the
# right select only the existing 19-bone visual silhouette/equipment batch.
const PARTY_VISUAL_BY_CHARACTER := {
	"ton": "listener",
	"khim": "keeper",
	"aom": "runner",
	"ek": "warden"
}
const PARTY_IDS := ["ton", "khim", "aom", "ek"]
const NPC_IDS := ["yaem", "rit", "fon", "somphon", "kla", "sek", "chuen", "kwan", "preecha", "pheng", "nop", "phanom", "det", "chuap", "driver", "child", "child_voice", "paeng", "tawi"]
const MERCHANT_IDS := ["mali"]
const ECHO_FORMS := {
	"ghost": 5,
	"mob": 0,
	"echo_moth": 0,
	"echo_skater": 1,
	"echo_shell": 2,
	"echo_channel": 3,
	"echo_sentinel": 4,
	"echo_ribbon": 5
}
const VALID_VISUAL_ROLES := ["listener", "keeper", "warden", "runner"]
const ANIMATION_KEYS := [
	"idle_breathe", "locomote", "turn_step", "talk", "listen", "gesture",
	"use_handheld", "inspect_carry", "repair_tie", "heal_revive",
	"recoil_down_getup", "ghost_emerge_submerge", "ghost_stalk_attack",
	"ghost_release_dissolve", "scare_burst"
]
const VALID_SOURCES := ["auto", "spawn", "placeholder", "borrow", "existing"]
const VALID_KINDS := ["party", "npc", "merchant", "echo", "mob"]
const BONE_CANDIDATES := {
	"hips": ["pelvis", "Hips"],
	"spine": ["spine"],
	"chest": ["chest", "Chest"],
	"neck": ["neck"],
	"head": ["head", "Head"],
	"jaw": ["Jaw"],
	"clavicle_l": ["clavicle_L"],
	"clavicle_r": ["clavicle_R"],
	"arm_l": ["arm_L", "ShoulderL", "UpperArm.L"],
	"arm_r": ["arm_R", "ShoulderR", "UpperArm.R"],
	"elbow_l": ["elbow_L", "ElbowL", "Forearm.L"],
	"elbow_r": ["elbow_R", "ElbowR", "Forearm.R"],
	"wrist_l": ["wrist_L", "HandL", "Hand.L"],
	"wrist_r": ["wrist_R", "HandR", "Hand.R"],
	"thigh_l": ["thigh_L", "ThighL"],
	"thigh_r": ["thigh_R", "ThighR"],
	"knee_l": ["knee_L", "KneeL"],
	"knee_r": ["knee_R", "KneeR"],
	"ankle_l": ["ankle_L", "AnkleL"],
	"ankle_r": ["ankle_R", "AnkleR"],
	"eye_l": ["EyeL", "Eyes.L"],
	"eye_r": ["EyeR", "Eyes.R"]
}

var reduced_motion := false
var running := false
var active_scene_id := ""
var active_duration := 0.0
var active_shot: Dictionary = {}
var active_lines: Array = []
var validation_errors: Array[String] = []

var _scene: Dictionary = {}
var _presence: Array = []
var _tracks: Array = []
var _tracks_by_actor: Dictionary = {}
var _shots: Array = []
var _lines: Array = []
var _actors: Dictionary = {}
var _controlled_nodes: Dictionary = {}
var _owned_helpers: Array = []
var _last_spawn_error := ""

static func schema_template() -> Dictionary:
	return {
		"schema_version": SCHEMA_VERSION,
		"scene_id": "example_scene",
		"duration": 4.0,
		"actor_presence": [
			{"actor": "khim", "kind": "party", "source": "spawn", "required": true, "at": [0.0, 0.0, 0.0], "yaw": 0.0}
		],
		"shots": [
			{"id": "wide", "start": 0.0, "end": 4.0}
		],
		"lines": [
			{"actor": "khim", "start": 0.4, "end": 2.2, "text": "The tape is still turning."}
		],
		"tracks": [
			{"actor": "khim", "animation": "locomote", "start": 0.0, "end": 2.0, "from": [0.0, 0.0, 0.0], "to": [0.0, 0.0, 1.4]},
			{"actor": "khim", "animation": "talk", "start": 2.0, "end": 4.0}
		]
	}

static func canonical_actor_ids() -> Array[String]:
	var out: Array[String] = []
	for id: String in PARTY_IDS: out.append(id)
	for id: String in NPC_IDS: out.append(id)
	for id: String in MERCHANT_IDS: out.append(id)
	for id: String in ECHO_FORMS.keys(): out.append(id)
	out.sort()
	return out

static func animation_keys() -> Array[String]:
	var out: Array[String] = []
	for key: String in ANIMATION_KEYS: out.append(key)
	return out

static func visual_role_for_character(id: String) -> String:
	# This intentionally returns a visual rig key, never a gameplay loadout.
	return str(PARTY_VISUAL_BY_CHARACTER.get(id, ""))

static func is_known_actor(id: String) -> bool:
	return id in PARTY_IDS or id in NPC_IDS or id in MERCHANT_IDS or ECHO_FORMS.has(id)

static func kind_for_actor(id: String) -> String:
	if id in PARTY_IDS: return "party"
	if id in NPC_IDS: return "npc"
	if id in MERCHANT_IDS: return "merchant"
	if ECHO_FORMS.has(id): return "echo"
	return ""

# Godot cameras and characters face their local -Z axis. All cinematic blocking
# uses these two helpers instead of open-coded sign conventions.
static func forward_for_yaw(yaw: float) -> Vector3:
	return Vector3(-sin(yaw), 0.0, -cos(yaw)).normalized()

static func yaw_to_face(from_position: Vector3, target_position: Vector3) -> float:
	var offset := target_position - from_position
	offset.y = 0.0
	if offset.length_squared() < 0.000001: return 0.0
	return atan2(-offset.x, -offset.z)

static func facing_dot(position: Vector3, yaw: float, target_position: Vector3) -> float:
	var offset := target_position - position
	offset.y = 0.0
	if offset.length_squared() < 0.000001: return 1.0
	return forward_for_yaw(yaw).dot(offset.normalized())

static func actor_forward(node: Node3D) -> Vector3:
	if not is_instance_valid(node): return Vector3.FORWARD
	var forward := -node.global_transform.basis.z
	forward.y = 0.0
	if forward.length_squared() < 0.000001: return Vector3.FORWARD
	return forward.normalized()

static func validate_scene(data: Variant) -> Array[String]:
	var errors: Array[String] = []
	if not data is Dictionary:
		errors.append("scene must be a Dictionary")
		return errors
	var scene: Dictionary = data
	if int(scene.get("schema_version", SCHEMA_VERSION)) != SCHEMA_VERSION:
		errors.append("unsupported schema_version '%s'" % str(scene.get("schema_version")))
	var scene_id := str(scene.get("scene_id", ""))
	if scene_id.is_empty():
		errors.append("scene_id is required")
	if scene.has("duration") and (not _is_num(scene.duration) or float(scene.duration) <= 0.0):
		errors.append("duration must be a positive number")
	var declared := {}
	if scene.has("actor_presence"):
		if not scene.actor_presence is Array:
			errors.append("actor_presence must be an Array")
		else:
			for i in range(scene.actor_presence.size()):
				var row: Variant = scene.actor_presence[i]
				var where := "actor_presence[%d]" % i
				if not row is Dictionary:
					errors.append(where + " must be a Dictionary")
					continue
				var id := str(row.get("actor", ""))
				_validate_actor(id, where, errors)
				if not id.is_empty() and is_known_actor(id):
					if declared.has(id): errors.append("duplicate actor '%s' in actor_presence" % id)
					declared[id] = true
				if row.has("kind"):
					var kind := str(row.kind)
					if kind not in VALID_KINDS:
						errors.append("unknown actor kind '%s' in %s" % [kind, where])
					else:
						var wanted := kind_for_actor(id)
						var normalized := "echo" if kind == "mob" else kind
						if not wanted.is_empty() and normalized != wanted:
							errors.append("actor '%s' kind '%s' does not match '%s' in %s" % [id, kind, wanted, where])
				if row.has("source") and str(row.source) not in VALID_SOURCES:
					errors.append("unknown actor source '%s' in %s" % [str(row.source), where])
				if row.has("visual") and str(row.visual) not in VALID_VISUAL_ROLES:
					errors.append("unknown party visual '%s' in %s" % [str(row.visual), where])
				if row.has("at") and not _is_vec3ish(row.at): errors.append("at must be a Vector3 or [x,y,z] in " + where)
				if row.has("rotation") and not _is_vec3ish(row.rotation): errors.append("rotation must be a Vector3 or [x,y,z] in " + where)
				if row.has("yaw") and not _is_num(row.yaw): errors.append("yaw must be numeric in " + where)
				if row.has("scale") and not _is_scaleish(row.scale): errors.append("scale must be numeric, Vector3 or [x,y,z] in " + where)
				if row.has("face") and not _is_vec3ish(row.face): errors.append("face must be a Vector3 or [x,y,z] in " + where)
				if row.has("face_actor"):
					var face_actor := str(row.face_actor)
					if face_actor.is_empty() or not is_known_actor(face_actor): errors.append("unknown face_actor '%s' in %s" % [face_actor, where])
					elif face_actor == id: errors.append("face_actor cannot be the actor itself in " + where)
				if row.has("visible") and not row.visible is bool: errors.append("visible must be a bool in " + where)
	if scene.has("tracks"):
		if not scene.tracks is Array:
			errors.append("tracks must be an Array")
		else:
			for i in range(scene.tracks.size()):
				var row: Variant = scene.tracks[i]
				var where := "tracks[%d]" % i
				if not row is Dictionary:
					errors.append(where + " must be a Dictionary")
					continue
				_validate_actor(str(row.get("actor", "")), where, errors)
				var clip := str(row.get("animation", row.get("clip", "")))
				if clip not in ANIMATION_KEYS:
					errors.append("unknown animation '%s' in %s" % [clip, where])
				_validate_span(row, where, errors)
				for key in ["from", "to", "at", "face"]:
					if row.has(key) and not _is_vec3ish(row[key]): errors.append(key + " must be a Vector3 or [x,y,z] in " + where)
				for key in ["yaw", "from_yaw", "to_yaw", "speed", "amount", "phase"]:
					if row.has(key) and not _is_num(row[key]): errors.append(key + " must be numeric in " + where)
	if scene.has("shots"):
		if not scene.shots is Array:
			errors.append("shots must be an Array")
		else:
			for i in range(scene.shots.size()):
				var row: Variant = scene.shots[i]
				var where := "shots[%d]" % i
				if not row is Dictionary:
					errors.append(where + " must be a Dictionary")
				else:
					_validate_span(row, where, errors)
					for key in ["camera", "focus", "camera_from", "camera_to", "focus_from", "focus_to"]:
						if row.has(key) and not _is_vec3ish(row[key]): errors.append(key + " must be a Vector3 or [x,y,z] in " + where)
					for key in ["fov", "fov_from", "fov_to", "aspect", "camera_min_distance"]:
						if row.has(key) and not _is_num(row[key]): errors.append(key + " must be numeric in " + where)
	if scene.has("lines"):
		if not scene.lines is Array:
			errors.append("lines must be an Array")
		else:
			for i in range(scene.lines.size()):
				var row: Variant = scene.lines[i]
				var where := "lines[%d]" % i
				if not row is Dictionary:
					errors.append(where + " must be a Dictionary")
				else:
					if row.has("actor"): _validate_actor(str(row.actor), where, errors)
					if row.has("listener"):
						var listener := str(row.listener)
						_validate_actor(listener, where, errors)
						if listener == str(row.get("actor", "")): errors.append("listener cannot be the speaker in " + where)
					for key in ["animation", "action", "listener_animation"]:
						if row.has(key) and str(row[key]) not in ANIMATION_KEYS: errors.append("unknown " + key + " '" + str(row[key]) + "' in " + where)
					_validate_span(row, where, errors)
	if errors.is_empty():
		for error: String in validate_orientation(scene): errors.append(error)
		for error: String in validate_camera_coverage(scene): errors.append(error)
		for error: String in _validate_participants(scene): errors.append(error)
	return errors

static func _validate_actor(id: String, where: String, errors: Array[String]) -> void:
	if id.is_empty():
		errors.append("actor is required in " + where)
	elif not is_known_actor(id):
		errors.append("unknown actor '%s' in %s" % [id, where])

static func _validate_span(row: Dictionary, where: String, errors: Array[String]) -> void:
	if not row.has("start") or not _is_num(row.start): errors.append("start must be numeric in " + where)
	if not row.has("end") or not _is_num(row.end): errors.append("end must be numeric in " + where)
	if row.has("start") and row.has("end") and _is_num(row.start) and _is_num(row.end) and float(row.end) <= float(row.start):
		errors.append("end must be greater than start in " + where)

static func _is_num(v: Variant) -> bool:
	return typeof(v) == TYPE_INT or typeof(v) == TYPE_FLOAT

static func _is_vec3ish(v: Variant) -> bool:
	if v is Vector3: return true
	if v is Array and v.size() == 3:
		return _is_num(v[0]) and _is_num(v[1]) and _is_num(v[2])
	if v is Dictionary and v.has("x") and v.has("y") and v.has("z"):
		return _is_num(v.x) and _is_num(v.y) and _is_num(v.z)
	return false

static func _is_scaleish(v: Variant) -> bool:
	return _is_num(v) or _is_vec3ish(v)

static func validate_orientation(data: Variant) -> Array[String]:
	var errors: Array[String] = []
	if not data is Dictionary: return errors
	var scene: Dictionary = data
	var presence := _presence_by_id(scene)
	for row: Dictionary in presence.values():
		var id := str(row.get("actor", ""))
		var where := "actor_presence[%s]" % id
		if not row.has("at"): continue
		var position := _vec3(row.at)
		var has_authored_yaw := row.has("yaw") or row.has("rotation")
		var yaw := _presence_yaw(row)
		if row.has("face") and has_authored_yaw:
			var target := _vec3(row.face)
			if _flat_distance(position, target) > 0.05 and facing_dot(position, yaw, target) < -0.35:
				errors.append("actor '%s' is backwards from its face target in %s" % [id, where])
		if row.has("face_actor"):
			var target_id := str(row.face_actor)
			if not presence.has(target_id):
				errors.append("face_actor '%s' is not present for actor '%s'" % [target_id, id])
			elif has_authored_yaw:
				var target_position := _vec3(presence[target_id].get("at", Vector3.ZERO))
				if _flat_distance(position, target_position) > 0.05 and facing_dot(position, yaw, target_position) < -0.35:
					errors.append("actor '%s' is backwards from actor '%s'" % [id, target_id])
	for i in range(scene.get("lines", []).size()):
		var line: Variant = scene.lines[i]
		if not line is Dictionary or not line.has("listener"): continue
		var speaker := str(line.get("actor", ""))
		var listener := str(line.get("listener", ""))
		if not presence.has(speaker) or not presence.has(listener): continue
		var midpoint := (float(line.get("start", 0.0)) + float(line.get("end", 0.0))) * 0.5
		var speaker_pose := _validation_pose(scene, speaker, midpoint)
		var listener_pose := _validation_pose(scene, listener, midpoint)
		if _flat_distance(speaker_pose.position, listener_pose.position) < 0.45:
			errors.append("speaker '%s' and listener '%s' are too close to face each other in lines[%d]" % [speaker, listener, i])
	return errors

static func validate_camera_coverage(data: Variant) -> Array[String]:
	var errors: Array[String] = []
	if not data is Dictionary: return errors
	var scene: Dictionary = data
	var shots: Array = []
	for row: Variant in scene.get("shots", []):
		if not row is Dictionary: continue
		if not bool(row.get("coverage", true)): continue
		if row.has("camera") or row.has("camera_from"): shots.append(row)
	if shots.is_empty(): return errors
	for row: Variant in scene.get("actor_presence", []):
		if not row is Dictionary: continue
		var id := str(row.get("actor", ""))
		if id.is_empty() or not bool(row.get("visible", true)): continue
		var visible_samples := 0
		var backwards_samples := 0
		var closest_camera := INF
		var closest_allowed := 0.35
		for shot: Dictionary in shots:
			var start := maxf(float(shot.get("start", 0.0)), 0.0)
			var shot_end := minf(float(shot.get("end", start)), float(scene.get("duration", shot.get("end", start))))
			if shot_end < start: continue
			var times := [start, (start + shot_end) * 0.5, shot_end]
			for sample_time: float in times:
				var pose := _validation_pose(scene, id, sample_time)
				var frame := _camera_frame_for_shot(shot, sample_time)
				if frame.is_empty(): continue
				var torso: Vector3 = pose.position + Vector3(0.0, 1.15, 0.0)
				if not _point_visible_in_frame(torso, frame): continue
				visible_samples += 1
				var camera_distance: float = frame.camera.distance_to(torso)
				if camera_distance < closest_camera:
					closest_camera = camera_distance
					closest_allowed = float(frame.get("camera_min_distance", 0.35))
				var toward_camera: Vector3 = frame.camera - pose.position
				toward_camera.y = 0.0
				if toward_camera.length_squared() > 0.0001 and forward_for_yaw(float(pose.yaw)).dot(toward_camera.normalized()) < -0.78:
					backwards_samples += 1
		if visible_samples == 0:
			errors.append("actor '%s' is invisible in every camera-covered shot" % id)
		else:
			if backwards_samples == visible_samples:
				errors.append("actor '%s' is backwards to the camera in every visible sample" % id)
			if closest_camera < closest_allowed:
				errors.append("actor '%s' enters the camera safe distance" % id)
	return errors

static func _validate_participants(scene: Dictionary) -> Array[String]:
	var errors: Array[String] = []
	var participants := {}
	var speakers := {}
	for row: Variant in scene.get("actor_presence", []):
		if row is Dictionary: participants[str(row.get("actor", ""))] = true
	for row: Variant in scene.get("tracks", []):
		if row is Dictionary: participants[str(row.get("actor", ""))] = true
	for i in range(scene.get("lines", []).size()):
		var line: Variant = scene.lines[i]
		if not line is Dictionary: continue
		var speaker := str(line.get("actor", ""))
		if not speaker.is_empty():
			speakers[speaker] = true
			if not participants.has(speaker): errors.append("line speaker '%s' is not present or animated in lines[%d]" % [speaker, i])
		var listener := str(line.get("listener", ""))
		if not listener.is_empty() and not participants.has(listener): errors.append("listener '%s' is not present or animated in lines[%d]" % [listener, i])
	for row: Variant in scene.get("actor_presence", []):
		if not row is Dictionary: continue
		var id := str(row.get("actor", ""))
		if bool(row.get("visible", true)): continue
		if bool(row.get("required", false)): errors.append("required actor '%s' cannot be invisible" % id)
		elif speakers.has(id): errors.append("speaking actor '%s' cannot be invisible" % id)
	return errors

static func _presence_by_id(scene: Dictionary) -> Dictionary:
	var out := {}
	for row: Variant in scene.get("actor_presence", []):
		if row is Dictionary and is_known_actor(str(row.get("actor", ""))): out[str(row.actor)] = row
	return out

static func _presence_yaw(row: Dictionary) -> float:
	if row.has("rotation"): return _vec3(row.rotation).y
	return float(row.get("yaw", 0.0))

static func _flat_distance(a: Vector3, b: Vector3) -> float:
	var d := b - a
	d.y = 0.0
	return d.length()

static func _validation_pose(scene: Dictionary, id: String, time: float) -> Dictionary:
	var row: Dictionary = {}
	for candidate: Variant in scene.get("actor_presence", []):
		if candidate is Dictionary and str(candidate.get("actor", "")) == id:
			row = candidate
			break
	var position := _vec3(row.get("at", Vector3.ZERO))
	var yaw := _presence_yaw(row) if not row.is_empty() else 0.0
	if row.has("face") and not row.has("yaw") and not row.has("rotation"):
		yaw = yaw_to_face(position, _vec3(row.face))
	elif row.has("face_actor") and not row.has("yaw") and not row.has("rotation"):
		for target_row: Variant in scene.get("actor_presence", []):
			if target_row is Dictionary and str(target_row.get("actor", "")) == str(row.face_actor):
				yaw = yaw_to_face(position, _vec3(target_row.get("at", Vector3.ZERO)))
				break
	var timed: Array = []
	var raw_tracks: Array = scene.get("tracks", [])
	for i in range(raw_tracks.size()):
		var track: Variant = raw_tracks[i]
		if not track is Dictionary or str(track.get("actor", "")) != id: continue
		if time < float(track.get("start", 0.0)) or time > float(track.get("end", 0.0)): continue
		var copy: Dictionary = track.duplicate(true)
		copy["index"] = i
		copy["layer"] = int(copy.get("layer", 0))
		timed.append(copy)
	timed.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if a.layer != b.layer: return int(a.layer) < int(b.layer)
		if not is_equal_approx(float(a.start), float(b.start)): return float(a.start) < float(b.start)
		return int(a.index) < int(b.index)
	)
	for track: Dictionary in timed:
		var span := maxf(0.0001, float(track.end) - float(track.start))
		var u := clampf((time - float(track.start)) / span, 0.0, 1.0)
		var blend := u if str(track.get("ease", "smooth")) == "linear" else smoothstep(0.0, 1.0, u)
		if track.has("at"):
			position = _vec3(track.at, position)
		elif track.has("from") or track.has("to"):
			var a: Vector3 = _vec3(track.get("from", position), position)
			var b: Vector3 = _vec3(track.get("to", a), a)
			position = a.lerp(b, blend)
			if bool(track.get("orient_to_motion", false)) and a.distance_squared_to(b) > 0.0001:
				yaw = yaw_to_face(a, b)
		if track.has("yaw"):
			yaw = float(track.yaw)
		elif track.has("from_yaw") or track.has("to_yaw"):
			var ya := float(track.get("from_yaw", yaw))
			var yb := float(track.get("to_yaw", ya))
			yaw = lerp_angle(ya, yb, blend)
		if track.has("face"):
			var target := _vec3(track.face, position)
			if _flat_distance(position, target) > 0.0001:
				yaw = lerp_angle(yaw, yaw_to_face(position, target), _face_turn_weight(track, time))
	return {"position": position, "yaw": yaw}

static func _face_turn_weight(track: Dictionary, time: float) -> float:
	var start := float(track.get("start", 0.0))
	var span := maxf(0.0001, float(track.get("end", start)) - start)
	# Long enough to read as a deliberate turn, short enough not to consume a
	# normal dialogue beat. Scale down for very short clips so they still arrive.
	var turn_span := maxf(0.001, minf(0.32, span * 0.35))
	return smoothstep(0.0, 1.0, clampf((time - start) / turn_span, 0.0, 1.0))

static func _camera_frame_for_shot(shot: Dictionary, time: float) -> Dictionary:
	var start := float(shot.get("start", 0.0))
	var end := maxf(start + 0.0001, float(shot.get("end", start + 0.0001)))
	var u := clampf((time - start) / (end - start), 0.0, 1.0)
	var blend := u if str(shot.get("ease", "smooth")) == "linear" else smoothstep(0.0, 1.0, u)
	var camera := Vector3.ZERO
	var focus := Vector3.FORWARD
	var has_camera := false
	if shot.has("camera"):
		camera = _vec3(shot.camera)
		has_camera = true
	elif shot.has("camera_from") or shot.has("camera_to"):
		camera = _vec3(shot.get("camera_from", Vector3.ZERO)).lerp(_vec3(shot.get("camera_to", shot.get("camera_from", Vector3.ZERO))), blend)
		has_camera = true
	if not has_camera: return {}
	if shot.has("focus"):
		focus = _vec3(shot.focus)
	elif shot.has("focus_from") or shot.has("focus_to"):
		focus = _vec3(shot.get("focus_from", camera + Vector3.FORWARD)).lerp(_vec3(shot.get("focus_to", shot.get("focus_from", camera + Vector3.FORWARD))), blend)
	else:
		focus = camera + Vector3.FORWARD
	var fov := float(shot.get("fov", 55.0))
	if shot.has("fov_from") or shot.has("fov_to"):
		fov = lerpf(float(shot.get("fov_from", fov)), float(shot.get("fov_to", fov)), blend)
	return {
		"camera": camera,
		"focus": focus,
		"fov": fov,
		"aspect": maxf(0.1, float(shot.get("aspect", 16.0 / 9.0))),
		"camera_min_distance": maxf(0.05, float(shot.get("camera_min_distance", 0.35))),
		"margin": clampf(float(shot.get("margin", 0.88)), 0.5, 1.0)
	}

static func _point_visible_in_frame(point: Vector3, frame: Dictionary) -> bool:
	var forward: Vector3 = frame.focus - frame.camera
	if forward.length_squared() < 0.000001: return false
	forward = forward.normalized()
	var right := forward.cross(Vector3.UP)
	if right.length_squared() < 0.000001: right = Vector3.RIGHT
	else: right = right.normalized()
	var up := right.cross(forward).normalized()
	var offset: Vector3 = point - frame.camera
	var depth := offset.dot(forward)
	# camera_min_distance is a blocking safety constraint, not the lens near
	# plane. Visibility must still be evaluated so the safety violation can be
	# reported instead of being misclassified as an invisible actor.
	if depth < maxf(0.05, float(frame.get("near", 0.05))) or depth > 220.0: return false
	var half_y := tan(deg_to_rad(float(frame.fov)) * 0.5) * depth * float(frame.margin)
	var half_x := half_y * float(frame.aspect)
	return absf(offset.dot(right)) <= half_x and absf(offset.dot(up)) <= half_y

func _ready() -> void:
	set_process(false)
	set_physics_process(false)
	if OS.has_feature("web"):
		var browser = JavaScriptBridge.get_interface("window")
		if browser != null: reduced_motion = bool(browser.matchMedia("(prefers-reduced-motion: reduce)").matches)

func begin(scene_data: Dictionary, providers: Dictionary = {}) -> bool:
	if running: finish(false)
	_clear_cast()
	validation_errors = validate_scene(scene_data)
	if not validation_errors.is_empty():
		validation_failed.emit(validation_errors.duplicate())
		return false
	_scene = scene_data.duplicate(true)
	active_scene_id = str(_scene.scene_id)
	active_duration = maxf(0.001, float(_scene.get("duration", 1.0)))
	reduced_motion = bool(providers.get("reduced_motion", reduced_motion))
	_prepare_data()
	var needed := {}
	for row: Dictionary in _presence:
		needed[str(row.actor)] = row
	for row: Dictionary in _tracks:
		if not needed.has(str(row.actor)):
			needed[str(row.actor)] = {"actor": str(row.actor)}
	var ids := needed.keys()
	ids.sort()
	for id: String in ids:
		var actor := _prepare_actor(id, needed[id], providers)
		if actor.is_empty():
			validation_errors.append(_last_spawn_error)
	if not validation_errors.is_empty():
		# Provider/spawn failures happen after schema validation, so finish the
		# lifecycle cleanly rather than leaving a half-active scene ID behind.
		var load_errors: Array[String] = validation_errors.duplicate()
		_cleanup_spawned_only()
		_clear_cast()
		validation_errors = load_errors
		validation_failed.emit(validation_errors.duplicate())
		return false
	running = true
	scene_started.emit(active_scene_id)
	evaluate(active_scene_id, 0.0)
	return true

func evaluate(scene_id: String, elapsed_time: float) -> bool:
	if not running or scene_id != active_scene_id: return false
	var t := clampf(elapsed_time, 0.0, active_duration)
	active_shot = shot_at(t)
	active_lines = lines_at(t)
	var ids := _actors.keys()
	ids.sort()
	# Orientation is a group constraint. Sample every root first, then let the
	# speaker and listeners face one another from those same deterministic
	# positions instead of depending on evaluation order.
	var roots := {}
	var positions := {}
	var active_by_actor := {}
	for id: String in ids:
		var actor: Dictionary = _actors[id]
		var active := _active_tracks(id, t)
		var root := _sample_root(actor, active, t)
		active_by_actor[id] = active
		roots[id] = root
		positions[id] = root.origin
	for id: String in ids:
		_evaluate_actor(_actors[id], t, roots[id], positions, active_by_actor[id])
	return true

func finish(skipped: bool = false) -> void:
	if not running and _actors.is_empty(): return
	var done_id := active_scene_id
	var ids := _actors.keys()
	ids.sort()
	for id: String in ids:
		_restore_actor(_actors[id])
	_restore_controlled_nodes()
	for helper: Node in _owned_helpers:
		if is_instance_valid(helper) and not helper.is_queued_for_deletion(): helper.queue_free()
	_clear_cast()
	scene_finished.emit(done_id, skipped)

func skip() -> void:
	finish(true)

func actor_node(id: String) -> Node3D:
	if not _actors.has(id): return null
	return _actors[id].node

func actor_ids() -> Array[String]:
	var out: Array[String] = []
	for id: String in _actors.keys(): out.append(id)
	out.sort()
	return out

func has_required_party() -> bool:
	for row: Dictionary in _presence:
		if bool(row.get("required", false)) and not _actors.has(str(row.actor)): return false
	return true

func shot_at(elapsed_time: float) -> Dictionary:
	var t := clampf(elapsed_time, 0.0, active_duration)
	for row: Dictionary in _shots:
		if t >= float(row.start) and t <= float(row.end): return row.duplicate(true)
	return {}

func lines_at(elapsed_time: float) -> Array:
	var t := clampf(elapsed_time, 0.0, active_duration)
	var out: Array = []
	for row: Dictionary in _lines:
		if t >= float(row.start) and t <= float(row.end): out.append(row.duplicate(true))
	return out

func _clear_cast() -> void:
	_scene = {}
	_presence = []
	_tracks = []
	_tracks_by_actor = {}
	_shots = []
	_lines = []
	_actors = {}
	_controlled_nodes = {}
	_owned_helpers = []
	active_scene_id = ""
	active_duration = 0.0
	active_shot = {}
	active_lines = []
	running = false

func _prepare_data() -> void:
	_presence = []
	for row: Dictionary in _scene.get("actor_presence", []):
		var copy := row.duplicate(true)
		copy["actor"] = str(copy.actor)
		copy["kind"] = kind_for_actor(copy.actor)
		if copy.has("at"): copy["at"] = _vec3(copy.at)
		if copy.has("rotation"): copy["rotation"] = _vec3(copy.rotation)
		if copy.has("scale"): copy["scale"] = _scale_vec(copy.scale)
		_presence.append(copy)
	# Presence-level face targets are authoring conveniences. Resolve them once
	# here so spawned and borrowed performers begin with the same orientation
	# that validate_scene() checks.
	var presence_by_id := {}
	for row: Dictionary in _presence: presence_by_id[str(row.actor)] = row
	for row: Dictionary in _presence:
		if row.has("yaw") or row.has("rotation") or not row.has("at"): continue
		if row.has("face"):
			row["yaw"] = yaw_to_face(row.at, _vec3(row.face))
		elif row.has("face_actor") and presence_by_id.has(str(row.face_actor)):
			row["yaw"] = yaw_to_face(row.at, _vec3(presence_by_id[str(row.face_actor)].get("at", row.at)))
	_tracks = []
	var raw_tracks: Array = _scene.get("tracks", [])
	for i in range(raw_tracks.size()):
		var copy: Dictionary = raw_tracks[i].duplicate(true)
		copy["actor"] = str(copy.actor)
		copy["animation"] = str(copy.get("animation", copy.get("clip", "")))
		copy["start"] = float(copy.start)
		copy["end"] = float(copy.end)
		copy["index"] = i
		copy["layer"] = int(copy.get("layer", 0))
		copy["phase"] = float(copy.get("phase", 0.0))
		copy["amount"] = float(copy.get("amount", 1.0))
		copy["speed"] = float(copy.get("speed", 0.0))
		for key in ["from", "to", "at", "face"]:
			if copy.has(key):
				copy[key] = _vec3(copy[key])
				copy["has_" + key] = true
			else:
				copy["has_" + key] = false
		_tracks.append(copy)
	_tracks.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if a.layer != b.layer: return int(a.layer) < int(b.layer)
		if not is_equal_approx(float(a.start), float(b.start)): return float(a.start) < float(b.start)
		return int(a.index) < int(b.index)
	)
	_tracks_by_actor = {}
	for row: Dictionary in _tracks:
		var id := str(row.actor)
		if not _tracks_by_actor.has(id): _tracks_by_actor[id] = []
		_tracks_by_actor[id].append(row)
	_shots = []
	for row: Dictionary in _scene.get("shots", []):
		var copy := row.duplicate(true)
		copy["start"] = float(copy.start)
		copy["end"] = float(copy.end)
		_shots.append(copy)
	_lines = []
	for row: Dictionary in _scene.get("lines", []):
		var copy := row.duplicate(true)
		copy["start"] = float(copy.start)
		copy["end"] = float(copy.end)
		_lines.append(copy)

static func _vec3(v: Variant, fallback: Vector3 = Vector3.ZERO) -> Vector3:
	if v is Vector3: return v
	if v is Array and v.size() == 3: return Vector3(float(v[0]), float(v[1]), float(v[2]))
	if v is Dictionary and v.has("x") and v.has("y") and v.has("z"): return Vector3(float(v.x), float(v.y), float(v.z))
	return fallback

static func _scale_vec(v: Variant) -> Vector3:
	if _is_num(v):
		var s := float(v)
		return Vector3(s, s, s)
	return _vec3(v, Vector3.ONE)

func _prepare_actor(id: String, spec: Dictionary, providers: Dictionary) -> Dictionary:
	_last_spawn_error = ""
	var kind := kind_for_actor(id)
	var source := str(spec.get("source", "auto")).to_lower()
	var node: Node3D = null
	if source in ["auto", "borrow", "existing"]:
		node = _provider_node(id, kind, providers)
	var borrowed := is_instance_valid(node)
	if not borrowed and source in ["borrow", "existing"]:
		_last_spawn_error = "required existing actor '%s' was not supplied" % id
		return {}
	if not borrowed:
		node = _spawn_actor(id, kind, spec)
		if not is_instance_valid(node):
			if _last_spawn_error.is_empty(): _last_spawn_error = "could not spawn actor '%s'" % id
			return {}
	var actor := {
		"id": id,
		"kind": kind,
		"node": node,
		"spec": spec.duplicate(true),
		"borrowed": borrowed,
		"owned": not borrowed,
		"skeleton": null,
		"bone_map": {},
		"neutral_bones": [],
		"original_bones": [],
		"seed": _stable_seed(active_scene_id + "/" + id)
	}
	if borrowed:
		actor["original"] = {
			"parent": weakref(node.get_parent()) if node.get_parent() != null else null,
			"index": node.get_index() if node.get_parent() != null else -1,
			"transform": node.transform,
			"visible": node.visible,
			"global_transform": node.global_transform if node.is_inside_tree() else node.transform
		}
		_control_node(node)
		if is_instance_valid(node.get_parent()) and _looks_like_village_manager(node.get_parent()): _control_node(node.get_parent())
		if providers.has("npc_manager") and providers.npc_manager is Node: _control_node(providers.npc_manager)
		if node.get_parent() != null: node.get_parent().remove_child(node)
		add_child(node)
		if node.is_inside_tree() and is_inside_tree(): node.global_transform = actor.original.global_transform
	else:
		if node.get_parent() != self:
			if node.get_parent() != null: node.get_parent().remove_child(node)
			add_child(node)
		# Owned prefabs can still carry gameplay collision (notably Mali's shop
		# counter). Treat them as visual-only performers while they are in the cast.
		_control_node(node)
	_apply_initial_placement(node, spec)
	var skeleton := _find_skeleton(node)
	actor.skeleton = skeleton
	if is_instance_valid(skeleton):
		actor.bone_map = _map_bones(skeleton)
		var snapshot := _snapshot_skeleton(skeleton)
		actor.neutral_bones = snapshot.duplicate(true)
		actor.original_bones = snapshot.duplicate(true)
	var euler := node.rotation
	actor["base_transform"] = node.transform
	actor["base_position"] = node.position
	actor["base_rotation"] = euler
	actor["base_scale"] = node.scale
	actor["base_yaw"] = euler.y
	actor["base_visible"] = node.visible
	_actors[id] = actor
	return actor

func _looks_like_village_manager(node: Node) -> bool:
	return node != null and node.has_method("actor") and node.has_method("greet") and node.has_method("build")

func _provider_node(id: String, kind: String, providers: Dictionary) -> Node3D:
	var candidates: Array = []
	if providers.has("actors") and providers.actors is Dictionary and providers.actors.has(id): candidates.append(providers.actors[id])
	match kind:
		"party":
			if providers.has("party") and providers.party is Dictionary and providers.party.has(id): candidates.append(providers.party[id])
			if id == "khim" and providers.has("player"): candidates.append(providers.player)
		"npc":
			if providers.has("npc") and providers.npc is Dictionary and providers.npc.has(id): candidates.append(providers.npc[id])
			if providers.has("npcs") and providers.npcs is Dictionary and providers.npcs.has(id): candidates.append(providers.npcs[id])
			var manager: Variant = providers.get("npc_manager", providers.get("village_people", null))
			if manager != null and manager is Node and manager.has_method("actor"):
				if manager.has_method("build"): manager.build()
				candidates.append(manager.actor(id))
		"merchant":
			if providers.has("merchant"): candidates.append(providers.merchant)
		"echo":
			for key in ["echo", "mob", "mobs", "ghosts"]:
				if providers.has(key):
					var supply: Variant = providers[key]
					if supply is Dictionary and supply.has(id): candidates.append(supply[id])
					elif supply is Node3D and key in ["echo", "mob"]: candidates.append(supply)
	for candidate: Variant in candidates:
		if candidate is Node3D and is_instance_valid(candidate) and not candidate.is_queued_for_deletion(): return candidate
	return null

func _spawn_actor(id: String, kind: String, spec: Dictionary) -> Node3D:
	match kind:
		"party": return _spawn_party_actor(id, spec)
		"npc": return _spawn_npc_placeholder(id)
		"merchant": return _spawn_merchant(id)
		"echo": return _spawn_echo(id, spec)
	return null

func _spawn_party_actor(id: String, spec: Dictionary) -> Node3D:
	var visual := str(spec.get("visual", visual_role_for_character(id)))
	if visual not in VALID_VISUAL_ROLES:
		_last_spawn_error = "unknown party visual '%s' for actor '%s'" % [visual, id]
		return null
	var role: Dictionary = ROLE_DATA.get_role(visual)
	var avatar: Node3D = COOP_AVATAR.new()
	avatar.name = "Cast_" + id.capitalize()
	add_child(avatar)
	# "cast" is deliberate: the existing avatar header never labels this as a
	# playable class/loadout. The visual role chooses silhouette and handheld only.
	avatar.build("cast_" + id, Color(str(role.get("color", "#ffffff"))), "cast", visual)
	if is_instance_valid(avatar.get("title")): avatar.title.visible = false
	avatar.set_process(false)
	avatar.set_meta("cinematic_visual_only", true)
	avatar.set_meta("canonical_character", id)
	avatar.set_meta("visual_role_not_loadout", visual)
	return avatar

func _spawn_npc_placeholder(id: String) -> Node3D:
	var factory: Node3D = VILLAGE_NPCS.new()
	factory.name = "NpcPlaceholderFactory"
	add_child(factory)
	factory.build()
	var person: Node3D = factory.actor(id)
	if not is_instance_valid(person) and factory.has_method("ensure_actor"):
		person = factory.ensure_actor(id)
	if not is_instance_valid(person):
		_last_spawn_error = "village NPC placeholder '%s' is unavailable" % id
		factory.queue_free()
		return null
	factory.remove_child(person)
	add_child(person)
	person.name = "Cast_" + id.capitalize()
	person.visible = true
	person.set_meta("cinematic_npc_placeholder", true)
	factory.visible = false
	factory.queue_free()
	return person

func _spawn_merchant(id: String) -> Node3D:
	var mali: Node3D = MERCHANT.new()
	mali.name = "Cast_" + id.capitalize()
	add_child(mali)
	mali.set_process(false)
	mali.set_meta("cinematic_merchant_instance", true)
	return mali

func _spawn_echo(id: String, spec: Dictionary) -> Node3D:
	var form := int(spec.get("form", ECHO_FORMS.get(id, 0)))
	form = clampi(form, 0, 5)
	var target := Node3D.new()
	target.name = "CastEchoTarget_" + id
	add_child(target)
	_owned_helpers.append(target)
	var echo: Node3D = ECHO.new()
	echo.name = "Cast_" + id.capitalize()
	add_child(echo)
	echo.setup(target, 1, form, 1)
	echo.set_process(false)
	echo.set_physics_process(false)
	if echo is CollisionObject3D:
		echo.collision_layer = 0
		echo.collision_mask = 0
	echo.set_meta("cinematic_echo_form", form)
	return echo

func _apply_initial_placement(node: Node3D, spec: Dictionary) -> void:
	var euler := node.rotation
	if spec.has("rotation"):
		euler = _vec3(spec.rotation)
	elif spec.has("yaw"):
		euler.y = float(spec.yaw)
	var at := node.position
	if spec.has("at"): at = _vec3(spec.at)
	var scale := node.scale
	if spec.has("scale"): scale = _scale_vec(spec.scale)
	node.transform = Transform3D(Basis.from_euler(euler).scaled(scale), at)
	if spec.has("visible"): node.visible = bool(spec.visible)

func _control_node(node: Node) -> void:
	if not is_instance_valid(node): return
	_control_single_node(node)
	# Merchant's counter and some borrowed mob prefabs keep collision below the
	# visual root. Disable those shapes while cast ownership is active, then put
	# every layer/mask back during the same handback as the transform restore.
	var queue: Array = [node]
	while not queue.is_empty():
		var current: Node = queue.pop_front()
		for child: Node in current.get_children():
			if child is CollisionObject3D: _control_single_node(child)
			if child is Node3D: queue.append(child)

func _control_single_node(node: Node) -> void:
	var key := node.get_instance_id()
	if _controlled_nodes.has(key): return
	var state := {
		"node": weakref(node),
		"process": node.is_processing(),
		"physics": node.is_physics_processing()
	}
	if node is CollisionObject3D:
		state["collision_layer"] = node.collision_layer
		state["collision_mask"] = node.collision_mask
		node.collision_layer = 0
		node.collision_mask = 0
	_controlled_nodes[key] = state
	node.set_process(false)
	node.set_physics_process(false)

func _restore_controlled_nodes() -> void:
	var keys := _controlled_nodes.keys()
	keys.sort()
	for key: int in keys:
		var state: Dictionary = _controlled_nodes[key]
		var node: Node = state.node.get_ref()
		if not is_instance_valid(node): continue
		node.set_process(bool(state.process))
		node.set_physics_process(bool(state.physics))
		if node is CollisionObject3D and state.has("collision_layer"):
			node.collision_layer = int(state.collision_layer)
			node.collision_mask = int(state.collision_mask)

func _restore_actor(actor: Dictionary) -> void:
	var node: Node3D = actor.node
	if not is_instance_valid(node): return
	if bool(actor.borrowed):
		var skeleton: Skeleton3D = actor.skeleton
		if is_instance_valid(skeleton): _restore_skeleton_rows(skeleton, actor.original_bones)
		var original: Dictionary = actor.original
		var parent: Node = null
		if original.parent != null: parent = original.parent.get_ref()
		if is_instance_valid(parent):
			if node.get_parent() != null: node.get_parent().remove_child(node)
			parent.add_child(node)
			var index := clampi(int(original.index), 0, maxi(0, parent.get_child_count() - 1))
			parent.move_child(node, index)
		elif node.get_parent() != null:
			node.get_parent().remove_child(node)
		node.transform = original.transform
		node.visible = bool(original.visible)
	else:
		if node.get_parent() != null: node.get_parent().remove_child(node)
		node.queue_free()

func _cleanup_spawned_only() -> void:
	# A late missing-provider error can happen after earlier rows were already
	# prepared. Borrowed rows therefore go through the same exact restore path
	# as a normal skip, while owned rows are removed before they become visible.
	var ids := _actors.keys()
	ids.sort()
	for id: String in ids:
		_restore_actor(_actors[id])
	_restore_controlled_nodes()
	for helper: Node in _owned_helpers:
		if is_instance_valid(helper) and not helper.is_queued_for_deletion(): helper.queue_free()
	_actors = {}
	_owned_helpers = []

func _find_skeleton(node: Node) -> Skeleton3D:
	if node is Skeleton3D: return node
	var direct: Variant = node.get("body")
	if direct is Skeleton3D: return direct
	var queue: Array = [node]
	while not queue.is_empty():
		var current: Node = queue.pop_front()
		for child: Node in current.get_children():
			if child is Skeleton3D: return child
			if child is Node3D: queue.append(child)
	return null

func _snapshot_skeleton(skeleton: Skeleton3D) -> Array:
	var rows: Array = []
	for i in range(skeleton.get_bone_count()):
		rows.append([
			skeleton.get_bone_pose_position(i),
			skeleton.get_bone_pose_rotation(i),
			skeleton.get_bone_pose_scale(i)
		])
	return rows

func _restore_skeleton_rows(skeleton: Skeleton3D, rows: Array) -> void:
	for i in range(mini(rows.size(), skeleton.get_bone_count())):
		var row: Array = rows[i]
		skeleton.set_bone_pose_position(i, row[0])
		skeleton.set_bone_pose_rotation(i, row[1])
		skeleton.set_bone_pose_scale(i, row[2])
	skeleton.force_update_all_bone_transforms()

func _map_bones(skeleton: Skeleton3D) -> Dictionary:
	var out := {}
	for key: String in BONE_CANDIDATES.keys():
		for bone_name: String in BONE_CANDIDATES[key]:
			var index := skeleton.find_bone(bone_name)
			if index >= 0:
				out[key] = index
				break
	return out

func _evaluate_actor(actor: Dictionary, elapsed: float, root: Transform3D, positions: Dictionary, active: Array) -> void:
	var node: Node3D = actor.node
	if not is_instance_valid(node): return
	var skeleton: Skeleton3D = actor.skeleton
	if not is_instance_valid(skeleton):
		skeleton = _find_skeleton(node)
		actor.skeleton = skeleton
		if is_instance_valid(skeleton):
			actor.bone_map = _map_bones(skeleton)
			var snapshot := _snapshot_skeleton(skeleton)
			actor.neutral_bones = snapshot.duplicate(true)
			actor.original_bones = snapshot.duplicate(true)
	if is_instance_valid(skeleton): _restore_skeleton_rows(skeleton, actor.neutral_bones)
	node.visible = bool(actor.base_visible)
	node.transform = _apply_line_orientation(actor, root, positions, elapsed, active)
	if bool(actor.spec.get("idle", true)):
		if str(actor.kind) == "echo": _pose_echo_idle(actor, elapsed, 0.32)
		else: _pose_idle_breathe(actor, elapsed, 0.0, 0.32, float(actor.seed))
	for track: Dictionary in active:
		_apply_animation(actor, track, elapsed)
	if is_instance_valid(skeleton): skeleton.force_update_all_bone_transforms()

func _apply_line_orientation(actor: Dictionary, root: Transform3D, positions: Dictionary, elapsed: float, active: Array) -> Transform3D:
	if active_lines.is_empty(): return root
	for track: Dictionary in active:
		# Explicit movement/face choreography owns the body direction while it is
		# active. Dialogue auto-facing is the fallback for simpler authored scenes.
		if bool(track.get("orient_to_motion", false)) or bool(track.get("has_face", track.has("face"))): return root
	var line: Dictionary = active_lines[active_lines.size() - 1]
	if not bool(line.get("auto_face", true)): return root
	var speaker := str(line.get("actor", ""))
	if speaker.is_empty() or not positions.has(speaker): return root
	var id := str(actor.id)
	var target_id := ""
	if id == speaker:
		target_id = str(line.get("listener", ""))
		if target_id.is_empty(): target_id = _inferred_listener_for_line(line)
		if target_id.is_empty(): target_id = _nearest_actor_id(id, positions)
	else:
		target_id = speaker
	if target_id.is_empty() or target_id == id or not positions.has(target_id): return root
	var target: Vector3 = positions[target_id]
	var flat := target - root.origin
	flat.y = 0.0
	if flat.length_squared() < 0.0064: return root
	var forward := -root.basis.z.normalized()
	var current_yaw := atan2(-forward.x, -forward.z)
	var target_yaw := yaw_to_face(root.origin, target)
	var turn := clampf((elapsed - float(line.get("start", 0.0))) / 0.32, 0.0, 1.0)
	var weight := smoothstep(0.0, 1.0, turn)
	var euler: Vector3 = actor.base_rotation
	euler.y = lerp_angle(current_yaw, target_yaw, weight)
	return Transform3D(Basis.from_euler(euler).scaled(actor.base_scale), root.origin)

func _inferred_listener_for_line(line: Dictionary) -> String:
	var speaker := str(line.get("actor", ""))
	var index := -1
	for i in range(_lines.size()):
		var candidate: Dictionary = _lines[i]
		if str(candidate.get("actor", "")) == speaker and is_equal_approx(float(candidate.get("start", -1.0)), float(line.get("start", -2.0))) and is_equal_approx(float(candidate.get("end", -1.0)), float(line.get("end", -2.0))):
			index = i
			break
	if index < 0: return ""
	for i in range(index + 1, _lines.size()):
		var next_speaker := str(_lines[i].get("actor", ""))
		if not next_speaker.is_empty() and next_speaker != speaker: return next_speaker
	for i in range(index - 1, -1, -1):
		var previous_speaker := str(_lines[i].get("actor", ""))
		if not previous_speaker.is_empty() and previous_speaker != speaker: return previous_speaker
	return ""

func _nearest_actor_id(id: String, positions: Dictionary) -> String:
	if not positions.has(id): return ""
	var best := ""
	var best_distance := INF
	var origin: Vector3 = positions[id]
	for candidate: String in positions.keys():
		if candidate == id: continue
		var distance := origin.distance_squared_to(positions[candidate])
		if distance < best_distance:
			best_distance = distance
			best = candidate
	return best

func _active_tracks(id: String, elapsed: float) -> Array:
	var out: Array = []
	for track: Dictionary in _tracks_by_actor.get(id, []):
		if elapsed >= float(track.start) and elapsed <= float(track.end): out.append(track)
	return out

func _sample_root(actor: Dictionary, active: Array, elapsed: float) -> Transform3D:
	var pos: Vector3 = actor.base_position
	var yaw := float(actor.base_yaw)
	for track: Dictionary in active:
		var has_motion := bool(track.has_from) or bool(track.has_to) or bool(track.has_at) or track.has("yaw") or track.has("from_yaw") or track.has("to_yaw") or bool(track.has_face)
		if not has_motion: continue
		var u := _progress(track, elapsed)
		var blend := u if str(track.get("ease", "smooth")) == "linear" else smoothstep(0.0, 1.0, u)
		if bool(track.has_at):
			pos = track.at
		elif bool(track.has_from) or bool(track.has_to):
			var a: Vector3 = track["from"] if bool(track.has_from) else pos
			var b: Vector3 = track["to"] if bool(track.has_to) else a
			pos = a.lerp(b, blend)
			if bool(track.get("orient_to_motion", false)) and a.distance_squared_to(b) > 0.0001:
				var d := b - a
				yaw = atan2(-d.x, -d.z)
		if track.has("yaw"):
			yaw = float(track.yaw)
		elif track.has("from_yaw") or track.has("to_yaw"):
			var ya := float(track.get("from_yaw", yaw))
			var yb := float(track.get("to_yaw", ya))
			yaw = lerp_angle(ya, yb, blend)
		if bool(track.has_face):
			var toward: Vector3 = track.face - pos
			toward.y = 0.0
			if toward.length_squared() > 0.0001:
				yaw = lerp_angle(yaw, atan2(-toward.x, -toward.z), _face_turn_weight(track, elapsed))
	var euler: Vector3 = actor.base_rotation
	euler.y = yaw
	var scale: Vector3 = actor.base_scale
	return Transform3D(Basis.from_euler(euler).scaled(scale), pos)

func _progress(track: Dictionary, elapsed: float) -> float:
	var span := maxf(0.0001, float(track.end) - float(track.start))
	return clampf((elapsed - float(track.start)) / span, 0.0, 1.0)

func _apply_animation(actor: Dictionary, track: Dictionary, elapsed: float) -> void:
	var clip := str(track.animation)
	var u := _progress(track, elapsed)
	var amount := clampf(float(track.get("amount", 1.0)), 0.0, 2.0)
	var phase := float(actor.seed) + float(track.get("phase", 0.0))
	match clip:
		"idle_breathe": _pose_idle_breathe(actor, elapsed, u, amount, phase)
		"locomote": _pose_locomote(actor, track, elapsed, u, amount, phase)
		"turn_step": _pose_turn_step(actor, elapsed, u, amount, phase)
		"talk": _pose_talk(actor, elapsed, u, amount, phase)
		"listen": _pose_listen(actor, elapsed, u, amount, phase)
		"gesture": _pose_gesture(actor, elapsed, u, amount, phase)
		"use_handheld": _pose_use_handheld(actor, elapsed, u, amount, phase)
		"inspect_carry": _pose_inspect_carry(actor, elapsed, u, amount, phase)
		"repair_tie": _pose_repair_tie(actor, elapsed, u, amount, phase)
		"heal_revive": _pose_heal_revive(actor, elapsed, u, amount, phase)
		"recoil_down_getup": _pose_recoil_down_getup(actor, elapsed, u, amount, phase)
		"ghost_emerge_submerge": _pose_ghost_emerge_submerge(actor, elapsed, u, amount, phase)
		"ghost_stalk_attack": _pose_ghost_stalk_attack(actor, elapsed, u, amount, phase)
		"ghost_release_dissolve": _pose_ghost_release_dissolve(actor, elapsed, u, amount, phase)
		"scare_burst": _pose_scare_burst(actor, elapsed, u, amount, phase)

func _bone_index(actor: Dictionary, key: String) -> int:
	if actor.bone_map.has(key): return int(actor.bone_map[key])
	var skeleton: Skeleton3D = actor.skeleton
	if is_instance_valid(skeleton): return skeleton.find_bone(key)
	return -1

func _rot(actor: Dictionary, key: String, angles: Vector3, weight: float = 1.0) -> void:
	var skeleton: Skeleton3D = actor.skeleton
	var index := _bone_index(actor, key)
	if not is_instance_valid(skeleton) or index < 0 or weight <= 0.0: return
	var delta := Quaternion.from_euler(angles)
	if weight < 0.999: delta = Quaternion.IDENTITY.slerp(delta, clampf(weight, 0.0, 1.0))
	var current := skeleton.get_bone_pose_rotation(index)
	skeleton.set_bone_pose_rotation(index, (current * delta).normalized())

func _shift_bone(actor: Dictionary, key: String, offset: Vector3, weight: float = 1.0) -> void:
	var skeleton: Skeleton3D = actor.skeleton
	var index := _bone_index(actor, key)
	if not is_instance_valid(skeleton) or index < 0 or weight <= 0.0: return
	skeleton.set_bone_pose_position(index, skeleton.get_bone_pose_position(index) + offset * weight)

func _scale_bone(actor: Dictionary, key: String, scale: Vector3, weight: float = 1.0) -> void:
	var skeleton: Skeleton3D = actor.skeleton
	var index := _bone_index(actor, key)
	if not is_instance_valid(skeleton) or index < 0 or weight <= 0.0: return
	var current := skeleton.get_bone_pose_scale(index)
	skeleton.set_bone_pose_scale(index, current.lerp(current * scale, clampf(weight, 0.0, 1.0)))

func _root_local_offset(actor: Dictionary, local: Vector3) -> void:
	var node: Node3D = actor.node
	node.position += node.transform.basis * local

func _root_yaw(actor: Dictionary, radians: float) -> void:
	var node: Node3D = actor.node
	node.rotation.y += radians

func _root_scale(actor: Dictionary, scale: Vector3) -> void:
	var node: Node3D = actor.node
	node.scale *= scale

func _pose_idle_breathe(actor: Dictionary, elapsed: float, _u: float, amount: float, phase: float) -> void:
	var clock := elapsed + phase
	var breath := sin(clock * 1.55)
	var slow := sin(clock * 0.63)
	_shift_bone(actor, "hips", Vector3(0.0, 0.006 * breath * amount, 0.0))
	_rot(actor, "chest", Vector3(0.018 * breath, 0.010 * slow, 0.008 * sin(clock * 0.91)), amount)
	_rot(actor, "neck", Vector3(-0.008 * breath, 0.010 * slow, 0.0), amount)
	_rot(actor, "head", Vector3(0.012 * sin(clock * 1.12), 0.030 * slow, 0.009 * breath), amount)
	_rot(actor, "arm_l", Vector3(0.012 * breath, 0.0, -0.008 * slow), amount)
	_rot(actor, "arm_r", Vector3(-0.012 * breath, 0.0, 0.008 * slow), amount)

func _pose_locomote(actor: Dictionary, track: Dictionary, elapsed: float, u: float, amount: float, phase: float) -> void:
	var speed := float(track.get("speed", 0.0))
	if speed <= 0.0 and bool(track.has_from) and bool(track.has_to):
		speed = _vec3(track["to"]).distance_to(_vec3(track["from"])) / maxf(0.001, float(track.end) - float(track.start))
	if speed <= 0.0: speed = 2.0
	var pace := elapsed * clampf(speed * 2.25, 2.2, 8.0) + phase
	var a := sin(pace)
	var b := cos(pace)
	var vigor := amount * clampf(speed / 3.0, 0.45, 1.0)
	_shift_bone(actor, "hips", Vector3(0.020 * a * vigor, 0.018 * absf(b) * vigor, 0.0))
	_rot(actor, "hips", Vector3(0.025 * vigor, 0.070 * a * vigor, 0.035 * a * vigor), amount)
	_rot(actor, "spine", Vector3(0.036 * vigor, -0.095 * a * vigor, -0.020 * a * vigor), amount)
	_rot(actor, "chest", Vector3(0.030 * vigor, -0.060 * a * vigor, 0.0), amount)
	_rot(actor, "head", Vector3(-0.028 * vigor, 0.035 * a * vigor, 0.0), amount)
	_rot(actor, "arm_l", Vector3(-0.34 * a * vigor, -0.025, -0.020), amount)
	_rot(actor, "arm_r", Vector3(0.34 * a * vigor, 0.025, 0.020), amount)
	_rot(actor, "elbow_l", Vector3(-0.16 - 0.17 * maxf(0.0, a) * vigor, 0.0, -0.025), amount)
	_rot(actor, "elbow_r", Vector3(-0.16 - 0.17 * maxf(0.0, -a) * vigor, 0.0, 0.025), amount)
	_rot(actor, "thigh_l", Vector3(-0.55 * a * vigor, -0.008, -0.030), amount)
	_rot(actor, "thigh_r", Vector3(0.55 * a * vigor, 0.008, 0.030), amount)
	_rot(actor, "knee_l", Vector3(-(0.08 + 0.55 * maxf(0.0, a)) * vigor, 0.0, 0.0), amount)
	_rot(actor, "knee_r", Vector3(-(0.08 + 0.55 * maxf(0.0, -a)) * vigor, 0.0, 0.0), amount)
	_rot(actor, "ankle_l", Vector3((0.18 * a + 0.16 * maxf(0.0, a)) * vigor, 0.0, -0.015), amount)
	_rot(actor, "ankle_r", Vector3((-0.18 * a + 0.16 * maxf(0.0, -a)) * vigor, 0.0, 0.015), amount)
	var node: Node3D = actor.node
	node.position.y += 0.018 * absf(b) * vigor * sin(PI * u)

func _pose_turn_step(actor: Dictionary, elapsed: float, u: float, amount: float, phase: float) -> void:
	var step := sin((elapsed + phase) * 7.2)
	var lift := sin(PI * u)
	_rot(actor, "hips", Vector3(0.0, 0.10 * lift * amount, 0.025 * step * amount), amount)
	_rot(actor, "chest", Vector3(0.025 * lift, -0.12 * lift * amount, 0.0), amount)
	_rot(actor, "head", Vector3(0.0, 0.16 * lift * amount, 0.0), amount)
	_rot(actor, "thigh_l", Vector3(-0.22 * maxf(0.0, step) * lift, 0.0, 0.0), amount)
	_rot(actor, "knee_l", Vector3(-0.30 * maxf(0.0, step) * lift, 0.0, 0.0), amount)
	_rot(actor, "thigh_r", Vector3(-0.22 * maxf(0.0, -step) * lift, 0.0, 0.0), amount)
	_rot(actor, "knee_r", Vector3(-0.30 * maxf(0.0, -step) * lift, 0.0, 0.0), amount)
	_root_yaw(actor, 0.10 * sin(PI * u) * amount)

func _pose_talk(actor: Dictionary, elapsed: float, u: float, amount: float, phase: float) -> void:
	var clock := elapsed + phase
	var syllable := 0.55 + 0.45 * sin(clock * 8.7) * sin(clock * 2.1 + 0.4)
	var emphasis := sin(PI * u)
	_rot(actor, "head", Vector3(0.030 * sin(clock * 2.3) - 0.018 * syllable, 0.045 * sin(clock * 1.1), 0.015 * sin(clock * 1.7)), amount)
	_rot(actor, "jaw", Vector3(0.16 * syllable, 0.0, 0.0), amount)
	_rot(actor, "chest", Vector3(0.018 * emphasis, 0.020 * sin(clock * 0.9), 0.0), amount)
	_rot(actor, "arm_r", Vector3(-0.22 * emphasis - 0.07 * sin(clock * 3.4), 0.08 * emphasis, 0.13 * emphasis), amount)
	_rot(actor, "elbow_r", Vector3(-0.28 * emphasis - 0.08 * sin(clock * 4.1), 0.0, 0.05), amount)
	_rot(actor, "wrist_r", Vector3(0.12 * sin(clock * 5.1) * emphasis, 0.0, 0.05), amount)

func _pose_listen(actor: Dictionary, elapsed: float, u: float, amount: float, phase: float) -> void:
	var clock := elapsed + phase
	var attentive := smoothstep(0.0, 0.25, u) * (1.0 - smoothstep(0.88, 1.0, u))
	var nod := maxf(0.0, sin(clock * 1.45)) * 0.045
	_rot(actor, "chest", Vector3(0.045 * attentive, 0.018 * sin(clock * 0.7), 0.025 * attentive), amount)
	_rot(actor, "neck", Vector3(0.030 * attentive, -0.035 * attentive, 0.0), amount)
	_rot(actor, "head", Vector3(0.055 * attentive + nod, -0.06 * attentive, 0.10 * attentive), amount)
	_rot(actor, "arm_l", Vector3(-0.05 * attentive, 0.0, -0.04 * attentive), amount)
	_rot(actor, "arm_r", Vector3(-0.03 * attentive, 0.0, 0.03 * attentive), amount)

func _pose_gesture(actor: Dictionary, elapsed: float, u: float, amount: float, phase: float) -> void:
	var clock := elapsed + phase
	var lift := sin(PI * u)
	var wave := sin(clock * 7.0) * lift
	_rot(actor, "clavicle_r", Vector3(0.12 * lift, -0.10 * lift, -0.06 * lift), amount)
	_rot(actor, "arm_r", Vector3(-0.72 * lift - 0.08 * wave, -0.08 * lift, 0.24 * lift), amount)
	_rot(actor, "elbow_r", Vector3(-0.54 * lift + 0.15 * wave, 0.0, 0.12 * lift), amount)
	_rot(actor, "wrist_r", Vector3(-0.16 * wave, 0.10 * lift, 0.08 * wave), amount)
	_rot(actor, "chest", Vector3(0.02 * lift, -0.08 * lift, -0.025 * lift), amount)
	_rot(actor, "head", Vector3(0.0, -0.08 * lift, -0.03 * lift), amount)

func _pose_use_handheld(actor: Dictionary, elapsed: float, u: float, amount: float, phase: float) -> void:
	var clock := elapsed + phase
	var raise := smoothstep(0.0, 0.18, u) * (1.0 - smoothstep(0.86, 1.0, u))
	var adjust := sin(clock * 2.7) * 0.035
	_rot(actor, "arm_r", Vector3(-0.66 * raise + adjust, -0.10 * raise, 0.18 * raise), amount)
	_rot(actor, "elbow_r", Vector3(-0.58 * raise - adjust, 0.02, 0.05 * raise), amount)
	_rot(actor, "wrist_r", Vector3(-0.18 * raise, 0.10 * raise, 0.08 * sin(clock * 3.5)), amount)
	_rot(actor, "arm_l", Vector3(-0.14 * raise, 0.03, -0.06 * raise), amount)
	_rot(actor, "elbow_l", Vector3(-0.20 * raise, 0.0, -0.03), amount)
	_rot(actor, "head", Vector3(-0.025 * raise + 0.015 * sin(clock * 1.6), -0.04 * raise, 0.0), amount)

func _pose_inspect_carry(actor: Dictionary, elapsed: float, u: float, amount: float, phase: float) -> void:
	var clock := elapsed + phase
	var hold := smoothstep(0.0, 0.16, u) * (1.0 - smoothstep(0.90, 1.0, u))
	var scan := sin(clock * 1.35)
	_rot(actor, "chest", Vector3(0.12 * hold, 0.025 * scan, 0.0), amount)
	_rot(actor, "neck", Vector3(0.08 * hold, 0.0, 0.0), amount)
	_rot(actor, "head", Vector3(0.18 * hold, 0.09 * scan * hold, 0.0), amount)
	_rot(actor, "arm_l", Vector3(-0.44 * hold, 0.09 * hold, -0.11 * hold), amount)
	_rot(actor, "arm_r", Vector3(-0.47 * hold, -0.08 * hold, 0.11 * hold), amount)
	_rot(actor, "elbow_l", Vector3(-0.54 * hold, 0.0, -0.04), amount)
	_rot(actor, "elbow_r", Vector3(-0.56 * hold, 0.0, 0.04), amount)
	_rot(actor, "wrist_l", Vector3(0.12 * scan * hold, 0.0, -0.06), amount)
	_rot(actor, "wrist_r", Vector3(-0.10 * scan * hold, 0.0, 0.06), amount)

func _pose_repair_tie(actor: Dictionary, elapsed: float, u: float, amount: float, phase: float) -> void:
	var clock := elapsed + phase
	var kneel := smoothstep(0.0, 0.20, u) * (1.0 - smoothstep(0.86, 1.0, u))
	var work := sin(clock * 5.6)
	var pull := cos(clock * 5.6)
	_root_local_offset(actor, Vector3(0.0, -0.11 * kneel * amount, 0.03 * kneel))
	_rot(actor, "hips", Vector3(0.12 * kneel, 0.0, 0.02 * work * kneel), amount)
	_rot(actor, "spine", Vector3(0.18 * kneel, 0.025 * pull * kneel, 0.0), amount)
	_rot(actor, "chest", Vector3(0.20 * kneel, 0.03 * work * kneel, 0.0), amount)
	_rot(actor, "head", Vector3(0.14 * kneel, 0.05 * pull * kneel, 0.0), amount)
	_rot(actor, "arm_l", Vector3((-0.52 - 0.08 * work) * kneel, 0.10 * kneel, -0.11 * kneel), amount)
	_rot(actor, "arm_r", Vector3((-0.52 + 0.08 * work) * kneel, -0.10 * kneel, 0.11 * kneel), amount)
	_rot(actor, "elbow_l", Vector3((-0.62 + 0.12 * pull) * kneel, 0.0, -0.06), amount)
	_rot(actor, "elbow_r", Vector3((-0.62 - 0.12 * pull) * kneel, 0.0, 0.06), amount)
	_rot(actor, "knee_l", Vector3(-0.22 * kneel, 0.0, 0.0), amount)
	_rot(actor, "knee_r", Vector3(-0.22 * kneel, 0.0, 0.0), amount)

func _pose_heal_revive(actor: Dictionary, elapsed: float, u: float, amount: float, phase: float) -> void:
	var clock := elapsed + phase
	var kneel := smoothstep(0.0, 0.18, u) * (1.0 - smoothstep(0.82, 1.0, u))
	var pulse := pow(maxf(0.0, sin(PI * clampf((u - 0.35) / 0.45, 0.0, 1.0))), 2.0)
	_root_local_offset(actor, Vector3(0.0, -0.20 * kneel * amount, 0.02 * kneel))
	_rot(actor, "hips", Vector3(0.20 * kneel, 0.0, 0.0), amount)
	_rot(actor, "spine", Vector3(0.22 * kneel - 0.05 * pulse, 0.0, 0.0), amount)
	_rot(actor, "chest", Vector3(0.18 * kneel - 0.06 * pulse, 0.02 * sin(clock * 2.0), 0.0), amount)
	_rot(actor, "head", Vector3(0.13 * kneel - 0.05 * pulse, 0.0, 0.0), amount)
	_rot(actor, "arm_l", Vector3((-0.58 - 0.13 * pulse) * kneel, 0.10, -0.08), amount)
	_rot(actor, "arm_r", Vector3((-0.58 - 0.13 * pulse) * kneel, -0.10, 0.08), amount)
	_rot(actor, "elbow_l", Vector3((-0.38 - 0.22 * pulse) * kneel, 0.0, -0.03), amount)
	_rot(actor, "elbow_r", Vector3((-0.38 - 0.22 * pulse) * kneel, 0.0, 0.03), amount)
	_rot(actor, "thigh_l", Vector3(-0.42 * kneel, 0.0, -0.03), amount)
	_rot(actor, "thigh_r", Vector3(-0.42 * kneel, 0.0, 0.03), amount)
	_rot(actor, "knee_l", Vector3(-0.58 * kneel, 0.0, 0.0), amount)
	_rot(actor, "knee_r", Vector3(-0.58 * kneel, 0.0, 0.0), amount)

func _pose_recoil_down_getup(actor: Dictionary, _elapsed: float, u: float, amount: float, _phase: float) -> void:
	var recoil := 1.0 - smoothstep(0.0, 0.22, u)
	var down := smoothstep(0.18, 0.48, u) * (1.0 - smoothstep(0.58, 0.95, u))
	var getup := smoothstep(0.62, 1.0, u)
	var crouch := maxf(down, recoil * 0.25) * amount
	_root_local_offset(actor, Vector3(0.0, -0.30 * crouch + 0.02 * recoil, 0.16 * recoil - 0.06 * down))
	_rot(actor, "hips", Vector3(0.30 * crouch - 0.16 * recoil, 0.0, 0.06 * recoil), amount)
	_rot(actor, "spine", Vector3(0.35 * crouch - 0.20 * recoil, 0.05 * recoil, 0.0), amount)
	_rot(actor, "chest", Vector3(0.24 * crouch - 0.15 * recoil, 0.0, -0.05 * recoil), amount)
	_rot(actor, "head", Vector3(0.12 * crouch - 0.24 * recoil, 0.10 * recoil, 0.0), amount)
	_rot(actor, "arm_l", Vector3(-0.38 * recoil - 0.25 * crouch, 0.13 * recoil, -0.15), amount)
	_rot(actor, "arm_r", Vector3(-0.42 * recoil - 0.25 * crouch, -0.13 * recoil, 0.15), amount)
	_rot(actor, "elbow_l", Vector3(-0.36 * recoil - 0.35 * crouch, 0.0, -0.04), amount)
	_rot(actor, "elbow_r", Vector3(-0.36 * recoil - 0.35 * crouch, 0.0, 0.04), amount)
	_rot(actor, "thigh_l", Vector3(-0.55 * crouch, 0.0, -0.03), amount)
	_rot(actor, "thigh_r", Vector3(-0.55 * crouch, 0.0, 0.03), amount)
	_rot(actor, "knee_l", Vector3(-0.70 * crouch, 0.0, 0.0), amount)
	_rot(actor, "knee_r", Vector3(-0.70 * crouch, 0.0, 0.0), amount)
	_rot(actor, "chest", Vector3(0.08 * getup, 0.0, 0.0), amount)

func _pose_ghost_emerge_submerge(actor: Dictionary, elapsed: float, u: float, amount: float, phase: float) -> void:
	var envelope := sin(PI * u)
	var sway := sin(elapsed * 2.1 + phase)
	_root_local_offset(actor, Vector3(0.0, -1.10 * (1.0 - envelope) * amount, -0.10 * envelope * sway))
	_root_scale(actor, Vector3.ONE.lerp(Vector3(1.06, 1.12, 1.06), envelope * amount))
	_pose_echo_motion(actor, elapsed, envelope * amount, 0.25 * sway, phase)

func _pose_ghost_stalk_attack(actor: Dictionary, elapsed: float, u: float, amount: float, phase: float) -> void:
	var stalk := smoothstep(0.0, 0.52, u)
	var strike := smoothstep(0.54, 0.78, u) * (1.0 - smoothstep(0.86, 1.0, u))
	var sway := sin(elapsed * 3.2 + phase)
	_root_local_offset(actor, Vector3(0.0, 0.06 * stalk * sway, -0.42 * stalk * amount - 0.78 * strike * amount))
	_rot(actor, "Chassis", Vector3(0.16 * strike + 0.04 * sway, 0.10 * sway * stalk, 0.05 * strike), amount)
	_pose_echo_motion(actor, elapsed, amount, strike, phase)

func _pose_ghost_release_dissolve(actor: Dictionary, elapsed: float, u: float, amount: float, phase: float) -> void:
	var lift := smoothstep(0.0, 1.0, u)
	var shrink := 1.0 - 0.48 * lift * amount
	_root_local_offset(actor, Vector3(0.0, 0.55 * lift * amount, 0.10 * lift))
	_root_scale(actor, Vector3(shrink, maxf(0.25, 1.0 - 0.66 * lift * amount), shrink))
	_root_yaw(actor, 0.22 * lift * amount)
	_pose_echo_motion(actor, elapsed, (1.0 - lift * 0.5) * amount, 0.4 * lift, phase)

func _pose_scare_burst(actor: Dictionary, elapsed: float, u: float, amount: float, phase: float) -> void:
	var burst := sin(PI * u)
	if reduced_motion:
		# Accessibility alternative: one slow reach/settle, no oscillating shake
		# or fast camera-adjacent lunge. The semantic beat and final pose remain.
		var reach := smoothstep(0.0, 0.65, u) * (1.0 - smoothstep(0.78, 1.0, u))
		_root_local_offset(actor, Vector3(0.0, 0.02 * reach, -0.20 * reach * amount))
		_rot(actor, "chest", Vector3(0.10 * reach, 0.0, 0.0), amount)
		_rot(actor, "arm_l", Vector3(-0.24 * reach, 0.05, -0.08), amount)
		_rot(actor, "arm_r", Vector3(-0.24 * reach, -0.05, 0.08), amount)
		_pose_echo_motion(actor, elapsed, 0.35 * reach * amount, 0.15 * reach, phase)
		return
	var shake := sin(u * TAU * 7.0 + phase) * burst
	_root_local_offset(actor, Vector3(0.055 * shake, 0.05 * burst, -0.82 * burst * amount))
	_rot(actor, "hips", Vector3(-0.12 * burst, 0.12 * shake, 0.08 * shake), amount)
	_rot(actor, "chest", Vector3(0.26 * burst, -0.12 * shake, -0.08 * shake), amount)
	_rot(actor, "head", Vector3(0.18 * burst, 0.20 * shake, 0.08 * shake), amount)
	_rot(actor, "arm_l", Vector3((-0.80 - 0.12 * shake) * burst, 0.10, -0.22 * burst), amount)
	_rot(actor, "arm_r", Vector3((-0.80 + 0.12 * shake) * burst, -0.10, 0.22 * burst), amount)
	_rot(actor, "elbow_l", Vector3(-0.42 * burst, 0.0, -0.12 * shake), amount)
	_rot(actor, "elbow_r", Vector3(-0.42 * burst, 0.0, 0.12 * shake), amount)
	_pose_echo_motion(actor, elapsed, burst * amount, burst, phase + shake)

func _pose_echo_idle(actor: Dictionary, elapsed: float, amount: float) -> void:
	_pose_echo_motion(actor, elapsed, amount, 0.0, float(actor.seed))

func _pose_echo_motion(actor: Dictionary, elapsed: float, amount: float, attack: float, phase: float) -> void:
	if amount <= 0.0: return
	var wave := sin(elapsed * 3.8 + phase)
	_rot(actor, "Chassis", Vector3(0.025 * wave * amount, 0.035 * sin(elapsed * 1.7 + phase) * amount, 0.018 * wave * amount), amount)
	_rot(actor, "Mechanism", Vector3(0.0, 0.0, elapsed * (0.35 + attack * 1.8)), amount)
	for side in ["L", "R"]:
		var sign := -1.0 if side == "L" else 1.0
		_rot(actor, "Wing" + side, Vector3(0.0, sign * (0.18 + 0.26 * attack) * wave * amount, sign * 0.08 * attack), amount)
		_rot(actor, "Hindwing" + side, Vector3(0.10 * wave * amount, sign * 0.16 * wave * amount, sign * 0.10 * attack), amount)
	for i in range(6):
		_rot(actor, "Vertebra%d" % i, Vector3(0.04 * cos(elapsed * 3.0 - float(i) * 0.48 + phase) * amount, 0.20 * sin(elapsed * (3.9 + attack * 3.0) - float(i) * 0.67 + phase) * amount, 0.0), amount)
	_rot(actor, "TailFluke", Vector3(0.08 * wave * amount, 0.24 * sin(elapsed * 4.2 + phase) * amount, 0.05 * attack), amount)
	for i in range(6):
		_rot(actor, "Foot%d" % i, Vector3(0.0, 0.06 * sin(elapsed * 2.6 + float(i)) * amount, (0.08 if i % 2 == 0 else -0.08) * attack), amount)
		_rot(actor, "Knee%d" % i, Vector3(0.11 * sin(elapsed * 3.4 + float(i)) * amount, 0.0, 0.0), amount)

func _stable_seed(text: String) -> float:
	var h := 17
	for i in range(text.length()):
		h = int((h * 131 + text.unicode_at(i)) % 100003)
	return TAU * float(h % 1024) / 1024.0
