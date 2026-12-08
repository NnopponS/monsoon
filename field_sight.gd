extends Control
## The sight is drawn, not themed. Its ready state only mirrors an engine-validated interaction.
var targeted:=false
func _ready()->void:mouse_filter=Control.MOUSE_FILTER_IGNORE
func aim(at_target:bool)->void:
	if targeted==at_target:return
	targeted=at_target;queue_redraw()
func _draw()->void:
	var at:=size*.5
	if not targeted:
		draw_circle(at,2.7,Color("#0a181c"))
		draw_circle(at,1.48,Color("#e6e8dd"))
		return
	var accents:=Color("#94e1db")
	for side:float in [-1.,1.]:
		var points:=PackedVector2Array([at+Vector2(side*8.5,-4.5),at+Vector2(side*11.,0.),at+Vector2(side*8.5,4.5)])
		draw_polyline(points,Color("#0a181c"),4.3,true)
		draw_polyline(points,accents,1.55,true)
	draw_circle(at,1.7,Color("#e6e8dd"))
