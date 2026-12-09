extends RefCounted
## Story text for the Monsoon expedition. All characters, buildings and records
## are fictional. The English and Thai describe the same public clues.
const ORDER := ["market", "school", "pump", "tower", "finale"]
const LOCATIONS := {
	"market": {
		"title": "The last rrice boat", "title_th": "เรือขนข้าวเที่ยวสุดท้าย",
		"objective": "Read Mali’s rice ledger and recover the ferry token.", "objective_th": "อ่านบัญชีข้าวของป้ามะลิและเก็บเหรียญเรือข้ามฟาก",
		"line": "Mali: Rice sacks went uphill. The rice boat went the other way. I still have the receipt.",
		"line_th": "ป้ามะลิ: กระสอบข้าวขึ้นฝั่ง แต่เรือขนข้าวล่องสวนไป ป้ายังเก็บใบรับของไว้",
		"reveal": "Three baskets reached the far bank after the last bus. Someone was still home.",
		"reveal_th": "ข้าวสารสามกระสอบไปถึงอีกฝั่งหลังรถเที่ยวสุดท้ายออก ที่นั่นยังมีคนอยู่",
		"item": "Brass ferry token", "item_th": "เหรียญเรือทองเหลือง",
		"detail": "The last invoice is damp at the edge. Someone folded it into a little roof to keep the thumbprint dry.",
		"detail_th": "ขอบใบรับของเปียก แต่ตรงรอยนิ้วมือแห้งสนิท มีคนพับกระดาษเป็นหลังคาเล็ก ๆ กันฝนให้มัน"
	},
	"school": {
		"title": "Beyond the white border", "title_th": "นอกขอบรูปสีขาว",
		"objective": "Find the uncropped class negative.", "objective_th": "ตามหาฟิล์มเนกาทีฟภาพหมู่ฉบับเต็ม",
		"line": "Yaem: We printed it small for the school wall. The river didn’t stop at the edge of the paper.",
		"line_th": "ครูแย้ม: ตอนนั้นครูตัดรูปให้พอดีกรอบติดผนังโรงเรียน แต่แม่น้ำไม่ได้หยุดตรงขอบกระดาษนะ",
		"reveal": "Beyond the familiar print are three stilt houses. The loudspeaker points away from them.",
		"reveal_th": "นอกกรอบภาพมีบ้านใต้ถุนสูงสามหลัง ลำโพงหันไปอีกทาง",
		"item": "Uncut negative", "item_th": "ฟิล์มภาพหมู่ฉบับเต็ม",
		"detail": "On the reverse, a child has drawn a fourth house in pencil. The child signed it ‘Fon, age nine’.",
		"detail_th": "ด้านหลังมีรูปบ้านหลังที่สี่วาดด้วยดินสอ ใต้ภาพเขียนว่า ‘ฝน อายุ ๙ ขวบ’"
	},
	"pump": {
		"title": "The mute channel", "title_th": "ช่องที่เงียบไป",
		"objective": "Recover the pump station’s relay log.", "objective_th": "เก็บสมุดบันทึกรีเลย์จากสถานีสูบน้ำ",
		"line": "Rit: A tick means the switch was thrown. It doesn’t mean the last house heard us.",
		"line_th": "ลุงฤทธิ์: รอยติ๊กนี่แปลว่ามีคนสับสวิตช์ ไม่ได้แปลว่าบ้านท้ายซอยได้ยิน",
		"reveal": "The near bank answered twice. There is no far-bank reply in the log.",
		"reveal_th": "ฝั่งนี้ตอบกลับสองครั้ง ส่วนช่องตอบรับของฝั่งโน้นยังว่าง",
		"item": "Relay slip", "item_th": "ใบบันทึกรีเลย์",
		"detail": "One operator had written ‘ask again’. A coffee ring preserved the words beneath an ink smear.",
		"detail_th": "ใต้ปื้นหมึกยังอ่านคำว่า ‘ถามอีกครั้ง’ ได้จาง ๆ ตรงที่ก้นแก้วกาแฟเคยทับไว้"
	},
	"tower": {
		"title": "A voice on the stairs", "title_th": "เสียงที่บันไดหอ",
		"objective": "Recover Fon’s route message at the tower.", "objective_th": "ตามหาข้อความบอกทางของฝนที่หอกระจายข่าว",
		"line": "Fon: Don’t come back… by the lower pier. Khim, can you hear the rest now?",
		"line_th": "ฝน: อย่ากลับมา… ทางท่าน้ำล่างนะ ขิม คราวนี้ได้ยินจบประโยคไหม",
		"reveal": "Fon is upstairs, waiting for a route check. Her mother’s private recording is not part of the warning.",
		"reveal_th": "ฝนรอฟังว่าถนนเส้นไหนยังผ่านได้อยู่ชั้นบน เทปส่วนตัวของแม่ไม่ใช่ส่วนหนึ่งของประกาศ",
		"item": "Spliced cassette", "item_th": "ตลับเทปที่ต่อรอยขาดแล้ว",
		"detail": "Two taps on the mic, then one. It is how Fon used to knock on your bedroom shutter.",
		"detail_th": "เสียงเคาะไมค์สองที เว้นจังหวะ แล้วเคาะอีกที เหมือนตอนฝนมาเคาะบานเกล็ดห้องนอนของขิม"
	},
	"finale": {
		"title": "The last house answers", "title_th": "คำตอบจากบ้านหลังสุดท้าย",
		"objective": "Cut through the tower echo and relay the high-road warning.", "objective_th": "สลายเสียงสะท้อนหน้าหอแล้วส่งคำเตือนให้ใช้ถนนเส้นบน",
		"line": "Khim: Forget the needle on the meter. Which road did you hear me say?",
		"line_th": "ขิม: ไม่ต้องดูเข็มหน้าปัดนะ ทวนให้ฟังหน่อยว่าเมื่อกี้บอกให้ไปทางไหน",
		"reveal": "‘The high road.’ Three words come back across the water. This time someone listened for the answer.",
		"reveal_th": "‘ทางเส้นบน’ เสียงตอบลอยข้ามน้ำมา คราวนี้มีคนหยุดรอฟังคำตอบจริง ๆ",
		"item": "Confirmed reply", "item_th": "เสียงตอบรับจากปลายสาย",
		"detail": "The archive may keep the route and the reply. The personal tape stays with its owner.",
		"detail_th": "เก็บเส้นทางกับคำตอบไว้ในหอจดหมายเหตุได้ ส่วนเทปส่วนตัวให้เจ้าของเก็บไว้เอง"
	}
}
