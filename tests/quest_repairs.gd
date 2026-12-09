extends SceneTree
## Save-safe regression coverage for the first quest/narrative repair batch.
## These are pure reducer/migration tests: they intentionally do not depend on
## main.gd wiring, which is integrated separately.
const QR:=preload("res://src/story/quest_routes.gd")
const MD:=preload("res://src/world/market_deduction.gd")
const ST:=preload("res://src/story/story_arc.gd")

var checks:=0
var failures:=0

func _initialize()->void:
	run.call_deferred()

func check(condition:bool,message:String)->void:
	checks+=1
	if not condition:
		failures+=1
		printerr("FAIL QUEST REPAIR: ",message)

func roundtrip(value:Variant)->Variant:
	return JSON.parse_string(JSON.stringify(value))

func done_sites(ids:Array)->Dictionary:
	var out:Dictionary={}
	for id in ids:
		out[String(id)]={"id":String(id),"done":true}
	return out

func choice_ids(rows:Array[Dictionary])->Array[String]:
	var out:Array[String]=[]
	for row:Dictionary in rows:out.append(String(row.get("id","")))
	return out

func verified_market(policy:String="route_only")->Dictionary:
	var state:=MD.fresh()
	for id:String in MD.DOC_IDS:state=MD.observe(state,id)
	var verdict:=MD.submit(state,MD.PROOF,MD.DOC_IDS,"en")
	check(verdict.get("status","")=="verified","fixture can verify market deduction")
	return MD.file(verdict.state,policy,"en").state

func completion_semantics()->void:
	var state:Dictionary={}
	check(not QR.complete(state),"empty reconstruction is incomplete and cannot crash the query")
	state=QR.observe("pump",state,0)
	state=QR.observe("pump",state,1)
	check(int(state.get("seen",0))==3 and not QR.complete(state),"two pump observations are evidence, not completion")
	var first:=QR.answer("pump",state,"recon:pump:start:far","en")
	check(first.get("accepted",false) and not first.get("complete",false),"first pump branch accepted without terminal completion")
	var second:=QR.answer("pump",first.state,"recon:pump:far:wait","en")
	check(second.get("accepted",false) and not second.get("complete",false),"second pump branch accepted without terminal completion")
	var final:=QR.answer("pump",second.state,"recon:pump:answer:call","en")
	check(final.get("accepted",false) and final.get("complete",false),"terminal pump answer reports completion")
	state=final.state
	check(QR.complete(state) and state.get("ending","")=="signal" and state.get("complete",false)==true,"completion query and persisted cache agree before saving")
	var restored:Variant=roundtrip(state)
	check(QR.complete(restored),"completion survives a JSON save/restore cycle")
	var clean:=QR.sanitize("pump",restored)
	check(clean.get("complete",false)==true and clean.get("ending","")=="signal","sanitize restores terminal state after JSON")
	check(QR.sanitize("pump",clean)==clean,"repeated sanitize cycles are idempotent")
	var answered:=QR.answer("pump",clean,"recon:pump:answer:log","en")
	check(answered.get("complete",false) and not answered.get("accepted",false) and answered.state.get("ending","")=="signal","a completed terminal cannot be overwritten")

	var fabricated:Dictionary=clean.duplicate(true)
	fabricated["ending"]=""
	fabricated["complete"]=true
	check(not QR.complete(fabricated) and QR.sanitize("pump",fabricated).get("complete",true)==false,"corrupt complete=true cannot fabricate completion")
	var erased:Dictionary=clean.duplicate(true)
	erased["complete"]=false
	check(QR.complete(erased),"corrupt complete=false cannot erase a valid terminal ending")
	var bad_end:Dictionary=clean.duplicate(true)
	bad_end["ending"]="broadcast"
	check(not QR.complete(bad_end) and QR.sanitize("pump",bad_end).get("ending","x")=="","unknown terminal IDs are dropped")
	var insufficient:Dictionary=clean.duplicate(true)
	insufficient["seen"]=1
	check(not QR.complete(insufficient),"terminal ending without both evidence bits is not complete")
	var wrong_district:Dictionary=clean.duplicate(true)
	wrong_district["district"]="landing"
	check(not QR.complete(wrong_district),"completion is scoped to a valid reconstruction district")
	var copied:Dictionary=clean.duplicate(true)
	copied["district"]="market"
	check(not QR.complete(copied,"pump"),"a caller-supplied district hint rejects corrupted cross-district records")

