extends RefCounted
## M05: these records establish a sequence, not a passenger manifest or a culprit.

static func options(th: bool) -> Array:
	return [
		["boat_rescue", "เรือโดยสารพาคนที่เหลือออกไปหมด" if th else "A passenger boat took everyone else to safety"],
		["received_after", "ท่าล่างรับข้าวหลังรถเที่ยวสุดท้ายออก" if th else "The lower pier received rice after the last truck left"],
		["same_person", "คนขับรถเป็นคนเซ็นรับข้าว" if th else "The truck driver signed for the rice"],
	]

static func retry(th: bool) -> String:
	return "ขิม: ลองเทียบเวลาในใบรับข้าวกับเวลาที่รถออกสิ" if th else "Khim: Look at the receipt. How does its time compare with the truck’s departure?"

static func decision(th: bool) -> String:
	return "อ้อม: รถออกไปแล้ว แต่ท่าล่างยังรับข้าวอยู่ ชื่อคนรับก็อ่านไม่ออก… ต้น จะบอกคนอื่นแค่ไหนดี?" if th else "Aom: The truck was gone, but the lower pier still took delivery. I can't read the name. How much do we tell people, Ton?"

static func recapitulation(th: bool, copied: bool) -> String:
	if copied:
		return "ต้นเก็บสำเนาที่ปิดชื่อไว้ มะลิเก็บต้นฉบับ เวลาบนใบรับข้าวยังอ่านได้" if th else "Ton keeps a copy with the names covered. Mali keeps the original. The time on the rice receipt is still legible."
	return "ต้นประกาศเวลาที่ท่าล่างรับข้าว ไม่เอ่ยชื่อใคร มะลิพับบัญชีเก็บ ไม่ให้ยืมอีก" if th else "Ton broadcasts the time the lower pier received the rice, without naming anyone. Mali shuts the ledger. She won’t lend it again."
