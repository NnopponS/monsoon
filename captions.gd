extends CanvasLayer
const FONT = preload("res://assets/NotoSansThai-Regular.ttf")
const WORDS := {
 "score":["ดนตรีบรรเลงค่อย ๆ ดังขึ้น","An instrumental score fades in"],
 "rain":["ฝนตกกลางแจ้ง","Rain falls outside"],
 "rain_eave":["ฝนกระทบหลังคาสังกะสี","Rain patters on tin"],
 "canal":["น้ำคลองกระทบไม้ท่าน้ำ","Canal water laps at the landing"],
 "step_stone":["เสียงก้าวบนกรวดเปียก","Footsteps on wet gravel"],
 "step_wood":["ไม้ลั่นใต้ฝ่าเท้า","Footsteps on planks"],
 "step_mud":["เสียงเท้าบนโคลน","Footsteps in mud"],
 "boss_ring":["แผ่นเหล็กคราง · เข้ากลางวง","Metal rolls · move to the center"],
 "boss_rush":["เหล็กขูดลาก · ออกจากแนวพุ่ง","Metal scrapes · clear the lane"],
 "boss_breath":["เครื่องส่งชะงัก · มีช่องให้โจมตี","Transmission stalls · an opening"],
 "frog":["เสียงกบจากคูน้ำ","Frogs call from the canal"],
 "step-gravel0":["เสียงเท้าบนกรวด","Footsteps on gravel"],
 "pulse":["คลื่นสะท้อนจากอุปกรณ์","Resonance pulses"],
 "shadow":["เสียงเทปบิดเบี้ยว","Tape distortion snarls"],
 "clue":["คลิก… พบชิ้นส่วนเทป","Click… tape fragment found"],
 "open":["เครื่องรับสัญญาณติดขึ้น","The receiver comes alive"],
 "reveal":["เสียงสะท้อนจากหอกระจายข่าว","A reply echoes from the radio tower"],
 "cassette":["เทปเริ่มหมุน เสียงซ่าเบา ๆ","The cassette turns; faint hiss"],
 "dash":["เสียงลมพุ่งผ่าน","A rush of wind"],
 "switch":["เสียงสวิตช์คลิก","A switch clicks"],
 "end":["ดนตรีค่อย ๆ คลี่คลาย","The score softens into dawn"],
 "deny":["เครื่องส่งเสียงเตือนสั้น ๆ","A short warning chirp"]
}
var enabled := true
var phrase: Label
var plate: PanelContainer
var remaining := 0.0
var phrase_weight := 0
var last: Dictionary = {}
var language := "th"

func _ready() -> void:
	layer=31
	var root := Control.new()
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter=Control.MOUSE_FILTER_IGNORE
	plate=PanelContainer.new()
	root.add_child(plate)
	plate.set_anchor(SIDE_LEFT,0.27)
	plate.set_anchor(SIDE_RIGHT,0.73)
	plate.set_anchor(SIDE_TOP,0.80)
	plate.set_anchor(SIDE_BOTTOM,0.80)
	plate.offset_left=0
	plate.offset_right=0
	plate.offset_top=0
	plate.offset_bottom=38
	plate.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color=Color("#0c1d22ee")
	style.content_margin_left=12
	style.content_margin_right=12
	style.content_margin_top=6
	style.content_margin_bottom=6
	style.border_width_left=2
	style.border_color=Color("#90d3cc")
	plate.add_theme_stylebox_override("panel",style)
	phrase=Label.new()
	var bilingual:=FontVariation.new()
	bilingual.base_font=ThemeDB.fallback_font
	bilingual.fallbacks=[FONT]
	phrase.add_theme_font_override("font",bilingual)
	phrase.add_theme_font_size_override("font_size",18)
	phrase.add_theme_color_override("font_color",Color("#f5eddc"))
	phrase.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	phrase.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	phrase.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	plate.add_child(phrase)
	plate.hide()

func note(key: String) -> void:
	if not enabled or not WORDS.has(key) or not is_instance_valid(phrase): return
	var now := Time.get_ticks_msec()
	var duration := 2.0
	var weight := 2
	if key in ["rain","rain_eave","canal","frog","step-gravel0","step_stone","step_wood","step_mud","dash"]: weight=1
	if key in ["clue","reveal","cassette","end"]: weight=3; duration=2.65
	if key in ["boss_ring","boss_rush","boss_breath"]: weight=4; duration=1.9
	if int(last.get(key,-10000))+ (3400 if weight==1 else 1300)>now: return
	if remaining>0.5 and weight<phrase_weight: return
	last[key]=now
	var lines: Array=WORDS[key]
	phrase.text="["+str(lines[1] if language=="en" else lines[0])+"]"
	remaining=duration
	phrase_weight=weight
	plate.show()

func _process(dt: float) -> void:
	if remaining>0.0: remaining-=dt
	if is_instance_valid(plate) and (remaining<=0.0 or not enabled): plate.hide()
