extends SceneTree
var g
func _initialize():call_deferred("run")
func pad(code:JoyButton):
	var e:=InputEventJoypadButton.new();e.button_index=code;e.pressed=true
	g._input(e)
func run():
	preload("res://tests/profile_guard.gd").enforce(self)
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	await physics_frame
	g.act("begin");await preload("res://tests/support/ch1_enter_market.gd").proceed(g)
	pad(JOY_BUTTON_START)
	for i in 4:await process_frame
	print("page after start: ",g.page)
	var b0:Button=g.ui.buttons.get_child(0)
	print("focus owner is first button: ",root.gui_get_focus_owner()==b0)
	var pid=b0.get_instance_id()
	print("first button action: ",b0.get_meta("action","?")," text: ",b0.text.left(24))
	var before:String=g.page
	pad(JOY_BUTTON_A)
	for i in 4:await process_frame
	# first pause option is resume: a working A press leaves the pause sheet
	var ok:bool=g.page!=before or not g.ui.modal
	print("JOYUI: A activates focused option: ",ok," (page before=",before," after=",g.page,")")
	quit(0 if ok else 1)
