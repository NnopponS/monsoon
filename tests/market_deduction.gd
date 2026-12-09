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
func _initialize()->void:run.call_deferred()
func run()->void:
	var state:=Model.fresh()
	check(state.seen.is_empty() and state.verdict=="" and state.policy=="","clean run has no secret facts or trust")
	var early:=Model.submit(state,"lower_supply",Model.DOC_IDS,"th")
	check(early.status=="missing" and early.state==state,"guessing all exact IDs without inspection doesn't work")
	check(Model.view(state,"en").documents.is_empty() and Model.map_record(state,"th").is_empty(),"unread documents and map evidence are not shown")
	state=Model.observe(state,"ice_receipt")
	state=Model.observe(state,"bogus")
	check(state.seen==["ice_receipt"],"only known inspected evidence is tracked")
	check(Model.observe(state,"ice_receipt")==state,"repeated reading cannot generate a second observation")
	var old:=Model.restore({},["market-note-0","market-note-1"])
	check(old.seen==["ice_receipt"] and old.verdict=="" and old.policy=="","save migrates receipt only, not viewing other pages or deciding stance")
	var wrong_region:=Model.restore([],["market-note-1","ticket:ledger","far_shore"])
	check(wrong_region.seen.is_empty(),"separate ferry office, another clue and FAR SHORE cannot fake this receipt")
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
	var expected_ice:=["Three sacks of rice reached the lower landing after the last bus.","ข้าวสารสามกระสอบถึงท่าล่างหลังรถเที่ยวสุดท้ายออก"]
	for lang:String in ["en","th"]:
		var options:Dictionary={}
		for row:Dictionary in Model.view(state,lang).conclusions:options[row.id]=row.title
		check(options["lower_supply"]==expected_ice[int(lang=="th")],"correct claim records time, cargo and destination, not a vessel: "+lang)
	var no_delivery:=Model.submit(state,"none_crossed",Model.DOC_IDS,"en")
	check(no_delivery.status=="unsupported" and no_delivery.state==state and no_delivery.feedback.contains("receipt"),"the lower-landing receipt contradicts 'no ice arrived'")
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
	check(Model.restore({"version":1.0,"seen":safe.state.seen,"verdict":safe.state.verdict,"policy":safe.state.policy})==safe.state,"JSON round-trip restores exact trust and evidence")
	check(Model.map_record(safe.state,"th").get("kind","")=="filed_evidence","filed evidence supplies a spoiler-safe localized map annotation")
	var en_pin:=Model.map_record(public.state,"en")
	check(en_pin.detail.contains(expected_ice[0]) and not en_pin.detail.contains("thumbprint") and en_pin==Model.map_record(safe.state,"en"),"a private annotation never exposes the thumbprint or sharing choice")
	check(Model.restore({"version":99,"seen":Model.DOC_IDS,"verdict":"lower_supply","policy":"seal_original"}).verdict=="","unknown version doesn't grant evidence or trust")
	check(Model.view(Model.fresh(),"en").trust.is_empty(),"a fresh run discards verified deduction and trust")
	truth_table()
	print("MARKET DEDUCTION CHECKS ",tests," FAILURES ",failed)
	quit(1 if failed else 0)
