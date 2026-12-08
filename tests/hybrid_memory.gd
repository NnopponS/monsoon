extends SceneTree
## Scripted restore of the real receiver followed by actual Godot camera and
## framebuffer evidence. Does not stand in for a human campaign playthrough.
var passed:=0
var failed:=0
var out:=""
var g
var started:=false
func _initialize()->void: run.call_deferred()
func check(v:bool,n:String)->void:
	if v:passed+=1
	else:failed+=1;printerr("FAIL ",n)
func capture(name:String)->void:
	for tick in 2:await process_frame
	if out.is_empty() or DisplayServer.get_name()=="headless":return
	await RenderingServer.frame_post_draw
	var im:=root.get_texture().get_image()
	check(not im.is_empty() and im.save_png(out.path_join(name+".png"))==OK,"capture "+name)

func scene_time(seconds:float)->void:
	g.film.elapsed=seconds
	g.film._stage()

func run()->void:
	out=OS.get_environment("MONSOON_MEMORY_EVIDENCE")
	g=load("res://main.tscn").instantiate();root.add_child(g);await process_frame
	g.rpg.save_path="user://hybrid-market-%d.json"%OS.get_process_id()
	g._new(true)
	g.player.set_physics_process(false)
	if not is_instance_valid(g.film):
		g.film=load("res://src/story/cinematic.gd").new();g.add_child(g.film);g.film.finished.connect(g._film_ended);g.film.skip_guard=g._request_film_skip
	g.player.position=g.SPOTS.market+Vector3.UP*.25
	var pose:Transform3D=g.player.transform
	# Set up just the already-cleared battle. Route the final tap through the
	# real receiver and assert it records the checkpoint before moving camera.
	g.progress.market.read=["ledger","token"];g.progress.market.solved=true
	g._interact()
	check(g.progress.market.done and g.screen=="cinematic","real market receiver starts cinematic after saving cleared encounter")
	if g.screen!="cinematic": g.queue_free();await process_frame;quit(1);return
	check(g.film.total_duration==33. and g.film._shot.current,"hybrid runs on standard film timer and Camera3D")
	g.film.set_process(false)
	var released:Dictionary=g.rpg.load_game()
	check(bool(released.get("extra",{}).get("progress",{}).get("market",{}).get("done",false)),"committed to checkpoint before the first caption")
	scene_time(5.5);check(not g.film._market_memory.visible and g.film._line.text.contains("ป้าพับ"),"real 3D discovery before illustration")
	await capture("01-discovery")
	for i in 4:
		scene_time(8.6+float(g.film._market_memory.MARKS[i]))
		check(g.film._market_memory.visible and g.film._market_memory.panel_index==i and g.film._market_memory.caption.text==g.film._market_memory.PAGE_TH[i] and g.film._line.text.is_empty(),"Thai panel "+str(i+1)+" is shown exactly once with no duplicate caption")
		await capture("02-memory-panel-%d"%(i+1))
	scene_time(30.2);check(not g.film._market_memory.visible and g.film._line.text.contains("สมุดแจ้งเตือน"),"returns to the same 3D prop with new interpretation")
	await capture("03-same-receipt")
	g.film._process(4.)
	check(g.screen=="play" and g.player.camera.current and g.player.transform==pose,"natural ending restores physical position exactly")
	check("ถัดไป" in g.ui.toast_label.text,"next playable objective displayed")
	await capture("04-return-to-play")
	g._interact();check(g.screen=="play" and not g.film.running,"already-restored site does not replay on repeated interaction")
	g.lang="en";g.ui.set_language("en");g._film("market","play")
	g.film.set_process(false);g.film._reduced_motion=true;scene_time(23.)
	check(g.film._market_memory.panel_index==3 and g.film._market_memory.is_static and "upstairs" in g.film._market_memory.caption.text,"clock catch-up selects English panel immediately with reduced motion")
	await capture("05-window-reply-en")
	g.film.toggle_pause();var t:float=g.film.elapsed;g.film._process(1.)
	check(g.film.film_paused and g.film.elapsed==t,"pause holds current illustrated beat")
	g.film.skip()
	check(g.screen=="play" and not g.film.running and g.progress.market.done,"skip exits panels without reversing checkpoint")
	g._film("pump","play");g.film.set_process(false);scene_time(6.0)
	check(g.film._market_memory==null and not g.film._line.text.is_empty(),"pump is unchanged and remains fully 3D")
	g.film.skip()
	await process_frame
	g.queue_free();for tick in 7:await process_frame
	print("HYBRID MEMORY ",passed," passed, ",failed," failed");quit(1 if failed else 0)
