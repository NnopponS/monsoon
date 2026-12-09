extends SceneTree
const CLASS_DB=preload("res://src/systems/classes.gd")
const STORY_DB=preload("res://src/story/story_arc.gd")
var checks:=0
var failing:=0
func _initialize():
	call_deferred("run")
func want(ok:bool,name:String):
	checks+=1
	if not ok:
		failing+=1
		printerr("FAIL ",name)
func run() -> void:
	var game=load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.rpg.save_path="user://roles-test-"+str(OS.get_process_id())+".json"
	want(CLASS_DB.CLASSES.size()==4,"four player classes")
	want(String(CLASS_DB.get_role("invalid").id)=="listener","unknown role is rejected")
	game._action("classes","")
	want(game.screen=="classes","class picker works")
	game._action("pick_class","warden")
	want(game.selected_class=="warden" and game.screen=="title","class selection and return")
	game._new(true)
	want(game.hp==124. and game._stats().ward>=.15,"warden changes real stats")
	want(game.equipped=="bell" and game.progress.gear.has("bell"),"warden starting equipment")
	game._write()
	game._title()
	game._continue()
	want(game.selected_class=="warden" and game.equipped=="bell","class and equipment survive reload")
	var yards:Dictionary={}
	for id in ["icehouse","looms","battery","relay"]:yards[id]={"id":id,"done":true}
	var witness_progress:Dictionary={"districts":yards,"stance":"listen","witness_legacy":false}
	want(STORY_DB.choices_for_progress("th",{"districts":{},"stance":"listen","witness_legacy":false}).size()==3 and STORY_DB.choices_for_progress("en",witness_progress).size()==4,"exclusive finale needs real side-channel repairs")
	want(not STORY_DB.allowed_for_progress("witness",{"districts":yards,"stance":"preserve","witness_legacy":false}),"side objectives without listening do not unlock alternate end")
	want(not STORY_DB.allowed("fabricated",20,"listen"),"invalid route not accepted")
	want(STORY_DB.allowed("silence",0,"") and STORY_DB.allowed("broadcast",0,""),"quiet and public endings available")
	for choice in ["broadcast","archive","silence","witness"]:
		game.rpg.new_run(123)
		game.progress["stance"]="listen"
		game._net_ending(choice)
		want(game.progress.ending==choice and game.screen=="ending" and not game.rpg.active,"ending choice can resolve: "+choice)
	game.queue_free()
	await process_frame
	print("ROLES AND STORY CHECKS ",checks," FAILURES ",failing)
	quit(0 if failing==0 else 1)
