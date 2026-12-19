extends Node3D
## Rebuilt (not archival) 5.40 x 8.60 m grocery; local +Z goes inside, +X toward stairs.
const ORIGIN:=Vector3(-8.08,0,-2.75)
const REST_MARK := Vector3(-.64, .85, 7.59)
const MODEL:="res://assets/ch1_mali/mali_house.glb"
const POINTS:={
	"mali":Vector3(-1.40,.005,4.04), "mali_approach":Vector3(-1.40,0,2.10),
	"mali_sight":Vector3(-1.40,1.48,4.00),"mali_camera":Vector3(-.54,1.50,2.32),
	"mali_camera_look":Vector3(-1.40,1.41,4.04),
	"ledger":Vector3(.05,1.016,3.22),"ledger_sight":Vector3(.05,1.024,3.22),
	"ledger_approach":Vector3(.05,0,2.00),"ledger_camera":Vector3(.20,1.45,2.71),
	"ledger_camera_look":Vector3(.05,1.017,3.22),
	"ledger_talk_camera":Vector3(-.65,1.55,1.25),
	"ledger_talk_camera_look":Vector3(-.68,1.30,3.60),
	"mali_door":Vector3(-.15,0,0),"mali_upper":Vector3(1.90,2.96,7.47),
	"mali_stair_base":Vector3(1.90,0,1.92), "camp_spot":REST_MARK
}
func solid(label:String,at:Vector3,size:Vector3,rx:float=0) -> void:
	var body:=StaticBody3D.new();body.name=label;add_child(body)
	body.position=at;body.rotation.x=rx
	var box:=BoxShape3D.new();box.size=size
	var shape:=CollisionShape3D.new();shape.shape=box;body.add_child(shape)
func build(world:Node3D) -> void:
	position=ORIGIN;rotation.y=-PI/2
	var house:=load(MODEL) as PackedScene
	if house:
		var loaded:=house.instantiate();add_child(loaded);_print_ledger(loaded)
	for id in POINTS:
		# Keep gameplay mark positions relative to the world, like original chapter markers.
		world._mark(id,transform*POINTS[id])
	solid("Grocery_floor",Vector3(0,-.09,4.3),Vector3(5.4,.18,8.6))
	for s in [-1,1]:
		solid("Wall_side_"+str(s),Vector3(s*2.66,2.86,4.3),Vector3(.105,5.73,8.60))
	solid("Wall_back",Vector3(0,2.86,8.58),Vector3(5.4,5.73,.1))
	for span in [[-2.70,-1.38],[1.14,2.70]]:
		var low:float=span[0]; var high:float=span[1]
		solid("Facade_"+str(int(low*100)),Vector3((high+low)/2,1.30,0),Vector3(high-low,2.60,.12))
	solid("Facade_above_door",Vector3(0,4.09,0),Vector3(5.4,3.27,.12))
	solid("Counter",Vector3(-.8,.484,3.39),Vector3(2.78,.968,.78))
	solid("Stock_shelves",Vector3(-2.27,1.18,6.27),Vector3(.54,2.36,4.15))
	solid("Back_bench",Vector3(-.64,.627,8.),Vector3(2.09,1.254,.78))
	# Upper planks border an actual stairwell, not a walk-through ceiling.
	solid("Upper_main",Vector3(-.80,2.89,4.3),Vector3(3.8,.14,8.60))
	solid("Upper_front",Vector3(1.90,2.89,1.02),Vector3(1.60,.14,2.04))
	solid("Upper_landing",Vector3(1.90,2.89,7.80),Vector3(1.60,.14,1.60))
	solid("Upper_bed",Vector3(-1.19,3.15,6.56),Vector3(1.42,.38,2.34))
	solid("Upper_chest",Vector3(-1.70,3.35,1.22),Vector3(.93,.78,.61))
	solid("Rail_upper_long",Vector3(1.07,3.43,4.51),Vector3(.08,.94,4.90))
	solid("Rail_upper_front",Vector3(1.86,3.43,2.06),Vector3(1.58,.94,.08))
	var angle:float=atan2(2.96,4.8)
	var ramp_center:=Vector3(1.88,1.48,4.60)-Vector3(0,cos(angle),-sin(angle))*.060
	solid("Stair_ramp",ramp_center,Vector3(1.43,.12,sqrt(2.96*2.96+4.80*4.80)),-angle)
	for rail_x in [1.23,2.52]:
		solid("Stair_balustrade_"+str(int(rail_x*100)),Vector3(rail_x,1.48+.45,4.60),Vector3(.07,.72,5.66),-angle)
	# Both of these tubes are modeled in the GLB, at z=2.86 and z=6.60.
	# The lower tube sits on Mali's camera side, rather than lighting from
	# behind her. Keep paper matte and her eyes legible under the valance.
	for at in [Vector3(-.38,2.52,2.86),Vector3(-.64,5.46,6.60)]:
		var lamp:=OmniLight3D.new();lamp.name="Counter_tube" if at.y<3 else "Upstairs_tube"
		lamp.position=at;lamp.light_color=Color("#ffdcaa") if at.y<3 else Color("#ecdec7")
		lamp.light_energy=2.38 if at.y<3 else .80;lamp.omni_attenuation=1.16
		lamp.omni_range=4.8 if at.y<3 else 3.4;lamp.light_specular=.26
		lamp.light_cull_mask=1;lamp.shadow_enabled=false;add_child(lamp)
	# A small enamel hood on the *outside* of the fascia. The bulb, elbow
	# and cut-off cone share an anchor. Period hardware, not a glowing sign.
	var x:=.62
	var mount:=MeshInstance3D.new();var bracket:=BoxMesh.new()
	bracket.size=Vector3(.047,.055,.56);mount.mesh=bracket;mount.position=Vector3(x,3.08,-2.03)
	var iron:=StandardMaterial3D.new();iron.albedo_color=Color("#44494a");iron.roughness=.66;iron.metallic=.28
	mount.material_override=iron;mount.name="Sign_lamp_arm";add_child(mount)
	var cap:=MeshInstance3D.new();var shade:=CylinderMesh.new();shade.top_radius=.069;shade.bottom_radius=.145
	shade.height=.102;shade.radial_segments=12;shade.rings=1;cap.mesh=shade
	cap.material_override=iron;cap.position=Vector3(x,3.035,-2.28);cap.name="Sign_lamp_hood";add_child(cap)
	var lens:=MeshInstance3D.new();var glass:=CylinderMesh.new();glass.top_radius=.102;glass.bottom_radius=.102
	glass.height=.014;glass.radial_segments=12;glass.rings=1;lens.mesh=glass
	var bulb:=StandardMaterial3D.new();bulb.albedo_color=Color("#ffdc9b")
	bulb.emission_enabled=true;bulb.emission=Color("#ffcd85");bulb.emission_energy_multiplier=.94
	lens.material_override=bulb;lens.name="Sign_lamp_glass";lens.position=cap.position-Vector3.UP*.055;add_child(lens)
	var entry:=SpotLight3D.new();entry.name="Mali_sign_and_threshold";add_child(entry)
	entry.position=lens.position-Vector3.UP*.013
	entry.basis=Basis.looking_at(Vector3(-.15,-.77,.63),Vector3.UP)
	entry.light_color=Color("#ffce8c");entry.light_energy=2.18;entry.light_specular=.4;entry.light_cull_mask=1
	entry.spot_angle=66.;entry.spot_angle_attenuation=.62;entry.spot_range=5.8;entry.spot_attenuation=.58
	entry.shadow_enabled=false