func market_reconciliation()->void:
	var public:=verified_market("route_only")
	var private:=verified_market("seal_original")
	check(MD.reconstruction_ending(public)=="signal","route_only maps to the public signal terminal")
	check(MD.reconstruction_ending(private)=="seal","seal_original maps to the private seal terminal")
	check(MD.reconstruction_ending({"version":99,"seen":MD.DOC_IDS,"verdict":MD.PROOF,"policy":"route_only"})=="","unknown deduction versions cannot mint a terminal constraint")

	var open:=QR.sanitize("market",{"district":"market","seen":3,"node":"stamp","ending":"","refusal":""})
	var linked:=MD.link_reconstruction(public,open)
	check(String(linked.get(QR.MARKET_FILED_ENDING_KEY,""))=="signal","runtime reconciliation links the filed terminal without choosing it")
	var linked_restored:=QR.sanitize("market",roundtrip(linked))
	check(String(linked_restored.get(QR.MARKET_FILED_ENDING_KEY,""))=="signal" and QR.sanitize("market",linked_restored)==linked_restored,"filed terminal link survives JSON and repeated sanitize cycles")
	check(linked.get("ending","x")=="" and not QR.complete(linked),"linking alone does not silently override the player's reconstruction confirmation")
	var panel:=QR.panel("market",linked,"en")
	var descriptions:Dictionary={}
	for row:Dictionary in panel.get("choices",[]):descriptions[String(row.id)]=String(row.get("description",""))
	check(String(descriptions.get("recon:market:stamp:copy","")).contains("Consistent"),"matching market terminal previews consistency")
	check(String(descriptions.get("recon:market:stamp:wrap","")).contains("Conflicts"),"contradictory market terminal previews conflict")
	var wrong:=QR.answer("market",linked,"recon:market:stamp:wrap","en")
	check(not wrong.get("accepted",false) and not wrong.get("complete",false),"contradictory filing choice is rejected rather than silently overwritten")
	check(String(wrong.state.get("ending","x"))=="" and String(wrong.state.get("refusal",""))=="recon:market:stamp:wrap","rejected contradiction leaves terminal state open")
	check(String(wrong.get("feedback","")).contains("already filed"),"rejection explains the immutable filing")
	var retry_panel:=QR.panel("market",wrong.state,"en")
	check(String(retry_panel.get("body","")).begins_with("Mali already filed"),"persisted refusal remains visible if the panel is rebuilt")
	var right:=QR.answer("market",wrong.state,"recon:market:stamp:copy","en")
	check(right.get("accepted",false) and right.state.get("ending","")=="signal" and QR.complete(right.state),"matching terminal confirms the reconstructed custody")

	var thai_wrong:=QR.answer("market",MD.link_reconstruction(private,open),"recon:market:stamp:copy","th")
	check(not thai_wrong.get("accepted",false) and String(thai_wrong.get("feedback","")).contains("ป้ามะลิ"),"Thai contradiction feedback is explicit")
	var thai_panel:=QR.panel("market",MD.link_reconstruction(private,open),"th")
	var thai_text:=""
	for row:Dictionary in thai_panel.get("choices",[]):thai_text+=String(row.get("description",""))+"\n"
	check(thai_text.contains("สอดคล้อง") and thai_text.contains("ขัดกับ"),"Thai terminal descriptions disclose both consistency states")

	# Migration: the historical reducer answer is preserved as evidence of what the
	# old build recorded, while the valid filed policy becomes the authoritative
	# downstream custody projection.
	var existing:=QR.sanitize("market",{"district":"market","seen":3,"node":"stamp","ending":"seal","refusal":""})
	var both:=MD.reconcile_progress({"market":{"solved":true,"done":false},"market_deduction":public,"recon_market":existing})
	check(String(both.recon_market.get("ending",""))=="seal","old contradictory saves keep recon_market.ending as a historical reducer fact")
	check(String(both.recon_market.get(QR.MARKET_FILED_ENDING_KEY,""))=="signal","historical filing remains visible as additive migration detail")
	check(QR.custody_ending(both.recon_market,"market")=="signal","valid filed policy is the authoritative market custody projection")

	# If corruption lost the terminal in a save whose physical activation proves the
	# reconstruction had completed, derive once from the immutable filed policy.
	var missing:=QR.sanitize("market",{"district":"market","seen":3,"node":"stamp","ending":"","refusal":""})
	var derived:=MD.reconcile_progress({"market":{"solved":true,"done":false},"market_deduction":public,"recon_market":missing})
	check(String(derived.recon_market.get("ending",""))=="signal" and QR.complete(derived.recon_market),"policy derives only a proven otherwise-complete reconstruction ending")
	var still_open:=MD.reconcile_progress({"market":{"solved":false,"done":false},"market_deduction":public,"recon_market":missing})
	check(String(still_open.recon_market.get("ending","x"))=="" and String(still_open.recon_market.get(QR.MARKET_FILED_ENDING_KEY,""))=="signal","in-progress legacy reconstruction is constrained, not auto-completed")
	var corrupted:=MD.reconcile_progress({"market":{"solved":true,"done":true},"market_deduction":{"version":99,"seen":MD.DOC_IDS,"verdict":MD.PROOF,"policy":"route_only"},"recon_market":{"district":"market","seen":3,"node":"stamp","ending":"","filed_ending":"broadcast"}})
	check(String(corrupted.recon_market.get("ending","x"))=="" and not corrupted.recon_market.has(QR.MARKET_FILED_ENDING_KEY),"corrupted policy/version and filed endings are sanitized away")
	var orphaned:=MD.reconcile_progress({"market":{"solved":false,"done":false},"recon_market":{"district":"market","seen":3,"node":"stamp","ending":"","filed_ending":"signal"}})
	check(not orphaned.recon_market.has(QR.MARKET_FILED_ENDING_KEY),"a valid-looking filed link cannot constrain without canonical filed policy")
	var json_legacy:Variant=roundtrip({"market":{"solved":true,"done":false},"market_deduction":public,"recon_market":missing})
	var after_json:=MD.reconcile_progress(json_legacy)
	check(String(after_json.recon_market.get("ending",""))=="signal","market migration survives JSON numeric coercion")
	check(MD.reconcile_progress(after_json)==after_json,"market reconciliation is idempotent after migration")
	var market_input:Dictionary={"market":{"solved":true},"market_deduction":public,"recon_market":missing}
	var market_snapshot:Dictionary=market_input.duplicate(true)
	MD.reconcile_progress(market_input)
	check(market_input==market_snapshot,"market reconciliation does not mutate its input progress")

