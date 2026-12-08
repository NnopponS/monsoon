extends Node
## MONSOON sound direction: crossfaded field recordings and recorded foley.
## Real weather and exterior foley; two offline Bfxr kit cues, no runtime synthesizer or speech.
signal heard(key: String)

const BED_LEVELS := {"rain":-22.0,"rain_eave":-21.5,"canal":-20.0}
const KIT_KEYS := ["gear_select","cell_seated"]
const ENCOUNTER_KEYS := ["signal_cast","signal_hit","threat_scrape"]
const WEATHER_BUS := &"MonsoonWeather"
const MUSIC_BUS := &"MonsoonScore"
const FOCUS_WEATHER_DB := -9.0
const FOCUS_MUSIC_DB := -5.5
const FIELD_KEYS := ["rain","rain_eave","canal","cassette","switch","clue","open","reveal","dash","pulse","shadow","end","deny","boss_ring","boss_rush","boss_breath","step_stone0","step_stone1","step_stone2","step_wood0","step_wood1","step_wood2","step_mud0","step_mud1","step_mud2","ui_hover","ui_confirm","ui_back"]
const SCORE_FILE := {"explore":"res://audio/scorepack/explore.ogg","tension":"res://audio/scorepack/tension.ogg","boss":"res://audio/scorepack/boss.ogg","ending":"res://audio/scorepack/ending.ogg"}
const TRACK_FOR := {"play":"monsoon","explore":"explore","combat":"tension","boss":"boss","ending":"ending"}
const SCORE_DB := {"play":-10.5,"explore":-12.0,"combat":-15.5,"boss":-13.0,"ending":-15.0}
const ESSENTIAL := ["boss_ring","boss_rush","boss_breath","cassette","switch","pulse"]
var clips: Dictionary = {}
var CLIP_FILE := {}
var _warm_order: Array = []

func _register_clip_files()->void:
	if not CLIP_FILE.is_empty(): return
	for key:String in FIELD_KEYS:
		CLIP_FILE[key]="res://audio/field/%s.ogg"%key
	for key:String in KIT_KEYS:
		CLIP_FILE[key]="res://audio/kit/%s.wav"%key
	for key:String in ENCOUNTER_KEYS:
		CLIP_FILE[key]="res://audio/encounter/%s.wav"%key
	CLIP_FILE["monsoon"]="res://audio/music-monsoon.mp3"

func _clip(key:String)->AudioStream:
	if clips.has(key): return clips[key]
	var file:String=CLIP_FILE.get(key,"")
	if file.is_empty() or not ResourceLoader.exists(file): return null
	var stream:AudioStream=load(file)
	if stream!=null: clips[key]=stream
	return stream

# Warms one not-yet-decoded clip per call; boot drives this across frames so
# the title never waits for audio. Returns true while work remains.
func warm_next()->bool:
	if DisplayServer.get_name()=="headless": return false
	if _warm_order.is_empty():
		# Hot cues first so early footsteps/pulses never hit the lazy path.
		_warm_order=ESSENTIAL.duplicate()
		for key:String in CLIP_FILE:
			if not _warm_order.has(key): _warm_order.append(key)
	while not _warm_order.is_empty():
		var key:String=_warm_order.pop_front()
		if clips.has(key) or not CLIP_FILE.has(key): continue
		_clip(key)
		return true
	return false

var ambience: AudioStreamPlayer
var tail: AudioStreamPlayer
var music:AudioStreamPlayer
var music_tail:AudioStreamPlayer
var score_mix:Tween
var score_key:=""
var score_stage:=""
var effects: Array[AudioStreamPlayer] = []
var spatial: Array[AudioStreamPlayer3D] = []
var rng := RandomNumberGenerator.new()
var listening_focus := false
var focus_mix: Tween
var mix: Tween
var music_mix: Tween
var bed_name := ""
var current_mood := ""
var last_step := -1
var warned:Dictionary = {}

# Focus gain is separate from crossfades so stepping through a doorway while
# reading a clue never restores rain over the clue or alters transient foley.
func _bus(name_key:StringName)->int:
	var idx:=AudioServer.get_bus_index(name_key)
	if idx<0:
		# Grow the layout without inserting at -1: Godot Web 4.7.2 can
		# reorder its sample buses on insertion and disconnect the master output.
		AudioServer.set_bus_count(AudioServer.bus_count+1)
		idx=AudioServer.bus_count-1
		AudioServer.set_bus_name(idx,name_key)
		AudioServer.set_bus_send(idx,&"Master")
	return idx

func set_listening_focus(active:bool)->void:
	if listening_focus==active:return
	listening_focus=active
	var weather:=_bus(WEATHER_BUS)
	var score:=_bus(MUSIC_BUS)
	if focus_mix and focus_mix.is_valid():focus_mix.kill()
	var from_w:=AudioServer.get_bus_volume_db(weather)
	var from_s:=AudioServer.get_bus_volume_db(score)
	var to_w:=FOCUS_WEATHER_DB if active else 0.0
	var to_s:=FOCUS_MUSIC_DB if active else 0.0
	focus_mix=create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	focus_mix.tween_method(func(t:float):
		AudioServer.set_bus_volume_db(weather,lerpf(from_w,to_w,t))
		AudioServer.set_bus_volume_db(score,lerpf(from_s,to_s,t)),0.0,1.0,.38 if active else .88)

