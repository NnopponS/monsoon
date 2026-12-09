extends SceneTree
const Model:=preload("res://src/world/market_deduction.gd")
var tests:=0
var failed:=0
func check(condition:bool,message:String)->void:
	tests+=1
	if not condition: failed+=1;printerr("FAIL: ",message)
func truth_table()->void:
	for lng:String in ["th","en"]:
		for seen_bits in 8:
			var state:=Model.fresh()
			for i in Model.DOC_IDS.size():
				if (seen_bits & (1<<i))!=0:state=Model.observe(state,Model.DOC_IDS[i])
			for cite_bits in 8:
				var cited:Array[String]=[]
				for i in Model.DOC_IDS.size():
					if (cite_bits & (1<<i))!=0:cited.append(Model.DOC_IDS[i])
				for answer:String in ["none_crossed","lower_supply","passengers_confirmed"]:
					var complete:=seen_bits==7 and cite_bits==7
					var expected:="verified" if complete and answer=="lower_supply" else ("unsupported" if complete else "missing")
					var actual:=Model.submit(state,answer,cited,lng)
					check(actual.status==expected and (actual.state!=state)==(expected=="verified"),
						"truth table: %s %d %d %s"%[lng,seen_bits,cite_bits,answer])

func pin_all_facts(state:Dictionary)->Dictionary:
	state=Model.pin(state,"bus_strip",Vector2(.5,.5))
	state=Model.pin(state,"ferry_notice",Vector2(.5,.62))
	state=Model.pin(state,"ice_receipt",Vector2(.5,.22))
	state=Model.pin(state,"ice_receipt",Vector2(.5,.58))
	return state

func compare_documents(state:Dictionary,first_doc:String,second_doc:String)->Dictionary:
	var first:=""
	var second:=""
	for row:Dictionary in state.pins:
		if first.is_empty() and str(row.get("document",""))==first_doc:first=str(row.get("id",""))
		if second.is_empty() and str(row.get("document",""))==second_doc:second=str(row.get("id",""))
	state=Model.toggle_compare_pin(state,first)
	state=Model.toggle_compare_pin(state,second)
	return Model.compare_selected_pins(state)

func compared_fact_state()->Dictionary:
	var state:=pin_all_facts(Model.fresh())
	state=Model.begin_compare(state)
	return compare_documents(state,"bus_strip","ferry_notice")

func player_facing_corpus()->String:
	var parts:PackedStringArray=[]
	for raw:Variant in Model.DOCUMENTS.values():
		for lang in 2:
			parts.append(str(raw.title[lang]))
			for line:Array in raw.lines:parts.append(str(line[lang]))
	for group:Variant in [Model.CONCLUSIONS,Model.POLICIES,Model.RESPONSES]:
		for pair:Array in group.values():
			for text:Variant in pair:parts.append(str(text))
	for text:Variant in Model.MALIS_WORDS:parts.append(str(text))
	return " ".join(parts)

func strict_player_flow()->void:
	var driven:=Model.fresh()
	check(not Model.begin_compare(driven).compared,"comparison is impossible before the player pins anything")
	driven=Model.select(driven,"lower_supply")
	check(driven.selection.is_empty() and driven.choices.is_empty(),"a conclusion cannot be chosen before comparison")
	check(Model.confirm(driven,"en").status=="missing" and driven.verdict.is_empty(),"confirmation without the flow cannot verify")
	driven=Model.pin(driven,"bus_strip",Vector2(.5,.5))
	check(driven.pins.size()==1 and driven.seen==["bus_strip"] and driven.inspected==["bus_strip"],"pinning records the exact player-selected evidence region")
	driven=Model.begin_compare(driven)
	check(driven.compared and Model.view(driven,"en").can_compare,"one pinned document is enough to open comparison without implying a complete set")
	driven=Model.select(driven,"lower_supply")
	check(driven.selection.is_empty() and driven.choices.is_empty(),"pinning alone does not unlock conclusion selection")
	var isolated:=Model.confirm(driven,"en")
	check(isolated.status=="missing" and isolated.state.attempts.is_empty(),"unlinked pins cannot be confirmed as a verdict")
	driven=pin_all_facts(isolated.state)
	driven=compare_documents(driven,"ferry_notice","ice_receipt")
	check(Model.comparison_satisfied(driven),"explicit cross-document pin comparison unlocks interpretation")
	driven=Model.select(driven,"none_crossed")
	check(driven.selection=="none_crossed" and driven.choices==["none_crossed"],"selection is recorded without evaluating it")
	var wrong:=Model.confirm(driven,"en")
	check(wrong.status=="unsupported" and wrong.quality=="strong" and wrong.state.verdict.is_empty(),"wrong confirmation gives explicit failure without completing")
	check(wrong.state.attempts.size()==1 and wrong.state.attempts[0].conclusion=="none_crossed","failed confirmation is serialized as a player attempt")
	driven=Model.select(wrong.state,"lower_supply")
	var yes:=Model.confirm(driven,"en")
	check(yes.status=="verified" and yes.state.verdict==Model.PROOF and yes.quality=="strong","correct confirmation succeeds only after compare/select/confirm")
	check(yes.state.choices==["none_crossed","lower_supply"] and yes.state.attempts.size()==2,"snapshot records selections and every confirmation attempt")
	check(yes.state.pins.size()==4 and yes.state.compared and yes.state.selection=="lower_supply","snapshot serializes pins, comparison state, and final choice")
	check(Model.pin(yes.state,"ice_receipt",Vector2(.9,.9))==yes.state,"verified evidence cannot be altered by another pin")
	check(Model.observe(yes.state,"ice_receipt")==yes.state,"verified evidence cannot be altered by a broad compatibility mark")
	check(Model.select(yes.state,"none_crossed")==yes.state,"a verified conclusion cannot be reselected underneath the verdict")
	check(Model.begin_compare(yes.state)==yes.state,"a verified evidence chain cannot reopen comparison through the reducer")
	var roundtrip:Variant=JSON.parse_string(JSON.stringify(yes.state))
	check(Model.restore(roundtrip)==yes.state,"player-driven snapshot survives an exact JSON round-trip")
	var corrupted:Dictionary=yes.state.duplicate(true)
	corrupted["pins"]=[]
	corrupted["seen"]=[]
	corrupted["broad"]=[]
	check(Model.restore(corrupted).verdict.is_empty(),"deleting serialized evidence also removes trust in a persisted verdict")

