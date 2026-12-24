extends CharacterBody3D
var cam:Camera3D
var locked := true
var stick := Vector2.ZERO
var yaw := 0.0
var pitch := 0.0
var touch_look := -1
var touch_walk := -1
var carrying_heavy := false
var ignore_look_until := 0
var look_scale := 1.0
var touch_origin := Vector2.ZERO
var touch_sprint := false
var external_touch_pad := false
var invert_y := false
var deadzone := 0.15

func _ready():
	collision_layer = 2
	collision_mask = 1
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.height = 1.74
	capsule.radius = 0.28
	shape.shape = capsule
	shape.position.y = 0.87
	add_child(shape)
	cam = Camera3D.new()
	cam.position.y = 1.56
	cam.fov = 68
	cam.near = 0.07
	add_child(cam)
	cam.current = true
	# Aom's storm lantern rides with the party — warm focused cone, small ambient fill.
	# without it the night village reads as flat black; horror needs visible shadows.
	var lamp := SpotLight3D.new()
	lamp.name = "party_lantern"
	lamp.light_color = Color(1.0, 0.82, 0.6)
	lamp.light_energy = 1.6
	lamp.spot_range = 11.0
	lamp.spot_angle = 42.0
	lamp.spot_attenuation = 1.1
	lamp.shadow_enabled = false
	lamp.position = Vector3(0.22, -0.08, 0.05)
	cam.add_child(lamp)
	var fill := OmniLight3D.new()
	fill.name = "lantern_fill"
	fill.light_color = Color(1.0, 0.75, 0.5)
	fill.light_energy = 0.28
	fill.omni_range = 4.5
	fill.omni_attenuation = 1.2
	fill.shadow_enabled = false
	fill.position = Vector3(0, -0.15, 0.3)
	cam.add_child(fill)
	_lantern = lamp

func look_delta(delta:Vector2):
	yaw -= delta.x * 0.0026 * look_scale
	pitch = clampf(pitch - delta.y * 0.0026 * look_scale, -1.15, 1.10)
	rotation.y = yaw
	cam.rotation.x = pitch

func face(point:Vector3):
	var dir := point-global_position
	yaw = atan2(-dir.x,-dir.z)
	rotation.y = yaw

func _unhandled_input(ev):
	if locked: return
	if ev is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		if Time.get_ticks_msec()>ignore_look_until and ev.relative.length()<200.0: look_delta(ev.relative)
	if ev is InputEventScreenTouch:
		if ev.pressed:
			if not external_touch_pad and ev.position.x < get_viewport().get_visible_rect().size.x * 0.46 and touch_walk == -1:
				touch_walk = ev.index
				touch_origin = ev.position
			elif touch_look == -1: touch_look = ev.index
		else:
			if touch_walk == ev.index:
				touch_walk = -1
				stick = Vector2.ZERO
			if touch_look == ev.index: touch_look = -1
	if ev is InputEventScreenDrag:
		if touch_look == ev.index: look_delta(ev.relative * 2.0)
		if not external_touch_pad and touch_walk == ev.index: stick = ((ev.position-touch_origin)/64.0).limit_length()

var step_player:AudioStreamPlayer=null
var _lantern:SpotLight3D=null
var _flicker_t:=0.0
var step_clock:=0.0
var host_game=null

func _step_audio(dt,moving:bool):
	if host_game==null:return
	if step_player==null:
		step_player=AudioStreamPlayer.new()
		step_player.bus=AudioMix.bus_name("SFX")
		step_player.volume_db=-12.0
		add_child(step_player)
	if moving and is_on_floor():
		step_clock-=dt
		if step_clock<=0.0:
			step_clock=0.42
			var on_wood:bool=global_position.x>-8.5 and global_position.x<8.5 and global_position.z>-15.5 and global_position.z<13.8
			var path:="res://assets/audio/step_wood.ogg" if on_wood else "res://assets/audio/step_mud.ogg"
			if ResourceLoader.exists(path):
				step_player.stream=load(path)
				step_player.pitch_scale=randf_range(0.92,1.08)
				step_player.play()
	else:
		step_clock=0.12

