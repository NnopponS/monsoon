extends SceneTree
var count:=0
var failed:=0

func check(ok:bool,label:String)->void:
	count+=1
	if not ok:
		failed+=1
		printerr("FAIL ",label)

func key(g,keycode:Key)->void:
	var ev:=InputEventKey.new()
	ev.pressed=true
	ev.physical_keycode=keycode
	root.push_input(ev,true)

func pad(g,button:JoyButton)->void:
	var ev:=InputEventJoypadButton.new()
	ev.button_index=button
	ev.pressed=true
	root.push_input(ev,true)

func _initialize()->void:
	run.call_deferred()

func run()->void:
	var g=load("res://main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	g.rpg.save_path="user://field-cell-check-%d.json"%OS.get_process_id()
	g._new(true)
	g.set_process(false)
	check(g.progress.gear==["recorder","thread"],"two visually and mechanically different starter tools on default class")
	key(g,KEY_F)
	var recorded:float=g.energy
	check(recorded>0. and recorded<100.,"normal key emits a charged recorder pulse")
	key(g,KEY_Q)
	check(g.equipped=="thread" and g.energy==100. and g.recorder.tool_id=="thread","Q equips the physical spool with its own cell")
	g._action("cycle_gear","")
	check(g.equipped=="recorder" and is_equal_approx(g.energy,recorded),"touch action back to recorder does not refill it")
	pad(g,JOY_BUTTON_DPAD_LEFT)
	check(g.equipped=="thread","D-pad cycle previous")
	g.cooldown=0.
	key(g,KEY_F)
	check(is_equal_approx(g.energy,89.),"spool consumes 11 percent")
	g.energy=0.
	pad(g,JOY_BUTTON_DPAD_DOWN)
	check(g.cells.refit_id=="thread","direction pad starts refit")
	g._process(.7)
	check(g.energy==0. and g.recorder.cell_tray.position.y<0.,"charge not granted early; cartridge moves in actual instrument mesh")
	g.cooldown=0.
	key(g,KEY_F)
	check(g.energy==0. and g.cooldown==0.,"cannot fire during refit")
	key(g,KEY_Q)
	check(g.cells.refit_id=="" and g.energy<100.,"swap cancels refit")
	key(g,KEY_Q)
	check(is_zero_approx(g.energy),"interrupted cell was not refilled")
	key(g,KEY_R)
	g._process(1.46)
	check(g.energy==100. and g.cells.refit_id=="" and g.recorder.cell_tray.position==Vector3.ZERO,"manual recharge completes once and re-seats cartridge")
	g._action("refit_cell","")
	check(g.cells.refit_id=="","cannot start a full-cell refit")
	g.energy=26.
	g.cells.reserve=1
	g._action("refit_cell","")
	g._screen("pause")
	g._process(5.)
	check(g.energy==26. and g.cells.refit_id=="thread","solo pause freezes battery work")
	g._screen("play")
	key(g,KEY_Q)
	g.energy=17.
	g._write()
	g._title()
	g._continue()
	check(g.equipped=="recorder" and g.energy==17. and g.cells.read("thread")==26.,"saved charge retained for equipped and spare")
	g.energy=0.
	g._process(1.)
	check(is_zero_approx(g.energy),"finite cells do not passively regenerate")
	g.energy=0.
	for marker in g.nodes:
		if marker.kind=="altar" and marker.region=="school":
			g.player.position=marker.position+Vector3.UP
			break
	g.progress.school.read=["a","b"]
	g.progress.school.challenge=1
	g.cooldown=0.
	key(g,KEY_F)
	check(g.progress.school.solved,"school frequency puzzle remains solvable with empty cell")
	var c=g.coop
	c.poses["p1"]={"role":"listener","alive":true,"pos":Vector3(0,1,0)}
	c._host_fire("p1",{"g":"thread","d":[0.,0.,-1.]})
	check(c.poses.p1.get("signal_serial",0)==1 and c.remote_charge.p1.energy==89.,"host enforces valid starter spool and exact cost")
	c._host_field_op("p1",{"g":"thread","op":"refit"})
	c.shot_at.p1=-2000
	c._host_fire("p1",{"g":"thread","d":[0.,0.,-1.]})
	check(c.poses.p1.signal_serial==1,"host rejects fire during refit without trusting client timers")
	c._host_field_op("p1",{"g":"bell","op":"select"})
	check(c.remote_charge.p1.id=="thread","guest cannot equip locked tool")
	c.remote_charge.p1.at-=1600
	c._host_fire("p1",{"g":"thread","d":[0.,0.,-1.]})
	check(c.poses.p1.signal_serial==2 and c.remote_charge.p1.energy==89.,"host elapsed refit restores enough for next shot")
	c._host_field_op("p1",{"g":"recorder","op":"select"})
	check(c.remote_charge.p1.energy==100. and c.remote_charge.p1.cells.read("thread")<90.,"host maintains independent tool state")
	for ch in g.sound.get_children():
		if ch is AudioStreamPlayer:ch.stop();ch.stream=null
	g.queue_free()
	for i in 8:await process_frame
	print("FIELD LOADOUT CHECKS ",count," FAILURES ",failed)
	quit(1 if failed else 0)
