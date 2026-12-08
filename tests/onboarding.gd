extends SceneTree
# Onboarding verification: strict step order, real-action accumulation,
# out-of-order tolerance, skip input, persistence round-trip, corrupt-data
# sanitizing, device-adaptive prompts, player observation and auto-completion.

var failures := 0

class FakePlayer:
	extends Node3D
	signal dashed
	var yaw := 0.0
	var pitch := 0.0
	var active := true

func check(cond: bool, label: String) -> void:
	if not cond:
		failures += 1
		print("FAIL: ", label)
	else:
		print("ok: ", label)

func make_card() -> CanvasLayer:
	var card: CanvasLayer = load("res://src/systems/onboarding.gd").new()
	root.add_child(card)
	return card

func _init() -> void:
	var CONTROLS = load("res://src/systems/controls.gd")
	var ONBOARDING = load("res://src/systems/onboarding.gd")
	CONTROLS.ensure_actions()

	# 1. Ordered, action-driven advancement through the complete sequence.
	var card = make_card()
	await process_frame
	card.begin()
	check(card.current_step() == "look", "fresh tutorial starts at look")
	card._process(10.0)
	check(card.current_step() == "look", "elapsed time alone never advances a step")
	card.notify_looked(0.20)
	check(card.current_step() == "look", "partial looking does not advance")
	card.notify_looked(0.40)
	check(card.current_step() == "move", "accumulated look input advances to move")
	card.notify_moved(2.0)
	check(card.current_step() == "move", "partial movement does not advance")
	card.notify_moved(1.9)
	check(card.current_step() == "dodge", "accumulated movement advances to dodge")
	card.notify_dodged()
	check(card.current_step() == "interact", "dodge advances to interact")
	card.notify_interacted()
	check(card.current_step() == "pulse", "completed interaction advances to pulse")
	card.notify_pulse()
	check(card.current_step() == "route", "pulse advances to route-following")
	check(card.is_active() and card.visible, "route card remains active and visible before arrival")
	card.notify_objective_reached()
	check(card.status == "done" and not card.visible, "objective arrival completes the ordered tutorial")

	# 2. Out-of-order actions are banked instead of softlocking or being lost.
	card = make_card()
	await process_frame
	card.begin()
	card.notify_moved(10.0)
	card.notify_dodged()
	card.notify_interacted()
	card.notify_pulse()
	check(card.current_step() == "look", "out-of-order input does not skip the look lesson")
	card.notify_looked(0.60)
	check(card.current_step() == "route", "banked movement/dodge/interact/pulse count when their steps arrive")
	card.notify_objective_reached()
	check(card.status == "done", "banked sequence can complete normally at the objective")

	# 3. Visible hold-to-skip input: keyboard X must be held, not tapped.
	card = make_card()
	await process_frame
	card.begin()
	var press := InputEventKey.new()
	press.physical_keycode = KEY_X
	press.keycode = KEY_X
	press.pressed = true
	card._input(press)
	card._process(0.50)
	check(card.status == "active" and card.skip_bar.value > 0.0, "short skip hold shows progress without skipping")
	card._process(0.80)
	check(card.status == "skipped" and not card.visible, "holding X long enough skips and hides the tutorial")
	var skipped_data: Dictionary = card.serialize()
	card = make_card()
	await process_frame
	card.restore(skipped_data)
	check(card.status == "skipped" and not card.visible, "restored skip stays hidden")
	card.notify_looked(1.0)
	card.notify_dodged()
	check(card.status == "skipped", "post-skip notifications never resurrect the card")

	# 3b. The pad skip affordance is R3 and also requires a sustained hold.
	card = make_card()
	await process_frame
	card.begin()
	var pad_press := InputEventJoypadButton.new()
	pad_press.button_index = JOY_BUTTON_RIGHT_STICK
	pad_press.device = 0
	pad_press.pressed = true
	card._input(pad_press)
	card._process(0.45)
	check(card.status == "active" and card.skip_bar.value > 0.0, "short R3 hold shows progress without skipping")
	card._process(0.85)
	check(card.status == "skipped", "holding R3 long enough skips on pads")

	# 4. Serialize/restore round-trip preserves step and banked out-of-order input.
	card = make_card()
	await process_frame
	card.begin()
	card.notify_looked(0.60)
	card.notify_moved(1.4)
	card.notify_dodged()
	card.notify_pulse()
	var saved: Dictionary = card.serialize()
	var restored = make_card()
	await process_frame
	restored.restore(saved)
	check(restored.status == "active" and restored.current_step() == "move", "round-trip restores active step")
	check(absf(restored.move_total - 1.4) < 0.001 and restored.dodge_count == 1 and restored.pulse_count == 1, "round-trip restores progress and banked actions")
	restored.notify_moved(2.4)
	check(restored.current_step() == "interact", "restored banked dodge counts when movement finishes")
	restored.notify_interacted()
	check(restored.current_step() == "route", "restored banked pulse counts after interaction")

	# 5. Corrupt data is sanitized into safe ranges and terminal states survive.
	var junk: Dictionary = ONBOARDING.sanitize("not a dictionary")
	check(junk.get("status", "") == "idle", "non-dictionary data sanitizes to idle")
	card = make_card()
	await process_frame
	card.restore(null)
	check(card.status == "idle" and not card.visible, "missing save data restores as idle rather than intruding on old expeditions")
	var damaged: Dictionary = ONBOARDING.sanitize({"version": 1, "status": "active", "step": 999, "look": INF, "move": -99.0, "dodges": "bad", "objective": "yes"})
	check(damaged.get("status", "") == "active", "damaged active dictionary remains safe-active")
	check(int(damaged.get("step", -1)) == ONBOARDING.STEP_ORDER.size() - 1, "corrupt active step clamps inside the sequence")
	check(is_finite(float(damaged.get("look", INF))) and float(damaged.get("move", -1.0)) == 0.0, "corrupt numeric progress clamps finite and non-negative")
	check(damaged.get("objective", true) == false, "non-boolean objective flag is rejected")
	var terminal: Dictionary = ONBOARDING.sanitize({"version": "bad", "status": "done", "step": "bad"})
	check(terminal.get("status", "") == "done", "valid completion is preserved even when version data is damaged")
	card = make_card()
	await process_frame
	card.restore(damaged)
	check(card.status == "active" and card.current_step() == "route", "restoring damaged data cannot skip straight to completion")

	# 6. Device-adaptive prompts and language direction.
	card = make_card()
	await process_frame
	card.begin()
	card.notify_looked(0.60)
	card.notify_moved(4.0)
	check(card.current_step() == "dodge", "prompt fixture reaches dodge step")
	card.set_language("en")
	card.set_prompt_style("keyboard")
	check(card.body_label.text.contains("Shift") and card.skip_label.text.contains("X"), "keyboard prompts use Shift and hold-X skip")
	card.set_prompt_style("xbox")
	check(card.body_label.text.contains("B") and card.skip_label.text.contains("R3"), "xbox prompts use B and R3 skip")
	card.set_prompt_style("ps")
	check(card.body_label.text.contains("Circle") and card.skip_label.text.contains("R3"), "ps prompts use Circle and R3 skip")
	for old_event: InputEvent in InputMap.action_get_events("dodge"):
		if old_event is InputEventKey:
			InputMap.action_erase_event("dodge", old_event)
	var rebound := InputEventKey.new()
	rebound.physical_keycode = KEY_F10
	rebound.keycode = KEY_F10
	InputMap.action_add_event("dodge", rebound)
	card.set_prompt_style("keyboard")
	check(card.body_label.text.contains("F10"), "keyboard prompts refresh after rebinding")
	CONTROLS.reset_action("dodge")
	card.set_prompt_style("keyboard")
	card.notify_dodged()
	card.notify_interacted()
	card.notify_pulse()
	check(card.current_step() == "route" and card.body_label.text.contains("G"), "route step teaches keyboard guide toggle")
	card.set_prompt_style("xbox")
	check(card.body_label.text.contains("D-pad up"), "route step teaches pad guide toggle")
	card.set_language("th")
	check(card.body_label.text.contains("กด"), "Thai copy uses Thai-first localization")

	# 7. Installed player observation detects real yaw/position deltas and hides outside play.
	var fake := FakePlayer.new()
	root.add_child(fake)
	card = make_card()
	await process_frame
	card.install(fake)
	card.begin()
	for i in 3:
		fake.yaw += 0.20
		card._process(0.016)
	check(card.current_step() == "move", "installed player look deltas advance look step")
	for i in 4:
		fake.position.x += 1.0
		card._process(0.016)
	check(card.current_step() == "dodge", "installed player position deltas advance move step")
	fake.dashed.emit()
	check(card.current_step() == "interact", "install connects the existing dashed signal")
	fake.active = false
	card._process(0.016)
	check(not card.visible, "card hides whenever the player is not in play")
	fake.active = true
	card._process(0.016)
	check(card.visible, "card returns when gameplay resumes")

	# 8. Arriving at the first objective auto-completes regardless of step state.
	card = make_card()
	await process_frame
	card.begin()
	card.notify_objective_reached()
	check(card.status == "done" and not card.visible, "early objective arrival auto-completes tutorial")
	var completed_data: Dictionary = card.serialize()
	card = make_card()
	await process_frame
	card.restore(completed_data)
	check(card.status == "done" and not card.visible, "restored completion stays hidden")
	check(ONBOARDING.ACTIVE_TIME_TARGET < 180.0, "designed active-time target stays under three minutes")

	print("ONBOARDING CHECKS done, failures: ", failures)
	quit(failures)
