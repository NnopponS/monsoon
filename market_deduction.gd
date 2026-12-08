extends RefCounted
## Mali's ledger is a piece of evidence, not a roster. All writing is fictional,
## authored for this game. Only the local/host controller accepts model events;
## this pure object never updates XP, prior quest flags or the player's stance.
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
		"title":["Stamped ice receipt","ใบรับน้ำแข็งที่มีตราท่า"],
		"lines":[["LOWER LANDING — after the bus","ท่าล่าง — หลังรถออก"],["Three baskets of ice received","รับน้ำแข็งสามเข่ง"],["Dry receiving thumbprint; no passenger list","รอยนิ้วมือผู้รับแห้งอยู่ใต้รอยพับ ไม่มีรายชื่อผู้โดยสาร"]]}
}
const CONCLUSIONS:={
	"none_crossed":["Nothing crossed after the bus left.","หลังรถออกแล้ว ไม่มีเรือข้ามฟากอีก"],
	"lower_supply":["A supply boat still reached the lower landing.","เรือส่งของยังข้ามไปถึงท่าล่าง"],
	"passengers_confirmed":["The receipt proves which passengers came home.","ใบรับของยืนยันได้ว่าผู้โดยสารคนไหนกลับถึงบ้าน"]
}
const POLICIES:={
	"route_only":["Copy only the route and delivery.","คัดเฉพาะเส้นทางกับรายการส่งของ"],
	"seal_original":["Leave the original with Mali.","ฝากฉบับจริงไว้กับป้ามะลิ"]
}
const MALIS_WORDS:=[
	"The last passenger ferry was canceled. Three baskets of ice still reached the lower landing. Someone took them in. Who made it home? I can’t tell you.",
	"เรือโดยสารเที่ยวสุดท้ายงด แต่น้ำแข็งสามเข่งยังไปถึงท่าล่าง มีคนรับของจริง ส่วนใครกลับถึงบ้าน ป้าตอบไม่ได้"
]
const RESPONSES:={
	"route_only":["Mark the lower landing, then. Leave the thumbprint with me. A route is enough to help them look.","งั้นวงท่าล่างไว้ก็พอ รอยนิ้วมือฝากไว้กับป้านะ แค่เส้นทางก็พอให้เขาตามไปดูได้"],
	"seal_original":["I’ll keep the original locked away. You can mark the lower landing in your own notebook. No names.","ป้าจะเก็บฉบับจริงไว้ในตู้ ลองวงท่าล่างในสมุดของขิมเองก็ได้ ไม่ต้องลงชื่อใคร"]
}

static func fresh()->Dictionary:
	return {"version":VERSION,"seen":[],"verdict":"","policy":""}

static func restore(raw:Variant,old_market_reads:Variant=[])->Dictionary:
	var state:=fresh()
	var reads_legacy:bool=old_market_reads is Array and old_market_reads.has("market-note-0")
	var valid:=false
	if raw is Dictionary:
		var ver:Variant=raw.get("version")
		valid=typeof(ver) in [TYPE_INT,TYPE_FLOAT] and ver==VERSION
	var seen:Variant=raw.get("seen",[]) if valid else []
	for id:String in DOC_IDS:
		if (seen is Array and seen.has(id)) or (reads_legacy and id=="ice_receipt"):state.seen.append(id)
	# Migration supplies an inspected old receipt, never a new verdict or consent.
	if valid and seen is Array and _all_cited(seen) and raw.get("verdict")==PROOF:
		state.verdict=PROOF
		var policy:Variant=raw.get("policy","")
		if policy is String and POLICIES.has(policy):state.policy=policy
	return state

static func observe(raw:Variant,id:String)->Dictionary:
	var state:=restore(raw)
	if DOC_IDS.has(id) and not state.seen.has(id):
		state.seen.append(id)
		state=restore(state)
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

