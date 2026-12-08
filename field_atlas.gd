extends Control
## A screen-printed survey sheet. Map coordinates and routes are the world's,
## not decoration. Landmark stamps remain legible at any zoom.
signal track(id:String)
signal inspect_record(id:String)
const STAMPS:={
	"hub":preload("res://assets/atlas/hub.svg"),"market":preload("res://assets/atlas/market.svg"),
	"school":preload("res://assets/atlas/school.svg"),"pump":preload("res://assets/atlas/pump.svg"),
	"tower":preload("res://assets/atlas/tower.svg"),"finale":preload("res://assets/atlas/finale.svg")}
const ETCH:=preload("res://assets/atlas/ferry_etching.svg")
const PAPER:=Color("#ede3c6")
const INK:=Color("#283e38")
const WATER:=Color("#8bb2a7")
const BANK:=Color("#47776f")
const RED:=Color("#aa412d")
const PLUM:=Color("#5f505c")
const FAINT:=Color("#847c64")
const VERDIGRIS:=Color("#32695c")
const SERIF:=preload("res://assets/fonts/NotoSerifThai-Bold.ttf")
var label_serif:Font
var thai:=false
var font:Font
var data:Dictionary={}
var pin_pixels:Dictionary={}
var label_boxes:Array[Rect2]=[]
var selected_id:=""
var pending_reveal:=""
var hit_rects:Array[Dictionary]=[]
var permitted:Dictionary={}
var magnification:=1.
var pan:=Vector2.ZERO
var unit:=1.
const MAP_CENTER:=Vector2(0,-2)
var drag_origin:=Vector2.INF
var drag:=false
var multitouch:=false
var fingers:Dictionary={}
var ink_texture:ImageTexture
var gallery:Rect2
var paper_box:Rect2
func _ready()->void:
	clip_contents=true
	mouse_default_cursor_shape=Control.CURSOR_DRAG
	if font==null:font=ThemeDB.fallback_font
	var f:=FontVariation.new();f.base_font=SERIF;f.fallbacks=[font];label_serif=f
	# Small repeating real paper pulp and broken fibre marks; created once.
	var img:=Image.create_empty(128,128,false,Image.FORMAT_RGBA8)
	var rng:=RandomNumberGenerator.new();rng.seed=2547
	for y in 128:
		for x in 128:img.set_pixel(x,y,Color(.23,.18,.08,rng.randf_range(.0,.065)))
	for i in 80:
		var p:=Vector2i(rng.randi_range(0,124),rng.randi_range(0,127))
		for j in rng.randi_range(1,4):img.set_pixel(p.x+j,p.y,Color(.39,.29,.1,.10))
	ink_texture=ImageTexture.create_from_image(img);texture_repeat=CanvasItem.TEXTURE_REPEAT_ENABLED
	resized.connect(_layout_chart)
	_layout_chart()
func _p(v:Variant)->Vector2:return Vector2(v.x,v.z) if v is Vector3 else (v if v is Vector2 else Vector2.ZERO)
func _pt(p:Vector2)->Vector2:return gallery.get_center()+(p-MAP_CENTER)*unit+pan
func _str(s:String,t:String)->String:return t if thai else s
func _txt(pos:Vector2,s:String,px:int,color:Color,ft:Font=null,w:float=-1)->void:
	draw_string(ft if ft else font,pos,s,HORIZONTAL_ALIGNMENT_LEFT,w,px,color)
func _ring(pos:Vector2,rad:float,col:Color,width:=1.5)->void:draw_arc(pos,rad,0,TAU,32,col,width,true)
func _poly(pos:Vector2,vs:Array,col:Color)->void:
	var p:=PackedVector2Array()
	for v:Vector2 in vs:p.append(pos+v)
	draw_colored_polygon(p,col)
