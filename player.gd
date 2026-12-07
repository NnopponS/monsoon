extends CharacterBody3D
signal use_request
signal pulse_request
signal took_step
signal dashed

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
	camera.fov = 80
	camera.far = 390.0
	add_child(camera)
	camera.current = true

func capture() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func release() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func turn_by(dx: float, dy: float) -> void:
	yaw -= dx
	pitch = clampf(pitch - dy, -1.33, 1.33)

func leap() -> void:
	if active and is_on_floor():
		velocity.y = 5.3

func sprint() -> void:
	if active and last_dash <= 0.0:
		dash_vec = Vector3(sin(-yaw), 0, -cos(yaw))
		fast = 0.23
		last_dash = dash_delay
		dashed.emit()

func _input(event: InputEvent) -> void:
	if not active:
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		turn_by(event.relative.x * 0.0025, event.relative.y * 0.0025)
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
			capture()
		else:
			pulse_request.emit()
	if event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_E: use_request.emit()
			KEY_F: pulse_request.emit()
			KEY_SPACE: leap()
			KEY_SHIFT: sprint()

func _physics_process(dt: float) -> void:
	if not active:
		return
	var x := float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A))
	var z := float(Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN)) - float(Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP))
	yaw += (float(Input.is_physical_key_pressed(KEY_LEFT)) - float(Input.is_physical_key_pressed(KEY_RIGHT))) * dt * 1.85
	yaw -= touch_look.x * dt * 1.65
	pitch = clampf(pitch - touch_look.y * dt * 1.3, -1.33, 1.33)
	rotation.y = yaw
	camera.rotation.x = pitch
	var movement := Vector2(x, z) + touch_move
	var flat := Basis(Vector3.UP, yaw) * Vector3(movement.x, 0, movement.y).limit_length(1.0)
	last_dash = maxf(0.0, last_dash - dt)
	fast = maxf(0.0, fast - dt)
	var target := flat * speed
	if fast > 0.0:
		target = dash_vec * speed * 2.4
	velocity.x = move_toward(velocity.x, target.x, dt * (82.0 if fast > 0.0 else 57.0))
	velocity.z = move_toward(velocity.z, target.z, dt * (82.0 if fast > 0.0 else 57.0))
	velocity.y -= dt * 17.2
	move_and_slide()
	if is_on_floor():
		foot += Vector2(velocity.x, velocity.z).length() * dt
		if foot > 3.8:
			foot = 0.0
			took_step.emit()
	if position.y < -15.0:
		position.y = 2.0
		velocity = Vector3.ZERO
