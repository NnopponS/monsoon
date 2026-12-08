extends SceneTree
## In solo play a lethal strike synchronously turns off the encounter root.
## Exercise that production callback and inspect the attacker's motion after it.
const E:=preload("res://src/core/echo.gd")
var failed:=0
var checks:=0
func _initialize()->void:run.call_deferred()
func ck(value:bool,message:String)->void:
	checks+=1
	if not value:failed+=1;printerr("FAIL: ",message)
func run()->void:
	var game=load("res://main.tscn").instantiate()
	root.add_child(game);await process_frame
	game.rpg.save_path="user://campaign_knockout_%s.json"%OS.get_process_id()
	game._new(true)
	var actor:=E.new()
	game.encounter_root.add_child(actor)
	actor.position=game.player.position+Vector3.BACK*2.
	actor.setup(game.player,1,2)
	actor.set_physics_process(false)
	await physics_frame
	actor._begin_warn(E.Pattern.SHELL_WAVE,Vector3.FORWARD)
	actor._clock=0.
	game.hp=1.
	actor.strike.connect(game._enemy_hit.bind(actor))
	actor.velocity=Vector3(0.,-3.,0.)
	var before:=actor.velocity
	actor._physics_process(1./60.)
	ck(game.screen=="death" and game.hp==0.,"actual strike killed the player")
	ck(not actor.can_process(),"death disabled the encounter")
	ck(actor.velocity.is_equal_approx(before),"disabled actor must not integrate or move after a lethal strike")
	var save_path:String=ProjectSettings.globalize_path(game.rpg.save_path)
	game.queue_free();await process_frame;await process_frame
	for suffix:String in ["",".bak"]:
		if FileAccess.file_exists(save_path+suffix):DirAccess.remove_absolute(save_path+suffix)
	print("CAMPAIGN KNOCKOUT: ",checks," checks; ",failed," failures")
	quit(int(failed>0))
