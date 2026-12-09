extends RefCounted
## Self-contained graphics preset and adaptive resolution helper for the GL
## compatibility renderer. The module owns no scene nodes and never assumes a
## project-specific type: callers pass only the objects they want configured.

const SCHEMA_VERSION := 1
const DEFAULT_CONFIG_PATH := "user://graphics_settings.cfg"
const CONFIG_SECTION := "graphics"

const SCALE_MIN := 0.40
const SCALE_MAX := 1.25
const SHADOW_DISTANCE_MIN := 0.0
const SHADOW_DISTANCE_MAX := 300.0
const VIEW_DISTANCE_MIN := 20.0
const VIEW_DISTANCE_MAX := 500.0
const TARGET_FPS_MIN := 0
const TARGET_FPS_MAX := 240
const ADAPTIVE_FPS_FALLBACK := 60
const ADAPTIVE_UP_STEP := 0.04
const ADAPTIVE_DOWN_STEP := 0.05
const ADAPTIVE_SEVERE_DOWN_STEP := 0.10

const FIELD_NAMES := [
	"preset",
	"render_scale",
	"resolution_scale",
	"shadow_quality",
	"shadow_distance",
	"view_distance",
	"detail_density",
	"weather_detail",
	"texture_filtering",
	"msaa",
	"vsync_mode",
	"target_fps",
	"adaptive_min_scale",
	"adaptive_max_scale",
	"adaptive_smoothing",
]

const SHADOW_LEVELS := ["off", "low", "medium", "high"]
const TEXTURE_FILTERS := [
	"nearest",
	"linear",
	"nearest_mipmap",
	"linear_mipmap",
	"nearest_anisotropic",
	"linear_anisotropic",
]
const VSYNC_MODES := ["disabled", "enabled", "adaptive", "mailbox"]

# Presets are plain serializable data. `resolution_scale` is the configured
# baseline, while `render_scale` is the effective scale currently applied; the
# adaptive preset is the only preset whose runtime render scale may drift.
const PRESET_LOW := {
	"preset": "low",
	"render_scale": 0.65,
	"resolution_scale": 0.65,
	"shadow_quality": "off",
	"shadow_distance": 35.0,
	"view_distance": 90.0,
	"detail_density": 0.35,
	"weather_detail": 0.30,
	"texture_filtering": "linear",
	"msaa": 0,
	"vsync_mode": "enabled",
	"target_fps": 30,
	"adaptive_min_scale": 0.50,
	"adaptive_max_scale": 0.75,
	"adaptive_smoothing": 0.65,
}

const PRESET_BALANCED := {
	"preset": "balanced",
	"render_scale": 0.85,
	"resolution_scale": 0.85,
	"shadow_quality": "low",
	"shadow_distance": 70.0,
	"view_distance": 150.0,
	"detail_density": 0.65,
	"weather_detail": 0.65,
	"texture_filtering": "linear_mipmap",
	"msaa": 2,
	"vsync_mode": "enabled",
	"target_fps": 60,
	"adaptive_min_scale": 0.55,
	"adaptive_max_scale": 0.90,
	"adaptive_smoothing": 0.55,
}

const PRESET_HIGH := {
	"preset": "high",
	"render_scale": 1.00,
	"resolution_scale": 1.00,
	"shadow_quality": "high",
	"shadow_distance": 130.0,
	"view_distance": 260.0,
	"detail_density": 1.00,
	"weather_detail": 1.00,
	"texture_filtering": "linear_anisotropic",
	"msaa": 4,
	"vsync_mode": "enabled",
	"target_fps": 60,
	"adaptive_min_scale": 0.70,
	"adaptive_max_scale": 1.00,
	"adaptive_smoothing": 0.45,
}

