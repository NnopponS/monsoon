extends CharacterBody3D
signal use_request
signal pulse_request
signal cycle_request(direction:int)
signal refit_request
signal took_step
signal dashed
signal controller_used(device: int)

const PAD_MOVE_DEAD_ZONE:=.20
const PAD_LOOK_DEAD_ZONE:=.22
const PAD_TRIGGER_ON:=.56
const PAD_TRIGGER_OFF:=.40
const PAD_HINT_INTERVAL:=280
const CONTROLS=preload("res://src/systems/controls.gd")
const WATERWAYS=preload("res://src/systems/waterways.gd")

enum WaterState { DRY, WADING, SWIMMING, EXITING }
const WADE_ENTER:=.12
const WADE_LEAVE:=.06
const SWIM_ENTER:=.98
const SWIM_UNSUPPORTED:=.78
const SWIM_EXIT:=.78
const EXIT_REACH:=1.45
const EXIT_TIME:=.34

var camera: Camera3D
var active := false
var speed := 8.0
var dash_delay := 1.1
var yaw := 0.0
var pitch := 0.0
var last_dash := 0.0
var fast := 0.0
var foot := 0.0
var pitch_base := 0.0
var dash_vec := Vector3.ZERO
var touch_move := Vector2.ZERO
var touch_look := Vector2.ZERO
var _running_input := false
var reduced_motion:=false
var _stride_phase:=0.0
var _ground_shock:=0.0
var _lift_ease:=0.0
var _base_fov:=80.0
var pad_device: int=-1
var _pad_axes: Dictionary={}
var _pad_trigger: Dictionary={}
var _pad_announce_ms: int=-1000
var controls: Dictionary={}
var waterway_map: RefCounted
var water_state := WaterState.DRY
var stamina := 100.0
var oxygen := 100.0
var water_depth := 0.0
var submerged_fraction := 0.0
var head_submerged := false
var drowning_damage_rate := 0.0
var _drowning_carry := 0.0
var water_volume_id := ""
var water_exit_text := ""
var _capsule_shape: CapsuleShape3D
var _has_safe_position := false
var _last_safe_position := Vector3.ZERO
var _exit_from := Vector3.ZERO
var _exit_target := Vector3.ZERO
var _exit_clock := 0.0
var _swim_bob := 0.0

# One vibration entry point for the whole game: honors the controls-screen
# vibration enable/strength settings and rumbles only the pad this player
# last used, so co-op pads never bleed into each other.
func rumble(duration:float,strong:float,weak:float=0.0) -> void:
	if pad_device<0:return
	if not bool(controls.get("vibration",true)):return
	var gain:=clampf(float(controls.get("vibration_strength",0.8)),0.0,1.0)
	if gain<=0.01:return
	Input.start_joy_vibration(pad_device,clampf(weak,0.0,1.0)*gain,clampf(strong,0.0,1.0)*gain,maxf(duration,0.05))

func _ready() -> void:
	collision_layer = 1
	collision_mask = 1
	floor_snap_length = 0.3
	var c := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.height = 1.7
	cap.radius = 0.28
	_capsule_shape=cap
	c.shape = cap
	c.position.y = 0.88
	add_child(c)
	camera = Camera3D.new()
	camera.position.y = 1.61
	camera.fov = _base_fov
	if OS.has_feature("web"):
		var browser=JavaScriptBridge.get_interface("window")
		if browser!=null: reduced_motion=bool(browser.matchMedia("(prefers-reduced-motion: reduce)").matches)
	camera.far = 390.0
	add_child(camera)
	camera.current = true
	CONTROLS.ensure_actions()
	CONTROLS.restore_bindings()
	controls=CONTROLS.load_settings()
	Input.joy_connection_changed.connect(_on_joy_connection_changed)
	for id: int in Input.get_connected_joypads():
		_on_joy_connection_changed(id,true)

func capture() -> void:
	if OS.has_feature("web") and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		return
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func release() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if is_instance_valid(camera):
		camera.h_offset=0.;camera.v_offset=0.;camera.rotation.z=0.;camera.fov=_base_fov
	_ground_shock=0.;_lift_ease=0.