func revision_clears_pending_choice()->void:
	var state:=compared_fact_state()
	state=Model.select(state,"lower_supply")
	check(state.selection=="lower_supply","fixture starts with an explicit pending conclusion")
	var removed_id:=str(state.pins[0].get("id",""))
	state=Model.remove_pin(state,removed_id)
	check(state.selection.is_empty(),"removing pinned evidence clears a conclusion chosen against the old chain")
	check(not Model.comparison_satisfied(state),"removing a compared pin also removes its cross-record comparison")
	check(not state.seen.has("bus_strip") and Model.evidence_quality(state)=="incomplete","removed evidence no longer contributes document discovery or proof quality")

func legacy_broad_pin_retained()->void:
	var state:=Model.restore({},["market-note-0"])
	check(state.broad==["ice_receipt"],"legacy whole-receipt mark is tracked separately from precise pins")
	state=Model.pin(state,"ice_receipt",Vector2(.1,.9))
	state=Model.pin(state,"bus_strip",Vector2(.5,.5))
	state=Model.pin(state,"ferry_notice",Vector2(.5,.62))
	state=Model.begin_compare(state)
	state=compare_documents(state,"bus_strip","ferry_notice")
	state=Model.select(state,"lower_supply")
	var result:=Model.confirm(state,"en")
	check(result.status=="verified" and result.quality=="adequate","adding an unfocused pin cannot erase migrated receipt evidence")

func rice_canon()->void:
	var word:=RegEx.new()
	word.compile("\\bice\\b")
	check(word.search(player_facing_corpus().to_lower())==null,"player-facing deduction text uses rice canon and never exposes ice")