const PRESET_ADAPTIVE := {
	"preset": "adaptive",
	"render_scale": 0.90,
	"resolution_scale": 0.90,
	"shadow_quality": "medium",
	"shadow_distance": 80.0,
	"view_distance": 160.0,
	"detail_density": 0.70,
	"weather_detail": 0.70,
	"texture_filtering": "linear_mipmap",
	"msaa": 2,
	"vsync_mode": "enabled",
	"target_fps": 60,
	"adaptive_min_scale": 0.55,
	"adaptive_max_scale": 1.00,
	"adaptive_smoothing": 0.55,
}

const PRESETS := {
	"low": PRESET_LOW,
	"balanced": PRESET_BALANCED,
	"high": PRESET_HIGH,
	"adaptive": PRESET_ADAPTIVE,
}

# Uppercase aliases make the four preset tables easy to discover while the
# canonical serialized preset names remain lowercase and case-insensitive on input.
const LOW := PRESET_LOW
const BALANCED := PRESET_BALANCED
const HIGH := PRESET_HIGH
const ADAPTIVE := PRESET_ADAPTIVE

var settings: Dictionary = {}
var smoothed_frame_ms := 0.0
var frame_samples := 0
var last_adaptive_feedback: Dictionary = {}

func _init(initial: Variant = null, platform_hint: String = "") -> void:
	if initial == null:
		settings = default_settings_for_platform(platform_hint)
	elif typeof(initial) in [TYPE_STRING, TYPE_STRING_NAME]:
		settings = preset_settings(str(initial), platform_hint)
	else:
		settings = migrate_legacy_config(initial, platform_hint)
	reset_adaptive_state()

static func normalize_preset_name(value: Variant) -> String:
	var text := str(value).strip_edges().to_lower()
	return text if PRESETS.has(text) else ""

static func platform_key(platform_hint: String = "") -> String:
	var hint := platform_hint.strip_edges().to_lower()
	if not hint.is_empty():
		if hint in ["web", "browser", "html5"]:
			return "web"
		if hint in ["mobile", "android", "ios", "phone", "tablet"]:
			return "mobile"
		if hint in ["desktop", "windows", "linux", "mac", "macos", "x11"]:
			return "desktop"
	if OS.has_feature("web"):
		return "web"
	if OS.has_feature("mobile") or OS.has_feature("android") or OS.has_feature("ios"):
		return "mobile"
	return "desktop"

# Without hardware benchmarking, balanced is the least surprising desktop
# default. Web and mobile start low rather than guessing at GPU headroom.
static func default_preset_for_platform(platform_hint: String = "") -> String:
	match platform_key(platform_hint):
		"web", "mobile":
			return "low"
		_:
			return "balanced"

static func default_settings_for_platform(platform_hint: String = "") -> Dictionary:
	return preset_settings(default_preset_for_platform(platform_hint), platform_hint)

static func preset_settings(preset_name: Variant, platform_hint: String = "") -> Dictionary:
	var selected := normalize_preset_name(preset_name)
	if selected.is_empty():
		selected = default_preset_for_platform(platform_hint)
	return validate({"preset": selected}, selected)

