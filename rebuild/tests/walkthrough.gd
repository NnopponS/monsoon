extends SceneTree
## Deterministic fixed-FPS traversal verification. No warps, collision overrides or direct stage mutation.
var g
var failed:=false
var footsteps:=0
func _initialize():call_deferred("run")
func must(ok:bool,msg:String):
	if not ok:
		printerr("WALK FAILED: ",msg)
		failed=true
func walk(where:Vector2):
	for tick in 480:
		var diff=where-Vector2(g.p.position.x,g.p.position.z)
		if diff.length()<0.27:break
		g.p.face(Vector3(where.x,g.p.position.y,where.y))
		Input.action_press("ui_up")
		footsteps+=1
		await physics_frame
	Input.action_release("ui_up")
	for i in 12:await physics_frame
	must(where.distance_to(Vector2(g.p.position.x,g.p.position.z))<0.8,"walk "+str(where)+" actual "+str(g.p.position))
func inspect(k:String):
	g.p.face(g.marks[k].position)
	must(g.nearest_to_player()==k,"wrong proximity "+k+" at "+str(g.p.position)+" actual "+g.nearest_to_player())
	g.interact()
func click(n:int):
	must(g.ui.buttons.get_child_count()>n,"missing button "+str(n))
	if g.ui.buttons.get_child_count()>n:g.ui.buttons.get_child(n).pressed.emit()
func run():
	g=load("res://main.tscn").instantiate();root.add_child(g)
	await physics_frame;click(0);inspect("barrier");click(0)
	await walk(Vector2(0,4.5));await walk(Vector2(0,-1.5));await walk(Vector2(-2.25,-1.48))
	inspect("mali");click(0);click(0);inspect("ledger");click(0)
	await walk(Vector2(0,-3));await walk(Vector2(0,-9));inspect("notice");click(1)
	await walk(Vector2(0,-13));await walk(Vector2(-3.6,-13));inspect("crate");click(0)
	await walk(Vector2(0,-13));await walk(Vector2(0,-1.5));await walk(Vector2(-2.25,-1.48))
	inspect("mali");click(1);click(0)
	await walk(Vector2(0,-2.5));await walk(Vector2(0,-13));await walk(Vector2(-5.0,-13.5))
	inspect("ghost");click(1);click(0);click(2);await walk(Vector2(-3.3,-13.3));inspect("dock")
	must(g.page=="done" and g.inv.result=="witness","chapter report ending")
	print("Walkthrough, using unmodified world collision & CharacterBody3D controller: ",footsteps," movement physics ticks; finished=",not failed)
	quit(1 if failed else 0)
