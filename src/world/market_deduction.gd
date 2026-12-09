extends RefCounted
## Mali's ledger is a piece of evidence, not a roster. All writing is fictional,
## authored for this game. Only the local/host controller accepts model events;
## this pure object never updates XP, prior quest flags or the player's stance.
const QR:=preload("res://src/story/quest_routes.gd")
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
	return {"version":VERSION,"seen":[],"inspected":[],"pins":[],"broad":[],"compared":false,"selection":"","choices":[],"attempts":[],"verdict":"","policy":"","quality":""}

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
		var pins:Variant=raw.get("pins",[])
		if pins is Array:
			for row:Variant in pins:
				if state.pins.size()>=24:break
				if not row is Dictionary:continue
				var doc:=str(row.get("document",""))
				var at:Variant=row.get("at",[])
				if not DOC_IDS.has(doc) or not at is Array or at.size()<2 or not _numeric(at[0]) or not _numeric(at[1]):continue
				var point:=Vector2(clampf(float(at[0]),0.,1.),clampf(float(at[1]),0.,1.))
				var duplicate:=false
				for old:Dictionary in state.pins:
					if _same_pin(old,doc,point):duplicate=true;break
				if duplicate:continue
				state.pins.append({"document":doc,"at":[point.x,point.y]})
				pin_docs[doc]=true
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
	if DOC_IDS.has(id):state.inspected=_with_doc(state.inspected,id)
	return state

static func observe(raw:Variant,id:String)->Dictionary:
	# Compatibility reducer for old document-level marks. New player-driven pins
	# use pin(); these broad marks still count, but lower the evidence quality.
	var state:=restore(raw)
	if DOC_IDS.has(id):
		state.seen=_with_doc(state.seen,id)
		state.inspected=_with_doc(state.inspected,id)
		state.broad=_with_doc(state.broad,id)
	return state

static func pin(raw:Variant,id:String,at:Vector2)->Dictionary:
	var state:=restore(raw)
	if not DOC_IDS.has(id) or at.x<0. or at.x>1. or at.y<0. or at.y>1. or state.pins.size()>=24:return state
	for old:Dictionary in state.pins:
		if _same_pin(old,id,at):return state
	state.pins.append({"document":id,"at":[at.x,at.y]})
	state.seen=_with_doc(state.seen,id)
	state.inspected=_with_doc(state.inspected,id)
	return state

static func begin_compare(raw:Variant)->Dictionary:
	var state:=restore(raw)
	if not state.seen.is_empty():state.compared=true
	return state

static func select(raw:Variant,conclusion:String)->Dictionary:
	var state:=restore(raw)
	if not state.compared or not CONCLUSIONS.has(conclusion):return state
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

static func _evidence_report(state:Dictionary)->Dictionary:
	var facts:Array[String]=[]
	var broad:Array[String]=[]
	var useful:=0
	var extra:=0
	for row:Dictionary in state.pins:
		var doc:=str(row.get("document",""))
		var hit:=""
		for fact:String in REQUIRED_FACTS:
			var spec:Dictionary=FACT_REGIONS[fact]
			if str(spec.get("document",""))==doc and _inside(_pin_point(row),spec.get("rect",[])):
				hit=fact;break
		if not hit.is_empty() and not facts.has(hit):
			facts.append(hit);useful+=1
		else:extra+=1
	for doc:String in state.get("broad",[]):
		if not broad.has(doc):broad.append(doc)
		for fact:String in REQUIRED_FACTS:
			var spec:Dictionary=FACT_REGIONS[fact]
			if str(spec.get("document",""))==doc and not facts.has(fact):facts.append(fact)
	return {"facts":facts,"broad":broad,"useful":useful,"extra":extra}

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

static func _evaluate(state:Dictionary,conclusion:String,lang:String)->Dictionary:
	var quality:=evidence_quality(state)
	if not _all_facts(_evidence_report(state)):
		return {"status":"missing","feedback":_t(["The pinned details are not enough to confirm a conclusion yet.","รายละเอียดที่ปักหมุดยังไม่พอจะยืนยันข้อสรุปใดได้"],lang),"reaction":"consider","quality":quality}
	if conclusion==PROOF:
		return {"status":"verified","feedback":_t(MALIS_WORDS,lang),"reaction":"recognize","quality":quality}
	if conclusion=="none_crossed":
		return {"status":"unsupported","feedback":_t(["The upper landing canceled its last passenger ferry. The receipt at the lower landing records three sacks of rice after the last bus.","ท่าบนงดเรือโดยสารเที่ยวสุดท้าย แต่ใบรับของที่ท่าล่างระบุว่ารับข้าวสารสามกระสอบหลังรถเที่ยวสุดท้ายออก"],lang),"reaction":"question","quality":quality}
	if conclusion=="passengers_confirmed":
		return {"status":"unsupported","feedback":_t(["The thumbprint confirms someone took the rice. There are no passenger names on the receipt.","รอยนิ้วมือยืนยันว่ามีคนรับข้าว แต่ในใบรับของไม่มีชื่อผู้โดยสารเลย"],lang),"reaction":"question","quality":quality}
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
		return _result(state,"missing",_t(["The pinned details are not enough to confirm a conclusion yet.","รายละเอียดที่ปักหมุดยังไม่พอจะยืนยันข้อสรุปใดได้"],lang),"consider","incomplete")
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
	var can_compare:bool=not state.seen.is_empty() and not verified
	return {
		"documents":docs,"can_compare":can_compare,"compared":state.compared,"pin_count":state.pins.size(),
		"selection":state.selection,"attempts":state.attempts.duplicate(true),"quality":state.quality,
		"proof":verified,"filed":filed,"trust":("private" if state.policy=="seal_original" else "route") if filed else "",
		"conclusions":_options(CONCLUSIONS,lang) if can_compare else [],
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