func _physics_process(dt):
	if locked:
		velocity = Vector3.ZERO
		return
	var keyturn:=float(Input.is_key_pressed(KEY_R))-float(Input.is_key_pressed(KEY_Q))
	if keyturn!=0.0: look_delta(Vector2(keyturn*dt*750.0,0))
	var d := Vector2(float(Input.is_key_pressed(KEY_D))-float(Input.is_key_pressed(KEY_A)),float(Input.is_key_pressed(KEY_S))-float(Input.is_key_pressed(KEY_W))) + stick
	d += Input.get_vector("ui_left","ui_right","ui_up","ui_down")
	var pad_sprint := false
	var ids := Input.get_connected_joypads()
	if not ids.is_empty():
		var id:int=ids[0]
		var dz:=clampf(deadzone,0.05,0.45)
		var move := Vector2(Input.get_joy_axis(id,JOY_AXIS_LEFT_X),Input.get_joy_axis(id,JOY_AXIS_LEFT_Y))
		var mlen:=move.length()
		if mlen>dz:
			d += move.normalized() * clampf((mlen-dz)/(1.0-dz),0.0,1.0)
		var look := Vector2(Input.get_joy_axis(id,JOY_AXIS_RIGHT_X),Input.get_joy_axis(id,JOY_AXIS_RIGHT_Y))
		var llen:=look.length()
		if llen>dz:
			var mag:=clampf((llen-dz)/(1.0-dz),0.0,1.0)
			var curved:=look.normalized() * (mag * mag)
			if invert_y: curved.y = -curved.y
			look_delta(curved*dt*920.0)
		if host_game!=null and host_game.get("input_cfg")!=null:
			pad_sprint=host_game.input_cfg.is_held("sprint")
	d = d.limit_length()
	var v := transform.basis * Vector3(d.x,0,d.y)
	var speed := 5.5 if (Input.is_key_pressed(KEY_SHIFT) or touch_sprint or pad_sprint) else 3.85
	var host := get_parent()
	var rpg_ref = host.get("rpg") if host else null
	# a dead person's bundle rides on the shoulder, not in the pocket — no sprinting with it
	if carrying_heavy:
		speed *= 0.72 * (rpg_ref.carry_speed_mult() if rpg_ref != null and rpg_ref.has_method("carry_speed_mult") else 1.0)
	# light-feet skill: a tested walker moves faster through mud and panic alike
	if host and host.has_method("has_skill") and host.has_skill(3):
		speed *= 1.08
	if rpg_ref != null and rpg_ref.has_method("move_speed_mult"):
		speed *= rpg_ref.move_speed_mult()
	velocity.x = move_toward(velocity.x,v.x*speed,dt*24)
	velocity.z = move_toward(velocity.z,v.z*speed,dt*24)
	if not is_on_floor(): velocity.y = maxf(velocity.y-19.6*dt,-22.0)
	else: velocity.y = -0.15
	_step_audio(dt,d.length()>0.1)
	# auto-step: stairs and thresholds are part of daily village life — the walker
	# must rise onto steps up to shin height instead of treating them as walls
	if is_on_floor() and d.length()>0.1:
		var space:=get_world_3d().direct_space_state
		var fwd:Vector3=(transform.basis*Vector3(d.x,0,d.y)).normalized()
		var feet:Vector3=global_position+Vector3(0,0.06,0)
		var ankle_q:=PhysicsRayQueryParameters3D.create(feet,feet+fwd*0.5)
		var ankle_hit:Dictionary=space.intersect_ray(ankle_q)
		if not ankle_hit.is_empty():
			var knee:=global_position+Vector3(0,0.52,0)
			var knee_q:=PhysicsRayQueryParameters3D.create(knee,knee+fwd*0.5)
			if space.intersect_ray(knee_q).is_empty():
				var atop:=feet+fwd*0.45+Vector3(0,0.5,0)
				var down_q:=PhysicsRayQueryParameters3D.create(atop,atop+Vector3(0,-0.9,0))
				var step_hit:Dictionary=space.intersect_ray(down_q)
				if not step_hit.is_empty():
					# measure against the actual floor underfoot, not the body origin —
					# the capsule origin floats above the feet and skews small rises
					var floor_q:=PhysicsRayQueryParameters3D.create(global_position+Vector3(0,0.3,0),global_position+Vector3(0,-0.6,0))
					var floor_hit:Dictionary=space.intersect_ray(floor_q)
					var base_y:float=global_position.y
					if not floor_hit.is_empty(): base_y=(floor_hit["position"] as Vector3).y
					var rise:float=(step_hit["position"] as Vector3).y-base_y
					if rise>0.04 and rise<0.46:
						global_position.y+=rise+0.03
	move_and_slide()

func _process(dt):
	if _lantern:
		_flicker_t+=dt*9.0
		_lantern.light_energy=1.6+sin(_flicker_t)*0.08+sin(_flicker_t*2.7)*0.05