func turn_by(dx: float, dy: float) -> void:
	yaw -= dx
	pitch = clampf(pitch - dy, -1.33, 1.33)

func leap() -> void:
	if not active: return
	if water_state==WaterState.SWIMMING:
		if stamina>0.0:
			velocity.y=minf(velocity.y+.85,2.2)
			stamina=maxf(0.0,stamina-1.5)
		return
	if water_state==WaterState.WADING and water_depth>.35: return
	if is_on_floor():
		velocity.y = 5.3
		_lift_ease=.028

# Unified movement vector: keyboard keys and pad stick are the same InputMap
# actions, so rebinding one editor surface covers every device. get_vector
# applies a circular deadzone, which square per-axis zones cannot.
func _move_vector() -> Vector2:
	return Input.get_vector("move_left","move_right","move_forward","move_back",float(controls.get("move_deadzone",0.24)))
func _look_vector() -> Vector2:
	return Input.get_vector("look_left","look_right","look_up","look_down",float(controls.get("look_deadzone",0.28)))

func sprint(stick: Vector2=Vector2.ZERO) -> void:
	if not active or last_dash>0.0:return
	if water_state==WaterState.WADING and water_depth>=.75:return
	if water_state==WaterState.SWIMMING and stamina<12.0:return
	# Shift / touch Dash use the direction already held at press time,
	# just as a pad dodge does. Lock it for the duration of the burst.
	if stick.is_zero_approx():
		stick=_move_vector()+touch_move
	if stick.length_squared()>.025:
		dash_vec=Basis(Vector3.UP,yaw)*Vector3(stick.x,0,stick.y).normalized()
	else:
		dash_vec=Vector3(sin(-yaw),0,-cos(yaw))
	if water_state==WaterState.SWIMMING:
		stamina=maxf(0.0,stamina-12.0)
		fast=.18
	else:
		fast = 0.23
	last_dash = dash_delay
	dashed.emit()

func install_waterways(map: RefCounted) -> void:
	waterway_map=map

func _water_data() -> RefCounted:
	if waterway_map!=null:return waterway_map
	var parent:=get_parent()
	if parent!=null:
		for child in parent.get_children():
			if "waterways" in child:
				waterway_map=child.waterways
				break
	return waterway_map

func _empty_water() -> Dictionary:
	return {"volume_id":"","water_y":0.0,"bed_y":0.0,"depth":0.0,"current":Vector2.ZERO,"bank_distance":INF,"in_volume":false,"overhead_y":INF,"exit_candidate":{}}

func _sample_water(pos: Vector3) -> Dictionary:
	var map:=_water_data()
	return _empty_water() if map==null else map.sample_water(pos)

func _contact_depth(sample: Dictionary,pos: Vector3) -> float:
	return clampf(minf(float(sample.depth),float(sample.water_y)-(pos.y+WATERWAYS.CAPSULE_BOTTOM_OFFSET)),0.0,float(sample.depth))

func _water_probe(pos: Vector3=Vector3.INF) -> Dictionary:
	if pos==Vector3.INF:pos=position
	var forward:=Vector2(sin(-yaw),-cos(yaw))
	var side:=forward.orthogonal()
	var center:=_sample_water(pos)
	var deepest:={"sample":center,"depth":_contact_depth(center,pos)}
	var shallowest:=deepest.duplicate()
	for offset: Vector2 in [forward*.22,-forward*.22,side*.22,-side*.22]:
		var at:=Vector3(pos.x+offset.x,pos.y,pos.z+offset.y)
		var sample:=_sample_water(at)
		var depth:=_contact_depth(sample,pos)
		if depth>float(deepest.depth):deepest={"sample":sample,"depth":depth}
		if depth<float(shallowest.depth):shallowest={"sample":sample,"depth":depth}
	return {"center":center,"center_depth":_contact_depth(center,pos),"sample":deepest.sample,"depth":deepest.depth,"shallow_depth":shallowest.depth,"shallow_sample":shallowest.sample}

