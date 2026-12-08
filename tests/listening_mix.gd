extends SceneTree
## Uses the real Godot software mix (no display or physical output required).
## Do NOT use --fixed-fps here: Dummy audio and capture buffers run on wall time.
class TestDeck extends "res://src/systems/atmosphere.gd":
	func _can_mix()->bool:return true

var n:=0
var failures:=0
var deck:TestDeck
var capture:=AudioEffectCapture.new()
var notices:Array[String]=[]
func _initialize()->void: run.call_deferred()
func check(value:bool,label:String)->void:
	n+=1
	if not value:
		failures+=1
		printerr("FAIL ",label)
func peak_after(seconds:float)->float:
	capture.clear_buffer()
	await create_timer(seconds).timeout
	var count:=capture.get_frames_available()
	var buf:=capture.get_buffer(count) if count>0 else PackedVector2Array()
	var peak:=0.
	for f in buf: peak=maxf(peak,maxf(absf(f.x),absf(f.y)))
	return peak
func run()->void:
	capture.buffer_length=2.
	AudioServer.add_bus_effect(0,capture)
	deck=TestDeck.new()
	root.add_child(deck)
	deck.heard.connect(func(k:String):notices.append(k))
	for key in deck.KIT_KEYS:
		var clip:AudioStream=deck.clips.get(key)
		check(clip is AudioStreamWAV and clip.get_length()>.1 and clip.get_length()<.6,"short imported wave: "+key)
		deck.cue(key,-8.)
		var peak:=await peak_after(.55)
		check(peak>.015 and peak<.5,"safe actual master transient: "+key)
		check(notices.has(key),"subtitle emitted: "+key)
		print("PCM ",key," peak dBFS ",linear_to_db(peak))
	var captions=load("res://src/systems/captions.gd").new()
	root.add_child(captions);captions.language="th"
	deck.heard.connect(captions.note)
	deck.start()
	await create_timer(1.7).timeout
	check(not notices.has("score") and captions.phrase.text=="[ฝนตกกลางแจ้ง]","startup plays music without obstructing the sound label")
	check(deck.ambience.playing and deck.music.playing,"recorded weather and score are playing")
	check(deck.ambience.bus==deck.WEATHER_BUS and deck.music.bus==deck.MUSIC_BUS,"independent mix groups")
	check(deck.effects[0].bus==&"Master","close-up sounds remain intelligible")
	var normal:=await peak_after(.4)
	check(normal>.001 and normal<1.,"actual score/weather mix")
	deck.set_listening_focus(true)
	deck.bed("rain_eave")
	await create_timer(1.).timeout
	check(deck.ambience.playing and not deck.tail.playing and deck.bed_name=="rain_eave","doorway crossfade completes during subtitle focus")
	check(is_equal_approx(AudioServer.get_bus_volume_db(AudioServer.get_bus_index(deck.WEATHER_BUS)),-9.),"weather focus does not reset at door")
	check(is_equal_approx(AudioServer.get_bus_volume_db(AudioServer.get_bus_index(deck.MUSIC_BUS)),-5.5),"score makes space for close-up")
	deck.set_listening_focus(false)
	await create_timer(1.).timeout
	check(is_zero_approx(AudioServer.get_bus_volume_db(AudioServer.get_bus_index(deck.WEATHER_BUS))),"outdoors gain restored")
	check(is_zero_approx(AudioServer.get_bus_volume_db(AudioServer.get_bus_index(deck.MUSIC_BUS))),"release score focus")
	var count:=notices.size()
	deck.set_mood("explore")
	await create_timer(1.7).timeout
	check(deck.music.playing and deck.score_key=="explore" and await peak_after(.35)>.001,"exploration score crossfades with live PCM")
	check(notices.size()==count,"exploration score change alone emits no caption")
	deck.set_mood("combat")
	await create_timer(1.7).timeout
	check(deck.music.playing and deck.score_key=="tension" and notices.size()==count,"fight score still plays without a generic music popup")
	deck.cue("boss_ring",-9.)
	await create_timer(.12).timeout
	check(notices.has("boss_ring") and "เข้ากลางวง" in captions.phrase.text,"actual boss warning still emits a readable Thai caption")
	print("LISTENING MIX ",n," checks, ",failures," failures")
	AudioServer.remove_bus_effect(0,AudioServer.get_bus_effect_count(0)-1)
	for voice in [deck.music,deck.music_tail,deck.ambience,deck.tail]:voice.stop()
	await create_timer(.18).timeout
	deck.queue_free()
	await process_frame
	await create_timer(.18).timeout
	quit(int(failures>0))