func _key(kind:String,p:Vector2,visited:=false)->void:
	match kind:
		"side":
			_poly(p,[Vector2(0,-4),Vector2(4,0),Vector2(0,4),Vector2(-4,0)],PLUM)
			if not visited:draw_circle(p,1.9,PAPER,true,-1,true)
		"service":
			draw_circle(p,5.5,PAPER,true,-1.,true)
			draw_line(p+Vector2(-3,5),p+Vector2(-3,-5),INK,1.65,true)
			_poly(p,[Vector2(-2,-5),Vector2(5,-4),Vector2(3,-1),Vector2(-2,-1)],RED)
		"clue":
			draw_arc(p,4.5,0,TAU,12,VERDIGRIS,1.5,true)
			draw_line(p-Vector2(2,0),p+Vector2(0,2),VERDIGRIS,1.4,true)
			draw_line(p+Vector2(0,2),p+Vector2(3,-2.5),VERDIGRIS,1.4,true)
		"visited":
			draw_circle(p,3.8,VERDIGRIS,true,-1,true);_ring(p,6,VERDIGRIS,.8)
		_:
			draw_circle(p,5,PAPER,true,-1,true);_ring(p,5,RED,1.7)
# Projection depends on layout and camera, not on whether a renderer has drawn
# a frame. The first keyboard/controller selection can arrive during docking.
func _layout_chart()->void:
	if size.x<5. or size.y<5.:
		gallery=Rect2()
		return
	var margin:=clampf(size.x*.17,165.,220.) if size.x>=820 and size.y>=325 else 0.
	gallery=Rect2(Vector2(margin,0.),Vector2(size.x-margin,size.y))
	unit=maxf(.08,minf((gallery.size.x-26.)/413.,(gallery.size.y-22.)/413.)*magnification)
	_bound_pan()
	if not pending_reveal.is_empty():
		for m:Dictionary in data.get("markers",[]):
			if m.id!=pending_reveal:continue
			# A compact strip may have less than 70 pixels in either direction.
			# Inset at most a quarter on each axis so an inner area always exists.
			var padding:=(gallery.size*.25).min(Vector2.ONE*35.)
			var inside:=Rect2(gallery.position+padding,gallery.size-padding*2.)
			var where:=_pt(_p(m.position))
			if not inside.has_point(where):
				pan+=gallery.get_center()-where
				_bound_pan()
			pending_reveal=""
			break
	queue_redraw()