func _bottom_support(probe: Dictionary) -> bool:
	if is_on_floor():return true
	if is_inside_tree() and get_world_3d()!=null:
		var ray:=PhysicsRayQueryParameters3D.create(position+Vector3.UP*.14,position+Vector3.DOWN*.12,1,[get_rid()])
		var hit:=get_world_3d().direct_space_state.intersect_ray(ray)
		if not hit.is_empty() and hit.normal.y>.55:return true
	var sample:Dictionary=probe.center
	return bool(sample.in_volume) and position.y+WATERWAYS.CAPSULE_BOTTOM_OFFSET-float(sample.bed_y)<=.10

func _set_water_state(next: int) -> void:
	if water_state==next:return
	water_state=next
	floor_snap_length=0.0 if next==WaterState.SWIMMING or next==WaterState.EXITING else .3
	if next==WaterState.SWIMMING:velocity.y*=.25

func _update_water_state(probe: Dictionary) -> void:
	if water_state==WaterState.EXITING:return
	var support:=_bottom_support(probe)
	match water_state:
		WaterState.DRY:
			if float(probe.depth)>WADE_ENTER:_set_water_state(WaterState.WADING)
		WaterState.WADING:
			if float(probe.depth)>SWIM_ENTER or (float(probe.depth)>SWIM_UNSUPPORTED and not support):
				_set_water_state(WaterState.SWIMMING)
			elif float(probe.depth)<WADE_LEAVE and (support or not bool((probe.center as Dictionary).in_volume)):_set_water_state(WaterState.DRY)
		WaterState.SWIMMING:
			if float(probe.shallow_depth)<SWIM_EXIT and support:
				_set_water_state(WaterState.DRY if float(probe.shallow_depth)<WADE_LEAVE else WaterState.WADING)

func _water_status(probe: Dictionary) -> void:
	var sample:Dictionary=probe.center
	water_depth=float(probe.center_depth)
	water_volume_id=String(sample.volume_id)
	if bool(sample.in_volume):
		submerged_fraction=clampf((float(sample.water_y)-(position.y+WATERWAYS.CAPSULE_BOTTOM_OFFSET))/WATERWAYS.CAPSULE_HEIGHT,0.0,1.0)
		var eye_y:=camera.global_position.y if is_instance_valid(camera) else position.y+WATERWAYS.CAMERA_HEIGHT
		head_submerged=eye_y<float(sample.water_y)
	else:
		submerged_fraction=0.0;head_submerged=false
	water_exit_text=""
	if water_state==WaterState.SWIMMING:
		var map:=_water_data()
		if map!=null and not map.nearest_exit(position,EXIT_REACH).is_empty():water_exit_text="Climb out"

func water_gameplay_tick(dt: float) -> void:
	var probe:=_water_probe()
	_water_status(probe)
	var moving:=Vector2(velocity.x,velocity.z).length()>.22 or (_move_vector()+touch_move).length_squared()>.04
	if water_state==WaterState.SWIMMING:
		var drain:=4.5 if moving else 1.2
		if fast>0.0:drain+=8.0
		stamina=maxf(0.0,stamina-drain*dt)
	elif water_state==WaterState.WADING:
		if water_depth>.75 and moving:stamina=maxf(0.0,stamina-2.0*dt)
		elif water_depth<.35 and not moving:stamina=minf(100.0,stamina+7.0*dt)
	elif water_state==WaterState.DRY:
		stamina=minf(100.0,stamina+18.0*dt)
	if head_submerged:oxygen=maxf(0.0,oxygen-10.0*dt)
	else:oxygen=minf(100.0,oxygen+22.0*dt)
	drowning_damage_rate=7.0 if oxygen<=0.001 and head_submerged else 0.0

func water_status() -> Dictionary:
	return {"water_state":water_state,"stamina":stamina,"oxygen":oxygen,"water_depth":water_depth,"underwater":head_submerged,"water_volume":water_volume_id,"water_exit":water_exit_text}

func take_drowning_damage(dt: float) -> float:
	# `main` owns hp. Quantize the continuous 7 hp/s exposure into whole-point
	# events because the existing damage pipeline intentionally enforces a
	# minimum one-point hit.
	if drowning_damage_rate<=0.0:
		_drowning_carry=0.0
		return 0.0
	_drowning_carry+=drowning_damage_rate*dt
	var damage:=floorf(_drowning_carry)
	_drowning_carry-=damage
	return damage

