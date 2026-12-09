extends RefCounted
## Mali's ledger is a piece of evidence, not a roster. All writing is fictional,
## authored for this game. Only the local/host controller accepts model events;
## this pure object never updates XP, prior quest flags or the player's stance.
const QR:=preload("res://src/story/quest_routes.gd")
const WORKSPACE:=preload("res://src/world/market_documents.gd")
const DOC_IDS: Array[String]=["bus_strip","ferry_notice","ice_receipt"]
const PROOF:="lower_supply"
const STATE_KEY:="market_deduction"
const VERSION:=1
const DOCUMENTS:={
	"bus_strip":{
		"title":["Till strip","แถบกระดาษหน้าร้าน"],
		"lines":[["LAST BUS — departed","รถเที่ยวสุดท้าย — ออกแล้ว"],["SHOP — shutter closed","ร้าน — ปิดบานไม้"],["No consignee or delivery stamp","ไม่มีชื่อผู้รับหรือตรารับของ"]]},
	"ferry_notice":{
		"title":["Dispatch notice","ใบแจ้งงดเดินเรือ"],
		"lines":[["UPPER LANDING","ท่าบน"],["Final scheduled passenger ferry — canceled","เรือโดยสารเที่ยวสุดท้ายตามตาราง — งดเที่ยว"],["Applies to scheduled passenger service","เฉพาะเรือโดยสารตามตาราง"]]},
	"ice_receipt":{
		"title":["Stamped rice receipt","ใบรับข้าวที่มีตราท่า"],
		"lines":[["LOWER LANDING — after the bus","ท่าล่าง — หลังรถออก"],["Three sacks of rice received","รับข้าวสารสามกระสอบ"],["Dry receiving thumbprint; no passenger list","รอยนิ้วมือผู้รับแห้งอยู่ใต้รอยพับ ไม่มีรายชื่อผู้โดยสาร"]]}
}
const CONCLUSIONS:={
	"none_crossed":["No rice reached the lower landing after the last bus.","หลังรถเที่ยวสุดท้ายออก ไม่มีข้าวไปถึงท่าล่าง"],
	"lower_supply":["Three sacks of rice reached the lower landing after the last bus.","ข้าวสารสามกระสอบถึงท่าล่างหลังรถเที่ยวสุดท้ายออก"],
	"passengers_confirmed":["The receipt proves which passengers came home.","ใบรับของยืนยันได้ว่าผู้โดยสารคนไหนกลับถึงบ้าน"]
}
const POLICIES:={
	"route_only":["Copy the landing and the delivery.","คัดเฉพาะชื่อท่ากับรายการรับของ"],
	"seal_original":["Leave the original with Mali.","ฝากฉบับจริงไว้กับป้ามะลิ"]
}
# Internal hit regions only. They are never displayed, named, or hinted in the UI;
# normalized x/y coordinates let the player decide what looks suspicious first.
const FACT_REGIONS:={
	"bus_departed":{"document":"bus_strip","rect":[.08,.30,.84,.46]},
	"passenger_cancelled":{"document":"ferry_notice","rect":[.08,.46,.84,.38]},
	"rice_timing":{"document":"ice_receipt","rect":[.08,.15,.84,.23]},
	"rice_delivery":{"document":"ice_receipt","rect":[.08,.43,.84,.39]}
}
const REQUIRED_FACTS:Array[String]=["bus_departed","passenger_cancelled","rice_timing","rice_delivery"]
const QUALITIES:Array[String]=["incomplete","adequate","strong"]
# The ledger filing and the market reconstruction terminal are two presentations
# of the same custody decision. These IDs are the conservative one-way mapping;
# the inverse is never inferred because no other reconstruction terminal implies
# that the physical ledger was filed.
const POLICY_ENDINGS:={
	"route_only":"signal",
	"seal_original":"seal"
}
const MALIS_WORDS:=[
	"That last ferry was canceled. But after the last bus left, someone at the lower landing took in three sacks of rice. Who made it home? I can’t tell you.",
	"เรือโดยสารเที่ยวสุดท้ายงด แต่หลังรถเที่ยวสุดท้ายออก ที่ท่าล่างยังมีคนรับข้าวสารสามกระสอบ ส่วนใครกลับถึงบ้าน ป้าตอบไม่ได้"
]
const RESPONSES:={
	"route_only":["Mark the lower landing, then. Leave the thumbprint with me. That gives them somewhere to look.","งั้นวงท่าล่างไว้ก็พอ รอยนิ้วมือฝากไว้กับป้านะ แค่นี้เขาก็รู้แล้วว่าควรไปดูที่ไหน"],
	"seal_original":["I’ll keep the original locked away. You can mark the lower landing in your own notebook. No names.","ป้าจะเก็บฉบับจริงไว้ในตู้ ลองวงท่าล่างในสมุดของขิมเองก็ได้ ไม่ต้องลงชื่อใคร"]
}

