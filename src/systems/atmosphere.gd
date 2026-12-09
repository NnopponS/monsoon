extends Node
## MONSOON sound direction: crossfaded field recordings and recorded foley.
## Real weather, mechanical kit foley and layered combat cues; no runtime synthesizer or speech.
signal heard(key: String)

const BED_LEVELS := {"rain":-22.0,"rain_eave":-21.5,"canal":-20.0}
const KIT_KEYS := ["gear_select","cell_seated"]
const ENCOUNTER_KEYS := ["signal_cast","signal_hit","threat_scrape"]
const WEATHER_BUS := &"MonsoonWeather"
const MUSIC_BUS := &"MonsoonScore"
const FOCUS_WEATHER_DB := -9.0
const FOCUS_MUSIC_DB := -5.5
const SILENT_DB := -60.0
const LAYER_FADE_DB_PER_SEC := 36.0
const RAIN_INTENSITY_DROP_DB := 8.5
const ECHO_GROUP := &"monsoon_echo"
const WEATHER_GROUP := &"monsoon_weather"
const FIELD_KEYS := ["rain","rain_eave","canal","cassette","switch","clue","open","reveal","dash","pulse","shadow","end","deny","boss_ring","boss_rush","boss_breath","step_stone0","step_stone1","step_stone2","step_wood0","step_wood1","step_wood2","step_mud0","step_mud1","step_mud2","ui_hover","ui_confirm","ui_back","hit_confirm","player_hurt","enemy_defeat","telegraph_lane","telegraph_circle","telegraph_fan","thunder_far","thunder_near"]
const SCORE_FILE := {"explore":"res://audio/scorepack/explore.ogg","tension":"res://audio/scorepack/tension.ogg","boss":"res://audio/scorepack/boss.ogg","ending":"res://audio/scorepack/ending.ogg"}
const TRACK_FOR := {"play":"monsoon","explore":"explore","combat":"tension","boss":"boss","ending":"ending"}
const SCORE_DB := {"play":-10.5,"explore":-12.0,"combat":-15.5,"boss":-13.0,"ending":-15.0}
const ESSENTIAL := ["boss_ring","boss_rush","boss_breath","cassette","switch","pulse","hit_confirm","player_hurt","enemy_defeat","telegraph_lane","telegraph_circle","telegraph_fan"]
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
var canal_layer: AudioStreamPlayer
var eave_layer: AudioStreamPlayer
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
# Continuous weather layers. `ambience` remains the rain-base voice for
# compatibility with the original tests; canal/eave material now sits beside it
# instead of replacing all rain when the player crosses a zone boundary.
var rain_intensity := 1.0
var canal_presence := 0.0
var _source_scan := 0.0
# Bus gain is composed rather than directly owned by either focus or water
# treatment, so reading a clue while surfacing cannot erase either duck.
var focus_weather_db := 0.0
var focus_music_db := 0.0
var water_weather_db := 0.0
var water_music_db := 0.0
var water_state := 0
var water_depth := 0.0
var head_submerged := false
var water_mix := 0.0
var _water_target := 0.0
var water_tween: Tween
var weather_filter: AudioEffectLowPassFilter
var music_filter: AudioEffectLowPassFilter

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

func _apply_bus_levels()->void:
	AudioServer.set_bus_volume_db(_bus(WEATHER_BUS),focus_weather_db+water_weather_db)
	AudioServer.set_bus_volume_db(_bus(MUSIC_BUS),focus_music_db+water_music_db)

func _ensure_lowpass(bus_idx:int)->AudioEffectLowPassFilter:
	for i in AudioServer.get_bus_effect_count(bus_idx):
		var existing:=AudioServer.get_bus_effect(bus_idx,i)
		if existing is AudioEffectLowPassFilter:return existing
	var filter:=AudioEffectLowPassFilter.new()
	filter.cutoff_hz=20500.0
	filter.resonance=.42
	AudioServer.add_bus_effect(bus_idx,filter)
	return filter

func _install_water_filters()->void:
	weather_filter=_ensure_lowpass(_bus(WEATHER_BUS))
	music_filter=_ensure_lowpass(_bus(MUSIC_BUS))

func _apply_water_treatment()->void:
	# Weather disappears furthest below the surface; the score is ducked less so
	# the mix never feels as if the application muted. The low-pass curve spends
	# most of its travel in the last part of submersion, matching the way the
	# first wading centimetres should remain airy.
	water_weather_db=lerpf(0.0,-16.0,water_mix)
	water_music_db=lerpf(0.0,-8.0,water_mix)
	var curved:=pow(clampf(water_mix,0.0,1.0),1.35)
	var cutoff:=lerpf(20500.0,880.0,curved)
	if is_instance_valid(weather_filter):weather_filter.cutoff_hz=cutoff
	if is_instance_valid(music_filter):music_filter.cutoff_hz=lerpf(20500.0,1250.0,curved)
	_apply_bus_levels()

