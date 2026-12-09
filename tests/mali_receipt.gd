extends SceneTree
var game
var npc
var checks:=0
var failures:=0
var out:=""
func _initialize()->void:run.call_deferred()
func ck(value:bool,what:String)->void:
	checks+=1
	if not value:failures+=1;printerr("FAIL ",what)
func frames()->void:
	for i in 3:await process_frame
func key(k:Key)->void:
	for down:bool in [true,false]:
		var e:=InputEventKey.new();e.pressed=down;e.keycode=k;e.physical_keycode=k
		root.push_input(e,true)
func hit(id:String,arg:="")->void:
	for b:Button in game.ui.overlay.find_children("*","Button",true,false):
		if b.is_visible_in_tree() and not b.disabled and b.get_meta("playtest_action","")==id and b.get_meta("playtest_arg","")==arg:
			b.grab_focus();key(KEY_ENTER);await frames();return
	ck(false,"visible action "+id+"/"+arg)
func visit()->void:
	var look_at:Vector3=npc.to_global(Vector3(.10,1.57,.72))
	var focused:=false
	for candidate:Vector3 in [Vector3(.65,0,2.55),Vector3(1.2,0,2.28),Vector3(-.6,0,2.83),Vector3(.25,0,2.61)]:
		var feet:Vector3=npc.to_global(candidate)
		game.player.global_position=feet
		var aim:Vector3=(feet+Vector3.UP*1.61).direction_to(look_at)
		game.player.yaw=atan2(-aim.x,-aim.z);game.player.pitch=asin(aim.y)
		game.player.rotation.y=game.player.yaw;game.player.camera.rotation.x=game.player.pitch
		await physics_frame
		if game._interaction_focus().get("id","")=="mali":
			focused=true
			break
	ck(focused,"body is real focused merchant")
	key(KEY_E);await frames()
	ck(game.screen=="shop" and game.ui.modal_data.has("speaker"),"E opens actual counter conversation")
func ledger_action(id:String)->void:
	for b:Button in game.market_ledger.panel.find_children("*","Button",true,false):
		if b.is_visible_in_tree() and not b.disabled and b.get_meta("playtest_arg","")==id:
			b.grab_focus();key(KEY_ENTER);await frames();return
	ck(false,"visible dossier action "+id)

func compare_cross_pair() -> bool:
	var pin_by_document:={}
	for row:Dictionary in game.market_ledger.DEDUCTION.view(game.market_ledger.deduction_snapshot(),game.lang).pins:
		if not pin_by_document.has(str(row.document)):pin_by_document[str(row.document)]=str(row.id)
	for pair in [["ferry_notice","ice_receipt"],["bus_strip","ferry_notice"],["bus_strip","ice_receipt"]]:
		if not pin_by_document.has(pair[0]) or not pin_by_document.has(pair[1]):continue
		await ledger_action("pin:"+pin_by_document[pair[0]])
		await ledger_action("pin:"+pin_by_document[pair[1]])
		await ledger_action("compare_pins")
		return game.market_ledger.DEDUCTION.view(game.market_ledger.deduction_snapshot(),game.lang).comparison_satisfied
	return false

func snap(id:String)->void:
	if out.is_empty() or DisplayServer.get_name()=="headless":return
	await RenderingServer.frame_post_draw
	var im:=root.get_texture().get_image()
	ck(im.save_png(out.path_join("mali-"+id+".png"))==OK,"save actual playable frame: "+id)