static func fresh()->Dictionary:
	return {
		"version":VERSION,"seen":[],"inspected":[],"pins":[],"broad":[],"compared":false,"selection":"",
		"choices":[],"attempts":[],"verdict":"","policy":"","quality":"","workspace":WORKSPACE.fresh()
	}

static func _numeric(value:Variant)->bool:
	return typeof(value) in [TYPE_INT,TYPE_FLOAT]

static func _pin_point(row:Dictionary)->Vector2:
	var at:Array=row.get("at",[])
	return Vector2(float(at[0]),float(at[1])) if at.size()>=2 else Vector2.ZERO

static func _same_pin(a:Dictionary,doc:String,at:Vector2)->bool:
	return str(a.get("document",""))==doc and _pin_point(a).distance_to(at)<.045

static func _with_doc(list:Array,id:String)->Array:
	var out:Array=[]
	for doc:String in DOC_IDS:
		if list.has(doc) or doc==id:out.append(doc)
	return out

static func restore(raw:Variant,old_market_reads:Variant=[])->Dictionary:
	var state:=fresh()
	var reads_legacy:bool=old_market_reads is Array and old_market_reads.has("market-note-0")
	var valid:=false
	if raw is Dictionary:
		var ver:Variant=raw.get("version")
		valid=typeof(ver) in [TYPE_INT,TYPE_FLOAT] and ver==VERSION
	var requested:={}
	var opened:={}
	var broad_requested:={}
	var pin_docs:={}
	if valid:
		var seen:Variant=raw.get("seen",[])
		if seen is Array:
			for id:Variant in seen:
				if DOC_IDS.has(str(id)):requested[str(id)]=true
		var inspected:Variant=raw.get("inspected",[])
		if inspected is Array:
			for id:Variant in inspected:
				if DOC_IDS.has(str(id)):opened[str(id)]=true
		var broad:Variant=raw.get("broad",[])
		if broad is Array:
			for id:Variant in broad:
				if DOC_IDS.has(str(id)):broad_requested[str(id)]=true
		# Version-1 saves may predate pin IDs and the workspace fragment entirely.
		# The document reducer canonicalizes both without changing their evidence meaning.
		var workspace_input:Dictionary={"pins":raw.get("pins",[])}
		if raw.has("workspace"):workspace_input["workspace"]=raw.get("workspace",{})
		var fragment:=WORKSPACE.restore(workspace_input,DOC_IDS)
		state.pins=fragment.pins
		state.workspace=fragment.workspace
		for row:Dictionary in state.pins:
			pin_docs[str(row.get("document",""))]=true
	# Migration supplies an inspected old receipt, never a new verdict or consent.
	if reads_legacy:
		requested["ice_receipt"]=true
		opened["ice_receipt"]=true
		broad_requested["ice_receipt"]=true
	for id:String in DOC_IDS:
		if requested.get(id,false) or pin_docs.get(id,false):state.seen.append(id)
		if opened.get(id,false) or requested.get(id,false) or pin_docs.get(id,false):state.inspected.append(id)
		var legacy_unpinned:bool=valid and not raw.has("broad") and requested.get(id,false) and not pin_docs.get(id,false)
		if broad_requested.get(id,false) or legacy_unpinned:state.broad.append(id)
	if valid:
		state.compared=typeof(raw.get("compared",false))==TYPE_BOOL and bool(raw.get("compared",false))
		if state.compared and not raw.has("workspace") and not state.pins.is_empty():state.workspace.phase=WORKSPACE.PHASE_COMPARE
		var selection:=str(raw.get("selection",""))
		if CONCLUSIONS.has(selection):state.selection=selection
		var choices:Variant=raw.get("choices",[])
		if choices is Array:
			for choice:Variant in choices:
				if state.choices.size()>=12:break
				if CONCLUSIONS.has(str(choice)):state.choices.append(str(choice))
		var attempts:Variant=raw.get("attempts",[])
		if attempts is Array:
			for row:Variant in attempts:
				if state.attempts.size()>=12:break
				if not row is Dictionary:continue
				var conclusion:=str(row.get("conclusion",""))
				var status:=str(row.get("status",""))
				var quality:=str(row.get("quality",""))
				if CONCLUSIONS.has(conclusion) and status in ["missing","unsupported","verified"]:
					state.attempts.append({"conclusion":conclusion,"status":status,"quality":quality if QUALITIES.has(quality) else ""})
	# A persisted verdict is trusted only when the serialized pins/legacy document
	# marks still establish every required fact. This blocks verdict-only forgery.
	var report:=_evidence_report(state)
	if valid and raw.get("verdict")==PROOF and _all_facts(report):
		state.verdict=PROOF
		var policy:Variant=raw.get("policy","")
		if policy is String and POLICIES.has(policy):state.policy=policy
		state.quality=_quality_for_state(state)
	return state

