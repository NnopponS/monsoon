extends SceneTree
## Native geometry and signal checks. This does not measure aesthetic quality.
var fail:=0
var n:=0
func check(v:bool,s:String):
	n+=1
	if not v:fail+=1;push_error(s)
func _initialize():call_deferred("run")
func run():
	var g=load("res://main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	for dims in [Vector2i(390,844),Vector2i(844,390),Vector2i(960,540),Vector2i(1280,720)]:
		root.size=dims;g.sync_scale()
		for i in 4:await process_frame
		var film:Rect2=g.ui.root.get_global_rect()
		var scale:=float(dims.x)/film.size.x
		for thai in [true,false]:
			g.ui.th=thai
			for page in ["talk","ask","ledger","compare","decide","tune"]:
				g.sheet(page)
				for i in 6:await process_frame
				var rail:Rect2=g.ui.panel.get_global_rect()
				var label:=str(dims," ",page," TH=",thai)
				check(film.grow(1).encloses(rail),label+" viewport contains rail")
				check(rail.size.x<=film.size.x-16,label+" screen edge clear")
				if page!="tune":
					check(rail.end.y>=film.end.y-22,label+" low, not a centered modal")
					if page in ["talk","ask"]:
						var max_h:=0.40 if dims.y<=540 else 0.30
						if dims.x<dims.y:max_h=0.43
						check(rail.size.y/film.size.y<=max_h,label+" dialogue height limit")
				else:
					check(rail.end.y<film.size.y*0.43,label+" recorder and ghost region uncovered")
					check(g.ui.eyebrow.get_theme_font_size("font_size")>g.ui.body.get_theme_font_size("font_size"),label+" numeric cues lead secondary status")
				check(g.ui.body.get_theme_font_size("font_size")*scale>=16,label+" readable body")
				for b:Button in g.ui.buttons.get_children():
					check(b.size.y*scale>=44 and b.size.x*scale>=44,label+" physical 44px target")
					check(rail.grow(1).encloses(b.get_global_rect()),label+" action is inside rail")
				if page in ["talk","ask","compare","decide","ledger"]:
					var points:Array[Vector3]=[]
					if page=="ledger":
						var house:Node3D=g.world.get_node("MaliGroceryHouse")
						for x in [-0.135,0.235]:
							for z in [3.095,3.345]:
								points.append(house.to_global(Vector3(x,1.011,z)))
					else:
						var actor:Node3D=g.actors.mali
						for x in [-0.082,0.082]:
							for y in [1.37,1.59]:
								points.append(actor.to_global(Vector3(x,y,-0.08)))
					for at in points:
						var pt:Vector2=g.view_cam.unproject_position(at)
						check(film.has_point(pt) and not rail.grow(1).has_point(pt),label+" actual face or paper clears rail")
				if page=="ledger":
					check(g.ui.decision_label.is_visible_in_tree(),label+" interpretation labeled")
					check(g.ui.body.get_theme_stylebox("normal").bg_color!=g.ui.panel.get_theme_stylebox("panel").bg_color,label+" distinct transcription surface")
				print("RAIL ",label," px=",Rect2(rail.position*scale,rail.size*scale)," fraction=",snappedf(rail.size.y/film.size.y,0.001))
	print("Polish UI native: ",n-fail,"/",n)
	quit(1 if fail else 0)
