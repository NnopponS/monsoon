extends SceneTree
## Actual production title + save/load. Uses a unique test-only save slot.
var checks:=0
var failures:=0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, message: String) -> void:
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL: ",message)

func button(hud, id: String) -> Button:
	for b: Button in hud.overlay.find_children("*","Button",true,false):
		if b.is_visible_in_tree() and b.get_meta("playtest_action","")==id: return b
	return null

func run() -> void:
	var game=load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	var hud=game.ui
	var path: String="user://title-checkpoint-%s-%s.json"%[Time.get_ticks_usec(),OS.get_process_id()]
	game.rpg.save_path=path
	game._title()
	check(button(hud,"new")!=null and button(hud,"continue")==null,"fresh install can begin in one action")
	game._new(true)
	game.progress.records.append("checkpoint-test")
	game._write()
	var saved:=FileAccess.get_file_as_string(path)
	game._title()
	hud.focus_pad_menu()
	check(root.gui_get_focus_owner()==button(hud,"continue"),"returning controller player defaults to Continue")
	check(button(hud,"new")==null,"no one-click overwrite on the title")
	var review:=button(hud,"review_new_run")
	if review:
		review.pressed.emit()
		check(root.gui_get_focus_owner()==button(hud,"keep_checkpoint"),"confirmation defaults to keeping the save")
		check(game.screen=="title" and FileAccess.get_file_as_string(path)==saved,"entering review leaves actual save byte-identical")
		var back:=InputEventJoypadButton.new();back.button_index=JOY_BUTTON_B;back.pressed=true
		root.push_input(back,true)
		check(root.gui_get_focus_owner()==button(hud,"continue") and button(hud,"new")==null,"controller Back cancels without starting")
		hud.set_language("th")
		button(hud,"review_new_run").pressed.emit()
		check(button(hud,"keep_checkpoint").text=="เก็บจุดบันทึกเดิม","Thai checkpoint choice is localized")
		var escape:=InputEventKey.new();escape.keycode=KEY_ESCAPE;escape.pressed=true
		root.push_input(escape,true)
		check(button(hud,"continue")!=null and FileAccess.get_file_as_string(path)==saved,"Escape cancels without writing to disk")
		button(hud,"continue").pressed.emit()
		await process_frame
		check(game.screen=="play" and "checkpoint-test" in game.progress.records,"Continue restores genuine evidence")
		game._title()
		button(hud,"review_new_run").pressed.emit()
		button(hud,"new").pressed.emit()
		await process_frame
		check("checkpoint-test" not in game.progress.records and FileAccess.get_file_as_string(path)!=saved,"explicit replacement alone starts fresh")
	else: check(false,"returning player can inspect a new run")
	game.queue_free()
	await process_frame
	for suffix in ["",".bak",".tmp"]:
		if FileAccess.file_exists(path+suffix): DirAccess.remove_absolute(ProjectSettings.globalize_path(path+suffix))
	print("TITLE CHECKPOINT UX ",checks," CHECKS, ",failures," FAILURES")
	quit(int(failures>0))
