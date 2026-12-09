extends SceneTree
## Real main.tscn and rendered HUD buttons. Positions/old quest progress/cleared
## waves are scripted fixtures; this is not a paced human run or browser playtest.
const IDS := ["ack","far_shore","childhood","kla","father","fon","recordings"]
const FOUR := ["archive","broadcast","silence","witness"]
const LAST_LINE := "พี่ไม่ต้องมาตามผมก็ได้ แค่กลับบ้านให้ถึงก็พอ"
const SIDE := ["icehouse","looms","battery","relay"]

var g
var ok_count := 0
var fail_count := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok:bool, label:String)->bool:
	if ok: ok_count+=1
	else: fail_count+=1; printerr("FAIL NARRATIVE: ",label)
	return ok

func settle(turns:int=3)->void:
	for n in turns: await process_frame

func find_btn(action:String, arg:String="")->Button:
	if not is_instance_valid(g.ui): return null
	for node in g.ui.find_children("*","Button",true,false):
		if node is Button and node.is_visible_in_tree() and not node.disabled and node.get_meta("playtest_action","")==action:
			if arg.is_empty() or node.get_meta("playtest_arg","")==arg: return node
	return null

func buttons(action:String="choice")->Array[String]:
	var out:Array[String]=[]
	for node in g.ui.find_children("*","Button",true,false):
		if node is Button and node.is_visible_in_tree() and not node.disabled and node.get_meta("playtest_action","")==action:
			out.append(str(node.get_meta("playtest_arg","")))
	out.sort()
	return out

func click(action:String, arg:String="")->bool:
	var b:=find_btn(action,arg)
	if not is_instance_valid(b): return false
	b.pressed.emit()
	await settle()
	return true

func lectern(id:String,kind:String="narrative",include_hidden:bool=false)->Dictionary:
	for m in g.nodes:
		if str(m.id)==id and str(m.kind)==kind and (include_hidden or m.decor.visible):return m
	return {}

func press_key(key:int)->void:
	for is_down in [true,false]:
		var e:=InputEventKey.new()
		e.physical_keycode=key
		e.keycode=key
		e.pressed=is_down
		root.push_input(e)
	await settle()

func use_marker(id:String,kind:String="narrative")->bool:
	var at:=lectern(id,kind)
	if at.is_empty():return false
	var point:Vector3=Vector3(at.position)+Vector3.UP*(.88 if kind=="narrative" else .65)
	var space:=root.world_3d.direct_space_state
	for offset:Vector3 in [Vector3(0,0,2.4),Vector3(1.8,0,1.5),Vector3(-1.8,0,1.5),Vector3(0,0,-2.4),Vector3(2.4,0,0),Vector3(-2.4,0,0)]:
		var feet:=Vector3(point.x,.10,point.z)+offset
		var eye:=feet+Vector3.UP*1.61
		var dir:=eye.direction_to(point)
		var cast:=PhysicsRayQueryParameters3D.create(eye,point-dir*.105,1,[g.player.get_rid()])
		cast.hit_from_inside=true
		if not space.intersect_ray(cast).is_empty():continue
		g.player.position=feet;g.player.velocity=Vector3.ZERO
		g.player.yaw=atan2(-dir.x,-dir.z);g.player.pitch=asin(dir.y)
		g.player.rotation.y=g.player.yaw;g.player.camera.rotation.x=g.player.pitch
		await physics_frame
		if g._interaction_focus().get("id","")!=id:continue
		await press_key(KEY_E)
		return true
	return false

func all_labels()->String:
	var lines:Array[String]=[]
	for n in g.ui.find_children("*","Label",true,false):
		if n is Label and n.is_visible_in_tree() and not n.text.is_empty():lines.append(str(n.text))
	return "\n".join(lines)

