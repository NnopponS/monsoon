extends SceneTree
const E:=preload("res://src/core/echo.gd")
const STEP:=1.0/60.0
var n:=0
var fails:=0
func check(ok:bool, msg:String)->void:
	n+=1
	if not ok:
		fails+=1
		printerr("FAIL: ",msg)
func _initialize()->void:
	run.call_deferred()
func run()->void:
	# Production scene, real aim/energy rules, same raycast and NPC as tower encounter.
	var g=load("res://main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	g.rpg.save_path="user://sentinel-qa-%s.json"%OS.get_process_id()
	g._new(true)
	g._party_clear()
	g._spawn_pack("tower",1)
	var e:Node3D=g.live.back()
	e.set_physics_process(false)
	g.player.position=Vector3(0,.05,-29)
	g.player.set_physics_process(false)
	e.position=Vector3(0,.05,-35)
	g.player.camera.look_at(e.position+Vector3.UP*.88)
	await physics_frame
	await physics_frame
	var cues:Array[String]=[]
	var strikes:Array[float]=[]
	e.sentinel_cue.connect(func(k:String):cues.append(k))
	e.strike.connect(func(d:float):strikes.append(d))
	check(e.kind==4,"tower actually spawned the sentinel")
	e._begin_warn(E.Pattern.DIAL_BEAM,Vector3.BACK)
	check(e._marker.visible and not e._counter_ring.visible and e.sentinel_beat()==0,"long amber lane starts with no counter cue")
	var hp_before:float=e.health
	var charge_before:float=g.energy
	g._pulse()
	var early_damage:float=hp_before-e.health
	check(early_damage>0.0 and early_damage<float(g._stats().damage) and g.energy<charge_before,"real aimed early pulse spends charge but tactical sheath absorbs normal damage")
	check(e._mode==E.Move.WARN and e._marker.visible and cues.is_empty(),"early pulse cannot stop beam or play fake feedback")
	for i in 53:
		await physics_frame
		e._physics_process(STEP)
	check(e.sentinel_beat()==1 and cues==["switch"],"one click opens final six-tenths beat")
	check(e._counter_ring.visible and e._lens.material_override==e._counter_glass and not e._charge_band.visible,"white circular lock replaces small threat tabs")
	var marked:Vector3=e._marker.global_position
	g.player.position.x+=2.5
	await physics_frame
	e._physics_process(STEP)
	check(e._marker.global_position.distance_squared_to(marked)<.0001 and not e._inside_telegraph(g.player.global_position),"sidestep is an independent counterplay path")
	g.player.position.x-=2.5
	g.player.camera.look_at(e.position+Vector3.UP*.88)
	g._pulse()
	check(e._mode==E.Move.REST and e.sentinel_beat()==2 and not e._marker.visible and not e._counter_ring.visible,"second aimed pulse inside lock breaks cast and clears lane")
	check(cues==["switch","cassette"] and strikes.is_empty() and is_equal_approx(e._clock,E.SENTINEL_BROKEN_REST),"one satisfying break; longer recovery; no strike")
	e.hit(0.25)
	check(cues.size()==2 and is_equal_approx(e._clock,E.SENTINEL_BROKEN_REST),"additional damage neither relocks nor stun chains")
	for i in 84:
		await physics_frame
		e._physics_process(STEP)
	check(e.sentinel_beat()==0 and e._mode==E.Move.SEEK,"stagger naturally closes and pursuit resumes")
	e._begin_warn(E.Pattern.DIAL_BEAM,Vector3.BACK)
	# This cast is left alone: an unbroken lane must still be dangerous.
	for i in 91:
		await physics_frame
		e._physics_process(STEP)
	check(strikes.size()==1 and cues.count("switch")==2 and cues.count("cassette")==1,"ignoring lock lands exactly one beam and no false break")
	var replica:Node3D=E.new()
	g.add_child(replica)
	replica.setup(g.player,2,4)
	replica.apply_sentinel_beat(2)
	check(replica.sentinel_beat()==0,"authority ignores remote cosmetic state")
	replica.set_physics_process(false)
	replica._mode=E.Move.WARN
	replica.apply_sentinel_beat(1)
	replica._animate(STEP)
	check(replica.sentinel_beat()==1 and replica._counter_ring.visible and replica.health==replica.max_health,"guest can display same ring without changing health")
	replica.apply_sentinel_beat(2)
	replica._mode=E.Move.REST
	replica._animate(STEP)
	check(not replica._counter_ring.visible and replica._body.position.y<1.18,"broken replica visibly slumps")
	e._begin_warn(E.Pattern.DIAL_BEAM,Vector3.BACK)
	while e.sentinel_beat()!=1:
		await physics_frame
		e._physics_process(STEP)
	# Tactical armor means the counter hit itself is now a real defensive break
	# before enough force can carry through. Resolve that lock first, then prove
	# the later lethal hit never pays a second cassette/stagger reward.
	e.hit(1.0)
	var breaks_before:=cues.count("cassette")
	var defeated:=false
	for attempt in 8:
		if e.hit(e.max_health):
			defeated=true
			break
	check(defeated and not e._counter_ring.visible and not e._marker.visible and cues.count("cassette")==breaks_before,"lethal pulse pays defeat once, never double-staggers")
	g.queue_free()
	await process_frame
	await process_frame
	print("SENTINEL COUNTER ",n," checks ",fails," faults")
	quit(int(fails>0))
