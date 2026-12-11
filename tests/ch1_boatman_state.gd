extends SceneTree
## No renderer, physics bodies, file saves or real-time sleeps needed.
const Case = preload("res://src/investigation.gd")
var failed:=0
var checks:=0

func ck(ok:bool, label:String):
	checks+=1
	if not ok:
		failed+=1
		printerr("FAIL: ",label)

func run_until(b, target:String, pos:Vector3):
	for step in 1300:
		if b.phase==target or b.phase=="failed":break
		b.tick(1.0/120.0,pos)

func _initialize():
	var case=Case.new()
	ck(case.has_method("start_boatman"),"dock requires a dedicated M05 gate")
	var path:="res://src/ch1_boatman.gd"
	ck(ResourceLoader.exists(path),"M05 has a real-time encounter state machine")
	if failed:
		print("M05 RED — ",failed," unmet contracts");quit(1);return
	for choice in ["take_rope","copy_rope"]:
		case=Case.new()
		ck(not case.start_boatman(),"entry cannot start M05")
		case.enter_market();case.meet()
		for k in case.CORRECT:case.mark_fact(k,case.CORRECT[k])
		case.deduce("received_after");case.decide("copy")
		for count in [2,1,3]:case.tune(count)
		ck(not case.finish() and case.start_boatman(),"post-G01 dock cannot skip M05")
		var b=case.boatman
		var center:=Vector3(0,.04,2.2)
		var side:=Vector3(1.17,.04,2.2)
		ck(b.in_lane(center) and not b.in_lane(side),"lane geometry distinguishes lateral escape")
		ck(not b.ring(center),"premature bell fails")
		run_until(b,"sweep",center);run_until(b,"failed",center)
		ck(b.phase=="failed" and not case.choose_rope(choice),"unprotected hit; premature choice rejected")
		ck(case.retry_boatman() and case.facts.size()==3 and case.choice=="copy","local retry preserves readings and decision")
		for i in 1900:b.tick(1.0/120.0,side)
		ck(b.interrupts==0 and case.stage=="fight","idling on safe side never beats the encounter")
		run_until(b,"recovery",side)
		ck(not b.ring(Vector3(21,0,20)),"bell out of reach")
		ck(b.ring(side) and not b.ring(side),"one free bell interruption per recovery")
		run_until(b,"sweep",center)
		while b.phase=="sweep" and b.front_z()<center.z-.57:b.tick(1.0/120.0,center)
		ck(b.guard(),"brace on incoming pull")
		run_until(b,"recovery",center)
		ck(b.phase=="recovery" and b.braced,"timed brace saves center-lane position")
		ck(b.ring(center),"free bell works again without consumable")
		run_until(b,"cleared",center)
		ck(case.reveal_rope() and not case.finish(),"two interrupts unlock rope, not finish")
		ck(not case.choose_rope("other") and case.choose_rope(choice),"only explicit authored choices accepted")
		ck(not case.choose_rope(choice) and case.anchor_damage==(1 if choice=="take_rope" else 0),"only removal deals damage; cannot double-count")
		ck(case.care.is_empty() and case.rope_choice==choice,"no silent care award")
		ck(case.finish() and not case.finish() and case.result=="witness","M06 completes once")
	print("M05 data: ",checks," checks; ",failed," failed.")
	quit(1 if failed else 0)
