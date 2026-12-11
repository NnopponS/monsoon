extends SceneTree

# UI-only fixture. Real relay integration is tested separately.
class Stub:
	extends Node
	signal room_changed()
	signal game_started()
	signal failed(code:String,message:String)
	signal disconnected(reason:String)
	signal status_changed(status:String)
	var room_code:=""
	var self_id:="d9a-host"
	var host_id:="d9a-host"
	var players:Array=[]
	var started:=false
	var status:="idle"
	var logbook:Array=[]
	func is_host():return self_id==host_id
	func create_room(n):logbook.append(["create",n])
	func join_room(c,n):logbook.append(["join",c,n])
	func start_game():logbook.append(["start"])
	func leave_room():logbook.append(["leave"])

var checks:=0
var errors:=0
func check(ok:bool,label:String):
	checks+=1
	if not ok:
		errors+=1
		push_error(label)
func _initialize():
	call_deferred("run")
func run():
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	root.size=Vector2i(390,700)
	var client:=Stub.new()
	root.add_child(client)
	var ui=load("res://src/ch1_online_lobby.gd").new()
	root.add_child(ui)
	ui.setup(client,true," aBC234 ","https://game.example/monsoon/?secret=ignore#x")
	await process_frame
	await process_frame
	check(ui.size==Vector2(390,700),"portrait")
	check(ui.code.text=="ABC234","invite prefill")
	check(ui.host_note.text.contains("เจ้าห้อง") and ui.host_note.text.contains("ปิด"),"durable host warning Thai")
	check(ui.create_btn.size.y>=44 and ui.code.size.y>=44,"touch targets")
	check(ui.join_btn.get_global_rect().end.x<=390 and ui.back_btn.get_global_rect().end.y<=700,"form fits")
	ui._create_room()
	check(client.logbook.is_empty() and ui.message.visible,"blank nickname validation")
	ui.nickname.text="  ฝน  "
	ui.code.text="AB"
	ui._join_room()
	check(client.logbook.is_empty(),"short code")
	ui.code.text="ABC2345"
	ui._join_room()
	check(client.logbook.is_empty(),"long code must not join a different room")
	ui.code.text="ABC234"
	ui._join_room()
	ui._join_room()
	check(client.logbook==[["join","ABC234","ฝน"]],"single pending join")
	check(not ui.in_room,"never simulates connection without server")
	client.failed.emit("not_found","not found")
	check(not ui.pending and not ui.join_btn.disabled and "ไม่พบ" in ui.message.text,"not found localized/retry")
	ui._create_room()
	check(client.logbook.back()==["create","ฝน"],"retry create")
	client.room_code="ABC234"
	client.players=[{"id":"d9a-host","name":"ฝน"},{"id":"a4e-other","name":"Khim"},{"id":"b31-som","name":"Som"},{"id":"c42-ton","name":"Ton"}]
	client.room_changed.emit()
	await process_frame
	check(ui.roster.get_child_count()==4 and "4/4" in ui.roster_title.text,"4 real roster entries")
	check("เจ้าห้อง" in ui.roster.get_child(0).text and not "เจ้าห้อง" in ui.roster.get_child(1).text,"UUID identity")
	check(ui.invite_link()=="https://game.example/monsoon/?room=ABC234","safe invite without original params")
	ui._share()
	check(ui.copyfield.visible and ui.copyfield.text==ui.invite_link(),"selectable clipboard fallback")
	# 4 connected players plus the Copy Invite readout used to push Start under the fold.
	for physical in [Vector2i(640,360),Vector2i(390,700)]:
		root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
		root.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_EXPAND
		root.content_scale_size=Vector2i(844,390) if physical.x>physical.y else Vector2i(390,700)
		root.size=physical
		await process_frame
		await process_frame
		for scroll_value in [0,999999]:
			ui.scroll.scroll_vertical=scroll_value
			await process_frame
			var pixels:Vector2=Vector2(physical)/ui.size
			for btn in [ui.start_btn,ui.back_btn]:
				var r:Rect2=btn.get_global_rect()
				var physical_r:=Rect2(r.position*pixels,r.size*pixels)
				check(btn.is_visible_in_tree() and Rect2(Vector2.ZERO,Vector2(physical)).encloses(physical_r), "entire button on screen: "+str(physical)+" "+btn.text+" "+str(physical_r))
				check(physical_r.size.y>=43.99 and physical_r.size.x>=43.99,"physical 44px target "+str(physical_r))
				check(not ui.scroll.get_global_rect().intersects(r) and not ui.scroll.is_ancestor_of(btn),"outside scroll viewport")
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	ui._start()
	check(client.logbook.back()==["start"] and ui.visible,"host start, waiting for server")
	client.self_id="a4e-other"
	ui.set_language(false)
	check(not ui.start_btn.visible and ui.message.text.contains("Waiting"),"guest only/English")
	check(ui.host_note.text.to_lower().contains("host") and ui.host_note.text.contains("disconnect"),"host dependency visible in English")
	check("you" in ui.roster.get_child(1).text and not "you" in ui.roster.get_child(0).text,"guest identity")
	var count:int=client.logbook.size()
	ui._start()
	check(count==client.logbook.size(),"guest cannot send start")
	root.size=Vector2i(320,480)
	await process_frame
	await process_frame
	check(ui.scroll.get_global_rect().end.x<=320 and ui.scroll.size.y<=480 and ui.room_number.get_global_rect().end.x<=320,"small viewport containment")
	ui.back_btn.grab_focus()
	await process_frame
	await process_frame
	check(ui.back_btn.get_global_rect().end.y<=480,"scroll to focused bottom action")
	client.game_started.emit()
	check(not ui.visible,"server-authorized start")
	ui.show()
	client.disconnected.emit("network")
	check(ui.entry.visible and not ui.room.visible and not ui.join_btn.disabled,"retry after disconnection")
	client.disconnected.emit("host_left")
	check(ui.message.text.contains("new room"),"host loss does not recommend returning to a dead room")
	ui.set_language(true)
	for key in ["browser_unavailable","ice_failed","signaling_unavailable","connection_failed","expired","overloaded","not_configured"]:
		client.failed.emit(key,"raw backend detail")
		check(not ui.message.text.contains("raw") and not ui.message.text.contains("Worker") and not ui.message.text.is_empty(),"localized browser error "+key)
	ui.request_back()
	check(client.logbook.back()==["leave"] and not ui.visible,"leave and hide")
	ui.queue_free()
	client.queue_free()
	await process_frame
	print("CH1 LOBBY UI: %d checks, %d errors"%[checks,errors])
	quit(1 if errors else 0)
