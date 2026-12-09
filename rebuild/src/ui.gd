extends CanvasLayer
signal selected(code:String)
signal interact
var th := true
var root := Control.new()
var hud := MarginContainer.new()
var quest := Label.new()
var prompt := Button.new()
var caption := Label.new()
var chapter := Label.new()
var frame := CenterContainer.new()
var panel := PanelContainer.new()
var stack := VBoxContainer.new()
var dim := ColorRect.new()
var eyebrow := Label.new()
var title := Label.new()
var body := Label.new()
var buttons := VBoxContainer.new()
var dot := Label.new()
var caption_age := 0.0
var modal := false
var active_style := ""

func _ready():
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var theme := Theme.new()
	theme.default_font = load("res://assets/fonts/Waree.ttf")
	theme.default_font_size=19
	root.theme=theme
	root.add_child(hud)
	hud.mouse_filter=Control.MOUSE_FILTER_IGNORE
	hud.position=Vector2(26,18)
	var col:=VBoxContainer.new()
	hud.add_child(col)
	col.add_child(chapter)
	col.add_child(quest)
	label_style(chapter,14,Color("#d7ad79"))
	label_style(quest,19,Color("#f3eddf"))
	root.add_child(dot)
	dot.text="·"
	dot.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	label_style(dot,24,Color.WHITE)
	root.add_child(prompt)
	prompt.focus_mode=Control.FOCUS_NONE
	prompt.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	prompt.offset_left=-205; prompt.offset_right=205; prompt.offset_top=-84; prompt.offset_bottom=-30
	button_style(prompt,false)
	prompt.pressed.connect(func(): interact.emit())
	root.add_child(caption)
	caption.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	caption.offset_left=28; caption.offset_right=-28; caption.offset_top=-169; caption.offset_bottom=-88
	caption.vertical_alignment=VERTICAL_ALIGNMENT_BOTTOM
	caption.grow_vertical=Control.GROW_DIRECTION_BEGIN
	caption.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	caption.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	label_style(caption,21,Color.WHITE)
	root.add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color=Color(0.045,0.065,0.062,0.49)
	root.add_child(frame)
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	frame.add_child(panel)
	panel.add_theme_stylebox_override("panel",paper_style(Color("#192a29"),true))
	panel.add_child(stack)
	stack.add_theme_constant_override("separation",11)
	stack.add_child(eyebrow); stack.add_child(title); stack.add_child(body); stack.add_child(buttons)
	label_style(eyebrow,15,Color("#dbb58a")); label_style(title,29,Color("#fff3d9")); label_style(body,19,Color("#deded0"))
	for lab in [eyebrow,title,body]:
		lab.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	buttons.add_theme_constant_override("separation",5)
	get_viewport().size_changed.connect(layout_active)
	fit(); clear_modal()

func fit():
	var area:=root.get_viewport_rect().size
	stack.custom_minimum_size.x=minf(620.0,maxf(232.0,area.x-86.0))
	quest.custom_minimum_size.x=minf(720.0,maxf(200.0,area.x-58.0))
	quest.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART

func label_style(l:Label,n:int,c:Color):
	l.mouse_filter=Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size",n)
	l.add_theme_color_override("font_color",c)
	l.add_theme_color_override("font_shadow_color",Color(0.028,0.046,0.04,0.93))
	l.add_theme_constant_override("shadow_offset_y",2)

func paper_style(c:Color,large:bool)->StyleBoxFlat:
	var b:=StyleBoxFlat.new()
	b.bg_color=c
	b.border_color=Color("#ba9065" if large else "#667575")
	b.border_width_left=4 if large else 2
	b.content_margin_left=24 if large else 13
	b.content_margin_right=24 if large else 13
	b.content_margin_top=18 if large else 6
	b.content_margin_bottom=18 if large else 6
	return b

