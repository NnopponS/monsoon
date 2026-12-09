extends RefCounted
## Local authoritative story state. World code reports an observation only AFTER the
## player has inspected the named feature. No automatic rewards on area entry.
## IDs in this interface are implementation data, not player-facing hint text.
const PARTY := ["ton","khim","aom","ek"]
const DISTRICTS := ["market","school","pump","tower"]
const CORES := {
	"market":["M_EVAC_NOT_COMPLETE"], "school":["S_HOUSES_EXIST"],
	"pump":["P_ALTERNATE_CONTROL","FATHER_ORDER_OPEN"], "tower":["R_EDITED_KLA_TAPE"]
}
# id: [source area, selected physical detail]. Do not disclose private names on public UI.
const SOURCES := {
	"parcel":["arrival","two_different_hands"], "father_recorder":["arrival","monitor_the_tape"],
	"last_truck_ledger":["market","last_truck"], "ferry_cancel":["market","upper_only"],
	"relief_receipt":["market","lower_three"], # three rice sacks at LOWER landing, not ice or medicine
	"school_contact_sheet":["school","uncropped_far_bank_houses"], "class_register":["school","families_missing_from_report"],
	"ek_work_order":["pump","second_cabinet"], "panel_survey":["pump","bypass_not_on_original_drawing"],
	"father_full_tape":["pump","open_main_at_2107"], "duty_trace":["pump","bypass_closed_main_before_voice"],
	"tower_copy":["tower","join_between_two_phrases"], "fon_master":["tower","original_unjoined_phrases"],
	"protected_deposition":["tower","two_witnesses_taken_to_safety"], "boat_return":["tower","lower_boat_at_2118"],
	"rit_roster":["pump","rit_stood_outside"], "rit_second_statement":["pump","heard_did_not_see"],
	"service_plan":["pump","gallery_omitted"], "service_key":["pump","rit_identifies_second_lock"],
	"guide_instruction":["base","move_anchor_to_relay"], "surge_record":["base","apparition_after_anchor_moved"],
	"ritual_register":["vault","sequences_match_guide"], "guide_receiver":["vault","same_numeric_callsign"],
	"estate_invoice":["vault","det_paid_pheng"], "marked_belongings":["vault","victim_names_match_bindings"],
	"nop_notebook":["vault","nop_moved_older_anchor"], "untouched_anchor":["vault","older_than_flood"],
	"workshop_access_book":["vault","phanom_after_hours"], "backup_recorder":["vault","coercion_not_suicide"],
	"phanom_payment":["vault","fee_for_original_log"], "new_observation":["levee","new_detail_not_on_any_tape"],
	"live_witness":["levee","khim_confirms_in_person"], "det_false_report":["gate","2018_complete"],
	"contract_land_map":["gate","contractor_land_protected"], "chuap_authority":["gate","2027_signed"],
	"gate_route_map":["gate","market_spared_far_bank_flooded"], "gauge_trace":["gate","main_flow_restored"],
	"downstream_observer":["gate","second_diversion_stopped"],
	"preecha_tag":["market","name_matches_family_record"], "boatman_rope":["market","waiting_for_child"],
	"old_shrine_record":["school","boundary_predates_2003"], "child_voice_pair":["school","living_child_verified"],
	"erased_shift_name":["pump","relative_identifies_worker"], "khamkaew_cloth":["tower","aom_recognises_mothers_cloth"],
	"private_tape_index":["tower","separate_witness_names"], "ritual_return_record":["gate","belongings_to_verified_names"],
}
# id: [exact independent supporting observations, prior facts, authorized region].
const PROOFS := {
	"M_EVAC_NOT_COMPLETE":[["last_truck_ledger","ferry_cancel","relief_receipt"],[],"market"],
	"S_HOUSES_EXIST":[["school_contact_sheet","class_register"],[],"school"],
	"P_ALTERNATE_CONTROL":[["ek_work_order","panel_survey"],[],"pump"],
	"FATHER_ORDER_OPEN":[["father_full_tape","duty_trace"],["P_ALTERNATE_CONTROL"],"pump"],
	"R_EDITED_KLA_TAPE":[["tower_copy","fon_master"],[],"tower"],
	"FON_PROTECT_WITNESS":[["protected_deposition","fon_master","boat_return"],["R_EDITED_KLA_TAPE"],"confession"],
	"RIT_PARTIAL_TESTIMONY":[["rit_roster","rit_second_statement"],["P_ALTERNATE_CONTROL","FATHER_ORDER_OPEN"],"confession"],
	"SEK_MANIPULATED":[["guide_instruction","surge_record","ritual_register","guide_receiver"],[],"vault"],
	"PHENG_BOUND_DEAD":[["estate_invoice","marked_belongings"],["SEK_MANIPULATED"],"vault"],
	"FATHER_MURDER":[["workshop_access_book","backup_recorder","phanom_payment"],["SEK_MANIPULATED"],"vault"],
	"NOP_MISTAKE":[["nop_notebook","untouched_anchor"],["PHENG_BOUND_DEAD","FATHER_MURDER"],"vault"],
	"KLA_ALIVE":[["new_observation","live_witness","boat_return"],["NOP_MISTAKE"],"levee"],
	"DET_COVERUP":[["det_false_report","contract_land_map","phanom_payment"],["KLA_ALIVE","M_EVAC_NOT_COMPLETE"],"gate"],
	"CHUAP_DIVERSION":[["chuap_authority","gate_route_map","det_false_report"],["KLA_ALIVE","P_ALTERNATE_CONTROL"],"gate"],
	"FLOOD_REDIVERSION_STOPPED":[["gauge_trace","downstream_observer"],["KLA_ALIVE"],"gate"],
}
const CARE := {
	"CARE_M_PREECHA":["preecha_tag","return_tag_to_family"],
	"CARE_M_BOATMAN":["boatman_rope","return_rope_and_record_child"],
	"CARE_S_SHRINE":["old_shrine_record","honour_boundary_before_moving"],
	"CARE_S_CHILD_VOICE":["child_voice_pair","exclude_living_voice_from_ritual"],
	"CARE_P_SHIFT_WORKER":["erased_shift_name","restore_name_to_family"],
	"CARE_R_KHAMKAEW":["khamkaew_cloth","return_cloth_to_aom"],
	"CARE_R_TOWER_ECHO":["private_tape_index","separate_private_from_public_tape"],
}
const ENDINGS := {
	"E1":["เสียงที่ทุกบ้านได้ยิน","Public Broadcast"],"E2":["หลักฐานที่ไม่หายไปอีก","Preserve & Outside Inquiry"],
	"E3":["คนตายไม่ใช่เครื่องมือ","Spirit-first Release"],"E4":["ปิดห้องไว้ก่อนฟ้าสาง","Containment & Protect Living"],
	"E5":["คืนชื่อให้ทุกคน","Return Every Name"]
}
# Semantic outcomes are for world epilogues/cinematics; each route points back to
# the original authored scene IDs rather than replacing them with invented credits.
const RESOLUTIONS := {
	"E1":{"scenes":["END-SHARED","END-E1-C1","END-E1-C2"],"record":"village_broadcast","living":"public_scrutiny_and_risk","dead":"partly_bound","vault":"unresolved"},
	"E2":{"scenes":["END-SHARED","END-E2-C1","END-E2-C2"],"record":"external_duplicates","living":"safer_slow_inquiry","dead":"unresolved","vault":"evidence_secured"},
	"E3":{"scenes":["END-SHARED","END-E3-C1","END-E3-C2"],"record":"copies_held","living":"some_wrongdoers_escape","dead":"release_prioritized","vault":"bindings_disarmed"},
	"E4":{"scenes":["END-SHARED","END-E4-C1","END-E4-C2"],"record":"minimum_external_proof","living":"evacuation_prioritized","dead":"many_still_bound","vault":"sealed"},
	"E5":{"scenes":["END-SHARED","END-E5-C1","END-E5-C2","END-E5-C3","END-E5-C4","END-E5-C5"],"record":"consented_testimony_and_protected_masters","living":"witnesses_protected_external_inquiry","dead":"belongings_and_names_returned","vault":"old_entity_not_unleashed"}
}
var chapter := "arrival" # arrival -> districts -> midpoint -> districts -> testimony -> vault -> gate -> decision -> credits
var evidence := {}
var facts := {}
var events := {}
var care := {}
var ending := ""
var last_error := ""
var _ending_checkpoint := {}

