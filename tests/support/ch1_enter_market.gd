extends RefCounted
## Chapter fixtures start at the market by playing through the same visible
## six choices as a player. No production skip or mutable clock/frame shortcut.
static func proceed(g)->void:
	for beat in ["package","phone","fon","unsigned","doubt","departure"]:
		if g.page!="p00" or g.opening.beat!=beat:
			push_error("P00 test entry out of order at "+beat);return
		if beat=="unsigned":
			for _i in 600:
				if g.opening.clue_finished:break
				await g.get_tree().physics_frame
		var choice:Button=g.ui.buttons.get_child(0)
		if choice.disabled or choice.get_meta("choice")!="p00_next":
			push_error("P00 missing enabled physical action "+beat);return
		choice.pressed.emit()
	# Redesign canon scenes (SCN-P01…) play as sheets between the room and the market.
	for _i in 24:
		if g.page!="canon":break
		var c:Button=g.ui.buttons.get_child(0)
		if c.get_meta("choice")!="canon_next":break
		c.pressed.emit()
