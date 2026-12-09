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
var action_state:Dictionary={}
var _scan_offset:=0.0
var _pose_weights:Dictionary={}

const ACTION_KINDS:Array[String]=["follow","hold","aid","investigate","defend","downed","recovered"]
const ACTION_POSTURES:Array[String]=["scan","move","aid","investigate","defend","downed","recovered"]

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

static func _finite(value:Variant,fallback:float=0.0)->float:
	if not (value is int or value is float): return fallback
	if not is_finite(float(value)): return fallback
	return float(value)

# Normalize the serializable companion presentation shape. The avatar treats it
# as cosmetic input only; gameplay authority stays in the host bot model.
static func clean_action_state(raw:Variant)->Dictionary:
	if not raw is Dictionary or Dictionary(raw).is_empty(): return {}
	var source:Dictionary=raw
	var kind:=str(source.get("kind","")).strip_edges().to_lower()
	if not ACTION_KINDS.has(kind): kind=""
	var posture:=str(source.get("posture","")).strip_edges().to_lower()
	if not ACTION_POSTURES.has(posture): posture=""
	return {
		"kind":kind,
		"posture":posture,
		"target":str(source.get("target","")).left(64),
		"tool":str(source.get("tool","")).left(64),
		"heading":wrapf(_finite(source.get("heading"),0.0),-PI,PI),
		"facing":wrapf(_finite(source.get("facing"),0.0),-PI,PI),
		"scan":clampf(_finite(source.get("scan"),0.0),-1.4,1.4),
		"scan_phase":wrapf(_finite(source.get("scan_phase"),0.0),0.0,TAU),
		"moving":bool(source.get("moving",false)),
		"speed":clampf(_finite(source.get("speed"),0.0),0.0,20.0),
		"detail":str(source.get("detail","")).left(32)
	}

func set_action_state(raw:Variant)->void:
	var next:=clean_action_state(raw)
	if next==action_state: return
	action_state=next
	set_meta("action_state",action_state.duplicate(true))
	set_meta("action_kind",str(action_state.get("kind","")))
	set_meta("action_posture",str(action_state.get("posture","")))
	set_meta("action_detail",str(action_state.get("detail","")))

func current_action_state()->Dictionary:
	return action_state.duplicate(true)

func move_to(where:Vector3,heading:float,action:Variant=null)->void:
	target_pos=where
	target_yaw=heading
	if action is Dictionary: set_action_state(action)

func _pose_weight(id:String,wanted:bool,dt:float)->float:
	var current:=float(_pose_weights.get(id,0.0))
	current=lerpf(current,1.0 if wanted else 0.0,1.-exp(-dt*8.5))
	_pose_weights[id]=current
	return current

func _turn_bone(id:String,euler:Vector3)->void:
	if not is_instance_valid(body) or not body.bones.has(id): return
	var index:=int(body.bones[id])
	var base:=body.get_bone_pose_rotation(index) as Quaternion
	body.set_bone_pose_rotation(index,base*Quaternion.from_euler(euler))

func _lower_pelvis(amount:float)->void:
	if not is_instance_valid(body) or not body.bones.has("pelvis") or absf(amount)<.0005: return
	var index:=int(body.bones.pelvis)
	var at:Vector3=body.get_bone_pose_position(index)
	at.y-=amount
	body.set_bone_pose_position(index,at)

# Additive cosmetic postures. `animate_gait` owns locomotion; this pass only
# turns the existing bones after the gait pose is reset for the frame.
func _apply_action_pose(dt:float)->void:
	if not is_instance_valid(body): return
	var posture:=str(action_state.get("posture",""))
	var scan_target:=float(action_state.get("scan",0.0))
	_scan_offset=lerpf(_scan_offset,scan_target,1.-exp(-dt*10.))
	if absf(_scan_offset)>.001:
		_turn_bone("neck",Vector3(0,_scan_offset*.24,0))
		_turn_bone("head",Vector3(0,_scan_offset*.70,_scan_offset*.035))
	var defend:=_pose_weight("defend",posture=="defend",dt)
	var investigate:=_pose_weight("investigate",posture=="investigate",dt)
	var aid:=_pose_weight("aid",posture=="aid",dt)
	var downed:=_pose_weight("downed",posture=="downed",dt)
	var recovered:=_pose_weight("recovered",posture=="recovered",dt)
	var energy:=.68 if _soft_motion else 1.
	if defend>.01:
		_lower_pelvis(.038*defend*energy)
		_turn_bone("spine",Vector3(.075*defend*energy,0,0))
		_turn_bone("arm_R",Vector3(-.24*defend*energy,0,-.10*defend))
		_turn_bone("elbow_R",Vector3(-.20*defend*energy,0,0))
		_turn_bone("head",Vector3(.035*defend,0,0))
	if investigate>.01:
		_lower_pelvis(.026*investigate*energy)
		_turn_bone("spine",Vector3(.16*investigate*energy,0,0))
		_turn_bone("neck",Vector3(.08*investigate*energy,0,0))
		_turn_bone("head",Vector3(.12*investigate*energy,0,0))
		_turn_bone("arm_R",Vector3(-.29*investigate*energy,0,-.06*investigate))
		_turn_bone("elbow_R",Vector3(-.31*investigate*energy,0,0))
	if aid>.01:
		_lower_pelvis(.092*aid*energy)
		_turn_bone("spine",Vector3(.22*aid*energy,0,0))
		_turn_bone("arm_L",Vector3(-.28*aid*energy,0,.08*aid))
		_turn_bone("arm_R",Vector3(-.36*aid*energy,0,-.08*aid))
		_turn_bone("elbow_L",Vector3(-.25*aid*energy,0,0))
		_turn_bone("elbow_R",Vector3(-.34*aid*energy,0,0))
		_turn_bone("knee_L",Vector3(-.18*aid*energy,0,0))
		_turn_bone("knee_R",Vector3(-.18*aid*energy,0,0))
	if recovered>.01:
		_lower_pelvis(.028*recovered*energy)
		_turn_bone("spine",Vector3(-.045*recovered*energy,0,0))
	# Downed bots collapse through the cosmetic root while the network position
	# remains at ground level. Recovery reverses the same bounded transform.
	var root_response:=1.-exp(-dt*7.)
	var down_scale:=downed*energy
	body.rotation.x=lerpf(body.rotation.x,-1.12*down_scale,root_response)
	body.position.y=lerpf(body.position.y,.075*down_scale,root_response)

func _process(dt:float)->void:
	var old:=position
	position=position.lerp(target_pos,1.-exp(-dt*15.))
	rotation.y=lerp_angle(rotation.y,target_yaw,1.-exp(-dt*12.))
	var horizontal:=Vector2(position.x-old.x,position.z-old.z)
	var instantaneous:=minf(horizontal.length()/maxf(dt,.001),12.)
	# Ignore net quantization jitter while preserving walk cycles between packets.
	_gait_speed=lerpf(_gait_speed,instantaneous if instantaneous>.11 else 0.,1.-exp(-dt*10.))
	if is_instance_valid(body):
		body.animate_gait(dt,_gait_speed,_soft_motion)
		_apply_action_pose(dt)
