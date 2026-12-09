extends RefCounted
## Source of bilingual diegetic text. IDs are save data; labels are not.
const CLUE_IDS := ["ack","far_shore","childhood","kla","father","fon","recordings"]
const REFLECTOR_ORDER := [2,1,3]
const FIFTH_ENDING_ID := "last_reply"
const KLA_FINAL_TH := "พี่ไม่ต้องมาตามผมก็ได้ แค่กลับบ้านให้ถึงก็พอ"
const KLA_FINAL_EN := "You don’t have to come looking for me. Just make it home."

const CLUES := {
	"ack":{
		"scene":"receiver","cue":"switch",
		"prop":["Return monitor","แผงรับเสียงตอบ"],
		"title":["The reply came too fast","เสียงตอบกลับมาเร็วเกินไป"],
		"body":["You tap the test button twice. Both taps come straight back, even with the far-bank cable unplugged. On the flood-night log, someone pencilled in ‘Received.’","ขิมเคาะปุ่มทดสอบสองที เสียงดังกลับมาทันทีทั้งคู่ ทั้งที่สายฝั่งโน้นไม่ได้เสียบ ในสมุดคืนที่น้ำท่วมมีคนเขียนดินสอว่า ‘ได้รับแล้ว’"],
		"subtitle":["[Two dry taps. No breath between them.]","[เสียงก๊อกสองครั้งติดกัน ไม่มีจังหวะหายใจ]"],
		"read":["This is a reply from the box, not from a house.","เสียงตอบมาจากตัวเครื่อง ไม่ได้มาจากบ้านอีกฝั่ง"],
		"listen":["Run the test again","ทดสอบอีกครั้ง"],
		"mark":["Mark the reply unverified","ทำเครื่องหมายว่ายังไม่ยืนยัน"],
	},
	"far_shore":{
		"scene":"ferry_ledger","cue":"clue",
		"prop":["Ferry ledger and token","บัญชีเรือกับเหรียญข้ามฟาก"],
		"title":["Three lamps across the water","ตะเกียงสามดวงอีกฝั่ง"],
		"body":["The last bus had gone when Mali put this brass token on the ledger. The receipt says the lower landing took in three sacks of rice after that bus. There’s a thumbprint where somebody signed for them.","รถเที่ยวสุดท้ายออกไปแล้วตอนป้ามะลิวางเหรียญนี้บนสมุด ใบรับของระบุว่าท่าล่างรับข้าวสารสามกระสอบหลังรถออก ตรงช่องผู้รับมีรอยนิ้วมืออยู่"],
		"subtitle":["[A bell rings across the canal. No loudspeaker follows.]","[ระฆังดังจากอีกฝั่ง ตามด้วยความเงียบจากลำโพง]"],
		"read":["The receipt tells you which landing to check. It doesn’t tell you who made it out.","ใบรับของบอกว่าต้องไปดูที่ท่าไหน แต่ไม่ได้บอกว่าใครออกมาได้บ้าง"],
		"listen":["Match the token to the receipt","เทียบเหรียญกับใบรับของ"],
		"mark":["Mark the lower landing in the ledger","วงชื่อท่าล่างในสมุด"],
	},
	"childhood":{
		"scene":"class_print","cue":"cassette",
		"prop":["Uncropped school print","ภาพหมู่ฉบับเต็ม"],
		"title":["Kla’s way across","ทางข้ามของกล้า"],
		"body":["Kla sketched three numbered reflectors on a slip tucked under the school print. Beside it is the tape he made when he taught Khim their torch game on the bridge.","กล้าวาดแผ่นสะท้อนมีเลขสามแผ่นบนกระดาษเหน็บใต้ภาพหมู่ ข้างกันมีเทปที่เขาอัดตอนสอนขิมเล่นเกมไฟฉายบนสะพาน"],
		"subtitle":["Kla: ‘Two, one, three. Now you try, P’Khim.’","กล้า: ‘สอง หนึ่ง สาม ทีนี้ตาพี่ขิมแล้ว’"],
		"read":["Turn the reflectors in the order Kla calls them: 2 → 1 → 3.","หมุนแผ่นสะท้อนตามที่กล้าบอก: ๒ → ๑ → ๓"],
		"listen":["Play the childhood tape","เปิดเทปสมัยเด็ก"],
		"mark":["Jot the three numbers","จดเลขทั้งสามตัว"],
	},
	"kla":{
		"scene":"boat_hook","cue":"cassette",
		"prop":["Kla’s float","ทุ่นของกล้า"],
		"title":["A voice, not a footprint","เสียงที่เหลือ ไม่ใช่รอยเท้า"],
		"body":["Kla, Khim’s little brother, scratched his name into the float. The search crew fished it out on this hook. Their sheet ends at ‘Missing.’ Finding the float wasn’t finding Kla.","กล้า น้องชายของขิม ขีดชื่อไว้บนทุ่น คนออกตามหาใช้ตะขอนี้เกี่ยวมันขึ้นมา ในใบค้นหายังลงว่า ‘สูญหาย’ เจอทุ่นก็ไม่ได้แปลว่าเจอกล้า"],
		"subtitle":["[Kla starts to speak. A boat engine covers the rest.]","[กล้าเริ่มพูด เสียงเครื่องเรือกลบคำที่เหลือ]"],
		"read":["Keep his place on the list. There’s nothing here to mark him found or gone.","เก็บชื่อกล้าไว้ตามเดิม ยังไม่มีหลักฐานว่าเจอเขาแล้วหรือว่าเขาไม่อยู่แล้ว"],
		"listen":["Listen to the tape logged with it","ฟังเทปที่ลงรายการไว้คู่กัน"],
		"mark":["Keep the status as missing","เก็บสถานะว่ายังสูญหาย"],
	},
	"father":{
		"scene":"operator_toolbox","cue":"clue",
		"prop":["The operator’s toolbox","กล่องเครื่องมือคนเฝ้าเครื่อง"],
		"title":["A correction in pencil","รอยแก้ด้วยดินสอ"],
		"body":["The toolbox lid pins a note in Khim’s father’s handwriting: ‘I put our test loop in the return column. Nobody across the water answered. Leave it blank.’","ฝากล่องทับกระดาษไว้แผ่นหนึ่ง ขิมจำลายมือพ่อได้ ‘พ่อเอาเสียงทดสอบวนกลับมาใส่ช่องตอบรับ ฝั่งโน้นยังไม่มีใครตอบ เว้นช่องนี้ไว้’"],
		"subtitle":["[Paper catches on a nail. The reverse is folded in.]","[กระดาษเกี่ยวหัวตะปู ด้านหลังถูกพับซ่อนไว้]"],
		"read":["Keep the original beside his correction. The record should show both.","เก็บหน้าที่ลงครั้งแรกไว้คู่กับหน้าที่พ่อแก้ จะได้เห็นทั้งสองฉบับ"],
		"listen":["Unfold the correction","คลี่กระดาษที่พ่อเขียนแก้"],
		"mark":["Keep the correction with the log","เก็บคำแก้ไว้คู่สมุด"],
	},
	"fon":{
		"scene":"paired_tapes","cue":"cassette",
		"prop":["Two cases, two labels","กล่องเทปสองกล่อง สองป้าย"],
		"title":["What Fon left out","ส่วนที่ฝนแยกไว้"],
		"body":["One case reads ROUTE WARNING. The other simply says KHIM. Fon separated the family recording before she repaired the splice.","กล่องหนึ่งเขียนว่า ‘คำเตือนเส้นทาง’ อีกกล่องมีเพียงชื่อ ‘ขิม’ ฝนแยกเทปของครอบครัวขิมไว้ก่อนซ่อมรอยต่อ"],
		"subtitle":["Fon: ‘This one’s for you to hear. That’s not the same as putting it on the radio.’","ฝน: ‘ม้วนนี้ให้ขิมฟัง ไม่ได้แปลว่าเอาไปออกหอได้’"],
		"read":["Share a route if you have to. The family voice stays off the channel.","ถ้าต้องบอกทางก็บอกเฉพาะทาง เสียงของครอบครัวไม่ต้องออกอากาศ"],
		"listen":["Hear what Fon agreed to","ฟังว่าฝนยอมให้ทำอะไร"],
		"mark":["Label the cases separately","ติดป้ายแยกให้สองกล่อง"],
	},
	"recordings":{
		"scene":"archive_tray","cue":"cassette",
		"prop":["The archive tray","ถาดจัดเก็บเอกสาร"],
		"title":["The tape that isn’t for the village","เทปที่ไม่ได้อัดให้ทั้งหมู่บ้าน"],
		"body":["The archive tray has separate spaces for the road warning and the family tape. Only one has a public label. Khim can listen at the desk, or stop the reel and take it home.","ถาดแยกช่องใส่เทปคำเตือนกับเทปครอบครัว ป้าย ‘เปิดให้ฟัง’ มีแค่ช่องเดียว ขิมจะฟังที่โต๊ะ หรือหยุดเทปแล้วเก็บกลับบ้านก็ได้"],
		"subtitle":["[The deck turns. The tower speaker is disconnected.]","[เทปหมุนอยู่ แต่ถอดสายลำโพงหอไว้แล้ว]"],
		"read":["The village needs the road warning. It doesn’t need Kla’s last sentence.","หมู่บ้านต้องรู้ว่าใช้ถนนไหน ไม่จำเป็นต้องได้ยินประโยคสุดท้ายของกล้า"],
		"listen":["Listen on headphones","ฟังผ่านหูฟัง"],
		"mark":["Keep only the public route","เก็บเฉพาะคำเตือนเส้นทาง"],
		"seal":["Stop the tape and take it home","หยุดเทปแล้วเก็บกลับบ้าน"],
	},
}

