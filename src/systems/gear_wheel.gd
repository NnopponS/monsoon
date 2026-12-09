extends CanvasLayer
## Diegetic warm brass and enamel compass card. It reflects, never edits,
## live batteries. The background remains visible during selection.
class Face extends Control:
	const INK:=Color("#132025ed")
	const SAND:=Color("#ead5a3")
	const GOLD:=Color("#ddaf66")
	const MOSS:=Color("#729085")
	const OFF:=Color("#7e8a88")
	var slots:Array=[]
	var marked:=0
	var locale:="en"
	var mode:="keyboard"
	var ui_font:Font
	var latched:=false
	var ps:=false
	var holstered:=false
	func tx(en:String,th:String)->String:return th if locale=="th" else en
	func radius()->float:return clampf(minf(size.x*.235,size.y*.36),106.,245.)
	func pivot()->Vector2:return Vector2(size.x*.5,size.y*.46)
	func axis(slot:int)->Vector2:return Vector2.UP.rotated(float(slot)*PI*.5)
	func label(at:Vector2,s:String,pts:int,col:Color)->void:
		draw_string_outline(ui_font,at,s,HORIZONTAL_ALIGNMENT_LEFT,-1,pts,5,Color("#11191e"))
		draw_string(ui_font,at,s,HORIZONTAL_ALIGNMENT_LEFT,-1,pts,col)
	func label_mid(at:Vector2,s:String,pts:int,col:Color)->void:
		var w:=ui_font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,pts).x
		label(at-Vector2(w*.5,0),s,pts,col)
	func sector(a:float,b:float,r1:float,r2:float,c:Color)->void:
		var mesh:=PackedVector2Array()
		for i in 26:mesh.append(pivot()+Vector2.UP.rotated(lerpf(a,b,float(i)/25.))*r2)
		for i in 26:mesh.append(pivot()+Vector2.UP.rotated(lerpf(b,a,float(i)/25.))*r1)
		draw_colored_polygon(mesh,c)
	func mark(at:Vector2,i:int,col:Color)->void:
		match i:
			0:
				draw_rect(Rect2(at-Vector2(19,13),Vector2(38,26)),col,false,2)
				for x:float in [-9.,9.]:draw_arc(at+Vector2(x,-1),4.5,0,TAU,13,col,1.5,true)
				draw_line(at+Vector2(-13,7),at+Vector2(14,7),col,1.5,true)
			1:
				draw_polyline(PackedVector2Array([at+Vector2(-15,9),at+Vector2(-9,-3),at+Vector2(-5,-11),at+Vector2(5,-11),at+Vector2(9,-3),at+Vector2(15,9),at+Vector2(-15,9)]),col,2.,true)
				draw_circle(at+Vector2(0,12),2.6,col)
			2:
				draw_rect(Rect2(at-Vector2(11,12),Vector2(22,26)),col,false,2)
				draw_arc(at-Vector2(0,12),5.,PI,TAU,12,col,1.6,true)
				draw_line(at-Vector2(8,9),at+Vector2(8,11),col,1.5,true)
				draw_line(at+Vector2(8,-9),at+Vector2(-8,11),col,1.5,true)
			3:
				draw_arc(at,14.,0.,TAU,24,col,2.,true)
				draw_arc(at,8.,0.,TAU,18,col,1.5,true)
				draw_line(at+Vector2(11,7),at+Vector2(20,13),col,1.5,true)
	func centre_controls()->Rect2:
		return Rect2(pivot()+Vector2(-155,radius()+15),Vector2(148,40))
	func holster_control()->Rect2:
		return Rect2(pivot()+Vector2(7,radius()+15),Vector2(148,40))
	func _draw()->void:
		if ui_font==null:return
		var p:=pivot();var r:=radius()
		var compact:=r<155.
		draw_rect(Rect2(Vector2.ZERO,size),Color(0.025,.046,.051,.40))
		draw_circle(p,r+7.,INK,true,-1.,true)
		draw_arc(p,r+6.,0.,TAU,80,GOLD.darkened(.39),1.2,true)
		for i in 4:
			var item:Dictionary=slots[i] if i<slots.size() else {}
			var known:=bool(item.get("owned",false))
			var focus:=i==marked
			var lo:=float(i)*PI*.5-.755;var hi:=float(i)*PI*.5+.755
			var plate:=Color("#253b3a") if known else Color("#202c32")
			var line:=SAND if known else OFF
			if focus:plate=Color("#4c4330") if known else Color("#343943");line=GOLD if known else OFF
			sector(lo,hi,r*.28,r,plate)
			sector(lo,hi,r-4.,r,line if focus else line.darkened(.48))
			var at:=p+axis(i)*r*(.70 if compact else .67)
			var grain:=axis(i).orthogonal()
			for j in 5:
				var q:=p+axis(i)*r*.965+grain*float(j-2)*4.
				draw_line(q,q-axis(i)*float(3 if j==2 else 1),line,1.,true)
			mark(at-Vector2(0,17),i,line)
			var title:=str(item.get("title",""))
			if compact and i in [1,3]:
				title=(tx("Bell","ระฆัง") if i==1 else tx("Spool","กระสวย"))
			label_mid(at+Vector2(0,12),title,15 if compact else 17,line)
			if known:
				var fill:=clampf(float(item.get("charge",0.))/100.,0.,1.)
				var start:=at+Vector2(-27,20)
				draw_rect(Rect2(start,Vector2(54,4)),Color("#142126"))
				draw_rect(Rect2(start,Vector2(fill*54,4)),GOLD if focus else MOSS)
				label_mid(at+Vector2(0,40),"%d%%"%roundi(fill*100.),14,line)
			else:label_mid(at+Vector2(0,33),tx("Locked","ยังไม่ปลดล็อก"),13,OFF)
		draw_circle(p,r*.252,Color("#172931"),true,-1.,true)
		draw_arc(p,r*.252,0.,TAU,45,GOLD.darkened(.42),1.,true)
		label_mid(p+Vector2(0,5),(tx("KIT","ชุด") if compact else tx("FIELD KIT","ชุดภาคสนาม")),14 if compact else 15,SAND)
		if not latched and not compact:
			label_mid(p+Vector2(0,25),tx("Release to equip","ปล่อยเพื่อเลือก"),11,OFF)
		var rr:=centre_controls()
		draw_rect(rr,INK,true);draw_rect(rr,GOLD.darkened(.35),false,1.)
		var prefix:=("△  " if ps else "Y  ") if mode=="pad" else ("R  " if mode=="keyboard" else "")
		var spares:=int(slots[0].get("reserve",0)) if not slots.is_empty() else 0
		label_mid(rr.position+Vector2(rr.size.x*.5,25),prefix+tx("Use spare","ใช้ถ่านสำรอง")+" "+str(spares),15,SAND if spares>0 else OFF)
		var ready:=holster_control()
		draw_rect(ready,INK,true);draw_rect(ready,GOLD.darkened(.35),false,1.)
		var short:=("□  " if ps else "X  ") if mode=="pad" else ("H  " if mode=="keyboard" else "")
		label_mid(ready.position+Vector2(ready.size.x*.5,25),short+(tx("Draw tool","หยิบเครื่องมือ") if holstered else tx("Holster","เก็บเครื่องมือ")),15,SAND)
		var line:=tx("Tap a tool  ·  Tap outside to close","แตะเครื่องมือ  ·  แตะด้านนอกเพื่อปิด") if latched and mode=="touch" else (tx("Right stick · B cancels","สติ๊กขวา · B ยกเลิก") if mode=="pad" else tx("Aim or use arrows · Esc cancels","เล็งหรือกดลูกศร · Esc ยกเลิก"))
		label_mid(Vector2(p.x,rr.end.y+25),line,14,SAND)

var face:Face
func _ready()->void:
	layer=42
	face=Face.new()
	face.mouse_filter=Control.MOUSE_FILTER_IGNORE
	face.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var font:=FontVariation.new()
	font.base_font=ThemeDB.fallback_font
	font.fallbacks=[preload("res://assets/NotoSansThai-Regular.ttf")]
	face.ui_font=font
	add_child(face)
	face.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hide()

func paint(rows:Array,state:RefCounted,lang:String,pad_layout:String,holstered:bool)->void:
	face.slots=rows
	face.marked=state.hovered
	face.locale=lang
	face.ps=pad_layout=="ps"
	face.holstered=holstered
	face.mode="touch" if state.source in ["touch","access"] else state.source
	face.latched=state.latched
	face.queue_redraw()