func previous_chapters_fixture()->void:
	for region in ["market","school","pump","tower"]:g.progress[region]["done"]=true
	var ledger:Dictionary=g.progress.get("districts",{})
	for id in SIDE:ledger[id]={"id":id,"done":true}
	g.progress["districts"]=ledger
	g.progress["stance"]="listen"
	g.final_wave=3
	g.final_alive=0
	g._refresh_marks()

func new_scene(suffix:String)->bool:
	if is_instance_valid(g):
		for child in g.sound.get_children():
			if child is AudioStreamPlayer:
				child.stop();child.stream=null
		g.queue_free()
		await settle(5)
	var scene:PackedScene=load("res://main.tscn")
	if scene==null:return false
	g=scene.instantiate()
	root.add_child(g)
	await settle()
	if not is_instance_valid(g.ui) or not is_instance_valid(g.player):return false
	g.rpg.save_path="user://narrative-qa-%d-%s.json"%[OS.get_process_id(),suffix]
	var started:=await click("new")
	if not started and await click("review_new_run"):
		# The shared user checkpoint may make the title screen offer Continue plus
		# a review step before the real Begin action. Exercise that same visible
		# replacement flow rather than depending on a clean user profile.
		started=await click("new")
	return started and g.screen=="play"

func leave_dialogue()->void:
	if g.screen in ["choice","dialogue"]:
		if not await click("choice","narr:rush"):await press_key(KEY_ESCAPE)
	await settle()

func start_signal()->bool:
	if g.screen!="play":await leave_dialogue()
	if not await use_marker("recordings"):return false
	return await click("choice","narr:signal")

func gather(order:Array,fon_verb:String)->void:
	for id in order:
		if g.screen!="play":await leave_dialogue()
		var used:=await use_marker(id)
		check(used,"can reach authored story beat with normal E: "+id)
		if not used: continue
		check(not buttons().is_empty(),"real choices mounted for "+id)
		if id=="ack":
			check(all_labels().contains("ช่องตอบกลับฝั่งไกลยังว่าง"),"false acknowledgement warns that the far-bank slot is blank")
		var action:="narr:seal" if id=="recordings" else (fon_verb if id=="fon" else "narr:listen")
		check(await click("choice",action),"authored response accepted at "+id)
		if g.screen!="play":await leave_dialogue()
	check(g.progress.narrative.seen.size()==7,"all seven real clues found in a varied order")
	check(g.progress.narrative.decisions.get("recordings","")=="care","sealed recordings are preserved with care")

func transmit_valid()->void:
	for step in ["narr:tap","narr:tap","narr:wait","narr:tap","narr:transmit"]:
		check(await click("choice",step),"player can send "+step)
	check(g.progress.narrative.signal==["tap","tap","wait","tap"],"valid remote reply persisted")

