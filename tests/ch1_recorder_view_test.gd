extends SceneTree

var checks := 0
var failures := 0

func ck(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(label)

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var src := load("res://src/ch1_recorder_view.gd") as Script
	if not src or not src.can_instantiate():
		push_error("missing listening recorder view")
		quit(1)
		return
	var port := SubViewport.new()
	port.size = Vector2i(1280,720)
	root.add_child(port)
	var cam := Camera3D.new()
	cam.fov = 57
	port.add_child(cam)
	var view = src.new()
	cam.add_child(view)
	ck(not view.visible and not view.drawn, "starts holstered")
	var mesh_count: int = view.find_children("*","MeshInstance3D",true,false).size()
	var needle := view.find_child("MeterNeedle",true,false) as Node3D
	ck(needle != null and view.find_child("Reel_L",true,false) != null,"authored gauge and transport")
	if not needle:
		quit(1)
		return
	var reel := view.find_child("Reel_L",true,false) as Node3D
	var rigs: Array = view.find_children("*","Skeleton3D",true,false)
	ck(rigs.size() >= 1 and rigs[0].get_bone_count() == 32,"authored hand skeleton")
	for dims in [Vector2i(1280,720),Vector2i(390,844),Vector2i(844,390),Vector2i(360,800)]:
		port.size = dims
		for cycle in 2:
			view.set_drawn(true)
			var initial := needle.rotation.z
			view._process(0.05)
			var partway := needle.global_position
			view._process(0.36)
			ck(view.visible and view.drawn and partway.distance_to(needle.global_position)>0.001,"visible raise easing")
			var lid := view.find_child("Instrument lid",true,false) as MeshInstance3D
			var local_width:=lid.get_aabb().size.x
			var world_width:float=(lid.global_basis*Vector3(local_width,0,0)).length()
			ck(absf(world_width-.308)<.001,"physical lid width remains 308mm on "+str(dims))
			var sleeves:Array=view.find_children("RecorderSleeve*","MeshInstance3D",true,false)
			ck(sleeves.size()==2,"each wrist has a connected forearm")
			for sleeve:MeshInstance3D in sleeves:
				ck(sleeve.get_aabb().size.y>.19,"sleeve extends toward elbow")
			var depths := Vector2(INF,-INF)
			var face_min := Vector2(INF,INF)
			var face_max := Vector2(-INF,-INF)
			for m: MeshInstance3D in view.find_children("*","MeshInstance3D",true,false):
				for i in 8:
					var p := m.to_global(m.get_aabb().get_endpoint(i))
					var d := -cam.to_local(p).z
					depths = Vector2(minf(depths.x,d),maxf(depths.y,d))
					if m.name == &"Instrument lid":
						var uv := cam.unproject_position(p)/Vector2(dims)
						face_min = face_min.min(uv)
						face_max = face_max.max(uv)
			print("camera ",dims," depth(m) ",depths," face UV ",face_min,"..",face_max)
			ck(depths.x > cam.near and depths.y < cam.far,"all mesh corners outside near plane")
			ck(face_min.x>=0.0 and face_min.y>=0.53 and face_max.x<1.0 and face_max.y<1.0,"front face visible below central target")
			ck(face_max.x-face_min.x>0.12,"front face readable horizontally")
			view.set_group(2,1,false)
			view._process(0.04)
			var middle := needle.rotation.z
			view._process(0.3)
			ck(absf(middle-initial)>0.01 and absf(middle-needle.rotation.z)>0.01,"needle slews on observed knocks")
			var reel_one := reel.rotation.z
			view.set_group(2,1,false)
			view._process(0.4)
			ck(not is_zero_approx(reel_one) and is_equal_approx(reel.rotation.z,reel_one),"progress turns actual reel exactly once per solved group")
			var before := needle.rotation.z
			view.set_group(1,2,false)
			view._process(0.25)
			ck(absf(needle.rotation.z-before)>0.05,"next smaller group drops needle")
			ck(reel.rotation.z>reel_one,"second solved group advances transport")
			view.set_group(3,3,true)
			view._process(0.3)
			ck(is_equal_approx(reel.rotation.z,deg_to_rad(84.0)),"reels settle at final progress")
			view.set_drawn(false)
			view._process(0.35)
			ck(not view.drawn and not view.visible,"stows after close")
			ck(is_equal_approx(initial,needle.rotation.z),"needle resets on close")
	ck(view.find_children("*","MeshInstance3D",true,false).size()==mesh_count,"no repeated node allocation")
	view.set_reduced_motion(true)
	view.set_drawn(true)
	view.set_group(3,2,false)
	view.set_drawn(false)
	ck(not view.visible,"reduced motion stows immediately")
	view.set_group(3,2,false)
	view.set_drawn(true)
	ck(is_zero_approx(needle.rotation.z) and is_zero_approx(reel.rotation.z),"stowed signal cannot contaminate replay")
	port.free()
	print("CH1 recorder: ",checks," checks; ",failures," failed")
	quit(1 if failures else 0)
