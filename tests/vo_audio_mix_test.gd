extends SceneTree
## Verifies dedicated 7-bus layout, 100% VO coverage (TH+EN), routing, and smooth ducking.
const DialogueDBScript = preload("res://src/dialogue_db.gd")
const AudioMixScript = preload("res://src/audio_mix.gd")

var checks: int = 0
var failures: PackedStringArray = PackedStringArray()

func ck(cond: bool, label: String) -> void:
	checks += 1
	if not cond:
		failures.append(label)
		printerr("FAIL: ", label)

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	# 1. Verify 7-bus broadcast layout
	var required_buses: Array[String] = ["Master", "BGM", "Ambience", "SFX", "VO", "VO_Radio", "VO_Ghost"]
	ck(AudioServer.get_bus_name(0) == "Master", "bus 0 is Master")
	for bname in required_buses:
		ck(AudioServer.get_bus_index(bname) >= 0, "bus exists: " + bname)
	var master_has_limiter: bool = false
	for i in AudioServer.get_bus_effect_count(0):
		if AudioServer.get_bus_effect(0, i) is AudioEffectLimiter:
			master_has_limiter = true
	ck(master_has_limiter, "Master bus has AudioEffectLimiter")
	var vo_idx: int = AudioServer.get_bus_index("VO")
	var vo_has_comp: bool = false
	if vo_idx >= 0:
		for i in AudioServer.get_bus_effect_count(vo_idx):
			if AudioServer.get_bus_effect(vo_idx, i) is AudioEffectCompressor:
				vo_has_comp = true
	ck(vo_has_comp, "VO bus has AudioEffectCompressor")

	# 2. Verify 100% TH+EN VO coverage against DialogueDB
	var db = DialogueDBScript.load_default()
	var line_count: int = db.line_count()
	ck(line_count >= 1182, "DialogueDB has >=1182 lines (got %d)" % line_count)
	var missing_th: int = 0
	var missing_en: int = 0
	for sid in db.scene_ids():
		for ln in db.get_lines(sid):
			var lid: String = str(ln["id"])
			if not ResourceLoader.exists("res://vo/th/%s.ogg" % lid):
				missing_th += 1
			if not ResourceLoader.exists("res://vo/en/%s.ogg" % lid):
				missing_en += 1
	ck(missing_th == 0, "all TH VO clips exist (missing %d)" % missing_th)
	ck(missing_en == 0, "all EN VO clips exist (missing %d)" % missing_en)

	# 3. Spot-load key previously missing, broken, and diegetic clips
	var spot_ids: Array[String] = [
		"SCN-P00-001", "SCN-P00-002", "SCN-P00-004", "SCN-P02-009",
		"SCN-P05-001", "SCN-M03-003", "SCN-A303-002", "C2A1-06-005",
		"C4A3-04-001", "C4A3-04-002", "C4A3-04-003",
		"C4A3-05-001", "C4A3-05-002", "C4A3-05-003", "C4A3-05-004", "C4A3-05-005",
	]
	for lid in spot_ids:
		for lang in ["th", "en"]:
			var path: String = "res://vo/%s/%s.ogg" % [lang, lid]
			var st = load(path)
			var ok_stream: bool = st is AudioStreamOggVorbis and st.get_length() >= 0.25
			ck(ok_stream, "valid stream >=0.25s: %s/%s" % [lang, lid])

	# 4. Verify diegetic bus routing map
	AudioMixScript.reload_routing()
	ck(AudioMixScript.vo_bus_for_line("SCN-P05-001") == &"VO_Radio", "radio routes to VO_Radio")
	ck(AudioMixScript.vo_bus_for_line("SCN-P00-002") == &"VO_Radio", "tape routes to VO_Radio")
	ck(AudioMixScript.vo_bus_for_line("SCN-M03-003") == &"VO_Ghost", "ghost routes to VO_Ghost")
	ck(AudioMixScript.vo_bus_for_line("SCN-P00-001") == &"VO", "clean routes to VO")

	# 5. Verify live main.tscn wiring & smooth ducking
	var packed: PackedScene = load("res://main.tscn")
	var g = packed.instantiate()
	root.add_child(g)
	for _i in 6:
		await process_frame
	ck(g.audio_mix != null, "main scene instantiated AudioMix")
	ck(g.ambience != null and g.ambience.bgm.bus == &"BGM", "bgm routes to BGM bus")
	ck(g.ambience != null and g.ambience.rain.bus == &"Ambience", "rain routes to Ambience bus")
	ck(g.horror != null and g.horror.ghost_voice.bus == &"VO_Ghost", "ghost_voice routes to VO_Ghost bus")
	ck(g.boatman_view != null and g.boatman_view.bell_strike.bus == &"SFX", "bell_strike routes to SFX bus")

	var bgm_idx: int = AudioServer.get_bus_index("BGM")
	var amb_idx: int = AudioServer.get_bus_index("Ambience")
	g.audio_mix.set_vo_playing(true)
	for _i in 10:
		g.audio_mix.tick(0.05)
	ck(AudioServer.get_bus_volume_db(bgm_idx) <= -5.0, "VO duck lowers BGM <= -5.0 dB (got %.2f)" % AudioServer.get_bus_volume_db(bgm_idx))
	ck(AudioServer.get_bus_volume_db(amb_idx) <= -4.0, "VO duck lowers Ambience <= -4.0 dB (got %.2f)" % AudioServer.get_bus_volume_db(amb_idx))
	g.audio_mix.set_vo_playing(false)
	g.audio_mix.set_canon_duck(false)
	for _i in 20:
		g.audio_mix.tick(0.05)
	ck(absf(AudioServer.get_bus_volume_db(bgm_idx)) < 0.05, "BGM duck recovers to ~0 dB (got %.2f)" % AudioServer.get_bus_volume_db(bgm_idx))
	ck(absf(AudioServer.get_bus_volume_db(amb_idx)) < 0.05, "Ambience duck recovers to ~0 dB (got %.2f)" % AudioServer.get_bus_volume_db(amb_idx))

	g.queue_free()
	await process_frame
	print("VO AUDIO MIX TEST: %d/%d passed (%d failed)." % [checks - failures.size(), checks, failures.size()])
	quit(1 if failures.size() > 0 else 0)