func _fail(reason:String) -> bool:
	last_error = reason
	return false

func _ok() -> bool:
	last_error = ""
	return true

func _all(have:Dictionary, need:Array) -> bool:
	for item in need:
		if not have.has(item): return false
	return true

func _same(chosen:Array, expected:Array) -> bool:
	if chosen.size() != expected.size(): return false
	var found := {}
	for item in chosen:
		if not item is String or found.has(item) or not expected.has(item): return false
		found[item] = true
	return true

func district_cores() -> Array:
	var solved := []
	for district in DISTRICTS:
		if _all(facts, CORES[district]): solved.append(district)
	return solved

func accessible(area:String) -> bool:
	if chapter == "credits": return false
	match area:
		"arrival": return chapter == "arrival"
		"base": return chapter != "arrival"
		"confession": return chapter in ["testimony","vault","gate","decision"]
		"vault": return chapter in ["vault","gate","decision"]
		"levee": return accessible("vault") and facts.has("NOP_MISTAKE") and facts.has("FATHER_MURDER")
		"gate": return chapter in ["gate","decision"]
		_: return area in DISTRICTS and chapter not in ["arrival","midpoint"]

func observe(area:String, item:String, selected_detail:String) -> bool:
	if not SOURCES.has(item) or SOURCES[item] != [area,selected_detail]: return _fail("observation_mismatch")
	if not accessible(area): return _fail("area_not_accessible")
	if item in ["rit_second_statement","service_key","protected_deposition"] and not accessible("confession"): return _fail("witness_not_ready")
	if item == "guide_instruction" and chapter != "midpoint" and not events.has("midpoint"): return _fail("guide_not_yet_heard")
	if item == "surge_record" and not events.has("anchor_moved"): return _fail("surge_not_yet_observed")
	if item in ["gauge_trace","downstream_observer"] and not events.has("diversion_isolated"): return _fail("flood_not_yet_stopped")
	evidence[item] = true
	return _ok()