func _draw()->void:
	if not font or not gallery.has_area():return
	var margin:=gallery.position.x
	paper_box=Rect2(_pt(Vector2(-200,-200)),Vector2(400,400)*unit)
	draw_rect(Rect2(Vector2.ZERO,size),PAPER)
	draw_rect(paper_box,Color("#e0d4af"))
	# Paper fold, not a grid. Margins beyond the surveyed limits stay clear.
	var crease:=_pt(Vector2(0,0)).x
	draw_line(Vector2(crease,0),Vector2(crease+1,size.y),Color("#a897772e"),2.,true)
	_relief()
	_draw_fields()
	for lane:Array in data.get("canals",[]):
		var x:=float(lane[0]);var w:=float(lane[1])*unit
		var a:=_pt(Vector2(x,-200));var b:=_pt(Vector2(x,200))
		draw_line(a,b,BANK,w+1.8,true);draw_line(a,b,WATER,maxf(1,w-.7),true)
		var salt:=int(absf(x))
		for n in range(0,360,8):
			var p:=_pt(Vector2(x+sin(n*.34+salt)*float(lane[1])*.21,-184+n))
			draw_line(p,p+Vector2(.4,3.4*unit),Color("#d7e0c5"),.85,true)
	for pts:PackedVector2Array in data.get("footprints",[]):
		if pts.size()!=4:continue
		var poly:=PackedVector2Array()
		for xy:Vector2 in pts:poly.append(_pt(xy))
		draw_colored_polygon(poly,Color("#ae9a79"));poly.append(poly[0]);draw_polyline(poly,Color("#7e735c"),.8,true)
		if unit>1.3:draw_line((poly[0]+poly[3])*.5,(poly[1]+poly[2])*.5,Color("#e4d5b2"),1.,true)
	var roads:Array=data.get("roads",[])
	for pass_index in 2:
		for rd:Array in roads:
			if rd.size()<3:continue
			var a:=_pt(_p(rd[0]));var b:=_pt(_p(rd[1]));var w:=maxf(1.8,float(rd[2])*unit)
			var width:=w+1.65 if pass_index==0 else w
			var col:=Color("#817255") if pass_index==0 else Color("#f5e9c9")
			draw_line(a,b,col,width,true);draw_circle(a,width*.5,col,true,-1,true);draw_circle(b,width*.5,col,true,-1,true)
	for rd:Array in roads:
		if rd.size()<3:continue
		var aw:=_p(rd[0]);var bw:=_p(rd[1])
		if absf(aw.x-bw.x)<.01:continue
		for band:Array in data.get("canals",[]):
			var t:float=(float(band[0])-aw.x)/(bw.x-aw.x)
			if t<0 or t>1:continue
			var axis:=(bw-aw).normalized()
			var v:=_pt(aw.lerp(bw,t));var side:=axis.orthogonal()
			var length:float=(float(band[1])*.5+1.)*unit/maxf(.25,absf(axis.x));var wid:float=(float(rd[2])*.5+.45)*unit
			for sign_i:float in [-1.,1.]:draw_line(v-axis*length+side*wid*sign_i,v+axis*length+side*wid*sign_i,INK,1.45,true)
	var rt:Dictionary=data.get("route_guidance",{})
	var legs:Array=rt.get("path",[]) if rt.get("enabled",false) else []
	for idx in range(1,legs.size()):
		var a:=_pt(_p(legs[idx-1]));var b:=_pt(_p(legs[idx]))
		draw_line(a,b,PAPER,4.,true);draw_dashed_line(a,b,RED,2.2,6.,true,true)
	draw_texture_rect(ink_texture,Rect2(Vector2.ZERO,size),true)
	pin_pixels.clear();label_boxes.clear();hit_rects.clear();permitted.clear()
	var marks:Array=data.get("markers",[])
	for row:Dictionary in data.get("route_targets",[]):permitted[row.id]=true
	var labels:Array[Dictionary]=[]
	for m:Dictionary in marks:
		var id:=str(m.get("id",""));var p:=_pt(_p(m.get("position",Vector3.ZERO)))
		if not gallery.grow(-2).has_point(p):continue
		var major:bool=not m.get("minor",false)
		var selected:bool=id!="" and id==selected_id
		var tracked:bool=rt.get("enabled",false) and id!="" and id==rt.get("pin","")
		var done:bool=m.get("done",false);var surveyed:bool=m.get("surveyed",done)
		# Notes and services can share the same few metres as a larger
		# landmark. Offset the ink badge only (not the world pin/route).
		if m.get("service",false) or m.get("clue",false):
			var plotted:=_ink_badge(p)
			if plotted!=p:
				draw_line(p,plotted,Color("#8d735b"),1.,true)
				draw_circle(p,1.25,INK,true,-1.,true)
				p=plotted
		pin_pixels[id]=p
		if major:
			var span:=clampf(unit*38.,35.,78.)
			hit_rects.append({"id":id,"box":Rect2(p-Vector2(span*.55,span*.77),Vector2(span,span*.8))})
			if STAMPS.has(id):draw_texture_rect(STAMPS[id],Rect2(p-Vector2(span*.56,span*.79),Vector2(span,span*.84)),false)
			_key("visited" if surveyed else "main",p)
		elif m.get("service",false):_key("service",p)
		else:_key("clue" if m.get("clue",false) else "side",p,surveyed)
		if tracked:_ring(p,9,RED,2.)
		if selected:draw_arc(p,12,-PI*.75,PI*.75,27,RED,1.4,true)
		if major or selected or tracked or magnification>1.72 or (m.get("service",false) and magnification>1.24):
			labels.append({"id":id,"p":p,"name":str(m.get("title",id)),"priority":4 if selected or tracked else (2 if major else 1),"major":major})
	labels.sort_custom(func(a:Dictionary,b:Dictionary):return a.priority>b.priority)
	for desc:Dictionary in labels:_place_label(desc)
	var here:=_pt(_p(data.get("position",Vector3.ZERO)))
	if gallery.has_point(here):
		var dir:=Vector2.UP.rotated(-float(data.get("heading",0)));var side:=dir.orthogonal()
		draw_circle(here,8.5,PAPER,true,-1,true);_ring(here,8.5,INK,1.)
		_poly(here,[dir*8.2,-dir*5.0+side*4.8,-dir*2.3,-dir*5.0-side*4.8],VERDIGRIS)
	if margin>0:_margin(margin)
	elif size.y>size.x*1.25 and magnification<1.15 and pan.length()<20:
		# Pocket edition uses the dead space above and below the survey for a key.
		var y:float=clampf(paper_box.position.y*.42,27.,70.)
		_txt(Vector2(16,y),_str("RIVER SURVEY  /  2004","ผังชุมชนริมน้ำ  /  ๒๕๔๗"),15,INK,label_serif)
		var legend_y:=minf(size.y-46.,paper_box.end.y+38.)
		if legend_y>paper_box.end.y+16:
			var cols:=[["main","Signal site","จุดส่งสัญญาณ"],["side","Side route","งานชุมชน"],["clue","Evidence","หลักฐาน"]]
			for i in cols.size():
				var at:=Vector2(19.+i*(size.x-24.)/3.,legend_y)
				_key(cols[i][0],at);_txt(at+Vector2(10.,5.),_str(cols[i][1],cols[i][2]),13,INK)
			var service:=Vector2(19.,legend_y+23.)
			_key("service",service);_txt(service+Vector2(10.,5.),_str("Shop / service","ร้านค้า / บริการ"),13,INK)
	_furniture()