static func _result(state:Dictionary,status:String,feedback:String,reaction:String)->Dictionary:
	return {"state":state,"status":status,"feedback":feedback,"reaction":reaction}

static func submit(raw:Variant,conclusion:String,cited:Variant,lang:String)->Dictionary:
	var state:=restore(raw)
	if state.verdict==PROOF:
		return _result(state,"already_verified","","")
	if state.seen.size()!=DOC_IDS.size() or not _all_cited(cited):
		return _result(state,"missing",_t(["Mark the till strip, the cancellation notice, and the stamped receipt before you compare them.","ทำเครื่องหมายแถบหน้าร้าน ใบแจ้งงดเดินเรือ และใบรับน้ำแข็งที่มีตรา ก่อนนำมาเทียบกัน"],lang),"consider")
	if conclusion==PROOF:
		state.verdict=PROOF
		return _result(state,"verified",_t(MALIS_WORDS,lang),"recognize")
	if conclusion=="none_crossed":
		return _result(state,"unsupported",_t(["The notice cancels the scheduled passenger ferry. The receipt still records a later delivery to the lower landing.","ใบแจ้งงดเฉพาะเรือโดยสารตามตาราง แต่ใบรับของยังลงว่าส่งถึงท่าล่างหลังรถออก"],lang),"question")
	if conclusion=="passengers_confirmed":
		return _result(state,"unsupported",_t(["The thumbprint confirms someone took the ice. There are no passenger names on the receipt.","รอยนิ้วมือยืนยันว่ามีคนรับน้ำแข็ง แต่ในใบรับของไม่มีชื่อผู้โดยสารเลย"],lang),"question")
	return _result(state,"unsupported",_t(["Choose only what these three papers establish.","เลือกเฉพาะข้อที่เอกสารทั้งสามใบยืนยันได้"],lang),"consider")

static func file(raw:Variant,policy:String,lang:String)->Dictionary:
	var state:=restore(raw)
	if state.verdict!=PROOF:
		return _result(state,"missing",_t(["Work out what the papers prove first.","เทียบเอกสารก่อนว่ามันยืนยันอะไรได้บ้าง"],lang),"consider")
	if not state.policy.is_empty():
		return _result(state,"already_filed",_t(RESPONSES[state.policy],lang),"")
	if not POLICIES.has(policy):return _result(state,"unsupported","","")
	state.policy=policy
	return _result(state,"filed",_t(RESPONSES[policy],lang),"acknowledge")

static func view(raw:Variant,lang:String)->Dictionary:
	var state:=restore(raw)
	var docs:Array[Dictionary]=[]
	for id:String in state.seen:docs.append(document(id,lang))
	var filed:bool=not state.policy.is_empty()
	var verified:bool=state.verdict==PROOF
	return {
		"documents":docs,"can_compare":docs.size()==DOC_IDS.size() and not verified,
		"proof":verified,"filed":filed,"trust":("private" if state.policy=="seal_original" else "route") if filed else "",
		"conclusions":_options(CONCLUSIONS,lang) if docs.size()==DOC_IDS.size() and not verified else [],
		"policies":_options(POLICIES,lang) if verified and not filed else [],
		"testimony":_t(RESPONSES[state.policy],lang) if filed else (_t(MALIS_WORDS,lang) if verified else "")
	}
static func map_record(raw:Variant,lang:String)->Dictionary:
	var state:=restore(raw)
	if state.policy.is_empty():return {}
	# Caller attaches the actual physical clue position. Never expose a
	# thumbprint, roster, or undecided plot inference in the chart itself.
	return {
		"id":"market-note-0","kind":"filed_evidence","title":_t(["Ice receipt · Lower landing","ใบรับน้ำแข็ง · ท่าล่าง"],lang),
		"detail":_t(["Passenger ferry canceled. Ice delivery confirmed at the lower landing.","เรือโดยสารงดเที่ยว แต่มีหลักฐานว่าส่งน้ำแข็งถึงท่าล่าง"],lang)
	}
