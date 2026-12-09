extends RefCounted
## Choices are authored and saved independently from pacing or combat time.
const QR:=preload("res://src/story/quest_routes.gd")
const WITNESS_SIDE_SITES := [
	"icehouse","looms","kiln","weighhouse","shadow",
	"rainlab","observatory","botany","typeset","masks",
	"sluice","pots","paddy","mill","boatyard",
	"kites","battery","gong","relay","antenna"
]
const WITNESS_INFRASTRUCTURE := ["battery","relay","antenna","gong","kites"]
const WITNESS_TOTAL_REQUIRED := 4
const WITNESS_INFRASTRUCTURE_REQUIRED := 2
const VERDICT := {
 "broadcast":{"th":"เสียงที่ไปถึง","en":"A Voice That Carried","hint_th":"ให้ฝนเลือกเล่าด้วยเสียงของตัวเอง","hint_en":"Let Fon tell the story in her own voice.","body_th":"เช้าอาทิตย์ ฝนพูดผ่านไมค์เป็นครั้งแรก เธอเรียกชื่อท่าน้ำทีละแห่งและรอให้คนท้ายคลองยืนยันว่าได้ยิน ก่อนกดหยุด เธอขอถอดชื่อคนที่ยังไม่พร้อมออกจากเทป","body_en":"On Sunday Fon speaks first. She calls each landing, waiting for the last house to answer. Before she stops the tape, she removes the names of people not ready to be heard.","camera":"ending"},
 "archive":{"th":"ภาพที่เผื่อขอบไว้","en":"Room at the Edges","hint_th":"ให้ชาวบ้านเลือกว่าจะเล่าเรื่องตรงไหนของรูป","hint_en":"Let each household decide what belongs in the public record.","body_th":"ฝนหนีบภาพเต็มกรอบไว้เหนือโต๊ะข้าวแกง ป้ามะลิวางสมุดเปล่าข้างรูป ให้คนในภาพเขียนเองว่าอยากให้ใครเห็นบ้าง บ้านท้ายคลองได้ชี้บ้านตัวเองลงในรูปเป็นครั้งแรก","body_en":"Fon hangs the uncropped print over the food counter. Mali puts a blank ledger beside it so each person can choose who sees their story. The last house points to itself on the map for the first time.","camera":"ending"},
 "witness":{"th":"สัญญาณอีกฝั่ง","en":"The Second Frequency","hint_th":"ซ่อมลานข้างเคียงสี่แห่ง โดยอย่างน้อยสองแห่งเป็นโครงข่ายสัญญาณฝั่งหอ แล้วคงการรับฟังไว้","hint_en":"Repair four side yards, including two tower-side signal sites, and keep listening.","body_th":"ข้อความแรกไม่ใช่ชื่อคนหรือคำตัดสิน เป็นเพียงคำถามจากฝนว่าอีกฝั่งอยากพูดอะไร พอฝนปล่อยปุ่มพูด เสียงหนึ่งก็ตอบกลับมา พอคนนั้นพูดจบ อีกคนก็ขอพูดบ้าง ครั้งนี้หมู่บ้านไม่ได้มีแค่ไมค์เดียว","body_en":"Fon sends neither names nor a verdict, only a question: what does the far bank want to say? Fon lets go of the talk button. One voice answers; when it falls quiet, a second asks for a turn. For once the village has more than one microphone.","camera":"ending"},
 "silence":{"th":"คืนที่ปิดไว้","en":"An Unsent Tape","hint_th":"ปิดเครื่องและคืนเทปฉบับเดียวให้ฝน","hint_en":"Power down and return the only copy to Fon.","body_th":"ขิมหยุดถอดเสียงทันทีที่ฝนขอและส่งม้วนต้นฉบับคืน หอกระจายข่าวปิดโดยไม่มีรายชื่อ ส่วนสมุดว่างยังอยู่ที่ร้านป้ามะลิ เผื่อวันหนึ่งเจ้าของเรื่องอยากเปิดมันเอง","body_en":"Khim stops transcribing when Fon asks and returns the only reel. The tower closes without announcing names. Mali keeps a blank ledger at the shop in case the people who lived the story wish to open it themselves.","camera":"ending"}
}

