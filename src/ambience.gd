extends Node
## Layered ambient audio: rain bed, wind, distant monsoon music.
## Volumes balance against dialogue (VO at unity). All loops are seamless.

signal lightning_flashed(is_close: bool)
signal thunder_cracked(is_close: bool)

var rain: AudioStreamPlayer
var wind: AudioStreamPlayer
var bgm: AudioStreamPlayer
var bgm_alt: AudioStreamPlayer
var _bgm_tween: Tween = null
var _thunder_delay := -1.0
var _pending_thunder := ""
var _pending_thunder_close := false
var _flash_pulse2 := -1.0
var thunder_player: AudioStreamPlayer
var lightning: DirectionalLight3D
var _enabled := true
var _next_thunder := 0.0
var _flash := 0.0
var _mood := "calm"
var mood_tracks := {
	"calm": ["res://assets/audio/bgm_calm.ogg", "res://assets/audio/bgm_calm2.ogg"],
	"tense": ["res://assets/audio/bgm_tense.ogg", "res://assets/audio/bgm_tense2.ogg"],
	"dread": ["res://assets/audio/bgm_main.ogg", "res://assets/audio/bgm_main2.ogg"],
	"temple": ["res://assets/audio/music_temple.ogg"],
	"school": ["res://assets/audio/music_school.ogg"],
	"pump": ["res://assets/audio/music_pump.ogg"],
	"market": ["res://assets/audio/music_market_night.ogg"],
	"chamber": ["res://assets/audio/music_chamber.ogg"],
	"dawn": ["res://assets/audio/music_ending_dawn.ogg"],
	"talang": ["res://assets/audio/music_talang.ogg"],
}
var _track_idx := 0
var _target_bgm_vol := -17.5
var _ducked := false
var whisper: AudioStreamPlayer = null
var positional: Dictionary = {}
var ambient_events := [
	["res://assets/audio/temple_bell.ogg", -14.0, 45.0, 90.0],
	["res://assets/audio/village_dogs.ogg", -17.0, 35.0, 80.0],
	["res://assets/audio/wood_creak.ogg", -16.0, 25.0, 60.0],
]
var event_clocks: Array = []

var _sfx_pool: Array[AudioStreamPlayer] = []
var _sfx3d_pool: Array[AudioStreamPlayer3D] = []
var _sfx_last_ms: Dictionary = {}
const SFX_POOL_CAP := 10
const SFX3D_POOL_CAP := 6

func _set_loop(st: AudioStream, on: bool) -> void:
	if st != null and "loop" in st:
		st.set("loop", on)

func _ensure_sfx_pool() -> void:
	while _sfx_pool.size() < SFX_POOL_CAP:
		var pl := AudioStreamPlayer.new()
		pl.bus = AudioMix.bus_name("SFX")
		add_child(pl)
		_sfx_pool.append(pl)

func _ensure_sfx3d_pool() -> void:
	while _sfx3d_pool.size() < SFX3D_POOL_CAP:
		var pl := AudioStreamPlayer3D.new()
		pl.bus = AudioMix.bus_name("SFX")
		pl.unit_size = 6.0
		pl.max_distance = 24.0
		add_child(pl)
		_sfx3d_pool.append(pl)

func play_sfx(path: String, vol_db: float = -8.0, pitch_jitter: float = 0.06, min_gap: float = 0.04) -> void:
	if not ResourceLoader.exists(path):
		return
	var now_ms := Time.get_ticks_msec()
	if min_gap > 0.0 and now_ms - int(_sfx_last_ms.get(path, -99999)) < int(min_gap * 1000.0):
		return
	_sfx_last_ms[path] = now_ms
	_ensure_sfx_pool()
	var pick: AudioStreamPlayer = _sfx_pool[0]
	for pl in _sfx_pool:
		if not pl.playing:
			pick = pl
			break
	var st: AudioStream = load(path)
	if st == null:
		return
	_set_loop(st, false)
	pick.stream = st
	pick.volume_db = vol_db
	pick.pitch_scale = randf_range(1.0 - pitch_jitter, 1.0 + pitch_jitter) if pitch_jitter > 0.0 else 1.0
	pick.play()

