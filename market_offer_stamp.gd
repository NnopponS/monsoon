extends Control
## Individually engraved inventory cuts. Shared geometry is only the stamped seal.
var item:="charge"
var ink := Color("#e4bc84")
var shadow := Color("#101d22")

func _line(raw:Array,tone:=Color("#e4bc84"),w:=1.8)->void:
	var a:=PackedVector2Array()
	for p:Array in raw:a.append(Vector2(p[0],p[1]))
	draw_polyline(a,tone,w,true)
func _shape(raw:Array,fill:Color)->void:
	var a:=PackedVector2Array()
	for p:Array in raw:a.append(Vector2(p[0],p[1]))
	draw_colored_polygon(a,fill)
	a.append(a[0]);draw_polyline(a,ink,1.8,true)
func _ring(at:Vector2,r:float,c:Color,w:=1.5)->void:draw_arc(at,r,0.,TAU,48,c,w,true)
func _draw()->void:
	var k:=minf(size.x,size.y)/100.
	if k<=0.:return
	draw_set_transform((size-Vector2(100.,100.)*k)*.5,0.,Vector2.ONE*k)
	draw_circle(Vector2(50,49),44.,Color("#192a29"))
	_ring(Vector2(50,49),43.,Color("#8e7756"));_ring(Vector2(50,49),37.,Color("#535344"))
	for i in 24:
		var v:=Vector2(cos(TAU*i/24.),sin(TAU*i/24.))
		draw_line(Vector2(50.,49.)+v*39.,Vector2(50.,49.)+v*42.,Color("#9b7c54"),.85,true)
	var glaze:=Color("#607e70")
	var rust:=Color("#a06746")
	var deep:=Color("#294d49")
	match item:
		"heal":
			_shape([[26,53],[74,53],[68,65],[60,72],[42,73],[32,65]],deep)
			draw_arc(Vector2(50,51),24.,-.53,3.67,36,ink,1.7,true)
			_line([[35,62],[44,66],[59,67],[66,63]],glaze)
			_line([[38,47],[38,43],[45,37],[46,31],[42,25]],ink,1.64)
			_line([[48,46],[49,41],[56,34],[57,29],[53,23]],ink,1.65)
			_line([[60,46],[62,40],[67,35],[68,29]],ink,1.4)
			_line([[37,77],[65,77]],ink)
		"charge":
			for offset in [0.,18.]:
				var l:=29.+float(offset)
				_shape([[l,35],[l+12.,32],[l+17.,35],[l+17.,72],[l+5.,76],[l,73]],rust if offset==0. else deep)
				_shape([[l+4.,35],[l+4.,30],[l+10.,27],[l+14.,28],[l+14.,33]],glaze)
				_line([[l+3.,43],[l+15.,40],[l+15.,56],[l+3.,59],[l+3.,43]],ink,1.35)
				_line([[l+7.,46],[l+11.,45]],ink,1.1);_line([[l+9.,43],[l+9.,49]],ink,1.1)
		"bell":
			_shape([[25,66],[35,58],[38,40],[44,32],[54,31],[61,38],[65,57],[73,64],[69,69],[31,70]],rust)
			draw_arc(Vector2(50.,30.),5.,PI,TAU,16,ink,1.8,true)
			_line([[45,38],[43,46],[41,57],[37,62]],ink,1.5);_line([[34,64],[64,63]],glaze,2.)
			_line([[43,71],[45,78],[51,80],[56,77],[57,72]],ink)
		"lantern":
			draw_arc(Vector2(51.,31.),10.,PI,TAU,28,ink,1.6,true)
			_shape([[39,32],[63,32],[65,39],[58,45],[65,66],[59,73],[41,73],[35,67],[43,44],[36,39]],deep)
			_shape([[47,42],[54,42],[57,60],[51,65],[45,60]],glaze)
			_line([[45,35],[56,35],[63,38]],rust,2.)
			_line([[41,66],[60,67],[58,70]],rust,1.6)
			draw_circle(Vector2(51.,52.),4.,ink)
		"thread":
			_shape([[43,31],[56,27],[68,35],[66,41],[60,41],[68,58],[73,59],[76,64],[63,73],[53,72],[53,66],[45,48],[39,48],[33,42],[34,36]],deep)
			for i in 8:
				var x:=44.+2.1*float(i);var y:=45.+2.4*float(i)
				_line([[x,y],[x+11.,y-6.]],glaze,1.25)
			_line([[60,67],[51,79],[42,80],[39,73],[32,75],[30,80]],ink,1.45)
		_:
			_shape([[25,36],[69,31],[76,37],[76,66],[28,71],[24,65]],deep)
			_ring(Vector2(41,50),8.,ink);_ring(Vector2(60,47),8.,ink)
			_line([[29,63],[69,59],[73,61]],rust,1.8)
			_line([[26,33],[34,29],[53,27]],ink,1.45)
