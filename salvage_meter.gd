extends Control
## Compact diagram for the actual mechanism state, not a progress spinner.
var data:Dictionary = {}

func _ready()->void:
	custom_minimum_size=Vector2(160,98)
	mouse_filter=MOUSE_FILTER_IGNORE
	queue_redraw()

func _draw()->void:
	var cx:=size.x*.5;var base:=Color("#182a2e");var active:=Color("#76d9b9");var brass:=Color("#d9b778")
	var r:=Rect2(Vector2(4,3),Vector2(maxf(10.,size.x-8),92))
	draw_style_box(_face(base,Color("#55665e")),r)
	if data.get("kind")=="tuner":
		var org:=Vector2(cx,52);draw_circle(org,35.,Color("#101e20"))
		draw_arc(org,34.,0.,TAU,32,brass,2.,true)
		for i in 4:
			var dir:=Vector2.UP.rotated(TAU*float(i)*.25)
			var wanted:=i==int(data.get("target",0))
			draw_line(org+dir*22.,org+dir*31.,brass if wanted else Color("#677674"),3.,true)
			if wanted:draw_circle(org+dir*40.,3.8,brass)
		# The same clockwise order as the button and embossed panel.
		var a:=Vector2.UP.rotated(TAU*.25*int(data.get("needle",0)))
		draw_line(org-a*7,org+a*24,active,4,true)
		draw_circle(org,4.,Color("#ccddc7"))
	else:
		var stage:=int(data.get("stage",0))
		var span:=minf(size.x*.24,95.)
		for i in 3:
			var at:=Vector2(cx+(i-1)*span,48)
			if i>0:draw_line(at-Vector2(span-18,0),at-Vector2(18,0),active if stage>=i else Color("#617573"),2.,true)
			draw_circle(at,16.,active if i<stage else Color("#32474a"))
			draw_arc(at,16.,0.,TAU,24,brass if i==stage else Color("#637874"),2.,true)
			draw_string(ThemeDB.fallback_font,at+Vector2(-4,5),str(i+1),HORIZONTAL_ALIGNMENT_LEFT,-1,15,Color("#112226") if i<stage else Color("#e9e0c6"))

func _face(color:Color,line:Color)->StyleBoxFlat:
	var b:=StyleBoxFlat.new();b.bg_color=color;b.border_color=line
	b.set_border_width_all(1);b.set_corner_radius_all(6)
	return b
