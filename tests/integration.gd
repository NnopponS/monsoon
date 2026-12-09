extends SceneTree

var failures := 0
var checks := 0

func _initialize():
	call_deferred("run")

func check(ok: bool, description: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL: "+description)

func clear_hostiles(g,region:String,amount:float) -> void:
	for e in g.live.duplicate():
		if not is_instance_valid(e) or e.get_meta("region","")!=region or e.get_meta("dead",false): continue
		# The fixture accelerates combat. Tactical sheaths legitimately survive the
		# first direct hit now, so repeat the accelerated hit until the encounter ends.
		for attempt in 8:
			if not is_instance_valid(e) or e.get_meta("dead",false): break
			if e.hit(amount): break

func run() -> void:
	var g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	g.rpg.save_path = "user://smoke_"+str(OS.get_process_id())+".json"
	check(g.screen=="title","title renders")
	g._new()
	await physics_frame
	check(g.screen=="play" and g.player.active,"new expedition runs")
	check(g.nodes.size()>=26,"all 26 authored/generated in-world markers loaded")
	var old_damage: int = g.rpg.stats().damage
	g._toggle("skills")
	g._action("buy_skill","echo")
	check(g.rpg.stats().damage==old_damage+4,"skill action changes damage")
	g._toggle("skills")
	g._toggle("map")
	check(g.screen=="map" and not g.player.active,"map freezes player")
	g._toggle("map")
	check(g.screen=="play","map returns to gameplay")
	for rp in ["market","school","pump","tower"]:
		var d: Dictionary = g.progress[rp]
		var id := String(rp)
		var notes: Array = g.nodes.filter(func(o): return o.region==id and o.kind=="note")
		check(notes.size()==2,id+" has two clues")
		for note in notes:
			g.player.position = note.position+Vector3.UP*0.25
			g._interact()
		check(d.read.size()==2,id+" real interaction collects both")
		g.energy = 100.0
		g.player.position = g.SPOTS[rp]+Vector3.UP*0.25
		g._interact()
		check(g.screen=="choice", "investigation opens "+rp)
		for verb in {"market":["lift","mirror","copy"],"school":["slide","mast","trace"],"pump":["far","wait","call"],"tower":["cue","splice","monitor"]}[rp]:
			var panel: Dictionary = g.QR.panel(rp,g.progress.get("recon_"+rp,{}),g.lang)
			var answer := ""
			for option in panel.get("choices",[]):
				if String(option["id"]).ends_with(":"+String(verb)): answer=option["id"]
			check(not answer.is_empty(), "available clue action "+String(verb))
			g._action("choice",answer)
		check(g.screen=="play", "completed investigation returns to play")
		g._interact()
		if rp=="school":
			check(not d.solved and d.challenge==1,"school requires actual pulse")
			# A fresh Pulse starts after the inspection closes and drains the
			# previous input. Drive the regular first-person key, not the reducer.
			for frame in 60:
				if g.context_fire_guard<=0. and not g.wheel_hold_fire:break
				await process_frame
			check(g.context_fire_guard<=0. and not g.wheel_hold_fire and not g.recorder.lowered,"school returns to an input-ready, drawn recorder")
			# Real frames can spawn the arrival patrol. Clear it as this fixture
			# does for other enemies, then verify the distinct receiver encounter.
			clear_hostiles(g,rp,200.0)
			check(g._alive_at(rp)==0,"school arrival patrol cleared before testing Side B")
			for down in [true,false]:
				var pulse:=InputEventKey.new();pulse.keycode=KEY_F;pulse.physical_keycode=KEY_F;pulse.pressed=down
				root.push_input(pulse,true)
		check(d.solved and g._alive_at(rp)>0,id+" encounter required")
		clear_hostiles(g,rp,200.0)
		g._interact()
		check(d.done,id+" restores and pays after encounter")
	check(g._restored()==4,"four sites open finale")
	g.player.position=g.SPOTS["finale"]+Vector3.UP*0.25
	for wave in range(1,4):
		g._interact()
		check(g.final_wave==wave and g.final_alive>0,"active finale wave "+str(wave))
		clear_hostiles(g,"finale",300.0)
		check(g.final_alive==0,"finale wave clears")
	g._interact()
	check(g.screen=="choice","final decision accessible")
	g._action("choice","archive")
	check(g.screen=="ending" and g.progress.ending=="archive","ending and branch state")
	check(g.rpg.bank>0 and not g.rpg.active,"victory banked meta currency once")
	var prior_seed: int = g.rpg.run_seed
	g._screen("legacy")
	g._action("buy_skill","vessel")
	check(g.rpg.stats().max_hp>=108,"legacy metaupgrade purchases")
	g._new()
	check(g.rpg.run_seed!=prior_seed and g.rpg.stats().max_hp>=108 and g._restored()==0,"fresh seeded run plus persistent legacy")
	g._write()
	var prior_place: Vector3 = g.player.position
	g._title()
	g._continue()
	check(g.screen=="play" and g.player.position.distance_to(prior_place)<0.01,"native save and resume")
	g._damage(300)
	check(g.screen=="death" and not g.rpg.active,"death closes active expedition")
	g.queue_free()
	await process_frame
	await process_frame
	print("Godot integration: ",checks," checks, ",failures," failures")
	quit(1 if failures>0 else 0)