func _ready() -> void:
	rng.randomize()
	ambience = AudioStreamPlayer.new()
	tail = AudioStreamPlayer.new()
	music = AudioStreamPlayer.new()
	music_tail=AudioStreamPlayer.new()
	AudioServer.set_bus_volume_db(_bus(WEATHER_BUS),0.0)
	AudioServer.set_bus_volume_db(_bus(MUSIC_BUS),0.0)
	ambience.bus=WEATHER_BUS
	tail.bus=WEATHER_BUS
	music.bus=MUSIC_BUS
	music_tail.bus=MUSIC_BUS
	add_child(ambience)
	add_child(tail)
	add_child(music)
	add_child(music_tail)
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
	_register_clip_files()
	var eager:=ESSENTIAL.duplicate()
	for key:String in ["rain","rain_eave","canal","monsoon"]:
		if not eager.has(key): eager.append(key)
	for key:String in eager: _clip(key)
	if DisplayServer.get_name()=="headless":
		for key:String in CLIP_FILE: _clip(key)
	music.volume_db = -10.5

func _can_mix()->bool:
	return DisplayServer.get_name()!="headless"

func bed(key: String) -> void:
	if not _can_mix(): return
	var scene := String({"frog":"canal"}.get(key,key))
	var asset: AudioStream=_clip(scene)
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

static func key_for_mood(mode:String)->String:
	return TRACK_FOR.get(mode,"")

static func field_mood(seconds:float,restored:int)->String:
	# Long enough to hear a complete cue; a finished chapter also changes color.
	return "play" if posmod(floori(maxf(seconds,0.)/85.)+restored,2)==0 else "explore"

func _score_asset(key:String)->AudioStream:
	if not clips.has(key) and SCORE_FILE.has(key) and ResourceLoader.exists(SCORE_FILE[key]):
		clips[key]=load(SCORE_FILE[key])
	elif not clips.has(key) and CLIP_FILE.has(key):
		_clip(key)
	return clips.get(key)

func set_mood(mode:String) -> void:
	if mode==current_mood or not is_instance_valid(music):return
	current_mood=mode
	if not _can_mix():return
	var key:=key_for_mood(mode)
	if key.is_empty():
		# The private tape is intentionally not a fifth music loop.
		if score_mix and score_mix.is_valid():score_mix.kill()
		if music_mix and music_mix.is_valid():music_mix.kill()
		music_mix=create_tween().set_parallel()
		music_mix.tween_property(music,"volume_db",-75.0,.34)
		music_mix.tween_property(music_tail,"volume_db",-75.0,.34)
		music_mix.chain().tween_callback(music_tail.stop)
		return
	var selected:=_score_asset(key)
	if selected==null:
		key="monsoon"
		selected=_score_asset(key)
	if selected==null:return
	if music_mix and music_mix.is_valid():music_mix.kill()
	if score_mix and score_mix.is_valid():score_mix.kill()
	var target_db: float=float(SCORE_DB.get(mode,-12.0))
	if key==score_key and (music.playing or mode=="ending"):
		music_mix=create_tween()
		music_mix.tween_property(music,"volume_db",target_db,.82)
		music_tail.stop()
		return
	var old:=music
	music=music_tail
	music_tail=old
	music.stop()
	music.stream=selected
	if selected is AudioStreamOggVorbis or selected is AudioStreamMP3: selected.loop=mode!="ending"
	music.volume_db=-55.0
	music.play()
	score_key=key
	score_stage=mode
	# A score crossfade is not an actionable accessibility event.
	# Threats, impact and near-field weather continue through heard.
	var next:=music
	var end_amp:=db_to_linear(target_db)
	var old_amp:=db_to_linear(old.volume_db)
	score_mix=create_tween()
	score_mix.tween_method(func(t:float):
		next.volume_db=linear_to_db(maxf(.0002,end_amp*sin(t*PI*.5)))
		old.volume_db=linear_to_db(maxf(.0002,old_amp*cos(t*PI*.5))),0.0,1.0,1.55)
	score_mix.tween_callback(old.stop)

func start() -> void:
	if not _can_mix():return
	if not music.playing: current_mood=""
	set_mood("play")
	bed("rain")

func footstep(surface:String) -> void:
	var i:=rng.randi_range(0,2)
	if i==last_step:i=posmod(i+1,3)
	last_step=i
	_play("step_"+surface+str(i),-18.0,rng.randf_range(.95,1.045),"step_"+surface)

func cue(key: String, loudness: float = -10.0, pitch: float = 1.0) -> void:
	_play(key,loudness,pitch,key)

# Interface tones use the same voice pool but never emit captions: a hover tick
# is not dialogue and must not spam the subtitle plate (sound audit coverage).
func ui(key: String, loudness: float = -16.0, pitch: float = 1.0) -> void:
	if not _can_mix():return
	var clip:AudioStream=_clip(key)
	if clip==null:return
	for voice in effects:
		if not voice.playing:
			voice.stream=clip
			voice.volume_db=clampf(loudness,-45.,-6.)
			voice.pitch_scale=clampf(pitch,.7,1.45)
			voice.play()
			return

func _play(key:String,gain:float,pitch:float,caption:String) -> void:
	if not _can_mix():return
	var clip:AudioStream=_clip(key)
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
	if not _can_mix() or not at.is_finite():return
	var clip:AudioStream=_clip(key)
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
