extends SceneTree
## Real chapter scene and native UI; variants restart at the initial spawn.
var g
var checks := 0
var fails := 0
const GRIP := Vector3(1.25,1.01,10.432)
func _initialize():call_deferred("run")
func check(ok:bool,context:String):
	checks+=1
	if not ok:fails+=1;printerr("FAIL: ",context)
func key(k:Key,repeat:bool=false):
	var ev:=InputEventKey.new();ev.keycode=k;ev.pressed=true;ev.echo=repeat;g._input(ev)
func pad(which:JoyButton,down:bool):
	var ev:=InputEventJoypadButton.new();ev.button_index=which;ev.pressed=down
	Input.parse_input_event(ev);Input.flush_buffered_events()
func point(where:Vector2,method:String):
	if method=="touch":
		var e:=InputEventScreenTouch.new();e.index=0;e.position=where;e.pressed=true;g._input(e)
	else:
		var e:=InputEventMouseButton.new();e.button_index=MOUSE_BUTTON_LEFT;e.position=where;e.pressed=true;g._input(e)
func run():
	preload("res://tests/profile_guard.gd").enforce(self)
	for variant in ["key","mouse","touch","pad"]:
		g=load("res://main.tscn").instantiate();root.add_child(g)
		await physics_frame;await physics_frame
		g.act("begin");if g.page=="replace_confirm": g.act("replace_begin")
		await preload("res://tests/support/ch1_enter_market.gd").proceed(g);key(KEY_E)
		var origin:Transform3D=g.p.global_transform
		check(g.page=="shutter" and g.p.locked,variant+" approach opens latch")
		check(g.view_cam.current and not g.p.cam.current,variant+" physical close-up")
		var grip:Vector2=g.view_cam.unproject_position(GRIP)
		var view:Rect2=g.get_viewport().get_visible_rect()
		check(g.view_cam.is_position_in_frustum(GRIP) and view.has_point(grip) and grip.y < view.size.y*.57,variant+" grip is high in frame and visible")
		check(g.view_cam.global_position.distance_to(GRIP)<1.60 and g.view_cam.global_position.x>GRIP.x+.25,variant+" close 3/4 shot")
		check(g.ui.buttons.get_child_count()==2 and g.allowed_choices.size()==2,variant+" precisely two choices")
		key(KEY_E,true);point(Vector2(3,3),variant)
		check(g.inv.stage=="entry" and g.page=="shutter",variant+" key repeat / unrelated point ignored")
		g.act("leave")
		check(g.inv.stage=="entry" and g.p.cam.current and not g.p.locked and g.p.global_transform.is_equal_approx(origin),variant+" leave preserves player and gate")
		key(KEY_E)
		if variant=="pad":
			pad(JOY_BUTTON_B,true);pad(JOY_BUTTON_B,false)
			check(g.page=="" and g.inv.stage=="entry","pad B backs away")
			pad(JOY_BUTTON_A,true);pad(JOY_BUTTON_A,false)
			check(g.page=="shutter","pad A inspects")
			pad(JOY_BUTTON_A,true);pad(JOY_BUTTON_A,false)
		elif variant=="key":key(KEY_E)
		else:point(grip,variant)
		check(g.inv.stage=="meet" and not g.allowed_choices.has("lift"),variant+" actuates once")
		check(g.view_cam.current and g.p.locked,variant+" hold physical contact shot")
		var ticks:=0
		while ticks<40 and g.view_cam.current:
			await physics_frame;ticks+=1
		check(ticks>=10 and ticks<=33,variant+" visible contact and automatic release in 550ms: "+str(ticks))
		check(g.p.cam.current and not g.p.locked and g.page=="",variant+" walking restored without another action")
		check(Vector2(g.p.global_position.x,g.p.global_position.z).distance_to(Vector2(origin.origin.x,origin.origin.z))<.02,variant+" no player warp")
		g.act("lift")
		check(g.inv.stage=="meet",variant+" stale selection cannot progress")
		g.free();await process_frame
	print("Market latch integration: ",checks," checks; ",fails," failed")
	quit(1 if fails else 0)