func play_sfx_3d(path: String, pos: Vector3, vol_db: float = -8.0, pitch_jitter: float = 0.05, max_dist: float = 24.0) -> void:
	if not ResourceLoader.exists(path):
		return
	_ensure_sfx3d_pool()
	var pick: AudioStreamPlayer3D = _sfx3d_pool[0]
	for pl in _sfx3d_pool:
		if not pl.playing:
			pick = pl
			break
	var st: AudioStream = load(path)
	if st == null:
		return
	_set_loop(st, false)
	pick.stream = st
	pick.volume_db = vol_db
	pick.max_distance = max_dist
	pick.pitch_scale = randf_range(1.0 - pitch_jitter, 1.0 + pitch_jitter) if pitch_jitter > 0.0 else 1.0
	pick.global_position = pos
	pick.play()

func add_positional(path: String, pos: Vector3, vol: float, host: Node) -> void:
	if not ResourceLoader.exists(path):
		return
	var pl := AudioStreamPlayer3D.new()
	var st: AudioStream = load(path)
	_set_loop(st, true)
	pl.stream = st
	pl.volume_db = vol
	pl.bus = AudioMix.bus_name("Ambience")
	pl.unit_size = 5.0
	pl.max_distance = 30.0
	pl.autoplay = false
	host.add_child(pl)
	pl.global_position = pos
	pl.play()
	positional[path] = pl

func play_event(path: String, vol: float = -8.0) -> void:
	play_sfx(path, vol, 0.04, 0.04)

func setup() -> void:
	rain = _loop("res://assets/audio/rain.ogg", -9.0)
	wind = _loop("res://assets/audio/wind.ogg", -15.0)
	_ensure_sfx_pool()
	_ensure_sfx3d_pool()
	bgm = AudioStreamPlayer.new()
	bgm.bus = AudioMix.bus_name("BGM")
	var start_bgm: AudioStream = load("res://assets/audio/bgm_main.ogg")
	_set_loop(start_bgm, false)
	bgm.stream = start_bgm
	bgm.volume_db = -17.5
	add_child(bgm)
	bgm.play()
	bgm.finished.connect(_rotate_track)
	bgm_alt = AudioStreamPlayer.new()
	bgm_alt.bus = AudioMix.bus_name("BGM")
	bgm_alt.volume_db = -60.0
	add_child(bgm_alt)
	bgm_alt.finished.connect(_rotate_track)
	thunder_player = AudioStreamPlayer.new()
	thunder_player.bus = AudioMix.bus_name("SFX")
	thunder_player.volume_db = -9.0
	add_child(thunder_player)
	lightning = DirectionalLight3D.new()
	lightning.light_color = Color("#cfd8ff")
	lightning.light_energy = 0.0
	lightning.rotation_degrees = Vector3(-55, -20, 0)
	lightning.shadow_enabled = false
	add_child(lightning)
	_next_thunder = randf_range(18.0, 40.0)
	for ev in ambient_events:
		event_clocks.append(randf_range(8.0, ev[3] * 0.5))

func _loop(path: String, vol: float) -> AudioStreamPlayer:
	var pl := AudioStreamPlayer.new()
	if ResourceLoader.exists(path):
		var st: AudioStream = load(path)
		_set_loop(st, true)
		pl.stream = st
	pl.volume_db = vol
	pl.bus = AudioMix.bus_name("Ambience")
	pl.autoplay = false
	add_child(pl)
	if pl.stream:
		pl.play()
	return pl

var rain_level := 0.45

func set_rain_intensity(f: float) -> void:
	rain_level = clampf(f, 0.0, 1.0)
	if rain: rain.volume_db = lerpf(-15.0, -6.5, rain_level)
	if wind: wind.volume_db = lerpf(-20.0, -11.0, rain_level)

func sting() -> void:
	play_sfx("res://assets/audio/scare_sting.ogg", -7.0, 0.03, 0.25)

func tick(dt: float) -> void:
	if thunder_player == null:
		return
	_next_thunder -= dt
	if _next_thunder <= 0.0:
		_next_thunder = randf_range(22.0, 50.0)
		var is_close := randf() < 0.35
		_pending_thunder_close = is_close
		_pending_thunder = "res://assets/audio/thunder_close.ogg" if is_close else "res://assets/audio/thunder_far.ogg"
		_thunder_delay = randf_range(0.35, 0.65) if is_close else randf_range(0.75, 1.25)
		_flash = 1.0
		_flash_pulse2 = 0.22
		emit_signal("lightning_flashed", is_close)
	if _thunder_delay > 0.0:
		_thunder_delay -= dt
		if _thunder_delay <= 0.0 and _pending_thunder != "" and ResourceLoader.exists(_pending_thunder):
			thunder_player.stream = load(_pending_thunder)
			thunder_player.play()
			thunder_cracked.emit(_pending_thunder_close)
			_pending_thunder = ""
	if _flash_pulse2 > 0.0:
		_flash_pulse2 -= dt
		if _flash_pulse2 <= 0.0:
			_flash = maxf(_flash, 0.72)
	if _flash > 0.0:
		_flash = maxf(0.0, _flash - dt * 3.4)
		var strobe := _flash * (0.65 + 0.35 * sin(Time.get_ticks_msec() * 0.11))
		lightning.light_energy = strobe * 2.0
	else:
		lightning.light_energy = 0.0

