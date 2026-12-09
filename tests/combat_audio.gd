extends SceneTree
## Combat vocalization coverage: authority signals, legacy semantic translation,
## co-op replica silence, and one real positional mix measurement.
class TestDeck extends "res://src/systems/atmosphere.gd":
	func _can_mix()->bool:return true

const E:=preload("res://src/core/echo.gd")
var checks:=0
var failures:=0
var deck:TestDeck
var capture:=AudioEffectCapture.new()
var notices:Array[String]=[]

func _initialize()->void:
	run.call_deferred()

func check(ok:bool,label:String)->void:
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL ",label)

func peaks_after(wait:float)->Vector2:
	await create_timer(wait).timeout
	var frames:=capture.get_buffer(capture.get_frames_available())
	var peaks:=Vector2.ZERO
	for f in frames:peaks=peaks.max(f.abs())
	return peaks

func make_echo(kind:int,target:Node3D,parent:Node)->Node3D:
	var e:Node3D=E.new()
	parent.add_child(e)
	e.setup(target,1,kind)
	e.set_physics_process(false)
	return e

func run()->void:
	capture.buffer_length=1.1
	AudioServer.add_bus_effect(0,capture)
	var staging:=Node3D.new()
	root.add_child(staging)
	var eye:=Camera3D.new()
	staging.add_child(eye)
	eye.current=true
	deck=TestDeck.new()
	staging.add_child(deck)
	deck.heard.connect(func(key:String):notices.append(key))
	var target:=Node3D.new()
	staging.add_child(target)
	target.position=Vector3(0,0,4)
	var enemy:=make_echo(0,target,staging)
	var ordinary:Array=[]
	enemy.attack_telegraphed.connect(func(cue:String,at:Vector3):ordinary.append([cue,at]))
	await create_timer(.28).timeout

	for row:Array in [
		[E.Pattern.MOTH_DART,"telegraph_lane"],
		[E.Pattern.REEL_MARK,"telegraph_circle"],
		[E.Pattern.FLOOD_FAN,"telegraph_fan"],
	]:
		ordinary.clear()
		enemy._begin_warn(int(row[0]),Vector3.BACK)
		check(ordinary.size()==1 and ordinary[0][0]==row[1],"ordinary telegraph emits shape cue "+String(row[1]))
		check(ordinary.size()==1 and Vector3(ordinary[0][1]).distance_to(enemy.global_position+Vector3.UP*.9)<.05,"telegraph carries enemy world position")
		check(notices.has(String(row[1])),"atmosphere discovered and played "+String(row[1]))

	var boss:=make_echo(3,target,staging)
	var boss_generic:Array=[]
	var boss_legacy:Array=[]
	boss.attack_telegraphed.connect(func(cue:String,_at:Vector3):boss_generic.append(cue))
	boss.boss_attack_telegraphed.connect(func(cue:String):boss_legacy.append(cue))
	boss._begin_warn(E.Pattern.CHANNEL_RING,Vector3.BACK)
	check(boss_legacy==["boss_ring"] and boss_generic.is_empty(),"boss keeps legacy single-path warning without generic double-fire")

	var positional_hits:Array=[]
	var strike_hits:Array=[]
	var defeats:Array=[]
	enemy.echo_hit.connect(func(at:Vector3,lethal:bool):positional_hits.append([at,lethal]))
	enemy.strike_landed.connect(func(at:Vector3,damage:float):strike_hits.append([at,damage]))
	enemy.defeated.connect(func(at:Vector3,power:int):defeats.append([at,power]))
	enemy._strike_once()
	check(strike_hits.size()==1 and is_equal_approx(float(strike_hits[0][1]),6.0),"strike_landed preserves exact standard damage")
	check(strike_hits.size()==1 and Vector3(strike_hits[0][0]).is_finite(),"strike_landed carries finite world position")
	check(not enemy.hit(5.0) and positional_hits.size()==1 and not bool(positional_hits[0][1]),"non-lethal pulse hit emitted once")
	# Tactical durability is covered in its own contract. This audio fixture only
	# needs the second authority hit to cross the lethal boundary exactly once.
	enemy.health=1.0
	check(enemy.hit(enemy.max_health) and positional_hits.size()==2 and bool(positional_hits[1][1]),"lethal pulse hit marked exactly once")
	check(defeats.size()==1 and int(defeats[0][1])==1,"existing defeat reward signal unchanged")

	var replica:=make_echo(5,target,staging)
	var replica_cues:Array=[]
	replica.attack_telegraphed.connect(func(cue:String,_at:Vector3):replica_cues.append(cue))
	replica.apply_warning(E.Warning.LANE,Vector3(2,.1,3),.2,Vector3(1,1,4))
	check(replica_cues.is_empty(),"cosmetic co-op replica warning replay never double-fires authority audio")

	var semantic_start:=notices.size()
	deck.cue("shadow",-20.0)
	deck.cue("shadow",-9.0)
	deck.cue("clue",-14.0)
	deck.cue("clue",-10.0)
	var semantic:=notices.slice(semantic_start)
	check(semantic==["hit_confirm","player_hurt","enemy_defeat","clue"],"legacy overloaded cues translate to explicit combat semantics")

	await create_timer(.85).timeout
	capture.clear_buffer()
	deck.directional("telegraph_lane",Vector3(2,0,-2),-11.5)
	var lane_peak:=await peaks_after(.72)
	check(lane_peak.y>lane_peak.x*1.25 and lane_peak.y>.018,"positional ordinary warning actually pans right in the software mix")
	check(lane_peak.length()<.45,"ordinary warning peak remains bounded")
	print("telegraph lane PCM ",linear_to_db(lane_peak.x)," / ",linear_to_db(lane_peak.y)," dBFS peak L/R")

	AudioServer.remove_bus_effect(0,AudioServer.get_bus_effect_count(0)-1)
	for ch in deck.get_children():
		if ch is AudioStreamPlayer:
			ch.stop()
			ch.stream=null
	staging.queue_free()
	for i in 8:await process_frame
	await create_timer(.35).timeout
	for i in 8:await process_frame
	print("COMBAT AUDIO ",checks," checks, ",failures," failures")
	quit(int(failures>0))