func witness_migration()->void:
	var market_four:=done_sites(["icehouse","looms","kiln","weighhouse"])
	var mixed_tower:=done_sites(["icehouse","looms","battery","relay"])
	var old_only:=ST.witness_status(market_four,"listen")
	check(int(old_only.get("total",0))==4 and int(old_only.get("infrastructure",0))==0,"witness status counts total and tower infrastructure separately")
	check(bool(old_only.get("any_four",false)) and not bool(old_only.get("unlocked",false)),"new rule rejects four non-infrastructure market yards")
	var repaired:=ST.witness_status(mixed_tower,"listen")
	check(bool(repaired.get("unlocked",false)) and int(repaired.get("infrastructure",0))==2,"new rule accepts four total with two tower signal yards")
	check(not ST.witness_status(done_sites(["icehouse","looms","kiln","battery"]),"listen").get("unlocked",false),"one tower signal yard is not enough under the new rule")
	check(not ST.witness_status(mixed_tower,"preserve").get("unlocked",false),"infrastructure without a listening stance does not unlock witness")
	check(bool(ST.witness_status(market_four,"listen",true).get("unlocked",false)),"legacy flag grandfathers the old any-four rule")
	check(not ST.witness_status(market_four,"preserve",true).get("unlocked",false),"legacy flag never bypasses the listening stance")

	var old_unlocked:=ST.migrate_progress({"districts":market_four,"stance":"listen"})
	check(old_unlocked.get("witness_legacy",false)==true,"old save satisfying any-four plus listen migrates legacy=true")
	check(ST.migrate_progress(old_unlocked)==old_unlocked,"witness migration is idempotent once the additive flag is written")
	check(choice_ids(ST.choices_for_progress("en",old_unlocked)).has("witness") and ST.allowed_for_progress("witness",old_unlocked),"grandfathered save keeps its already-earned witness unlock")
	var old_locked_stance:=ST.migrate_progress({"districts":market_four,"stance":"preserve"})
	check(old_locked_stance.get("witness_legacy",true)==false and not ST.allowed_for_progress("witness",old_locked_stance),"old save without listen at migration does not gain a retroactive unlock")
	var old_locked_count:=ST.migrate_progress({"districts":done_sites(["icehouse","looms","kiln"]),"stance":"listen"})
	check(old_locked_count.get("witness_legacy",true)==false and not ST.allowed_for_progress("witness",old_locked_count),"old save below four yards migrates as non-legacy")
	var already:=ST.migrate_progress({"witness_legacy":true,"districts":market_four,"stance":"listen"})
	check(already.get("witness_legacy",false)==true,"a durable true legacy flag is preserved")
	var post_patch:=ST.migrate_progress({"witness_legacy":false,"districts":market_four,"stance":"listen"})
	check(post_patch.get("witness_legacy",true)==false and not ST.allowed_for_progress("witness",post_patch),"explicit false marks a post-patch run and is not later converted to legacy")
	var corrupted_flag:=ST.migrate_progress({"witness_legacy":"yes","districts":market_four,"stance":"listen"})
	check(corrupted_flag.get("witness_legacy",true)==false and not ST.allowed_for_progress("witness",corrupted_flag),"corrupted legacy flags cannot mint witness access")

	var corrupted_districts:={
		"battery":{"id":"battery","done":"yes"},
		"relay":{"id":"wrong","done":true},
		"antenna":{"id":"antenna","done":1.0},
		"gong":true,
		"kites":{"done":true},
		"icehouse":{"id":"icehouse","done":true},
		"looms":{"id":"looms","done":true},
		"forged":{"id":"forged","done":true},
		"finale":{"done":true}
	}
	var clean_status:=ST.witness_status(corrupted_districts,"listen")
	check(int(clean_status.get("total",0))==4 and int(clean_status.get("infrastructure",0))==2,"corrupted or unknown side-yard rows cannot inflate witness counts")
	check(bool(clean_status.get("unlocked",false)),"sanitized antenna/kites plus two other yards satisfy the new rule")
	var json_witness:Variant=roundtrip({"districts":mixed_tower,"stance":"listen","witness_legacy":false})
	var json_status:=ST.witness_context(json_witness)
	check(bool(json_status.get("unlocked",false)),"witness context survives a JSON save/restore cycle")
	var ids:=choice_ids(ST.choices_for_progress("th",{"districts":mixed_tower,"stance":"listen","witness_legacy":false}))
	check(ids==["broadcast","archive","witness","silence"],"witness remains inserted in the original ending order")

