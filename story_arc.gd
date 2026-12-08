extends RefCounted
## Choices are authored and saved independently from pacing or combat time.
const VERDICT := {
 "broadcast":{"th":"เสียงที่ไปถึง","en":"A Voice That Carried","hint_th":"ให้ฝนเลือกเล่าด้วยเสียงของตัวเอง","hint_en":"Let Fon tell the story in her own voice.","body_th":"เช้าอาทิตย์ ฝนพูดผ่านไมค์เป็นครั้งแรก เธอเรียกชื่อท่าน้ำทีละแห่งและรอให้คนท้ายคลองยืนยันว่าได้ยิน ก่อนกดหยุด เธอขอถอดชื่อคนที่ยังไม่พร้อมออกจากเทป","body_en":"On Sunday Fon speaks first. She calls each landing, waiting for the last house to answer. Before she stops the tape, she removes the names of people not ready to be heard.","camera":"ending"},
 "archive":{"th":"ภาพที่เผื่อขอบไว้","en":"Room at the Edges","hint_th":"ให้ชาวบ้านเลือกว่าจะเล่าเรื่องตรงไหนของรูป","hint_en":"Let each household decide what belongs in the public record.","body_th":"ฝนหนีบภาพเต็มกรอบไว้เหนือโต๊ะข้าวแกง ป้ามะลิวางสมุดเปล่าข้างรูป ให้คนในภาพเขียนเองว่าอยากให้ใครเห็นบ้าง บ้านท้ายคลองได้ชี้บ้านตัวเองลงในรูปเป็นครั้งแรก","body_en":"Fon hangs the uncropped print over the food counter. Mali puts a blank ledger beside it so each person can choose who sees their story. The last house points to itself on the map for the first time.","camera":"ending"},
 "witness":{"th":"สัญญาณอีกฝั่ง","en":"The Second Frequency","hint_th":"ส่งข้อความทดสอบผ่านเสารองและรอคำตอบ","hint_en":"Use the repaired side channels to let the other bank decide.","body_th":"ข้อความแรกไม่ใช่ชื่อคนหรือคำตัดสิน เป็นเพียงคำถามจากฝนว่าอีกฝั่งอยากพูดอะไร พอฝนปล่อยปุ่มพูด เสียงหนึ่งก็ตอบกลับมา พอคนนั้นพูดจบ อีกคนก็ขอพูดบ้าง ครั้งนี้หมู่บ้านไม่ได้มีแค่ไมค์เดียว","body_en":"Fon sends neither names nor a verdict, only a question: what does the far bank want to say? Fon lets go of the talk button. One voice answers; when it falls quiet, a second asks for a turn. For once the village has more than one microphone.","camera":"ending"},
 "silence":{"th":"คืนที่ปิดไว้","en":"An Unsent Tape","hint_th":"ปิดเครื่องและคืนเทปฉบับเดียวให้ฝน","hint_en":"Power down and return the only copy to Fon.","body_th":"ขิมหยุดถอดเสียงทันทีที่ฝนขอและส่งม้วนต้นฉบับคืน หอกระจายข่าวปิดโดยไม่มีรายชื่อ ส่วนสมุดว่างยังอยู่ที่ร้านป้ามะลิ เผื่อวันหนึ่งเจ้าของเรื่องอยากเปิดมันเอง","body_en":"Khim stops transcribing when Fon asks and returns the only reel. The tower closes without announcing names. Mali keeps a blank ledger at the shop in case the people who lived the story wish to open it themselves.","camera":"ending"}
}

static func choices(language:String, restored_side_count:int, stance:String) -> Array[Dictionary]:
	var ids:=["broadcast","archive","silence"]
	if restored_side_count>=4 and stance=="listen": ids.insert(2,"witness")
	var out:Array[Dictionary]=[]
	for id in ids:
		var r: Dictionary=VERDICT[id]
		out.append({"id":id,"title":r[language],"description":r["hint_"+language]})
	return out

static func allowed(id:String, side_count:int, stance:String) -> bool:
	return VERDICT.has(id) and (id!="witness" or (side_count>=4 and stance=="listen"))

# Play the editorial decision back in the epilogue. Select the artefact most
# relevant to the chosen final act; retain chronologically unordered saves.
const EPILOGUE_EVIDENCE := {
 "market":{"signal":["At the landing a creased note passes from hand to hand: three baskets of ice received at the lower landing after the last bus.","ที่ท่าน้ำ ชาวบ้านส่งกระดาษที่พับจนยับต่อกัน ในนั้นเขียนว่า หลังรถเที่ยวสุดท้ายออก ท่าล่างรับน้ำแข็งสามเข่ง"],"seal":["Mali slips the original ice receipt into her tin. Its folded paper roof is still dry.","ป้ามะลิเก็บใบรับของฉบับจริงลงกล่องเหล็ก ตรงรอยพับเป็นหลังคายังแห้งอยู่"]},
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
	for district:String in EPILOGUE_ORDER[route]:
		var state:Variant=progress.get("recon_"+district,{})
		if typeof(state)!=TYPE_DICTIONARY or String(state.get("district",district))!=district: continue
		var decision:=String(state.get("ending",""))
		if int(state.get("seen",0))==3 and EPILOGUE_EVIDENCE[district].has(decision):
			return String(EPILOGUE_EVIDENCE[district][decision][1 if language=="th" else 0])
	return ""
