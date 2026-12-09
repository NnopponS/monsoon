extends SceneTree
## Checks the real market set, not a turntable. Graphical invocation optionally
## writes 4 final screenshots; headless asserts composition, lifecycle and input.
var game
var n:=0
var failures:=0
func _initialize()->void:run.call_deferred()
func ck(ok:bool, title:String)->void:
	n+=1
	if not ok:failures+=1;printerr("FAIL ",title)
func settle(count:int=5)->void:
	for i in count:await process_frame
func bounds()->Rect2:return root.get_visible_rect()
func match_button(id:String,arg:String="")->Button:
	for b:Button in game.ui.overlay.find_children("*","Button",true,false):
		if b.is_visible_in_tree() and b.get_meta("playtest_action","")==id and b.get_meta("playtest_arg","")==arg:return b
	return null
func inspect(label:String)->void:
	var vp:=bounds()
	var lens:Camera3D=game.conversation_camera
	var face:Vector2=lens.unproject_position(game.merchant.to_global(game.merchant.COUNTER_FACE))
	var face_x:=face.x/vp.size.x;var face_y:=face.y/vp.size.y
	var right_rail:bool=game.ui.speaker_counter_rail_key
	ck(vp.has_point(face) and face_y>=.19 and face_y<=.43 and (face_x<.54 if right_rail else absf(face_x-.5)<.08),"face in composition "+label+": "+str(Vector2(face_x,face_y)))
	var face_bounds:=Rect2(face-Vector2(15,22),Vector2(30,44))
	for b:Button in game.ui.overlay.find_children("*","Button",true,false):
		if b.is_visible_in_tree():
			ck(b.size.y>=44 and vp.grow(1.).encloses(b.get_global_rect()) and not b.get_global_rect().intersects(face_bounds),"button touch/face-safe "+label+": "+b.text)
	var line:Label=game.ui.overlay.find_child("FloatingDialogue",true,false)
	ck(vp.grow(1.).encloses(line.get_global_rect()) and not line.get_global_rect().intersects(face_bounds) and line.get_visible_line_count()==line.get_line_count(),"unclipped floating subtitle "+label)
	var out:=OS.get_environment("MONSOON_MALI_STAGE_PROOF")
	if not out.is_empty() and DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		var im:=root.get_texture().get_image()
		ck(im.save_png(out.path_join(label+".png"))==OK,"actual frame saved "+label)
func run()->void:
	game=load("res://main.tscn").instantiate();root.add_child(game);await settle()
	game.rpg.save_path="user://mali-stage-%d.json"%OS.get_process_id()
	game._new(true);game.player.set_physics_process(false)
	game.player.reduced_motion=true
	game.field_holstered=true;game._write()
	var original_save:=FileAccess.get_file_as_string(game.rpg.save_path)
	var base:=root.content_scale_size
	var face:Transform3D=game.player.global_transform
	for res:Vector2i in [Vector2i(1280,720),Vector2i(844,390),Vector2i(640,360),Vector2i(390,844)]:
		root.size=res;await settle()
		for lang:String in ["en","th"]:
			game.lang=lang;game.ui.set_language(lang);game._greet_mali();await settle()
			var id:="%d-by-%d-%s"%[res.x,res.y,lang]
			ck(root.content_scale_size==res and game.player.global_transform==face,"real modal scope / player untouched "+id)
			await inspect("counter-"+id)
			game._dialogue_choice();await settle()
			ck(game.merchant._counter_reduced and not (game.merchant._counter_move and game.merchant._counter_move.is_valid()),"reduced motion cuts statically "+id)
			await inspect("question-"+id)
			# Worst-case verified caption only, not a synthetic admission of
			# evidence into the campaign. The separate receipt test drives it.
			game._screen("play")
			var long_line:="เรือโดยสารเที่ยวสุดท้ายงด แต่ข้าวสารสามกระสอบยังไปถึงท่าล่าง มีคนรับของจริง ส่วนใครกลับถึงบ้าน ป้าตอบไม่ได้" if lang=="th" else "The last passenger ferry was canceled. Three sacks of rice still reached the lower landing. Somebody took them in. Who made it home? I can’t tell you."
			game.merchant.notice_evidence(long_line,"recognize")
			game._greet_mali();await settle()
			await inspect("long-proof-"+id)
			game._screen("play");await settle()
			ck(game.field_holstered and game.recorder.lowered and FileAccess.get_file_as_string(game.rpg.save_path)==original_save,"same exact holster/checkpoint through staged UI "+id)
			ck(root.content_scale_size==base and game.player.camera.current and game.player.active and not game.merchant._conversation,"control and projection restore "+id)
	root.size=Vector2i(1280,720);game.player.reduced_motion=false;game._greet_mali();await settle()
	var before:Vector3=game.conversation_camera.global_position
	game._dialogue_choice()
	ck(game.conversation_camera.global_position.is_equal_approx(before),"asking a question reuses current shot without position snap")
	await settle(51)
	ck(not game.conversation_camera.global_position.is_equal_approx(before),"camera naturally reaches question composition")
	match_button("choice","preserve").grab_focus();root.size=Vector2i(390,844);await settle()
	ck(root.gui_get_focus_owner()==match_button("choice","preserve"),"orientation keeps selected action, not the first")
	game._screen("play")
	game.merchant.notice_evidence("Somebody signed. I can’t tell you who.", "acknowledge")
	game._greet_mali();await settle()
	ck(game.merchant._counter_kind=="proof" and "Somebody signed" in game.ui.overlay.find_child("FloatingDialogue",true,false).text,"actual callback is read by proof lens")
	ck(game.merchant._proof_nod,"filed proof gets a restrained acknowledgment")
	game._screen("play");await settle()
	ck(game.conversation_camera==null and not root.size_changed.is_connected(game.merchant._on_counter_viewport),"no orphan camera or resize signal after leaving")
	# Real controller transitions across the desk should not briefly restore
	# a letterboxed world canvas or create stale campaign state.
	var natural_size:=root.content_scale_size
	game._greet_mali();await settle()
	var compact_size:=root.content_scale_size
	var inspect_button:=match_button("inspect_market_ledger")
	ck(is_instance_valid(inspect_button),"visible proof action is available for unfiled case")
	if is_instance_valid(inspect_button):inspect_button.pressed.emit()
	await settle()
	ck(game.screen=="ledger" and root.content_scale_size==compact_size and game.player.camera.current,"same scoped fit through evidence; original world camera restored below desk")
	game.market_ledger.turn("close");await settle()
	ck(game.screen=="shop" and root.content_scale_size==compact_size and game.player.transform==face,"opening/canceling desk does not move player or rescale again")
	var p:String=game.rpg.save_path
	game.queue_free();await settle()
	ck(root.content_scale_size==natural_size,"unloading Mali scene releases temporary resize and active lens without a teardown error")
	for suffix in ["",".tmp",".bak"]:
		if FileAccess.file_exists(p+suffix):DirAccess.remove_absolute(ProjectSettings.globalize_path(p+suffix))
	print("MALI STAGE ",n," CHECKS | ",failures," FAILURES")
	quit(int(failures>0))
