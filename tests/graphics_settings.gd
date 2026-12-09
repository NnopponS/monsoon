extends SceneTree
# Graphics preset verification: schema purity, conservative platform defaults,
# clamping/migration, snapshot round-trips, compatibility-safe API choices,
# adaptive scale decisions, and tolerant runtime application.

const GS = preload("res://src/systems/graphics_settings.gd")

var failures := 0
var checks := 0

class QualityProbe:
	extends RefCounted
	var detail_density := -1.0
	var weather_detail := -1.0
	var view_distance := -1.0
	var render_scale := -1.0
	var received := {}
	func apply_graphics_settings(data: Dictionary) -> void:
		received = data.duplicate(true)

func check(condition: bool, label: String) -> void:
	checks += 1
	if condition:
		print("ok: ", label)
	else:
		failures += 1
		print("FAIL: ", label)

func check_close(actual: float, expected: float, label: String, epsilon: float = 0.001) -> void:
	check(absf(actual - expected) <= epsilon, label + " (expected " + str(expected) + ", got " + str(actual) + ")")

func pure_variant(value: Variant) -> bool:
	if value is Dictionary:
		for key: Variant in value:
			if not pure_variant(key) or not pure_variant(value[key]):
				return false
		return true
	if value is Array:
		for item: Variant in value:
			if not pure_variant(item):
				return false
		return true
	return typeof(value) in [TYPE_NIL, TYPE_BOOL, TYPE_INT, TYPE_FLOAT, TYPE_STRING, TYPE_STRING_NAME]

func same_settings(a: Dictionary, b: Dictionary) -> bool:
	for key: String in GS.FIELD_NAMES:
		if a.get(key, null) != b.get(key, null):
			return false
	return true

func adaptive_runtime(smoothing: float = 0.0, scale: float = 0.8) -> RefCounted:
	return GS.new(GS.validate({
		"preset": "adaptive",
		"resolution_scale": scale,
		"render_scale": scale,
		"adaptive_min_scale": 0.5,
		"adaptive_max_scale": 1.0,
		"adaptive_smoothing": smoothing,
		"target_fps": 60,
	}, "adaptive"))

func test_preset_defaults() -> void:
	for preset_name: String in ["low", "balanced", "high", "adaptive"]:
		check(GS.PRESETS.has(preset_name), "preset exists: " + preset_name)
		var preset: Dictionary = GS.PRESETS[preset_name]
		var missing: Array = []
		for field: String in GS.FIELD_NAMES:
			if not preset.has(field):
				missing.append(field)
		check(missing.is_empty(), "preset " + preset_name + " exposes the complete schema: " + str(missing))
		check(pure_variant(preset), "preset " + preset_name + " is pure serializable data")
		check_close(float(preset["render_scale"]), float(preset["resolution_scale"]), "preset " + preset_name + " starts at its configured scale")
		check(float(preset["adaptive_min_scale"]) <= float(preset["render_scale"]) and float(preset["render_scale"]) <= float(preset["adaptive_max_scale"]), "preset " + preset_name + " scale starts inside adaptive bounds")

	check(GS.PRESET_LOW["preset"] == "low" and GS.PRESET_BALANCED["preset"] == "balanced" and GS.PRESET_HIGH["preset"] == "high" and GS.PRESET_ADAPTIVE["preset"] == "adaptive", "named preset constants are exposed")
	check(GS.LOW == GS.PRESET_LOW and GS.BALANCED == GS.PRESET_BALANCED and GS.HIGH == GS.PRESET_HIGH and GS.ADAPTIVE == GS.PRESET_ADAPTIVE, "uppercase preset aliases match canonical preset tables")
	check(float(GS.PRESET_LOW["render_scale"]) < float(GS.PRESET_BALANCED["render_scale"]) and float(GS.PRESET_BALANCED["render_scale"]) < float(GS.PRESET_HIGH["render_scale"]), "resolution scale quality ordering is low < balanced < high")
	check(float(GS.PRESET_LOW["view_distance"]) < float(GS.PRESET_BALANCED["view_distance"]) and float(GS.PRESET_BALANCED["view_distance"]) < float(GS.PRESET_HIGH["view_distance"]), "view distance quality ordering is low < balanced < high")
	check(str(GS.PRESET_LOW["shadow_quality"]) == "off" and str(GS.PRESET_HIGH["shadow_quality"]) == "high" and str(GS.PRESET_ADAPTIVE["shadow_quality"]) == "medium", "shadow quality presets cover off, medium, and high")
	check(int(GS.PRESET_LOW["msaa"]) == 0 and int(GS.PRESET_HIGH["msaa"]) == 4, "MSAA preset values use conservative sample counts")

