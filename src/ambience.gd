extends Node
## Layered ambient audio: rain bed, wind, distant monsoon music.
## Volumes balance against dialogue (VO at unity). All loops are seamless.

var rain: AudioStreamPlayer
var wind: AudioStreamPlayer
var bgm: AudioStreamPlayer
var _enabled := true

func setup() -> void:
	rain = _loop("res://assets/audio/rain.ogg", -13.0)
	wind = _loop("res://assets/audio/wind.ogg", -20.0)
	bgm = _loop("res://assets/audio/bgm.ogg", -17.5)

func _loop(path: String, vol: float) -> AudioStreamPlayer:
	var pl := AudioStreamPlayer.new()
	if ResourceLoader.exists(path):
		pl.stream = load(path)
	pl.volume_db = vol
	pl.bus = "Master"
	pl.autoplay = false
	add_child(pl)
	if pl.stream:
		pl.play()
	return pl

func set_rain_intensity(f: float) -> void:
	# f in 0..1 — heavier storm phases raise the bed and gusts.
	if rain: rain.volume_db = lerpf(-24.0, -10.0, clampf(f, 0.0, 1.0))
	if wind: wind.volume_db = lerpf(-27.0, -15.0, clampf(f, 0.0, 1.0))

func duck_music(on: bool) -> void:
	# duck under cinematics/full-screen dialogue
	if bgm: bgm.volume_db = -26.0 if on else -17.5
