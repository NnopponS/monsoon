extends SceneTree
const HAULER=preload("res://src/ch1_boatman_visual.gd")
var errors:=0
var checks:=0
func test(value:bool,label:String)->void:
	checks+=1
	if not value:push_error(label);errors+=1
func _initialize()->void:
	call_deferred("run")
func run()->void:
	var root3:=Node3D.new();root.add_child(root3)
	var h=HAULER.new();h.present("warning",1.);root3.add_child(h)
	var post=h.get_node("SlipBellPost")
	test(h.rig.get_bone_count()>=19,"Articulated actor missing")
	test(is_equal_approx(h.post_collision.shape.radius,.08) and is_equal_approx(h.post_collision.shape.height,1.78),"Narrow collidable timber")
	test(post.position.distance_to(Vector3(1.26,0,2.9))<.01,"Bell station out of reach")
	test(maxf(h.left_grip.y,h.right_grip.y)>1.55 and minf(h.left_grip.y,h.right_grip.y)>1.07,"Windup not physically raised")
	print("WARN GRIP ",h.left_grip," ",h.right_grip)
	for state in ["approach","warning","sweep","recovery","stagger","cleared"]:
		for t in [0.,.5,1.]:
			h.present(state,t)
			test(h.rope.visible==(state!="cleared"),"Visibility "+state)
			if state=="cleared":continue
			var a:AABB=h.rope.mesh.get_aabb()
			test(a.position.y>=-.005,"Rope below deck "+state)
			test(a.position.x<-.8 and a.end.x>.8,"Lane width "+state)
			if state=="sweep":test(absf(h.front-lerpf(.28,4.2,t))<.02,"Sweep timing")
	for keep in [true,false]:
		h.present_fixture(keep)
		test(post.is_visible_in_tree(),"Fixture must persist")
		test(h.tether.is_visible_in_tree()==keep,"Evidence decision representation")
		test(not h.crew.is_visible_in_tree() and not h.rope.is_visible_in_tree(),"Fixture with actor")
	var out:=OS.get_environment("HAULER_EVIDENCE")
	if not out.is_empty():
		var env:=Environment.new();env.background_mode=Environment.BG_COLOR;env.background_color=Color("#5d6868");env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;env.ambient_light_color=Color("#b5c8d2");env.ambient_light_energy=.72
		var we:=WorldEnvironment.new();we.environment=env;root3.add_child(we)
		var light:=DirectionalLight3D.new();light.rotation_degrees=Vector3(-54,29,0);light.light_energy=1.4;light.shadow_enabled=true;root3.add_child(light)
		var deck:=CSGBox3D.new();deck.size=Vector3(6,.15,7);deck.position=Vector3(0,-.08,1.8);var mat:=StandardMaterial3D.new();mat.albedo_color=Color("#7f7464");deck.material=mat;root3.add_child(deck)
		var cam:=Camera3D.new();root3.add_child(cam);cam.position=Vector3(-2.25,1.7,5.75);cam.look_at(Vector3(.10,.85,1.5));cam.fov=49.;cam.current=true
		var states=["approach","warning","sweep","stagger","cleared"];var times=[.6,.95,.62,.15,1.]
		for i in states.size():
			h.present(states[i],times[i]);await process_frame;await process_frame;await RenderingServer.frame_post_draw
			test(root.get_texture().get_image().save_png(out+"/"+states[i]+".png")==OK,"Capture "+states[i])
		for keep in [true,false]:
			h.present_fixture(keep);await process_frame;await process_frame;await RenderingServer.frame_post_draw
			var pretty:="tied" if keep else "taken"
			test(root.get_texture().get_image().save_png(out+"/"+pretty+".png")==OK,"Capture fixture "+pretty)
	print("HAULER_ART_CHECKS ",checks-errors,"/",checks)
	root3.queue_free();await process_frame;quit(0 if errors==0 else 1)
