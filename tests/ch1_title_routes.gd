extends SceneTree
var checks:=0
var failures:=0
func _initialize():call_deferred("run")
func check(ok:bool, message:String):
	checks+=1
	if not ok:failures+=1;printerr(message)
func button(g, id:String) -> Button:
	for b in g.ui.buttons.get_children():
		if b.get_meta("choice","")==id:return b
	return null
func select(g,id:String):
	var b:=button(g,id)
	if b:b.pressed.emit()
func run():
	var g=load("res://main.tscn").instantiate()
	root.add_child(g);current_scene=g
	root.size=Vector2i(1280,720);g.sync_scale()
	await process_frame
	check(g.page=="cover","Main scene begins at cover")
	check(g.ui.has_method("show_title_weather"),"Title owns a menu-only weather layer")
	var logo:TextureRect=g.ui.get("brand_logo") as TextureRect
	check(is_instance_valid(logo) and logo.is_visible_in_tree() and logo.texture!=null and logo.texture.get_width()>1000,"README logo is visible in game")
	for id in ["begin","online","settings"]:
		check(button(g,id)!=null,"Missing title action: "+id)
	select(g,"online")
	check(g.page=="online","Online opens its own screen without starting the story")
	check(g.opening==null and g.p.locked,"Selecting online cannot start solo")
	check(button(g,"back_online")!=null,"Online has a clear back action")
	g.back_from_sheet();check(g.page=="cover","Escape from Online returns to title")
	select(g,"settings");check(g.page=="settings","Settings remains functional")
	select(g,"lang");check(not g.ui.th and g.page=="settings","Language toggle stays in Settings")
	g.back_from_sheet();check(g.page=="cover","Settings back returns to title")
	for dims in [Vector2i(1280,720),Vector2i(844,390),Vector2i(390,700),Vector2i(360,640)]:
		root.size=dims;g.sync_scale()
		for thai in [true,false]:
			g.ui.th=thai
			for screen in ["cover","online"]:
				g.sheet(screen)
				for frame in 8:await process_frame
				var area:Rect2=g.ui.root.get_viewport_rect().grow(1)
				var previous:=Rect2()
				check(area.encloses(g.ui.panel.get_global_rect()),"Title panel offscreen "+str(dims)+screen)
				for b in g.ui.buttons.get_children():
					var bounds:Rect2=b.get_global_rect()
					check(bounds.size.y>=44 and area.encloses(bounds) and not previous.intersects(bounds),"Choice clipped "+str(dims)+screen)
					previous=bounds
	g.sheet("cover");select(g,"begin")
	for frame in 8:await process_frame
	check(g.page=="p00" and g.opening!=null,"Solo opens the real P00 room")
	check(not is_instance_valid(logo) or not logo.is_visible_in_tree(),"Logo does not overlay gameplay")
	print("CH1 title routes and sizing: ",checks-failures,"/",checks)
	quit(1 if failures else 0)