func _print_ledger(model:Node)->void:
	# Replace only the plain GLB paper finish; retain pages, binding, ledger
	# marker and every other surface on the same imported counter mesh.
	var counter:=model.find_child("Counter_and_ledger",true,false) as MeshInstance3D
	if not counter or not counter.mesh:return
	for i in counter.mesh.get_surface_count():
		var original:=counter.get_active_material(i)
		if original and original.resource_name=="paper":
			var printed:=ShaderMaterial.new()
			printed.shader=preload("res://assets/ch1_polish_world/ledger_paper.gdshader")
			printed.set_shader_parameter("spread",preload("res://assets/ch1_polish_world/mali_dispatch_spread.jpg"))
			counter.set_surface_override_material(i,printed)
			break
func hide_ledger()->void:
	# The ledger is printed onto the counter mesh itself: blank the paper surface
	# back to bare counter wood so the book is genuinely gone after pickup.
	for model in get_children():
		var counter:=model.find_child("Counter_and_ledger",true,false) as MeshInstance3D
		if not counter or not counter.mesh:continue
		for i in counter.mesh.get_surface_count():
			var original:=counter.get_active_material(i)
			if original and (original.resource_name=="paper" or original is ShaderMaterial):
				var wood:=StandardMaterial3D.new()
				wood.albedo_color=Color("#6b5138");wood.roughness=.86
				counter.set_surface_override_material(i,wood)
				return

func allows_counter(feet_world:Vector3)->bool:
	var p:=to_local(feet_world)
	return absf(p.x)<2.53 and absf(p.y)<.40 and p.z>.27 and p.z<5.3


# Stand in the aisle by the back bench, on the ground floor. The back and
# side walls must not grant recovery even if the player is close on the map.
func allows_rest(feet_world: Vector3) -> bool:
	var feet := to_local(feet_world)
	return absf(feet.y) < .40 and feet.z >= 6.15 and feet.z < 7.61 and absf(feet.x - REST_MARK.x) <= 1.05
