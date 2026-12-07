extends Node
## MONSOON sound direction: crossfaded field recordings and recorded foley.
## No synthesized effects or voice lines in this runtime.
signal heard(key: String)

const BED_LEVELS := {"rain":-19.0,"rain_eave":-15.5,"canal":-18.5}
const FIELD_KEYS := ["rain","rain_eave","canal","cassette","switch","clue","open","reveal","dash","pulse","shadow","end","deny","boss_ring","boss_rush","boss_breath","step_stone0","step_stone1","step_stone2","step_wood0","step_wood1","step_wood2","step_mud0","step_mud1","step_mud2"]
const ESSENTIAL := ["boss_ring","boss_rush","boss_breath","cassette","switch","pulse"]
var clips: Dictionary = {}
var ambience: AudioStreamPlayer
var tail: AudioStreamPlayer
var music: AudioStreamPlayer
var effects: Array[AudioStreamPlayer] = []
var spatial: Array[AudioStreamPlayer3D] = []
var rng := RandomNumberGenerator.new()
var mix: Tween
var music_mix: Tween
var bed_name := ""
var current_mood := ""
var last_step := -1
var warned:Dictionary = {}

func _ready() -> void:
	rng.randomize()
	ambience = AudioStreamPlayer.new()
	tail = AudioStreamPlayer.new()
	music = AudioStreamPlayer.new()
	add_child(ambience)
	add_child(tail)
	add_child(music)
	for i in 6:
		var p := AudioStreamPlayer.new()
		add_child(p)
		effects.append(p)
	for i in 3:
		var p := AudioStreamPlayer3D.new()
		p.unit_size=5.0
		p.max_distance=29.0
		p.attenuation_filter_cutoff_hz=4800.0
		add_child(p)
		spatial.append(p)
	for key:String in FIELD_KEYS:
		var file:="res://audio/field/%s.ogg"%key
		if ResourceLoader.exists(file): clips[key]=load(file)
	if ResourceLoader.exists("res://audio/music-monsoon.mp3"):
		clips["monsoon"]=load("res://audio/music-monsoon.mp3")
	music.volume_db = -10.5

func bed(key: String) -> void:
	if DisplayServer.get_name()=="headless": return
	var scene := String({"frog":"canal"}.get(key,key))
	var asset: AudioStream=clips.get(scene)
	if asset==null or bed_name==scene: return
	if mix and mix.is_valid(): mix.kill()
	var previous:=ambience
	ambience=tail
	tail=previous
	ambience.stop()
	ambience.stream=asset
	if asset is AudioStreamOggVorbis: asset.loop=true
	ambience.volume_db=-52.0
	ambience.play()
	bed_name=scene
	mix=create_tween()
	var new_amp:=db_to_linear(float(BED_LEVELS.get(scene,-20.0)))
	var old_amp:=db_to_linear(tail.volume_db)
	var front:=ambience
	var previous_voice:=tail
	mix.tween_method(func(t:float):
		front.volume_db=linear_to_db(maxf(.002,new_amp*sin(t*PI*.5)))
		previous_voice.volume_db=linear_to_db(maxf(.002,old_amp*cos(t*PI*.5))),0.0,1.0,.82)
	mix.tween_callback(previous_voice.stop)
	heard.emit(scene)

func set_mood(mode:String) -> void:
	if mode==current_mood or not is_instance_valid(music):return
	current_mood=mode
	if music_mix and music_mix.is_valid():music_mix.kill()
	var gain:float=float({"quiet":-32.0,"combat":-14.5,"play":-10.5}.get(mode,-10.5))
	music_mix=create_tween()
	music_mix.tween_property(music,"volume_db",gain,.38 if mode=="quiet" else 1.12).set_trans(Tween.TRANS_SINE)

func start() -> void:
	if DisplayServer.get_name()=="headless":return
	if not music.playing and clips.has("monsoon"):
		var track: AudioStreamMP3=clips["monsoon"]
		track.loop=true
		music.stream=track
		music.play()
		heard.emit("score")
	bed("rain")

func footstep(surface:String) -> void:
	var i:=rng.randi_range(0,2)
	if i==last_step:i=posmod(i+1,3)
	last_step=i
	_play("step_"+surface+str(i),-18.0,rng.randf_range(.95,1.045),"step_"+surface)

func cue(key: String, loudness: float = -10.0, pitch: float = 1.0) -> void:
	_play(key,loudness,pitch,key)

func _play(key:String,gain:float,pitch:float,caption:String) -> void:
	if DisplayServer.get_name()=="headless":return
	var clip:AudioStream=clips.get(key)
	if clip==null:return
	var high:=ESSENTIAL.has(key)
	var min_index:=0 if high else 2
	var voice:AudioStreamPlayer
	for i in range(min_index,effects.size()):
		if not effects[i].playing:voice=effects[i];break
	if voice==null:
		if not high:return
		voice=effects[0]
		voice.stop()
	voice.stream=clip
	voice.volume_db=clampf(gain,-45.,-6.)
	voice.pitch_scale=clampf(pitch,.7,1.45)
	voice.play()
	heard.emit(caption)

func directional(key:String,at:Vector3,volume:float=-10.0) -> void:
	if DisplayServer.get_name()=="headless" or not at.is_finite():return
	var clip:AudioStream=clips.get(key)
	if clip==null:return
	var now:=Time.get_ticks_msec()
	if now-int(warned.get(key,-30000))<160:return
	warned[key]=now
	for voice in spatial:
		if voice.playing:continue
		voice.global_position=at
		voice.stream=clip
		voice.volume_db=clampf(volume,-35.,-6.)
		voice.play()
		heard.emit(key)
		return
