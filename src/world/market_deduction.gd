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

static func reconstruction_ending(raw:Variant)->String:
	# A policy exists only after the player verifies the deduction and explicitly
	# files it, so this mapping cannot be minted by corruption in unrelated keys.
	var state:=restore(raw)
	return String(POLICY_ENDINGS.get(state.policy,""))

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
		if String(recon.get("ending","")) not in QR.TERMINAL_ENDINGS:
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
		return _result(state,"missing",_t(["Mark the till strip, the cancellation notice, and the stamped receipt before you compare them.","ทำเครื่องหมายแถบหน้าร้าน ใบแจ้งงดเดินเรือ และใบรับข้าวที่มีตรา ก่อนนำมาเทียบกัน"],lang),"consider")
	if conclusion==PROOF:
		state.verdict=PROOF
		return _result(state,"verified",_t(MALIS_WORDS,lang),"recognize")
	if conclusion=="none_crossed":
		return _result(state,"unsupported",_t(["The upper landing canceled its last passenger ferry. The receipt at the lower landing records three sacks of rice after the last bus.","ท่าบนงดเรือโดยสารเที่ยวสุดท้าย แต่ใบรับของที่ท่าล่างระบุว่ารับข้าวสารสามกระสอบหลังรถเที่ยวสุดท้ายออก"],lang),"question")
	if conclusion=="passengers_confirmed":
		return _result(state,"unsupported",_t(["The thumbprint confirms someone took the rice. There are no passenger names on the receipt.","รอยนิ้วมือยืนยันว่ามีคนรับข้าว แต่ในใบรับของไม่มีชื่อผู้โดยสารเลย"],lang),"question")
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
		"id":"market-note-0","kind":"filed_evidence","title":_t(["Rice receipt · Lower landing","ใบรับข้าว · ท่าล่าง"],lang),
		"detail":_t(["Last passenger ferry canceled. Three sacks of rice reached the lower landing after the last bus.","เรือโดยสารเที่ยวสุดท้ายงด ข้าวสารสามกระสอบถึงท่าล่างหลังรถเที่ยวสุดท้ายออก"],lang)
	}
