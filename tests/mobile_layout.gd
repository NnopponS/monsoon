extends SceneTree
func _initialize():call_deferred("run")
func run():
	var g=load("res://main.tscn").instantiate();root.add_child(g);await process_frame
	for s in [Vector2i(390,844),Vector2i(844,390),Vector2i(1280,720)]:
		root.size=s;await process_frame;await process_frame
		g.sheet("ledger");await process_frame;await process_frame
		var scale=float(s.x)/g.ui.root.size.x
		print("screen ",s," logical ",g.ui.root.size," physical body px ",snappedf(g.ui.body.get_theme_font_size("font_size")*scale,.01)," Thai heading size ",g.ui.title.size," last doc option ",g.ui.buttons.get_child(-1).get_global_rect())
		for p in ["talk","notice","crate","compare","decide","tune"]:
			g.sheet(p);await process_frame
			var rect:Rect2=g.ui.buttons.get_child(-1).get_global_rect()
			if rect.end.y>g.ui.root.size.y+.1:printerr("CLIPPED: ",s," / ",p," / ",rect.end.y)
		g.reopen_world()
		g.ui.say("ป้ามะลิ: เรือโดยสารหยุด แต่เรือขนข้าวของป้าไม่ได้หยุด เพราะมีคนอีกฝั่งรอรับของอยู่")
		await process_frame
		print("caption lines: ",g.ui.caption.get_line_count()," box: ",g.ui.caption.get_global_rect()," physical px: ",snappedf(g.ui.caption.get_theme_font_size("font_size")*scale,.01))
	quit()