func epilogue_aggregation()->void:
	var progress:Dictionary={}
	for pair in [["market","signal"],["school","seal"],["pump","signal"],["tower","seal"]]:
		var district:=String(pair[0])
		progress["recon_"+district]=QR.sanitize(district,{"district":district,"seen":3,"node":"start","ending":String(pair[1]),"refusal":""})
	var text:=ST.aftermath("broadcast",progress,"en")
	var tower_i:=text.find("Fon puts the route reel")
	var market_i:=text.find("three sacks of rice")
	var pump_i:=text.find("Rit leaves a breath")
	var school_i:=text.find("Yaem returns the negative")
	check(tower_i>=0 and market_i>=0 and pump_i>=0 and school_i>=0,"broadcast epilogue includes every valid district artifact")
	check(tower_i<market_i and market_i<pump_i and pump_i<school_i,"artifact aggregation preserves ending-specific priority as reading order")
	check(text.split("\n\n").size()==4,"four artifact paragraphs are separated without untranslated connective text")
	var thai:=ST.aftermath("broadcast",progress,"th")
	check(thai.contains("ท่าน้ำ") and thai.contains("ครูแย้ม") and thai.contains("ลุงฤทธิ์") and thai.contains("ฝนวางเทป"),"Thai epilogue aggregates localized artifacts")
	var corrupted:Dictionary=progress.duplicate(true)
	corrupted["recon_pump"]={"district":"pump","seen":3,"node":"answer","ending":"broadcast","complete":true}
	corrupted["recon_school"]={"district":"school","seen":1,"node":"proof","ending":"seal","complete":true}
	var partial:=ST.aftermath("broadcast",corrupted,"en")
	check(partial.contains("Fon puts the route reel") and partial.contains("three sacks of rice") and not partial.contains("Rit leaves") and not partial.contains("Yaem returns"),"corrupted or incomplete artifacts cannot appear through fabricated complete flags")
	var cycled:Variant=roundtrip(progress)
	check(ST.aftermath("broadcast",cycled,"en")==text,"epilogue aggregation is stable through JSON save/restore")
	var conflicted:Dictionary=progress.duplicate(true)
	conflicted["recon_market"]=Dictionary(progress.get("recon_market",{})).duplicate(true)
	conflicted.recon_market[QR.MARKET_FILED_ENDING_KEY]="seal"
	var filed_text:=ST.aftermath("broadcast",conflicted,"en")
	check(filed_text.contains("Mali slips the original rice receipt") and not filed_text.contains("three sacks of rice"),"valid filed custody controls the market epilogue artifact without rewriting the reducer answer")
	conflicted.recon_market[QR.MARKET_FILED_ENDING_KEY]="broadcast"
	check(ST.aftermath("broadcast",conflicted,"en").contains("three sacks of rice"),"invalid filed custody values cannot control the epilogue")
	check(ST.aftermath("last_reply",progress,"en")=="","non-verdict routes do not fabricate an artifact epilogue")

func run()->void:
	completion_semantics()
	market_reconciliation()
	witness_migration()
	epilogue_aggregation()
	print("QUEST REPAIRS ",checks," CHECKS ",failures," FAILURES")
	quit(1 if failures else 0)
