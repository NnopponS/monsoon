extends SceneTree
## The three optional signal clues may be found out of order. They must not
## replace the current investigation or the mandatory finale on the shared HUD.
const Story := preload("res://src/story/narrative_progress.gd")

var passes := 0
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(value:bool, label:String) -> void:
	if value: passes += 1
	else:
		failures += 1
		printerr("FAIL: " + label)

func run() -> void:
	var g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	g.rpg.save_path = "user://story-objective-%d.json" % OS.get_process_id()
	g._new(true)
	var facts := Story.fresh()
	for id in ["far_shore", "childhood", "recordings"]:
		facts = Story.discover(facts, id)
	g.progress.narrative = facts
	for lang in ["en", "th"]:
		g.lang = lang
		for id in ["market","school"]: g.progress[id].done = true
		for id in ["pump","tower"]: g.progress[id].done = false
		g.nearest_region = "hub"
		check(g._objective() == g.t("คืนสัญญาณหมู่บ้าน ", "Restore village signals ") + "2/4", lang + " primary 2/4 route")
		for id in ["pump","tower"]:
			g.nearest_region = id
			g.player.position = g.SPOTS[id]
			check(g._objective() == g.loc(id) + " · " + g.t("สำรวจหลักฐาน ", "Inspect clues ") + "0/2", lang + " local " + id + " evidence")
			g.progress[id].done = true
		check(g._objective() == g.t("เปิดเครื่องรับที่ท่าน้ำปลายคลอง", "Switch on the receiver at the canal landing"), lang + " mandatory finale start")
		g._read_narrative("recordings")
		var buttons:Array = g.ui.find_children("*", "Button", true, false)
		var signal_button:Button = null
		for b in buttons:
			if b.is_visible_in_tree() and b.get_meta("playtest_arg","") == "narr:signal": signal_button = b
		check(is_instance_valid(signal_button), lang + " optional receiver is still offered")
		if signal_button != null:
			signal_button.pressed.emit()
			for frame in 3: await process_frame
			check(g.entering_signal, lang + " optional action opens the receiver")
			g._narrative_answer("narr:cancel")
		g._screen("play")
		g.progress.stance = "listen"
		for id in ["icehouse","looms","kiln","weighhouse"]: g.progress.districts[id] = {"id":id,"done":true}
		var endings:Array = g._ending_panel().choices.map(func(c): return c.id)
		check(endings == ["broadcast","archive","witness","silence"], lang + " four original choices, fifth not bypassed")
	print("NARRATIVE_OBJECTIVE: %d passed, %d failed" % [passes, failures])
	quit(1 if failures else 0)
