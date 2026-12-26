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
var base_fov := 68.0
var hide_peeking := false
var hide_base_yaw := 0.0
var holding_breath := false
var breath_left := 100.0
var boat_free_look := false
var quick_turn_cd := 0.0
var _qt_left := 0.0
var _qt_rate := 0.0
var _lantern_blackout_t := 0.0
var _lantern_blackout_cd := 6.0

func start_quick_turn() -> bool:
	if quick_turn_cd > 0.0 or (locked and not boat_free_look) or hide_peeking:
		return false
	quick_turn_cd = 0.55
	_qt_left = 0.18
	_qt_rate = PI / 0.18
	if host_game != null and host_game.get("input_cfg") != null:
		host_game.input_cfg.rumble(0.18, 0.12, 0.06, 0)
	return true

func _ready():
	collision_layer = 2
	collision_mask = 1
	floor_max_angle = deg_to_rad(50.0)
	floor_snap_length = 0.28
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.height = 1.74
	capsule.radius = 0.28
	shape.shape = capsule
	shape.position.y = 0.87
	add_child(shape)
	cam = Camera3D.new()
	cam.position.y = 1.56
	cam.fov = base_fov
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
	if hide_peeking:
		var rel := wrapf(yaw - hide_base_yaw, -PI, PI)
		yaw = hide_base_yaw + clampf(rel, -0.85, 0.85)
		pitch = clampf(pitch - delta.y * 0.0026 * look_scale, -0.38, 0.38)
	else:
		pitch = clampf(pitch - delta.y * 0.0026 * look_scale, -1.15, 1.10)
	rotation.y = yaw
	cam.rotation.x = pitch

func face(point:Vector3):
	var dir := point-global_position
	yaw = atan2(-dir.x,-dir.z)
	rotation.y = yaw

func _unhandled_input(ev):
	if locked and not hide_peeking and not boat_free_look: return
	if ev is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		if Time.get_ticks_msec()>ignore_look_until and ev.relative.length()<200.0: look_delta(ev.relative)
	if ev is InputEventScreenTouch:
		if ev.pressed:
			if not external_touch_pad and not hide_peeking and not boat_free_look and ev.position.x < get_viewport().get_visible_rect().size.x * 0.46 and touch_walk == -1:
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
		if not external_touch_pad and not hide_peeking and not boat_free_look and touch_walk == ev.index: stick = ((ev.position-touch_origin)/64.0).limit_length()

var step_player:AudioStreamPlayer=null
var _step_wood_stream:AudioStream=null
var _step_mud_stream:AudioStream=null
var _step_water_stream:AudioStream=null
var _evade_stream:AudioStream=null
var _lantern:SpotLight3D=null
var _flicker_t:=0.0
var step_clock:=0.0
var host_game=null
var evade_vel:=Vector3.ZERO
var evade_t:=0.0
var evade_cd:=0.0
var evade_grace_t:=0.0
var evade_roll:=0.0
var _applied_evade_roll:=0.0
var bob_phase:=0.0
var land_dip:=0.0
var was_on_floor:=true
var sprint_fov_off:=0.0
var is_sprinting:=false
var _base_cam_y:=1.56
var last_surface:="wood"

func is_evading() -> bool:
	return evade_grace_t > 0.0

func _detect_surface() -> String:
	var gp := global_position
	if gp.y < -0.58:
		return "water"
	if gp.y < -0.18:
		return "water"
	if gp.x > -8.5 and gp.x < 8.5 and gp.z > -15.5 and gp.z < 13.8:
		return "wood"
	if gp.x < -8.0 and gp.x > -16.8 and gp.z < -0.2 and gp.z > -5.6:
		return "wood"
	if gp.z > 64.0 and gp.x > 2.0 and gp.x < 11.8:
		return "wood"
	if gp.z < -14.0 and gp.z > -24.0 and (absf(gp.x + 5.5) < 1.6 or absf(gp.x - 6.5) < 1.6):
		return "wood"
	if gp.x > 16.0 and gp.x < 34.0 and gp.z > 20.0 and gp.z < 26.0 and gp.y > 0.25:
		return "wood"
	if absf(gp.x) > 16.0 and gp.y > 0.6:
		return "mud"
	if gp.y > 0.45:
		return "wood"
	return "mud"