const FIFTH := {
	"title":["The Last Reply","คำตอบสุดท้าย"],
	"description":["Send the road warning. Leave Kla’s voice in the family tape.","ส่งคำเตือนเส้นทาง เก็บเสียงกล้าไว้ในเทปของครอบครัว"],
	"body":["The other bank repeats the high-road warning before Khim switches off the speaker. At home, Khim sets Kla’s tape beside the porch lamp. Kla is still missing. The light stays on.","ฝั่งโน้นทวนคำเตือนให้ใช้ถนนเส้นบน ก่อนขิมจะปิดลำโพง พอกลับถึงบ้าน ขิมวางเทปของกล้าไว้ข้างโคมหน้าชาน กล้ายังสูญหาย ไฟยังเปิดรออยู่"],
	"subtitle":[KLA_FINAL_EN,KLA_FINAL_TH],
	"speaker":["Kla","กล้า"],
}

static func _text(pair:Array, lang:String) -> String:
	return String(pair[1 if lang=="th" else 0])

static func clue(id:String, lang:String) -> Dictionary:
	if not CLUES.has(id): return {}
	var row:Dictionary=CLUES[id]
	var out:Dictionary={"id":id,"choices":[],"scene":row.scene,"cue":row.cue}
	for key:String in ["prop","title","body","subtitle","read"]:
		out[key]=_text(row[key],lang)
	out["description"]=out.body
	for action:String in ["listen","mark","seal","rush"]:
		var label:Variant=row.get(action)
		if action=="rush": label=["Leave it for now","ไว้ค่อยกลับมาดู"]
		if label is Array:
			out.choices.append({"id":action,"title":_text(label,lang)})
	if id=="childhood": out["reflector_order"]=REFLECTOR_ORDER.duplicate()
	return out

static func ending(lang:String) -> Dictionary:
	var out:Dictionary={"id":FIFTH_ENDING_ID}
	for key:String in ["title","description","body","subtitle","speaker"]:
		out[key]=_text(FIFTH[key],lang)
	out["kla_final"]=out.subtitle
	return out