static func validate(raw: Dictionary = {}, fallback_preset: String = "") -> Dictionary:
	var requested := normalize_preset_name(raw.get("preset", ""))
	if requested.is_empty():
		requested = normalize_preset_name(fallback_preset)
	if requested.is_empty():
		requested = default_preset_for_platform()
	var defaults: Dictionary = PRESETS[requested]
	var out := defaults.duplicate(true)
	for key: String in FIELD_NAMES:
		if key != "preset" and raw.has(key):
			out[key] = raw[key]
	out["preset"] = requested

	out["resolution_scale"] = clampf(_as_float(out["resolution_scale"], float(defaults["resolution_scale"])), SCALE_MIN, SCALE_MAX)
	out["render_scale"] = clampf(_as_float(out["render_scale"], float(out["resolution_scale"])), SCALE_MIN, SCALE_MAX)
	out["shadow_quality"] = _canonical_shadow_quality(out["shadow_quality"], str(defaults["shadow_quality"]))
	out["shadow_distance"] = clampf(_as_float(out["shadow_distance"], float(defaults["shadow_distance"])), SHADOW_DISTANCE_MIN, SHADOW_DISTANCE_MAX)
	out["view_distance"] = clampf(_as_float(out["view_distance"], float(defaults["view_distance"])), VIEW_DISTANCE_MIN, VIEW_DISTANCE_MAX)
	out["detail_density"] = clampf(_as_float(out["detail_density"], float(defaults["detail_density"])), 0.0, 1.0)
	out["weather_detail"] = clampf(_as_float(out["weather_detail"], float(defaults["weather_detail"])), 0.0, 1.0)
	out["texture_filtering"] = _canonical_texture_filter(out["texture_filtering"], str(defaults["texture_filtering"]))
	out["msaa"] = _msaa_samples(out["msaa"], int(defaults["msaa"]))
	out["vsync_mode"] = _canonical_vsync_mode(out["vsync_mode"], str(defaults["vsync_mode"]))
	out["target_fps"] = clampi(int(round(_as_float(out["target_fps"], float(defaults["target_fps"])))), TARGET_FPS_MIN, TARGET_FPS_MAX)

	var adaptive_min := clampf(_as_float(out["adaptive_min_scale"], float(defaults["adaptive_min_scale"])), SCALE_MIN, SCALE_MAX)
	var adaptive_max := clampf(_as_float(out["adaptive_max_scale"], float(defaults["adaptive_max_scale"])), SCALE_MIN, SCALE_MAX)
	if adaptive_min > adaptive_max:
		var swap := adaptive_min
		adaptive_min = adaptive_max
		adaptive_max = swap
	out["adaptive_min_scale"] = adaptive_min
	out["adaptive_max_scale"] = adaptive_max
	out["adaptive_smoothing"] = clampf(_as_float(out["adaptive_smoothing"], float(defaults["adaptive_smoothing"])), 0.0, 0.95)

	if requested == "adaptive":
		out["resolution_scale"] = clampf(float(out["resolution_scale"]), adaptive_min, adaptive_max)
		if not raw.has("render_scale"):
			out["render_scale"] = out["resolution_scale"]
		out["render_scale"] = clampf(_as_float(out["render_scale"], float(out["resolution_scale"])), adaptive_min, adaptive_max)
	else:
		out["render_scale"] = out["resolution_scale"]
	return out

static func migrate_legacy_enhanced(enhanced: Variant) -> Dictionary:
	# The retired boolean only controlled supplemental detail. Mapping true to
	# balanced preserves that meaning without silently enabling expensive high-end state.
	return preset_settings("balanced" if _as_bool(enhanced, false) else "low")

static func migrate_legacy_config(raw: Variant, platform_hint: String = "") -> Dictionary:
	var fallback := default_preset_for_platform(platform_hint)
	if typeof(raw) == TYPE_BOOL:
		return migrate_legacy_enhanced(raw)
	if typeof(raw) in [TYPE_STRING, TYPE_STRING_NAME]:
		return preset_settings(str(raw), platform_hint)
	if not raw is Dictionary or raw.is_empty():
		return preset_settings(fallback, platform_hint)

	var data: Dictionary = raw
	if data.has("settings") and data["settings"] is Dictionary:
		# Snapshots from older builds can nest the retired boolean one level down.
		# Re-entering the migration path keeps that shape equivalent to a flat file.
		return migrate_legacy_config(data["settings"], platform_hint)
	if data.has("enhanced") or (data.has("display") and data["display"] is Dictionary and data["display"].has("enhanced")):
		var enhanced_value: Variant = data.get("enhanced", null)
		if enhanced_value == null and data.has("display") and data["display"] is Dictionary:
			enhanced_value = data["display"].get("enhanced", false)
		var legacy_fallback := "balanced" if _as_bool(enhanced_value, false) else "low"
		if _has_modern_keys(data):
			return validate(data, legacy_fallback)
		return preset_settings(legacy_fallback, platform_hint)
	if _has_modern_keys(data):
		return validate(data, fallback)
	return preset_settings(fallback, platform_hint)

