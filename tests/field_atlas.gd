extends SceneTree
## Real game, route solver and live scene. Capture only takes place if explicitly
## requested on a rendered native client; null renderer is not visual evidence.
const Atlas:=preload("res://src/systems/field_atlas.gd")
var checks:=0
var fails:=0
var game
func _initialize()->void:work.call_deferred()
func ok(cond:bool,s:String)->void:
	checks+=1
	if not cond:fails+=1;printerr("FAIL ",s)
func frames()->void:
	for i in 3:await process_frame
func verify_early_layout()->void:
	var sheet:=Atlas.new()
	sheet.data={"markers":[{"id":"far","position":Vector3(0,0,190)}]}
	sheet.magnification=4.
	sheet.select("far",true)
	ok(sheet.selected_id=="far" and sheet.pan==Vector2.ZERO,"select before first layout remembers the pin without panning against a zero rectangle")
	root.add_child(sheet)
	sheet.size=Vector2(320,40) # Less than twice the old fixed 35px inset.
	var field:=sheet.gallery
	ok(field.size==sheet.size,"layout is valid in a compact strip without waiting for a rendered frame")
	ok(field.has_point(sheet._pt(Vector2(0,190))),"pending destination is revealed when compact layout is established")
	sheet.reset_view()
	sheet.zoom_by(4.)
	sheet.select("far",true)
	ok(field.has_point(sheet._pt(Vector2(0,190))),"select after zoom recentres off-screen pin at compact height")
	sheet.free()
func work()->void:
	verify_early_layout()
	var previous:=root.content_scale_size
	var size0:=root.size
	root.size=Vector2i(1280,720) # Dummy server starts smaller than the map controls.
	game=load("res://main.tscn").instantiate();root.add_child(game);await process_frame
	game.rpg.save_path="user://atlas-test-"+str(OS.get_process_id())+".json"
	game._new(true);game.set_process(false);game.player.set_physics_process(false);await physics_frame
	game._action("map","");await frames()
	var atlas:Control=game.ui.live_map
	var panel=atlas.get_parent().get_parent()
	ok(game.screen=="map" and panel.name=="VillageSurvey","actual map opens")
	ok(atlas.gallery.has_area(),"live chart projection ready before evaluating pan and selection")
	ok(atlas.data.roads==game.route_card.roads and atlas.data.canals==game.world.CANALS,"roads and canal geometry match world")
	ok(atlas.data.footprints.size()>20,"live bank-side building footprints surveyed")
	var done_count:=0
	for m:Dictionary in atlas.data.markers:
		if m.get("surveyed",false):done_count+=1
	ok(done_count==1,"hub stamped, remote districts not pre-discovered")
	game.progress.market.spawned=true;game._status()
	var marked:=false
	for m:Dictionary in atlas.data.markers:
		if m.id=="market":marked=bool(m.get("surveyed",false))
	ok(marked,"visiting market changes survey stamp without pretending to finish it")
	# Select actual side destination and tick the same buttons as an input device.
	var prev:int=panel.index;panel.cycle(2);ok(panel.index!=prev,"route list supports controller focus/advance")
	panel.track_button.pressed.emit();await frames();ok(game.route_card.target_id==str(panel.choices[panel.index].id) and game.route_card.enabled,"route bound to authorized action")
	game._action("guide_pin","market");ok(atlas.data.route_guidance.path.size()>2,"field route solved from collision-tested game graph")
	panel.guide_button.pressed.emit();await frames();ok(not game.route_card.enabled,"can stop route without unpinning")
	var key:=InputEventKey.new();key.pressed=true;key.keycode=KEY_EQUAL
	panel._input(key);ok(atlas.magnification>1.,"keyboard zoom")
	var base:float=atlas.magnification
	var pad:=InputEventJoypadButton.new();pad.button_index=JOY_BUTTON_RIGHT_SHOULDER;pad.pressed=true
	panel._input(pad);ok(atlas.magnification>base,"controller shoulder zoom")
	var stick:=InputEventJoypadMotion.new();stick.axis=JOY_AXIS_RIGHT_X;stick.axis_value=.9
	panel._input(stick);var pp:Vector2=atlas.pan;panel._process(.07)
	ok(pp!=atlas.pan,"right stick pans sheet")
	stick.axis_value=0;panel._input(stick);atlas.reset_view()
	# Cover clipping/focus at true logical compact/wide sizes, independent of a platform's stretch policy.
	for locale:String in ["th","en"]:
		game.lang=locale;game.ui.set_language(locale);game._screen("map");game._action("guide_pin","market")
		for viewport:Vector2i in [Vector2i(1280,720),Vector2i(390,844),Vector2i(844,390)]:
			root.size=viewport;root.content_scale_size=viewport
			await frames()
			atlas=game.ui.live_map;panel=atlas.get_parent().get_parent()
			ok(atlas.size.x<=viewport.x+1 and atlas.size.y>195.,"%s %s chart usable"%[locale,viewport])
			var box:=Rect2(Vector2.ZERO,Vector2(viewport))
			for b:Button in panel.find_children("*","Button",true,false):
				if b.is_visible_in_tree():
					ok(box.grow(1.).encloses(b.get_global_rect()),"fully on-screen button: "+locale+" "+str(viewport)+" "+b.text)
			ok(panel.picked.size.x>110,"destination has readable span "+str(viewport))
			ok(panel.caption.text==game._objective(),"review current mission on atlas")
			if DisplayServer.get_name()!="headless":
				await RenderingServer.frame_post_draw
				ok(atlas.pin_pixels.has("market"),"market is in camera")
				var pos:Vector2=atlas.pin_pixels.market
				var touch:=InputEventScreenTouch.new();touch.index=0;touch.position=pos
				touch.pressed=true;atlas._gui_input(touch);touch.pressed=false;atlas._gui_input(touch);await frames()
				ok(game.route_card.target_id=="market" and game.route_card.enabled,"touch tracks real landmark")
				var hub:Vector2=atlas.pin_pixels.hub
				atlas.activate_at(hub);ok(panel.inspected=="hub" and panel.track_button.disabled,"recorded non-route landmark inspect without route change")
				atlas.activate_at(atlas.pin_pixels.market);await frames()
				if not OS.get_environment("MONSOON_ATLAS_PROOF").is_empty():
					await RenderingServer.frame_post_draw
					var name:="%s/atlas-%s-%dx%d.png"%[OS.get_environment("MONSOON_ATLAS_PROOF"),locale,viewport.x,viewport.y]
					ok(root.get_texture().get_image().save_png(name)==OK,"save verified viewport image")
	game._action("resume","");ok(game.screen=="play" and game.player.active,"return control to gameplay")
	root.size=size0;root.content_scale_size=previous
	game.queue_free();await frames()
	print("FIELD ATLAS CHECKS ",checks," FAILURES ",fails)
	quit(1 if fails else 0)
