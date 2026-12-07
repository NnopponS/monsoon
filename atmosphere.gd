extends Node
signal heard(key: String)

var clips: Dictionary = {}
var ambience: AudioStreamPlayer
var music: AudioStreamPlayer
var effects: Array[AudioStreamPlayer] = []

func _ready() -> void:
	ambience = AudioStreamPlayer.new()
	music = AudioStreamPlayer.new()
	add_child(ambience)
	add_child(music)
	for i in range(5):
		var p := AudioStreamPlayer.new()
		add_child(p)
		effects.append(p)
	for key in ["score","rain","pulse","shadow","clue","open","dash","step-gravel0","end","deny","frog","switch","cassette","reveal"]:
		clips[key] = load("res://audio/%s.mp3" % key)
	if ResourceLoader.exists("res://audio/music-monsoon.mp3"):
		clips["monsoon"]=load("res://audio/music-monsoon.mp3")
	music.volume_db = -6.5 if clips.has("monsoon") else -20.0
	ambience.volume_db = -23.0

func bed(key: String) -> void:
	if DisplayServer.get_name() == "headless": return
	var asset: AudioStream = clips.get(key)
	if asset == null or ambience.stream == asset:
		return
	asset.loop = true
	ambience.stream = asset
	ambience.play()
	heard.emit(key)

func start() -> void:
	if DisplayServer.get_name() == "headless": return
	if not music.playing:
		var track: AudioStreamMP3 = clips.get("monsoon",clips["score"])
		track.loop = true
		music.stream = track
		music.play()
		heard.emit("score")
	bed("rain")

func cue(key: String, loudness: float = -10.0, pitch: float = 1.0) -> void:
	if DisplayServer.get_name() == "headless": return
	var p := effects[0]
	for item in effects:
		if not item.playing:
			p = item
			break
	p.stream = clips.get(key)
	if p.stream:
		p.volume_db = loudness
		p.pitch_scale = pitch
		p.play()
		heard.emit(key)