func run()->void:
	if not check(await new_scene("baseline"),"main scene loads and its real Begin button starts gameplay"): quit(1);return
	var road_count:=0
	for row in g.world.roads:
		if row is Array and row.size()>=3 and row[0] is Vector2 and row[1] is Vector2 and float(row[2])>=2.:road_count+=1
	check(road_count>=18,"world exports expanded curved road segments to the map")
	check(is_equal_approx(g.player.position.z,12.0) and is_zero_approx(g.player.yaw),"near-identical z=12 north-facing spawn for visual comparison")
	for id in IDS:check(not lectern(id,"narrative",true).is_empty(),"authored narrative marker exists: "+id)

	previous_chapters_fixture()
	check(await use_marker("last","finale"),"living scene uses the real finale marker with E")
	var baseline:=buttons()
	var expected:=FOUR.duplicate();expected.sort()
	for id in expected:check(baseline.has(id),"preserves original unlocked ending: "+id)
	check(baseline==expected,"exactly the four original unlocked endings before the new optional route")
	check(all_labels().contains(LAST_LINE),"the last tape’s exact Thai line is visible before choosing an ending")
	g.ui.action.emit("choice","last_reply")
	await settle()
	check(g.rpg.active and str(g.progress.get("ending","")).is_empty(),"guard rejects direct fifth choice before acknowledgement and consent")

	check(await click("choice","witness"),"four yards including two tower signal sites plus listening unlock the Witness epilogue")
	check(g.screen=="ending" and g.progress.ending=="witness","the infrastructure-backed Witness route concludes")
	check(all_labels().contains("อีกคนก็ขอพูดบ้าง") and not all_labels().contains("หอดูดาว"),"second voice answers without claiming unrestored observatory or press")

	if not check(await new_scene("completed"),"independent playthrough starts without reusing prior route state"):quit(1);return
	previous_chapters_fixture()
	# Consent is immutable once a committed response is saved. Prove both
	# branches in distinct real runs, in two different clue orders.
	await gather(["far_shore","childhood","ack","father","kla","fon","recordings"],"narr:mark")
	check(await start_signal(),"careful clues unlock visible acknowledgement radio action")
	check(not is_instance_valid(find_btn("choice","narr:transmit")),"transmit not offered until four beats entered")
	for i in 4:check(await click("choice","narr:tap"),"wrong cadence knock "+str(i+1))
	check(await click("choice","narr:transmit"),"wrong cadence can be tried safely")
	check(all_labels().contains("ฝั่งนี้ดัง แต่ฝั่งไกลไม่ตอบ") and g.screen=="choice","wrong cadence gives exact local click/no far-bank answer feedback")
	check(g.progress.narrative.signal.is_empty() and g.rpg.active,"wrong cadence does not commit a reply; player can retry")
	await transmit_valid()
	check(g.progress.narrative.decisions.get("fon","")!="care","mark is not substituted for recording consent")
	check(await use_marker("fon") and await click("choice","narr:listen"),"can reread Fon without rewriting earlier decision")
	check(g.progress.narrative.decisions.get("fon","")!="care","consent decision cannot be overwritten by a later reread")
	check(await use_marker("last","finale"),"normal finale still available with unconsented voice")
	check(not buttons().has("last_reply"),"all clues and correct signal cannot bypass Fon consent")

	if not check(await new_scene("consented"),"fresh playthrough allows a different Fon decision"):quit(1);return
	previous_chapters_fixture()
	await gather(["recordings","father","ack","childhood","far_shore","kla","fon"],"narr:listen")
	check(g.progress.narrative.decisions.get("fon","")=="care" and g.progress.narrative.decisions.get("recordings","")=="care","Fon care and explicitly sealed recordings both persisted")
	check(await start_signal(),"private receiver works after reverse clue order")
	await transmit_valid()
	var saved_story:Dictionary=g.progress.narrative.duplicate(true)
	await press_key(KEY_ESCAPE)
	check(g.screen=="pause","normal pause opens between private radio and finale")
	check(await click("quit_to_title"),"normal title exit writes current story")
	check(await click("continue") and g.screen=="play","normal Continue reloads story expedition")
	check(g.progress.narrative==saved_story,"all seven clues, consent and valid reply survive actual save/continue")
	previous_chapters_fixture() # reestablish shortened finale-wave fixture after resume
	check(await use_marker("last","finale"),"open ending selection after consent and reload")
	check(all_labels().contains(LAST_LINE),"the actual final decision card repeats the verbatim Thai last line")
	check(buttons().has("last_reply"),"valid cadence plus consent unlocks fifth ending option")
	for id in FOUR:check(buttons().has(id),"optional fifth preserves original option "+id)
	check(await click("choice","last_reply"),"fifth ending selected using actual visible HUD button")
	check(g.screen=="ending" and g.progress.get("ending","")=="last_reply" and not g.rpg.active,"fifth ending marks expedition resolved")
	for ch in g.sound.get_children():
		if ch is AudioStreamPlayer:ch.stop();ch.stream=null
	g.queue_free()
	await settle(8)
	print("NARRATIVE BLACK BOX ",ok_count," passed, ",fail_count," failed")
	quit(0 if fail_count==0 else 1)
