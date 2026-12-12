extends SceneTree
var total:=0
var errors:=0
func ck(ok:bool,reason:String):
	total+=1
	if not ok:errors+=1;printerr("FAIL ",reason)
func _initialize():call_deferred("run")
func tap_key(k:Key):
	for down in [true,false]:
		var e:=InputEventKey.new();e.keycode=k;e.physical_keycode=k;e.pressed=down
		Input.parse_input_event(e);Input.flush_buffered_events()
func run():
	var g=load("res://main.tscn").instantiate()
	root.add_child(g);await process_frame
	var start:=g.ui.buttons.get_child(0) as Button
	ck(start.get_meta("choice")=="begin" and g.page=="cover","untouched market title")
	start.pressed.emit()
	ck(g.page=="p00" and g.p.locked,"New Game enters rental room before market")
	if g.page!="p00":print("P00 PLAY RED: ",errors," failed");quit(1);return
	ck(g.opening.beat=="package" and g.opening.camera.current and not g.world.visible,"package in set, not market")
	var room=g.opening.room
	ck(room.scene_file_path=="res://assets/ch1_p00/rental_room.tscn","actual authored room")
	ck(room.get_node("Envelope/EnvelopeClosed").visible and not room.get_node("TapeFon").visible,"unopened envelope conceals tapes")
	g.act("leave");ck(g.page=="p00","stale resume cannot skip package")
	tap_key(KEY_E);ck(g.opening.beat=="phone","E opens envelope")
	ck(room.get_node("Envelope/EnvelopeOpen").visible and room.get_node("TapeBlank").visible,"two exposed cassettes")
	tap_key(KEY_ESCAPE);ck(g.page=="pause","Esc pauses P00")
	tap_key(KEY_ESCAPE);ck(g.page=="p00" and g.opening.beat=="phone","Esc returns to current P00 beat")
	tap_key(KEY_E);ck(g.opening.beat=="fon","landline answered; signed tape")
	ck("รื้อประตูน้ำ" in g.ui.body.text or "floodgate" in g.ui.body.text,"specific demolition motive")
	tap_key(KEY_E);ck(g.opening.beat=="unsigned","unsigned cassette")
	ck(not ("เทปปลอม" in g.ui.body.text or "fake" in g.ui.body.text.to_lower()),"no source reveal")
	tap_key(KEY_E);ck(g.opening.beat=="unsigned","cannot skip the knock clue")
	for _i in 150:await physics_frame
	ck(g.opening.pulse_count==3 and g.opening.clue_finished,"two, pause, one delivered")
	ck("เสียงพื้นหลัง" in g.ui.body.text or "room tone" in g.ui.body.text,"the separate room-tone change is subtitled without inference")
	g.act("p00_replay");ck(g.opening.pulse_count==0,"replay resets unsigned clue")
	for _i in 150:await physics_frame
	tap_key(KEY_E);ck(g.opening.beat=="doubt","Ton doubts the voice")
	tap_key(KEY_E)
	for _i in 40:await physics_frame
	ck(g.opening.beat=="departure" and not room.get_node("Recorder").visible,"recorder physically picked up")
	tap_key(KEY_E);await process_frame
	# Redesign canon scenes (SCN-P01…) play as sheets between the room and the market.
	var guard:=0
	while g.page=="canon" and guard<16:
		tap_key(KEY_E);await process_frame
		guard+=1
	ck(guard>0 and g.page!="canon","canon arrival scene plays and exhausts")
	ck(g.page=="" and not g.p.locked and g.p.cam.current and g.world.visible and not is_instance_valid(g.opening),"market re-entry releases set and camera")
	ck(g.inv.stage=="entry" and g.nearest_to_player()=="barrier","real, still-latched market gate")
	tap_key(KEY_E);ck(g.page=="shutter","real gate interaction works")
	print("P00 native New Game → gate: ",total-errors,"/",total)
	quit(1 if errors else 0)
