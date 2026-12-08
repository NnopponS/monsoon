extends StyleBox
## Provincial ferry depot stamps: oxblood lacquer, beveled sign blanks,
## rudder-shaped ticket cuts and small copper punctures. Original UI drawing.
var form := "ticket"
var ground := Color("#172c2e")
var edge := Color("#9d815d")
var mark := Color("#cba972")
var highlight := false
var focus_only := false

func _filled(canvas:RID,pts:PackedVector2Array,ink:Color)->void:
	RenderingServer.canvas_item_add_polygon(canvas,pts,PackedColorArray([ink]))

func _line(canvas:RID,pts:PackedVector2Array,ink:Color,w:=1.)->void:
	RenderingServer.canvas_item_add_polyline(canvas,pts,PackedColorArray([ink]),w,true)

func _shape(r:Rect2,corner:float)->PackedVector2Array:
	var l:=r.position.x
	var t:=r.position.y
	var x:=r.end.x
	var y:=r.end.y
	var m:=r.get_center().y
	var rad:=minf(corner,r.size.y*.23)
	match form:
		"broadsheet":
			return PackedVector2Array([Vector2(l+rad*2.,t),Vector2(l+rad*3.,t+3.),Vector2(x-rad*3.,t+3.),Vector2(x-rad*2.,t),Vector2(x-rad*.55,t+rad),Vector2(x,t+rad*2.),Vector2(x,y-rad*2.),Vector2(x-rad*2.,y),Vector2(l+rad*2.,y),Vector2(l,y-rad*1.8),Vector2(l,t+rad*1.7)])
		"seal":
			return PackedVector2Array([Vector2(l+rad,t),Vector2(x-rad,t),Vector2(x,t+rad),Vector2(x,y-rad),Vector2(x-rad,y),Vector2(l+rad,y),Vector2(l,y-rad),Vector2(l,t+rad)])
		"reply":
			return PackedVector2Array([Vector2(l,t+rad),Vector2(l+rad,t+3.),Vector2(x-rad*1.55,t+3.),Vector2(x-rad*.7,t+rad*.75),Vector2(x,m),Vector2(x-rad*.7,y-rad*.75),Vector2(x-rad*1.55,y-3.),Vector2(l+rad,y-3.),Vector2(l,y-rad)])
		"cutout":
			return PackedVector2Array([Vector2(l+rad,t),Vector2(x-rad,t),Vector2(x,t+rad),Vector2(x,m-4.),Vector2(x-5.,m),Vector2(x,m+4.),Vector2(x,y-rad),Vector2(x-rad,y),Vector2(l+rad,y),Vector2(l,y-rad),Vector2(l,m+4.),Vector2(l+5.,m),Vector2(l,m-4.),Vector2(l,t+rad)])
		_:
			# Rounded folds would suggest a modern card. Instead the two
			# necks here are cut from a printed receipt stub.
			return PackedVector2Array([Vector2(l+rad,t),Vector2(x-rad,t),Vector2(x,t+rad),Vector2(x,y-rad),Vector2(x-rad,y),Vector2(l+rad,y),Vector2(l,y-rad),Vector2(l,t+rad)])

func _draw(canvas:RID,r:Rect2)->void:
	if minf(r.size.x,r.size.y)<10.:return
	var fat:=22. if form=="broadsheet" else (13. if form=="reply" else 9.)
	if focus_only:
		var stroke:=_shape(r.grow(2.),fat)
		stroke.append(stroke[0])
		_line(canvas,stroke,Color("#ffce7d"),2.3)
		return
	var poly:=_shape(r,fat)
	_filled(canvas,poly,ground)
	poly.append(poly[0])
	_line(canvas,poly,edge,1.5 if highlight else 1.)
	var inner:=_shape(r.grow(-4.),maxf(4.,fat-3.))
	inner.append(inner[0])
	_line(canvas,inner,Color(mark,.56 if highlight else .32),1.)
	var x:=r.position.x
	var y:=r.position.y
	var w:=r.size.x
	var h:=r.size.y
	if form=="broadsheet":
		# Route map folds and copper staples, no faux clockwork UI.
		for i in 3:
			var v:=float(i)*3.
			_line(canvas,PackedVector2Array([Vector2(x+fat,y+17.+v),Vector2(x+47.+v,y+10.),Vector2(x+74.+v,y+11.)]),Color(mark,.48),1.)
			_line(canvas,PackedVector2Array([Vector2(x+w-fat,y+h-17.-v),Vector2(x+w-47.-v,y+h-10.),Vector2(x+w-74.-v,y+h-11.)]),Color(mark,.48),1.)
		_line(canvas,PackedVector2Array([Vector2(x+20.,y+h*.38),Vector2(x+25.,y+h*.69),Vector2(x+20.,y+h*.90)]),Color(mark,.16))
	elif form=="reply":
		var at:=Vector2(x+17.,y+h*.5)
		_filled(canvas,PackedVector2Array([at+Vector2(-5.,0.),at+Vector2(0.,-7.),at+Vector2(5.,0.),at+Vector2(0.,7.)]),Color(mark,.85))
		RenderingServer.canvas_item_add_circle(canvas,at,1.9,ground)
		_line(canvas,PackedVector2Array([at+Vector2(11.,-9.),at+Vector2(11.,9.)]),Color(mark,.57))
	elif form!="seal":
		for i in 3:
			var a:=Vector2(x+w-11.-float(i)*3.,y+h-8.)
			_line(canvas,PackedVector2Array([a,a+Vector2(2.,-4.)]),Color(mark,.45),1.)
