extends SceneTree
## Optional proof capture. Start relay, set MONSOON_TEST_RELAY and MONSOON_CAPTURE_DIR.
## Runs the real menu/real room client; never fabricates room codes or player records.
func _initialize(): call_deferred("run")
func snap(file:String):
	await create_timer(.35).timeout
	await RenderingServer.frame_post_draw
	var image:=root.get_texture().get_image()
	return image.save_png(OS.get_environment("MONSOON_CAPTURE_DIR").path_join(file))==OK
func run():
	var ep:=OS.get_environment("MONSOON_TEST_RELAY")
	if ep.is_empty() or OS.get_environment("MONSOON_CAPTURE_DIR").is_empty(): quit(2);return
	var g=load("res://main.tscn").instantiate()
	root.add_child(g)
	current_scene=g
	await process_frame
	g.room_client.configure(ep)
	g.ui.th=true
	g.open_online_lobby()
	if not await snap("lobby-entry-native.png"):quit(1);return
	g.room_lobby.nickname.text="ขิม"
	g.room_lobby.create_btn.pressed.emit()
	for i in range(120):
		if g.room_client.status=="lobby":break
		await create_timer(.1).timeout
	if g.room_client.status!="lobby":quit(3);return
	if not await snap("lobby-host-native.png"):quit(1);return
	print("CAPTURED LIVE LOBBY: own host and roster from socket.")
	g.room_lobby.request_back()
	quit()
