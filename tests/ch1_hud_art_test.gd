extends SceneTree
## The visual contract keeps camera framing, but replaces each opaque app panel.
var checks:=0
var failures:=0
func ck(value:bool, why:String):
	checks+=1
	if not value:failures+=1;printerr(why)
func _initialize(): call_deferred("run")
func run():
	var g=load("res://main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	for dims in [Vector2i(390,844),Vector2i(844,390),Vector2i(1280,720)]:
		root.size=dims;g.sync_scale()
		for lang in [true,false]:
			g.ui.th=lang
			for page in ["cover","talk","ledger","tune","pause","done"]:
				g.sheet(page)
				for i in 5:await process_frame
				var ctx:=str(dims," ",lang," ",page)
				var stock:StyleBoxFlat=g.ui.panel.get_theme_stylebox("panel")
				ck(stock.bg_color.a<0.08, ctx+" opaque UI panel remains")
				var veil:=g.ui.root.get_node_or_null("CinemaFalloff") as TextureRect
				ck(is_instance_valid(veil) and veil.visible and veil.mouse_filter==Control.MOUSE_FILTER_IGNORE,ctx+" missing backdrop or captures input")
				var first:Button=g.ui.buttons.get_child(0)
				var idle:StyleBoxFlat=first.get_theme_stylebox("normal")
				ck(idle.bg_color.a<0.12,ctx+" ordinary choice still looks like a card")
				ck(first.has_focus() and first.size.y>=44,ctx+" focus or target height regressed")
				if page=="talk":
					ck(g.ui.body.get_theme_font_size("font_size")>g.ui.title.get_theme_font_size("font_size"),ctx+" speaker label dominates the spoken line")
					ck(is_zero_approx(idle.bg_color.a),ctx+" inactive dialogue still has a row box")
				if page=="tune":
					var leave:Button=g.ui.buttons.get_child(-1)
					ck(leave.get_global_rect().position.y>first.get_global_rect().position.y and g.ui.panel.size.x<=460,ctx+" recorder dismiss is not outside the compact number row")
			g.reopen_world()
			await process_frame
			var backdrop:=g.ui.root.get_node_or_null("CinemaFalloff") as TextureRect
			ck(is_instance_valid(backdrop) and not backdrop.visible,"modal backdrop remains during play")
	print("CH1 HUD surfaces and input: ",checks-failures,"/",checks)
	quit(1 if failures else 0)