static func build_snapshot(source: Dictionary) -> Dictionary:
	return {
		"schema_version": SCHEMA_VERSION,
		"settings": validate(source, str(source.get("preset", ""))),
	}

static func restore_snapshot(snapshot_data: Variant, platform_hint: String = "") -> Dictionary:
	return migrate_legacy_config(snapshot_data, platform_hint)

static func flatten_for_config(source: Dictionary) -> Dictionary:
	var clean := validate(source, str(source.get("preset", "")))
	var flat := {"schema_version": SCHEMA_VERSION}
	for key: String in FIELD_NAMES:
		flat[key] = clean[key]
	return flat

static func save_settings_to_file(source: Dictionary, path: String = DEFAULT_CONFIG_PATH) -> int:
	var cfg := ConfigFile.new()
	cfg.load(path)
	var flat := flatten_for_config(source)
	for key: Variant in flat:
		cfg.set_value(CONFIG_SECTION, str(key), flat[key])
	return int(cfg.save(path))

static func load_settings_from_file(path: String = DEFAULT_CONFIG_PATH, platform_hint: String = "") -> Dictionary:
	var cfg := ConfigFile.new()
	if cfg.load(path) != OK:
		return default_settings_for_platform(platform_hint)
	var raw := {}
	var found_new := false
	for key: String in FIELD_NAMES:
		if cfg.has_section_key(CONFIG_SECTION, key):
			raw[key] = cfg.get_value(CONFIG_SECTION, key, null)
			found_new = true
	if cfg.has_section_key(CONFIG_SECTION, "schema_version"):
		raw["schema_version"] = cfg.get_value(CONFIG_SECTION, "schema_version", 0)
		found_new = true
	if found_new:
		return migrate_legacy_config(raw, platform_hint)
	if cfg.has_section_key("display", "enhanced"):
		return migrate_legacy_config({"enhanced": cfg.get_value("display", "enhanced", false)}, platform_hint)
	return default_settings_for_platform(platform_hint)

static func _has_modern_keys(data: Dictionary) -> bool:
	for key: String in FIELD_NAMES:
		if data.has(key):
			return true
	return false

static func _as_bool(value: Variant, fallback: bool) -> bool:
	match typeof(value):
		TYPE_BOOL:
			return bool(value)
		TYPE_INT, TYPE_FLOAT:
			return float(value) != 0.0
		TYPE_STRING, TYPE_STRING_NAME:
			var text := str(value).strip_edges().to_lower()
			if text in ["true", "1", "yes", "on", "enhanced", "high"]:
				return true
			if text in ["false", "0", "no", "off", "low", ""]:
				return false
	return fallback

static func _as_float(value: Variant, fallback: float) -> float:
	var number := fallback
	match typeof(value):
		TYPE_BOOL:
			number = 1.0 if bool(value) else 0.0
		TYPE_INT, TYPE_FLOAT:
			number = float(value)
		TYPE_STRING, TYPE_STRING_NAME:
			var text := str(value).strip_edges()
			if text.is_valid_float():
				number = text.to_float()
	# Reject NaN and infinities without relying on platform-specific helpers.
	if number != number or number > 100000000000000000000.0 or number < -100000000000000000000.0:
		return fallback
	return number

static func _canonical_shadow_quality(value: Variant, fallback: String) -> String:
	if typeof(value) in [TYPE_INT, TYPE_FLOAT]:
		return SHADOW_LEVELS[clampi(int(round(float(value))), 0, SHADOW_LEVELS.size() - 1)]
	var text := str(value).strip_edges().to_lower().replace("-", "_")
	var aliases := {
		"none": "off",
		"disabled": "off",
		"false": "off",
		"0": "off",
		"1": "low",
		"medium_low": "low",
		"2": "medium",
		"med": "medium",
		"3": "high",
		"ultra": "high",
	}
	text = str(aliases.get(text, text))
	return text if SHADOW_LEVELS.has(text) else fallback

