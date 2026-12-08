extends SceneTree
## Verifies concrete trajectory sampling, animation holds and actual dialogue geometry.
const Plate=preload("res://monsoon_motion_plate.gd")
var failures:=0
var checks:=0
var game
func _initialize()->void:run.call_deferred()
func check(ok:bool,n:String)->void:
	checks+=1
	if not ok:failures+=1;printerr("FAIL ",n)
func frame(file:String)->void:
	if OS.get_environment("MONSOON_MOTION_PROOF").is_empty() or DisplayServer.get_name()=="headless":return
	for n in 3:await process_frame
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png(OS.get_environment("MONSOON_MOTION_PROOF").path_join(file+".png"))==OK,"capture "+file)
func run()->void:
	var from:Dictionary=Plate.pose(0,.2)
	var to:Dictionary=Plate.pose(0,4.0)
	check(to.bus.x-from.bus.x>420.,"bus visibly drives across the fixed frame")
	check(to.bus.y<from.bus.y,"last bus climbs the road rather than drifting parallel to water")
	var pencil0:Dictionary=Plate.pose(1,.5)
	var pencil1:Dictionary=Plate.pose(1,3.0)
	var folded:Dictionary=Plate.pose(1,4.81)
	check(pencil1.tip.distance_to(pencil0.tip)>95. and pencil1.stroke>pencil0.stroke,"pencil tip and recorded strokes move")
	check(folded.fold>.85 and pencil1.fold==0.,"writing precedes the physical fold")
	var unload0:Dictionary=Plate.pose(2,.4)
	var unload1:Dictionary=Plate.pose(2,2.55)
	var unload2:Dictionary=Plate.pose(2,4.52)
	check(unload1.basket.distance_to(unload0.basket)>80. and unload2.basket.x>unload1.basket.x+90.,"basket lifts toward the shared grip and is pulled off the boat")
	check(unload2.give.x<unload1.give.x and unload2.take.x>unload1.take.x,"two independent hands release or receive")
	check(Plate.pose(3,.1).open==0. and Plate.pose(3,2.8).open>.9 and Plate.pose(3,2.8).ink==0. and Plate.pose(3,4.1).ink>.9,"last room opens before the signature")
	game=load("res://main.tscn").instantiate();root.add_child(game);await process_frame
	game.rpg.save_path="user://motion-comic-check-%d.json"%OS.get_process_id()
	game._new(true)
	game._greet_mali()
	game._dialogue_choice()
	var ui:CanvasLayer=game.ui
	await process_frame;await process_frame
	var wide:Array=ui.playtest_button_center("choice","listen")
	var w:float=ui.stage.size.x
	var h:float=ui.stage.size.y
	check(ui.speaker_layout_key and wide[0]>w*.59 and wide[0]<w*.88 and wide[1]<h*.36,"desktop response beside Mali's head, not the subtitle")
	ui.focus_pad_menu()
	check(root.gui_get_focus_owner().get_meta("playtest_action","")=="choice","raised choices retain controller focus")
	await frame("mali-choices-wide")
	# Force a narrow layout in design coordinates whether X11 or headless.
	ui.stage.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	ui.stage.size=Vector2(580.,720.)
	await process_frame;await process_frame
	var narrow:Array=ui.playtest_button_center("choice","listen")
	check(not ui.speaker_layout_key and narrow[1]>ui.stage.size.y*.64,"narrow viewport falls back to readable dialogue stack")
	await frame("mali-choices-narrow")
	ui.stage.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	game._screen("play")
	if not is_instance_valid(game.film):
		game.film=load("res://cinematic.gd").new();game.add_child(game.film);game.film.finished.connect(game._film_ended)
	game._film("market","play");game.film.set_process(false)
	var memory:Control=game.film._market_memory
	for i in 4:
		var start:float=memory.MARKS[i]
		memory.present(start+.35,true);var first:float=memory.motion.at
		memory.present(start+3.6,true)
		check(memory.motion.at==first and memory.motion.static_pose and memory.motion.panel==i,"reduced-motion fixed pose "+str(i))
	game.film.skip()
	game.queue_free();for i in 6:await process_frame
	print("MOTION COMIC ",checks-failures," passed, ",failures," failed");quit(1 if failures else 0)
