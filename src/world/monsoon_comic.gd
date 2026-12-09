extends Control
## Authored print panels for the far-bank memory. Uses the parent film's clock
## so pausing/skipping, reduced motion and co-op catch-up use one timeline.
const MotionPlate:=preload("res://src/world/monsoon_motion_plate.gd")
const PAGE_EN := [
	"The last bus crossed the rise. Everyone thought the far bank had emptied.",
	"I wrote out the delivery anyway. Three baskets. The rain had taken the rest of the ink.",
	"At the far steps, somebody reached through the rain and took the basket from me.",
	"They pressed a thumb to the receipt. There was still a light on in the upstairs room."
]
const PAGE_TH := [
	"รถเที่ยวสุดท้ายข้ามเนินไปแล้ว ทุกคนคิดว่าฝั่งโน้นไม่มีใครเหลืออยู่",
	"ป้าก็ยังเขียนใบส่งของอยู่ดี ข้าวสารสามกระสอบ ที่เหลือหมึกโดนฝนชะไปหมด",
	"พอถึงบันไดท่าน้ำฝั่งโน้น มีมือยื่นฝ่าสายฝนมารับเข่งจากป้า",
	"เขากดรอยนิ้วมือลงบนใบรับของ ไฟห้องชั้นบนยังเปิดอยู่เลย"
]
const MARKS:=[0.,4.9,9.8,14.4]
const LENGTH:=19.8
const VOID:=Color("#10191b")
const EDGE:=Color("#885d42")
const RAW:=Color("#c4a475")
const GOLD:=Color("#e3b975")
const PAPER:=Color("#efe1c5")
var localized_th:=false
var tune:Font
var panel_index:=-1
var panel_time:=0.
var enter_t:=0.
var is_static:=false
var caption:Label
var heading:Label
var frame:Rect2
var motion:Control

func _ready()->void:
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	motion=MotionPlate.new();add_child(motion)
	heading=_letter(13,GOLD)
	heading.text="ป้ามะลิ   /   เที่ยวข้ามฟากหลังรถคันสุดท้าย" if localized_th else "AUNT MALI   /   AFTER THE LAST BUS"
	caption=_letter(24,PAPER)
	caption.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	caption.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	resized.connect(_layout)
	_layout()

func _letter(pixels:int,tone:Color)->Label:
	var node:=Label.new()
	if tune:node.add_theme_font_override("font",tune)
	node.add_theme_font_size_override("font_size",pixels)
	node.add_theme_color_override("font_color",tone)
	node.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(node)
	return node

func _layout()->void:
	var safe_top:=maxf(52.,size.y*.085)
	var floor_line:=size.y-maxf(104.,size.y*.165)
	var width:=maxf(1.,minf(size.x-maxf(32.,size.x*.10),(floor_line-safe_top)*1200./540.))
	var height:=width*540./1200.
	frame=Rect2((size.x-width)*.5,safe_top+(floor_line-safe_top-height)*.44,width,height)
	if is_instance_valid(motion):
		motion.set_position(frame.position)
		motion.set_size(frame.size)
	if is_instance_valid(caption):
		var ch:=minf(96.,maxf(74.,size.y*.15))
		caption.set_position(Vector2(frame.position.x+8.,frame.end.y+8.))
		caption.set_size(Vector2(frame.size.x-16.,ch))
		caption.add_theme_font_size_override("font_size",18 if size.x<625. else 24)
	if is_instance_valid(heading):
		heading.position=Vector2(24.,15.)
		heading.size=Vector2(maxf(70.,size.x-255.),32.)
		heading.clip_text=true
	queue_redraw()

func present(local_seconds:float,still:bool)->void:
	visible=local_seconds>=0. and local_seconds<LENGTH
	if not visible:return
	var beat:=0
	for index in range(1,MARKS.size()):
		if local_seconds>=float(MARKS[index]):beat=index
	panel_time=local_seconds-float(MARKS[beat])
	enter_t=local_seconds
	is_static=still
	motion.read(beat,panel_time,still)
	if beat!=panel_index:
		panel_index=beat
		caption.text=String((PAGE_TH if localized_th else PAGE_EN)[beat])
	queue_redraw()

func _draw()->void:
	if panel_index<0:return
	draw_rect(Rect2(Vector2.ZERO,size),VOID)
	for line in range(23):
		var y:=fposmod(line*37.3,size.y)
		draw_line(Vector2(0.,y),Vector2(size.x,y-6.+(line%5)*2.),Color(0.27,0.34,0.31,.10),1.)
	draw_rect(frame.grow(11.),Color("#070f11"))
	draw_rect(frame.grow(5.),RAW)
	draw_rect(frame.grow(3.),EDGE)
	draw_line(Vector2(frame.position.x+8.,caption.position.y+caption.size.y-4.),Vector2(frame.end.x-8.,caption.position.y+caption.size.y-4.),EDGE,1.)
	for slot in range(PAGE_EN.size()):
		var pivot:=Vector2(frame.end.x-19.-18.*float(PAGE_EN.size()-1-slot),caption.position.y+caption.size.y+7.)
		draw_circle(pivot,4.5,EDGE)
		draw_circle(pivot,2.5,GOLD if slot==panel_index else RAW.darkened(.18))