func try_evade(input_dir: Vector2 = Vector2.ZERO) -> bool:
	if locked or evade_cd > 0.0 or carrying_heavy:
		return false
	if host_game == null:
		return false
	if float(host_game.stamina) < 16.0:
		return false
	host_game.stamina = maxf(0.0, float(host_game.stamina) - 16.0)
	var d := input_dir
	if d.length() < 0.15:
		d = Vector2(float(Input.is_key_pressed(KEY_D)) - float(Input.is_key_pressed(KEY_A)), float(Input.is_key_pressed(KEY_S)) - float(Input.is_key_pressed(KEY_W))) + stick
	var world_dir: Vector3
	if d.length() > 0.15:
		world_dir = (transform.basis * Vector3(d.x, 0.0, d.y)).normalized()
	else:
		# No directional held: crisp backward sidestep escape
		world_dir = transform.basis.z.normalized()
	evade_vel = world_dir * 8.8
	evade_t = 0.22
	evade_cd = 0.95
	evade_grace_t = 0.24
	var right_dot := transform.basis.x.dot(world_dir)
	var red_motion := bool(host_game.get("reduced_motion")) if host_game.get("reduced_motion") != null else false
	if not red_motion:
		evade_roll = clampf(-right_dot * 0.075, -0.075, 0.075)
	if host_game.get("input_cfg") != null:
		host_game.input_cfg.rumble(0.25, 0.20, 0.09)
	if host_game.get("ambience") != null and host_game.ambience.has_method("play_sfx") and ResourceLoader.exists("res://assets/audio/evade_whoosh.ogg"):
		host_game.ambience.play_sfx("res://assets/audio/evade_whoosh.ogg", -9.5, 0.08, 0.05)
	elif step_player != null:
		if _evade_stream == null and ResourceLoader.exists("res://assets/audio/evade_whoosh.ogg"):
			_evade_stream = load("res://assets/audio/evade_whoosh.ogg")
		elif _evade_stream == null and ResourceLoader.exists("res://assets/audio/swing_whoosh.ogg"):
			_evade_stream = load("res://assets/audio/swing_whoosh.ogg")
		if _evade_stream != null:
			step_player.stream = _evade_stream
			step_player.pitch_scale = randf_range(0.95, 1.08)
			step_player.volume_db = -9.5
			step_player.play()
	return true

func _step_audio(dt: float, moving: bool) -> void:
	if host_game == null: return
	if step_player == null:
		step_player = AudioStreamPlayer.new()
		step_player.bus = AudioMix.bus_name("SFX")
		step_player.volume_db = -12.0
		add_child(step_player)
		if ResourceLoader.exists("res://assets/audio/step_wood.ogg"):
			_step_wood_stream = load("res://assets/audio/step_wood.ogg")
		if ResourceLoader.exists("res://assets/audio/step_mud.ogg"):
			_step_mud_stream = load("res://assets/audio/step_mud.ogg")
		if ResourceLoader.exists("res://assets/audio/step_water.ogg"):
			_step_water_stream = load("res://assets/audio/step_water.ogg")
	if moving and is_on_floor() and evade_t <= 0.0:
		step_clock -= dt
		if step_clock <= 0.0:
			step_clock = 0.29 if is_sprinting else 0.42
			last_surface = _detect_surface()
			var st: AudioStream = _step_mud_stream
			if last_surface == "wood":
				st = _step_wood_stream
			elif last_surface == "water" and _step_water_stream != null:
				st = _step_water_stream
			if st != null:
				step_player.stream = st
				step_player.pitch_scale = randf_range(0.91, 1.09)
				step_player.volume_db = (-9.0 if is_sprinting else -12.5) + (1.0 if last_surface == "water" else 0.0)
				step_player.play()
	else:
		step_clock = 0.12

