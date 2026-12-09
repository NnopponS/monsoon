extends Node3D
## Remote expedition member. Cosmetic rig; all game outcomes are host-owned.
const RIG=preload("res://src/systems/player_avatar_rig.gd")
const CLASS_BY_COLOR: Dictionary={"#92e0cd":"listener","#e6aaca":"keeper","#f2bd7c":"warden","#c9dda4":"runner"}
var target_pos:=Vector3.ZERO
var target_yaw:=0.0
var body:Node3D
var title:Label3D
var _seat:=""
var _role:=""
var _col:=Color.WHITE
var _gait_speed:=0.0
var _soft_motion:=false

func build(id:String,col:Color,descriptor:String,role_id:String="")->void:
	_seat=id
	target_pos=position;target_yaw=rotation.y
	if OS.has_feature("web"):
		var w:=JavaScriptBridge.get_interface("window")
		if w!=null:_soft_motion=bool(w.matchMedia("(prefers-reduced-motion: reduce)").matches)
	title=Label3D.new()
	var u:=FontVariation.new()
	u.base_font=ThemeDB.fallback_font
	u.fallbacks=[preload("res://assets/NotoSansThai-Regular.ttf")]
	title.font=u;title.font_size=22;title.pixel_size=.0036;title.outline_size=6
	title.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	title.position=Vector3(0,1.96,0)
	add_child(title)
	set_role(role_id,col,descriptor)

func set_role(role_id:String,col:Color,descriptor:String)->void:
	var picked:=role_id if not role_id.is_empty() else str(CLASS_BY_COLOR.get("#"+col.to_html(false),"listener"))
	if is_instance_valid(title):
		title.text=_seat.to_upper()+" · "+descriptor
		title.modulate=col.lightened(.28);title.modulate.a=.78
	if is_instance_valid(body) and _role==picked and _col==col:return
	if is_instance_valid(body):
		remove_child(body);body.queue_free()
	_role=picked;_col=col
	body=RIG.new()
	body.name="FieldRig"
	add_child(body)
	body.assemble(picked,col)

# Cosmetic response to an already validated gameplay signal.
func play_signal()->void:
	if is_instance_valid(body):body.signal_gesture()

func move_to(where:Vector3,heading:float)->void:
	target_pos=where
	target_yaw=heading

func _process(dt:float)->void:
	var old:=position
	position=position.lerp(target_pos,1.-exp(-dt*15.))
	rotation.y=lerp_angle(rotation.y,target_yaw,1.-exp(-dt*12.))
	var horizontal:=Vector2(position.x-old.x,position.z-old.z)
	var instantaneous:=minf(horizontal.length()/maxf(dt,.001),12.)
	# Ignore net quantization jitter while preserving walk cycles between packets.
	_gait_speed=lerpf(_gait_speed,instantaneous if instantaneous>.11 else 0.,1.-exp(-dt*10.))
	if is_instance_valid(body):body.animate_gait(dt,_gait_speed,_soft_motion)