static func _done_site(value:Variant) -> bool:
	# Save data writes booleans. Accept numeric 1 only as a tolerant migration
	# representation; never treat labels such as "yes" as completed work.
	if typeof(value)==TYPE_BOOL: return value
	if typeof(value) in [TYPE_INT,TYPE_FLOAT]: return float(value)==1.0
	return false

static func witness_status(districts:Variant, stance:String, legacy:bool=false) -> Dictionary:
	# `districts` is sparse and host-owned. Only the twenty authored yard keys can
	# count; unknown keys are corruption/forward data, never witness evidence. The
	# dictionary key is authoritative; a mismatched nested id is corruption, while
	# missing auxiliary fields are normal in older fixtures and do not invalidate
	# a done flag.
	var total:=0
	var infrastructure_ids:Array[String]=[]
	if districts is Dictionary:
		for key in districts.keys():
			var id:=String(key)
			if not WITNESS_SIDE_SITES.has(id): continue
			var entry:Variant=districts[key]
			if not (entry is Dictionary): continue
			if String(entry.get("id",id))!=id: continue
			if not _done_site(entry.get("done",false)): continue
			total+=1
			if WITNESS_INFRASTRUCTURE.has(id) and not infrastructure_ids.has(id):
				infrastructure_ids.append(id)
	var infrastructure:=infrastructure_ids.size()
	var listening:=stance=="listen"
	var any_four:=total>=WITNESS_TOTAL_REQUIRED and listening
	var repaired:=infrastructure>=WITNESS_INFRASTRUCTURE_REQUIRED
	return {
		"total":total,
		"infrastructure":infrastructure,
		"infrastructure_ids":infrastructure_ids,
		"total_required":WITNESS_TOTAL_REQUIRED,
		"infrastructure_required":WITNESS_INFRASTRUCTURE_REQUIRED,
		"listening":listening,
		"legacy":legacy,
		"any_four":any_four,
		"repaired":repaired,
		"unlocked":any_four and (legacy or repaired)
	}

static func _legacy_flag(value:Variant) -> bool:
	return typeof(value)==TYPE_BOOL and bool(value)

static func witness_context(progress:Variant) -> Dictionary:
	if not (progress is Dictionary): return witness_status({},"",false)
	return witness_status(progress.get("districts",{}),String(progress.get("stance","")),_legacy_flag(progress.get("witness_legacy",false)))

static func migrate_progress(raw_progress:Variant) -> Dictionary:
	# Called when an old expedition is restored. A boolean true flag is durable:
	# it means the old any-four-plus-listen rule had already been satisfied when
	# migration first ran. Only an absent key is recomputed; an explicit false is
	# the new-run marker and must never become true merely because the player later
	# finishes four non-infrastructure yards. Corrupted values fail closed.
	if not (raw_progress is Dictionary): return {}
	var progress:Dictionary=raw_progress.duplicate(true)
	var legacy: bool = false
	if progress.has("witness_legacy"):
		legacy=_legacy_flag(progress.get("witness_legacy",false))
	else:
		var before: Dictionary = witness_status(progress.get("districts",{}),String(progress.get("stance","")),false)
		legacy=bool(before.get("any_four",false))
	progress["witness_legacy"]=legacy
	return progress

static func _choice_list(language:String, include_witness:bool) -> Array[Dictionary]:
	var ids:=["broadcast","archive","silence"]
	if include_witness: ids.insert(2,"witness")
	var out:Array[Dictionary]=[]
	for id in ids:
		var r: Dictionary=VERDICT[id]
		out.append({"id":id,"title":r[language],"description":r["hint_"+language]})
	return out

static func choices(language:String, restored_side_count:int, stance:String) -> Array[Dictionary]:
	# Legacy caller contract retained for old tests/tools. Runtime code should
	# use choices_for_progress so the infrastructure-aware migration rule applies.
	return _choice_list(language,restored_side_count>=WITNESS_TOTAL_REQUIRED and stance=="listen")

