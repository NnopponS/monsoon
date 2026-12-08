extends SceneTree
## Regression for narrow pause/help controls and controller focus.
var checks:=0
var failures:=0
var app:Node
var out:=""
func _initialize()->void:run.call_deferred()
func check(ok:bool,key:String)->void:
	checks+=1
	if not ok:failures+=1;printerr("FAIL ",key)
func frames()->void:
	for n in 5:await process_frame
func view_size(res:Vector2i)->void:
	# Explicitly exercises the GUI with each logical surface. Hardware DPR/play
	# projection are separate from the layout and covered by the graphics probe.
	root.size=res
	root.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_EXPAND
	root.content_scale_size=res
	await frames()
func check_width(local:String)->void:
	var pane:ScrollContainer=app.ui.overlay.find_children("*","ScrollContainer",true,false)[0]
	var view:=pane.get_global_rect()
	var stage_rect:Rect2=app.ui.stage.get_global_rect()
	check(view.position.x>=stage_rect.position.x-1. and view.end.x<=stage_rect.end.x+1., "%s %s scroll surface inside window: %s vs %s" % [local,app.screen,view,stage_rect])
	var bars:=pane.get_v_scroll_bar()
	var right:=view.end.x-(bars.size.x if bars.visible else 0.)
	var issues:=PackedStringArray()
	for item in pane.find_children("*","Control",true,false):
		if not item is Label and not item is Button:continue
		if not item.is_visible_in_tree():continue
		var bounds:Rect2=item.get_global_rect()
		if bounds.position.x<view.position.x-1. or bounds.end.x>right+1.:
			issues.append(String(item.text)+" @ "+str(bounds)+" vs "+str(view))
	check(issues.is_empty(),"%s %s horizontal clip: %s" % [local,app.screen,"; ".join(issues)])
func click(at:Vector2)->void:
	var motion:=InputEventMouseMotion.new()
	motion.position=at;motion.global_position=at
	root.push_input(motion,true)
	for down in [true,false]:
		var event:=InputEventMouseButton.new()
		event.position=at;event.global_position=at;event.button_index=MOUSE_BUTTON_LEFT;event.pressed=down
		event.button_mask=MOUSE_BUTTON_MASK_LEFT if down else 0
		root.push_input(event,true)
func confirm_pad()->void:
	for down in [true,false]:
		var event:=InputEventJoypadButton.new()
		event.button_index=JOY_BUTTON_A;event.pressed=down;event.device=0
		root.push_input(event,true)
func snap(shot:String)->void:
	if DisplayServer.get_name()=="headless" or out.is_empty():return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(shot+".png"))
func run()->void:
	out=OS.get_environment("MONSOON_PAUSE_EVIDENCE")
	app=load("res://main.tscn").instantiate();root.add_child(app);await frames()
	app.rpg.save_path="user://pause-help-%d.json"%OS.get_process_id()
	for local in ["th","en"]:
		await view_size(Vector2i(390,844))
		app.lang=local;app.ui.set_language(local)
		app._screen("pause");await frames()
		check_width(local)
		var resume:Button=app.ui.overlay.find_children("*","Button",true,false).filter(func(n:Button):return n.get_meta("playtest_action","")=="resume")[0]
		check(resume.is_visible_in_tree() and not resume.disabled,local+" resume remains actionable")
		await snap(local+"-pause-390x844")
		var help_button:Button=app.ui.overlay.find_children("*","Button",true,false).filter(func(n:Button):return n.get_meta("playtest_action","")=="help")[0]
		click(help_button.get_global_rect().get_center());await frames()
		check(app.screen=="help",local+" reaches real controls screen")
		check_width(local);await snap(local+"-help-390x844")
		await view_size(Vector2i(844,390))
		check_width(local)
		var sc:ScrollContainer=app.ui.overlay.find_children("*","ScrollContainer",true,false)[0]
		var back:Button=app.ui.overlay.find_children("*","Button",true,false)[0]
		back.grab_focus();await frames()
		check(back.get_global_rect().end.y<=sc.get_global_rect().end.y+1.,local+" focused Back scrolls into landscape view")
		await snap(local+"-help-844x390")
		confirm_pad();await frames()
		check(app.screen=="pause",local+" controls returns to prior pause menu")
		check_width(local)
		await view_size(Vector2i(390,844))
		app.ui.set_coop_status({"state":"connected","active":true,"count":2,"capacity":4,"code":"A6Y7BC"})
		await frames()
		check_width(local)
		app.ui.set_coop_status({"state":"idle"})
	app.queue_free();await frames()
	print("PAUSE HELP LAYOUT ",checks," checks | ",failures," failures")
	quit(int(failures>0))
