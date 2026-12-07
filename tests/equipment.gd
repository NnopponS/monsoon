extends SceneTree
## Native shop and settings regression test. Authored startup state, then direct
## interaction/purchase actions; purchase paths do not rely on HTML or timing.
var checks := 0
var failed := 0
func _initialize() -> void:
	run.call_deferred()
func expect(value: bool, description: String) -> void:
	checks+=1
	if not value:
		failed+=1
		printerr("FAIL: ",description)
func run() -> void:
	var g=load("res://main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	g.rpg.save_path="user://equipment-test-%d.json"%OS.get_process_id()
	g._new()
	if not is_instance_valid(g.merchant):
		printerr("Merchant missing");quit(1);return
	expect(g.equipped=="recorder","starts with recorder")
	g._equip("bell")
	expect(g.equipped=="recorder","locked gear cannot equip")
	var marker: Dictionary={}
	for m in g.nodes:
		if m.id=="mali": marker=m
	expect(not marker.is_empty(),"merchant marker exists")
	if not marker.is_empty():
		g.player.position=marker.position+Vector3.UP
		g._interact()
	expect(g.screen=="shop","merchant opens via normal nearby interaction")
	var balance: int=g.rpg.fragments
	g._buy("bell")
	expect(g.rpg.fragments==balance and not g.progress.gear.has("bell"),"cannot buy unaffordable gear")
	g.rpg.fragments=14
	g._buy("bell")
	expect(g.rpg.fragments==7 and g.progress.gear.has("bell"),"affordable purchase deducts exact price")
	g._buy("bell")
	expect(g.rpg.fragments==7 and g.progress.gear.count("bell")==1,"no duplicates")
	g._buy("invalid-id")
	expect(g.rpg.fragments==7,"unknown item costs nothing")
	g.hp=35
	g._buy("heal")
	expect(g.rpg.fragments==4 and is_equal_approx(g.hp,95.0),"broth restores health")
	g.energy=14
	g._buy("charge")
	expect(g.rpg.fragments==0 and g.energy==100.0,"cells restore energy")
	g._show_gear()
	g._action("equip","bell")
	expect(g.equipped=="bell" and g.screen=="play","inventory action equips; play resumes")
	g.cooldown=0.
	g.subtitles._process(3.0) # Let the earlier purchase caption clear.
	g._pulse()
	expect(is_equal_approx(g.energy,69.0),"bell uses its own pulse cost")
	g.sound.heard.emit("pulse") # Audio output is disabled in headless mode.
	expect(g.subtitles.phrase.text.contains("คลื่น") and g.subtitles.plate.visible,"native Thai pulse caption rendered")
	g._write();g._title();g._continue()
	expect(g.equipped=="bell" and g.progress.gear.has("bell"),"ownership and equipment survive save/reload")
	g._action("captions","")
	expect(not g.subtitles.enabled,"caption toggle suppresses descriptions")
	for channel in g.sound.get_children():
		if channel is AudioStreamPlayer:
			channel.stop()
			channel.stream=null
	g.queue_free()
	for i in 8: await process_frame
	print("EQUIPMENT CHECKS ",checks," FAILURES ",failed)
	quit(1 if failed else 0)