static func _canonical_texture_filter(value: Variant, fallback: String) -> String:
	var text := str(value).strip_edges().to_lower().replace("-", "_").replace(" ", "_")
	var aliases := {
		"bilinear": "linear",
		"trilinear": "linear_mipmap",
		"nearest_with_mipmaps": "nearest_mipmap",
		"linear_with_mipmaps": "linear_mipmap",
		"nearest_mipmaps": "nearest_mipmap",
		"linear_mipmaps": "linear_mipmap",
		"anisotropic": "linear_anisotropic",
		"nearest_with_mipmaps_anisotropic": "nearest_anisotropic",
		"linear_with_mipmaps_anisotropic": "linear_anisotropic",
	}
	text = str(aliases.get(text, text))
	return text if TEXTURE_FILTERS.has(text) else fallback

static func _canonical_vsync_mode(value: Variant, fallback: String) -> String:
	var text := str(value).strip_edges().to_lower().replace("-", "_").replace(" ", "_")
	var aliases := {
		"off": "disabled",
		"false": "disabled",
		"0": "disabled",
		"on": "enabled",
		"true": "enabled",
		"1": "enabled",
		"vsync_off": "disabled",
		"vsync_on": "enabled",
	}
	text = str(aliases.get(text, text))
	return text if VSYNC_MODES.has(text) else fallback

static func _msaa_samples(value: Variant, fallback: int) -> int:
	var samples := int(round(_as_float(value, float(fallback))))
	if samples < 2:
		return 0
	if samples < 4:
		return 2
	if samples < 8:
		return 4
	return 8

static func _live_object(value: Variant) -> bool:
	return value is Object and is_instance_valid(value)

static func _has_property(target: Object, property: String) -> bool:
	for info: Dictionary in target.get_property_list():
		if str(info.get("name", "")) == property:
			return true
	return false

static func _try_set(target: Variant, property: String, value: Variant) -> bool:
	if not _live_object(target):
		return false
	var obj: Object = target
	if not _has_property(obj, property):
		return false
	obj.set(property, value)
	return true

static func _call_method(target: Object, method: String, args: Array) -> bool:
	for info: Dictionary in target.get_method_list():
		if str(info.get("name", "")) != method:
			continue
		var method_args: Array = info.get("args", [])
		if method_args.size() != args.size():
			return false
		target.callv(method, args)
		return true
	return false

static func _round3(value: float) -> float:
	return round(value * 1000.0) / 1000.0

func get_settings() -> Dictionary:
	return settings.duplicate(true)

func get_setting(key: String) -> Variant:
	return settings.get(key, null)

func configure(raw: Dictionary) -> void:
	settings = validate(raw, str(settings.get("preset", default_preset_for_platform())))
	reset_adaptive_state()

func select_preset(preset_name: Variant) -> bool:
	var selected := normalize_preset_name(preset_name)
	if selected.is_empty():
		return false
	settings = preset_settings(selected)
	reset_adaptive_state()
	return true

func set_setting(key: String, value: Variant) -> bool:
	if not FIELD_NAMES.has(key):
		return false
	var merged := settings.duplicate(true)
	merged[key] = value
	settings = validate(merged, str(settings.get("preset", "")))
	reset_adaptive_state()
	return true

func snapshot() -> Dictionary:
	return build_snapshot(settings)

func restore_from_snapshot(snapshot_data: Variant, platform_hint: String = "") -> void:
	settings = restore_snapshot(snapshot_data, platform_hint)
	reset_adaptive_state()

func save_to_file(path: String = DEFAULT_CONFIG_PATH) -> int:
	return save_settings_to_file(settings, path)

func load_from_file(path: String = DEFAULT_CONFIG_PATH, platform_hint: String = "") -> void:
	settings = load_settings_from_file(path, platform_hint)
	reset_adaptive_state()

