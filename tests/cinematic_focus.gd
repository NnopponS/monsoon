extends SceneTree
## Sends real GUI events through the production Market film, not method calls.
var checks := 0
var failures := 0
var vote_count := 0

func _initialize() -> void:
	run.call_deferred()

func check(value:bool, label:String) -> void:
	checks += 1
	if not value:
		failures += 1
		printerr("FAIL ", label)

func key(k:Key) -> void:
	for down:bool in [true,false]:
		var event := InputEventKey.new()
		event.keycode = k
		event.pressed = down
		root.push_input(event, true)

func pad(code:JoyButton) -> void:
	for down:bool in [true,false]:
		var event := InputEventJoypadButton.new()
		event.button_index = code
		event.pressed = down
		root.push_input(event, true)

func veto() -> bool:
	vote_count += 1
	return false

func run() -> void:
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.rpg.save_path = "user://film-focus-%d.json"%OS.get_process_id()
	game._new(true)
	# Godot does not attach the film on a headless display; use the same
	# controller and callbacks that are wired by the real main scene.
	if not is_instance_valid(game.film):
		game.film = load("res://src/story/cinematic.gd").new()
		game.add_child(game.film)
		game.film.finished.connect(game._film_ended)
	game.film.skip_guard = game._request_film_skip
	for locale:String in ["en","th"]:
		game.lang = locale
		game.ui.set_language(locale)
		game._film("market", "play")
		await process_frame
		var pause:Button = game.film.pause_button
		check(pause.text==("พัก" if locale=="th" else "Pause"), "localized Pause "+locale)
		pause.grab_focus()
		await process_frame
		check(root.gui_get_focus_owner()==pause, "Pause owns keyboard focus "+locale)
		key(KEY_ENTER)
		await process_frame
		check(game.screen=="cinematic" and game.film.film_paused, "focused Pause must not skip "+locale)
		if game.film.running:
			key(KEY_SPACE)
			await process_frame
		check(game.screen=="cinematic" and not game.film.film_paused, "focused Resume works with Space "+locale)
		if game.film.running:
			pad(JOY_BUTTON_START)
			await process_frame
		check(game.screen=="cinematic" and game.film.film_paused, "controller Start can pause "+locale)
		if game.film.running:
			key(KEY_ESCAPE)
			await process_frame
		check(game.screen=="play" and game.player.camera.current, "Escape restores actual camera "+locale)
		game._film("market","play")
		game.film.skip_guard = veto
		game.film._skip.grab_focus()
		var prior := vote_count
		key(KEY_ENTER)
		await process_frame
		check(game.film.running and vote_count==prior+1, "focused Skip sends exactly one guarded vote "+locale)
		game.film.skip_guard = game._request_film_skip
		pad(JOY_BUTTON_B)
		await process_frame
		check(game.screen=="play" and game.player.camera.current, "controller Back still exits "+locale)
	var path:String = game.rpg.save_path
	game.queue_free()
	for i in 4: await process_frame
	for suffix in ["", ".tmp", ".bak"]:
		if FileAccess.file_exists(path+suffix):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path+suffix))
	print("CINEMATIC FOCUS ", checks, " checks | ", failures, " failures")
	quit(int(failures>0))
