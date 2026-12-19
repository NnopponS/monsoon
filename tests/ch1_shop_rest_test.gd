extends SceneTree
## Exercises the real interaction and recovery paths with fixed world positions.
var failures := 0
var checks := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr(label)

func run() -> void:
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	await physics_frame
	# Set the saved investigation state directly to isolate the location bug.
	game.set_process(false)
	game.set_physics_process(false)
	game.page = ""
	game.ui.modal = false
	game.inv.stage = "investigate"
	var house: Node3D = game.world.get_node("MaliGroceryHouse")
	var street_spot := Vector3(.4, .15, 6.1)
	game.p.global_position = street_spot
	game.p.face(Vector3(.4, .15, 4.6))
	game.hp = game.hp_max - 10.0
	var hp: float = game.hp
	check(game.nearest_to_player() != "camp_spot", "street must not offer rest in the shop")
	game.tick_combat(.1)
	check(is_equal_approx(game.hp, hp), "street must not grant shop recovery")
	game.interact()
	check(not game.has_meta("camp_idx"), "interacting from the street must not progress shop scenes")
	if game.ui.modal:
		game.ui.modal = false
	game.p.global_position = house.to_global(Vector3(-.64, 2.97, 6.8))
	game.p.face(house.to_global(Vector3(-.64, .7, 7.6)))
	check(game.nearest_to_player() != "camp_spot", "same position upstairs must not offer the ground-floor bench")
	hp = game.hp
	game.tick_combat(.1)
	check(is_equal_approx(game.hp, hp), "upstairs must not grant ground-floor recovery")
	game.p.global_position = house.to_global(Vector3(-.64, .01, 6.8))
	game.p.face(house.to_global(Vector3(-.64, .7, 5.0)))
	check(game.nearest_to_player() != "camp_spot", "looking away must not select the bench")
	game.p.face(house.to_global(Vector3(-.64, .7, 7.6)))
	await physics_frame
	await physics_frame
	check(game.nearest_to_player() == "camp_spot", "rest prompt should appear at the grocery bench")
	hp = game.hp
	game.tick_combat(.1)
	check(game.hp > hp, "grocery bench should grant recovery")
	game.interact()
	check(game.get_meta("camp_idx", 0) == 1 and game.ui.modal, "actual rest interaction starts the first camp dialogue")
	game.queue_free()
	await process_frame
	print("CH1 shop rest: ", checks - failures, "/", checks)
	quit(1 if failures else 0)