func test_platform_defaults() -> void:
	for hint: String in ["web", "mobile", "android", "ios"]:
		check(GS.default_preset_for_platform(hint) == "low", "conservative default preset for " + hint)
		var settings: Dictionary = GS.default_settings_for_platform(hint)
		check(float(settings["render_scale"]) <= 0.65, "conservative render scale for " + hint)
		check(str(settings["shadow_quality"]) in ["off", "low"], "conservative shadows for " + hint)
		check(int(settings["target_fps"]) <= 30, "conservative frame-rate cap for " + hint)
		check(int(settings["msaa"]) == 0, "MSAA disabled by default for " + hint)
	for hint: String in ["desktop", "windows", "linux", "macos"]:
		check(GS.default_preset_for_platform(hint) == "balanced", "desktop-class default preset for " + hint)
	check(GS.platform_key("browser") == "web" and GS.platform_key("tablet") == "mobile", "platform aliases resolve to conservative families")
	var automatic: RefCounted = GS.new()
	check(same_settings(GS.default_settings_for_platform(), automatic.get_settings()), "zero-argument runtime uses the detected platform default")

func test_validation_and_clamping() -> void:
	var clamped: Dictionary = GS.validate({
		"preset": "high",
		"render_scale": 99.0,
		"resolution_scale": -8.0,
		"shadow_quality": 9,
		"shadow_distance": -10.0,
		"view_distance": 10000.0,
		"detail_density": 7.0,
		"weather_detail": -2.0,
		"texture_filtering": "trilinear",
		"msaa": 99,
		"vsync_mode": "off",
		"target_fps": 999,
		"adaptive_min_scale": 0.9,
		"adaptive_max_scale": 0.4,
		"adaptive_smoothing": 99.0,
	}, "high")
	check_close(float(clamped["resolution_scale"]), GS.SCALE_MIN, "resolution scale clamps to minimum")
	check_close(float(clamped["render_scale"]), GS.SCALE_MIN, "fixed preset render scale follows clamped resolution scale")
	check(str(clamped["shadow_quality"]) == "high", "numeric shadow quality is clamped to a valid level")
	check_close(float(clamped["shadow_distance"]), GS.SHADOW_DISTANCE_MIN, "shadow distance clamps to minimum")
	check_close(float(clamped["view_distance"]), GS.VIEW_DISTANCE_MAX, "view distance clamps to maximum")
	check_close(float(clamped["detail_density"]), 1.0, "detail density clamps high")
	check_close(float(clamped["weather_detail"]), 0.0, "weather detail clamps low")
	check(str(clamped["texture_filtering"]) == "linear_mipmap", "trilinear alias canonicalizes to linear mipmaps")
	check(int(clamped["msaa"]) == 8, "MSAA clamps to supported sample count")
	check(str(clamped["vsync_mode"]) == "disabled", "vsync off alias canonicalizes")
	check(int(clamped["target_fps"]) == GS.TARGET_FPS_MAX, "target FPS clamps high")
	check_close(float(clamped["adaptive_min_scale"]), 0.4, "inverted adaptive bounds reorder minimum")
	check_close(float(clamped["adaptive_max_scale"]), 0.9, "inverted adaptive bounds reorder maximum")
	check_close(float(clamped["adaptive_smoothing"]), 0.95, "adaptive smoothing clamps high")

	var fallback: Dictionary = GS.validate({"preset": "not-a-preset", "shadow_quality": "nonsense", "texture_filtering": "nonsense", "vsync_mode": "nonsense"}, "low")
	check(str(fallback["preset"]) == "low", "unknown preset falls back explicitly")
	check(str(fallback["shadow_quality"]) == str(GS.PRESET_LOW["shadow_quality"]), "invalid shadow quality falls back to preset value")
	check(str(fallback["texture_filtering"]) == str(GS.PRESET_LOW["texture_filtering"]), "invalid texture filtering falls back to preset value")
	check(str(fallback["vsync_mode"]) == str(GS.PRESET_LOW["vsync_mode"]), "invalid vsync mode falls back to preset value")
	check(int(GS.validate({"preset": "balanced", "msaa": 3}, "balanced")["msaa"]) == 2, "MSAA quantizes conservatively")

	var adaptive: Dictionary = GS.validate({"preset": "adaptive", "resolution_scale": 0.8, "render_scale": 0.1, "adaptive_min_scale": 0.6, "adaptive_max_scale": 0.9}, "adaptive")
	check_close(float(adaptive["resolution_scale"]), 0.8, "adaptive baseline scale is preserved inside bounds")
	check_close(float(adaptive["render_scale"]), 0.6, "adaptive runtime scale clamps to minimum bound")

