extends SceneTree
## Screen-space geometry test of produced interior and UI; NOT a rendered image or an art review.
var g
var checks:=0
var errors:=0
func _initialize():call_deferred("run")
func ck(v:bool,label:String):
	checks+=1
	if not v:errors+=1;push_error(label)
func run():
	g=load("res://main.tscn").instantiate();root.add_child(g)
	for dims in [Vector2i(1280,720),Vector2i(390,844),Vector2i(844,390)]:
		root.size=dims;g.sync_scale()
		for thai in [true,false]:
			g.ui.th=thai
			for page in ["talk","ask","compare","decide","ledger"]:
				g.sheet(page)
				for i in 5:await process_frame
				var role:="ledger" if page=="ledger" else ("ledger_talk" if page=="ask" else "mali")
				var label:String=str(dims)+" TH="+str(thai)+" "+page
				var mount:Vector3=g.shop_marks[role+"_camera"].global_position
				var aim:Vector3=g.shop_marks[role+"_camera_look"].global_position
				ck(g.view_cam.global_position.distance_to(mount)<0.001,label+" physical camera mount")
				ck((-g.view_cam.global_basis.z).dot((aim-mount).normalized())>0.999,label+" physical camera aim")
				var panel:Rect2=g.ui.panel.get_global_rect().grow(1.0)
				var viewport:Rect2=root.get_visible_rect()
				var probes:Array[Vector3]=[aim]
				if page=="ledger":
					# Four page corners, using the actual paper extent of the authored GLB.
					var house:Node3D=g.world.get_node("MaliGroceryHouse")
					for x in [-0.135,0.235]:
						for z in [3.095,3.345]:probes.append(house.to_global(Vector3(x,1.011,z)))
				else:
					# Asymmetric local skin samples bracket Mali's forehead, cheeks and chin.
					var actor:Node3D=g.actors.mali
					for x in [-0.082,0.082]:
						for y in [1.37,1.59]:probes.append(actor.to_global(Vector3(x,y,-0.08)))
				if page=="ask":
					var camera:Camera3D=g.view_cam
					var book:Vector3=g.shop_marks["ledger_sight"].global_position
					var face:Vector3=g.shop_marks["mali_sight"].global_position
					var face_depth:=-(camera.to_local(face)).z
					var book_depth:=-(camera.to_local(book)).z
					ck(face_depth/book_depth<1.52,label+" adult and ledger are on reasonably similar depth planes")
					var house:Node3D=g.world.get_node("MaliGroceryHouse")
					for x in [-0.135,0.235]:
						for z in [3.095,3.345]:probes.append(house.to_global(Vector3(x,1.011,z)))
				var count:=0
				for at in probes:
					var screen:Vector2=g.view_cam.unproject_position(at)
					if viewport.has_point(screen) and not panel.has_point(screen):count+=1
				ck(count==probes.size(),label+" face/page corners clear ("+str(count)+"/"+str(probes.size())+")")
				print(label," ",count,"/",probes.size()," clear")
	print("Chapter shop cinematography: ",checks," checks, ",errors," failed")
	quit(1 if errors else 0)