# Public water hook. State intentionally uses the player's numeric WaterState
# order (0 dry, 1 wading, 2 swimming, 3 exiting) without depending on player.gd;
# main can forward player.water_status() through set_water_audio() each frame.
func set_water_audio_state(state:int,depth:float=0.0,submerged:bool=false)->void:
	water_state=clampi(state,0,3)
	water_depth=maxf(0.0,depth)
	head_submerged=submerged
	var depth_part:=clampf(water_depth/1.35,0.0,1.0)
	var target:=0.0
	match water_state:
		1: target=.20+.24*depth_part
		2: target=.56+.18*depth_part
		3: target=.42
	if submerged:target=1.0
	_water_target=target
	if water_tween and water_tween.is_valid():water_tween.kill()
	if not is_inside_tree():
		water_mix=target
		_apply_water_treatment()
		return
	var from:=water_mix
	var duration:=.22 if target<1.0 else .16
	water_tween=create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	water_tween.tween_method(func(t:float):
		water_mix=lerpf(from,target,t)
		_apply_water_treatment(),0.0,1.0,duration)

func set_water_audio(status:Dictionary)->void:
	set_water_audio_state(int(status.get("water_state",0)),float(status.get("water_depth",0.0)),bool(status.get("underwater",false)))

func set_listening_focus(active:bool)->void:
	if listening_focus==active:return
	listening_focus=active
	if focus_mix and focus_mix.is_valid():focus_mix.kill()
	var from_w:=focus_weather_db
	var from_s:=focus_music_db
	var to_w:=FOCUS_WEATHER_DB if active else 0.0
	var to_s:=FOCUS_MUSIC_DB if active else 0.0
	focus_mix=create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	focus_mix.tween_method(func(t:float):
		focus_weather_db=lerpf(from_w,to_w,t)
		focus_music_db=lerpf(from_s,to_s,t)
		_apply_bus_levels(),0.0,1.0,.38 if active else .88)

func _ready() -> void:
	rng.randomize()
	ambience = AudioStreamPlayer.new()
	tail = AudioStreamPlayer.new()
	canal_layer = AudioStreamPlayer.new()
	eave_layer = AudioStreamPlayer.new()
	music = AudioStreamPlayer.new()
	music_tail=AudioStreamPlayer.new()
	AudioServer.set_bus_volume_db(_bus(WEATHER_BUS),0.0)
	AudioServer.set_bus_volume_db(_bus(MUSIC_BUS),0.0)
	ambience.bus=WEATHER_BUS
	tail.bus=WEATHER_BUS
	canal_layer.bus=WEATHER_BUS
	eave_layer.bus=WEATHER_BUS
	music.bus=MUSIC_BUS
	music_tail.bus=MUSIC_BUS
	for voice:AudioStreamPlayer in [ambience,tail,canal_layer,eave_layer]:
		voice.volume_db=SILENT_DB
	add_child(ambience)
	add_child(tail)
	add_child(canal_layer)
	add_child(eave_layer)
	add_child(music)
	add_child(music_tail)
	_install_water_filters()
	_apply_water_treatment()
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

# Atmosphere is a service, not a hard dependency of echo/weather fixtures. It
# discovers authority emitters by group a few times per second; production has
# one of each, while small tests can omit either side without null plumbing.
func _process(delta:float)->void:
	_source_scan+=delta
	if _source_scan>=.20:
		_source_scan=0.0
		_scan_audio_sources()
	if _can_mix():_update_weather_layers(delta)

func _scan_audio_sources()->void:
	if not is_inside_tree():return
	for node:Node in get_tree().get_nodes_in_group(ECHO_GROUP):
		if not node.has_signal("attack_telegraphed"):continue
		var attack:=Callable(self,"_on_echo_attack_telegraphed")
		if not node.is_connected("attack_telegraphed",attack):node.connect("attack_telegraphed",attack)
	for node:Node in get_tree().get_nodes_in_group(WEATHER_GROUP):
		var rain_call:=Callable(self,"_on_weather_rain_audio")
		var canal_call:=Callable(self,"_on_weather_canal_audio")
		var thunder_call:=Callable(self,"_on_weather_thunder")
		if node.has_signal("rain_audio_changed") and not node.is_connected("rain_audio_changed",rain_call):node.connect("rain_audio_changed",rain_call)
		if node.has_signal("canal_audio_changed") and not node.is_connected("canal_audio_changed",canal_call):node.connect("canal_audio_changed",canal_call)
		if node.has_signal("thunder_struck") and not node.is_connected("thunder_struck",thunder_call):node.connect("thunder_struck",thunder_call)
		var rain_value:Variant=node.get("rain_audio_intensity")
		if rain_value is float or rain_value is int:set_rain_intensity(float(rain_value))
		var canal_value:Variant=node.get("canal_audio_presence")
		if canal_value is float or canal_value is int:set_canal_presence(float(canal_value))

func _on_echo_attack_telegraphed(cue:String,world_at:Vector3)->void:
	directional(cue,world_at,-11.5)

func _on_weather_rain_audio(intensity:float)->void:
	set_rain_intensity(intensity)

func _on_weather_canal_audio(presence:float)->void:
	set_canal_presence(presence)