func _exit_landing_free(stand: Vector3) -> bool:
	if not is_inside_tree() or get_world_3d()==null or _capsule_shape==null:return true
	var space:=get_world_3d().direct_space_state
	var query:=PhysicsShapeQueryParameters3D.new()
	query.shape=_capsule_shape
	# Exact face contact is reported as an intersection by Godot's shape query;
	# validate the capsule with one centimeter of clearance while the authored
	# stand position itself remains exactly the documented capsule-bottom fit.
	query.transform=Transform3D(Basis.IDENTITY,stand+Vector3.UP*(WATERWAYS.CAPSULE_CENTER_Y+.01))
	query.exclude=[get_rid()]
	if not space.intersect_shape(query,1).is_empty():return false
	var ray:=PhysicsRayQueryParameters3D.create(stand+Vector3.UP*.20,stand+Vector3.DOWN*.10,1,[get_rid()])
	return not space.intersect_ray(ray).is_empty()

func _try_water_exit(interact: bool=false,input_dir: Vector3=Vector3.ZERO) -> bool:
	if water_state!=WaterState.SWIMMING:return false
	var map:=_water_data()
	if map==null:return false
	var exit: Dictionary = map.nearest_exit(position,EXIT_REACH)
	if exit.is_empty():return false
	var stand:Vector3=exit.stand_position
	if not interact:
		var toward:=Vector3(stand.x-position.x,0.0,stand.z-position.z)
		var flat_input:=Vector3(input_dir.x,0.0,input_dir.z)
		if toward.length()<.05 or flat_input.length()<.05 or flat_input.normalized().dot(toward.normalized())<.35:return false
	if not _exit_landing_free(stand):return false
	_exit_from=position
	_exit_target=stand
	_exit_clock=0.0
	velocity=Vector3.ZERO
	_set_water_state(WaterState.EXITING)
	return true

func _physics_water_exit(dt: float) -> void:
	_exit_clock+=dt
	var u:=clampf(_exit_clock/EXIT_TIME,0.0,1.0)
	# Rise before crossing the lip: linear interpolation drives the capsule
	# horizontally into the bank before it has enough clearance to mantle.
	var horizontal_u:=pow(u,1.7)
	var vertical_u:=sqrt(u)
	var flat:=_exit_from.lerp(_exit_target,horizontal_u)
	var desired:=Vector3(flat.x,lerpf(_exit_from.y,_exit_target.y,vertical_u)+sin(PI*u)*.38,flat.z)
	velocity=(desired-position)/maxf(dt,.001)
	move_and_slide()
	if u<1.0:return
	var miss:=Vector3(_exit_target.x-position.x,0.0,_exit_target.z-position.z).length()
	if miss<.38 and absf(_exit_target.y-position.y)<.42:
		position=_exit_target
		velocity=Vector3.ZERO
		_set_water_state(WaterState.DRY)
		_last_safe_position=position
		_has_safe_position=true
	else:
		velocity=Vector3.ZERO
		_set_water_state(WaterState.SWIMMING)

func _mark_safe() -> void:
	if water_state==WaterState.DRY and is_on_floor():
		_last_safe_position=position
		_has_safe_position=true

func _recover_water() -> void:
	oxygen=100.0
	if _has_safe_position:
		position=_last_safe_position
		velocity=Vector3.ZERO
		_set_water_state(WaterState.DRY)
		return
	var sample:=_sample_water(position)
	if bool(sample.in_volume):
		position.y=float(sample.water_y)-1.0
		velocity=Vector3.ZERO
		_set_water_state(WaterState.SWIMMING)
	else:
		position.y=2.0
		velocity=Vector3.ZERO

func _on_joy_connection_changed(device: int, connected: bool) -> void:
	_pad_axes.erase(device)
	_pad_trigger.erase(device)
	if pad_device==device:
		pad_device=-1
	if connected:
		# Do not announce newly attached but idle devices.
		_pad_axes[device]=Vector4.ZERO

func _notification(what: int) -> void:
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT:
		# Tabs can stop delivering axis-release events while unfocused.
		_pad_axes.clear()
		_pad_trigger.clear()
		pad_device=-1

