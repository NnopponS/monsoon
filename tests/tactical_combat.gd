extends SceneTree
const T:=preload("res://src/systems/tactical_combat.gd")
const E:=preload("res://src/core/echo.gd")
var checks:=0
var fails:=0
var victim:Node3D

func check(valid:bool, label:String) -> void:
	checks+=1
	if not valid:
		fails+=1
		printerr("FAIL: ",label)

func _initialize() -> void:
	call_deferred("run")

func spawn(kind:int) -> Node3D:
	var e:=E.new()
	root.add_child(e)
	e.setup(victim,1,kind)
	e.set_physics_process(false)
	return e

func without_sheath(state:Dictionary) -> Dictionary:
	var out:=state.duplicate(true)
	out["sheath"]=0.0
	return out

func model_checks() -> void:
	check(T.FAMILIES==["recorder","bell","lantern","thread"],"four stable tool families are part of the model")
	check(T.OUTCOMES==["resist","stagger","expose","interrupt","damage"],"hit outcomes use the stable tactical vocabulary")
	var state:=T.state_for_kind(0)
	check(state.get("archetype")=="splice_moth" and float(state.get("sheath",0.0))>0.0 and bool(state.get("weak_point",false)),"ordinary archetype state names its defenses")
	var encoded:=JSON.stringify(state)
	var decoded:Variant=JSON.parse_string(encoded)
	check(T.serialize_state(decoded)==state,"tactical state survives a JSON round trip without objects or seeds")
	var before:=state.duplicate(true)
	var context:={"max_health":27.0,"attack_state":"seek","counter_window":false}
	var first:=T.resolve_hit(state,"recorder",25.0,context)
	var repeat:=T.resolve_hit(state,"recorder",25.0,context)
	check(state==before,"resolving a hit never mutates the input state")
	check(first==repeat,"same state, tool, amount, and context produce the same result")
	check(str(first.outcome)=="resist" and float(first.damage)<27.0*0.25 and float(first.state.sheath)<float(state.sheath),"first recorder hit is bounded by the static sheath")
	var unknown:=T.resolve_hit(state,"mystery",25.0,context)
	var generic:=T.resolve_hit(state,"generic",25.0,context)
	check(unknown==generic,"unknown tool families degrade to the generic compatibility path")
	var blocked:=T.resolve_hit(state,"recorder",-2.0,context)
	check(float(blocked.damage)==0.0 and blocked.state==state and str(blocked.outcome)=="resist","non-positive hits cannot change tactical state")
	var boss_hit:=T.resolve_hit(T.state_for_kind(3),"lantern",40.0,context)
	check(float(boss_hit.damage)==40.0 and str(boss_hit.outcome)=="damage" and boss_hit.state==T.state_for_kind(3),"boss data bypasses ordinary defenses when the resolver is used directly")

func tool_role_checks() -> void:
	var shell:=T.state_for_kind(2)
	var bell:=T.resolve_hit(shell,"bell",20.0,{"max_health":53.0})
	check(str(bell.outcome)=="stagger" and float(bell.state.sheath)==0.0 and bell.tags.has("sheath_broken"),"brass bell tears the static sheath instead of only modifying damage")
	var lantern:=T.resolve_hit(shell,"lantern",40.0,{"max_health":53.0})
	check(str(lantern.outcome)=="expose" and bool(lantern.state.exposed) and float(lantern.state.sheath)<float(shell.sheath),"mirror lantern exposes a hidden weak point through the sheath")
	var opened:Dictionary=bell.state
	var reveal:=T.resolve_hit(opened,"lantern",40.0,{"max_health":53.0})
	var payoff:=T.resolve_hit(reveal.state,"lantern",40.0,{"max_health":53.0})
	var plain:=T.resolve_hit(opened,"generic",40.0,{"max_health":53.0})
	check(float(payoff.damage)>float(plain.damage)*1.5,"an exposed weak point creates a real lantern payoff")

	var rhythm:=without_sheath(T.state_for_kind(1))
	var cue:={"attack_state":"warn","counter_window":false,"max_health":33.0}
	var bell_cue:=T.resolve_hit(rhythm,"bell",20.0,cue)
	var generic_cue:=T.resolve_hit(rhythm,"generic",20.0,cue)
	check(str(bell_cue.outcome)=="interrupt","bell interrupts a rhythm guard during its cue")
	check(str(generic_cue.outcome)=="resist" and float(generic_cue.damage)<float(bell_cue.damage)*0.5,"generic hits are resisted by the same rhythm cue")
	var recorder_early:=T.resolve_hit(rhythm,"recorder",20.0,cue)
	var recorder_lock:=T.resolve_hit(rhythm,"recorder",20.0,{"attack_state":"warn","counter_window":true,"max_health":33.0})
	check(str(recorder_lock.outcome)=="interrupt" and str(recorder_early.outcome)!="interrupt" and float(recorder_early.damage)<float(recorder_lock.damage),"recorder interrupts only inside the narrower rhythm lock")

	var bound:=T.resolve_hit(rhythm,"thread",15.0,{"attack_state":"seek","max_health":33.0})
	check(str(bound.outcome)=="stagger" and int(bound.state.bind)==T.BIND_HITS,"sacred thread applies a serializable bound state")
	var anchored:=T.resolve_hit(bound.state,"recorder",25.0,{"attack_state":"warn","max_health":33.0})
	var loose:=T.resolve_hit(rhythm,"recorder",25.0,{"attack_state":"warn","max_health":33.0})
	check(int(anchored.state.bind)==T.BIND_HITS-1 and float(anchored.damage)>float(loose.damage),"one bound hit is consumed for a stronger guard-piercing strike")
	var thread_upkeep:=T.resolve_hit(bound.state,"thread",15.0,{"attack_state":"seek","max_health":33.0})
	check(int(thread_upkeep.state.bind)==T.BIND_HITS-1 and not thread_upkeep.tags.has("bound"),"thread does not silently refresh an active bound state")
	var clean_hit:=T.resolve_hit(rhythm,"recorder",20.0,{"attack_state":"seek","max_health":33.0})
	check(str(clean_hit.outcome)=="damage" and float(clean_hit.damage)>0.0,"an undefended open hit still resolves as ordinary damage")

