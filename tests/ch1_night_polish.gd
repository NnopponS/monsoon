extends SceneTree
## Structural and coverage safeguards, not a claim that an image/phone passes art review.
var total:=0
var failed:=0
func chk(ok:bool,what:String):
	total+=1
	if not ok:
		failed+=1
		push_error(what)
func _initialize():call_deferred("run")
func run():
	var w=load("res://src/khlong_tan.gd").new()
	root.add_child(w);w.setup()
	var env:Environment=w._sky.environment
	chk(env.background_mode==Environment.BG_SKY and env.sky!=null,"actual sky")
	chk(env.fog_sky_affect==0 and env.fog_depth_begin>=16,"no veil in front of shop or across sky")
	chk(env.ambient_light_energy<.65 and env.ambient_light_color.b>env.ambient_light_color.r,"cool ambient fill")
	chk(w._sun.shadow_enabled and w._sun.light_energy<.5 and w._sun.light_color.b>w._sun.light_color.r,"single cool shadow key")
	chk(w.get_node("ghost").position.is_equal_approx(Vector3(-7.05,.06,-14.24)),"canonical G01 position")
	chk(w.get_node("notice").position.is_equal_approx(Vector3(1.94,1.25,-10.45)),"canonical pier notice")
	chk(w.find_child("KhlongTan_Canal_Drains_and_Landing",true,false)!=null,"authored walk loaded")
	chk(w.find_child("Ticket_rolls_and_shift_light",true,false)!=null and w.find_child("Shift_lantern_counter_spill",true,false)!=null,"masked booth lamp retained")
	var house:Node3D=w.get_node("MaliGroceryHouse")
	for k in ["mali","mali_camera","mali_camera_look","ledger","ledger_camera","ledger_camera_look"]:
		chk(house.to_global(house.POINTS[k]).distance_to(w.get_node(k).global_position)<.001,k+" preserved")
	for spec in [
		["Mali_sign_and_threshold",w.get_node("mali_door").global_position+Vector3.UP*.1],
		["Canal_silver_edge",w.get_node("ghost").global_position+Vector3.UP*1.25],
		["Notice_paper_bounce",w.get_node("notice").global_position]]:
		var l:=w.find_child(str(spec[0]),true,false) as SpotLight3D
		chk(l!=null,str(spec[0])+" exists")
		if not l:continue
		var ray:Vector3=spec[1]-l.global_position
		chk(ray.length()<l.spot_range and rad_to_deg(ray.angle_to(-l.global_basis.z))<l.spot_angle,str(spec[0])+" reaches intended surface")
		chk(not l.shadow_enabled and l.light_cull_mask==1,str(spec[0])+" no new shadow or recorder glare")
	var tube:=house.get_node("Counter_tube") as OmniLight3D
	for k in ["mali_sight","ledger_sight"]:
		chk(tube.global_position.distance_to(w.get_node(k).global_position)<2.3 and tube.light_color.r>tube.light_color.b,k+" within warm practical")
	var counter:=house.find_child("Counter_and_ledger",true,false) as MeshInstance3D
	var papers:=0
	for i in counter.mesh.get_surface_count():
		var material=counter.get_surface_override_material(i)
		if material is ShaderMaterial and material.get_shader_parameter("spread") is Texture2D:
			papers+=1
			var visible_sheet:Texture2D=material.get_shader_parameter("spread")
			chk(counter.mesh.surface_get_material(i).resource_name=="paper","print on the GLB's actual paper primitive")
			chk(visible_sheet.get_width()==1024 and visible_sheet.get_height()==690,"two-page dispatch texture loaded")
	chk(papers==1,"one material on two physical pages; no overlay or duplicate geometry")
	var active_shadows:=0
	for l:Light3D in w.find_children("*","Light3D",true,false):
		if l.shadow_enabled:active_shadows+=1
	chk(active_shadows==1,"original single directional shadow")
	chk(house.get_node("Sign_lamp_glass") is MeshInstance3D,"visible lamp source attached to sign")
	chk(w.get_node("Khlong_current").material_override is ShaderMaterial,"existing single canal plane")
	var roughs:={}
	for mk in ["tin","rail","rope"]:
		var mm:Material=w._mat(mk)
		roughs[mk]=mm.get_shader_parameter("rough") if mm is ShaderMaterial else (mm as StandardMaterial3D).roughness
	chk(roughs["tin"]<roughs["rail"] and roughs["rail"]<roughs["rope"],"metal/wet timber/rope material hierarchy")
	print("Night art structural safeguards: ",total-failed,"/",total,". Art still requires rendered sign/face/ghost review.")
	quit(int(failed>0))
