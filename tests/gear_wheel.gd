extends SceneTree
var g
var n:=0
var bad:=0
func ok(value:bool,label:String)->void:
	n+=1
	if not value:bad+=1;printerr("FAIL ",label)
func key(id:Key,down:bool)->void:
	var e:=InputEventKey.new()
	e.physical_keycode=id;e.keycode=id;e.pressed=down
	root.push_input(e,true)
func btn(id:JoyButton,down:bool)->void:
	var e:=InputEventJoypadButton.new()
	e.device=0;e.button_index=id;e.pressed=down
	root.push_input(e,true)
func axis(id:JoyAxis,value:float)->void:
	var e:=InputEventJoypadMotion.new()
	e.device=0;e.axis=id;e.axis_value=value
	root.push_input(e,true)
func tap(id:Key)->void:
	key(id,true);key(id,false)
func finger(index:int,at:Vector2,down:bool)->void:
	var e:=InputEventScreenTouch.new()
	e.index=index;e.position=at;e.pressed=down
	root.push_input(e,true)
func gui_touch_mouse(at:Vector2,down:bool)->void:
	var e:=InputEventMouseButton.new()
	e.device=InputEvent.DEVICE_ID_EMULATION
	e.position=at;e.global_position=at;e.pressed=down
	e.button_index=MOUSE_BUTTON_LEFT
	e.button_mask=MOUSE_BUTTON_MASK_LEFT if down else 0
	root.push_input(e,true)