func button_style(b:Button,align_left:bool):
	b.alignment=HORIZONTAL_ALIGNMENT_LEFT if align_left else HORIZONTAL_ALIGNMENT_CENTER
	b.add_theme_stylebox_override("normal",paper_style(Color("#30413e"),false))
	b.add_theme_stylebox_override("hover",paper_style(Color("#51604f"),false))
	b.add_theme_stylebox_override("pressed",paper_style(Color("#605545"),false))
	b.add_theme_font_size_override("font_size",17)
	b.custom_minimum_size.y=44
	b.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	b.add_theme_color_override("font_color",Color("#fff6dc"))
	b.add_theme_color_override("font_hover_color",Color.WHITE)

func pair(a:String,b:String)->String: return str(WRAPPED_TH.get(a,a)) if th else b

func show_sheet(kicker:String,heading:String,copy:String,opts:Array):
	modal=true
	dim.show();frame.show();hud.hide();prompt.hide();dot.hide();caption.hide()
	eyebrow.text=kicker;title.text=heading;body.text=copy
	while buttons.get_child_count()>0:
		var old:=buttons.get_child(0)
		buttons.remove_child(old)
		old.queue_free()
	for opt in opts:
		var b:=Button.new()
		b.text=opt[1];button_style(b,true)
		buttons.add_child(b)
		b.pressed.connect(func(): selected.emit(opt[0]))
	if buttons.get_child_count()>0: buttons.get_child(0).grab_focus()

func clear_modal():
	modal=false
	dim.hide(); frame.hide(); hud.show(); dot.show(); prompt.hide()
	if caption_age>0: caption.show()

func say(line:String):
	caption.text=line
	caption_age=5.0
	caption.visible=not modal

func _process(dt):
	if modal:return
	caption_age-=dt
	if caption_age<=0: caption.hide()

func layout_active():
	if active_style!="":visual_mode(active_style)
	else:fit()

func visual_mode(id:String):
	active_style=id
	var small:=root.get_viewport_rect().size.y<550
	stack.add_theme_constant_override("separation",4 if small else 11)
	title.add_theme_font_size_override("font_size",22 if small else 29)
	body.add_theme_font_size_override("font_size",17 if small else 19)
	var doc:=id in ["ledger","notice","crate","compare"]
	var sheet_color:Color={"ledger":Color("#e4d5af"),"notice":Color("#cfdbcf"),"crate":Color("#dfc3a2"),"compare":Color("#d7cdb4")}.get(id,Color("#192a29"))
	panel.add_theme_stylebox_override("panel",paper_style(sheet_color,true))
	for l in [title,body,eyebrow]:
		l.add_theme_color_override("font_shadow_color",Color.TRANSPARENT if doc else Color("#14211e"))
	eyebrow.add_theme_color_override("font_color",Color("#704630") if doc else Color("#dbb58a"))
	title.add_theme_color_override("font_color",Color("#192d2a") if doc else Color("#fff3d9"))
	body.add_theme_color_override("font_color",Color("#28332b") if doc else Color("#deded0"))
	dim.color=Color(0.045,0.065,0.062,0.16 if id!="pause" else 0.38)
	# Leave the actor / physical prop visible on larger screens; keep mobile centered.
	if root.size.x>=1000 and id!="pause":
		var right:=id!="cover" and id!="done"
		frame.offset_left=340.0 if right else 0.0
		frame.offset_right=0.0 if right else -350.0
		stack.custom_minimum_size.x=minf(525.0,root.size.x-530.0)
	else:
		frame.offset_left=0;frame.offset_right=0;fit()
	if small:
		for b in buttons.get_children():b.custom_minimum_size.y=40

