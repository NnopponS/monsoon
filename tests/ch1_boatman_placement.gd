extends SceneTree
## Physical wharf acceptance, not a proof of combat timing or story progression.
## Starts one real player at the existing G01 solve approach, then moves only its normal
## directional input. All world/static meshes come from the production chapter builder.
const ORIGIN:=Vector3(0,-.02,-13.35)
const AXES:=Basis(Vector3.UP,-PI/2.0)
const Logic:=preload("res://src/ch1_boatman.gd")
const WIDTH:=2.0*Logic.HALF_WIDTH
const LENGTH:=Logic.FRONT_FAR
const RAIL_SIDE:=-14.55
const INLAND:=-11.16
var g
var p
var sp:PhysicsDirectSpaceState3D
var checks:=0
var failures:=0
var steps:=0
var last:=Vector3.ZERO
var floor_lo:=INF
var floor_hi:=-INF
var body:CapsuleShape3D
var khim:Node3D
func _initialize():call_deferred("run")
func ck(ok:bool,label:String):
	checks+=1
	if not ok:
		failures+=1
		if failures<12:push_error(label)
func frame():
	await physics_frame
	var here:Vector3=p.global_position
	ck(last.distance_to(here)<.13 and absf(here.y-ORIGIN.y)<.055,"discontinuous movement / bad footing: "+str(here))
	ck(Vector2(here.x,here.z).distance_to(Vector2(khim.global_position.x,khim.global_position.z))>.61,"route clips Khim beside the bell")
	last=here;steps+=1
func at_xz()->Vector2:return Vector2(p.position.x,p.position.z)
func walk(x:float,z:float)->void:
	var goal:=Vector2(x,z)
	for i in 160:
		var delta:=goal-at_xz()
		if delta.length()<.075:break
		# Directional thumbstick is the production controller's normal player input.
		p.stick=(delta/0.38).limit_length()
		await frame()
	p.stick=Vector2.ZERO
	for i in 12:await frame()
	ck(at_xz().distance_to(goal)<.15 and p.is_on_floor(),"player cannot stand on "+str(goal)+"; actual "+str(p.position))
func ground(x:float,z:float)->void:
	var center:=Vector3(x,0,z)
	var near:=PhysicsRayQueryParameters3D.create(center+Vector3.UP*.18,center-Vector3.UP*.38,1)
	var floor_test:=sp.intersect_ray(near)
	ck(not floor_test.is_empty(),"unsupported at "+str(center))
	if floor_test.is_empty():return
	var y:float=floor_test.position.y
	floor_lo=minf(floor_lo,y);floor_hi=maxf(floor_hi,y)
	ck(floor_test.normal.dot(Vector3.UP)>.98 and absf(y-ORIGIN.y)<.045,"non-level floor at "+str(center))
	var overlap:=PhysicsShapeQueryParameters3D.new()
	overlap.shape=body;overlap.collision_mask=1
	overlap.transform.origin=center+Vector3.UP*(y+body.height*.5+.012)
	ck(sp.intersect_shape(overlap,1).is_empty(),"player capsule overlaps at "+str(center))
	for d in [Vector3.LEFT,Vector3.RIGHT,Vector3.FORWARD,Vector3.BACK]:
		var edge:Vector3=center+d*(body.radius-.01)
		var hit:=sp.intersect_ray(PhysicsRayQueryParameters3D.create(edge+Vector3.UP*.16,edge-Vector3.UP*.32,1))
		ck(not hit.is_empty() and absf(float(hit.position.y)-y)<.055,"footprint overhang at "+str(edge))
	var head:=sp.intersect_ray(PhysicsRayQueryParameters3D.create(center+Vector3.UP*(y+.06),center+Vector3.UP*(y+1.86),1))
	ck(head.is_empty(),"low overhead obstruction at "+str(center))
func sight(x:float,z:float)->void:
	var eye:=Vector3(x,ORIGIN.y+p.cam.position.y,z)
	for h in [.15,.95,1.70]:
		var target:=ORIGIN+Vector3.UP*float(h)
		var ray:=PhysicsRayQueryParameters3D.create(eye,target,1)
		ck(sp.intersect_ray(ray).is_empty(),"blocked sight to boatman from "+str(eye)+" target "+str(target))