static func radial_stick(raw: Vector2, dead_zone: float) -> Vector2:
	var capped:=raw.limit_length(1.)
	var magnitude:=capped.length()
	if magnitude<=dead_zone: return Vector2.ZERO
	return capped*(remap(magnitude,dead_zone,1.,0.,1.)/magnitude)

func gamepad_move() -> Vector2:
	var raw: Vector4=_pad_axes.get(pad_device,Vector4.ZERO)
	return radial_stick(Vector2(raw.x,raw.y),PAD_MOVE_DEAD_ZONE)

func gamepad_look() -> Vector2:
	var raw: Vector4=_pad_axes.get(pad_device,Vector4.ZERO)
	return radial_stick(Vector2(raw.z,raw.w),PAD_LOOK_DEAD_ZONE)

func _use_pad(device: int, immediate: bool=false) -> void:
	var stamp:=Time.get_ticks_msec()
	var changed:=pad_device!=device
	pad_device=device
	if changed or immediate or stamp-_pad_announce_ms>=PAD_HINT_INTERVAL:
		_pad_announce_ms=stamp
		controller_used.emit(device)

func _on_pad_axis(event: InputEventJoypadMotion) -> void:
	if not is_finite(event.axis_value): return
	if event.axis==JOY_AXIS_TRIGGER_RIGHT:
		# Hysteresis makes a held analogue trigger one intentional shot,
		# including when a frame is missed or the trigger jitters mid-pull.
		var held:=bool(_pad_trigger.get(event.device,false))
		if not held and event.axis_value>=float(controls.get("trigger_threshold",PAD_TRIGGER_ON)):
			_pad_trigger[event.device]=true
			_use_pad(event.device,true)
			if active and not head_submerged: pulse_request.emit()
		elif held and event.axis_value<=PAD_TRIGGER_OFF:
			_pad_trigger[event.device]=false
		return
	var raw:Vector4=_pad_axes.get(event.device,Vector4.ZERO)
	var value:=clampf(event.axis_value,-1.0,1.0)
	var current:=Vector2.ZERO
	var zone:=PAD_MOVE_DEAD_ZONE
	match event.axis:
		JOY_AXIS_LEFT_X: raw.x=value;current=Vector2(raw.x,raw.y)
		JOY_AXIS_LEFT_Y: raw.y=value;current=Vector2(raw.x,raw.y)
		JOY_AXIS_RIGHT_X: raw.z=value;current=Vector2(raw.z,raw.w);zone=PAD_LOOK_DEAD_ZONE
		JOY_AXIS_RIGHT_Y: raw.w=value;current=Vector2(raw.z,raw.w);zone=PAD_LOOK_DEAD_ZONE
		_: return
	_pad_axes[event.device]=raw
	if current.length_squared()>zone*zone:
		_use_pad(event.device)

func _on_pad_button(event: InputEventJoypadButton) -> void:
	if not event.pressed: return
	_use_pad(event.device,true)
	# Pad buttons reach gameplay through the same InputMap actions as the
	# keyboard (dispatched in _input); here we only track the active device.

func _input(event: InputEvent) -> void:
	if event is InputEventJoypadMotion:
		_on_pad_axis(event)
		return
	if event is InputEventJoypadButton:
		_on_pad_button(event)
	if not active:
		return
	# Godot may synthesize mouse events from a touch gesture for HUD Buttons.
	# Game touch actions have their own route and must never fire underneath it.
	if (event is InputEventMouseButton or event is InputEventMouseMotion) and event.device==InputEvent.DEVICE_ID_EMULATION:return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		turn_by(event.relative.x * 0.0025, event.relative.y * 0.0025)
	if event is InputEventMouseButton and event.pressed and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:
		if event.button_index==MOUSE_BUTTON_WHEEL_UP:cycle_request.emit(-1)
		elif event.button_index==MOUSE_BUTTON_WHEEL_DOWN:cycle_request.emit(1)
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
			capture()
		elif not head_submerged:
			pulse_request.emit()
	if event is InputEventKey and event.echo: return
	if event.is_action_pressed("jump"): leap()
	elif event.is_action_pressed("dodge"): sprint(_move_vector()+touch_move)
	elif event.is_action_pressed("interact"):
		if not _try_water_exit(true) and not head_submerged:use_request.emit()
	elif event.is_action_pressed("pulse"):
		if not head_submerged:pulse_request.emit()
	elif event.is_action_pressed("cycle_next"): cycle_request.emit(1)
	elif event.is_action_pressed("cycle_prev"): cycle_request.emit(-1)
	elif event.is_action_pressed("refit"):
		if not head_submerged:refit_request.emit()

