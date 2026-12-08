extends SceneTree
## Layout policy for the full-screen field atlas; native mode exercises actual
## portrait/landscape windows. Test builds restore pre-existing user settings.
const Adapter=preload("res://src/systems/presentation_view.gd")
var checks:=0
var failures:=0
var native:=false
var out:=""
func _initialize()->void:run.call_deferred()
func check(v:bool,key:String)->void:
	checks+=1
	if not v:failures+=1;printerr("FAIL ",key)
func frames()->void:
	for n in 6:await process_frame
func run()->void:
	native=DisplayServer.get_name()!="headless"
	out=OS.get_environment("MONSOON_TEST_DIR")
	var app=load("res://main.tscn").instantiate()
	root.add_child(app);await frames()
	app.rpg.save_path="user://presentation-sizing-%d.json"%OS.get_process_id()
	app.lang="th";app.ui.set_language("th");app._new(true)
	app.player.set_physics_process(false)
	var adapter=app.surface_view
	var baseline:=root.content_scale_size
	var aspect:=root.content_scale_aspect
	var camera:Camera3D=app.player.camera
	var pose:Transform3D=app.player.global_transform
	var fov0:=camera.fov
	check(Adapter.logical_size(Vector2i(2560,1440))==Vector2i(1280,720),"2x desktop retains baseline typography and relative composition")
	check(Adapter.logical_size(Vector2i(390,844))==Vector2i(390,844),"portrait keeps sensible logical width")
	check(Adapter.logical_size(Vector2i(844,390))==Vector2i(844,390),"landscape keeps sensible logical height")
	for res in [Vector2i(1280,720),Vector2i(390,844),Vector2i(844,390),Vector2i(1280,720)]:
		root.size=res
		app._screen("map");await frames()
		check(app.screen=="map" and is_instance_valid(app.ui.live_map),"real atlas opens: "+str(res))
		check(root.content_scale_size==res and root.content_scale_aspect==Window.CONTENT_SCALE_ASPECT_EXPAND,"matches actual window: "+str(res))
		if native:
			await RenderingServer.frame_post_draw
			var im:=root.get_texture().get_image()
			check(im.get_size()==res,"post-draw framebuffer fills "+str(res))
			if not out.is_empty():im.save_png(out.path_join("viewport-atlas-%sx%s.png"%[res.x,res.y]))
		app._screen("play");await frames()
		check(root.content_scale_size==baseline and root.content_scale_aspect==aspect,"prior display settings restored")
		check(app.player.camera==camera and camera.current and is_equal_approx(camera.fov,fov0) and app.player.global_transform.is_equal_approx(pose),"existing camera and original position remain unchanged")
	adapter.present(root,true)
	root.size=Vector2i(800,450);await frames()
	check(root.content_scale_size==(Vector2i(800,450) if native else root.size),"resize signal works while visible")
	adapter.release();adapter.release()
	check(not root.size_changed.is_connected(adapter._resize) and root.content_scale_size==baseline and root.content_scale_aspect==aspect,"disconnect/release is idempotent")
	var p:String=app.rpg.save_path
	app.queue_free();await frames()
	for suffix in ["",".bak",".tmp"]:
		if FileAccess.file_exists(p+suffix):DirAccess.remove_absolute(ProjectSettings.globalize_path(p+suffix))
	print("PRESENTATION VIEW ",checks," checks | ",failures," failures")
	quit(int(failures>0))