func _ink_badge(origin:Vector2)->Vector2:
	# Keep nearby roles individually clickable without moving the world target.
	if gallery.size.x<=18. or gallery.size.y<=18.:return origin
	var pane:=gallery.grow(-9.)
	for offset:Vector2 in [Vector2.ZERO,Vector2(15,-11),Vector2(-15,-11),Vector2(15,11),Vector2(-15,11),Vector2(0,19)]:
		var pt:=origin+offset
		if not pane.has_point(pt):continue
		var free:=true
		for occupied:Vector2 in pin_pixels.values():
			if pt.distance_squared_to(occupied)<14.*14.:free=false;break
		if free:return pt
	return origin

func _place_label(d:Dictionary)->void:
	var sz:=15 if d.major else 13
	var ft:=label_serif if d.major else font
	var s:=str(d.name)
	var ext:=ft.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,sz);var p:Vector2=d.p
	for off:Vector2 in [Vector2(7,7),Vector2(-ext.x-8,7),Vector2(-ext.x*.48,8),Vector2(7,-ext.y-5)]:
		var rect:=Rect2(p+off,Vector2(ext.x,ext.y))
		if not gallery.grow(-4).encloses(rect):continue
		var clashes:=false
		for prev in label_boxes:
			if rect.grow(2.).intersects(prev):clashes=true;break
		if clashes:continue
		label_boxes.append(rect);hit_rects.append({"id":d.id,"box":rect})
		var baseline:=rect.position+Vector2(0,ft.get_ascent(sz))
		draw_string_outline(ft,baseline,s,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,3,PAPER)
		_txt(baseline,s,sz,INK,ft);return