func reset_adaptive_state() -> void:
	smoothed_frame_ms = 0.0
	frame_samples = 0
	last_adaptive_feedback = {}

func _target_frame_ms() -> float:
	var fps := int(settings.get("target_fps", ADAPTIVE_FPS_FALLBACK))
	if fps <= 0:
		fps = ADAPTIVE_FPS_FALLBACK
	return 1000.0 / float(fps)

# Feed one measured frame time in milliseconds. The return value is plain data
# so callers can drive UI, logging, or their own frame sampler without coupling.
func adaptive_feedback(frame_time_ms: Variant, delta_seconds: float = 0.0) -> Dictionary:
	var before := float(settings.get("render_scale", 1.0))
	var budget := _target_frame_ms()
	var active := str(settings.get("preset", "")) == "adaptive"
	var result := {
		"active": active,
		"accepted": false,
		"action": "hold",
		"direction": 0,
		"reason": "invalid_frame_time",
		"frame_ms": 0.0,
		"smoothed_frame_ms": smoothed_frame_ms,
		"target_frame_ms": budget,
		"previous_scale": before,
		"render_scale": before,
		"scale": before,
		"changed": false,
		"sample_count": frame_samples,
	}
	var measured := _as_float(frame_time_ms, -1.0)
	if measured <= 0.0 or measured != measured or measured > 10000.0:
		last_adaptive_feedback = result.duplicate(true)
		return result

	result["accepted"] = true
	result["frame_ms"] = measured
	if not active:
		result["reason"] = "inactive"
		last_adaptive_feedback = result.duplicate(true)
		return result

	if frame_samples <= 0 or smoothed_frame_ms <= 0.0:
		smoothed_frame_ms = measured
	else:
		var smoothing := clampf(float(settings.get("adaptive_smoothing", 0.55)), 0.0, 0.95)
		var old_weight := smoothing
		if delta_seconds > 0.0:
			# Preset smoothing is expressed at a 60 Hz reaction cadence; scaling
			# the weight keeps behavior stable when callers sample at other rates.
			old_weight = pow(smoothing, delta_seconds * 60.0)
		smoothed_frame_ms = lerpf(measured, smoothed_frame_ms, clampf(old_weight, 0.0, 1.0))
	frame_samples += 1

	var minimum := float(settings.get("adaptive_min_scale", SCALE_MIN))
	var maximum := float(settings.get("adaptive_max_scale", SCALE_MAX))
	var upper := budget * 1.08
	var lower := budget * 0.82
	var direction := 0
	var action := "hold"
	var reason := "within_budget"
	var step := 0.0
	if smoothed_frame_ms > upper:
		if before > minimum + 0.0001:
			direction = -1
			action = "down"
			reason = "over_budget"
			step = ADAPTIVE_SEVERE_DOWN_STEP if smoothed_frame_ms > budget * 1.45 else ADAPTIVE_DOWN_STEP
		else:
			reason = "at_minimum"
	elif smoothed_frame_ms < lower:
		if before < maximum - 0.0001:
			direction = 1
			action = "up"
			reason = "under_budget"
			step = ADAPTIVE_UP_STEP
		else:
			reason = "at_maximum"

	var after := before
	if direction != 0:
		after = clampf(before + float(direction) * step, minimum, maximum)
		after = _round3(after)
		settings["render_scale"] = after

	result["action"] = action
	result["direction"] = direction
	result["reason"] = reason
	result["smoothed_frame_ms"] = smoothed_frame_ms
	result["render_scale"] = after
	result["scale"] = after
	result["changed"] = not is_equal_approx(after, before)
	result["sample_count"] = frame_samples
	last_adaptive_feedback = result.duplicate(true)
	return result

func get_adaptive_state() -> Dictionary:
	return {
		"active": str(settings.get("preset", "")) == "adaptive",
		"render_scale": float(settings.get("render_scale", 1.0)),
		"smoothed_frame_ms": smoothed_frame_ms,
		"sample_count": frame_samples,
		"last_feedback": last_adaptive_feedback.duplicate(true),
	}