func conclude(fact:String, submitted:Array) -> bool:
	if not PROOFS.has(fact): return _fail("unknown_deduction")
	var r:Array = PROOFS[fact]
	if not accessible(r[2]) or not _all(facts,r[1]): return _fail("deduction_not_ready")
	if not _same(submitted,r[0]) or not _all(evidence,submitted): return _fail("insufficient_support")
	if not facts.has(fact):
		facts[fact] = true
		if chapter == "districts":
			if district_cores().size() == 2 and not events.has("midpoint"): chapter = "midpoint"
			elif district_cores().size() == 4 and events.has("midpoint"): chapter = "testimony"
	return _ok()

func _proof_event(event:String, submitted:Array, needed:Array) -> bool:
	if not _same(submitted,needed) or not _all(evidence,needed): return _fail("event_evidence_mismatch")
	events[event] = true
	return _ok()

func act(event:String, submitted:Array) -> bool:
	if chapter == "credits" or events.has(event): return _fail("event_closed")
	match event:
		"open_parcel":
			if chapter == "arrival": return _proof_event(event,submitted,["parcel","father_recorder"])
		"anchor_moved":
			if chapter == "midpoint": return _proof_event(event,submitted,["guide_instruction"])
		"midpoint":
			if chapter == "midpoint" and _proof_event(event,submitted,["guide_instruction","surge_record"]):
				chapter = "districts"
				return true
		"unlock_hidden_room":
			if chapter == "testimony" and _all(facts,["FON_PROTECT_WITNESS","RIT_PARTIAL_TESTIMONY"]):
				return _proof_event(event,submitted,["service_plan","service_key","ek_work_order"])
		"main_outlet_open":
			if chapter == "gate": return _proof_event(event,submitted,["gate_route_map","father_full_tape"])
		"diversion_isolated":
			if chapter == "gate" and events.has("main_outlet_open"): return _proof_event(event,submitted,["gate_route_map","panel_survey"])
		"archive_father_master":
			if accessible("pump"): return _proof_event(event,submitted,["father_full_tape"])
		"archive_fon_master":
			if accessible("tower"): return _proof_event(event,submitted,["fon_master"])
		"publish_protected_names":
			if accessible("confession"): return _proof_event(event,submitted,["protected_deposition"])
		"ritual_resolved":
			if accessible("gate") and _all(facts,["PHENG_BOUND_DEAD","NOP_MISTAKE","FLOOD_REDIVERSION_STOPPED"]):
				return _proof_event(event,submitted,["ritual_return_record","marked_belongings","untouched_anchor"])
	return _fail("event_not_ready")