func test_migration() -> void:
	check(str(GS.migrate_legacy_enhanced(true)["preset"]) == "balanced", "legacy enhanced=true migrates to balanced detail")
	check(str(GS.migrate_legacy_enhanced(false)["preset"]) == "low", "legacy enhanced=false migrates to low detail")
	check(str(GS.migrate_legacy_config({"enhanced": true})["preset"]) == "balanced", "flat legacy boolean migrates")
	check(str(GS.migrate_legacy_config({"display": {"enhanced": false}})["preset"]) == "low", "nested display legacy boolean migrates")
	check(str(GS.restore_snapshot({"schema_version": 0, "settings": {"enhanced": true}})["preset"]) == "balanced", "wrapped legacy boolean snapshot migrates")
	var merged: Dictionary = GS.migrate_legacy_config({"enhanced": true, "resolution_scale": 0.7}, "desktop")
	check(str(merged["preset"]) == "balanced", "legacy boolean supplies fallback preset when modern fields exist")
	check_close(float(merged["resolution_scale"]), 0.7, "recognized modern field survives legacy migration")
	var modern: Dictionary = GS.migrate_legacy_config({"preset": "high", "resolution_scale": 0.8}, "desktop")
	check(str(modern["preset"]) == "high", "modern preset passes through migration helper")
	check_close(float(modern["resolution_scale"]), 0.8, "modern values pass through migration helper")

func test_snapshot_roundtrip() -> void:
	var custom: Dictionary = GS.validate({
		"preset": "adaptive",
		"resolution_scale": 0.8,
		"render_scale": 0.72,
		"shadow_distance": 64.0,
		"view_distance": 144.0,
		"detail_density": 0.61,
		"weather_detail": 0.57,
		"target_fps": 50,
	}, "adaptive")
	var packed: Dictionary = GS.build_snapshot(custom)
	check(int(packed.get("schema_version", 0)) == GS.SCHEMA_VERSION, "snapshot carries schema version")
	var restored: Dictionary = GS.restore_snapshot(packed)
	check(same_settings(custom, restored), "nested snapshot round-trips every settings field")
	packed["settings"]["render_scale"] = 0.2
	check_close(float(custom["render_scale"]), 0.72, "snapshot mutation does not mutate source settings")

	var flat: Dictionary = GS.flatten_for_config(custom)
	check(int(flat.get("schema_version", 0)) == GS.SCHEMA_VERSION, "flat persistence dictionary carries schema version")
	check(same_settings(custom, GS.restore_snapshot(flat)), "flat persistence dictionary round-trips")

	var runtime: RefCounted = GS.new(custom)
	var instance_snapshot: Dictionary = runtime.snapshot()
	var copy: RefCounted = GS.new("low")
	copy.restore_from_snapshot(instance_snapshot)
	check(same_settings(custom, copy.get_settings()), "runtime instance snapshot restores into another instance")

func test_compatibility_surface() -> void:
	var source := FileAccess.get_file_as_string("res://src/systems/graphics_settings.gd")
	check(not source.is_empty(), "graphics settings source is readable for API audit")
	var lowered := source.to_lower()
	var banned := [
		"renderingdevice",
		"rendering_server",
		"thread",
		"forward+",
		"msaa_2d",
		"use_taa",
		"sdfgi",
		"ssao",
		"ssil",
		"volumetric_fog",
		"light_angular_distance",
		"scaling_3d_mode_fsr2",
		"fsr2",
	]
	for token: String in banned:
		check(not token in lowered, "compatibility audit excludes " + token)

func test_adaptive_feedback() -> void:
	var runtime: RefCounted = adaptive_runtime(0.0, 0.8)
	var down: Dictionary = runtime.adaptive_feedback(33.4)
	check(bool(down["accepted"]), "adaptive accepts a measured slow frame")
	check(bool(down["active"]), "adaptive preset activates feedback")
	check(str(down["action"]) == "down" and int(down["direction"]) == -1, "slow frame lowers scale")
	check(float(down["render_scale"]) < 0.8, "slow frame decreases effective render scale")
	check(bool(down["changed"]), "slow frame reports a scale change")

	var scale_after_down := float(down["render_scale"])
	var up: Dictionary = runtime.adaptive_feedback(5.0)
	check(str(up["action"]) == "up" and int(up["direction"]) == 1, "fast frame raises scale")
	check(float(up["render_scale"]) > scale_after_down, "fast frame increases effective render scale")

	var steady: RefCounted = adaptive_runtime(0.0, 0.8)
	var hold: Dictionary = steady.adaptive_feedback(16.7)
	check(str(hold["action"]) == "hold" and str(hold["reason"]) == "within_budget", "frame time inside hysteresis holds scale")
	check_close(float(hold["render_scale"]), 0.8, "hysteresis leaves scale unchanged")

	var invalid: Dictionary = steady.adaptive_feedback("not-a-number")
	check(not bool(invalid["accepted"]) and str(invalid["reason"]) == "invalid_frame_time", "invalid frame time is rejected without a scale decision")

	var smoothed: RefCounted = adaptive_runtime(0.5, 0.8)
	smoothed.adaptive_feedback(10.0)
	var second: Dictionary = smoothed.adaptive_feedback(30.0)
	check_close(float(second["smoothed_frame_ms"]), 20.0, "adaptive smoothing blends measured frame times", 0.01)

	var ceiling: RefCounted = adaptive_runtime(0.0, 0.96)
	var ceiling_feedback := {}
	for i in 4:
		ceiling_feedback = ceiling.adaptive_feedback(2.0)
	check(float(ceiling_feedback["render_scale"]) <= 1.0 and str(ceiling_feedback["reason"]) == "at_maximum", "adaptive scale never exceeds maximum")

	var floor_runtime: RefCounted = adaptive_runtime(0.0, 0.65)
	var floor_feedback := {}
	for i in 4:
		floor_feedback = floor_runtime.adaptive_feedback(100.0)
	check(float(floor_feedback["render_scale"]) >= 0.5 and str(floor_feedback["reason"]) == "at_minimum", "adaptive scale never drops below minimum")

	var fixed: RefCounted = GS.new({"preset": "low"})
	var inactive: Dictionary = fixed.adaptive_feedback(99.0)
	check(bool(inactive["accepted"]) and not bool(inactive["active"]) and str(inactive["reason"]) == "inactive", "non-adaptive preset reports inactive feedback")
	check_close(float(inactive["render_scale"]), 0.65, "non-adaptive feedback leaves fixed scale unchanged")