static func reconstruction_ending(raw:Variant)->String:
	# A policy exists only after the player verifies the deduction and explicitly
	# files it, so this mapping cannot be minted by corruption in unrelated keys.
	var state:=restore(raw)
	return str(POLICY_ENDINGS.get(state.policy,""))

static func _bool_fact(value:Variant)->bool:
	# Activation flags are boolean save facts. Corrupt strings/numbers must not
	# prove that a reconstruction was otherwise complete.
	return typeof(value)==TYPE_BOOL and bool(value)

static func link_reconstruction(raw:Variant,recon:Variant)->Dictionary:
	# Runtime linking for a new or in-progress reconstruction. The terminal ending
	# itself is not written here: the player still confirms the matching notebook
	# action and receives explicit feedback if they try to contradict the filing.
	var clean:=QR.sanitize("market",recon)
	return QR.reconcile_filing("market",clean,reconstruction_ending(raw))

static func reconcile_progress(raw_progress:Variant)->Dictionary:
	# Conservative save migration for the old two-independent-facts schema.
	# * an existing valid reconstruction ending remains a historical reducer fact;
	#   the validated filing is the authoritative downstream custody projection;
	# * a missing ending is derived from policy only when market activation already
	#   proves the reconstruction had otherwise completed (`solved` or `done`);
	# * otherwise the policy is linked only as a constraint on the still-open choice.
	if not (raw_progress is Dictionary):return {}
	var progress:Dictionary=raw_progress.duplicate(true)
	var had_recon:=progress.has("recon_market")
	var filed:=reconstruction_ending(progress.get(STATE_KEY))
	var recon:=QR.sanitize("market",progress.get("recon_market",{}))
	if not filed.is_empty():
		if str(recon.get("ending","")) not in QR.TERMINAL_ENDINGS:
			var market:Variant=progress.get("market",{})
			var otherwise_complete:=false
			if market is Dictionary:
				otherwise_complete=_bool_fact(market.get("solved",false)) or _bool_fact(market.get("done",false))
			if otherwise_complete and int(recon.get("seen",0))==3:
				recon["ending"]=filed
	recon=QR.reconcile_filing("market",recon,filed)
	if had_recon or not filed.is_empty():
		progress["recon_market"]=recon
	return progress

static func inspect_document(raw:Variant,id:String)->Dictionary:
	var state:=restore(raw)
	if DOC_IDS.has(id):
		state.inspected=_with_doc(state.inspected,id)
		state=WORKSPACE.inspect(state,id,DOC_IDS)
	return state

static func close_inspection(raw:Variant)->Dictionary:
	return WORKSPACE.overview(restore(raw),DOC_IDS)

