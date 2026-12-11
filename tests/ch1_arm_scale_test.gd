extends SceneTree
var checks:=0
var fail:=0
func ck(b:bool,label:String):
	checks+=1
	if not b:fail+=1;printerr(label)
func _initialize():call_deferred("run")
func run():
	var g=load("res://main.tscn").instantiate()
	root.add_child(g);current_scene=g
	await process_frame
	var w:Node3D=g.world
	var hand:=w.find_child("FieldRightHand",true,false) as Node3D
	var grip:=w.find_child("FieldGripCenter",true,false) as Node3D
	var wrist:=w.find_child("FieldWristCenter",true,false) as Node3D
	var elbow:=w.find_child("FieldElbowCenter",true,false) as Node3D
	var shoulder:=w.find_child("FieldShoulderCenter",true,false) as Node3D
	ck(grip!=null and wrist!=null and elbow!=null and shoulder!=null,"A physical contact anchor and continuous arm-joint anchors must exist")
	if not grip or not wrist or not elbow or not shoulder:
		print(checks-fail,"/",checks);quit(1);return
	var skin:=hand.find_child("TonUnifiedRightHand",true,false)
	ck(skin!=null,"the authored unified hand asset is present")
	if skin:
		var parts:=skin.find_children("*","MeshInstance3D",true,false)
		ck(parts.size()==1,"one continuous skin mesh, not loose finger components")
	var lock:=w.find_child("ForgedPlate",true,false) as MeshInstance3D
	ck(lock!=null and is_equal_approx(lock.mesh.get_aabb().size.x,.326),"scale verified for the new 32.6 cm mounting plate")
	g.act("begin");await preload("res://tests/support/ch1_enter_market.gd").proceed(g);g.interact()
	ck(g.page=="shutter","reach gate by real approach")
	g.act("lift")
	ck(hand.visible,"release shows arm")
	var last_grip:=grip.global_position
	var torso:=shoulder.global_position
	var movement:=0.0
	for i in 26:
		await process_frame
		var fore:=wrist.global_position.distance_to(elbow.global_position)
		var bicep:=elbow.global_position.distance_to(shoulder.global_position)
		ck(absf(fore-.272)<.001,"physical forearm length at frame "+str(i))
		ck(absf(bicep-.309)<.001,"physical upper arm length at frame "+str(i))
		ck(shoulder.global_position.distance_to(torso)<.002,"torso stays fixed during contact at frame "+str(i))
		if i in [11,15,19,22]:
			ck(hand.global_position.distance_to(grip.global_position)<.008,"hand is seated on the moving grip at frame "+str(i))
		movement+=last_grip.distance_to(grip.global_position)
		last_grip=grip.global_position
	ck(movement>.118,"adult hand rides the real sliding bolt")
	for i in 52:await process_frame
	ck(not hand.visible and w.gate_is_passable(),"arm clears and original path opens")
	print("Arm scale, attachment and timing: ",checks-fail,"/",checks)
	quit(1 if fail else 0)
