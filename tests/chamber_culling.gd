extends SceneTree
var asserts:=0
var errors:Array[String]=[]
func _initialize():call_deferred("run")
func ck(v:bool,label:String):
	asserts+=1
	if not v: errors.append(label);push_error(label)
func run():
	preload("res://tests/profile_guard.gd").enforce(self)
	var g=load("res://main.tscn").instantiate()
	root.add_child(g)
	await physics_frame;await physics_frame
	g.act("begin");await preload("res://tests/support/ch1_enter_market.gd").proceed(g)
	for i in 6:await process_frame
	# surface: nothing culled above ground
	ck(not g._surface_hidden,"surface starts unhidden")
	ck(g._surface_nodes.size()>20,"surface scan collected the district nodes")
	var sample:Node3D=null
	for sn in g._surface_nodes:
		if is_instance_valid(sn) and sn.visible:sample=sn;break
	ck(sample!=null,"surface nodes visible above ground")
	# go underground: surface hides, chamber stays
	g.p.global_position=Vector3(-7.0,-2.0,-2.0)
	for i in 4:await process_frame
	ck(g._surface_hidden,"underground flags hidden state")
	ck(sample!=null and not sample.visible,"surface district hidden while underground")
	var chamber:Node=g.world.find_child("ServiceChamber",true,false)
	ck(chamber!=null and chamber.visible,"service chamber itself stays visible")
	# back up: everything restores
	g.p.global_position=Vector3(-7.0,0.1,-2.0)
	for i in 4:await process_frame
	ck(not g._surface_hidden,"surfacing clears hidden state")
	ck(sample!=null and sample.visible,"surface district restored after surfacing")
	print("CULLING: %d checks; %d failed."%[asserts,errors.size()])
	quit(1 if errors.size()>0 else 0)