static func observe(raw:Variant,id:String)->Dictionary:
	# Compatibility reducer for old document-level marks. New player-driven pins
	# use pin(); these broad marks still count, but lower the evidence quality.
	var state:=restore(raw)
	if state.verdict==PROOF:return state
	if DOC_IDS.has(id):
		state.seen=_with_doc(state.seen,id)
		state.inspected=_with_doc(state.inspected,id)
		state.broad=_with_doc(state.broad,id)
	return state

static func pin(raw:Variant,id:String,at:Vector2)->Dictionary:
	# Compatibility reducer: old callers may place evidence without first driving
	# the workspace state machine. The interactive ledger uses pin_active_workspace.
	var state:=restore(raw)
	if state.verdict==PROOF:return state
	var before:int=state.pins.size()
	state=WORKSPACE.place_pin(state,id,at,DOC_IDS)
	if state.pins.size()>before:
		state.seen=_with_doc(state.seen,id)
		state.inspected=_with_doc(state.inspected,id)
	return state

static func pin_active_workspace(raw:Variant,at:Vector2)->Dictionary:
	var state:=restore(raw)
	if state.verdict==PROOF:return state
	var before:int=state.pins.size()
	state=WORKSPACE.pin_active(state,at,DOC_IDS)
	if state.pins.size()>before:
		var id:=str(state.workspace.get("active_document",""))
		if DOC_IDS.has(id):
			state.seen=_with_doc(state.seen,id)
			state.inspected=_with_doc(state.inspected,id)
	return state

static func set_workspace_zoom(raw:Variant,value:float)->Dictionary:
	return WORKSPACE.set_zoom(restore(raw),value,DOC_IDS)

static func adjust_workspace_zoom(raw:Variant,multiplier:float)->Dictionary:
	return WORKSPACE.adjust_zoom(restore(raw),multiplier,DOC_IDS)

static func pan_workspace(raw:Variant,delta:Vector2)->Dictionary:
	return WORKSPACE.pan(restore(raw),delta,DOC_IDS)

static func _sync_seen_after_pin_removal(state:Dictionary)->void:
	var pinned:={}
	for row:Dictionary in state.pins:pinned[str(row.get("document",""))]=true
	var kept:Array=[]
	for doc:String in state.seen:
		if state.broad.has(doc) or pinned.get(doc,false):kept.append(doc)
	state.seen=kept
	if state.pins.is_empty() and state.broad.is_empty():state.compared=false

static func remove_pin(raw:Variant,pin_id:String)->Dictionary:
	var state:=restore(raw)
	if state.verdict==PROOF:return state
	var before:int=state.pins.size()
	state=WORKSPACE.remove_pin(state,pin_id,DOC_IDS)
	if state.pins.size()<before:
		# Removing evidence is a revision of the reasoning chain, not merely an
		# erasure of ink. A conclusion chosen against the old pins must be chosen
		# again explicitly before it can be confirmed.
		state.selection=""
		_sync_seen_after_pin_removal(state)
	return state

static func remove_nearest_pin(raw:Variant,at:Vector2)->Dictionary:
	var state:=restore(raw)
	if state.verdict==PROOF:return state
	var before:int=state.pins.size()
	state=WORKSPACE.remove_nearest(state,at,DOC_IDS)
	if state.pins.size()<before:
		state.selection=""
		_sync_seen_after_pin_removal(state)
	return state

static func begin_compare(raw:Variant)->Dictionary:
	var state:=restore(raw)
	if state.verdict==PROOF:return state
	if not state.pins.is_empty():
		state.compared=true
		state=WORKSPACE.open_compare(state,DOC_IDS)
	return state

static func toggle_compare_pin(raw:Variant,pin_id:String)->Dictionary:
	var state:=restore(raw)
	if not state.compared or state.verdict==PROOF:return state
	return WORKSPACE.toggle_compare_pin(state,pin_id,DOC_IDS)

static func compare_selected_pins(raw:Variant)->Dictionary:
	var state:=restore(raw)
	if not state.compared or state.verdict==PROOF:return state
	return WORKSPACE.compare_selected(state,DOC_IDS)

static func revise(raw:Variant)->Dictionary:
	var state:=restore(raw)
	if state.verdict==PROOF:return state
	state=WORKSPACE.revise(state,DOC_IDS)
	state.selection=""
	state.compared=false
	return state

