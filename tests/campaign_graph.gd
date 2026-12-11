extends SceneTree
## Headless logic tests; explicitly NOT a substitute for traversing the 3D scenes.
const Campaign = preload("res://src/campaign.gd")
const Market = preload("res://src/investigation.gd")
var failures := PackedStringArray()
var checks := 0

func ck(condition:bool, label:String) -> void:
	checks += 1
	if not condition: failures.append(label)

func inspect(g, ids:Array):
	for id in ids:
		var description:Array=g.SOURCES[id]
		ck(g.observe(description[0],id,description[1]),"inspect %s / %s" % [id,g.last_error])

func prove(g, fact:String, ids:Array):
	inspect(g,ids)
	ck(g.conclude(fact,ids),"prove %s / %s" % [fact,g.last_error])

func opening(g):
	ck(not g.rally("village",g.PARTY),"opening cannot be skipped")
	ck(not g.observe("arrival","parcel","one_sender"),"incorrect visual reading")
	inspect(g,["parcel","father_recorder"])
	ck(g.act("open_parcel",["parcel","father_recorder"]),"open parcel")
	ck(not g.rally("village",["ton","ton","aom","ek"]),"duplicate hero cannot replace teammate")
	ck(g.rally("village",["aom","ek","ton","khim"]),"party quorum independent of seat order")

func district(g,id:String):
	match id:
		"market":
			prove(g,"M_EVAC_NOT_COMPLETE",["last_truck_ledger","ferry_cancel","relief_receipt"])
		"school":
			prove(g,"S_HOUSES_EXIST",["school_contact_sheet","class_register"])
		"pump":
			prove(g,"P_ALTERNATE_CONTROL",["ek_work_order","panel_survey"])
			ck(not g.facts.has("FATHER_ORDER_OPEN"),"pump switch does not award tape proof")
			prove(g,"FATHER_ORDER_OPEN",["father_full_tape","duty_trace"])
		"tower":
			prove(g,"R_EDITED_KLA_TAPE",["tower_copy","fon_master"])

func play_districts(g,order:Array):
	ck(not g.observe("vault","backup_recorder","coercion_not_suicide"),"vault evidence inaccessible from beginning")
	ck(not g.conclude("M_EVAC_NOT_COMPLETE",["last_truck_ledger","ferry_cancel","relief_receipt"]),"cannot cite unseen sources")
	ck(not g.observe("school","relief_receipt","lower_three"),"wrong area rejected")
	ck(not g.observe("pump","rit_second_statement","heard_did_not_see"),"cannot get full testimony early")
	for i in range(order.size()):
		district(g,order[i])
		ck(g.district_cores().size()==i+1,"no cascading district flags")
		if i==1:
			ck(g.chapter=="midpoint","midpoint after any two: "+str(order))
			ck(not g.observe("base","surge_record","apparition_after_anchor_moved"),"no effect without moving anchor")
			inspect(g,["guide_instruction"])
			ck(g.act("anchor_moved",["guide_instruction"]),"physical anchor moved")
			inspect(g,["surge_record"])
			ck(not g.act("midpoint",["guide_instruction","guide_instruction"]),"duplicate evidence not independent")
			ck(g.act("midpoint",["guide_instruction","surge_record"]),"record cause and effect")
	ck(g.chapter=="testimony" and g.facts.size()==5,"four districts only five justified core facts")

func finish_case(g):
	ck(not g.rally("vault",g.PARTY),"four district proofs alone cannot unlock room")
	prove(g,"FON_PROTECT_WITNESS",["protected_deposition","fon_master","boat_return"])
	prove(g,"RIT_PARTIAL_TESTIMONY",["rit_roster","rit_second_statement"])
	inspect(g,["service_plan","service_key"])
	ck(g.act("unlock_hidden_room",["service_plan","service_key","ek_work_order"]),"match lock, key and order")
	ck(g.rally("vault",g.PARTY),"underground rendezvous")
	ck(not g.rally("gate",g.PARTY),"cannot skip living witness")
	ck(not g.observe("levee","live_witness","khim_confirms_in_person"),"cannot reach escape gallery before vault events")
	prove(g,"SEK_MANIPULATED",["guide_instruction","surge_record","ritual_register","guide_receiver"])
	prove(g,"PHENG_BOUND_DEAD",["estate_invoice","marked_belongings"])
	prove(g,"FATHER_MURDER",["workshop_access_book","backup_recorder","phanom_payment"])
	prove(g,"NOP_MISTAKE",["nop_notebook","untouched_anchor"])
	ck(not g.conclude("KLA_ALIVE",["tower_copy","fon_master","boat_return"]),"reused tape not proof of life")
	prove(g,"KLA_ALIVE",["new_observation","live_witness","boat_return"])
	ck(g.rally("gate",g.PARTY),"four heroes at final gate")
	ck(not g.act("diversion_isolated",["gate_route_map","panel_survey"]),"unsafe gate order rejected")
	prove(g,"DET_COVERUP",["det_false_report","contract_land_map","phanom_payment"])
	prove(g,"CHUAP_DIVERSION",["chuap_authority","gate_route_map","det_false_report"])
	ck(not g.observe("gate","downstream_observer","second_diversion_stopped"),"flood consequences must actually happen")
	ck(g.act("main_outlet_open",["gate_route_map","father_full_tape"]),"main channel first")
	ck(g.act("diversion_isolated",["gate_route_map","panel_survey"]),"then safe isolation")
	prove(g,"FLOOD_REDIVERSION_STOPPED",["gauge_trace","downstream_observer"])
	ck(g.facts.size()==15,"all 15 core truths in one run")
	ck(g.rally("ending",g.PARTY),"decision unlocked")
	ck(g.available_endings()==["E1","E2","E3","E4"],"four canon endings always available")

