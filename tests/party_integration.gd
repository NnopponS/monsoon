extends SceneTree
## Verifies the visible solo party filler integration in the running game.
const PARTY_BOTS = preload("res://src/systems/party_bots.gd")

var checks := 0
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, description: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL: "+description)

func frames(count:int=4) -> void:
	for i in count: await process_frame

func run() -> void:
	var app = load("res://main.tscn").instantiate()
	root.add_child(app)
	await frames()
	app.rpg.save_path="user://party-integration-%d.json"%OS.get_process_id()
	app._new(true)
	await frames(8)
	check(app.party_bots!=null,"new expedition creates party runtime")
	check(app.party_avatars.size()==3,"solo expedition fills three bot seats")
	var expected:=["khim","aom","ek"]
	if app._canonical_character_for_class()!="ton": expected=["ton","khim","aom","ek"].filter(func(c):return c!=app._canonical_character_for_class())
	for character in expected:
		check(app.party_avatars.has(character),"bot avatar exists for "+character)
		if app.party_avatars.has(character):
			var avatar:Node3D=app.party_avatars[character]
			check(avatar.is_inside_tree() and avatar.visible,character+" avatar is visible in the world")
	check(not PARTY_BOTS.team_failed(app.party_bots.roster()),"full healthy roster is not failed")
	app.hp=0.0
	app._damage(1.0)
	check(app.screen=="death","solo human death still fails even though bots exist")
	app.queue_free()
	await frames()
	print("PARTY INTEGRATION CHECKS done, checks: ",checks,", failures: ",failures)
	quit(1 if failures>0 else 0)