static func select(raw:Variant,conclusion:String)->Dictionary:
	var state:=restore(raw)
	if state.verdict==PROOF or not state.compared or not comparison_satisfied(state) or not CONCLUSIONS.has(conclusion):return state
	if state.selection!=conclusion:
		state.selection=conclusion
		state.choices.append(conclusion)
		while state.choices.size()>12:state.choices.pop_front()
	return state

static func _all_cited(cited:Variant)->bool:
	if not cited is Array or cited.size()!=DOC_IDS.size():return false
	for id:String in DOC_IDS:
		if not cited.has(id):return false
	return true

static func _t(pair:Array,lang:String)->String:return str(pair[1 if lang=="th" else 0])

static func document(id:String,lang:String)->Dictionary:
	if not DOCUMENTS.has(id):return {}
	var raw:Dictionary=DOCUMENTS[id]
	var lines:Array[String]=[]
	for tags:Array in raw.lines:lines.append(_t(tags,lang))
	return {"id":id,"title":_t(raw.title,lang),"lines":lines}

static func _options(options:Dictionary,lang:String)->Array[Dictionary]:
	var rows:Array[Dictionary]=[]
	for id:String in options:rows.append({"id":id,"title":_t(options[id],lang)})
	return rows

static func _inside(point:Vector2,rect:Array)->bool:
	return point.x>=float(rect[0]) and point.y>=float(rect[1]) and point.x<=float(rect[0])+float(rect[2]) and point.y<=float(rect[1])+float(rect[3])

static func _pin_fact(row:Dictionary)->String:
	var doc:=str(row.get("document",""))
	for fact:String in REQUIRED_FACTS:
		var spec:Dictionary=FACT_REGIONS[fact]
		if str(spec.get("document",""))==doc and _inside(_pin_point(row),spec.get("rect",[])):return fact
	return ""

static func _evidence_report(state:Dictionary)->Dictionary:
	var facts:Array[String]=[]
	var broad:Array[String]=[]
	var useful:=0
	var extra:=0
	for row:Dictionary in state.pins:
		var hit:=_pin_fact(row)
		if not hit.is_empty() and not facts.has(hit):
			facts.append(hit);useful+=1
		else:extra+=1
	for doc:String in state.get("broad",[]):
		if not broad.has(doc):broad.append(doc)
		for fact:String in REQUIRED_FACTS:
			var spec:Dictionary=FACT_REGIONS[fact]
			if str(spec.get("document",""))==doc and not facts.has(fact):facts.append(fact)
	return {"facts":facts,"broad":broad,"useful":useful,"extra":extra}

static func _pair_contributes(state:Dictionary,key:String)->bool:
	# A comparison is meaningful only when the player explicitly relates two
	# distinct contributing details from different physical records. The UI does
	# not expose which rows satisfy this; wrong pairings simply remain inconclusive.
	if not WORKSPACE.is_cross_document_pair(state,key):return false
	var ids:=str(key).split("|",false)
	if ids.size()!=2:return false
	var a:=WORKSPACE.pin_by_id(state,ids[0])
	var b:=WORKSPACE.pin_by_id(state,ids[1])
	var fact_a:=_pin_fact(a)
	var fact_b:=_pin_fact(b)
	return not fact_a.is_empty() and not fact_b.is_empty() and fact_a!=fact_b

static func comparison_satisfied(raw:Variant)->bool:
	var state:=restore(raw)
	for key:Variant in state.workspace.get("comparisons",[]):
		if _pair_contributes(state,str(key)):return true
	return false

static func _all_facts(report:Dictionary)->bool:
	for fact:String in REQUIRED_FACTS:
		if not report.get("facts",[]).has(fact):return false
	return true

static func _quality_for_state(state:Dictionary)->String:
	var report:=_evidence_report(state)
	if not _all_facts(report):return "incomplete"
	if report.get("broad",[]).is_empty() and int(report.get("extra",0))==0 and int(report.get("useful",0))==REQUIRED_FACTS.size():return "strong"
	return "adequate"

static func evidence_quality(raw:Variant)->String:
	return _quality_for_state(restore(raw))

