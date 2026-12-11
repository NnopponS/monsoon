extends SceneTree
## Real imported aisle, not a fixture of the new art.
const SOURCE := "res://src/ch1_market_arrival.gd"
var passed := 0
var failed := 0

func check(ok:bool, caption:String) -> void:
	if ok: passed += 1
	else:
		failed += 1
		push_error(caption)

func _initialize() -> void: call_deferred("run")

func run() -> void:
	check(ResourceLoader.exists(SOURCE), "market pass must exist")
	if failed: quit(1); return
	var world:=Node3D.new()
	root.add_child(world)
	var market:Node3D=load("res://assets/models/districts/market_walk.glb").instantiate()
	world.add_child(market)
	var floor_node:=market.find_child("KhlongTan_Canal_Drains_and_Landing",true,false) as MeshInstance3D
	check(floor_node!=null,"original market drainage mesh exists")
	var original:=floor_node.get_active_material(1) as StandardMaterial3D
	var old_surfaces:=[floor_node.get_active_material(0),floor_node.get_active_material(2)]
	var apron=load(SOURCE).new()
	world.add_child(apron);apron.build(world);apron.build(world)
	var wet:=floor_node.get_active_material(1) as ShaderMaterial
	check(wet!=null,"existing concrete, not a second overlapping mesh, receives wetness")
	if wet and original:
		check(wet.get_shader_parameter("stone")==original.albedo_texture,"original concrete texture preserved")
	check(floor_node.get_active_material(0)==old_surfaces[0],"architecture atlas left alone")
	check(floor_node.get_active_material(2)==old_surfaces[1],"authored crossing surfaces preserved")
	var boards:=apron.find_child("Teak_scupper_crossing",false,false) as MeshInstance3D
	check(boards!=null,"one physical scupper bridge")
	if boards:
		var a:=boards.get_aabb()
		check(a.position.x > -2.98 and a.end.x < -1.50,"wholly outside central walking line")
		check(a.position.z > -3.66 and a.end.z < -2.12,"located at actual Mali turning point")
		check(a.position.y >= -.021 and a.end.y <= .122,"only flush to prior bridge height")
		check(boards.mesh.get_surface_count()==1,"one batched prop draw, no instancing overhead")
	check(apron.get_child_count()==1,"attachment idempotent")
	check(apron.find_children("*","CollisionObject3D",true,false).is_empty(),"no clearance/collision change")
	check(apron.find_children("*","Light3D",true,false).is_empty(),"no competing marker light")
	print("Market arrival native: ",passed," passed, ",failed," failed")
	quit(1 if failed else 0)
