extends SceneTree
## QA geometry for an already-localized, touch-shaped viewport. It does not change production projection.
var game:Node
var checks:=0
var bad:=0
func _initialize()->void:run.call_deferred()
func check(ok:bool,why:String)->void:
	checks+=1
	if not ok:bad+=1;printerr("FAIL ",why)
func frames(count:=7)->void:
	for i in count:await process_frame
func choose(id:String)->void:
	var pos:Array=game.ui.playtest_button_center(id)
	if pos.size()!=2:return
	var at:=Vector2(pos[0],pos[1])
	for down in [true,false]:
		var e:=InputEventScreenTouch.new();e.index=2;e.position=at;e.pressed=down
		root.push_input(e,true)
		var m:=InputEventMouseButton.new();m.position=at;m.global_position=at;m.button_index=MOUSE_BUTTON_LEFT;m.pressed=down;m.device=InputEvent.DEVICE_ID_EMULATION
		m.button_mask=MOUSE_BUTTON_MASK_LEFT if down else 0
		root.push_input(m,true)
func test_bounds(subject:Control,tag:String,minimum_count:int)->void:
	var found:=0
	var box:=Rect2(Vector2.ZERO,Vector2(root.content_scale_size))
	for b:Button in subject.find_children("*","Button",true,false):
		if not b.is_visible_in_tree() or b.disabled:continue
		found+=1
		var r:=b.get_global_rect()
		check(box.encloses(r) and r.size.y>=43.,tag+" playable button "+str(b.text)+" "+str(r))
	check(found>=minimum_count,tag+" exposes at least "+str(minimum_count)+" choices")
func reground(res:Vector2i)->void:
	root.size=res;root.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_EXPAND;root.content_scale_size=res
	await frames()
func save(n:String)->void:
	if DisplayServer.get_name()=="headless" or OS.get_environment("MONSOON_PORTRAIT_DIR").is_empty():return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OS.get_environment("MONSOON_PORTRAIT_DIR").path_join(n+".png"))
func run()->void:
	game=load("res://main.tscn").instantiate();root.add_child(game);await frames()
	game.rpg.save_path="user://touch-receipt-%d.json"%OS.get_process_id()
	game.ui.touch_enabled=true
	for locale in ["en","th"]:
		game.lang=locale;game.ui.set_language(locale)
		game._new(true);await frames()
		game.player.set_physics_process(false);game.player.release()
		for dims in [Vector2i(390,844),Vector2i(844,390)]:
			await reground(dims)
			game._greet_mali();await frames()
			var screen_tag:="%s-%dx%d" %[locale,dims.x,dims.y]
			test_bounds(game.ui.overlay,screen_tag+" four greeting responses",4)
			var caption:Label=game.ui.overlay.find_child("FloatingDialogue",true,false)
			var lens:Camera3D=game.conversation_camera
			var face:Vector2=lens.unproject_position(game.merchant.to_global(Vector3(.0,1.644,.037)))
			var separation:=true
			for b:Button in game.ui.overlay.find_children("*","Button",true,false):
				if b.is_visible_in_tree() and (b.get_global_rect().intersects(caption.get_global_rect()) or b.get_global_rect().has_point(face)):
					separation=false
			check(separation,screen_tag+" reply hit zones avoid floating subtitle and Mali's face")
			await save(screen_tag+"-greeting")
			choose("inspect_market_ledger");await frames()
			check(game.screen=="ledger" and game.market_ledger.active,screen_tag+" emulated touch button opens ledger")
			if game.screen!="ledger":continue
			var page=game.market_ledger
			# The first two screen-touch gestures use actual viewport and GUI hit paths.
			# Project model center is converted to UI surface coordinates.
			for move in ["token","flap"]:
				var wp:Vector3=page.token.global_position if move=="token" else Vector3(.59,.17,.45)
				var start:Vector2=page.body.get_global_rect().position+page.lens.unproject_position(wp)
				var end:=start+(Vector2(57,0) if move=="token" else Vector2(0,-46))
				for down in [true,false]:
					var e:=InputEventScreenTouch.new();e.index=2;e.position=start if down else end;e.pressed=down;root.push_input(e,true)
					if down:
						var drag:=InputEventScreenDrag.new();drag.index=2;drag.position=end;drag.relative=end-start;root.push_input(drag,true)
				await frames(12)
			check(page.stage==2,screen_tag+" ScreenTouch drag moves token then exposes receipts")
			test_bounds(page.panel,screen_tag+" ledger choices",3)
			await save(screen_tag+"-ledger")
			var esc:=InputEventKey.new();esc.keycode=KEY_ESCAPE;esc.physical_keycode=KEY_ESCAPE;esc.pressed=true;root.push_input(esc,true)
			await frames()
			check(game.screen=="shop" and game.progress.market.read.is_empty(),screen_tag+" Escape preserves campaign read state")
	var save_path:String=game.rpg.save_path
	game.queue_free();await frames()
	for suffix in ["",".bak",".tmp"]:
		if FileAccess.file_exists(save_path+suffix):DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path+suffix))
	print("MALI TOUCH-SHAPED QA ",checks," checks | ",bad," failures")
	quit(int(bad>0))