func _initialize()->void:run.call_deferred()
func run()->void:
	var state:=Model.fresh()
	check(state.seen.is_empty() and state.pins.is_empty() and state.verdict=="" and state.policy=="","clean run has no secret facts or trust")
	var early:=Model.submit(state,"lower_supply",Model.DOC_IDS,"th")
	check(early.status=="missing" and early.state==state,"guessing all exact IDs without inspection doesn't work")
	check(Model.view(state,"en").documents.is_empty() and not Model.view(state,"en").can_compare and Model.map_record(state,"th").is_empty(),"unread documents, comparison and map evidence are not shown")
	state=Model.observe(state,"ice_receipt")
	state=Model.observe(state,"bogus")
	check(state.seen==["ice_receipt"],"only known inspected evidence is tracked")
	check(Model.observe(state,"ice_receipt")==state,"repeated reading cannot generate a second observation")
	var old:=Model.restore({},["market-note-0","market-note-1"])
	check(old.seen==["ice_receipt"] and old.verdict=="" and old.policy=="","save migrates receipt only, not viewing other pages or deciding stance")
	var wrong_region:=Model.restore([],["market-note-1","ticket:ledger","far_shore"])
	check(wrong_region.seen.is_empty(),"separate ferry office, another clue and FAR SHORE cannot fake this receipt")
	var legacy_pins:=Model.restore({"version":1,"pins":[{"document":"ice_receipt","at":[.5,.22]},{"document":"ice_receipt","at":[.5,.22]}]})
	check(legacy_pins.pins.size()==1 and str(legacy_pins.pins[0].get("id",""))=="pin-000001","legacy precise pins receive deterministic IDs without duplicating merged positions")
	check(is_equal_approx(float(legacy_pins.pins[0].get("zoom",0.)),1.0) and legacy_pins.seen==["ice_receipt"] and legacy_pins.broad.is_empty(),"legacy precise pins keep document discovery precise rather than broad")
	var malformed:=Model.restore({"version":1,"seen":[17,null,"ice_receipt","ice_receipt","air"],"verdict":"lower_supply","policy":"route_only"})
	check(malformed.seen==["ice_receipt"] and malformed.verdict=="" and malformed.policy=="","unsupported proof and trust cannot be restored without required observations")
	state=Model.observe(state,"bus_strip")
	state=Model.observe(state,"ferry_notice")
	check(state.seen==Model.DOC_IDS,"discovery order normalizes to notebook order")
	for lng:String in ["th","en"]:
		var view:=Model.view(state,lng)
		check(view.documents.size()==3 and not view.proof and not view.filed,"all three viewed pages may be compared before resolution: "+lng)
		for id:String in Model.DOC_IDS:
			var doc:=Model.document(id,lng)
			check(doc.get("id")==id and str(doc.get("title","")).length()>3 and doc.get("lines",[]).size()==3,"readable physical print in "+lng+" for "+id)
	var expected_rice:=["Three sacks of rice reached the lower landing after the last bus.","ข้าวสารสามกระสอบถึงท่าล่างหลังรถเที่ยวสุดท้ายออก"]
	var choice_state:=compared_fact_state()
	check(not Model.view(state,"en").comparison_satisfied and Model.view(state,"en").conclusions.is_empty(),"broad legacy observations alone do not expose conclusion choices")
	for lang:String in ["en","th"]:
		var options:Dictionary={}
		for row:Dictionary in Model.view(choice_state,lang).conclusions:options[row.id]=row.title
		check(options["lower_supply"]==expected_rice[int(lang=="th")],"correct claim records time, cargo and destination, not a vessel: "+lang)
	var no_delivery:=Model.submit(state,"none_crossed",Model.DOC_IDS,"en")
	check(no_delivery.status=="unsupported" and no_delivery.state==state and no_delivery.feedback.contains("receipt"),"the lower-landing receipt contradicts the no-delivery claim")
	var who:=Model.submit(state,"passengers_confirmed",Model.DOC_IDS,"th")
	check(who.status=="unsupported" and who.state==state and who.feedback.contains("ชื่อ"),"the receiving thumbprint cannot identify a passenger")
	check(Model.submit(state,"lower_supply",["bus_strip","ice_receipt"],"en").status=="missing","receipt and bus strip don't establish a passenger service cancellation")
	check(Model.submit(state,"lower_supply",["ferry_notice","bus_strip","ferry_notice"],"en").status=="missing","duplicating a citation cannot replace the receipt")
	check(Model.submit(state,"lower_supply",["bus_strip","ferry_notice","ice_receipt","ticket:ledger"],"en").status=="missing","unrelated fourth document isn't accepted")
	check(Model.file(state,"route_only","th").status=="missing","editorial choices cannot be made before verification")
	var yes:=Model.submit(state,"lower_supply",["ice_receipt","bus_strip","ferry_notice"],"en")
	check(yes.status=="verified" and yes.state.verdict=="lower_supply" and yes.feedback.contains("Who made it home"),"correct inference separates distribution from fate")
	check(Model.submit(yes.state,"none_crossed",Model.DOC_IDS,"en").state==yes.state,"an accepted conclusion cannot be accidentally overwritten")
	check(Model.map_record(yes.state,"th").is_empty(),"map waits for a chosen record, not just a successful guess")
	check(Model.map_record(old,"en").is_empty(),"migrated clue does not expose an unchecked cancellation inference in map")
	var safe:=Model.file(yes.state,"seal_original","th")
	check(safe.status=="filed" and safe.state.policy=="seal_original","real editorial choice records the original stays with Mali")
	check(Model.view(safe.state,"en").trust=="private" and str(Model.view(safe.state,"en").testimony).contains("locked"),"Mali response changes when the original stays private")
	var public:=Model.file(yes.state,"route_only","en")
	check(public.status=="filed" and Model.view(public.state,"th").trust=="route","sharing a route without a roster is accepted as a different disposition")
	check(Model.file(safe.state,"route_only","en").state==safe.state,"repeated filing can't overwrite player choice or farm reactions")
	check(Model.restore({"version":1.0,"seen":safe.state.seen,"pins":safe.state.pins,"verdict":safe.state.verdict,"policy":safe.state.policy})==safe.state,"JSON round-trip restores exact trust and evidence")
	check(Model.map_record(safe.state,"th").get("kind","")=="filed_evidence","filed evidence supplies a spoiler-safe localized map annotation")
	var en_pin:=Model.map_record(public.state,"en")
	check(en_pin.detail.contains(expected_rice[0]) and not en_pin.detail.contains("thumbprint") and en_pin==Model.map_record(safe.state,"en"),"a private annotation never exposes the thumbprint or sharing choice")
	check(Model.restore({"version":99,"seen":Model.DOC_IDS,"verdict":"lower_supply","policy":"seal_original"}).verdict=="","unknown version doesn't grant evidence or trust")
	check(Model.view(Model.fresh(),"en").trust.is_empty(),"a fresh run discards verified deduction and trust")
	strict_player_flow()
	revision_clears_pending_choice()
	legacy_broad_pin_retained()
	rice_canon()
	truth_table()
	print("MARKET DEDUCTION CHECKS ",tests," FAILURES ",failed)
	quit(1 if failed else 0)