func _process(dt: float) -> void:
	if active:water_gameplay_tick(dt)

func _physics_land(dt: float,movement: Vector2,probe: Dictionary) -> void:
	var flat := Basis(Vector3.UP, yaw) * Vector3(movement.x, 0, movement.y).limit_length(1.0)
	var scale := 1.0
	var current := Vector2.ZERO
	if water_state==WaterState.WADING:
		scale=lerpf(1.0,.58,clampf((water_depth-WADE_ENTER)/.85,0.0,1.0))
		current=(probe.center as Dictionary).current*.30
	var target := flat*speed*scale
	if fast > 0.0:
		target = dash_vec * speed * 2.4
	target.x+=current.x;target.z+=current.y
	velocity.x = move_toward(velocity.x, target.x, dt * (82.0 if fast > 0.0 else 57.0))
	velocity.z = move_toward(velocity.z, target.z, dt * (82.0 if fast > 0.0 else 57.0))
	velocity.y -= dt * 17.2

func _physics_swim(dt: float,movement: Vector2,probe: Dictionary) -> void:
	var sample: Dictionary = probe.center
	var forward := -camera.global_transform.basis.z
	var right := Basis(Vector3.UP,yaw)*Vector3.RIGHT
	var wish := (right*movement.x+forward*(-movement.y)).limit_length(1.0)
	var swim_speed := minf(3.1,speed*.36)
	if stamina<=.01:swim_speed*=.65
	var stroke := wish*swim_speed
	if fast>0.0:stroke=dash_vec*3.9
	var current: Vector2 = sample.current
	velocity.x=move_toward(velocity.x,stroke.x+current.x,dt*26.0)
	velocity.z=move_toward(velocity.z,stroke.z+current.y,dt*26.0)
	var stroke_vertical := wish.y*15.0
	if Input.is_action_pressed("jump"):stroke_vertical+=10.5
	if stamina<=.01:stroke_vertical*=.25
	var neutral := .74+(.08 if stamina<=.01 else 0.0)
	var vertical_accel := 26.0*(submerged_fraction-neutral)-8.5*velocity.y+stroke_vertical
	velocity.y=clampf(velocity.y+vertical_accel*dt,-2.2,2.2)

func _try_low_step(direction: Vector3) -> void:
	if direction.length_squared()<.01 or _capsule_shape==null or not is_inside_tree():return
	var flat:=Vector3(direction.x,0.0,direction.z).normalized()
	var bottom:=position.y+WATERWAYS.CAPSULE_BOTTOM_OFFSET
	var probe_from:=position+flat*.54+Vector3.UP*.38
	var hit:=get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(probe_from,probe_from+Vector3.DOWN*.42,1,[get_rid()]))
	if hit.is_empty() or hit.normal.y<.55:return
	var rise:=float(hit.position.y)-bottom
	if rise<.018 or rise>.095:return
	var target_origin:=float(hit.position.y)-WATERWAYS.CAPSULE_BOTTOM_OFFSET+.008
	var query:=PhysicsShapeQueryParameters3D.new()
	query.shape=_capsule_shape
	query.transform=Transform3D(Basis.IDENTITY,Vector3(position.x,target_origin,position.z)+Vector3.UP*WATERWAYS.CAPSULE_CENTER_Y)
	query.exclude=[get_rid()]
	if get_world_3d().direct_space_state.intersect_shape(query,1).is_empty():
		position.y=target_origin