func _relief()->void:
	# Northern and western karsts are scenic relief outside the edge of play.
	# Short broken contour fragments, not a supposed circular road.
	for bank_i in 2:
		var start:= -1.92 if bank_i==0 else 2.66
		for range_i in 3:
			var rad:=float([289.,314.,346.][range_i])
			var pts:=PackedVector2Array()
			for i in 75:
				var a:=start+float(i)*.0115
				var sweep:=sin(a*30.+.38*range_i)
				var relief:=7.9*sin(a*13.+.3*range_i)+2.1*sweep+2.*sin(a*49.)
				var unit_dir:=Vector2.from_angle(a)
				var p:=_pt(unit_dir*(rad+relief));pts.append(p)
				if i%3==1:
					var toe:=_pt(unit_dir*(rad+relief-5.-3.*sweep)+unit_dir.orthogonal()*1.6)
					draw_line(p,toe,Color("#7e897365"),.9,true)
			draw_polyline(pts,Color("#7e89735b"),1.,true)
func _draw_fields()->void:
	# Four market-gardens mirror the authored crop plots in World._hinterland.
	for c:Vector2 in [Vector2(-145,115),Vector2(47,110),Vector2(105,-37),Vector2(-100,-137)]:
		draw_rect(Rect2(_pt(c-Vector2(12.5,11)),Vector2(25,22)*unit),Color("#a8ac8396"))
		for n in 9:
			draw_line(_pt(c+Vector2(n*2.2-9.,-9)),_pt(c+Vector2(n*2.2-9.,9)),Color("#7986679f"),1.,true)

	# Agricultural hatch around the actual seed bank, and the actual botanical
	# yard. Leave all unsurveyed land blank rather than inventing paths.
	for item:Dictionary in data.get("markers",[]):
		if item.get("id","") not in ["paddy","botany","kites","rainlab","pots"]:continue
		var v:=_p(item.position)
		for j in range(-5,6):
			var dx:=float(j)*1.7
			var a:=_pt(v+Vector2(dx,-7+abs(j)*.5));var b:=_pt(v+Vector2(dx+5,7-abs(j)*.35))
			draw_line(a,b,Color("#84936b9c"),1.,true)
func _margin(w:float)->void:
	draw_rect(Rect2(0,0,w,size.y),PAPER)
	draw_texture_rect(ink_texture,Rect2(0,0,w,size.y),true)
	var x:=20.;draw_line(Vector2(w-1,12),Vector2(w-1,size.y-12),Color("#a89975"),1.)
	_txt(Vector2(x,32),"๑  /  01",16,RED,label_serif)
	_txt(Vector2(x,65),_str("The river","ริมสายน้ำ"),28,INK,label_serif)
	_txt(Vector2(x,91),_str("Village survey","ผังชุมชน"),18,INK,label_serif)
	draw_texture_rect(ETCH,Rect2(x-4,94,w-32,(w-32)*.84),false)
	var top:=minf(268.,size.y-169.)
	var ss:Array=[["main","Signal site","จุดส่งสัญญาณ"],["visited","Surveyed","สำรวจแล้ว"],["side","Side route","งานในชุมชน"],["clue","Filed evidence","หลักฐานที่บันทึก"],["service","Shop / service","ร้านค้า / บริการ"]]
	if size.y>390:
		for i in ss.size():
			var a:Array=ss[i];var yy:=top+i*27.
			_key(a[0],Vector2(x+7,yy-4));_txt(Vector2(x+24,yy),_str(a[1],a[2]),15,INK)
	draw_line(Vector2(x,size.y-58),Vector2(w-20,size.y-58),FAINT,.8)
	var checked:=0;var total:=0
	for m:Dictionary in data.get("markers",[]):
		if not m.get("minor",false):total+=1;checked+=int(bool(m.get("surveyed",m.get("done",false))))
	_txt(Vector2(x,size.y-30),"%02d / %02d"%[checked,total],19,VERDIGRIS,label_serif)
	_txt(Vector2(x,size.y-8),_str("Landmarks surveyed","จุดสำรวจที่บันทึก"),13,INK)