func rally(checkpoint_id:String, present:Array) -> bool:
	if not _same(present,PARTY): return _fail("rally_incomplete")
	match checkpoint_id:
		"village":
			if chapter == "arrival" and events.has("open_parcel"): chapter="districts"
			else: return _fail("rally_not_ready")
		"vault":
			if chapter=="testimony" and events.has("unlock_hidden_room"): chapter="vault"
			else: return _fail("rally_not_ready")
		"gate":
			if chapter=="vault" and facts.has("KLA_ALIVE"): chapter="gate"
			else: return _fail("rally_not_ready")
		"ending":
			if chapter=="gate" and _all(facts,PROOFS.keys()): chapter="decision"
			else: return _fail("case_incomplete")
		_: return _fail("unknown_rally")
	events["rally_"+checkpoint_id] = true
	return _ok()

func care_for(care_id:String, source:String, decision:String) -> bool:
	if not CARE.has(care_id) or CARE[care_id]!=[source,decision]: return _fail("care_action_mismatch")
	if not evidence.has(source) or not accessible(SOURCES[source][0]): return _fail("care_not_ready")
	care[care_id] = true
	return _ok()

func available_endings() -> Array:
	if chapter!="decision" or not _all(facts,PROOFS.keys()): return []
	var options := ["E1","E2","E3","E4"]
	if care.size()>=5 and _all(events,["archive_father_master","archive_fon_master","ritual_resolved"]) and not events.has("publish_protected_names"):
		options.append("E5")
	return options

func choose_ending(id:String) -> bool:
	if id not in available_endings(): return _fail("ending_unavailable")
	_ending_checkpoint = {"facts":facts.duplicate(true),"evidence":evidence.duplicate(true),"events":events.duplicate(true),"care":care.duplicate(true)}
	ending=id
	chapter="credits"
	return _ok()

func return_to_final_checkpoint() -> bool:
	if chapter!="credits" or _ending_checkpoint.is_empty(): return _fail("no_final_checkpoint")
	facts=_ending_checkpoint.facts.duplicate(true)
	evidence=_ending_checkpoint.evidence.duplicate(true)
	events=_ending_checkpoint.events.duplicate(true)
	care=_ending_checkpoint.care.duplicate(true)
	chapter="decision"
	ending=""
	return _ok()

## Adapter for the actual M01–M03 playable investigation. Never import other core flags.
## Publishing the cargo list in this encounter is NOT disclosing protected witness names.
func accept_market(investigation:RefCounted) -> bool:
	if investigation == null or not accessible("market"): return _fail("market_unavailable")
	if investigation.get("stage")!="done" or investigation.get("pulse_index")!=3: return _fail("market_unfinished")
	var marks = investigation.get("facts")
	if typeof(marks)!=TYPE_DICTIONARY or marks!={"ledger":"last_truck","notice":"upper_only","crate":"lower_three"}: return _fail("market_marks_missing")
	if investigation.get("choice") not in ["copy","publish"]: return _fail("market_choice_missing")
	for id in PROOFS["M_EVAC_NOT_COMPLETE"][0]:
		if not observe("market",id,SOURCES[id][1]): return false
	return conclude("M_EVAC_NOT_COMPLETE",PROOFS["M_EVAC_NOT_COMPLETE"][0])

## Scripted outcomes for the ending director. Empty until a valid decision commits.
func ending_result() -> Dictionary:
	if chapter != "credits" or not RESOLUTIONS.has(ending): return {}
	var result:Dictionary = RESOLUTIONS[ending].duplicate(true)
	result["id"] = ending
	result["title_th"] = ENDINGS[ending][0]
	result["title_en"] = ENDINGS[ending][1]
	result["care_marks"] = care.keys().duplicate()
	result["core_case_known"] = _all(facts,PROOFS.keys())
	result["kla_alive"] = facts.has("KLA_ALIVE")
	return result
