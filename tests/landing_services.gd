extends SceneTree

const LANDING:=preload("res://landing_services.gd")
var checks:=0
var errors:=0
var g

func _initialize()->void:run.call_deferred()

func ck(ok:bool,label:String)->void:
	checks+=1
	if not ok:
		errors+=1
		printerr("FAIL "+label)

func tap()->void:
	var ev:=InputEventKey.new()
	ev.pressed=true;ev.physical_keycode=KEY_E;ev.keycode=KEY_E
	root.push_input(ev,true)

func plaque(eye:Vector3, at:Vector3,dx:float)->void:
	var world_mesh:MeshInstance3D=g.world.get_node("PaintedVillage")
	var vertices:=world_mesh.mesh.get_faces()
	var hit:=INF
	var target:=at+Vector3(dx,0,-.114)
	for i in range(0,vertices.size(),3):
		var p:Variant=Geometry3D.segment_intersects_triangle(eye,target,vertices[i],vertices[i+1],vertices[i+2])
		if p!=null:hit=minf(hit,eye.distance_to(p))
	var t:=(at.z+.059-eye.z)/(target.z-eye.z)
	var fit:=eye.distance_to(eye.lerp(target,t))
	ck(absf(hit-fit)<.040,"fixed eye position sees the physically mounted enamel at "+str(at)+" "+str(dx)+" observed "+str(hit)+" expected "+str(fit))

func sight(pos:Vector3,at:Vector3)->void:
	g.player.position=pos
	g.player.camera.look_at(at,Vector3.UP)
	await physics_frame

func run()->void:
	g=load("res://main.tscn").instantiate();root.add_child(g)
	await process_frame
	g.rpg.save_path="user://landing-qa-%d.json"%OS.get_process_id()
	g._new(true)
	g.set_process(false)
	g.player.set_physics_process(false)
	await physics_frame;await physics_frame
	var eye:=Vector3(2.7,1.61,14.)
	for offset:float in [-.35,0.,.35]:plaque(eye,LANDING.MARKET_SIGN,offset)
	for offset:float in [-.20,0.,.20]:plaque(eye,LANDING.REST_SIGN,offset)
	var space:=root.world_3d.direct_space_state
	var seat:StaticBody3D=g.world.get_node("LandingRestSeat")
	var sitray:=PhysicsRayQueryParameters3D.create(Vector3(3.17,.42,1.45),Vector3(5.17,.42,1.45),1,[g.player.get_rid()])
	ck(space.intersect_ray(sitray).get("collider")==seat,"visible seating is physical")
	var cap:=CapsuleShape3D.new();cap.radius=.28;cap.height=1.7
	var query:=PhysicsShapeQueryParameters3D.new();query.shape=cap;query.exclude=[g.player.get_rid()]
	for z:float in [-2.4,-1.0,-.5,0.,.5,1.0,1.5,2.,2.5,3.0,4.0]:
		for x:float in [2.10,2.45,2.81,3.18]:
			query.transform=Transform3D(Basis.IDENTITY,Vector3(x,1.02,z))
			ck(space.intersect_shape(query,1).is_empty(),"open walkway and seat entrance "+str(Vector2(x,z)))
	await sight(Vector3(2.76,.03,2.39),LANDING.SHELTER_AIM)
	ck(g._interaction_focus().get("kind")=="camp","real player can focus the new rest area from dry lane")
	g.hp=24.;g.energy=22.
	g.player.camera.look_at(g.player.camera.global_position+Vector3.BACK)
	tap()
	ck(g.hp==24. and g.energy==22.,"facing away from physical rest seat does not consume E")
	g.player.camera.look_at(LANDING.SHELTER_AIM)
	tap()
	ck(is_equal_approx(g.hp,float(g._stats().get("max_hp",100.))) and is_equal_approx(g.energy,100.),"actual shelter use still heals, refills and saves")
	await sight(Vector3(2.7,.03,14.),LANDING.MARKET_SIGN)
	ck(g._interaction_focus().get("kind")!="merchant","scene landmark is readable from entrance without a prompt")
	await sight(Vector3(-3.37,.03,6.59),LANDING.MALI_AIM)
	ck(g._interaction_focus().get("kind")=="merchant","physical counter still accepts focused interaction")
	tap()
	ck(g.screen=="shop","normal interact still starts Mali's conversation")
	g.queue_free()
	await process_frame
	print("LANDING SERVICE CHECKS ",checks," FAILURES ",errors)
	quit(1 if errors else 0)
