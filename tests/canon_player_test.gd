extends SceneTree

var failures := 0
func ck(cond: bool, msg: String) -> void:
	if not cond:
		failures += 1
		print("FAIL ", msg)

class FakeUI:
	var th := true

class FakeHost:
	var ui := FakeUI.new()

func _init():
	var CP = load("res://src/canon_player.gd")
	var host := FakeHost.new()
	var player = CP.new()
	player.host = host
	ck(player.setup(host, "SCN-P00"), "setup loads SCN-P00")
	ck(player.line_count() == 7, "SCN-P00 has 7 lines")
	ck("ต้น: ใครวะ" in player.current_text(), "first line thai speaker prefix")
	host.ui.th = false
	ck("Ton:" in player.current_text(), "english speaker prefix")
	var steps := 0
	while not player.next():
		steps += 1
		if steps > 20:
			break
	ck(player.finished, "scene finishes after all lines")
	ck(steps == 6, "exactly 6 next() calls to exhaust 7 lines")
	var bad = CP.new()
	bad.host = host
	ck(not bad.setup(host, "SCN-NOPE"), "unknown scene rejected")
	print("canon_player_test: %d failures" % failures)
	quit(1 if failures > 0 else 0)