func _initialize()->void:run.call_deferred()
func run()->void:
	g=load("res://main.tscn").instantiate();root.add_child(g);await process_frame
	g.rpg.save_path="user://wheel-test-%d.json"%OS.get_process_id()
	g._new(true);g.set_process(false)
	ok(g.equipped=="recorder" and g.progress.gear==["recorder","thread"],"production loadout")
	var touch_mouse:=InputEventMouseButton.new()
	touch_mouse.device=InputEvent.DEVICE_ID_EMULATION
	touch_mouse.button_index=MOUSE_BUTTON_LEFT;touch_mouse.pressed=true
	var before_touch:float=g.energy
	root.push_input(touch_mouse,true)
	ok(g.energy==before_touch and g.cooldown==0.,"touch-emulated mouse cannot fire behind a HUD button")

	key(KEY_I,true);g._process(.12);key(KEY_I,false)
	ok(g.screen=="gear" and not g.field_wheel.opened,"short I tap preserves standard Gear menu")
	tap(KEY_I);ok(g.screen=="play","short I closes normal Gear menu")
	key(KEY_I,true);g._process(.29)
	ok(g.field_wheel.opened and g.wheel_face.visible and g.screen=="play","I hold displays live radial without pausing world")
	ok(g.player.active and not g.player.is_processing_input() and not g.player.is_physics_processing(),"player stays in AI party target set while input and motion are shielded")
	var mark:float=g.time_played
	var hp_before:float=g.hp
	g._damage(3.)
	g._process(.025)
	ok(g.field_wheel.opened and g.time_played>mark and g.hp<hp_before,"wheel does not pause the world or make player immune")
	var charge:float=g.energy
	var route_before:bool=g.route_card.enabled
	tap(KEY_F);tap(KEY_E);tap(KEY_G)
	# Guidance defaults ON for fresh expeditions (mission requirement), so the
	# leak check is that behind-overlay taps cannot CHANGE route state at all.
	ok(g.energy==charge and g.screen=="play" and g.route_card.enabled==route_before,"fire, interact and guide do not leak behind overlay")
	tap(KEY_RIGHT);key(KEY_I,false)
	ok(not g.field_wheel.opened and g.equipped=="recorder","locked Bell cannot replace the held item")
	key(KEY_I,true);g._process(.30)
	var v:=InputEventMouseMotion.new();v.relative=Vector2(-74,1)
	root.push_input(v,true)
	key(KEY_I,false)
	ok(g.equipped=="thread" and g.player.is_processing_input() and g.player.is_physics_processing(),"real relative mouse hover plus release equips Jade Spool and restores controls")
	ok(g.cooldown==0.,"opening/closing did not generate a stray shot")
	g.energy=35.;g._process(.18)
	btn(JOY_BUTTON_LEFT_SHOULDER,true);g._process(.30)
	axis(JOY_AXIS_RIGHT_X,0.0);axis(JOY_AXIS_RIGHT_Y,-.88)
	ok(g.field_wheel.opened and g.field_wheel.selection()=="recorder","LB hold + analog aim targets recorder")
	btn(JOY_BUTTON_B,true);btn(JOY_BUTTON_B,false);btn(JOY_BUTTON_LEFT_SHOULDER,false)
	ok(not g.field_wheel.opened and g.equipped=="thread" and g.screen=="play","B cancels, later opener release cannot commit or open menu")
	btn(JOY_BUTTON_LEFT_SHOULDER,true);g._process(.3);axis(JOY_AXIS_RIGHT_Y,-.88);btn(JOY_BUTTON_LEFT_SHOULDER,false)
	ok(g.equipped=="recorder" and g.cells.read("thread")<90.,"LB release commits and preserves old cell charge")
	g.energy=20.;g._process(.15)
	g._action("gear_hold_start","touch")
	g._action("gear_hold_end","touch")
	ok(g.field_wheel.opened and g.field_wheel.latched,"short touch tap opens no-hold accessible wheel")
	var e:=InputEventScreenTouch.new();e.index=1;e.pressed=false
	var face:Control=g.wheel_face.face
	e.position=face.pivot()+Vector2.LEFT*face.radius()*.67
	root.push_input(e,true)
	ok(g.equipped=="thread" and not g.field_wheel.opened,"tap on actual radial sector commits without holding")
	g._process(.15);g._action("gear_hold_start","touch");g._process(.30)
	ok(g.field_wheel.opened and not g.field_wheel.latched and g.field_wheel.source=="touch","touch hold opens transient wheel")
	var drag:=InputEventScreenDrag.new();drag.index=1;drag.relative=Vector2(0,-72.)
	root.push_input(drag,true)
	root.push_input(e,true)
	ok(g.equipped=="recorder" and not g.field_wheel.opened,"touch swipe/release uses wheel selection")
	g.energy=10.;g._process(.15);g._action("gear_wheel_toggle","")
	tap(KEY_R)
	ok(not g.field_wheel.opened and g.cells.refit_id=="recorder","R refits equipped cell through normal 1.45 s path")
	g._process(1.51)
	ok(g.energy==100.,"wheel's cell refit completes through existing clock")
	key(KEY_I,true);g._process(.31);g._action("pause","")
	ok(not g.field_wheel.opened and g.screen=="play","pause first cancels overlay")
	g._action("pause","")
	ok(g.screen=="pause","ordinary Pause still works on a second action")
	g._screen("play");g._process(.15);tap(KEY_Q)
	ok(g.equipped=="thread","quick Q remains unchanged")
	tap(KEY_1)
	ok(g.equipped=="recorder","direct slot shortcut remains")
	key(KEY_I,true);g._process(.30);g._screen("cinematic");key(KEY_I,false)
	ok(not g.field_wheel.opened and not g.wheel_face.visible,"cutscene cancels safely, no lingering wheel")
	g._screen("play")
	g.player.release() # Native fixture mimics the mobile platform, which has no pointer lock.
	g.ui.touch_enabled=true
	g.ui.set_language("en" if g.ui.lang=="th" else "th")
	for i in 3:await process_frame
	var hit:Array=g.ui.playtest_button_center("gear_wheel_toggle")
	ok(hit.size()==2,"actual HUD equipment glyph is mounted in the touch rail")
	if hit.size()==2:
		var pos:=Vector2(hit[0],hit[1])
		var meter:float=g.cells.read("thread")
		finger(3,pos,true);gui_touch_mouse(pos,true)
		for i in 2:await process_frame
		g._process(.31)
		ok(g.field_wheel.opened and not g.field_wheel.latched,"long press on actual HUD Control opens transient wheel")
		var drag_move:=InputEventScreenDrag.new()
		drag_move.index=3;drag_move.position=pos+Vector2(-90,0);drag_move.relative=Vector2(-90,0)
		root.push_input(drag_move,true)
		finger(3,drag_move.position,false);gui_touch_mouse(drag_move.position,false)
		for i in 2:await process_frame
		ok(g.equipped=="thread" and not g.field_wheel.opened and g.energy>=meter and g.cooldown==0.,"release from outside original button selects only requested tool, without firing")
	g.queue_free()
	for i in 5:await process_frame
	print("GEAR WHEEL CHECKS ",n," FAILURES ",bad)
	quit(int(bad>0))