func run()->void:
	out=OS.get_environment("MONSOON_MALI_PROOF")
	game=load("res://main.tscn").instantiate();root.add_child(game);await frames()
	game.rpg.save_path="user://mali-receipt-%d.json"%OS.get_process_id()
	game._new(true);game.player.set_physics_process(false)
	npc=game.merchant;npc.set_process(false)
	var rig:Skeleton3D=npc.get_node("MaliSkeleton")
	var crease=npc._slip_fold
	ck(crease.get_parent().get_parent().bone_name=="Hand.R","receipt follows actual right wrist")
	await visit();await hit("resume")
	# The player stands at the counter in their own camera. Pin simulation time
	# to compare poses, not to advance the campaign or change art for capture.
	npc._hello=-1.;npc._activity_mix=1.;npc._t=.1;npc._process(0.)
	var base:=float(crease.rotation.x);await snap("01-open")
	npc._t=2.6;npc._process(0.);var folded:=float(crease.rotation.x);await snap("02-fold")
	ck(absf(folded-base)>1.6,"crease physically folds paper while working")
	for action:String in ["listen","preserve"]:
		var loc: String = "en" if action=="listen" else "th"
		game.lang=loc;game.ui.set_language(loc);await visit();await hit("talk");await hit("choice",action)
		ck(game.progress.stance==action and game.screen=="shop" and not game.ui.modal_data.has("speaker"),"decision still saves and opens real supplies: "+action)
		ck(npc._pending_reply==action and npc._reply_elapsed<0.,"reply is not wasted behind shop: "+action)
		await hit("resume");npc._process(.8);rig.force_update_all_bone_transforms()
		ck(game.screen=="play" and npc._reply==action and npc._pending_reply.is_empty(),"distinct physical response when counter closes: "+action)
		if action=="listen":ck(absf(rig.get_bone_pose_rotation(rig.find_bone("UpperArm.L")).z)>.10,"points to the bank with left arm")
		else:ck(absf(rig.get_bone_pose_rotation(rig.find_bone("Forearm.R")).x)>.12,"folds slip protectively to her body")
		await snap("03-"+action)
		npc._process(3.);ck(npc._reply_elapsed<0.,"one-shot settles")
		await visit()
		ck("far bank" in game.ui.modal_data.body if loc=="en" else "ไม่ต้องลงชื่อ" in game.ui.modal_data.body,"recognizes your promise in "+loc)
		await snap("04-remembered-"+loc)
		await hit("resume")
		await visit();ck(game.ui.modal_data.body==npc.dialogue(loc,game._restored()),"contextual acknowledgement doesn't repeat forever");await hit("resume")
	await visit()
	await hit("inspect_market_ledger")
	ck(game.screen=="ledger" and game.ledger_from_mali,"Mali’s own dialogue opens actual 3D evidence")
	key(KEY_E);key(KEY_E);await frames()
	ck(game.market_ledger.stage==2,"pressing E reveals the folded receipt and transit stamp")
	for id:String in ["inspect:bus_strip","mark","turn","mark","turn","mark"]:
		await ledger_action(id)
	game.market_ledger.deduction_state=game.market_ledger.DEDUCTION.pin(game.market_ledger.deduction_state,"ice_receipt",Vector2(.5,.2))
	await ledger_action("compare")
	ck(await compare_cross_pair(),"Mali dossier compares explicit cross-document pins")
	await ledger_action("choose:passengers_confirmed")
	ck(game.screen=="ledger" and game.progress.market.read.is_empty() and npc._notice_elapsed<0.,"rejecting an overclaim does not cut away or make Mali approve it")
	await ledger_action("choose:lower_supply")
	ck(game.screen=="ledger" and game.progress.market.read.is_empty(),"verified comparison still waits for filing privacy choice")
	await ledger_action("confirm")
	await ledger_action("continue")
	await ledger_action("file:route_only")
	ck(game.screen=="shop" and game.progress.market.read==["market-note-0"],"copy returns to Mali with exactly one actual proof")
	ck("รอยนิ้วมือฝากไว้กับป้า" in game.ui.modal_data.body and npc._proof_nod,"filed policy selects true localized acknowledgment and restrained nod")
	ck(game.ui.playtest_button_center("inspect_market_ledger").is_empty(),"no replay of already recorded proof")
	npc._process(.43);rig.force_update_all_bone_transforms()
	ck(rig.get_bone_pose_position(rig.find_bone("Iris.R")).y<-.003,"eyes move to receipt before facial recognition")
	npc._process(.81);rig.force_update_all_bone_transforms()
	var left:=rig.get_bone_pose_position(rig.find_bone("Brow.L")).y-rig.get_bone_rest(rig.find_bone("Brow.L")).origin.y
	var right:=rig.get_bone_pose_position(rig.find_bone("Brow.R")).y-rig.get_bone_rest(rig.find_bone("Brow.R")).origin.y
	ck(left>right+.004,"asymmetric reaction moves brows via skinned bones")
	var eyes_y:=rig.get_bone_pose_scale(rig.find_bone("Eyes.L")).y
	ck(eyes_y>.2,"blink was not forced to a squash on evidence")
	ck(game.conversation_camera.current,"Mali’s shot is active for explanation")
	await snap("05-proof-reaction")
	await hit("resume");await visit()
	ck(not ("รอยนิ้วมือฝากไว้กับป้า" in game.ui.modal_data.body),"greeting does not repeat after every visit")
	await hit("resume")
	npc.remember_reply("preserve");game._new(true)
	ck(npc._pending_reply.is_empty() and npc.welcome("th",0)==npc.dialogue("th",0),"new run never remembers another expedition")
	var p:String=game.rpg.save_path
	game.queue_free();await frames()
	for suffix in ["",".bak",".tmp"]:
		if FileAccess.file_exists(p+suffix):DirAccess.remove_absolute(ProjectSettings.globalize_path(p+suffix))
	print("MALI RECEIPT ",checks," checks | ",failures," failures");quit(int(failures>0))