func apply_to(viewport: Variant = null, world_environment: Variant = null, directional_light: Variant = null, extras: Dictionary = {}) -> Dictionary:
	var context := extras.duplicate(true)
	if viewport != null:
		context["viewport"] = viewport
	if world_environment != null:
		context["world_environment"] = world_environment
	if directional_light != null:
		context["directional_light"] = directional_light
	return apply(context)

func apply(context: Dictionary = {}) -> Dictionary:
	var report := {
		"preset": str(settings.get("preset", "")),
		"render_scale": float(settings.get("render_scale", 1.0)),
		"viewport": false,
		"world_environment": false,
		"directional_light": false,
		"globals": false,
		"camera": false,
		"weather": false,
		"detail_targets": 0,
		"materials": 0,
		"quality_targets": 0,
	}

	var viewport: Variant = context.get("viewport", context.get("root_viewport", null))
	report["viewport"] = _apply_viewport(viewport)

	var world_environment: Variant = context.get("world_environment", context.get("environment", null))
	report["world_environment"] = _apply_world_environment(world_environment)

	var directional_light: Variant = context.get("directional_light", context.get("sun", context.get("key_light", null)))
	report["directional_light"] = _apply_directional_light(directional_light)

	if _as_bool(context.get("apply_globals", true), true):
		report["globals"] = _apply_globals()

	report["camera"] = _apply_camera(context.get("camera", null))
	report["weather"] = _apply_weather(context.get("weather", context.get("weather_node", null)))

	var detail_targets := _collect_objects(context.get("detail_nodes", []))
	detail_targets.append_array(_collect_objects(context.get("detail_targets", [])))
	if context.has("detail_node"):
		detail_targets.append_array(_collect_objects(context["detail_node"]))
	var detail_count := 0
	for target: Variant in detail_targets:
		if _apply_detail_target(target):
			detail_count += 1
	report["detail_targets"] = detail_count

	var materials := _collect_objects(context.get("materials", []))
	if context.has("material"):
		materials.append_array(_collect_objects(context["material"]))
	var material_count := 0
	for material: Variant in materials:
		if _apply_material(material):
			material_count += 1
	report["materials"] = material_count

	var quality_targets := _collect_objects(context.get("quality_targets", []))
	if context.has("quality_target"):
		quality_targets.append_array(_collect_objects(context["quality_target"]))
	var quality_count := 0
	for target: Variant in quality_targets:
		if _apply_quality_contract(target):
			quality_count += 1
	report["quality_targets"] = quality_count
	return report

static func _collect_objects(value: Variant) -> Array:
	var out: Array = []
	if value is Array:
		for item: Variant in value:
			if _live_object(item):
				out.append(item)
	elif _live_object(value):
		out.append(value)
	return out

func _apply_viewport(viewport: Variant) -> bool:
	if not _live_object(viewport):
		return false
	var applied := false
	if _try_set(viewport, "scaling_3d_mode", Viewport.SCALING_3D_MODE_BILINEAR):
		applied = true
	if _try_set(viewport, "scaling_3d_scale", float(settings.get("render_scale", 1.0))):
		applied = true
	if _try_set(viewport, "msaa_3d", _viewport_msaa_value(int(settings.get("msaa", 0)))):
		applied = true
	return applied

static func _viewport_msaa_value(samples: int) -> int:
	match samples:
		2:
			return Viewport.MSAA_2X
		4:
			return Viewport.MSAA_4X
		8:
			return Viewport.MSAA_8X
		_:
			return Viewport.MSAA_DISABLED

static func _texture_filter_value(filter_name: String) -> int:
	match filter_name:
		"nearest":
			return 0
		"linear":
			return 1
		"nearest_mipmap":
			return 2
		"linear_mipmap":
			return 3
		"nearest_anisotropic":
			return 4
		"linear_anisotropic":
			return 5
		_:
			return 3