static func choices_for_progress(language:String, progress:Variant) -> Array[Dictionary]:
	return _choice_list(language,bool(witness_context(progress).get("unlocked",false)))

static func allowed(id:String, side_count:int, stance:String) -> bool:
	# Legacy any-four predicate, retained only for source compatibility.
	return VERDICT.has(id) and (id!="witness" or (side_count>=WITNESS_TOTAL_REQUIRED and stance=="listen"))

static func allowed_for_progress(id:String, progress:Variant) -> bool:
	return VERDICT.has(id) and (id!="witness" or bool(witness_context(progress).get("unlocked",false)))

# Play the editorial decisions back in the epilogue. The ending-specific order
# remains a reading order, while every valid district artifact is retained.
const EPILOGUE_EVIDENCE := {
 "market":{"signal":["At the landing a creased note passes from hand to hand: three sacks of rice received at the lower landing after the last bus.","ที่ท่าน้ำ ชาวบ้านส่งกระดาษที่พับจนยับต่อกัน ในนั้นเขียนว่า หลังรถเที่ยวสุดท้ายออก ท่าล่างรับข้าวสารสามกระสอบ"],"seal":["Mali slips the original rice receipt into her tin. Its folded paper roof is still dry.","ป้ามะลิเก็บใบรับของฉบับจริงลงกล่องเหล็ก ตรงรอยพับเป็นหลังคายังแห้งอยู่"]},
 "school":{"signal":["Three little roofs and an arrow are chalked onto the public map. No faces, no names.","บนแผนที่สาธารณะมีรูปหลังคาสามหลังกับลูกศรหนึ่งอัน ไม่มีหน้าคน ไม่มีชื่อใคร"],"seal":["Yaem returns the negative to its sleeve. This time the label says who can ask to see it.","ครูแย้มเก็บฟิล์มใส่ซอง คราวนี้บนซองเขียนไว้ว่าใครขอดูได้บ้าง"]},
 "pump":{"signal":["Rit leaves a breath of silence after each test. The far bank has time to speak.","หลังทดสอบแต่ละครั้ง ลุงฤทธิ์เว้นหนึ่งลมหายใจ คราวนี้ฝั่งไกลมีเวลาพูดตอบ"],"seal":["Two slips stay side by side: the old empty reply and the new one in ink. Neither overwrites the other.","ใบบันทึกสองใบวางคู่กัน ช่องว่างของคืนก่อนอยู่ข้างคำตอบที่เพิ่งเขียน ไม่มีใครเขียนทับอดีต"]},
 "tower":{"signal":["On the listening desk the route excerpt ends before the lullaby begins.","ที่โต๊ะฟัง เสียงเตือนเส้นทางจบก่อนเพลงกล่อมของแม่จะขึ้น"],"seal":["Fon puts the route reel on one shelf and her mother's reel on another. Both stay in her hands.","ฝนวางเทปคำเตือนกับเทปของแม่ไว้คนละชั้น ทั้งสองม้วนยังอยู่กับเธอ"]}
}
const EPILOGUE_ORDER := {
 "broadcast":["tower","market","pump","school"],
 "archive":["school","pump","market","tower"],
 "witness":["pump","market","school","tower"],
 "silence":["market","tower","school","pump"]
}

static func aftermath(route:String, progress:Dictionary, language:String) -> String:
	if not EPILOGUE_ORDER.has(route): return ""
	# Preserve the ending-specific priority as a reading order, but do not discard
	# the other district artifacts. Mixed public/private custody decisions are the
	# player's authored epilogue evidence, not mutually exclusive menu state.
	var artifacts:Array[String]=[]
	for district:String in EPILOGUE_ORDER[route]:
		var state:Variant=progress.get("recon_"+district,{})
		if not QR.complete(state,district): continue
		var decision:=QR.custody_ending(state,district)
		if EPILOGUE_EVIDENCE[district].has(decision):
			artifacts.append(String(EPILOGUE_EVIDENCE[district][decision][1 if language=="th" else 0]))
	var text:=""
	for artifact:String in artifacts:
		if not text.is_empty(): text+="\n\n"
		text+=artifact
	return text