func test_runtime_application() -> void:
	var runtime: RefCounted = GS.new({"preset": "high"})
	var environment_node := WorldEnvironment.new()
	environment_node.environment = Environment.new()
	var light := DirectionalLight3D.new()
	var camera := Camera3D.new()
	var geometry := MeshInstance3D.new()
	var material := StandardMaterial3D.new()
	var probe := QualityProbe.new()

	var report: Dictionary = runtime.apply_to(root, environment_node, light, {
		"camera": camera,
		"detail_nodes": [geometry],
		"materials": [material],
		"quality_targets": [probe],
	})
	check(bool(report["viewport"]), "application reports root viewport")
	check(bool(report["world_environment"]), "application reports WorldEnvironment")
	check(bool(report["directional_light"]), "application reports DirectionalLight")
	check(bool(report["globals"]), "application reports global frame-rate state")
	check(int(report["detail_targets"]) == 1 and int(report["materials"]) == 1 and int(report["quality_targets"]) == 1, "application reports optional generic targets")
	check_close(root.scaling_3d_scale, 1.0, "root viewport receives high render scale")
	check(root.msaa_3d == Viewport.MSAA_4X, "root viewport receives high MSAA mode")
	check(light.shadow_enabled, "high preset enables directional shadows")
	check(light.directional_shadow_mode == DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS, "high preset selects highest directional shadow mode")
	check_close(light.directional_shadow_max_distance, 130.0, "directional shadow distance applies")
	check(environment_node.environment.glow_enabled, "high preset enables compatibility glow")
	check_close(camera.far, 260.0, "camera far plane receives view distance")
	check_close(geometry.visibility_range_end, 260.0, "detail geometry receives visibility range")
	check(material.texture_filter == 5, "material receives anisotropic linear filtering")
	check_close(probe.detail_density, 1.0, "generic target receives detail density")
	check_close(probe.weather_detail, 1.0, "generic target receives weather detail")
	check_close(probe.view_distance, 260.0, "generic target receives view distance")
	check(not probe.received.is_empty() and str(probe.received.get("preset", "")) == "high", "generic target receives complete settings dictionary")
	check(Engine.max_fps == 60, "target FPS applies to Engine.max_fps")

	var low_runtime: RefCounted = GS.new({"preset": "low"})
	var low_report: Dictionary = low_runtime.apply_to(null, environment_node, light, {"apply_globals": false})
	check(not bool(low_report["viewport"]), "missing viewport is tolerated and reported")
	check(not light.shadow_enabled, "low preset disables directional shadows")
	check(not environment_node.environment.glow_enabled, "low preset disables compatibility glow")
	var missing: Dictionary = low_runtime.apply({"viewport": 42, "world_environment": null, "directional_light": "missing", "apply_globals": false})
	check(not bool(missing["viewport"]) and not bool(missing["world_environment"]) and not bool(missing["directional_light"]), "missing or wrong-shaped nodes are tolerated without application")

	environment_node.free()
	light.free()
	camera.free()
	geometry.free()

func _initialize() -> void:
	test_preset_defaults()
	test_platform_defaults()
	test_validation_and_clamping()
	test_migration()
	test_snapshot_roundtrip()
	test_compatibility_surface()
	test_adaptive_feedback()
	test_runtime_application()
	print("GRAPHICS SETTINGS CHECKS done, checks: ", checks, ", failures: ", failures)
	quit(failures)
