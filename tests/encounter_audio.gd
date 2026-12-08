extends SceneTree
## Real Godot mix with a real 3D listener and PCM output; no display required.
## The mixer runs in wall time; do not set --fixed-fps.
class TestDeck extends "res://src/systems/atmosphere.gd":
	func _can_mix()->bool:return true

var deck:TestDeck
var capture:=AudioEffectCapture.new()
var notices:Array[String]=[]
var failures:=0
var count:=0
func _initialize()->void:run.call_deferred()
func verify(ok:bool,label:String)->void:
	count+=1
	if not ok:
		failures+=1
		printerr("FAIL ",label)
func peaks_after(wait:float)->Vector2:
	await create_timer(wait).timeout
	var frames:=capture.get_buffer(capture.get_frames_available())
	var peaks:=Vector2.ZERO
	for f in frames:peaks=peaks.max(f.abs())
	return peaks
func sample(key:String, db:float, position:Variant=null)->Vector2:
	capture.clear_buffer()
	if position==null:deck.cue(key,db)
	else:deck.directional(key,position,db)
	return await peaks_after(.9)
func run()->void:
	capture.buffer_length=1.3
	AudioServer.add_bus_effect(0,capture)
	var staging:=Node3D.new()
	root.add_child(staging)
	var eye:=Camera3D.new()
	staging.add_child(eye)
	eye.current=true
	deck=TestDeck.new()
	staging.add_child(deck)
	deck.heard.connect(func(k:String):notices.append(k))
	await create_timer(.12).timeout
	for key in deck.ENCOUNTER_KEYS:
		var clip:AudioStream=deck.clips.get(key)
		verify(clip is AudioStreamWAV and clip.get_length()>.13 and clip.get_length()<.82,"short imported mono asset: "+key)
		verify(load("res://src/systems/captions.gd").WORDS[key].size()==2,"both caption languages present: "+key)
	var subtitles=load("res://src/systems/captions.gd").new()
	staging.add_child(subtitles)
	subtitles.language="en"
	subtitles.note("threat_scrape")
	var warning:String=subtitles.phrase.text
	subtitles.note("signal_cast")
	subtitles.note("signal_hit")
	verify(warning=="[Something scrapes nearby]" and subtitles.phrase.text==warning,"burst captions do not erase the approach warning")
	var cast:=await sample("signal_cast",-9.)
	var contact:=await sample("signal_hit",-16.,Vector3(2.,0.,-2.))
	var scrape_l:=await sample("threat_scrape",-21.,Vector3(-2.,0.,-2.))
	var scrape_r:=await sample("threat_scrape",-21.,Vector3(2.,0.,-2.))
	var remote:=await sample("threat_scrape",-21.,Vector3(40.,0.,-2.))
	verify(cast.x>.12 and cast.x<.4,"dry cast audible without clipping")
	verify(contact.y>.035 and contact.y<cast.y,"short, lower-level positional contact")
	verify(scrape_l.x>1.4*scrape_l.y and scrape_r.y>1.4*scrape_r.x,"3D scrape follows left/right position")
	verify(scrape_l.x<contact.y,"approach lower than direct hit")
	verify(scrape_l.x>.02 and scrape_r.y>.02,"near approach audible")
	verify(remote.length()<.005,"approach silent outside its spatial radius")
	verify(notices.has("signal_cast") and notices.has("signal_hit") and notices.has("threat_scrape"),"accessibility events from playback")
	for metric:Array in [["cast",cast],["contact",contact],["scrape left",scrape_l],["scrape right",scrape_r],["outside radius",remote]]:
		print(metric[0]," ",linear_to_db(metric[1].x)," / ",linear_to_db(metric[1].y)," dBFS peak L/R")
	print("ENCOUNTER AUDIO ",count," checks, ",failures," failures")
	AudioServer.remove_bus_effect(0,AudioServer.get_bus_effect_count(0)-1)
	staging.queue_free()
	await process_frame
	await create_timer(.15).timeout
	quit(int(failures>0))
