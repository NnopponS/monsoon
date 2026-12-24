extends Node
## Layered ambient audio: rain bed, wind, distant monsoon music.
## Volumes balance against dialogue (VO at unity). All loops are seamless.

var rain: AudioStreamPlayer
var wind: AudioStreamPlayer
var bgm: AudioStreamPlayer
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
var whisper: AudioStreamPlayer = null
var positional: Dictionary = {}
var ambient_events := [
	["res://assets/audio/temple_bell.ogg", -14.0, 45.0, 90.0],
	["res://assets/audio/village_dogs.ogg", -17.0, 35.0, 80.0],
	["res://assets/audio/wood_creak.ogg", -16.0, 25.0, 60.0],
]
var event_clocks: Array = []

func add_positional(path: String, pos: Vector3, vol: float, host: Node) -> void:
	if not ResourceLoader.exists(path):
		return
	var pl := AudioStreamPlayer3D.new()
	pl.stream = load(path)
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
	if not ResourceLoader.exists(path):
		return
	var pl := AudioStreamPlayer.new()
	pl.stream = load(path)
	pl.volume_db = vol
	pl.bus = AudioMix.bus_name("SFX")
	add_child(pl)
	pl.play()
	pl.finished.connect(pl.queue_free)

func setup() -> void:
	rain = _loop("res://assets/audio/rain.ogg", -9.0)
	wind = _loop("res://assets/audio/wind.ogg", -15.0)
	bgm = AudioStreamPlayer.new()
	bgm.bus = AudioMix.bus_name("BGM")
	bgm.stream = load("res://assets/audio/bgm_main.ogg")
	bgm.volume_db = -17.5
	add_child(bgm)
	bgm.play()
	bgm.finished.connect(_rotate_track)
	thunder_player = AudioStreamPlayer.new()
	thunder_player.bus = AudioMix.bus_name("SFX")
	thunder_player.volume_db = -9.0
	add_child(thunder_player)
	lightning = DirectionalLight3D.new()
	lightning.light_color = Color("#cfd8ff")
	lightning.light_energy = 0.0
	lightning.rotation_degrees = Vector3(-55, -20, 0)
	add_child(lightning)
	_next_thunder = randf_range(18.0, 40.0)
	for ev in ambient_events:
		event_clocks.append(randf_range(8.0, ev[3] * 0.5))

func _loop(path: String, vol: float) -> AudioStreamPlayer:
	var pl := AudioStreamPlayer.new()
	if ResourceLoader.exists(path):
		pl.stream = load(path)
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
	# f in 0..1 — heavier storm phases raise the bed and gusts.
	if rain: rain.volume_db = lerpf(-15.0, -6.5, clampf(f, 0.0, 1.0))
	if wind: wind.volume_db = lerpf(-20.0, -11.0, clampf(f, 0.0, 1.0))

func tick(dt: float) -> void:
	if thunder_player == null:
		return
	_next_thunder -= dt
	if _next_thunder <= 0.0:
		_next_thunder = randf_range(22.0, 55.0)
		var path := "res://assets/audio/thunder_far.ogg"
		if randf() < 0.35:
			path = "res://assets/audio/thunder_close.ogg"
		if ResourceLoader.exists(path):
			thunder_player.stream = load(path)
			thunder_player.play()
		# lightning leads the thunderclap slightly, like a real storm close by
		_flash = 1.0
	if _flash > 0.0:
		_flash = maxf(0.0, _flash - dt * 2.6)
		var strobe := _flash * (0.55 + 0.45 * sin(Time.get_ticks_msec() * 0.09))
		lightning.light_energy = strobe * 2.2
	else:
		lightning.light_energy = 0.0

func tick_events(dt: float) -> void:
	for i in ambient_events.size():
		if i >= event_clocks.size():
			break
		event_clocks[i] -= dt
		if event_clocks[i] <= 0.0:
			var ev = ambient_events[i]
			event_clocks[i] = randf_range(ev[2], ev[3])
			play_event(ev[0], ev[1])

func set_mood(mood: String) -> void:
	_mood = mood
	if bgm == null:
		return
	var track:="res://assets/audio/bgm_calm.ogg"
	var vol:=-16.5
	match mood:
		"tense":
			track="res://assets/audio/bgm_tense.ogg";vol=-14.5
			set_rain_intensity(0.75)
		"dread":
			track="res://assets/audio/bgm_main.ogg";vol=-13.5
			set_rain_intensity(1.0)
			if whisper == null:
				whisper = _loop("res://assets/audio/ghost_whisper.ogg", -19.0)
		_:
			set_rain_intensity(0.45)
			if whisper != null and whisper.playing:
				whisper.stop()
	var variants2: Array = mood_tracks.get(mood, mood_tracks["calm"])
	track = variants2[0]
	if not ResourceLoader.exists(track):
		track = mood_tracks["calm"][0]
	_track_idx = 0
	if ResourceLoader.exists(track) and (bgm.stream==null or bgm.stream.resource_path!=track):
		bgm.stream=load(track)
		bgm.play()
	bgm.volume_db=vol

func _rotate_track() -> void:
	var variants: Array = mood_tracks.get(_mood, mood_tracks["calm"])
	_track_idx = (_track_idx + 1) % variants.size()
	var next_track: String = variants[_track_idx]
	if ResourceLoader.exists(next_track):
		bgm.stream = load(next_track)
		bgm.play()

func duck_music(on: bool) -> void:
	# duck under cinematics/full-screen dialogue
	if bgm: bgm.volume_db = -26.0 if on else -17.5