func _physics_process(dt: float) -> void:
	if evade_cd > 0.0: evade_cd = maxf(0.0, evade_cd - dt)
	if evade_grace_t > 0.0: evade_grace_t = maxf(0.0, evade_grace_t - dt)
	if quick_turn_cd > 0.0: quick_turn_cd = maxf(0.0, quick_turn_cd - dt)
	if _qt_left > 0.0:
		var step_dt := minf(dt, _qt_left)
		_qt_left -= step_dt
		yaw = wrapf(yaw + _qt_rate * step_dt, -PI, PI)
		rotation.y = yaw
	if hide_peeking:
		var pad_hb := false
		if host_game != null and host_game.get("input_cfg") != null and not Input.get_connected_joypads().is_empty():
			pad_hb = host_game.input_cfg.is_held("sprint") or host_game.input_cfg.is_held("brace_ward")
		var wants_hb: bool = Input.is_key_pressed(KEY_SHIFT) or touch_sprint or pad_hb
		if wants_hb and breath_left > 1.0:
			holding_breath = true
			breath_left = maxf(0.0, breath_left - 24.0 * dt)
			if breath_left <= 0.0:
				holding_breath = false
				if host_game != null:
					if host_game.ambience and host_game.ambience.has_method("play_sfx"):
						host_game.ambience.play_sfx("res://assets/audio/breath_fear.ogg", -4.0, 0.05, 0.2)
					if host_game.horror:
						host_game.horror.dread = minf(1.0, float(host_game.horror.dread) + 0.20)
					if host_game.get("haunt_director") != null:
						host_game.haunt_director.alert_noise(global_position, 16.0)
		else:
			holding_breath = false
			breath_left = minf(100.0, breath_left + 18.0 * dt)
	else:
		holding_breath = false
		breath_left = minf(100.0, breath_left + 28.0 * dt)
	if locked:
		velocity = Vector3.ZERO
		is_sprinting = false
		if boat_free_look and not Input.get_connected_joypads().is_empty():
			var b_dz := clampf(deadzone, 0.05, 0.45)
			var b_look := Vector2(Input.get_joy_axis(0, JOY_AXIS_RIGHT_X), Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y))
			if b_look.length() > b_dz:
				var bm := clampf((b_look.length() - b_dz) / (1.0 - b_dz), 0.0, 1.0)
				var bc := b_look.normalized() * (bm * bm)
				if invert_y: bc.y = -bc.y
				look_delta(bc * dt * 920.0)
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
	var wants_sprint: bool = (Input.is_key_pressed(KEY_SHIFT) or touch_sprint or pad_sprint) and d.length() > 0.15 and not carrying_heavy
	var can_sprint := true
	if host_game != null and host_game.get("stamina") != null:
		if float(host_game.stamina) <= 2.0: can_sprint = false
		if wants_sprint and can_sprint:
			host_game.stamina = maxf(0.0, float(host_game.stamina) - 6.5 * dt)
	is_sprinting = wants_sprint and can_sprint
	var v := transform.basis * Vector3(d.x,0,d.y)
	var speed := 5.5 if is_sprinting else 3.85
	var host := get_parent()
	var rpg_ref = host.get("rpg") if host else null
	if carrying_heavy:
		speed *= 0.72 * (rpg_ref.carry_speed_mult() if rpg_ref != null and rpg_ref.has_method("carry_speed_mult") else 1.0)
	if host_game != null and host_game.inv != null and host_game.inv.stage == "ch2a3" and float(host_game.surge_clock) >= 0.0 and global_position.y < -0.15:
		speed *= 0.86
	if host and host.has_method("has_skill") and host.has_skill(3):
		speed *= 1.08
	if rpg_ref != null and rpg_ref.has_method("move_speed_mult"):
		speed *= rpg_ref.move_speed_mult()
	if evade_t > 0.0:
		evade_t = maxf(0.0, evade_t - dt)
		var f := evade_t / 0.22
		velocity.x = evade_vel.x * (0.45 + 0.55 * f)
		velocity.z = evade_vel.z * (0.45 + 0.55 * f)
	else:
		velocity.x = move_toward(velocity.x, v.x * speed, dt * 24.0)
		velocity.z = move_toward(velocity.z, v.z * speed, dt * 24.0)
	var on_floor_now := is_on_floor()
	if on_floor_now and not was_on_floor and velocity.y < -3.0:
		land_dip = clampf(velocity.y * 0.008, -0.075, -0.025)
	was_on_floor = on_floor_now
	if not on_floor_now: velocity.y = maxf(velocity.y - 19.6 * dt, -22.0)
	else: velocity.y = -0.15
	_step_audio(dt, d.length() > 0.1)
	if on_floor_now and d.length() > 0.1:
		var space := get_world_3d().direct_space_state
		var fwd: Vector3 = (transform.basis * Vector3(d.x, 0, d.y)).normalized()
		var feet: Vector3 = global_position + Vector3(0, 0.06, 0)
		var ankle_q := PhysicsRayQueryParameters3D.create(feet, feet + fwd * 0.5)
		var ankle_hit: Dictionary = space.intersect_ray(ankle_q)
		if not ankle_hit.is_empty():
			var knee := global_position + Vector3(0, 0.52, 0)
			var knee_q := PhysicsRayQueryParameters3D.create(knee, knee + fwd * 0.5)
			if space.intersect_ray(knee_q).is_empty():
				var atop := feet + fwd * 0.45 + Vector3(0, 0.5, 0)
				var down_q := PhysicsRayQueryParameters3D.create(atop, atop + Vector3(0, -0.9, 0))
				var step_hit: Dictionary = space.intersect_ray(down_q)
				if not step_hit.is_empty():
					var floor_q := PhysicsRayQueryParameters3D.create(global_position + Vector3(0, 0.3, 0), global_position + Vector3(0, -0.6, 0))
					var floor_hit: Dictionary = space.intersect_ray(floor_q)
					var base_y: float = global_position.y
					if not floor_hit.is_empty(): base_y = (floor_hit["position"] as Vector3).y
					var rise: float = (step_hit["position"] as Vector3).y - base_y
					if rise > 0.04 and rise < 0.46:
						global_position.y += rise + 0.03
	move_and_slide()