func _on_weather_thunder(cue:String,world_at:Vector3)->void:
	# Weather is built behind the title for progressive boot. Thunder is part of
	# the expedition soundscape, so do not let it fire before the first bed/start.
	if bed_name.is_empty():return
	directional(cue,world_at,-13.0 if cue=="thunder_near" else -16.0)

func set_rain_intensity(value:float)->void:
	rain_intensity=clampf(value,0.0,1.0)

func set_canal_presence(value:float)->void:
	canal_presence=clampf(value,0.0,1.0)

func _start_loop(voice:AudioStreamPlayer,key:String)->bool:
	if not is_instance_valid(voice):return false
	var asset:AudioStream=_clip(key)
	if asset==null:return false
	if asset is AudioStreamOggVorbis:asset.loop=true
	if voice.stream!=asset:voice.stream=asset
	if not voice.playing:voice.play()
	return true

func _ensure_weather_layers()->bool:
	var ok:=_start_loop(ambience,"rain")
	ok=_start_loop(canal_layer,"canal") and ok
	ok=_start_loop(eave_layer,"rain_eave") and ok
	return ok

func _rain_occlusion()->float:
	match bed_name:
		"rain_eave":return .26
		"canal":return .90
		_:return 1.0

func _rain_target_db()->float:
	var occlusion:=_rain_occlusion()
	if occlusion<=.015:return SILENT_DB
	return float(BED_LEVELS.get("rain",-22.0))-(1.0-rain_intensity)*RAIN_INTENSITY_DROP_DB+linear_to_db(occlusion)

func _canal_target_db()->float:
	# The legacy zone is only a hint (audible in fixture tests). Weather's
	# distance-following presence controls the full near-water level in play.
	var level:=maxf(canal_presence,.58 if bed_name=="canal" else 0.0)
	if level<=.015:return SILENT_DB
	return float(BED_LEVELS.get("canal",-20.0))+linear_to_db(level)

func _eave_target_db()->float:
	return float(BED_LEVELS.get("rain_eave",-21.5)) if bed_name=="rain_eave" else SILENT_DB

func _fade_weather_voice(voice:AudioStreamPlayer,target:float,delta:float)->void:
	if not is_instance_valid(voice) or voice.stream==null:return
	voice.volume_db=move_toward(voice.volume_db,target,delta*LAYER_FADE_DB_PER_SEC)

func _update_weather_layers(delta:float)->void:
	if bed_name.is_empty() or not _ensure_weather_layers():return
	_fade_weather_voice(ambience,_rain_target_db(),delta)
	_fade_weather_voice(canal_layer,_canal_target_db(),delta)
	_fade_weather_voice(eave_layer,_eave_target_db(),delta)

# The public zone API is intentionally unchanged. Internally the zone chooses
# layer weights rather than crossfading one all-purpose bed: rain continues
# under canal water, and sheltered tin patter layers over dimmed outdoor rain.
func bed(key: String) -> void:
	if not _can_mix(): return
	var scene := String({"frog":"canal"}.get(key,key))
	if scene not in ["rain","rain_eave","canal"]:return
	if not _ensure_weather_layers():return
	if bed_name==scene:return
	bed_name=scene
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

func _semantic_cue(key:String,loudness:float)->String:
	# Compatibility shim for pre-audio-grammar call sites that cannot yet name
	# the new cues directly. The exact gain/legacy-key pairs are unique in the
	# runtime: -20 dB shadow was normal hit confirmation, -9 dB shadow was
	# player injury, and -14 dB clue was enemy defeat. New callers should use
	# the explicit keys instead of relying on this translation.
	if key=="shadow" and loudness<=-18.0:return "hit_confirm"
	if key=="shadow" and loudness>=-10.5:return "player_hurt"
	if key=="clue" and is_equal_approx(loudness,-14.0):return "enemy_defeat"
	return key

func cue(key: String, loudness: float = -10.0, pitch: float = 1.0) -> void:
	var resolved:=_semantic_cue(key,loudness)
	# The old normal-hit fallback was nearly subliminal at -20 dB. When that
	# legacy call is translated, give the purpose-built transient a readable
	# feedback level; direct hit_confirm calls still honor their requested gain.
	var gain:=-15.5 if resolved!=key and resolved=="hit_confirm" else loudness
	_play(resolved,gain,pitch,resolved)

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
	# Debounce machine-gun repetition per nearby source, not globally per cue:
	# two simultaneous lane warnings on opposite sides of the player are separate
	# safety information and must not suppress one another.
	var bucket:=key+"@"+str(roundi(at.x*1.5))+","+str(roundi(at.z*1.5))
	if now-int(warned.get(bucket,-30000))<160:return
	var selected:AudioStreamPlayer3D
	for voice in spatial:
		if voice.playing:continue
		selected=voice
		break
	if selected==null:
		if key not in ESSENTIAL:return
		# Safety cues prefer stealing the oldest slot over disappearing. The
		# pool is tiny by design; ordinary ambience one-shots still drop quietly.
		selected=spatial[0]
		selected.stop()
	warned[bucket]=now
	selected.global_position=at
	selected.stream=clip
	selected.volume_db=clampf(volume,-35.,-6.)
	selected.play()
	heard.emit(key)
