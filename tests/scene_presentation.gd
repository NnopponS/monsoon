extends SceneTree
## Runs the real Godot main scene; set MONSOON_PRESENT_EVIDENCE to an existing directory
## under a graphical Godot display to save actual framebuffer PNGs, otherwise asserts headless.
var passed:=0
var failed:=0
var g
var out:=""
func _initialize()->void:run.call_deferred()
func check(value:bool,note:String)->void:
	if value:passed+=1
	else:failed+=1;printerr("FAIL ",note)
func snap(label:String)->void:
	for i in 3:await process_frame
	if out.is_empty() or DisplayServer.get_name()=="headless":return
	await RenderingServer.frame_post_draw
	var im:=root.get_texture().get_image()
	check(is_instance_valid(im) and not im.is_empty() and im.save_png(out.path_join(label+".png"))==OK,"render "+label)
func hit(id:String,arg:="")->void:
	for n in g.ui.overlay.find_children("*","Button",true,false):
		if n.is_visible_in_tree() and not n.disabled and n.get_meta("playtest_action","")==id and n.get_meta("playtest_arg","")==arg:
			n.pressed.emit();await process_frame;return
	check(false,"missing button "+id+"/"+arg)
func run()->void:
	out=OS.get_environment("MONSOON_PRESENT_EVIDENCE")
	g=load("res://main.tscn").instantiate();root.add_child(g);await process_frame
	g.rpg.save_path="user://presentation-test-%d.json"%OS.get_process_id();g.lang="th";g.ui.set_language("th");g._new(true)
	g.player.set_physics_process(false) # Prevent gravity from changing transforms between camera assertions.
	var pose:Transform3D=g.player.transform
	g._screen("skills");await process_frame;await process_frame
	check(g.ui.playtest_button_center("inspect_talent","ward").size()==2,"locked skills are inspectable")
	await hit("inspect_talent","ward")
	check(g.ui.playtest_button_center("buy_skill","ward").is_empty(),"locked skill cannot be trained")
	await hit("inspect_talent","echo");var was:int=g.rpg.skill_points;await hit("buy_skill","echo");await process_frame;await process_frame
	check(g.rpg.skill_points==was-1 and int(g.rpg.ranks.get("echo",0))==1,"training commits only after inspect then buy")
	await snap("01-talent-board-th")
	await hit("resume")
	pose=g.player.transform
	g._greet_mali()
	check(g.screen=="shop" and g.conversation_camera.current and g.player.transform==pose,"merchant is a camera shot in the world; no player warp")
	await snap("02-mali-th")
	await hit("talk");check(g.screen=="choice" and g.ui.modal_data.speaker=="ป้ามะลิ","choice keeps active speaker")
	await snap("03-mali-choice-th")
	await hit("choice","listen");check(g.progress.get("stance","")=="listen","reply saved");await hit("resume")
	g._greet_mali();await hit("trade");check(g.screen=="shop" and not g.ui.modal_data.has("speaker"),"trade opens real inventory");await hit("resume")
	for id in ["yaem","rit","fon"]:
		pose=g.player.transform;g._talk_in_village(id);check(g.screen=="dialogue" and g.conversation_camera.current and not g.ui.modal_data.body.is_empty(),id+" live scene and readable line")
		await hit("resume");check(g.player.camera.current and g.player.transform==pose,id+" close restores camera and transform")
	if not is_instance_valid(g.film):
		g.film=load("res://src/story/cinematic.gd").new();g.add_child(g.film);g.film.finished.connect(g._film_ended)
	for id in ["market","pump"]:
		pose=g.player.transform
		var visible_glyphs:=0
		for node:Dictionary in g.nodes:
			if is_instance_valid(node.get("glyph",null)) and node.glyph.visible:visible_glyphs+=1
		g._film(id,"play");check(g.film.running and g.film._shot.current,id+" real Camera3D")
		check(visible_glyphs==0 or g.cinematic_hidden_glyphs.size()>0,id+" objective glyphs leave the film frame")
		g.film.toggle_pause();var held:float=g.film.elapsed;g.film._process(1.);check(is_equal_approx(g.film.elapsed,held),id+" pause freezes elapsed time")
		g.film.toggle_pause();g.film.set_process(false) # Hold the actual frame for capture, keep the playback controls in their normal state.
		g.film.elapsed=2.;g.film._stage();await snap(id+"-wide")
		g.film.elapsed=6.;g.film._stage();await snap(id+"-detail")
		check(g.film._line.text.length()>0 and g.film._thai,id+" Thai subtitle")
		g.film.skip();check(g.screen=="play" and g.player.camera.current and g.player.transform==pose,id+" skip returns controls")
	check(g.coop.PARTY_FILMS.has("market") and g.coop.PARTY_FILMS.has("pump"),"both films recognized for room votes")
	g.queue_free();for i in 6:await process_frame
	print("SCENE PRESENTATION ",passed," passed, ",failed," failed");quit(1 if failed else 0)
