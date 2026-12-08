extends Control
## Stamped brass panel symbols, drawn at design resolution and scaled with the HUD.
var code := "echo"
var rank := 0
var limit := 3
var locked := false
var chosen := false
const BRASS := Color("#e7bd79")
const PATINA := Color("#81cfc4")
const DULL := Color("#9aa8a7")
var ink:Color
func stroke(points:Array, w:=1.7)->void:
	var p:=PackedVector2Array()
	for pt:Array in points:p.append(Vector2(pt[0],pt[1]))
	draw_polyline(p,ink,w,true)
func ring(p:Vector2,r:float,a:=0.0,b:=TAU)->void:draw_arc(p,r,a,b,28,ink,1.8,true)
func _draw()->void:
	var scale_factor:=minf(size.x/54.,size.y/54.)
	if scale_factor<=0.:return
	draw_set_transform((size-Vector2(54,54)*scale_factor)*.5,0.,Vector2.ONE*scale_factor)
	ink=DULL if locked else (BRASS if chosen else PATINA)
	draw_circle(Vector2(27,23),19,Color("#13282b"))
	ring(Vector2(27,23),18)
	if chosen:ring(Vector2(27,23),21,-2.95,-.2);ring(Vector2(27,23),21,.2,2.95)
	match code:
		"echo":stroke([[16,24],[20,24],[23,15],[27,32],[31,16],[34,24],[38,24]])
		"overtone":stroke([[18,27],[21,24],[22,18],[25,15],[29,15],[32,19],[33,24],[36,27],[18,27]]);ring(Vector2(27,28),2,0,PI)
		"thunder":stroke([[29,11],[19,24],[26,24],[24,35],[35,20],[28,20],[29,11]])
		"stride":stroke([[24,12],[26,22],[32,26],[36,27],[36,30],[20,30],[18,26],[20,19]]);stroke([[15,33],[28,33]])
		"slip":stroke([[14,20],[24,20],[29,14]]);stroke([[15,25],[28,25],[36,16]]);stroke([[19,30],[31,30],[38,22]])
		"compass":ring(Vector2(27,23),10);stroke([[32,15],[29,25],[22,31],[25,21],[32,15]])
		"vital":stroke([[27,34],[17,23],[17,18],[20,15],[24,15],[27,19],[30,15],[34,15],[37,18],[37,23],[27,34]])
		"ward":stroke([[27,12],[36,16],[35,25],[32,30],[27,34],[22,30],[19,25],[18,16],[27,12]]);stroke([[23,23],[26,26],[32,19]])
		"mend":stroke([[17,26],[21,23],[25,26],[29,23],[33,26],[37,23]]);stroke([[23,31],[27,29],[31,31]]);stroke([[27,12],[24,17],[27,20],[30,17],[27,12]])
		"vessel":stroke([[21,14],[33,14],[31,19],[35,25],[33,32],[21,32],[19,25],[23,19],[21,14]])
		"wick":stroke([[27,11],[33,20],[32,25],[27,29],[22,25],[21,21],[27,11]]);stroke([[20,33],[34,33]])
		_:stroke([[15,16],[24,16],[27,19],[30,16],[39,16],[37,29],[30,29],[27,32],[24,29],[17,29],[15,16]]);stroke([[27,19],[27,32]])
	for i in limit:
		draw_circle(Vector2(27+(i-(limit-1)*.5)*7,49),2.1,PATINA if i<rank else Color("#75817c"))
	if locked:
		draw_circle(Vector2(43,36),6,Color("#15282a"))
		draw_rect(Rect2(39,35,8,6),DULL)
		draw_arc(Vector2(43,35),2.6,PI,TAU,10,DULL,1.4,true)