func _process(dt: float) -> void:
	if _lantern:
		_flicker_t += dt * 9.0
		var red_m := host_game != null and bool(host_game.get("reduced_motion"))
		var high_b: bool = host_game != null and host_game.get("rpg") != null and bool(host_game.rpg.lantern_high_beam)
		var base_e := 3.2 if high_b else 1.6
		var bonus := 0.0
		if host_game != null and host_game.get("torch_dazzle_t") != null and float(host_game.torch_dazzle_t) > 0.0:
			bonus = 2.4 * clampf(float(host_game.torch_dazzle_t) / 0.65, 0.0, 1.0)
		var danger := false
		if host_game != null:
			if host_game.get("rush_state") != null and int(host_game.rush_state) in [1, 2]:
				danger = true
			elif host_game.get("haunt_director") != null and host_game.haunt_director.is_any_ghost_close(global_position, 8.5):
				danger = true
		var flick_mult := 1.0
		if danger:
			_lantern_blackout_cd -= dt
			if _lantern_blackout_t > 0.0:
				_lantern_blackout_t = maxf(0.0, _lantern_blackout_t - dt)
				flick_mult = 0.42 if red_m else 0.14
			elif _lantern_blackout_cd <= 0.0:
				_lantern_blackout_cd = randf_range(5.5, 9.5)
				_lantern_blackout_t = 0.32
			else:
				flick_mult = 0.85 if red_m else clampf(0.65 + 0.35 * sin(_flicker_t * 4.3), 0.35, 1.05)
		_lantern.light_energy = (base_e + sin(_flicker_t) * 0.08 + sin(_flicker_t * 2.7) * 0.05) * flick_mult + bonus
	if cam != null:
		var red_motion := host_game != null and bool(host_game.get("reduced_motion"))
		# Net-zero evade camera roll
		cam.rotation.z -= _applied_evade_roll
		evade_roll = lerpf(evade_roll, 0.0, minf(1.0, dt * 11.0))
		_applied_evade_roll = 0.0 if red_motion else evade_roll
		cam.rotation.z += _applied_evade_roll
		# Headbob & landing dip
		var hspd := Vector2(velocity.x, velocity.z).length()
		var bob := 0.0
		if not red_motion and not locked and is_on_floor() and hspd > 0.35:
			bob_phase += dt * (11.5 if is_sprinting else 7.6)
			bob = sin(bob_phase) * (0.042 if is_sprinting else 0.024)
		land_dip = lerpf(land_dip, 0.0, minf(1.0, dt * 10.0))
		cam.position.y = _base_cam_y + bob + land_dip
		# Dynamic sprint FOV (coordinates cleanly with melee FOV kick and user base_fov)
		var want_fov_off := (3.5 if (is_sprinting and not red_motion and not locked) else 0.0)
		sprint_fov_off = lerpf(sprint_fov_off, want_fov_off, minf(1.0, dt * 7.5))
		var kick_fov: float = float(host_game.vm_fov_kick) if (host_game != null and host_game.get("vm_fov_kick") != null) else 0.0
		cam.fov = base_fov + sprint_fov_off + kick_fov