func _furniture()->void:
	var p:=Vector2(size.x-32,32)
	_poly(p,[Vector2(0,-16),Vector2(-5,9),Vector2(0,5)],INK);_poly(p,[Vector2(0,-16),Vector2(5,9),Vector2(0,5)],WATER)
	_txt(p+Vector2(-5,24),"N",12,INK)
	var reach:=25.*unit;var at:=Vector2(size.x-reach-20.,size.y-11.)
	draw_line(at,at+Vector2(reach,0),INK,2.0);draw_line(at-Vector2(0,4),at+Vector2(0,3),INK,1.);draw_line(at+Vector2(reach,-4),at+Vector2(reach,3),INK,1.)
	_txt(at-Vector2(0,5),"25 m",12,INK)
func zoom_by(factor:float,anchor:=Vector2.INF)->void:
	var old:=magnification;magnification=clampf(magnification*factor,.85,4.5)
	if gallery.has_area():
		if anchor==Vector2.INF:anchor=gallery.get_center()
		pan=(anchor-gallery.get_center())-(anchor-gallery.get_center()-pan)*magnification/old
	_layout_chart()
func reset_view()->void:
	magnification=1.;pan=Vector2.ZERO;pending_reveal="";_layout_chart()
func _bound_pan()->void:
	var lim:=Vector2.ONE*(205.*unit+60.)
	pan=pan.clamp(-lim,lim)
func nudge(delta:Vector2)->void:
	if not gallery.has_area():return
	pan+=delta;_bound_pan();queue_redraw()
func select(id:String,bring_into_view:=false)->void:
	if selected_id!=id:pending_reveal=""
	selected_id=id
	if bring_into_view and not id.is_empty():pending_reveal=id
	_layout_chart()
func hit_at(pos:Vector2)->String:
	if not gallery.has_point(pos):return ""
	var nearest:="";var d2:=13.*13.
	for id:String in pin_pixels:
		var d:float=pos.distance_squared_to(pin_pixels[id])
		if d<d2:d2=d;nearest=id
	if nearest.is_empty():
		for i in range(hit_rects.size()-1,-1,-1):
			if hit_rects[i].box.has_point(pos):return str(hit_rects[i].id)
	return nearest
func activate_at(pos:Vector2)->void:
	var id:=hit_at(pos)
	if id.is_empty():return
	if permitted.has(id):track.emit(id)
	else:inspect_record.emit(id)
func _gui_input(e:InputEvent)->void:
	if e is InputEventScreenTouch:
		if e.pressed:
			if not gallery.has_point(e.position):return
			fingers[e.index]=e.position
			if fingers.size()==1:drag_origin=e.position;multitouch=false
			else:multitouch=true
		else:
			if fingers.has(e.index) and not multitouch and drag_origin.distance_to(e.position)<9:
				activate_at(e.position)
			fingers.erase(e.index)
		accept_event()
	elif e is InputEventScreenDrag and fingers.has(e.index):
		var old:Vector2=fingers[e.index];fingers[e.index]=e.position
		if fingers.size()==1:nudge(e.position-old)
		elif fingers.size()==2:
			var other:Vector2=fingers[fingers.keys()[0] if fingers.keys()[1]==e.index else fingers.keys()[1]]
			var before:=old.distance_to(other)
			if before>2.:zoom_by(e.position.distance_to(other)/before,(other+old)*.5)
		accept_event()
	elif e is InputEventMouseButton:
		if e.device==InputEvent.DEVICE_ID_EMULATION:return
		if not gallery.has_point(e.position) and not drag:return
		if e.button_index==MOUSE_BUTTON_WHEEL_UP and e.pressed:zoom_by(1.2,e.position);accept_event()
		if e.button_index==MOUSE_BUTTON_WHEEL_DOWN and e.pressed:zoom_by(1/1.2,e.position);accept_event()
		if e.button_index==MOUSE_BUTTON_LEFT:
			drag=e.pressed
			if drag:drag_origin=e.position
			elif drag_origin.distance_to(e.position)<8.:
				activate_at(e.position)
			accept_event()
	elif e is InputEventMouseMotion and drag and e.device!=InputEvent.DEVICE_ID_EMULATION:nudge(e.relative);accept_event()