# GENERATED THAI WORD BOUNDARIES (tests/segment_thai.cjs)
const WRAPPED_TH := {
	"บานเลื่อนหน้าตลาด":"บาน\u200bเลื่อน\u200bหน้า\u200bตลาด",
	"ป้ามะลิ":"ป้า\u200bมะลิ",
	"สมุดรับของ":"สมุด\u200bรับ\u200bของ",
	"ประกาศท่าเรือ":"ประกาศ\u200bท่าเรือ",
	"ใบรับข้าว":"ใบรับ\u200bข้าว",
	"เงาที่ท่าน้ำ":"เงา\u200bที่\u200bท่าน้ำ",
	"เรือที่นัดไว้":"เรือ\u200bที่\u200bนัด\u200bไว้",
	"คลองตาล    /    ตุลาคม ๒๕๔๗":"คลอง\u200bตาล    /    ตุลาคม ๒๕๔๗",
	"เปิดบานไม้เข้าตลาด":"เปิด\u200bบาน\u200bไม้\u200bเข้า\u200bตลาด",
	"หาร้านของชำ คุยกับป้ามะลิ":"หา\u200bร้าน\u200bของชำ คุย\u200bกับ\u200bป้า\u200bมะลิ",
	"ตรวจสมุด ประกาศ และใบรับข้าว":"ตรวจ\u200bสมุด ประกาศ และ\u200bใบรับ\u200bข้าว",
	"กลับไปเทียบหลักฐานกับป้ามะลิ":"กลับ\u200bไป\u200bเทียบ\u200bหลัก\u200bฐาน\u200bกับ\u200bป้า\u200bมะลิ",
	"ตามเสียงไปหาเงาที่ท่าน้ำ":"ตาม\u200bเสียง\u200bไป\u200bหา\u200bเงา\u200bที่\u200bท่าน้ำ",
	"กลับไปรวมทีมที่เรือ":"กลับ\u200bไป\u200bรวม\u200bทีม\u200bที่\u200bเรือ",
	"บ้านคลองตาล  /  ตุลาคม ๒๕๔๗":"บ้าน\u200bคลอง\u200bตาล  /  ตุลาคม ๒๕๔๗",
	"เที่ยวสุดท้ายที่ไม่ได้กลับ":"เที่ยว\u200bสุดท้าย\u200bที่\u200bไม่\u200bได้\u200bกลับ",
	"ปีที่แล้ว ทางการบอกว่าคนท้ายคุ้งขึ้นรถเที่ยวสุดท้ายหมดแล้ว คืนนี้มีเสียงคนขอให้เซ็นรับของ ดังมาจากท่าน้ำที่ไม่มีใครอยู่":"ปี\u200bที่\u200bแล้ว ทางการ\u200bบอก\u200bว่า\u200bคน\u200bท้าย\u200bคุ้ง\u200bขึ้น\u200bรถ\u200bเที่ยว\u200bสุดท้าย\u200bหมด\u200bแล้ว คืน\u200bนี้\u200bมี\u200bเสียง\u200bคน\u200bขอ\u200bให้\u200bเซ็น\u200bรับ\u200bของ ดัง\u200bมา\u200bจาก\u200bท่าน้ำ\u200bที่\u200bไม่มี\u200bใคร\u200bอยู่",
	"เข้าเล่นเป็นต้น":"เข้า\u200bเล่น\u200bเป็นต้น",
	"ภาษาไทย":"ภาษา\u200bไทย",
	"พักที่ชายคา":"พัก\u200bที่\u200bชายคา",
	"เดิน WASD / ลูกศร · เมาส์มอง · E สำรวจ · Esc พัก   |   จอสัมผัส: ลากซ้ายเดิน ลากขวามอง":"เดิน WASD / ลูก\u200bศร · เมาส์\u200bมอง · E สำรวจ · Esc พัก   |   จอ\u200bสัมผัส: ลาก\u200bซ้าย\u200bเดิน ลาก\u200bขวา\u200bมอง",
	"เล่นต่อ":"เล่น\u200bต่อ",
	"เริ่มบทใหม่":"เริ่ม\u200bบท\u200bใหม่",
	"ชายบานเหล็กติดพื้น เอกยกบานค้างไว้ แสงจากร้านของชำลอดออกมาตามร่อง":"ชาย\u200bบาน\u200bเหล็ก\u200bติด\u200bพื้น เอก\u200bยก\u200bบาน\u200bค้าง\u200bไว้ แสง\u200bจาก\u200bร้าน\u200bของชำ\u200bลอด\u200bออก\u200bมา\u200bตาม\u200bร่อง",
	"ดึงสลักขณะเอกยกบาน":"ดึงส\u200bลักขณะ\u200bเอก\u200bยก\u200bบาน",
	"ถอยออกมา":"ถอย\u200bออก\u200bมา",
	"มะลิ  /  ร้านของชำ":"มะลิ  /  ร้าน\u200bของชำ",
	"“ป้าไม่อยากให้เอ็งอ่านบัญชีเล่มนี้ต่อหน้าคนทั้งตลาด … เพราะมีชื่อคนที่ยังหายใจอยู่”":"“ป้า\u200bไม่\u200bอยาก\u200bให้\u200bเอ็ง\u200bอ่าน\u200bบัญชี\u200bเล่ม\u200bนี้\u200bต่อ\u200bหน้า\u200bคน\u200bทั้ง\u200bตลาด … เพราะ\u200bมีชื่อ\u200bคน\u200bที่\u200bยัง\u200bหายใจ\u200bอยู่”",
	"ถามเรื่องเรือที่ยังออกหลังน้ำมา":"ถาม\u200bเรื่อง\u200bเรือ\u200bที่\u200bยัง\u200bออก\u200bหลัง\u200bน้ำ\u200bมา",
	"ไว้ค่อยคุย":"ไว้\u200bค่อย\u200bคุย",
	"เรือข้าวของป้า":"เรือ\u200bข้าว\u200bของ\u200bป้า",
	"“เรือโดยสารหยุด แต่เรือขนข้าวของป้าไม่ได้หยุด” มะลิดันบัญชีมาให้ บอกให้เทียบกับประกาศที่เสากับใบรับบนกระสอบริมน้ำ":"“เรือ\u200bโดยสาร\u200bหยุด แต่\u200bเรือ\u200bขน\u200bข้าว\u200bของ\u200bป้า\u200bไม่\u200bได้\u200bหยุด” มะลิ\u200bดัน\u200bบัญชี\u200bมา\u200bให้ บอก\u200bให้\u200bเทียบ\u200bกับ\u200bประกาศ\u200bที่\u200bเสา\u200bกับ\u200bใบรับ\u200bบน\u200bกระสอบ\u200bริม\u200bน้ำ",
	"รับปากว่าจะตรวจเอกสารเอง":"รับปาก\u200bว่า\u200bจะ\u200bตรวจ\u200bเอกสาร\u200bเอง",
	"เอกสารตัวจริง   /   คืนอพยพ ๒๕๔๖":"เอกสาร\u200bตัว\u200bจริง   /   คืน\u200bอพยพ ๒๕๔๖",
	"ท่าตลาด  ๑๘.๑๐ น.\nรถเที่ยวสุดท้ายออกแล้ว · ช่องนับคน: ไม่ได้ลงยอด\nกระดาษคนละหมึกเย็บทับ: “อพยพครบ”":"ท่า\u200bตลาด  ๑๘.๑๐ น.\nรถ\u200bเที่ยว\u200bสุดท้าย\u200bออก\u200bแล้ว · ช่อง\u200bนับ\u200bคน: ไม่\u200bได้\u200bลง\u200bยอด\nกระดาษ\u200bคนละ\u200bหมึก\u200bเย็บ\u200bทับ: “อพยพ\u200bครบ”",
	"ขีดเส้นใต้: รถออก ไม่ได้ระบุจำนวนคน":"ขีด\u200bเส้น\u200bใต้: รถ\u200bออก ไม่\u200bได้\u200bระบุ\u200bจำนวน\u200bคน",
	"สรุป: ทุกคนขึ้นรถแล้ว":"สรุป: ทุก\u200bคน\u200bขึ้น\u200bรถ\u200bแล้ว",
	"ติดประกาศ  ๑๗.๓๐ น.\nงดเดินเรือโดยสารที่ท่าบน จนกว่าระดับน้ำจะลด\nนายท่า · หมึกสีน้ำเงิน":"ติด\u200bประกาศ  ๑๗.๓๐ น.\nงด\u200bเดิน\u200bเรือ\u200bโดยสาร\u200bที่\u200bท่า\u200bบน จนกว่า\u200bระดับ\u200bน้ำ\u200bจะ\u200bลด\nนายท่า · หมึก\u200bสีน้ำเงิน",
	"ขีดเส้นใต้: เรือทุกลำหยุด":"ขีด\u200bเส้น\u200bใต้: เรือ\u200bทุก\u200bลำ\u200bหยุด",
	"ขีดเส้นใต้: เฉพาะเรือโดยสารท่าบน":"ขีด\u200bเส้น\u200bใต้: เฉพาะ\u200bเรือ\u200bโดยสาร\u200bท่า\u200bบน",
	"สำเนาใบรับสินค้า  ๑๙.๒๕ น.\nข้าวสาร ๓ กระสอบ · ท่าล่าง · มีตรารับเปียกฝน\nชื่อผู้รับอ่านไม่ออก":"สำเนา\u200bใบรับ\u200bสินค้า  ๑๙.๒๕ น.\nข้าวสาร ๓ กระสอบ · ท่า\u200bล่าง · มี\u200bตรา\u200bรับ\u200bเปียก\u200bฝน\nชื่อ\u200bผู้รับ\u200bอ่าน\u200bไม่\u200bออก",
	"วงตรารับข้าวที่ท่าล่าง":"วง\u200bตรา\u200bรับ\u200bข้าว\u200bที่\u200bท่า\u200bล่าง",
	"จดว่าไม่มีใครมารับข้าว":"จด\u200bว่า\u200bไม่มี\u200bใคร\u200bมา\u200bรับ\u200bข้าว",
	"วางเอกสาร":"วาง\u200bเอกสาร",
	"ที่โต๊ะป้ามะลิ    /    เรียงเวลา":"ที่\u200bโต๊ะ\u200bป้า\u200bมะลิ    /    เรียง\u200bเวลา",
	"สามใบนี้บอกอะไรได้จริง?":"สาม\u200bใบ\u200bนี้\u200bบอก\u200bอะไร\u200bได้\u200bจริง?",
	"๑๗.๓๐ ท่าบนงดเรือโดยสาร  •  ๑๘.๑๐ รถเที่ยวสุดท้ายออก  •  ๑๙.๒๕ ท่าล่างรับข้าว":"๑๗.๓๐ ท่า\u200bบน\u200bงด\u200bเรือ\u200bโดยสาร  •  ๑๘.๑๐ รถ\u200bเที่ยว\u200bสุดท้าย\u200bออก  •  ๑๙.๒๕ ท่า\u200bล่าง\u200bรับ\u200bข้าว",
	"เรือโดยสารพาคนที่เหลือออกไปหมด":"เรือ\u200bโดยสาร\u200bพา\u200bคน\u200bที่\u200bเหลือ\u200bออก\u200bไป\u200bหมด",
	"ยังมีคนรับข้าว หลังรายงานว่าอพยพครบ":"ยัง\u200bมี\u200bคน\u200bรับ\u200bข้าว หลัง\u200bรายงาน\u200bว่า\u200bอพยพ\u200bครบ",
	"ชื่อคนเซ็นรับคือคนขับรถ":"ชื่อ\u200bคน\u200bเซ็น\u200bรับ\u200bคือ\u200bคน\u200bขับ\u200bรถ",
	"บัญชีนี้เป็นของใคร?":"บัญชี\u200bนี้\u200bเป็น\u200bของ\u200bใคร?",
	"อ้อม: “คนบ้านกูยังอยู่กันตอนนั้น... พวกมึงเขียนว่าอพยพหมดได้ไง”\nมะลิมองไปที่ลายมือผู้รับ ต้นตัดสินใจว่าจะเก็บหรือเปิดหลักฐานอย่างไร":"อ้อม: “คน\u200bบ้าน\u200bกู\u200bยัง\u200bอยู่\u200bกัน\u200bตอน\u200bนั้น... พวก\u200bมึง\u200bเขียน\u200bว่า\u200bอพยพ\u200bหมด\u200bได้\u200bไง”\nมะลิ\u200bมอง\u200bไป\u200bที่\u200bลายมือ\u200bผู้รับ ต้น\u200bตัดสิน\u200bใจ\u200bว่า\u200bจะ\u200bเก็บ\u200bหรือ\u200bเปิด\u200bหลัก\u200bฐาน\u200bอย่างไร",
	"ทำสำเนา ปิดชื่อ เก็บพยานไว้กับป้า":"ทำ\u200bสำเนา ปิด\u200bชื่อ เก็บ\u200bพยาน\u200bไว้\u200bกับ\u200bป้า",
	"นำรายการไปประกาศ แต่ไม่อ่านชื่อออกอากาศ":"นำ\u200bรายการ\u200bไป\u200bประกาศ แต่\u200bไม่\u200bอ่าน\u200bชื่อ\u200bออก\u200bอากาศ",
	"เสียงจากท่าล่าง":"เสียง\u200bจาก\u200bท่า\u200bล่าง",
	"เสียงเคาะแบ่งเป็นสามกลุ่ม ฟังหรือดูขีดสัญญาณบนเครื่องอัด แล้วกดจำนวนครั้งทีละกลุ่ม":"เสียง\u200bเคาะ\u200bแบ่ง\u200bเป็น\u200bสาม\u200bกลุ่ม ฟัง\u200bหรือ\u200bดู\u200bขีด\u200bสัญญาณ\u200bบน\u200bเครื่อง\u200bอัด แล้ว\u200bกด\u200bจำนวน\u200bครั้ง\u200bที\u200bละ\u200bกลุ่ม",
	"I     หนึ่งครั้ง":"I     หนึ่ง\u200bครั้ง",
	"II    สองครั้ง":"II    สอง\u200bครั้ง",
	"III   สามครั้ง":"III   สาม\u200bครั้ง",
	"ลดเครื่องอัดเสียง":"ลด\u200bเครื่อง\u200bอัด\u200bเสียง",
	"จบบททดลอง    /    คลองตาล":"จบ\u200bบท\u200bทดลอง    /    คลอง\u200bตาล",
	"สำเนาที่ไม่มีชื่อ":"สำเนา\u200bที่\u200bไม่มี\u200bชื่อ",
	"ข่าวจากท่าล่าง":"ข่าว\u200bจาก\u200bท่า\u200bล่าง",
	"มะลิเก็บต้นฉบับไว้ คืนนี้ไม่มีชื่อใครออกจากร้าน แต่เวลาบนใบรับข้าวจะไม่หายไปอีก":"มะลิ\u200bเก็บ\u200bต้นฉบับ\u200bไว้ คืน\u200bนี้\u200bไม่มี\u200bชื่อ\u200bใคร\u200bออก\u200bจาก\u200bร้าน แต่\u200bเวลา\u200bบน\u200bใบรับ\u200bข้าว\u200bจะ\u200bไม่\u200bหาย\u200bไป\u200bอีก",
	"ชาวตลาดรวมตัวกันฟังเวลารับของจากต้น มะลิพับบัญชีเก็บเองและไม่ยอมให้ต้นยืมอีก":"ชาว\u200bตลาด\u200bรวม\u200bตัว\u200bกัน\u200bฟัง\u200bเวลา\u200bรับ\u200bของ\u200bจาก\u200bต้น มะลิ\u200bพับ\u200bบัญชี\u200bเก็บ\u200bเอง\u200bและ\u200bไม่\u200bยอม\u200bให้\u200bต้น\u200bยืม\u200bอีก",
	"เล่นใหม่ ลองอีกทาง":"เล่น\u200bใหม่ ลอง\u200bอีก\u200bทาง",
	"WASD เดิน · เมาส์มอง · E สำรวจ   |   มือถือ: ลากซ้ายเดิน ลากขวามอง":"WASD เดิน · เมาส์\u200bมอง · E สำรวจ   |   มือ\u200bถือ: ลาก\u200bซ้าย\u200bเดิน ลาก\u200bขวา\u200bมอง",
	"เอก: ไปเลยต้น เดี๋ยวทางนี้กูจัดการเอง":"เอก: ไป\u200bเลย\u200bต้น เดี๋ยว\u200bทาง\u200bนี้\u200bกู\u200bจัดการ\u200bเอง",
	"ขิม: รถออกไปแล้วจริง แต่ไม่มีใครจดว่าคนขึ้นรถกี่คน อย่าเพิ่งเชื่อกระดาษที่เย็บทับเลยนะต้น":"ขิม: รถ\u200bออก\u200bไป\u200bแล้ว\u200bจริง แต่\u200bไม่มี\u200bใคร\u200bจด\u200bว่า\u200bคน\u200bขึ้น\u200bรถ\u200bกี่\u200bคน อย่า\u200bเพิ่ง\u200bเชื่อ\u200bกระดาษ\u200bที่\u200bเย็บ\u200bทับ\u200bเลย\u200bนะ\u200bต้น",
	"เอก: เขางดเรือโดยสารที่ท่าบน ไม่ได้สั่งปิดท่าล่างเสียหน่อย":"เอก: เขา\u200bงด\u200bเรือ\u200bโดยสาร\u200bที่\u200bท่า\u200bบน ไม่\u200bได้\u200bสั่ง\u200bปิด\u200bท่า\u200bล่าง\u200bเสีย\u200bหน่อย",
	"อ้อม: ตรารับยังอยู่ แต่น้ำลบชื่อคนเซ็นไปแล้ว":"อ้อม: ตรา\u200bรับ\u200bยัง\u200bอยู่ แต่\u200bน้ำ\u200bลบ\u200bชื่อ\u200bคน\u200bเซ็น\u200bไป\u200bแล้ว",
	"ต้น: ตัวหนังสือตรงไหนยืนยันข้อสรุปนั้น?":"ต้น: ตัว\u200bหนังสือ\u200bตรง\u200bไหน\u200bยืนยัน\u200bข้อ\u200bสรุป\u200bนั้น?",
	"ขิม: เรารู้ว่าเกิดอะไรขึ้น แต่ยังไม่รู้ว่าใคร":"ขิม: เรา\u200bรู้\u200bว่า\u200bเกิด\u200bอะไร\u200bขึ้น แต่\u200bยัง\u200bไม่รู้\u200bว่า\u200bใคร",
	"มีเสียงเคาะดังมาจากหลังร้าน":"มี\u200bเสียง\u200bเคาะ\u200bดัง\u200bมา\u200bจาก\u200bหลัง\u200bร้าน",
	"ขิม: คุณปรีชา เรารู้แล้วว่าคุณอยู่ที่นี่":"ขิม: คุณ\u200bปรีชา เรา\u200bรู้\u200bแล้ว\u200bว่า\u200bคุณ\u200bอยู่\u200bที่\u200bนี่",
	"คลื่นขาด ลองฟังจังหวะแรกใหม่":"คลื่น\u200bขาด ลอง\u200bฟัง\u200bจังหวะ\u200bแรก\u200bใหม่",
	"หัวอ่าน":"หัว\u200bอ่าน"
}