func echo_checks() -> void:
	var defeats:Array[int]=[]
	for kind in [0,1,2,4,5]:
		var huge:=spawn(kind)
		if kind==0:
			huge.defeated.connect(func(_at:Vector3,power:int):defeats.append(power))
		check(not huge.hit(9999.0) and huge.health>0.0,"one generic max-force hit cannot delete ordinary echo kind "+str(kind))
		check(str(huge.last_hit().outcome)=="resist" and huge.health<huge.max_health,"generic overkill still leaves visible wound progress on kind "+str(kind))
		huge.free()
	check(defeats.is_empty(),"resisted overkill does not emit a defeat reward")
	var bell_huge:=spawn(0)
	var bell_overkill:Dictionary=bell_huge.hit_with_tool(9999.0,"bell")
	check(not bool(bell_overkill.defeated) and bell_huge.health>0.0,"even a sheath-breaking tool cannot delete a fresh ordinary echo in one hit")
	bell_huge.free()

	var moth:=spawn(0)
	var bell_report:Dictionary=moth.hit_with_tool(20.0,"bell")
	check(str(bell_report.outcome)=="stagger" and bell_report.tags.has("sheath_broken") and str(bell_report.family)=="bell" and not bool(bell_report.defeated),"echo hit report exposes family, outcome, tags, damage, and defeat")
	var reveal_report:Dictionary=moth.hit_with_tool(40.0,"lantern")
	check(str(reveal_report.outcome)=="expose" and not bool(reveal_report.defeated),"echo lantern hit exposes before the payoff")
	var payoff_report:Dictionary=moth.hit_with_tool(40.0,"lantern")
	check(bool(payoff_report.defeated) and moth.health==0.0,"correct bell -> lantern -> lantern sequence can still finish a weak echo")
	await process_frame
	await process_frame

	var snapshot_source:=spawn(0)
	snapshot_source.hit_with_tool(20.0,"bell")
	var snap:Dictionary=snapshot_source.tactical_snapshot()
	var restored:=spawn(0)
	restored.apply_tactical_snapshot(JSON.parse_string(JSON.stringify(snap)))
	check(restored.tactical_snapshot()==snap,"echo tactical snapshot round-trips through JSON and another actor")
	var mismatched:=spawn(1)
	mismatched.apply_tactical_snapshot(snap)
	check(str(mismatched.tactical_snapshot().archetype)=="reel_skater","snapshot restore cannot overwrite the actor's archetype")
	var before_invalid:Dictionary=mismatched.tactical_snapshot()
	mismatched.apply_tactical_snapshot(null)
	check(mismatched.tactical_snapshot()==before_invalid,"invalid snapshot data cannot corrupt a live echo")
	snapshot_source.free()
	restored.free()
	mismatched.free()

	var ribbon:=spawn(5)
	var ribbon_strikes:Array[float]=[]
	ribbon.strike.connect(func(d:float):ribbon_strikes.append(d))
	ribbon._begin_warn(E.Pattern.FLOOD_FAN,Vector3.BACK)
	var interrupt_report:Dictionary=ribbon.hit_with_tool(20.0,"bell")
	check(str(interrupt_report.outcome)=="interrupt","bell hit reports interrupt during a live ribbon warning")
	check(ribbon._mode==E.Move.REST and not ribbon._marker.visible,"interrupt cancels the live warning")
	ribbon._clock=.004
	for i in 4:
		await physics_frame
		ribbon._physics_process(1.0/60.0)
	check(ribbon_strikes.is_empty(),"interrupted warning never strikes")
	ribbon.free()

	var boss:=spawn(3)
	var boss_before:float=boss.health
	boss.hit(4.0)
	check(is_equal_approx(boss_before-boss.health,4.0) and boss.tactical_snapshot().is_empty(),"boss hit damage and empty tactical snapshot preserve legacy boss behavior")
	check(boss.hit(boss.max_health),"boss remains compatible with the existing direct-damage defeat path")
	boss.free()

func run() -> void:
	victim=Node3D.new()
	root.add_child(victim)
	victim.position=Vector3(0,0,3)
	await physics_frame
	await physics_frame
	model_checks()
	tool_role_checks()
	await echo_checks()
	print("Tactical combat: ",checks," checks, ",fails," failures")
	quit(fails)
