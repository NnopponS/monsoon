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
	if active and is_on_floor():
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
	if active and last_dash <= 0.0:
		# Shift / touch Dash use the direction already held at press time,
		# just as a pad dodge does. Lock it for the duration of the burst.
		if stick.is_zero_approx():
			stick=_move_vector()+touch_move
		if stick.length_squared()>.025:
			dash_vec=Basis(Vector3.UP,yaw)*Vector3(stick.x,0,stick.y).normalized()
		else:
			dash_vec=Vector3(sin(-yaw),0,-cos(yaw))
		fast = 0.23
		last_dash = dash_delay
		dashed.emit()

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
			if active: pulse_request.emit()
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
		else:
			pulse_request.emit()
	if event is InputEventKey and event.echo: return
	if event.is_action_pressed("jump"): leap()
	elif event.is_action_pressed("dodge"): sprint(_move_vector()+touch_move)
	elif event.is_action_pressed("interact"): use_request.emit()
	elif event.is_action_pressed("pulse"): pulse_request.emit()
	elif event.is_action_pressed("cycle_next"): cycle_request.emit(1)
	elif event.is_action_pressed("cycle_prev"): cycle_request.emit(-1)
	elif event.is_action_pressed("refit"): refit_request.emit()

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
	var movement := _move_vector() + touch_move
	var flat := Basis(Vector3.UP, yaw) * Vector3(movement.x, 0, movement.y).limit_length(1.0)
	last_dash = maxf(0.0, last_dash - dt)
	fast = maxf(0.0, fast - dt)
	var target := flat * speed
	if fast > 0.0:
		target = dash_vec * speed * 2.4
	velocity.x = move_toward(velocity.x, target.x, dt * (82.0 if fast > 0.0 else 57.0))
	velocity.z = move_toward(velocity.z, target.z, dt * (82.0 if fast > 0.0 else 57.0))
	velocity.y -= dt * 17.2
	var was_grounded:=is_on_floor()
	var down_speed:=maxf(0.,-velocity.y)
	move_and_slide()
	_update_lens(dt,was_grounded,down_speed)
	if is_on_floor():
		foot += Vector2(velocity.x, velocity.z).length() * dt
		if foot > 3.8:
			foot = 0.0
			took_step.emit()
	if position.y < -15.0:
		position.y = 2.0
		velocity = Vector3.ZERO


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
