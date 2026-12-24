extends SceneTree
var checks:=0
var failures:=0
func ck(ok:bool, label:String):
	checks+=1
	if not ok: failures+=1;printerr(label)
func _initialize(): call_deferred("run")
func press(g, code:String):
	for b in g.ui.buttons.get_children():
		if b.get_meta("choice")==code:
			b.pressed.emit()
			return
func key(g, code:int):
	var k:=InputEventKey.new()
	k.keycode=code;k.pressed=true;g._input(k)
func pad(g, code:int):
	var j:=InputEventJoypadButton.new()
	j.button_index=code;j.pressed=true;g._input(j)
func run():
	preload("res://tests/profile_guard.gd").enforce(self)
	var g=load("res://main.tscn").instantiate()
	root.add_child(g);await process_frame
	press(g,"settings")
	ck(g.page=="settings","title has working Settings")
	if g.page=="settings":
		var val:Label=g.ui.buttons.get_child(1).get_node("CurrentValue")
		ck("2/3" in val.text and val.get_theme_font_size("font_size")>=16,"look setting names and numbers its current level")
		var toggle:Label=g.ui.buttons.get_child(0).get_node("CurrentValue")
		ck(toggle.text=="เปิด","knock switch is explicitly labeled, not color-only")
	press(g,"sound");ck(not g.knock_audio,"puzzle audio option applies")
	press(g,"sensitivity");ck(g.p.get("look_scale")==1.4,"look sensitivity applies to player")
	press(g,"motion");ck(g.get("reduced_motion")==true,"reduced menu motion applies")
	press(g,"lang");ck(not g.ui.th and g.page=="settings","language changes without closing settings")
	var config:=ConfigFile.new()
	ck(config.load("user://khlong_tan_options.cfg")==OK,"preferences are persisted")
	ck(config.get_value("player","knocks",true)==false and config.get_value("player","thai",true)==false and config.get_value("player","reduced_motion",false)==true,"values match selected options")
	key(g,KEY_ESCAPE);ck(g.page=="cover" and g.p.locked,"Esc returns from title settings to title")
	press(g,"begin");await preload("res://tests/support/ch1_enter_market.gd").proceed(g);ck(g.page=="" and not g.p.locked,"begin captures game")
	g.act("begin")
	var saved_position:Vector3=g.p.position
	pad(g,JOY_BUTTON_START);ck(g.page=="pause","controller Start pauses")
	press(g,"settings");pad(g,JOY_BUTTON_B);ck(g.page=="pause" and g.p.locked,"controller B returns from settings to pause")
	press(g,"controls");ck(g.page=="controls","controls reachable from pause")
	key(g,KEY_ESCAPE);ck(g.page=="pause","controls back returns to pause")
	press(g,"restart_confirm");ck(g.page=="restart_confirm","restart requires confirmation")
	if g.page=="restart_confirm":
		var focus:Control=g.ui.root.get_viewport().gui_get_focus_owner()
		ck(focus is Button and focus.get_meta("choice")=="back_pause","cancel is focused by default")
		g.act("begin");ck(g.page=="restart_confirm","stale action cannot bypass confirmation")
		key(g,KEY_ESCAPE);ck(g.page=="pause","restart cancel returns to pause")
	key(g,KEY_ESCAPE);ck(g.page=="" and g.p.position.is_equal_approx(saved_position),"resume preserves player position")
	g.queue_free();await process_frame
	g=load("res://main.tscn").instantiate();root.add_child(g);await process_frame
	ck(not g.ui.th and not g.knock_audio and g.get("reduced_motion")==true and g.p.get("look_scale")==1.4,"next launch restores all preferences")
	for dims in [Vector2i(360,640),Vector2i(390,844),Vector2i(844,390),Vector2i(960,540),Vector2i(1280,720)]:
		root.size=dims;g.sync_scale()
		for lang in [true,false]:
			g.ui.th=lang
			for screen in ["cover","pause","settings","controls","restart_confirm"]:
				g.sheet(screen)
				for tick in 8:await process_frame
				var scope:=str(dims," ",lang," ",screen)
				ck(g.ui.title.text.length()>0,scope+" title is authored")
				var area:Rect2=g.ui.root.get_viewport_rect().grow(1.0)
				ck(area.encloses(g.ui.panel.get_global_rect()),scope+" panel offscreen "+str(g.ui.panel.get_global_rect()))
				var prev_btn:Control=null
				var scrollable:bool=g.ui.buttons_scroll.follow_focus
				for b in g.ui.buttons.get_children():
					var rect:Rect2=b.get_global_rect()
					if not area.encloses(rect) and scrollable:
						# choices beyond the fold are fine only if focus scrolling
						# genuinely brings them into view — measure, never assume
						b.grab_focus()
						for tick2 in 12:await process_frame
						rect=b.get_global_rect()
					ck(area.encloses(rect) and rect.size.y>=44,scope+" option clipped/too small "+str(rect))
					if prev_btn!=null:
						ck(not b.get_rect().intersects(prev_btn.get_rect()),scope+" overlap")
					prev_btn=b
	print("CH1 menus and persisted options: ",checks-failures,"/",checks)
	quit(1 if failures else 0)