static func _missing_evidence_feedback(lang:String)->String:
	return _t(["The pinned details do not yet form a complete chain. Recheck what each mark says about time, cargo, and place before confirming.","รายละเอียดที่ปักหมุดยังไม่ต่อกันเป็นหลักฐานที่สมบูรณ์ ลองอ่านอีกครั้งว่าแต่ละจุดบอกเวลา สิ่งของ และสถานที่อะไรไว้ก่อนยืนยัน"],lang)

static func _evaluate(state:Dictionary,conclusion:String,lang:String)->Dictionary:
	var quality:=evidence_quality(state)
	if not _all_facts(_evidence_report(state)):
		return {"status":"missing","feedback":_missing_evidence_feedback(lang),"reaction":"consider","quality":quality}
	if conclusion==PROOF:
		return {"status":"verified","feedback":_t(MALIS_WORDS,lang),"reaction":"recognize","quality":quality}
	if conclusion=="none_crossed":
		return {"status":"unsupported","feedback":_t(["That claim conflicts with a pinned receiving detail. Re-read the receipt's time and landing before deciding what it proves.","ข้อสรุปนี้ขัดกับรายละเอียดการรับของที่ปักหมุดไว้ ลองอ่านเวลาและชื่อท่าในใบรับของอีกครั้งก่อนตัดสินใจ"],lang),"reaction":"question","quality":quality}
	if conclusion=="passengers_confirmed":
		return {"status":"unsupported","feedback":_t(["That claim goes further than the receipt. A receiving mark can show custody of goods, but it is not a passenger list.","ข้อสรุปนี้ไปไกลกว่าหลักฐานในใบรับของ รอยรับของอาจบอกการเปลี่ยนผู้ดูแลสิ่งของ แต่ไม่ใช่รายชื่อผู้โดยสาร"],lang),"reaction":"question","quality":quality}
	return {"status":"unsupported","feedback":_t(["That conclusion is not established by the pinned evidence.","ข้อสรุปนั้นไม่ได้รับการยืนยันโดยหลักฐานที่ปักหมุดไว้"],lang),"reaction":"consider","quality":quality}

static func _record_attempt(state:Dictionary,conclusion:String,status:String,quality:String)->void:
	state.attempts.append({"conclusion":conclusion,"status":status,"quality":quality})
	while state.attempts.size()>12:state.attempts.pop_front()

static func _result(state:Dictionary,status:String,feedback:String,reaction:String,quality:="")->Dictionary:
	return {"state":state,"status":status,"feedback":feedback,"reaction":reaction,"quality":quality}

static func confirm(raw:Variant,lang:String)->Dictionary:
	var state:=restore(raw)
	if state.verdict==PROOF:
		return _result(state,"already_verified","","",state.quality)
	var conclusion:=str(state.selection)
	if conclusion.is_empty() or not CONCLUSIONS.has(conclusion):
		return _result(state,"missing",_t(["Select a conclusion before confirming it.","เลือกข้อสรุปก่อนกดยืนยัน"],lang),"consider")
	if not state.compared or state.seen.is_empty():
		return _result(state,"missing",_t(["Compare the pinned evidence before confirming it.","เทียบหลักฐานที่ปักหมุดก่อนกดยืนยัน"],lang),"consider")
	if not comparison_satisfied(state):
		return _result(state,"missing",_t(["The pins are still isolated. Compare two relevant details from different papers before confirming.","หมุดแต่ละจุดยังแยกกันอยู่ ลองเทียบรายละเอียดที่เกี่ยวข้องกันสองจุดจากเอกสารคนละฉบับก่อนยืนยัน"],lang),"consider")
	var judged:=_evaluate(state,conclusion,lang)
	var status:=str(judged.status)
	if status=="verified":
		state.verdict=PROOF
		state.quality=str(judged.quality)
	_record_attempt(state,conclusion,status,str(judged.quality))
	return _result(state,status,str(judged.feedback),str(judged.reaction),str(judged.quality))