func _physics_process(dt: float) -> void:
	if not active:
		return
	yaw += (float(Input.is_physical_key_pressed(KEY_LEFT)) - float(Input.is_physical_key_pressed(KEY_RIGHT))) * dt * 1.85
	yaw -= touch_look.x * dt * 1.65
	pitch = clampf(pitch - touch_look.y * dt * 1.3, -1.33, 1.33)
	var pad_look:=gamepad_look()
	var sens:=float(controls.get("look_sensitivity",1.0))
	var ix:float=-1.0 if bool(controls.get("invert_x",false)) else 1.0
	var iy:float=-1.0 if bool(controls.get("invert_y",false)) else 1.0
	turn_by(pad_look.x*dt*2.3*sens*ix,pad_look.y*dt*1.75*sens*iy)
	rotation.y = yaw
	camera.rotation.x = pitch
	var movement := (_move_vector() + touch_move).limit_length(1.0)
	last_dash = maxf(0.0, last_dash - dt)
	fast = maxf(0.0, fast - dt)
	var probe := _water_probe()
	_update_water_state(probe)
	_water_status(probe)
	var was_grounded:=is_on_floor()
	var down_speed:=maxf(0.,-velocity.y)
	if water_state==WaterState.EXITING:
		_physics_water_exit(dt)
	else:
		if water_state==WaterState.SWIMMING:
			var forward := -camera.global_transform.basis.z
			var right := Basis(Vector3.UP,yaw)*Vector3.RIGHT
			_try_water_exit(false,(right*movement.x+forward*(-movement.y)).limit_length(1.0))
		if water_state==WaterState.SWIMMING:_physics_swim(dt,movement,probe)
		elif water_state!=WaterState.EXITING:_physics_land(dt,movement,probe)
		var before_step:=position
		move_and_slide()
		if water_state==WaterState.DRY or water_state==WaterState.WADING:
			var travelled:=Vector2(position.x-before_step.x,position.z-before_step.z).length()
			if movement.length_squared()>.04 and travelled<speed*dt*.22:
				_try_low_step(Basis(Vector3.UP,yaw)*Vector3(movement.x,0,movement.y))
	probe=_water_probe()
	_update_water_state(probe)
	_water_status(probe)
	_update_lens(dt,was_grounded,down_speed)
	if water_state!=WaterState.SWIMMING and water_state!=WaterState.EXITING and is_on_floor():
		foot += Vector2(velocity.x, velocity.z).length() * dt
		var stride:=lerpf(3.8,2.1,clampf(water_depth/.98,0.0,1.0)) if water_state==WaterState.WADING else 3.8
		if foot > stride:
			foot = 0.0
			took_step.emit()
	_mark_safe()
	if position.y < -15.0:_recover_water()


func _update_lens(dt:float, was_grounded:bool, down_speed:float) -> void:
	# Camera optical offsets do not move the body, muzzle ray, or collision shape.
	if reduced_motion:
		camera.h_offset=0.;camera.v_offset=0.;camera.rotation.z=0.;camera.fov=_base_fov
		return
	var on_ground:=is_on_floor()
	var horizontal_speed:=Vector2(velocity.x,velocity.z).length()
	_stride_phase=fposmod(_stride_phase+dt*horizontal_speed*1.9,TAU)
	var walk:=minf(horizontal_speed/8.,1.)
	if not was_grounded and on_ground and down_speed>2.2:
		_ground_shock=minf(.051,down_speed*.006)
	_ground_shock=lerpf(_ground_shock,0.,1.-exp(-13.*dt))
	_lift_ease=lerpf(_lift_ease,0.,1.-exp(-9.*dt))
	var sprint_factor:=clampf(fast/.23,0.,1.)
	var bob:=Vector2(sin(_stride_phase)*.011,(cos(_stride_phase*2.)-1.)*.009)*walk
	if not on_ground: bob=Vector2.ZERO
	var follow:=1.-exp(-15.*dt)
	camera.h_offset=lerpf(camera.h_offset,bob.x,follow)
	camera.v_offset=lerpf(camera.v_offset,bob.y-_ground_shock-_lift_ease+sprint_factor*.018,follow)
	camera.rotation.z=lerpf(camera.rotation.z,sin(_stride_phase)*walk*.004*(1.-sprint_factor) if on_ground else 0.,follow)
	camera.fov=lerpf(camera.fov,_base_fov+sprint_factor*4.8,1.-exp(-12.*dt))
