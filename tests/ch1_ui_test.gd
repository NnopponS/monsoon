extends SceneTree
var failures := 0
var checks := 0
func ck(ok:bool, msg:String):
	checks+=1
	if not ok: failures+=1;printerr(msg)
func _initialize():call_deferred("run")
func run():
	var g=load("res://main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	for dims in [Vector2i(390,844),Vector2i(844,390),Vector2i(1280,720)]:
		root.size=dims
		g.sync_scale()
		await process_frame
		for thai in [false,true]:
			g.ui.th=thai
			for page in ["cover","pause","shutter","talk","ask","ledger","notice","crate","compare","decide","tune","done"]:
				if page=="tune":
					g.sheet(page,g.t("คลื่นขาด ลองฟังจังหวะแรกใหม่","Signal lost. Listen from the first group again."))
				elif page in ["ledger","notice","crate","compare"]:
					g.sheet(page,g.t("ต้น: ตัวหนังสือตรงไหนยืนยันข้อสรุปนั้น?","Ton: Which words actually support that reading?"))
				else:g.sheet(page)
				for i in 4: await process_frame
				var pane:Rect2=g.ui.panel.get_global_rect()
				var area:Rect2=g.ui.root.get_global_rect()
				var trace=str(dims," ",thai," ",page,": ")
				ck(area.grow(1.0).encloses(pane),trace+"sheet clipped "+str(pane))
				ck(g.ui.buttons.get_child(0).has_focus(),trace+"initial focus")
				if page=="tune":
					ck(pane.end.y<=area.size.y*.43,trace+"camera covered "+str(pane))
				for b in g.ui.buttons.get_children():
					var r:Rect2=b.get_global_rect()
					ck(area.grow(1).encloses(r) and r.size.y>=44 and r.size.x>=44,trace+"tap area "+str(r))
				var first:Button=g.ui.buttons.get_child(0)
				var last:Button=g.ui.buttons.get_child(-1)
				ck(first.get_node(first.focus_previous)==last and last.get_node(last.focus_next)==first,trace+"keyboard cycle")
				if page in ["ledger","notice","crate"]:
					ck(g.ui.buttons.get_child(-1).get_theme_stylebox("normal")!=g.ui.buttons.get_child(0).get_theme_stylebox("normal") and g.ui.buttons.get_child(0).has_theme_stylebox_override("focus"),trace+"focus/exit affordance")
	# Drive the same signals as the touch HUD, then a real Godot Tab/Enter event.
	g.inv.stage="entry"
	g.reopen_world()
	g.ui.pause_button.pressed.emit()
	await process_frame
	ck(g.page=="pause","touch pause handler")
	for key in [KEY_TAB,KEY_ENTER]:
		for down in [true,false]:
			var ev:=InputEventKey.new()
			ev.keycode=key;ev.physical_keycode=key;ev.pressed=down
			root.push_input(ev,true)
			await process_frame
		if key==KEY_TAB:ck(g.ui.buttons.get_child(1).has_focus(),"keyboard Tab moves focus")
	ck(g.page=="settings","keyboard Enter opens settings")
	print("CH1 UI: ",checks-failures,"/",checks)
	quit(1 if failures else 0)