static func submit(raw:Variant,conclusion:String,cited:Variant,lang:String)->Dictionary:
	# Compatibility one-step reducer used by old saves/tests. The interactive UI
	# uses inspect -> pin -> begin_compare -> select -> confirm instead.
	var state:=restore(raw)
	if state.verdict==PROOF:
		return _result(state,"already_verified","","",state.quality)
	if state.seen.size()!=DOC_IDS.size() or not _all_cited(cited):
		return _result(state,"missing",_missing_evidence_feedback(lang),"consider","incomplete")
	var judged:=_evaluate(state,conclusion,lang)
	if str(judged.status)=="verified":
		state.verdict=PROOF
		state.quality=str(judged.quality)
	return _result(state,str(judged.status),str(judged.feedback),str(judged.reaction),str(judged.quality))

static func file(raw:Variant,policy:String,lang:String)->Dictionary:
	var state:=restore(raw)
	if state.verdict!=PROOF:
		return _result(state,"missing",_t(["Confirm a supported conclusion before choosing what to file.","ยืนยันข้อสรุปที่หลักฐานรองรับก่อนเลือกสิ่งที่จะจัดเก็บ"],lang),"consider")
	if not state.policy.is_empty():
		return _result(state,"already_filed",_t(RESPONSES[state.policy],lang),"",state.quality)
	if not POLICIES.has(policy):return _result(state,"unsupported","","",state.quality)
	state.policy=policy
	return _result(state,"filed",_t(RESPONSES[policy],lang),"acknowledge",state.quality)

static func view(raw:Variant,lang:String)->Dictionary:
	var state:=restore(raw)
	var docs:Array[Dictionary]=[]
	for id:String in state.seen:docs.append(document(id,lang))
	var filed:bool=not state.policy.is_empty()
	var verified:bool=state.verdict==PROOF
	var can_compare:bool=not state.pins.is_empty() and not verified
	var selected:Array=state.workspace.get("selected_pins",[]).duplicate()
	var compared_ids:=WORKSPACE.compared_pin_ids(state)
	var pin_rows:Array[Dictionary]=[]
	var ordinals:={}
	for row:Dictionary in state.pins:
		var doc:=str(row.get("document",""))
		var pin_id:=str(row.get("id",""))
		ordinals[doc]=int(ordinals.get(doc,0))+1
		pin_rows.append({
			"id":pin_id,"document":doc,"ordinal":int(ordinals[doc]),"title":str(document(doc,lang).get("title","")),
			"selected":selected.has(pin_id),"compared":compared_ids.has(pin_id),
			"at":[float(row.get("at",[0.,0.])[0]),float(row.get("at",[0.,0.])[1])]
		})
	var linked:=comparison_satisfied(state)
	var can_choose:bool=state.compared and linked and not verified
	return {
		"documents":docs,"can_compare":can_compare,"compared":state.compared,"pin_count":state.pins.size(),
		"pins":pin_rows,"selected_pins":selected,"comparisons":state.workspace.get("comparisons",[]).duplicate(),
		"comparison_satisfied":linked,"can_choose":can_choose,"workspace_phase":str(state.workspace.get("phase","")),
		"revision":int(state.workspace.get("revision",0)),
		"selection":state.selection,"attempts":state.attempts.duplicate(true),"quality":state.quality,
		"proof":verified,"filed":filed,"trust":("private" if state.policy=="seal_original" else "route") if filed else "",
		"conclusions":_options(CONCLUSIONS,lang) if can_choose else [],
		"policies":_options(POLICIES,lang) if verified and not filed else [],
		"testimony":_t(RESPONSES[state.policy],lang) if filed else (_t(MALIS_WORDS,lang) if verified else "")
	}

static func map_record(raw:Variant,lang:String)->Dictionary:
	var state:=restore(raw)
	if state.policy.is_empty():return {}
	# Caller attaches the actual physical clue position. Never expose a
	# thumbprint, roster, or undecided plot inference in the chart itself.
	return {
		"id":"market-note-0","kind":"filed_evidence","title":_t(["Rice receipt · Lower landing","ใบรับข้าว · ท่าล่าง"],lang),
		"detail":_t(["Last passenger ferry canceled. Three sacks of rice reached the lower landing after the last bus.","เรือโดยสารเที่ยวสุดท้ายงด ข้าวสารสามกระสอบถึงท่าล่างหลังรถเที่ยวสุดท้ายออก"],lang)
	}
