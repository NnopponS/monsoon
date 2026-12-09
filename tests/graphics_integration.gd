extends SceneTree
## Verifies that the graphics module is actually wired into the running game.

var checks := 0
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, description: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL: "+description)

func frames(count: int = 4) -> void:
	for i in count:
		await process_frame

func run() -> void:
	var path := "user://monsoon_display.cfg"
	var backup := ""
	if FileAccess.file_exists(path):
		backup = FileAccess.get_file_as_string(path)
	var app = load("res://main.tscn").instantiate()
	root.add_child(app)
	await frames()

	check(app.graphics != null, "game owns graphics settings service")
	if app.graphics != null:
		var initial := str(app.graphics.get_setting("preset"))
		check(["low","balanced","high","adaptive"].has(initial), "initial preset is canonical: "+initial)
		check(is_equal_approx(root.scaling_3d_scale,float(app.graphics.get_setting("render_scale"))), "viewport render scale matches initial preset")
		app._action("quality","")
		await frames()
		var after := str(app.graphics.get_setting("preset"))
		check(after != initial, "quality action cycles preset from %s to %s" % [initial,after])
		check(is_equal_approx(root.scaling_3d_scale,float(app.graphics.get_setting("render_scale"))), "viewport render scale follows cycled preset")
		check(app.screen=="title", "title quality action rebuilds title rather than dropping into pause")

	app._screen("pause")
	await frames()
	var labels := PackedStringArray()
	for button in app.ui.overlay.find_children("*","Button",true,false):
		if button is Button and button.is_visible_in_tree(): labels.append(String(button.text))
	var joined := " | ".join(labels)
	check(joined.contains("Graphics") or joined.contains("กราฟิก"), "pause exposes graphics preset control")
	check(joined.contains("%"), "pause graphics control exposes effective render scale")

	if app.graphics != null:
		app.graphics.select_preset("adaptive")
		app._apply_graphics()
		await frames()
		check(str(app.graphics.get_setting("preset"))=="adaptive", "adaptive preset can be selected")
		check(is_equal_approx(root.scaling_3d_scale,float(app.graphics.get_setting("render_scale"))), "adaptive preset applies viewport scale")
		check(is_instance_valid(app.valley_light) and app.valley_light.practical_light_budget>=2, "weather receives practical-light budget")

	app.queue_free()
	await frames()
	if backup.is_empty():
		if FileAccess.file_exists(path): DirAccess.remove_absolute(path)
	else:
		var out := FileAccess.open(path,FileAccess.WRITE)
		if out != null:
			out.store_string(backup)
			out.close()
	print("GRAPHICS INTEGRATION CHECKS done, checks: ",checks,", failures: ",failures)
	quit(1 if failures>0 else 0)
