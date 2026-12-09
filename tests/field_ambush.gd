extends SceneTree
const FIELD:=preload("res://src/systems/field_ambush.gd")
var g
var n:=0
var failures:=0

func want(condition:bool,label:String)->void:
	n+=1
	if not condition:
		failures+=1
		printerr("FAIL: "+label)

func key(code:Key,pressed:bool=true)->void:
	var ev:=InputEventKey.new()
	ev.pressed=pressed
	ev.physical_keycode=code
	ev.keycode=code
	Input.parse_input_event(ev)
	Input.flush_buffered_events()

func advance(dt:float)->void:
	g._process(dt)
	await physics_frame

func aim(at:Vector3)->void:
	g.player.camera.look_at(at,Vector3.UP)

func prime_for_input_cleanup(echo:Node3D)->void:
	# This integration fixture proves input repeat, wave flow and persistence.
	# Tactical durability has its own focused contract, so accelerate only the
	# cleanup wound state while keeping the real aimed input path authoritative.
	var snapshot:Dictionary=echo.tactical_snapshot()
	snapshot["sheath"]=0.0
	echo.apply_tactical_snapshot(snapshot)
	echo.health=minf(echo.health,4.0)

func clear_wave()->void:
	var tracked:Array=g.field_loop.silhouettes.duplicate()
	for echo in tracked:
		if not is_instance_valid(echo) or echo.get_meta("dead",false):continue
		echo.set_physics_process(false)
		prime_for_input_cleanup(echo)
		aim(echo.global_position+Vector3.UP*.87)
		for i in 12:
			if not is_instance_valid(echo) or echo.get_meta("dead",false):break
			key(KEY_F)
			key(KEY_F,false)
			await advance(.44)
		want(not is_instance_valid(echo) or echo.get_meta("dead",false),"input-driven aimed pulses disperse each active echo")

func _initialize()->void:
	run.call_deferred()

func run()->void:
	g=load("res://main.tscn").instantiate()
	root.add_child(g);await process_frame
	g.rpg.save_path="user://field-overload-qa-%d.json"%OS.get_process_id()
	g._new(true)
	g.set_process(false)
	g.player.set_physics_process(false)
	g.player.position=FIELD.POINT+Vector3(0,0,1.4)
	await physics_frame
	want(g._nearest().get("id","")!=FIELD.REG,"trial remains hidden before pump restoration")
	g.progress.pump.done=true
	g._refresh_marks()
	want(g._nearest().get("id","")==FIELD.REG,"real restored pump lever can be found")
	aim(FIELD.POINT+Vector3.UP*.65)
	key(KEY_E);key(KEY_E,false)
	want(g.field_loop.running() and g._alive_at(FIELD.REG)==0 and g.recorder.flare_socket().is_finite(),"real Interact starts wind-up and reveals actual fictional caster socket")
	await advance(1.01)
	want(g._alive_at(FIELD.REG)==3 and g.field_loop.wave==1 and g._objective().contains("1 / 2"),"wave one spawns three typed echoes, HUD tracks it")
	var mover:Node3D=g.field_loop.silhouettes[1]
	var before:Vector3=mover.position
	for i in 14:await physics_frame
	want(mover.position.distance_squared_to(before)>.015,"echoes actively traverse the authored yard")
	var keep:Node3D=g.field_loop.silhouettes[0]
	keep.set_physics_process(false)
	prime_for_input_cleanup(keep)
	aim(keep.global_position+Vector3.UP*.87)
	key(KEY_F)
	var once:float=keep.health
	await advance(.50)
	key(KEY_F,false)
	want(once<keep.max_health and keep.get_meta("dead",false),"held pulse repeats after existing cooldown")
	key(KEY_SHIFT);key(KEY_SHIFT,false)
	want(g.player.fast>0.,"base dodge remains usable during overload")
	await clear_wave()
	want(g.field_loop.pause>0. and g.field_loop.wave==1,"spaced second wave; regrip/refit breather")
	g.player.reduced_motion=true
	await advance(.92)
	want(g.field_loop.wave==2 and g._alive_at(FIELD.REG)==3 and g.field_loop.scrape_played,"final surge enters once in reduced-motion mode")
	var remaining_energy:float=g.energy-.01
	key(KEY_Q);key(KEY_Q,false)
	want(g.equipped=="thread" and g.cells.read("recorder")>=remaining_energy,"valid tool hot swap keeps prior battery")
	await clear_wave()
	await advance(.01)
	want(g.progress.get(FIELD.REG,false) and not g.field_loop.running() and not g.recorder.flare_socket().is_finite(),"real six-target challenge reaches saved completion")
	want(g.progress.pump.done and g._restored()==1 and g.progress.ending=="","restored signals and endings untouched")
	g._write();g._title();g._continue()
	want(g.progress.get(FIELD.REG,false) and not g.field_loop.running(),"completion survives real Continue")
	g.progress.erase(FIELD.REG);g._refresh_marks()
	g.player.position=FIELD.POINT
	await physics_frame
	g._interact()
	await advance(1.1)
	g.player.position=FIELD.ANCHOR+Vector3(0,0,FIELD.LIMIT+2.)
	await advance(.02)
	want(not g.field_loop.running() and g._alive_at(FIELD.REG)==0 and not g.recorder.flare_socket().is_finite() and not g.progress.get(FIELD.REG,false),"leaving yard cancels encounter without killing or awarding")
	g.queue_free()
	for i in 8:await process_frame
	print("FIELD AMBUSH CHECKS ",n," FAILURES ",failures)
	quit(1 if failures else 0)