func run():
	g=load("res://main.tscn").instantiate();root.add_child(g)
	await physics_frame;await physics_frame
	ck(g.marks.ghost.global_position.distance_to(Vector3(-7.05,.06,-14.24))<.01,"G01 solve marker moved")
	ck(g.marks.dock.global_position.distance_to(Vector3(-2.22,.08,-13.62))<.01,"rally boat moved")
	var actor:=g.find_child("BoatmanAtLowerPier",true,false) as Node3D
	ck(actor!=null,"missing actual staged BoatmanAtLowerPier")
	if actor:
		ck(actor.global_position.distance_to(ORIGIN)<.025,"installed actor moved away from verified lane")
		ck(actor.global_basis.z.normalized().dot(AXES.z)>.999,"installed actor attack axis is not west")
	# Set up the G01 departure using the real state transitions; the third correct group
	# dispatches production Khim staging. This is NOT a walkthrough of the earlier chapter.
	g.inv.enter_market();g.inv.meet()
	for k in g.inv.CORRECT:g.inv.mark_fact(k,g.inv.CORRECT[k])
	g.inv.deduce("received_after");g.inv.decide("copy")
	g.sheet("tune");g.act("band2");g.act("band1");g.act("band3")
	khim=g.actors.party_khim
	ck(g.inv.stage=="rally" and khim.global_position.distance_to(ORIGIN)<3.25,"Khim not at actual bell stance after G01")
	# New player only seeds this local traversal's start. No teleport anywhere on the route.
	p=load("res://src/player.gd").new();g.add_child(p)
	p.position=Vector3(-4.78,.035,-13.52);p.locked=false
	body=p.find_children("*","CollisionShape3D",true,false)[0].shape as CapsuleShape3D
	ck(body!=null and is_equal_approx(body.height,1.74) and is_equal_approx(body.radius,.31),"unrecognized chapter player capsule")
	sp=p.get_world_3d().direct_space_state
	for i in 16:await physics_frame
	last=p.global_position
	ck(p.is_on_floor(),"G01 departure floor")
	# Sweep entire intended danger lane and beyond each edge, and explicitly probe bell and footprint.
	for ix in range(0,17):
		var x:=lerpf(-LENGTH,0.0,ix/16.0)
		for z in [RAIL_SIDE,-14.14,-13.75,-13.35,-12.95,-12.54,INLAND]:ground(x,float(z))
	var bell:=ORIGIN+AXES*Logic.POST
	var post_hit:=sp.intersect_ray(PhysicsRayQueryParameters3D.create(bell+Vector3(.35,1.,0),bell+Vector3(-.35,1.,0),1))
	ck(not post_hit.is_empty() and actor.is_ancestor_of(post_hit.collider),"visible post lets the player pass through it")
	# The post itself is furniture, not nominal walking space. Ground the player's standing spot beside it.
	ground(bell.x,bell.z-.46)
	for zz in [RAIL_SIDE,INLAND]:
		var lateral:float=absf(float(zz)-ORIGIN.z)
		ck(absf(float(zz)-bell.z)>body.radius+.10,"longitudinal relief path clips the physical bell timber")
		ck(lateral>WIDTH/2.0+body.radius,"safe lane does not fit the entire capsule")
	for view in [Vector2(-4.5,-13.4),Vector2(-3.3,-13.3),Vector2(-2.45,RAIL_SIDE),Vector2(-3.55,INLAND)]:sight(view.x,view.y)
	await walk(-4.20,-13.35);await walk(-2.45,-13.35)
	await walk(-2.45,RAIL_SIDE);await walk(-3.55,RAIL_SIDE);await walk(-3.55,-13.30)
	await walk(-3.55,INLAND);await walk(-2.45,INLAND);await walk(-3.55,INLAND)
	await walk(-3.55,-12.55);await walk(-2.90,-12.55)
	var ear:Vector3=bell+AXES*Vector3(-.32,1.50,.02)
	var listener:Vector3=p.cam.global_position
	ck(g.boatman.near_bell(AXES.inverse()*(p.global_position-ORIGIN)),"the real player cannot call Khim from beside the post")
	var ear_line:=PhysicsRayQueryParameters3D.create(listener,ear,1,[p.get_rid()]);var ear_hit:=sp.intersect_ray(ear_line)
	ck(ear_hit.is_empty(),"world geometry blocks bell at tested standing point")
	await walk(-3.30,-13.30)
	ck(at_xz().distance_to(Vector2(g.marks.dock.position.x,g.marks.dock.position.z))<1.45,"finish outside dock interaction distance")
	print("Boatman wharf placement: ",checks," checks, ",failures," failed; feet y %.3f..%.3f; "%[floor_lo,floor_hi],steps," continuous movement frames; bell ",bell)
	quit(1 if failures else 0)
