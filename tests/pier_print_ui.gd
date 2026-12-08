extends SceneTree
## Native game UI evidence. Clicks run real main action handlers, not mocks.
var g
var ui:CanvasLayer
var passes:=0
var fails:=0
var out:=""
func _initialize()->void:run.call_deferred()
func ck(ok:bool,name:String)->void:
	if ok:passes+=1
	else:fails+=1;printerr("FAIL ",name)
func button(id:String,arg:="")->Button:
	for n in ui.overlay.find_children("*","Button",true,false):
		if n.is_visible_in_tree() and n.get_meta("playtest_action","")==id and n.get_meta("playtest_arg","")==arg:return n
	return null
func act(id:String,arg:="")->void:
	var b:=button(id,arg)
	if not is_instance_valid(b) or b.disabled:ck(false,"visible and enabled "+id+" "+arg);return
	b.pressed.emit();await process_frame;await process_frame
func capture(name:String)->void:
	await create_timer(.26).timeout
	for n in 2:await process_frame
	if out.is_empty() or DisplayServer.get_name()=="headless":return
	await RenderingServer.frame_post_draw
	ck(root.get_texture().get_image().save_png(out.path_join(name+".png"))==OK,"save framebuffer "+name)
func text_list()->String:
	var copy:=""
	for n in ui.overlay.find_children("*","Label",true,false):
		if n.is_visible_in_tree():copy+=n.text+"\n"
	return copy
func resize_at(size0:Vector2i)->void:
	root.size=size0
	for i in 5:await process_frame

func run()->void:
	out=OS.get_environment("MONSOON_PIER_UI_PROOF")
	g=load("res://main.tscn").instantiate();root.add_child(g);await process_frame
	g.rpg.save_path="user://pier-ui-test-%s.json"%OS.get_process_id()
	g.lang="th";g.ui.set_language("th");g._new(true);g.player.set_physics_process(false)
	ui=g.ui;ui.motion_override=0
	# Native headless starts at 64×64. Exercise the normal window adapter
	# with real sizes, not an artificial override of the HUD child rect.
	await resize_at(Vector2i(1280,720))
	g._greet_mali()
	var body:Label=ui.overlay.find_child("FloatingDialogue",true,false)
	ck(is_instance_valid(body) and ui.overlay.find_children("*","PanelContainer",true,false).is_empty(),"speech text floats over unboxed gameplay")
	ck(body.get_theme_constant("outline_size")>=5 and body.modulate.a<1. and not body.text.is_empty(),"whole Thai phrase arrives with readable glyph halo and non-blocking reveal")
	await act("talk")
	var reply:Button=button("choice","listen")
	var theme:StyleBox=reply.get_theme_stylebox("normal")
	ck(root.content_scale_size==Vector2i(1280,720) and theme.form=="reply" and ui.speaker_layout_key,"raised desktop ferry-ticket replies use custom contour")
	await capture("01-floating-replies-th")
	await resize_at(Vector2i(560,720))
	reply=button("choice","listen")
	var face:Vector2=g.conversation_camera.unproject_position(g.merchant.to_global(g.merchant.COUNTER_FACE))
	var r:=reply.get_global_rect()
	var caption:=ui.overlay.find_child("FloatingDialogue",true,false) as Label
	ck(root.content_scale_size==Vector2i(560,720) and not ui.speaker_layout_key and r.position.y>ui.stage.size.y*.62 and root.get_visible_rect().encloses(r) and not r.has_point(face) and not r.intersects(caption.get_global_rect()),"portrait keeps reply in reach below face and clear of caption")
	ck(ui.overlay.find_children("*","PanelContainer",true,false).is_empty(),"portrait subtitles also have no backing plate")
	await resize_at(Vector2i(1280,720))
	g.rpg.fragments=14
	await act("choice","listen")
	ck(g.progress.stance=="listen" and g.screen=="shop","existing story results still save before shop")
	var buy:Button=button("buy","heal")
	ck(is_instance_valid(buy) and buy.disabled and "พลังชีวิตเต็มแล้ว" in text_list(),"shop explains blocked health item instead of hiding it")
	await act("inspect_goods","bell")
	ck(button("buy","heal")==null and not button("buy","bell").disabled and "เศษเทป" in text_list() and g.rpg.fragments==14,"one explicit buy action and price; inspecting costs nothing")
	await capture("02-supply-ticket-th")
	await act("buy","bell")
	ck(g.rpg.fragments==7 and g.progress.gear.has("bell") and button("buy","bell").disabled,"correct purchase takes seven fragments, displays owned, prevents duplicate")
	await act("resume")
	g._show_gear();await process_frame
	ck(button("equip","recorder").disabled,"equipped item caption and no redundant action")
	await act("inspect_goods","bell")
	await act("equip","bell")
	ck(g.equipped=="bell" and g.screen=="play","inspecting and equipping works through normal controls")
	g._screen("skills");await process_frame;await process_frame
	ck("ตอนนี้:  +0" in text_list() and "ขั้นถัดไป:  +4" in text_list(),"skill phase shows exact current and next rank bonus")
	await capture("03-field-tuning-th")
	await act("buy_skill","echo")
	ck(g.rpg.ranks.echo==1 and g.rpg.skill_points==0,"selected path still spends exactly one skill point")
	g._screen("play");ui.motion_override=1
	g._greet_mali()
	body=ui.overlay.find_child("FloatingDialogue",true,false)
	ck(body.modulate.a==1.,"reduced motion shows full text immediately")
	g.queue_free();for n in 6:await process_frame
	print("PIER PRINT UI ",passes," passed, ",fails," failed");quit(1 if fails else 0)