func compassion(g):
	for id in ["CARE_M_PREECHA","CARE_M_BOATMAN","CARE_S_SHRINE","CARE_P_SHIFT_WORKER","CARE_R_KHAMKAEW"]:
		var source:String=g.CARE[id][0]
		inspect(g,[source])
		ck(not g.care_for(id,source,"take_as_trophy"),"objects are not care points")
		ck(g.care_for(id,source,g.CARE[id][1]),"recoverable care decision")
		ck(g.care_for(id,source,g.CARE[id][1]),"revisit idempotent")
	ck(g.care.size()==5,"5 distinct acts not 10 visits")
	ck(g.act("archive_father_master",["father_full_tape"]),"father master archived")
	ck(g.act("archive_fon_master",["fon_master"]),"Fon master archived")
	ck(not g.choose_ending("E5"),"care alone without ritual insufficient")
	inspect(g,["ritual_return_record"])
	ck(g.act("ritual_resolved",["ritual_return_record","marked_belongings","untouched_anchor"]),"restore correct belongings")
	ck(g.available_endings().size()==5,"true ending now available same run")

func market_handoff():
	var g=Campaign.new()
	var m=Market.new()
	opening(g)
	ck(not g.accept_market(m),"cannot hand off unsolved scene")
	ck(m.enter_market() and m.meet(),"start actual ledger")
	for pair in [["notice","upper_only"],["crate","lower_three"],["ledger","last_truck"]]:
		ck(m.mark_fact(pair[0],pair[1]),"mark ledger feature")
	ck(m.deduce("received_after") and m.decide("copy"),"deduce received after and private copy")
	for ch in [2,1,3]: ck(m.tune(ch),"reconstruct pulse")
	ck(not m.finish() and not g.accept_market(m),"G01 alone cannot finish or hand off the chapter")
	ck(m.start_boatman(),"enter distinct M05 encounter")
	# Deterministic state-only handoff fixture. Not a movement or controller test.
	var refuge:=Vector3(1.2,0,2.4)
	for step in 1200:
		m.boatman.tick(1.0/60.0,refuge)
		if m.boatman.phase=="recovery":m.boatman.ring(refuge)
		if m.boatman.phase=="cleared":break
	ck(m.boatman.interrupts==2 and m.reveal_rope(),"two legal bell interrupts unlock M06")
	ck(not m.finish() and m.choose_rope("copy_rope"),"departure requires an explicit rope disposition")
	ck(m.finish() and g.accept_market(m),"finished chapter supplies the legacy graph handoff")
	ck(g.facts.keys()==["M_EVAC_NOT_COMPLETE"],"no other district/chapter flags on handoff")

func _initialize():
	call_deferred("_suite")

func _suite():
	market_handoff()
	var ids=["market","school","pump","tower"]
	var orders=0
	for a in ids:
		for b in ids:
			for c in ids:
				for d in ids:
					if a==b or a==c or a==d or b==c or b==d or c==d: continue
					var g=Campaign.new()
					opening(g)
					play_districts(g,[a,b,c,d])
					finish_case(g)
					orders+=1
					if orders==1:
						var seen_dispositions := {}
						for id in ["E1","E2","E3","E4"]:
							ck(g.choose_ending(id) and g.ending==id and g.chapter=="credits","distinct conclusion "+id)
							var result:Dictionary = g.ending_result()
							ck(result["scenes"].size()==3 and result["core_case_known"] and result["kla_alive"],"authored ending scenes preserve mandatory truths")
							seen_dispositions[result["record"]] = true
							ck(not g.choose_ending("E5"),"credits irreversible until checkpoint restored")
							ck(g.return_to_final_checkpoint(),"return to pre-ending save")
						ck(seen_dispositions.size()==4,"four distinct evidence dispositions")
						compassion(g)
						ck(g.choose_ending("E5") and g.ending=="E5","optional fifth conclusion")
						ck(g.ending_result()["scenes"].size()==6 and g.ending_result()["vault"]=="old_entity_not_unleashed","true ending uses five authored sequences")
						ck(g.return_to_final_checkpoint(),"revisit privacy counterexample")
						ck(g.act("publish_protected_names",["protected_deposition"]),"record disallowed disclosure")
						ck(not g.choose_ending("E5") and g.available_endings().size()==4,"privacy violation locks only E5")
	ck(orders==24,"all four-district permutations")
	for item in failures: printerr("FAIL: "+item)
	print("campaign_graph: ",checks-failures.size(),"/",checks," assertions; ",orders," complete one-run routes, 15/15 facts, five ending choices incl. privacy and compassionate regressions.")
	quit(0 if failures.is_empty() else 1)