func tick_events(dt: float, listener_pos: Vector3 = Vector3.ZERO) -> void:
	# Suppress outdoor ambient events inside underground chambers
	if listener_pos.y < -1.2:
		return
	for i in ambient_events.size():
		if i >= event_clocks.size():
			break
		event_clocks[i] -= dt
		if event_clocks[i] <= 0.0:
			var ev = ambient_events[i]
			event_clocks[i] = randf_range(ev[2], ev[3])
			var path: String = str(ev[0])
			var vol: float = float(ev[1])
			var ev_pos := listener_pos
			if "temple_bell" in path:
				ev_pos = Vector3(8.8, 1.4, 43.2)
			else:
				var ang := randf() * TAU
				var dist := randf_range(9.0, 18.0) if "village_dogs" in path else randf_range(3.0, 7.5)
				ev_pos = listener_pos + Vector3(cos(ang) * dist, 1.0, sin(ang) * dist)
			play_sfx_3d(path, ev_pos, vol, 0.05, 36.0 if "temple_bell" in path else 26.0)

func _crossfade_to(track: String, vol: float, dur: float = 1.4, loop_single: bool = false) -> void:
	_target_bgm_vol = vol
	var goal_vol := -26.0 if _ducked else vol
	if bgm == null or not ResourceLoader.exists(track):
		return
	if bgm.stream != null and bgm.stream.resource_path == track:
		_set_loop(bgm.stream, loop_single)
		if not bgm.playing:
			bgm.play()
		bgm.volume_db = goal_vol
		return
	if bgm_alt == null:
		var s0: AudioStream = load(track)
		_set_loop(s0, loop_single)
		bgm.stream = s0
		bgm.volume_db = goal_vol
		bgm.play()
		return
	if _bgm_tween != null and _bgm_tween.is_valid():
		_bgm_tween.kill()
	# Swap roles: old track fades out on bgm_alt, new track fades in on bgm
	var old_player := bgm
	bgm = bgm_alt
	bgm_alt = old_player
	var st: AudioStream = load(track)
	_set_loop(st, loop_single)
	bgm.stream = st
	bgm.volume_db = -50.0
	bgm.play()
	_bgm_tween = create_tween().set_parallel(true)
	_bgm_tween.tween_property(bgm, "volume_db", goal_vol, dur).set_trans(Tween.TRANS_SINE)
	if bgm_alt.playing:
		_bgm_tween.tween_property(bgm_alt, "volume_db", -56.0, dur).set_trans(Tween.TRANS_SINE)
		_bgm_tween.chain().tween_callback(bgm_alt.stop)

func set_mood(mood: String) -> void:
	_mood = mood
	if bgm == null:
		return
	var vol := -16.5
	match mood:
		"tense":
			vol = -14.5
			set_rain_intensity(0.75)
			if whisper != null and whisper.playing:
				whisper.stop()
		"dread":
			vol = -13.5
			set_rain_intensity(1.0)
			if whisper == null:
				whisper = _loop("res://assets/audio/ghost_whisper.ogg", -19.0)
			elif not whisper.playing and whisper.stream != null:
				whisper.play()
		_:
			set_rain_intensity(0.45)
			if whisper != null and whisper.playing:
				whisper.stop()
	var variants2: Array = mood_tracks.get(mood, mood_tracks["calm"])
	var track: String = str(variants2[0])
	if not ResourceLoader.exists(track):
		track = str(mood_tracks["calm"][0])
	_track_idx = 0
	_crossfade_to(track, vol, 1.4, variants2.size() <= 1)

func _rotate_track() -> void:
	var variants: Array = mood_tracks.get(_mood, mood_tracks["calm"])
	if variants.size() <= 1:
		if bgm and bgm.stream:
			_set_loop(bgm.stream, true)
			bgm.play()
		return
	_track_idx = (_track_idx + 1) % variants.size()
	var next_track: String = str(variants[_track_idx])
	_crossfade_to(next_track, _target_bgm_vol, 1.6, false)

func duck_music(on: bool) -> void:
	_ducked = on
	if bgm: bgm.volume_db = -26.0 if on else _target_bgm_vol
