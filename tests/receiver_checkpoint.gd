extends SceneTree
## Integration fixtures: real investigation commands and save/reload; accelerated combat, not a playthrough.
var g
var checks:=0
var failures:=0

func _initialize() -> void:
	call_deferred("run")

func check(ok:bool, why:String)->void:
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL ",why)

func save_reload()->void:
	g._title()
	g._continue()
	await process_frame

func clear_wave()->void:
	for enemy in g.live.duplicate():
		if is_instance_valid(enemy) and enemy.get_meta("region","")=="finale" and not enemy.get_meta("dead",false):
			enemy.hit(9999)

func run()->void:
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	g.rpg.save_path="user://receiver_checkpoint_"+str(OS.get_process_id())+".json"
	g._new(true)
	g.lang="en"
	var pulses:Dictionary={"market":["lift","mirror","copy"],"school":["slide","mast","trace"],"pump":["far","wait","call"],"tower":["cue","splice","monitor"]}
	for region:String in pulses:
		for marker:Dictionary in g.nodes:
			if marker.region==region and marker.kind=="note":
				g.player.position=marker.position+Vector3.UP*.25
				g._interact()
		g.energy=100.
		g.player.position=g.SPOTS[region]+Vector3.UP*.25
		g._interact()
		check(g.screen=="choice","live receiver opens "+region)
		for verb:String in pulses[region]:
			var choices:Array=g.QR.panel(region,g.progress.get("recon_"+region,{}),g.lang).get("choices",[])
			var offered:=false
			for option:Dictionary in choices:
				if String(option.id).ends_with(":"+verb):
					offered=true
					g._action("choice",option.id)
					break
			check(offered,"instrument offered "+region+":"+verb)
		check(g.screen=="play","third instrument action returns to control: "+region)
		check(g.QR.complete(g.progress.get("recon_"+region,{}),region),"completion query recognizes finished reconstruction: "+region)
		if region=="school":
			check(not g.progress.school.solved and g.progress.school.challenge==1,"school reserves manual pulse")
			# Auto-stow drains closing input before the player may fire again.
			for frame in 60:
				if g.context_fire_guard<=0. and not g.wheel_hold_fire:break
				await process_frame
			check(g.context_fire_guard<=0. and not g.wheel_hold_fire and not g.recorder.lowered,"school lets the player draw again")
			for arrival in g.live.duplicate():
				if is_instance_valid(arrival) and arrival.get_meta("region","")==region and not arrival.get_meta("dead",false):arrival.hit(9999)
			check(g._alive_at(region)==0,"arrival patrol is gone before activating the school receiver")
			for down in [true,false]:
				var pulse:=InputEventKey.new();pulse.keycode=KEY_F;pulse.physical_keycode=KEY_F;pulse.pressed=down
				root.push_input(pulse,true)
		check(g.progress[region].solved and g._alive_at(region)>0,"no redundant interact to activate "+region)
		for enemy in g.live.duplicate():
			if is_instance_valid(enemy) and enemy.get_meta("region","")==region and not enemy.get_meta("dead",false): enemy.hit(9999)
		g._interact()
		check(g.progress[region].done,"receiver pays only after defending "+region)
	g.player.position=g.SPOTS.finale+Vector3.UP*.25
	for wave in range(1,4):
		g._interact()
		check(g.final_wave==wave and g.final_alive==2+wave,"wave spawns "+str(wave))
		g._write()
		await save_reload()
		check(g.final_wave==wave-1 and g.final_alive==0,"unbeaten wave is NOT checkpointed "+str(wave))
		if wave==1:
			for region:String in pulses:
				check(g.QR.complete(g.progress.get("recon_"+region,{}),region),"completion query survives actual save/continue: "+region)
		g._interact()
		check(g.final_alive==2+wave,"full wave re-arms on use "+str(wave))
		clear_wave()
		check(g.progress.get("final_waves_cleared")==wave and g.final_alive==0,"last defeat banks cleared wave "+str(wave))
		await save_reload()
		check(g.final_wave==wave and g.final_alive==0,"continue preserves wave "+str(wave))
	check("last tape" in g._objective().to_lower(),"returning survivor directed to final tape")
	g._interact()
	check(g.screen=="choice" and g.final_alive==0,"last tape and ending choice, no repeat boss")
	g._action("choice","archive")
	check(g.screen=="ending" and g.progress.ending=="archive","ending after checkpoint resolves")
	g._new(true)
	check(g.final_wave==0 and g.progress.get("final_waves_cleared",0)==0,"no wave checkpoint in a new night")
	g.queue_free()
	await process_frame
	print("RECEIVER CHECKPOINT: ",checks," checks, ",failures," failures")
	quit(1 if failures else 0)