func _apply_material(material: Variant) -> bool:
	return _try_set(material, "texture_filter", _texture_filter_value(str(settings.get("texture_filtering", "linear_mipmap"))))

func _apply_world_environment(node: Variant) -> bool:
	if not _live_object(node):
		return false
	var applied := _apply_quality_contract(node)
	var obj: Object = node
	var environment_resource: Variant = null
	if _has_property(obj, "environment"):
		environment_resource = obj.get("environment")
	elif _has_property(obj, "glow_enabled"):
		environment_resource = obj
	if _live_object(environment_resource):
		var richness := maxf(float(settings.get("detail_density", 0.0)), float(settings.get("weather_detail", 0.0)))
		var glow_on := richness >= 0.55
		if _try_set(environment_resource, "glow_enabled", glow_on):
			applied = true
		if glow_on and _try_set(environment_resource, "glow_intensity", lerpf(0.18, 0.42, richness)):
			applied = true
	return applied

func _apply_directional_light(light: Variant) -> bool:
	if not _live_object(light):
		return false
	var quality := str(settings.get("shadow_quality", "off"))
	var applied := false
	if _try_set(light, "shadow_enabled", quality != "off"):
		applied = true
	var mode := 0
	match quality:
		"medium":
			mode = 1
		"high":
			mode = 2
		_:
			mode = 0
	if _try_set(light, "directional_shadow_mode", mode):
		applied = true
	if _try_set(light, "directional_shadow_max_distance", float(settings.get("shadow_distance", 100.0))):
		applied = true
	return applied

func _apply_camera(camera: Variant) -> bool:
	return _try_set(camera, "far", float(settings.get("view_distance", 100.0)))

func _apply_weather(weather_node: Variant) -> bool:
	if not _live_object(weather_node):
		return false
	return _apply_quality_contract(weather_node)

func _apply_detail_target(target: Variant) -> bool:
	if not _live_object(target):
		return false
	var applied := _apply_quality_contract(target)
	if _try_set(target, "visibility_range_end", float(settings.get("view_distance", 100.0))):
		applied = true
	return applied

func _apply_quality_contract(target: Variant) -> bool:
	if not _live_object(target):
		return false
	var obj: Object = target
	var applied := false
	if _call_method(obj, "apply_graphics_settings", [settings.duplicate(true)]):
		applied = true

	var detail := float(settings.get("detail_density", 1.0))
	if _call_method(obj, "set_detail_density", [detail]):
		applied = true
	elif _try_set(obj, "detail_density", detail):
		applied = true

	var weather := float(settings.get("weather_detail", 1.0))
	if _call_method(obj, "set_weather_detail", [weather]):
		applied = true
	elif _try_set(obj, "weather_detail", weather):
		applied = true

	var view_distance := float(settings.get("view_distance", 100.0))
	if _call_method(obj, "set_view_distance", [view_distance]):
		applied = true
	elif _try_set(obj, "view_distance", view_distance):
		applied = true

	var render_scale := float(settings.get("render_scale", 1.0))
	if _call_method(obj, "set_render_scale", [render_scale]):
		applied = true
	elif _try_set(obj, "render_scale", render_scale):
		applied = true
	return applied

func _apply_globals() -> bool:
	Engine.max_fps = int(settings.get("target_fps", 0))
	if DisplayServer.has_feature(DisplayServer.FEATURE_SWAP_BUFFERS):
		DisplayServer.window_set_vsync_mode(_vsync_mode_value(str(settings.get("vsync_mode", "enabled"))))
	return true

static func _vsync_mode_value(mode: String) -> int:
	match mode:
		"disabled":
			return DisplayServer.VSYNC_DISABLED
		"adaptive":
			return DisplayServer.VSYNC_ADAPTIVE
		"mailbox":
			# The compatibility presentation path does not expose a mailbox swap
			# chain on every target, so enabled is the safe representative.
			return DisplayServer.VSYNC_ENABLED
		_:
			return DisplayServer.VSYNC_ENABLED
