extends CharacterBody3D
## Living interference on a damaged recording, not a human or religious figure.
## Pulse damage returns true only on the first hit that disperses the echo.
signal defeated(world_at: Vector3, strength: int)
signal strike(damage: float)
## Emitted once after the prior marked attack is resolved, while the boss
## itself is unable to strike. Other enemies in the yard remain active.
signal boss_phase_changed(phase:int, safe_window:float)
signal boss_attack_telegraphed(cue:String)
signal sentinel_cue(cue:String)
# Ordinary-form combat vocalization. These are authority-side notifications;
# cosmetic co-op replicas replay warning geometry through apply_warning() and
# never enter _begin_warn(), so connecting these signals does not double-fire
# in a guest room. `echo_hit` is emitted for non-lethal and lethal pulse hits,
# while `strike_landed` mirrors `strike` with enough position data for audio.
signal attack_telegraphed(cue:String, world_at:Vector3)
signal echo_hit(world_at:Vector3, lethal:bool)
signal strike_landed(world_at:Vector3, damage:float)

# Move is synchronized with co-op; its four existing numeric values are stable.
enum Move { SEEK, WARN, DIVE, REST }
enum Pattern { MOTH_DART, REEL_MARK, SHELL_WAVE, DIAL_BEAM, FLOOD_FAN, CHANNEL_RING, CHANNEL_RUSH, FLOOD_DART }
enum Warning { CIRCLE, LANE, FAN, ANNULUS }
const DIFFICULTY := preload("res://src/systems/difficulty.gd")
const TACTICAL := preload("res://src/systems/tactical_combat.gd")
const SENTINEL_LOCK_BEAT := .62
const SENTINEL_BROKEN_REST := 1.38
const FAN_HALF := 0.96
const CHANNEL_SAFE := 0.46
const BOSS_PHASE_HP := .55
const BOSS_SHIFT_TIME := 1.85
const BOSS_PARTY_HP := [1.00,1.38,1.72,2.00]
const ELASTIC_TIP := 0.80
const TITLES := ["Splice moth", "Reel skater", "Carrier shell", "The dead channel", "Dial sentinel", "Flood ribbon"]
const PALETTE := [Color("#ffd783"), Color("#74dfdd"), Color("#ff9e9a"), Color("#f6e9bd"),Color("#bda0ff"),Color("#a7ef96")]
const WAKE_DISTANCE := 52.0
const HOME_DRIFT := 16.0
const RETURN_GRACE := 1.65
# Atmosphere discovers actors through this lightweight group; gameplay code
# does not need to know whether an audio service exists in a fixture.
const AUDIO_GROUP := &"monsoon_echo"
var kind := 0
var strength := 1
var health := 38.0
var max_health := 38.0
var target: Node3D
var _mode := Move.SEEK
var _clock := 0.0
var _phase := 0.0
var _delay := 0.0
var _attack := 0
var _cycle := 0
var _charged_phase := false
var _sentinel_broken := false
var _tactical: Dictionary = {}
var _hit_report: Dictionary = {}
var _sentinel_lock_cued := false
var _remote_sentinel_beat := -1
var _counter_ring:MeshInstance3D
var _boss_phase_number := 1
var _boss_shift_yoke := false
var _replica_phase := 0
var _replica_shifting := false
var _warning_shape := Warning.CIRCLE
var _warning_yaw := 0.0
var _attack_origin := Vector3.ZERO
var _attack_extent := Vector3.ONE
var _dash_length := 0.0
var _dash_travel := 0.0
var _spent := false
var _alive := false
var _impact := 0.0
var _aim := Vector3.FORWARD
var _home := Vector3.ZERO
var _rotor := -1
var _skeleton: Skeleton3D
var _skinned_hull: MeshInstance3D
var _root_bone := -1
var _body: Node3D
var _marker: MeshInstance3D
var _lens: MeshInstance3D
var _wings: Array[int] = []
var _hinges: Array[int] = []
var _dial_angle := 0.0
var _warning_mat: StandardMaterial3D
var _charge_band: MeshInstance3D
var _charging_visual := false
var _glow: StandardMaterial3D
var _turn_side := 1.0
var _detour := 0.0
var _wake := false
var _rules: Dictionary = {}

func _ready() -> void:
	add_to_group(AUDIO_GROUP)
	collision_layer = 2
	collision_mask = 1
	floor_snap_length = 0.5
	set_physics_process(false)
	var shape := CapsuleShape3D.new()
	shape.radius = 0.42
	shape.height = 1.64
	var collision := CollisionShape3D.new()
	collision.position.y = 0.86
	collision.shape = shape
	add_child(collision)

func _coerce_rules(profile:Variant) -> Dictionary:
	if profile is Dictionary: return DIFFICULTY.sanitize(profile)
	return DIFFICULTY.profile_for(profile)

# Scaling helpers are deliberately centralized so archetype math stays readable
# and Standard's all-1.0 multipliers preserve the pre-difficulty baseline.
func _rule(key:String) -> float:
	return float(_rules.get(key,1.0))

func _health_scale() -> float:
	return _rule("boss_hp_mult" if kind==3 else "enemy_hp_mult")

func _damage_scale() -> float:
	return _rule("boss_damage_mult" if kind==3 else "enemy_damage_mult")

func _speed_scale() -> float:
	# The profile schema deliberately has no boss speed multiplier.
	return 1.0 if kind==3 else _rule("enemy_speed_mult")

func _telegraph_scale() -> float:
	return _rule("telegraph_mult")

func _recovery_scale() -> float:
	return _rule("recovery_mult")

func _initial_delay_scale() -> float:
	return _rule("initial_delay_mult")

func _wake_scale() -> float:
	return _rule("wake_distance_mult")

func _base_health() -> float:
	return float([27,33,53,112,44,39][kind]) + float(mini(strength-1,20))*(8.0 if kind!=3 else 12.0)

func _scaled_health(party_size:int) -> float:
	var base:=_base_health()
	if kind==3:
		# Snapshot the party at encounter start. A late join/reconnect cannot
		# heal, shrink or instantly phase-shift an already active boss. Keep the
		# legacy rounded party value as the baseline, then apply difficulty exactly.
		base=roundf(base*float(BOSS_PARTY_HP[clampi(party_size,1,BOSS_PARTY_HP.size())-1]))
	return base*_health_scale()

func _base_speed() -> float:
	return float([3.45,2.45,2.15,3.15,2.65,4.15][kind]) + minf(1.15,float(strength-1)*0.11)

func _movement_speed() -> float:
	return _base_speed()*_speed_scale()

func _base_strike_damage() -> float:
	return float([6,8,11,14,10,8][kind])+minf(12.0,float(strength-1)*1.2)

func _strike_damage() -> float:
	# The charged boss bonus is part of the archetype strike being scaled.
	var damage:=_base_strike_damage()+(2.0 if _charged_phase else 0.0)
	return damage*_damage_scale()

func _telegraph_time(seconds:float) -> float:
	return seconds*_telegraph_scale()

func _recovery_time(seconds:float) -> float:
	return seconds*_recovery_scale()

func _attack_gate_time(seconds:float) -> float:
	var scale:=_recovery_scale()
	if kind in [1,4]: scale*=_rule("ranged_delay_mult")
	return seconds*scale

func _initial_delay_time(seconds:float) -> float:
	return seconds*_initial_delay_scale()

func _wake_distance(with_hysteresis:bool=false) -> float:
	return (WAKE_DISTANCE+(14.0 if with_hysteresis else 0.0))*_wake_scale()

# The optional profile may be a stable ID ("story"/"standard"/"survival") or a
# complete rules dictionary. Omitting it preserves the legacy/co-op call signature.
func setup(who:Node3D, power:int, form:int, party_size:int=1, profile:Variant=null) -> void:
	target = who
	strength = maxi(1, power)
	kind = clampi(form, 0, 5)
	_rules=_coerce_rules(profile)
	max_health = _scaled_health(party_size)
	health = max_health
	_alive = true
	_mode = Move.SEEK
	_clock = 0.0
	_impact = 0.0
	_cycle = 0
	_charged_phase = false
	_sentinel_broken = false
	_tactical = {} if kind==3 else TACTICAL.state_for_kind(kind)
	_hit_report = {}
	_sentinel_lock_cued = false
	_remote_sentinel_beat = -1
	_boss_phase_number = 1
	_boss_shift_yoke = false
	_replica_phase = 0
	_replica_shifting = false
	_home = position
	_turn_side = -1.0 if int(absf(_home.x + _home.z)) % 2 == 0 else 1.0
	_phase = fmod(absf(_home.x * 0.48 + _home.z * 0.72), TAU)
	_delay = _initial_delay_time(0.45 + 0.07 * _phase)
	if not is_instance_valid(_body):
		_build_shape()
	set_physics_process(true)

func tactical_snapshot() -> Dictionary:
	return {} if kind==3 else TACTICAL.serialize_state(_tactical,kind)

func apply_tactical_snapshot(snapshot:Variant) -> void:
	if kind!=3 and snapshot is Dictionary:
		var typed_snapshot:Dictionary=snapshot.duplicate(true)
		typed_snapshot["kind"]=kind
		_tactical=TACTICAL.sanitize_state(typed_snapshot,kind)

func last_hit() -> Dictionary:
	return _hit_report.duplicate(true)

func hit_with_tool(damage:float, family:String, context:Dictionary={}) -> Dictionary:
	if not _alive or damage <= 0.0 or not is_finite(damage):
		return {"outcome":"resist","family":TACTICAL.family_id(family),"damage":0.0,"tags":[],"defeated":false}
	var defeated_now := hit(damage,family,context)
	var report := last_hit()
	report["defeated"] = defeated_now
	return report

func hit(damage: float, family: String="generic", context: Dictionary={}) -> bool:
	if not _alive or damage <= 0.0 or not is_finite(damage):
		return false
	var dealt := damage
	var outcome := "damage"
	var used_family := TACTICAL.family_id(family)
	var tags: Array = []
	if kind!=3:
		var attack_state := "seek"
		match _mode:
			Move.WARN: attack_state = "warn"
			Move.DIVE: attack_state = "dive"
			Move.REST: attack_state = "rest"
		var counter_window := sentinel_beat()==1 or (_mode==Move.WARN and _clock<=SENTINEL_LOCK_BEAT)
		var tactical_context := {"attack_state":attack_state,"counter_window":counter_window,"max_health":max_health}
		for key in context.keys():
			tactical_context[key]=context[key]
		var resolved: Dictionary = TACTICAL.resolve_hit(_tactical,family,damage,tactical_context)
		_tactical = resolved["state"]
		dealt = float(resolved["damage"])
		outcome = str(resolved["outcome"])
		used_family = str(resolved["family"])
		tags = resolved["tags"]
	_hit_report={"outcome":outcome,"family":used_family,"damage":dealt,"tags":tags.duplicate()}
	health = maxf(0.0, health - dealt)
	_impact = .26 if outcome in ["stagger","interrupt"] or tags.has("sheath_broken") or tags.has("bound") else .18
	_wake = true
	echo_hit.emit(global_position+Vector3.UP*.85,health<=0.0)
	if health > 0.0:
		# The dial sentinel keeps its stricter authored lock/cassette counter.
		# Other rhythm guards use the generic interrupt outcome immediately.
		if outcome=="interrupt" and kind!=4 and _mode in [Move.WARN,Move.DIVE]:
			_finish_attack()
			_clock=maxf(_clock,_recovery_time(.72))
			_delay=maxf(_delay,_attack_gate_time(.95))
		elif outcome=="stagger" or tags.has("sheath_broken") or tags.has("bound"):
			_delay=maxf(_delay,_attack_gate_time(.42))
		# A single existing aimed tool pulse shorts the dial only while its hand
		# is latched at twelve. A lethal shot is a defeat, never a second reward.
		if _remote_sentinel_beat<0 and sentinel_beat()==1:
			_finish_attack()
			_sentinel_broken=true
			_clock=_recovery_time(SENTINEL_BROKEN_REST)
			_delay=maxf(_delay,_attack_gate_time(SENTINEL_BROKEN_REST+.45))
			_show_sentinel_beat(2)
			sentinel_cue.emit("cassette")
		return false
	_alive = false
	if is_instance_valid(_counter_ring):_counter_ring.visible=false
	set_physics_process(false)
	_marker.visible = false
	_set_charge(false)
	collision_layer = 0
	collision_mask = 0
	defeated.emit(global_position, strength)
	# Preserve a brief visible folding silhouette, but never attack or pay out twice.
	if not is_queued_for_deletion() and is_inside_tree():
		var t := create_tween().set_parallel(true)
		t.tween_property(_body, "scale", Vector3(0.08, 1.5, 0.08), 0.14)
		t.tween_property(_body, "position:y", 1.56, 0.14)
		t.chain().tween_callback(queue_free)
	return true

# Re-home only abandoned solo receiver/district patrols, never room actors,
# finale waves, or the optional pump trial. Keep the actor, wounds and reward.
func _should_sleep(dist:float)->bool:
	if dist<=_wake_distance(_wake):return false
	if not _wake or kind==3 or _horizontal_distance(position,_home)<=HOME_DRIFT:return true
	if get_meta("region","") not in ["market","school","pump","tower"] and not has_meta("area"):return true
	var session:=target.get_parent()
	if session!=null and "coop" in session:
		var room=session.get("coop")
		if is_instance_valid(room) and (room.host() or room.guest()):return true
	var host_space:=get_parent_node_3d()
	var home_world:=host_space.to_global(_home) if host_space else _home
	# If the player doubled back, let the echo find them on foot instead
	# of popping into view at the receiver. No attack is in range yet.
	if _horizontal_distance(target.global_position,home_world)<=_wake_distance():return false
	position=_home+Vector3.UP*.12
	velocity=Vector3.ZERO
	_detour=0.
	_delay=maxf(_delay,RETURN_GRACE)
	_sentinel_broken=false
	if kind==4:_counter_ring.visible=false
	return true

func _physics_process(dt: float) -> void:
	if not _alive or not can_process():
		return
	if not is_instance_valid(target) or not target.is_inside_tree():
		# A disconnected co-op target cancels its committed strike. Enter a
		# normal reset so the host can select a new target instead of freezing.
		if _mode==Move.WARN or _mode==Move.DIVE: _finish_attack()
		velocity=Vector3.ZERO
		return
	var toward := target.global_position - global_position
	toward.y = 0
	var dist := toward.length()
	if _should_sleep(dist):
		if _mode != Move.SEEK:
			_mode = Move.SEEK
			_marker.visible = false
			_set_charge(false)
		_wake = false
		velocity.x = 0.0
		velocity.z = 0.0
		# Let distant actors settle on uneven terrain without expensive visual ticks.
		if not is_on_floor():
			velocity = Vector3(0.0, maxf(-24.0, velocity.y - dt * 17.0), 0.0)
			move_and_slide()
		return
	_wake = true
	_phase += dt
	_impact = maxf(0.0, _impact - dt)
	_delay = maxf(0.0, _delay - dt)
	_clock = maxf(0.0, _clock - dt)
	if kind==4 and not _sentinel_lock_cued and sentinel_beat()==1:
		_sentinel_lock_cued=true
		sentinel_cue.emit("switch")
	if kind==3 and _boss_phase_number==1 and _boss_final() and _mode in [Move.SEEK,Move.REST]:
		_enter_boss_second_phase()
	var heading := toward / maxf(dist, 0.001)
	if (_mode == Move.SEEK or _mode == Move.REST) and heading.length_squared() > 0.05:
		rotation.y = lerp_angle(rotation.y, atan2(heading.x, heading.z), minf(1.0, dt * 9.0))
	var travel := Vector3.ZERO
	match _mode:
		Move.SEEK:
			var attack_id := _choose_attack(dist)
			var reach := _attack_reach(attack_id)
			var speed := _movement_speed()
			var tangent := Vector3(-heading.z, 0, heading.x) * _turn_side
			if kind == 4:
				travel=(tangent*0.29+heading*clampf((dist-7.1)*0.66,-1.0,1.0)).limit_length(1.0)*speed
			elif kind == 5 and dist < 8.5:
				var approach := .65 if attack_id==Pattern.FLOOD_FAN else .39
				travel=(tangent*.71+heading*approach).normalized()*speed
			elif kind == 1 and dist < 10.5:
				travel = (tangent + heading * clampf((dist - 6.8) * 0.5, -1.4, 0.8)).normalized() * speed
			else:
				travel = (heading + tangent * sin(_phase * 2.1) * (0.27 if kind == 0 else 0.08)).normalized() * speed
			_detour = maxf(0.0, _detour - dt)
			if _detour > 0.0:
				travel = (tangent * 1.4 + heading * 0.2).normalized() * speed
			if _delay <= 0.0 and dist < reach and _clear_line():
				_begin_warn(attack_id, heading)
				travel = Vector3.ZERO
		Move.WARN:
			if _clock <= 0.0:
				if _is_dash(_attack):
					_mode = Move.DIVE
					_clock = _dash_length / _dash_speed()
					_dash_travel = 0.0
					# Keep the committed lane on the ground during movement.
				else:
					if _inside_telegraph(target.global_position) and _clear_line():
						_strike_once()
					_finish_attack()
		Move.DIVE:
			var length := minf(_dash_speed()*dt,maxf(0.0,_dash_length-_dash_travel))
			if _dash_can_hit(target.global_position) and _clear_line():
				_strike_once()
			if length<=.0001 or is_on_wall() or _spent or _clock<=0.0:
				_finish_attack()
			else:
				travel = _aim * (length / maxf(dt,.0001))
				_dash_travel += length
		Move.REST:
			if _clock <= 0.0:
				_mode = Move.SEEK
				_boss_shift_yoke = false
	# A lethal strike can synchronously open the death screen and disable our
	# encounter root, removing its bodies from physics space mid-callback.
	if not can_process(): return
	velocity.x = travel.x
	velocity.z = travel.z
	velocity.y = maxf(-28.0, velocity.y - dt * 17.0)
	move_and_slide()
	if _mode == Move.SEEK and is_on_wall() and _detour <= 0.0:
		_detour = 0.85
	if global_position.y < -18.0:
		global_position = _home + Vector3.UP
		velocity = Vector3.ZERO
	_animate(dt)

# 0 ordinary tracking, 1 stable white ring/needle latch, 2 broken dial.
# A remote copy can display the beat but cannot make a cast authoritative.
func sentinel_beat()->int:
	if kind!=4 or not _alive:return 0
	if _remote_sentinel_beat>=0:return _remote_sentinel_beat
	if _mode==Move.WARN and _attack==Pattern.DIAL_BEAM and _clock>0.0 and _clock<=SENTINEL_LOCK_BEAT:return 1
	if _mode==Move.REST and _sentinel_broken:return 2
	return 0

func apply_sentinel_beat(beat:int)->void:
	if kind==4 and not is_physics_processing():
		_remote_sentinel_beat=clampi(beat,0,2)
		_show_sentinel_beat(_remote_sentinel_beat)

func _show_sentinel_beat(beat:int)->void:
	if not is_instance_valid(_counter_ring):return
	_counter_ring.visible=beat==1
	_lens.material_override=_counter_glass if beat==1 else (_boss_rest_bead if beat==2 else (_warning_mat if _mode==Move.WARN else _glow))
	if beat==1:
		_lens.scale=_lens_size*1.65
		_charge_band.visible=false

func _boss_final() -> bool:
	return health <= max_health*BOSS_PHASE_HP

func boss_phase() -> int:
	return _replica_phase if _replica_phase>0 else _boss_phase_number

func boss_shift_active() -> bool:
	return _replica_shifting if _replica_phase>0 else (_boss_shift_yoke and _mode==Move.REST)

# The remote game applies this to cosmetic replicas only. It cannot change a
# host actor's locked pattern, health or clocks.
func apply_boss_phase(phase:int,transitioning:bool) -> void:
	if kind==3 and not is_physics_processing():
		_replica_phase=clampi(phase,1,2)
		_replica_shifting=transitioning and _replica_phase==2

func _enter_boss_second_phase() -> void:
	if kind!=3 or _boss_phase_number==2: return
	_boss_phase_number=2
	_boss_shift_yoke=true
	_cycle=0
	_mode=Move.REST
	_clock=maxf(_clock,BOSS_SHIFT_TIME)
	_delay=maxf(_delay,_clock+.25)
	_marker.visible=false
	_set_charge(false)
	boss_phase_changed.emit(_boss_phase_number,_clock)

func _choose_attack(_dist: float) -> int:
	match kind:
		0: return Pattern.MOTH_DART
		1: return Pattern.REEL_MARK
		2: return Pattern.SHELL_WAVE
		4: return Pattern.DIAL_BEAM
		5: return Pattern.FLOOD_DART if _cycle%2==0 else Pattern.FLOOD_FAN
		_:
			# The Dead Channel alternates its unsafe annulus with a rushing lane.
			# Below 55%, two separate lane calls follow each ring, never a blind
			# second hit. The threshold is locked once a warning is placed.
			return Pattern.CHANNEL_RING if _cycle%(3 if _boss_phase_number==2 else 2)==0 else Pattern.CHANNEL_RUSH

func _attack_reach(which: int) -> float:
	match which:
		Pattern.MOTH_DART: return 5.45
		Pattern.REEL_MARK: return 9.65
		Pattern.SHELL_WAVE: return 3.80
		Pattern.DIAL_BEAM: return 8.90
		Pattern.FLOOD_FAN: return 3.25
		Pattern.FLOOD_DART: return 4.40
		Pattern.CHANNEL_RING: return 5.65 if _boss_phase_number==2 else 4.80
		_: return 7.20 if _boss_phase_number==2 else 6.45

func _is_dash(which: int) -> bool:
	return which in [Pattern.MOTH_DART,Pattern.FLOOD_DART,Pattern.CHANNEL_RUSH]

func _dash_speed() -> float:
	match _attack:
		Pattern.FLOOD_DART: return 12.70
		Pattern.CHANNEL_RUSH: return 14.0 if _charged_phase else 11.8
		_: return 10.5

func _clear_line() -> bool:
	var ray := PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * 0.86, target.global_position + Vector3.UP * 0.86, 1, [get_rid()])
	var hit_info := get_world_3d().direct_space_state.intersect_ray(ray)
	if hit_info.is_empty():
		return true
	var other: Object = hit_info.get("collider")
	return other == target or (other is Node and target.is_ancestor_of(other as Node))

func _horizontal_distance(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()

func _attack_radius() -> float:
	match _attack:
		Pattern.REEL_MARK: return 1.55
		Pattern.SHELL_WAVE: return 3.95
		Pattern.FLOOD_FAN: return 3.65
		Pattern.CHANNEL_RING: return 6.20 if _charged_phase else 5.0
		_: return 0.0

func _floor_point(p:Vector3) -> Vector3:
	# Use the boardwalk under the locked mark, not a jumping player's feet.
	# Mobs and player targets never occlude this ground-only projection.
	var excluded: Array[RID] = [get_rid()]
	if target is CollisionObject3D: excluded.append(target.get_rid())
	var ray:=PhysicsRayQueryParameters3D.create(p+Vector3.UP*1.24,p+Vector3.DOWN*2.3,1,excluded)
	var hit_info:=get_world_3d().direct_space_state.intersect_ray(ray)
	var ground:Vector3=hit_info.get("position",p)
	return ground+Vector3.UP*.072

func telegraph_cue_for_attack(which:int) -> String:
	match which:
		Pattern.REEL_MARK,Pattern.SHELL_WAVE,Pattern.CHANNEL_RING:
			return "telegraph_circle"
		Pattern.FLOOD_FAN:
			return "telegraph_fan"
		_:
			return "telegraph_lane"

func _begin_warn(which: int, direction: Vector3) -> void:
	_attack = which
	_sentinel_broken=false
	_sentinel_lock_cued=false
	_charged_phase = kind==3 and _boss_phase_number==2
	_cycle += 1
	_mode = Move.WARN
	_spent = false
	_aim = Vector3(direction.x,0,direction.z).normalized()
	if _aim.is_zero_approx(): _aim = Vector3(sin(rotation.y),0,cos(rotation.y))
	_warning_yaw = atan2(_aim.x,_aim.z)
	rotation.y = _warning_yaw
	_attack_origin = target.global_position if which==Pattern.REEL_MARK else global_position
	var marked_shape := Warning.CIRCLE
	var radius := _attack_radius()
	_attack_extent = Vector3(radius,1.0,radius)
	match which:
		Pattern.MOTH_DART,Pattern.FLOOD_DART,Pattern.CHANNEL_RUSH:
			marked_shape = Warning.LANE
			var d:=_horizontal_distance(target.global_position,global_position)
			var upper:=_attack_reach(which)+.48
			_dash_length = clampf(d+.28,1.65,upper)
			var half_width: float = 1.40 if _charged_phase else (1.16 if kind==3 else (.72 if kind==5 else .90))
			_attack_extent = Vector3(half_width,1.0,_dash_length+ELASTIC_TIP)
			_clock = _telegraph_time(1.10 if _charged_phase else (.93 if kind==3 else (.77 if kind==5 else .76)))
		Pattern.REEL_MARK:
			_clock = _telegraph_time(1.16)
		Pattern.SHELL_WAVE:
			_clock = _telegraph_time(1.27)
		Pattern.DIAL_BEAM:
			marked_shape = Warning.LANE
			_attack_extent = Vector3(.91,1.0,9.25)
			_clock = _telegraph_time(1.48)
		Pattern.FLOOD_FAN:
			marked_shape = Warning.FAN
			_clock = _telegraph_time(.91)
		Pattern.CHANNEL_RING:
			marked_shape = Warning.ANNULUS
			_clock = _telegraph_time(1.34 if _charged_phase else 1.24)
	apply_warning(marked_shape,_floor_point(_attack_origin),_warning_yaw,_attack_extent)
	_set_charge(true)
	if kind==3:
		boss_attack_telegraphed.emit("boss_ring" if which==Pattern.CHANNEL_RING else "boss_rush")
	else:
		attack_telegraphed.emit(telegraph_cue_for_attack(which),global_position+Vector3.UP*.9)

# Presentation API used by authority locally and replayed by a co-op guest.
# Geometry is normalized. Extent X/Z are radius or lane half-width/length.
func apply_warning(shape:int, at:Vector3, yaw:float, extent:Vector3) -> void:
	if not is_instance_valid(_marker) or not at.is_finite() or not extent.is_finite() or not is_finite(yaw):
		return
	_warning_shape = clampi(shape,Warning.CIRCLE,Warning.ANNULUS)
	_marker.mesh = _warning_meshes[_warning_shape]
	_marker.global_position = at
	_marker.rotation = Vector3(0.0,yaw,0.0)
	_marker.scale = Vector3(clampf(extent.x,.10,12.0),1.0,clampf(extent.z,.10,12.0))
	_marker.visible = true

func _inside_telegraph(subject:Vector3) -> bool:
	if absf(subject.y-_attack_origin.y)>2.20: return false
	var radial:=Vector2(subject.x-_attack_origin.x,subject.z-_attack_origin.z)
	match _warning_shape:
		Warning.LANE:
			var forward:=radial.dot(Vector2(_aim.x,_aim.z))
			var side:=radial.dot(Vector2(_aim.z,-_aim.x))
			return forward>=0.0 and forward<=_attack_extent.z and absf(side)<=_attack_extent.x
		Warning.FAN:
			return radial.length_squared()<=_attack_extent.x*_attack_extent.x and radial.dot(Vector2(_aim.x,_aim.z))>=radial.length()*cos(FAN_HALF)
		Warning.ANNULUS:
			var r2:=radial.length_squared()
			return r2<=_attack_extent.x*_attack_extent.x and r2>=pow(_attack_extent.x*CHANNEL_SAFE,2)
		_:
			return radial.length_squared()<=_attack_extent.x*_attack_extent.x

func _dash_can_hit(subject:Vector3) -> bool:
	# The model/ground mark agree: no invisible hit outside the locked lane
	# and no touch damage before the lunge reaches the player.
	return _inside_telegraph(subject) and _horizontal_distance(subject,global_position) <= maxf(.92,_attack_extent.x)

func _strike_once() -> void:
	if not _spent and _alive:
		_spent = true
		var damage:=_strike_damage()
		strike_landed.emit(global_position+Vector3.UP*.82,damage)
		strike.emit(damage)

func _finish_attack() -> void:
	_marker.visible = false
	_set_charge(false)
	_mode = Move.REST
	if kind==3:
		# The widest base-cost tool (Mirror Lantern) needs 1.04 s between
		# casts. One full shot still fits in phase 2's clean recovery.
		_clock = _recovery_time(1.18 if _charged_phase else 1.25)
		_delay = _attack_gate_time(1.72 if _charged_phase else 1.91)
		if _boss_phase_number==1 and _boss_final():
			_enter_boss_second_phase()
	else:
		_clock = _recovery_time(float([.78,.71,1.03,.75,.89,.68][kind]))
		_delay = _attack_gate_time(float([2.12,2.35,2.66,2.5,2.47,2.27][kind]))
	_turn_side *= -1.0

func _material(col: Color, luminous := false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.metallic = 0.16 if not luminous else 0.05
	m.roughness = 0.79
	m.emission_enabled = luminous
	if luminous:
		m.emission = col
		m.emission_energy_multiplier = 1.3
	return m

func _part(parent: Node3D, mesh: Mesh, at: Vector3, size: Vector3, mat: StandardMaterial3D) -> MeshInstance3D:
	var piece := MeshInstance3D.new()
	piece.mesh = mesh
	piece.material_override = mat
	piece.position = at
	piece.scale = size
	piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(piece)
	return piece

func _cone(bottom: float, top: float, height: float, sides: int) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.radial_segments = sides
	m.rings = 0
	m.height = height
	m.top_radius = top
	m.bottom_radius = bottom
	return m

# Warning surfaces are normalized to their exact hit shapes. Color is
# redundant with the outline patterns: chevrons = corridor, ribs = fan,
# and an unpainted inner disk = safe harbor.
func _paint_quad(v:PackedVector3Array,c:PackedColorArray,a:Vector2,b:Vector2,d:Vector2,e:Vector2,tint:Color) -> void:
	for p in [a,b,d,a,d,e]:
		v.append(Vector3(p.x,0.0,p.y))
		c.append(tint)

func _warning_mesh(shape:int) -> ArrayMesh:
	var v:=PackedVector3Array();var c:=PackedColorArray()
	var wash:=Color(1.0,.25,.13,.28)
	var edge:=Color(1.0,.73,.37,.96)
	var ink:=Color(1.0,.39,.14,.84)
	if shape==Warning.LANE:
		_paint_quad(v,c,Vector2(-1,0),Vector2(1,0),Vector2(1,1),Vector2(-1,1),wash)
		for side in [-1.,1.]:
			var x:float=side
			_paint_quad(v,c,Vector2(x,0),Vector2(x*.90,0),Vector2(x*.90,1),Vector2(x,1),edge)
		_paint_quad(v,c,Vector2(-.90,.975),Vector2(.90,.975),Vector2(.90,1),Vector2(-.90,1),edge)
		for j in 4:
			var z:=.16+j*.20
			for side in [-1.,1.]:
				var x:float=side
				_paint_quad(v,c,Vector2(x*.60,z),Vector2(0,z+.058),Vector2(0,z+.083),Vector2(x*.60,z+.026),ink)
	else:
		var first := -FAN_HALF if shape==Warning.FAN else 0.0
		var span := FAN_HALF*2.0 if shape==Warning.FAN else TAU
		var inside := CHANNEL_SAFE if shape==Warning.ANNULUS else .0
		var count := 18 if shape==Warning.FAN else 48
		for j in count:
			var a:=first+span*float(j)/count;var b:=first+span*float(j+1)/count
			var l:=Vector2(sin(a),cos(a));var r:=Vector2(sin(b),cos(b))
			var tick:=j%6==0
			_paint_quad(v,c,l*inside,r*inside,r*.963,l*.963,wash)
			_paint_quad(v,c,l*(.91 if tick else .958),r*(.91 if tick else .958),r,l,edge)
			if shape==Warning.ANNULUS:
				_paint_quad(v,c,l*inside,r*inside,r*(inside+.029),l*(inside+.029),ink)
		if shape==Warning.FAN:
			for side in [-1.,1.]:
				var s:float=side
				var l:=Vector2(s*sin(FAN_HALF),cos(FAN_HALF))
				var r:=Vector2(s*sin(FAN_HALF-.042),cos(FAN_HALF-.042))
				_paint_quad(v,c,l*.055,r*.025,r,l,edge)
		elif shape==Warning.CIRCLE:
			# Mark the exact center of either circle. Hits use the boundary
			# and never the decorative cross.
			for rad in [Vector2.RIGHT,Vector2.DOWN]:
				var a:Vector2=rad
				var b:=Vector2(a.y,-a.x)*.024
				_paint_quad(v,c,-a*.16-b,a*.16-b,a*.16+b,-a*.16+b,ink)
	var ar:=[];ar.resize(Mesh.ARRAY_MAX);ar[Mesh.ARRAY_VERTEX]=v;ar[Mesh.ARRAY_COLOR]=c
	var m:=ArrayMesh.new();m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,ar)
	return m

# The salvaged machines use one cached indexed skin per kind. Stamped metal,
# spools, and plates retain rigid weighting; articulated bone chains carry the
# geometry. Etching, shell lips, screws and grilles are on this same surface.
const SOOT := Color("#18272c")
const IRON := Color("#31434a")
const BRONZE := Color("#946439")
const GOLD := Color("#d7aa65")
const CREAM := Color("#eed6a0")
const LEATHER := Color("#683f31")
const JADE := Color("#376f67")
const RED := Color("#893e39")
const MOSS := Color("#61734d")
const PEWTER := Color("#9caeb2")
const VIOLET := Color("#65677d")
static var _rig_cache: Dictionary = {}
static var _finish: ShaderMaterial
static var _warning_bead: StandardMaterial3D
static var _boss_rest_bead: StandardMaterial3D
static var _counter_glass:StandardMaterial3D
static var _counter_mesh:TorusMesh
static var _warning_floor: StandardMaterial3D
static var _idle_lens: Dictionary = {}
static var _pearl: SphereMesh
static var _warning_meshes: Array[ArrayMesh] = []
const HOUSING := [Vector3(0,.13,.28),Vector3(0,.08,.57),Vector3(0,-.042,.572),Vector3(0,.25,.615),Vector3(0,-.12,.24),Vector3(0,.075,.47)]
# Browser-friendly: one shared image lookup (no per-pixel noise loop), UV2
# packs roughness and conductivity so the physical surfaces stay on one draw.
const FINISH_SHADER := """
shader_type spatial;
render_mode cull_disabled;
uniform sampler2D patina : repeat_enable, filter_linear_mipmap;
void fragment() {
	vec3 surface = texture(patina, UV).rgb;
	// R is drawn abrasion, G is enamel oxidation, B is a fabric weave.
	// The regions are author-assigned: cloth grain never crosses into a lamp
	// bezel and a brushed groove never gets stamped on the woven wing.
	float brush = COLOR.a < 0.32 ? surface.b :
	          (COLOR.a < 0.56 ? surface.r : (COLOR.a < 0.80 ? mix(surface.r, 1.0, 0.34) : mix(surface.g, 1.0, 0.23)));
	ALBEDO = COLOR.rgb * brush;
	float texture_roughness = (1.0 - brush) * (COLOR.a < 0.32 ? 0.47 : 0.30);
	ROUGHNESS = clamp(UV2.x + texture_roughness, 0.21, 0.96);
	METALLIC = UV2.y;
	SPECULAR = 0.47;
}
"""
var _bone_ids: Dictionary = {}
var _paint_origins: Dictionary = {}
var _bins: Dictionary = {}
var _joint_keys: Array[String] = []
var _sculpting := false
var _lens_size := Vector3(.15,.15,.10)
var _reel_angle := 0.0
var _clockwork := 0.0

func _joint(key:String, parent:int, at:Vector3, twist:=Vector3.ZERO) -> int:
	var bone:=_skeleton.get_bone_count()
	_skeleton.add_bone(key)
	_skeleton.set_bone_parent(bone,parent)
	var rot:=Basis.from_euler(twist)
	_skeleton.set_bone_rest(bone,Transform3D(rot,at))
	_skeleton.set_bone_pose_position(bone,at)
	_skeleton.set_bone_pose_rotation(bone,rot.get_rotation_quaternion())
	_bone_ids[key]=bone
	_joint_keys.append(key)
	if _sculpting: _bins[key]=[[],[],[],[]]
	return bone

func _place_joint(bone:int, at:Vector3) -> void:
	var tf:=_skeleton.get_bone_rest(bone)
	tf.origin=at
	_skeleton.set_bone_rest(bone,tf)
	_skeleton.set_bone_pose_position(bone,at)

func _turn_joint(bone:int, xyz:Vector3) -> void:
	_skeleton.set_bone_pose_rotation(bone,Quaternion.from_euler(xyz))

# A child part is modelled in its original group-space, then its coordinates
# get translated to the new subhinge. Its rest pose silhouette stays exact.
func _relocate_part(key:String, pivot:Vector3) -> void:
	var vertices: Array=_bins[key][0]
	for i in vertices.size(): vertices[i]-=pivot
	_paint_origins[key]=pivot

# Quads have shared vertices within each surface, with outward normal overrides
# for smooth rolled edges. Double-sided metal accommodates pressed foil parts.
func _v(b: Array, p: Vector3, n: Vector3, c: Color) -> int:
	var i: int = b[0].size()
	b[0].append(p); b[1].append(n); b[2].append(c); return i
func _quad(b: Array, a: int, d: int, e: int, f: int) -> void:
	b[3].append_array([a,e,d,a,f,e])

# Curves on the cast / grown parts use a Catmull–Rom centerline. Tiny pins,
# screws and high-density milled parts keep their original deliberate bevels.
func _spine_point(a:Vector3,b:Vector3,c:Vector3,d:Vector3,t:float) -> Vector3:
	return .5*((2.0*b)+(-a+c)*t+(2.0*a-5.0*b+4.0*c-d)*t*t+(-a+3.0*b-3.0*c+d)*t*t*t)

func _tube(k: String, path: Array, rr: Array, c: Color, sides:=6) -> void:
	var thickest:float=0.0
	for radius in rr: thickest=maxf(thickest,float(radius))
	if path.size()>=3 and path.size()<9 and thickest>=.066:
		var points:Array=[]
		var widths:Array=[]
		for j in range(path.size()-1):
			var a:Vector3=path[maxi(0,j-1)]
			var b:Vector3=path[j]
			var d:Vector3=path[j+1]
			var e:Vector3=path[mini(j+2,path.size()-1)]
			var n:=clampi(ceili(b.distance_to(d)/.083),2,4)
			for l in n:
				var t:=float(l)/n
				points.append(_spine_point(a,b,d,e,t))
				widths.append(lerpf(float(rr[j]),float(rr[j+1]),t))
		points.append(path.back());widths.append(rr.back())
		path=points;rr=widths
		sides=maxi(sides,11 if thickest>=.11 else 9)
	var b: Array=_bins[k]; var first: int=b[0].size()
	var prior_side:=Vector3.ZERO
	for j in path.size():
		var p: Vector3=path[j]
		var t: Vector3=(Vector3(path[mini(j+1,path.size()-1)])-Vector3(path[maxi(0,j-1)])).normalized()
		# Parallel transport avoids a crease where an arm or trumpet turns
		# from near-horizontal to vertical across several interpolated rings.
		var u:=prior_side-t*prior_side.dot(t)
		if u.length_squared()<.0001:
			u=t.cross(Vector3.UP if absf(t.y)<.88 else Vector3.RIGHT)
		u=u.normalized()
		prior_side=u
		var w:=t.cross(u).normalized()
		for i in sides:
			var a:=TAU*i/sides
			var n:=u*cos(a)+w*sin(a)
			_v(b,p+n*float(rr[j]),n,c)
	for j in range(path.size()-1):
		for i in sides:
			var a:=first+j*sides+i; var d:=first+j*sides+(i+1)%sides
			_quad(b,a,d,d+sides,a+sides)

func _profile_value(a:float,b:float,c:float,d:float,t:float) -> float:
	# Limit radial overshoot: a designed seam may round, but never balloons
	# past the silhouette or folds a cross-section through itself.
	var value:=.5*(2.0*b+(-a+c)*t+(2.0*a-5.0*b+4.0*c-d)*t*t+(-a+3.0*b-3.0*c+d)*t*t*t)
	var ease:=absf(c-b)*.18+.004
	return clampf(value,minf(b,c)-ease,maxf(b,c)+ease)

func _soft_profile(raw:Array) -> Array:
	var sections:Array=[]
	for j in range(raw.size()-1):
		var a:Vector4=raw[maxi(0,j-1)];var b:Vector4=raw[j]
		var c:Vector4=raw[j+1];var d:Vector4=raw[mini(j+2,raw.size()-1)]
		var n:=clampi(ceili(absf(c.x-b.x)/.075),2,5)
		for step in n:
			var t:=float(step)/n
			sections.append(Vector4(lerpf(b.x,c.x,t),_profile_value(a.y,b.y,c.y,d.y,t),maxf(.001,_profile_value(a.z,b.z,c.z,d.z,t)),maxf(.001,_profile_value(a.w,b.w,c.w,d.w,t))))
	sections.append(raw.back())
	return sections

# Cross sections are (z, center y, horizontal radius, vertical radius).
# Raised enamel and chitin surfaces get interpolated axial rings, not boxes.
func _loft(k: String, ctr: Vector3, sections: Array, c: Color, sides:=14, curved:=true) -> void:
	var max_radius:=0.0
	for p:Vector4 in sections: max_radius=maxf(max_radius,maxf(p.z,p.w))
	if curved and max_radius>=.14 and sides>=14 and sections.size()>=4:
		sections=_soft_profile(sections)
		sides=maxi(sides,24 if max_radius>=.23 else 19)
	var b: Array=_bins[k]; var first: int=b[0].size()
	for j in sections.size():
		var s: Vector4=sections[j]
		var prev: Vector4=sections[maxi(0,j-1)]; var next: Vector4=sections[mini(j+1,sections.size()-1)]
		for i in sides:
			var a:=TAU*i/sides; var co:=cos(a); var si:=sin(a)
			var tangent:=Vector3(-s.z*si,s.w*co,0)
			var long:=Vector3((next.z-prev.z)*co,(next.y-prev.y)+(next.w-prev.w)*si,next.x-prev.x)
			var n:=tangent.cross(long).normalized()
			_v(b,ctr+Vector3(s.z*co,s.y+s.w*si,s.x),n,c)
	for j in range(sections.size()-1):
		for i in sides:
			var a:=first+j*sides+i; var d:=first+j*sides+(i+1)%sides
			_quad(b,a,d,d+sides,a+sides)
	for end in [0, sections.size()-1]:
		var sec:Vector4=sections[end]
		if maxf(sec.z,sec.w)<.008: continue
		var normal:=Vector3.FORWARD if end==0 else Vector3.BACK
		var cap_center:=_v(b,ctr+Vector3(0,sec.y,sec.x),normal,c)
		var edges:Array=[]
		for j in sides:
			var a:=TAU*j/sides
			edges.append(_v(b,ctr+Vector3(sec.z*cos(a),sec.y+sec.w*sin(a),sec.x),normal,c))
		for j in sides:
			if end==0:b[3].append_array([cap_center,edges[j],edges[(j+1)%sides]])
			else:b[3].append_array([cap_center,edges[(j+1)%sides],edges[j]])

func _oval(k:String,p:Vector3,sz:Vector3,c:Color,lon:=14,lat:=7) -> void:
	var outer:=maxf(sz.x,maxf(sz.y,sz.z))
	if outer>=.16:
		lon=maxi(lon,28 if outer>.27 else 22)
		lat=maxi(lat,12 if outer>.27 else 9)
	var rings: Array=[]
	for j in range(lat+1):
		var a:float=-PI*.5+PI*j/lat; var rad:=maxf(.002,cos(a))
		rings.append(Vector4(sz.z*sin(a),0,sz.x*rad,sz.y*rad))
	_loft(k,p,rings,c,lon,false)

func _round_outline(src:PackedVector2Array, cut:=.22) -> PackedVector2Array:
	var outline:=PackedVector2Array()
	for i in src.size():
		var center:=src[i]
		var lead:=center.lerp(src[posmod(i-1,src.size())],cut)
		var trail:=center.lerp(src[(i+1)%src.size()],cut)
		for j in 4:
			var t:=float(j)/3.0
			outline.append(lead.lerp(center,t).lerp(center.lerp(trail,t),t))
	return outline

# Soft wings use intermediate camber rings instead of a flat fan of
# triangles. The rigid cassette plates stay the original pressed-metal form.
func _foil(k:String,outline:PackedVector2Array,z:float,depth:float,c:Color,camber:=.0,soft:=false) -> void:
	if soft: outline=_round_outline(outline)
	var b:Array=_bins[k]; var center:=Vector2.ZERO
	for p in outline: center+=p
	center/=outline.size()
	var mid:=_v(b,Vector3(center.x,center.y,z+camber),Vector3.BACK,c)
	var face:Array=[]
	var count:=outline.size()
	var spans: Array = [.43,.76,1.0] if soft else [1.0]
	var previous:Array=[]
	for scale:float in spans:
		face=[]
		for p in outline:
			var cp:=center.lerp(p,scale)
			var rel:=cp-center
			var rise:=cos(scale*PI*.5)*camber if soft else 0.0
			var n:=Vector3(rel.x*.55,rel.y*.55,1.).normalized()
			face.append(_v(b,Vector3(cp.x,cp.y,z+rise),n,c))
		for i in count:
			var j:=(i+1)%count
			if previous.is_empty():b[3].append_array([mid,face[j],face[i]])
			else:_quad(b,previous[i],previous[j],face[j],face[i])
		previous=face
	for i in count:
		var a:=outline[i];var next:=outline[(i+1)%count]
		var n:=Vector3(next.y-a.y,a.x-next.x,0).normalized()
		var ia:=_v(b,Vector3(a.x,a.y,z),n,c.darkened(.20));var id:=_v(b,Vector3(next.x,next.y,z),n,c.darkened(.20))
		var ie:=_v(b,Vector3(next.x,next.y,z-depth),n,c.darkened(.20));var ig:=_v(b,Vector3(a.x,a.y,z-depth),n,c.darkened(.20))
		_quad(b,ia,id,ie,ig)
	# Reverse face is visible during the moth's downstroke.
	var back:=_v(b,Vector3(center.x,center.y,z-depth),Vector3.FORWARD,c.darkened(.18))
	for i in outline.size():
		var a:=outline[i];var d:=outline[(i+1)%outline.size()]
		var ai:=_v(b,Vector3(a.x,a.y,z-depth),Vector3.FORWARD,c.darkened(.18));var di:=_v(b,Vector3(d.x,d.y,z-depth),Vector3.FORWARD,c.darkened(.18))
		b[3].append_array([back,ai,di])

func _hoop(k:String,p:Vector3,r:float,wire:float,c:Color,basis:=Basis.IDENTITY,a0:=0.,a1:=TAU,steps:=26) -> void:
	var pts:Array=[];var thick:Array=[]
	for j in range(steps+1):
		var a:=lerpf(a0,a1,float(j)/steps)
		pts.append(p+basis*Vector3(r*cos(a),r*sin(a),0));thick.append(wire)
	_tube(k,pts,thick,c,5)

func _rod(k:String,a:Vector3,b:Vector3,r:float,c:Color) -> void:
	_tube(k,[a,b],[r,r],c,7)

# A real reel: dark tape pack, two rolled rims, holes, machined hub and screws.
func _reel(k:String,p:Vector3,r:float,bas:Basis,web:Color,detail:=true) -> void:
	var front:Vector3=bas*Vector3.BACK
	_tube(k,[p-front*r*.2,p+front*r*.12],[r*.98,r*.98],SOOT,20)
	for d in [-.20,.13]:
		_hoop(k,p+front*r*d,r,r*.06,GOLD,bas)
	var z:=p+front*r*.15
	_tube(k,[z,z+front*r*.025],[r*.89,r*.89],web,20)
	# Closed web face: triangulated disk behind perforation insets.
	var bb:Array=_bins[k];var c0:=_v(bb,z,front,web)
	for j in 22:
		var a:=TAU*j/22;var a1:=TAU*(j+1)/22
		var p1:=_v(bb,z+bas*Vector3(cos(a)*r*.92,sin(a)*r*.92,0),front,web)
		var p2:=_v(bb,z+bas*Vector3(cos(a1)*r*.92,sin(a1)*r*.92,0),front,web)
		bb[3].append_array([c0,p2,p1])
	for i in 5:
		var a:=i*TAU/5.;var pos:=z+bas*Vector3(cos(a)*r*.55,sin(a)*r*.55,.007)
		var oc:=_v(bb,pos,front,SOOT)
		for h in 10:
			var a0:=TAU*h/10.; var a1:=TAU*(h+1)/10.
			var aa:=_v(bb,pos+bas*Vector3(cos(a0)*r*.19,sin(a0)*r*.19,0),front,SOOT)
			var ab:=_v(bb,pos+bas*Vector3(cos(a1)*r*.19,sin(a1)*r*.19,0),front,SOOT)
			bb[3].append_array([oc,ab,aa])
		if detail: _hoop(k,pos,r*.19,r*.022,BRONZE,bas,0,TAU,10)
	_hoop(k,z+front*.012,r*.24,r*.055,CREAM,bas,0,TAU,16)
	_hoop(k,z+front*.019,r*.10,r*.042,PEWTER,bas,0,TAU,12)
	if r>=.12:
		# Fine rolled concentric grooves across the face; include actual
		# small depressions in hue and geometry, not uniform full-body noise.
		for j in 3:
			var dim:=r*(.76+j*.036)
			_hoop(k,z+front*.007,dim,maxf(.0014,r*.008),BRONZE,bas,0,TAU,24)
		for j in 10:
			var a:=TAU*j/10.+.22
			var radial:=bas*Vector3(cos(a),sin(a),0.)
			var side:=front.cross(radial).normalized()
			var p0:=z+front*.012+radial*r*.72
			var p1:=z+front*.012+radial*r*.84
			_trace(k,[p0,p1],[maxf(.0014,r*.007),maxf(.001,r*.005)],PEWTER,side)

# A flat inset ribbon follows its carrier rather than acting as another layer
# or scene node. The same primitive handles tape, worn chamfers and engraving.
func _trace(k: String, path: Array, widths: Array, shade: Color, across := Vector3.UP) -> void:
	var b: Array = _bins[k]
	var first: int = b[0].size()
	for i in path.size():
		var p: Vector3 = path[i]
		var t: Vector3 = (Vector3(path[mini(i+1,path.size()-1)]) - Vector3(path[maxi(0,i-1)])).normalized()
		var n: Vector3 = t.cross(across).normalized()
		_v(b,p-across*float(widths[i]),n,shade)
		_v(b,p+across*float(widths[i]),n,shade)
	for i in range(path.size()-1):
		var a: int = first+i*2
		_quad(b,a,a+1,a+3,a+2)

func _finish_properties(c: Color) -> Vector2:
	if c.is_equal_approx(GOLD) or c.is_equal_approx(BRONZE):
		return Vector2(.43,.50)
	if c.is_equal_approx(PEWTER) or c.is_equal_approx(IRON):
		return Vector2(.42,.44)
	if c.is_equal_approx(SOOT) or c.is_equal_approx(LEATHER):
		return Vector2(.78,.07)
	# Kiln-fired pigment is slick but not metallic.
	return Vector2(.54,.13)

func _surface_class(key:String,c:Color) -> float:
	if c.is_equal_approx(LEATHER) or ((key.begins_with("Wing") or key.begins_with("Hindwing")) and (c.is_equal_approx(JADE) or c.is_equal_approx(CREAM))):
		return .19
	if c.is_equal_approx(BRONZE) or c.is_equal_approx(GOLD) or c.is_equal_approx(PEWTER):
		return .46
	if c.is_equal_approx(SOOT) or c.is_equal_approx(IRON):
		return .67
	return .94

func _bake_surface(keys:Array, weighted:bool) -> ArrayMesh:
	var v:=PackedVector3Array()
	var normals:=PackedVector3Array()
	var paint:=PackedColorArray()
	var uv:=PackedVector2Array()
	var finish:=PackedVector2Array()
	var indices:=PackedInt32Array()
	var ids:=PackedInt32Array()
	var weights:=PackedFloat32Array()
	for key:String in keys:
		var b:Array=_bins[key]
		if b[0].is_empty(): continue
		var bone:int=_bone_ids.get(key,-1)
		var rest:=_skeleton.get_bone_global_rest(bone) if weighted else Transform3D.IDENTITY
		var base:=v.size()
		var paint_shift:Vector3=_paint_origins.get(key,Vector3.ZERO)
		for i in b[0].size():
			var p:Vector3=b[0][i]
			var n:Vector3=b[1][i]
			var color:Color=b[2][i]
			v.append(rest*p);normals.append(rest.basis*n)
			paint.append(Color(color.r,color.g,color.b,_surface_class(key,color)))
			var stamp:=p+paint_shift
			uv.append(Vector2(stamp.x*.85+stamp.z*.45,stamp.y+stamp.z*.58)*1.65)
			finish.append(_finish_properties(color)+Vector2(absf(n.y)*.06,0.))
			if weighted:
				ids.append(bone);ids.append(0);ids.append(0);ids.append(0)
				weights.append(1.0);weights.append(0.0);weights.append(0.0);weights.append(0.0)
		for i:int in b[3]:indices.append(base+i)
	var arr:=[];arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX]=v;arr[Mesh.ARRAY_NORMAL]=normals;arr[Mesh.ARRAY_COLOR]=paint
	arr[Mesh.ARRAY_INDEX]=indices;arr[Mesh.ARRAY_TEX_UV]=uv;arr[Mesh.ARRAY_TEX_UV2]=finish
	if weighted:
		arr[Mesh.ARRAY_BONES]=ids;arr[Mesh.ARRAY_WEIGHTS]=weights
	var m:=ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arr)
	m.surface_set_material(0,_finish)
	return m

func _finish_skeleton(cache:Dictionary) -> void:
	# The bind for each bone is the inverse of its global rest transform.
	# This includes the complete ancestry for the flexible Flood Ribbon.
	if not cache.has("bind"):
		var skin:=Skin.new()
		for j in _skeleton.get_bone_count():
			skin.add_bind(j,_skeleton.get_bone_global_rest(j).affine_inverse())
		cache.bind=skin
	_skinned_hull=MeshInstance3D.new()
	_skinned_hull.name="LiveSkinnedHull"
	_skinned_hull.mesh=cache.hull
	_skinned_hull.skin=cache.bind
	_skinned_hull.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_body.add_child(_skinned_hull)
	_skinned_hull.skeleton=_skinned_hull.get_path_to(_skeleton)
	# Some animation swings extend beyond the bind-pose bounds. A small
	# authored envelope avoids edge-of-screen culling on the web renderer.
	_skinned_hull.custom_aabb=(_skinned_hull.mesh as ArrayMesh).get_aabb().grow(.85 if kind==5 else .65)

# Tiny repeatable graphite scuffs and brushed ribs, rasterized once. Unlike a
# shader-noise overlay this costs one mipped sample with no per-pixel loops.
func _finish_texture() -> ImageTexture:
	const SIZE:=128
	var im:=Image.create(SIZE,SIZE,false,Image.FORMAT_RGB8)
	for y in SIZE:
		for x in SIZE:
			var phase_x:=TAU*float(x)/SIZE
			var phase_y:=TAU*float(y)/SIZE
			var oxide:=maxf(0.0,sin(phase_x*2.+phase_y)*sin(phase_y*2.-phase_x))
			var sweep:=sin(phase_y*23.+.21*sin(phase_x*2.))*sin(phase_y*17.+.44*sin(phase_x))
			var brush:=.958+sweep*.041-oxide*.036
			if posmod(y,21)==5 and posmod(x+y,57)<21: brush-=.10
			var enamel:=.984-.118*pow(oxide,1.9)+.018*sin(phase_x*5.+phase_y*8.)
			var warp:=.5+.5*cos(phase_x*25.)
			var weft:=.5+.5*cos(phase_y*25.)
			var over:=posmod(int(floor(x/5.12))+int(floor(y/5.12)),2)==0
			var weave:=.83+(warp if over else weft)*.19-oxide*.065
			im.set_pixel(x,y,Color(brush,enamel,weave))
	# A handful of hand-positioned shallow scuffs, concentrated rather than
	# an even white-noise wash. Their degree differs across surface channels.
	var scratches := [Vector2i(15,21),Vector2i(18,25),Vector2i(80,19),Vector2i(104,82),Vector2i(90,60),Vector2i(37,109),Vector2i(58,75),Vector2i(68,78),Vector2i(12,71),Vector2i(31,57)]
	for j in scratches.size():
		var pos:Vector2i=scratches[j]
		for l in (10+j%6):
			var x: int=(pos.x+l)%SIZE; var y: int=(pos.y+(l*l)/51)%SIZE
			var saved:=im.get_pixel(x,y)
			var t:=sin(PI*float(l+1)/float(11+j%6))
			im.set_pixel(x,y,Color(lerpf(saved.r,.70,t*.65),lerpf(saved.g,.74,t*.50),saved.b))
	im.generate_mipmaps()
	return ImageTexture.create_from_image(im)

func _build_shape() -> void:
	if _finish==null:
		var shade:=Shader.new();shade.code=FINISH_SHADER
		_finish=ShaderMaterial.new()
		_finish.shader=shade;_finish.set_shader_parameter("patina",_finish_texture())
		_warning_bead=_material(Color("#ff6950"),true)
		_warning_bead.albedo_color=Color("#b64b2a");_warning_bead.emission_energy_multiplier=.90
		_boss_rest_bead=_material(Color("#94ebd4"),true)
		_boss_rest_bead.albedo_color=Color("#307f77");_boss_rest_bead.emission_energy_multiplier=.64
		_warning_floor=StandardMaterial3D.new()
		_warning_floor.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		_warning_floor.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		_warning_floor.cull_mode=BaseMaterial3D.CULL_DISABLED
		_warning_floor.vertex_color_use_as_albedo=true
		_pearl=SphereMesh.new();_pearl.radial_segments=14;_pearl.rings=6
		for shape in 4: _warning_meshes.append(_warning_mesh(shape))
	_sculpting=not _rig_cache.has(kind)
	if not _idle_lens.has(kind):
		var glass:=_material(PALETTE[kind],true)
		glass.albedo_color=PALETTE[kind].darkened(.33);glass.emission_energy_multiplier=.56
		glass.roughness=.34
		_idle_lens[kind]=glass
	_glow=_idle_lens[kind];_warning_mat=_warning_bead
	_body=Node3D.new();_body.name="Body";add_child(_body)
	_skeleton=Skeleton3D.new();_skeleton.name="Armature";_body.add_child(_skeleton)
	_root_bone=_joint("Chassis",-1,Vector3.ZERO)
	_rotor=_joint("Mechanism",_root_bone,Vector3.ZERO) if kind!=5 else -1
	match kind:
		0: _moth()
		1: _skater()
		2: _carrier()
		3: _dead_channel()
		4: _sentinel()
		5: _ribbon()
	var cache:Dictionary=_rig_cache.get(kind,{})
	if _sculpting:
		cache.hull=_bake_surface(_joint_keys,true)
		_bins["ChargeMarks"]=[[],[],[],[]]
		_charge_geometry()
		cache.charge=_bake_surface(["ChargeMarks"],false)
		_rig_cache[kind]=cache
	_finish_skeleton(cache)
	_charge_band=_part(_body,cache.charge,HOUSING[kind],Vector3.ONE,_warning_mat)
	_charge_band.visible=false
	if kind==4:
		if not _counter_mesh:
			_counter_mesh=TorusMesh.new()
			_counter_mesh.inner_radius=.305;_counter_mesh.outer_radius=.35
			_counter_mesh.rings=32;_counter_mesh.ring_segments=6
			_counter_glass=_material(Color("#fff2cd"),true)
			_counter_glass.emission_energy_multiplier=.84
		_counter_ring=_part(_body,_counter_mesh,Vector3(0,.17,.217),Vector3.ONE,_counter_glass)
		_counter_ring.name="TwelveOClockLatch"
		_counter_ring.rotation.x=PI*.5
		_counter_ring.visible=false
	_bins.clear()
	_paint_origins.clear()
	_lens_size=[Vector3(.14,.12,.075),Vector3(.24,.07,.09),Vector3(.19,.075,.085),Vector3(.23,.11,.09),Vector3(.16,.09,.1),Vector3(.15,.065,.075)][kind]
	_lens=_part(_body,_pearl,HOUSING[kind],_lens_size,_glow)
	_marker=_part(self,_warning_meshes[Warning.CIRCLE],Vector3.ZERO,Vector3.ONE,_warning_floor)
	_marker.top_level=true;_marker.visible=false
	_animate(0.)

func _charge_geometry() -> void:
	# Two clear, heat-orange tabs on the sides of the lamp. Shape and motion
	# also distinguish danger for players who do not perceive red well.
	var end: Vector3 = [Vector3(.095,.054,-.012),Vector3(.153,.061,-.043),Vector3(.175,-.041,-.023),Vector3(.166,.092,-.105),Vector3(.104,.012,-.027),Vector3(.157,-.080,.077)][kind]
	for side in [-1.,1.]:
		var x: float = side * end.x
		_tube("ChargeMarks",[Vector3(x*.88,end.y+.023,end.z-.008),Vector3(x,end.y,end.z+.020),Vector3(x*1.03,end.y-.024,end.z+.008)],[.010,.016,.011],GOLD,6)

func _set_charge(on:bool) -> void:
	if _charging_visual==on: return
	_charging_visual=on
	_lens.material_override=_warning_mat if on else _glow
	_charge_band.visible=on

func _moth() -> void:
	for side in [-1.,1.]:
		var s:float=side;var k:="WingL" if s<0 else "WingR"
		var shoulder:=_joint(k,_root_bone,Vector3(s*.10,.04,-.015))
		_wings.append(shoulder)
		var k2:="HindwingL" if s<0.0 else "HindwingR"
		var pivot:=Vector3(s*.12,-.038,-.083)
		_hinges.append(_joint(k2,shoulder,pivot))
		if not _sculpting: continue
		var outline:=PackedVector2Array()
		for t in [Vector2(0,0),Vector2(.15,.25),Vector2(.52,.53),Vector2(.88,.62),Vector2(.96,.55),Vector2(.83,.30),Vector2(.67,.11),Vector2(.47,.08),Vector2(.31,-.01),Vector2(.15,-.075)]:
			outline.append(Vector2(s*t.x,t.y))
		_foil(k,outline,-.025,.026,BRONZE,.090,true)
		for idx in 3:
			var ty:float=[.22,.13,.055][idx]; var aa:float=[.76,.47,.25][idx]
			_foil(k,PackedVector2Array([Vector2(s*.105,.024),Vector2(s*(aa*.65),ty+.17),Vector2(s*aa,ty+.29),Vector2(s*(aa-.055),ty+.12),Vector2(s*(aa*.52),ty*.6)]),.017,.008,[CREAM,JADE,RED][idx],.049,true)
		_foil(k2,PackedVector2Array([Vector2(s*.02,-.024),Vector2(s*.43,.055),Vector2(s*.65,-.03),Vector2(s*.59,-.17),Vector2(s*.35,-.30),Vector2(s*.28,-.41),Vector2(s*.11,-.21)]),-.12,.025,JADE,.046,true)
		_hoop(k2,Vector3(s*.39,-.11,-.075),.091,.015,GOLD,Basis.IDENTITY,0.,TAU,15)
		_hoop(k2,Vector3(s*.39,-.11,-.072),.047,.016,CREAM,Basis.IDENTITY,0.,TAU,12)
		_relocate_part(k2,pivot)
		# Stamped leaf veins and riveted repair stitches follow the original
		# rolled wing edge. The two color-worn areas are deliberately unequal.
		_trace(k,[Vector3(s*.36,.371,.024),Vector3(s*.55,.487,.012),Vector3(s*.72,.549,-.005),Vector3(s*.865,.583,-.009)],[.002,.006,.007,.002],GOLD)
		for j in range(4 if s<0. else 3):
			var x:=.63+j*.066; var y:=.48+j*.024
			_trace(k,[Vector3(s*x,y,.006),Vector3(s*(x+.023),y+.034,-.001),Vector3(s*(x+.031),y+.039,-.009)],[.003,.005,.001],SOOT,Vector3.RIGHT)
		for j in 3:
			var x:=.56+j*.096; var y:=.35+j*.063
			_trace(k,[Vector3(s*x,y,.039),Vector3(s*(x+.034),y+.019,.032),Vector3(s*(x+.046),y+.029,.014)],[.001,.005,.001],BRONZE)
		for q in 3:
			_rod(k,Vector3(s*.045,.02,.035),Vector3(s*(.39+.2*q),.10+.20*q,.054),.008,GOLD)
		for q in 6:
			var x:=.38+q*.069
			var y:=.091+q*.075
			_trace(k,[Vector3(s*x,y,.028),Vector3(s*(x+.023),y+.015,.027),Vector3(s*(x+.039),y+.022,.024)],[.0025,.004,.002],CREAM)
		var spot:=Vector3(s*.52,.27,.074)
		_hoop(k,spot,.069,.007,SOOT,Basis.IDENTITY,-.50,PI-.13,17)
		_hoop(k,spot+.007*Vector3.BACK,.043,.005,GOLD,Basis.IDENTITY,0.,TAU,17)
	if not _sculpting: return
	_oval("Chassis",Vector3(0,-.13,-.03),Vector3(.133,.33,.13),SOOT)
	_oval("Chassis",Vector3(0,.025,.045),Vector3(.18,.21,.17),BRONZE)
	_oval("Chassis",Vector3(0,.14,.17),Vector3(.14,.13,.13),JADE)
	for i in 4: _hoop("Chassis",Vector3(0,-.17-i*.063,-.024),.118-i*.017,.014,BRONZE,Basis(Vector3.RIGHT,PI/2.),0,TAU,16)
	for side in [-1.,1.]:
		var s:float=side
		_tube("Chassis",[Vector3(s*.08,.22,.16),Vector3(s*.15,.38,.17),Vector3(s*.22,.46,.19),Vector3(s*.27,.47,.22)],[.025,.017,.014,.003],GOLD)
		# Split, pectinate feelers: a moth silhouette first, recovered radio
		# components second. The missing tips on one side suggest an old repair.
		for j in range(6 if s<0. else 8):
			var u:=float(j)/8.
			var root:=Vector3(s*(.130+.105*u),.348+.117*u,.166+.030*u)
			var curl:=Vector3(s*(.025+.031*sin(PI*u)),.037+.063*sin(PI*u),.014)
			_tube("Chassis",[root,root+curl*.63,root+curl+Vector3(s*.006,.009,-.007)],[.007,.0055,.0013],BRONZE if j%3 else GOLD,6)
		_oval("Chassis",Vector3(s*.105,.165,.24),Vector3(.048,.044,.04),RED,10,5)
	_reel("Mechanism",Vector3(0,-.04,.21),.081,Basis.IDENTITY,BRONZE,false)

func _skater() -> void:
	_place_joint(_rotor,Vector3(0,.276,-.12))
	for side in [-1.,1.]:
		var s:float=side;var k:="AxleL" if s<0 else "AxleR"
		_wings.append(_joint(k,_root_bone,Vector3(s*.325,-.22,.01)))
		if _sculpting:
			var flanged:=Basis(Vector3.UP,s*PI/2.)
			_reel(k,Vector3.ZERO,.30,flanged,JADE)
			for q in 5:
				var a:=float(q)*TAU/5.+.18
				_hoop(k,Vector3(s*.052,0.,0.),.263,.007,CREAM,flanged,a,a+.15,4)
			# Short sliver of unspooled brown leader turns with the real hub.
			_hoop(k,Vector3(s*.011,0.,0.),.291,.012,LEATHER,flanged,.15,.82,10)
	if not _sculpting:return
	_loft("Chassis",Vector3.ZERO,[Vector4(-.65,.00,.04,.055),Vector4(-.45,.02,.21,.14),Vector4(-.12,.055,.30,.225),Vector4(.31,.04,.265,.177),Vector4(.53,.055,.19,.095),Vector4(.59,.075,.04,.038)],JADE,20)
	_loft("Chassis",Vector3(0,-.09,.002),[Vector4(-.60,-.02,.045,.035),Vector4(-.24,0,.245,.12),Vector4(.22,0,.26,.106),Vector4(.50,.025,.14,.062)],IRON)
	for side in [-1.,1.]:
		var s:float=side
		_tube("Chassis",[Vector3(s*.07,.027,-.57),Vector3(s*.25,.05,-.29),Vector3(s*.29,.064,.08),Vector3(s*.236,.074,.39),Vector3(s*.12,.09,.53)],[.017,.019,.019,.016,.011],GOLD)
		for j in 3:
			_tube("Chassis",[Vector3(s*(.18-j*.02),.16,.10+j*.106),Vector3(s*.10,.21-j*.01,.12+j*.106),Vector3(s*.025,.216-j*.01,.12+j*.106)],[.013,.018,.015],SOOT)
		for z in [-.41,.39]:
			_tube("Chassis",[Vector3(s*.19,-.06,z*.59),Vector3(s*.39,-.17,z*.82),Vector3(s*.52,-.36,z),Vector3(s*.57,-.41,z+.035)],[.069,.062,.034,.026],BRONZE)
		_tube("Chassis",[Vector3(s*.57,-.36,-.60),Vector3(s*.57,-.45,-.43),Vector3(s*.57,-.46,.20),Vector3(s*.57,-.40,.49),Vector3(s*.57,-.29,.66)],[.015,.037,.038,.028,.007],PEWTER)
		for j in 3:
			var z:float=-.373+j*.067
			_trace("Chassis",[Vector3(s*.107,.164+j*.017,z),Vector3(s*.077,.183+j*.021,z+.045),Vector3(s*.057,.191+j*.021,z+.048)],[.002,.006,.003],PEWTER,Vector3.RIGHT)
	for side in [-1.,1.]:
		var s:float=side
		# Punched perimeter seam above the rails, and an exposed copper stud.
		_trace("Chassis",[Vector3(s*.185,.181,-.37),Vector3(s*.238,.187,-.23),Vector3(s*.248,.166,-.11),Vector3(s*.230,.152,.083),Vector3(s*.186,.140,.28)],[.003,.008,.007,.006,.003],BRONZE,Vector3.RIGHT)
		for j in 3:
			var z:=.014+j*.067
			_trace("Chassis",[Vector3(s*.255,.145,z),Vector3(s*.264,.162,z+.015),Vector3(s*.273,.142,z+.025)],[.002,.004,.002],CREAM)
	# An ivory service plaque on the hood, with paint-stamped machine bars.
	var plaque_y: float=.236
	var plate_x: float=.091
	_trace("Chassis",[Vector3(plate_x,plaque_y,.266),Vector3(plate_x,plaque_y-.014,.342)],[.037,.034],PEWTER,Vector3.RIGHT)
	for j in 4:
		var x:=plate_x-.024+j*.015
		_trace("Chassis",[Vector3(x,plaque_y+.001,.279),Vector3(x,plaque_y-.007,.319)],[.002,.003],IRON,Vector3.RIGHT)
	_hoop("Chassis",Vector3(0,.271,-.12),.153,.014,BRONZE,Basis(Vector3.RIGHT,-PI/2.),0.,TAU,29)
	_hoop("Chassis",Vector3(0,.281,-.12),.168,.007,PEWTER,Basis(Vector3.RIGHT,-PI/2.),0.,TAU,31)
	_reel("Mechanism",Vector3.ZERO,.137,Basis(Vector3.RIGHT,-PI/2.),BRONZE,false)

func _carrier() -> void:
	_place_joint(_rotor,Vector3(0,.122,-.16))
	for i in 6:
		var s:float=-1. if i%2==0 else 1.;var j:=float(i/2);var z:=.28-j*.30;var k:="Foot%d"%i
		var leg:=_joint(k,_root_bone,Vector3(s*.34,-.20,z))
		_wings.append(leg)
		var knee:="Knee%d"%i
		var pivot:=Vector3(s*.29,-.05,z*.23)
		_hinges.append(_joint(knee,leg,pivot))
		if not _sculpting:continue
		_tube(k,[Vector3.ZERO,Vector3(s*.21,.04,z*.14),Vector3(s*.34,-.08,z*.25)],[.07,.068,.055],LEATHER)
		_tube(knee,[Vector3(s*.285,-.051,z*.23),Vector3(s*.34,-.08,z*.25),Vector3(s*.39,-.32,z*.44),Vector3(s*.46,-.35,z*.52)],[.061,.055,.022,.005],LEATHER)
		_oval(knee,Vector3(s*.28,-.04,z*.23),Vector3(.10,.071,.105),BRONZE,10,5)
		var collar_axis:=Basis(Vector3.RIGHT,PI*.5)*Basis(Vector3.FORWARD,s*.58)
		for strip in 2:
			_hoop(knee,Vector3(s*(.362+strip*.008),-.197-strip*.036,z*.37),.037-strip*.004,.006,GOLD,collar_axis,0,TAU,12)
		_relocate_part(knee,pivot)
	if not _sculpting:return
	_loft("Chassis",Vector3(0,-.14,0),[Vector4(-.58,0,.08,.10),Vector4(-.34,.01,.405,.19),Vector4(.13,0,.43,.19),Vector4(.40,.01,.28,.14),Vector4(.52,.04,.13,.09)],IRON,20)
	_oval("Chassis",Vector3(0,-.08,.37),Vector3(.208,.151,.185),BRONZE)
	for sgn in [-1.,1.]:
		var s:float=sgn
		_loft("Chassis",Vector3(s*.215,0,-.028),[Vector4(-.56,-.07,.025,.045),Vector4(-.39,.015,.153,.147),Vector4(-.07,.07,.228,.248),Vector4(.20,.065,.219,.21),Vector4(.36,.013,.134,.127),Vector4(.39,.008,.052,.043)],RED,18)
		_tube("Chassis",[Vector3(s*.18,-.013,-.55),Vector3(s*.34,.005,-.35),Vector3(s*.439,.047,-.06),Vector3(s*.419,.048,.18),Vector3(s*.31,.005,.34)],[.014,.021,.023,.019,.013],GOLD)
		for j in range(4):
			var z:float=-.34+j*.14;var h:float=[.201,.289,.318,.30][j]
			_tube("Chassis",[Vector3(s*.11,h-.017,z-.028),Vector3(s*.20,h+.015,z-.007),Vector3(s*.285,h+.005,z+.027),Vector3(s*.35,h-.06,z+.054)],[.010,.015,.014,.006],GOLD)
		_oval("Chassis",Vector3(s*.20,.165,.335),Vector3(.077,.052,.055),BRONZE,12,6)
		_oval("Chassis",Vector3(s*.20,.167,.376),Vector3(.042,.031,.022),CREAM,12,5)
		# Recessed carapace joint with double rows of fine fastening stitches.
		for j in 3:
			var x:=s*(.245+j*.038)
			var y:=.293-j*.016
			_trace("Chassis",[Vector3(x,y,.190),Vector3(x+s*.019,y-.015,.242)],[.004,.004],LEATHER,Vector3.RIGHT)
			_trace("Chassis",[Vector3(x,y+.003,.204),Vector3(x+s*.018,y-.019,.218)],[.004,.007],PEWTER,Vector3.FORWARD)
		_tube("Chassis",[Vector3(s*.205,.06,.338),Vector3(s*.22,.08,.249),Vector3(s*.23,.105,.19)],[.013,.017,.007],GOLD)
		_trace("Chassis",[Vector3(s*.372,.164,-.259),Vector3(s*.409,.199,-.113),Vector3(s*.415,.188,.025),Vector3(s*.395,.145,.186)],[.003,.008,.008,.002],LEATHER,Vector3.UP)
		for rivet in 4:
			var z:=.004-rivet*.086
			_oval("Chassis",Vector3(s*(.406-rivet*.011),.169-rivet*.005,z),Vector3(.011,.010,.009),BRONZE,8,4)
		# Old glaze follows the actual shell's center arc. The light ribbon
		# and its narrow core read even before individual stitches are resolved.
		var glaze_map:=[Vector3(s*.273,.213,-.330),Vector3(s*.286,.279,-.238),Vector3(s*.295,.318,-.118),Vector3(s*.291,.309,.040),Vector3(s*.270,.274,.173),Vector3(s*.255,.198,.275)]
		_trace("Chassis",glaze_map,[.003,.015,.022,.018,.011,.001],RED.lightened(.31),Vector3.RIGHT)
		for bolt in 3:
			var p0:Vector3=glaze_map[bolt+1]
			_trace("Chassis",[p0-Vector3(0.,.002,.016),p0+Vector3(0.,.010,.028)],[.002,.002],BRONZE,Vector3.RIGHT)
		_tube("Chassis",[Vector3(s*.12,-.11,.45),Vector3(s*.22,-.145,.53),Vector3(s*.25,-.10,.63),Vector3(s*.19,-.07,.69)],[.046,.050,.033,.004],CREAM)
	_reel("Mechanism",Vector3.ZERO,.125,Basis(Vector3.RIGHT,-PI/2.),BRONZE,false)

func _dead_channel() -> void:
	# Unequal brass horns, a massive radio-speaker breastplate, a counterweighted
	# pair of manipulator arms, and a rotating broadcast wheel behind the neck.
	for side in [-1.,1.]:
		var s:float=side;var k:="YokeL" if s<0 else "YokeR"
		var arm:=_joint(k,_root_bone,Vector3(s*.49,.24,.02))
		_wings.append(arm)
		var tips:="ClawL" if s<0.0 else "ClawR"
		var palm:=Vector3(s*.397,-.482,.215)
		_hinges.append(_joint(tips,arm,palm))
		if not _sculpting:continue
		_oval(k,Vector3(s*.135,.055,-.028),Vector3(.25,.216,.234),RED)
		_reel(k,Vector3(s*.223,.064,.223),.15,Basis(Vector3.UP,s*.42),BRONZE,false)
		_tube(k,[Vector3(s*.11,-.025,0),Vector3(s*.23,-.19,.055),Vector3(s*.29,-.38,.12),Vector3(s*.38,-.53,.21)],[.13,.126,.089,.066],IRON,12)
		_tube(k,[Vector3(s*.30,-.30,.11),Vector3(s*.45,-.325,.17),Vector3(s*.49,-.46,.21),Vector3(s*.40,-.54,.23)],[.092,.09,.085,.068],RED,12)
		_hoop(k,Vector3(s*.32,-.32,.205),.083,.02,GOLD)
		# Machinist strokes on the outer arm plate move with the yoke.
		for j in 3:
			var sy:float=-.343-j*.041
			_trace(k,[Vector3(s*.391,sy,.240+j*.012),Vector3(s*.439,sy-.017,.252+j*.012)],[.003,.005],CREAM)
		for j in 3:
			var offset:float=float(j-1)*.069
			_tube(tips,[Vector3(s*(.385+offset),-.49,.22),Vector3(s*(.43+offset),-.65,.26),Vector3(s*(.39+offset),-.74,.33),Vector3(s*(.32+offset),-.76,.35)],[.047,.041,.025,.003],GOLD,7)
		_relocate_part(tips,palm)
	if not _sculpting:
		_place_joint(_rotor,Vector3(0,.40,-.25))
		return
	_loft("Chassis",Vector3(0,.06,0),[Vector4(-.37,-.015,.20,.31),Vector4(-.29,0,.37,.48),Vector4(-.06,-.02,.50,.60),Vector4(.19,-.01,.47,.54),Vector4(.34,0,.35,.44),Vector4(.44,.05,.22,.30)],SOOT,24)
	# Shoulder-mounted folded fever-enamel baffles / structural harness.
	for sgn in [-1.,1.]:
		var s:float=sgn
		_foil("Chassis",PackedVector2Array([Vector2(s*.10,.58),Vector2(s*.38,.53),Vector2(s*.515,.35),Vector2(s*.45,-.13),Vector2(s*.33,-.44),Vector2(s*.23,-.36),Vector2(s*.20,-.08)]),.25,.13,RED,.072)
		_tube("Chassis",[Vector3(s*.12,.54,.28),Vector3(s*.35,.48,.31),Vector3(s*.44,.32,.305),Vector3(s*.365,-.11,.327),Vector3(s*.28,-.40,.29)],[.026,.03,.025,.026,.016],GOLD)
		for q in 3:
			var y:=.095-q*.092
			_rod("Chassis",Vector3(s*.29,y,.346),Vector3(s*.392,y+.09,.353),.012,PEWTER)
		for j in 2:
			var x:=.24+j*.11
			_tube("Chassis",[Vector3(s*x,-.39,.14),Vector3(s*(x+.04),-.58,.08),Vector3(s*(x+.06),-.70,.00),Vector3(s*(x+.01),-.78,.13)],[.058,.061,.044,.012],BRONZE,8)
		_tube("Chassis",[Vector3(s*.26,.33,-.10),Vector3(s*.42,.56,-.14),Vector3(s*.58,.70,-.17),Vector3(s*.66,.79,-.14)],[.12,.11,.10,.085],BRONZE,14)
		_tube("Chassis",[Vector3(s*.63,.75,-.16),Vector3(s*.70,.85,-.11),Vector3(s*.74,.90,-.02),Vector3(s*.78,.945,.055)],[.09,.12,.159,.186],GOLD,18)
		var mouth:=Vector3(s*.784,.95,.068)
		_oval("Chassis",mouth,Vector3(.168,.161,.035),IRON,22,8)
		_hoop("Chassis",mouth+Vector3(0,0,.026),.168,.014,GOLD,Basis.IDENTITY,0,TAU,22)
		for jj in 3:
			_hoop("Chassis",mouth+Vector3(0,0,.034),.132-jj*.027,.006,BRONZE,Basis.IDENTITY,0,TAU,20)
		_oval("Chassis",mouth+Vector3(0,0,.03),Vector3(.069,.065,.021),SOOT,16,5)
		for pin in 9:
			var angle:=TAU*pin/9.+.12
			var radial:=Vector3(cos(angle),sin(angle),0)
			var cp:=mouth+Vector3(0,0,.056)+radial*.083
			_trace("Chassis",[cp,cp+radial*.018],[.002,.001],PEWTER,Vector3(-radial.y,radial.x,0))
		# Worn lacquer flakes only along the shoulders and around tool seams.
		var blemish:=[Vector3(s*.290,.511,.32),Vector3(s*.329,.488,.331),Vector3(s*.345,.469,.333),Vector3(s*.403,.437,.343)]
		_trace("Chassis",blemish,[.006,.014,.004,.001],BRONZE,Vector3.RIGHT)
		for j in 5:
			var a:=deg_to_rad(17.+38.*j)
			var tick:=Vector3(cos(a),sin(a),0)
			_trace("Chassis",[mouth+Vector3(0.,0.,.040)+tick*.138,mouth+Vector3(0.,0.,.040)+tick*.154],[.004,.003],CREAM,Vector3(-tick.y,tick.x,0))
		# Thin ink-and-copper repair strap runs between the case and speaker.
		var tape:=[Vector3(s*.238,.311,.478),Vector3(s*.269,.210,.449),Vector3(s*.257,.090,.438),Vector3(s*.247,-.005,.391)]
		_trace("Chassis",tape,[.011,.020,.019,.006],LEATHER,Vector3.RIGHT)
		_trace("Chassis",[tape[0]+Vector3(s*.011,0.,.004),tape[1]+Vector3(s*.010,0.,.004),tape[2]+Vector3(s*.009,0.,.003),tape[3]+Vector3(s*.006,0.,.002)],[.002,.005,.004,.002],BRONZE,Vector3.RIGHT)
		for j in 4:
			var y:=.37-j*.186
			_oval("Chassis",Vector3(s*(.37-j*.021),y,.36),Vector3(.018,.018,.012),CREAM,9,4)
	_oval("Chassis",Vector3(0,-.15,.35),Vector3(.245,.27,.15),BRONZE,22,9)
	# A ribbed loudspeaker diaphragm slopes into a central voice-coil.
	for j in 5:
		var rad:=.215-j*.032
		_hoop("Chassis",Vector3(0,-.15,.457+j*.006),rad,.017 if j==0 else .010,GOLD if j==0 else IRON,Basis.IDENTITY,0.,TAU,26)
	_oval("Chassis",Vector3(0,-.15,.465),Vector3(.073,.073,.07),SOOT)
	for j in 6:
		var a:=float(j)*TAU/6.
		var axis:=Vector3(cos(a),sin(a),0);var cross:=Vector3(-axis.y,axis.x,0)
		var cp:=Vector3(0,-.15,.529)
		_trace("Chassis",[cp+axis*.038,cp+axis*.057],[.003,.0015],PEWTER,cross)
	_oval("Chassis",Vector3(0,.28,.285),Vector3(.267,.233,.282),BRONZE,21,8)
	_oval("Chassis",Vector3(0,.245,.475),Vector3(.189,.118,.107),IRON)
	# The stamped shield around the facing lens is a curved, silvered
	# radio-trim band. Fine scratches run *along* that contour, not across skin.
	for side in [-1.,1.]:
		var signum:float=side
		_tube("Chassis",[Vector3(signum*.062,.169,.568),Vector3(signum*.139,.170,.547),Vector3(signum*.173,.206,.531),Vector3(signum*.176,.245,.521)],[.009,.014,.010,.004],PEWTER,7)
		for j in 3:
			var x:=.09+j*.021
			_trace("Chassis",[Vector3(signum*x,.165+j*.009,.569-j*.011),Vector3(signum*(x+.017),.169+j*.012,.563-j*.010)],[.0025,.0015],CREAM)
	for side in [-1.,1.]:
		var s:float=side
		_tube("Chassis",[Vector3(s*.015,.32,.55),Vector3(s*.12,.355,.50),Vector3(s*.228,.393,.394)],[.039,.042,.023],CREAM,8)
	_place_joint(_rotor,Vector3(0,.40,-.25))
	_hoop("Mechanism",Vector3.ZERO,.646,.036,IRON,Basis.IDENTITY,0,TAU,44)
	_hoop("Mechanism",Vector3(0,0,.015),.599,.021,GOLD,Basis.IDENTITY,0,TAU,40)
	for i in 9:
		var a:=i*TAU/9;var n:=Vector3(cos(a),sin(a),0);var t:=Vector3(-sin(a),cos(a),0)
		_tube("Mechanism",[n*.31,n*.47+t*.073,n*.604+t*.030],[.013,.028,.013],BRONZE)
		_tube("Mechanism",[n*.60,n*.674,n*.72+t*.04],[.030,.023,.003],CREAM)
	# An unspooling tail rides the turning take-up wheel. Its creased, twisting
	# oxide face opens the outer silhouette without covering the combat lens.
	_trace("Mechanism",[Vector3(-.40,.45,-.02),Vector3(-.58,.38,-.04),Vector3(-.71,.27,-.08),Vector3(-.79,.34,-.12),Vector3(-.83,.41,-.09),Vector3(-.92,.37,-.04)],[.021,.031,.029,.025,.024,.006],LEATHER,Vector3.UP)
	_trace("Mechanism",[Vector3(-.58,.405,-.037),Vector3(-.71,.294,-.077),Vector3(-.79,.36,-.115),Vector3(-.83,.429,-.087)],[.002,.004,.003,.001],GOLD,Vector3.UP)
	_reel("Mechanism",Vector3.ZERO,.27,Basis.IDENTITY,BRONZE)

func _sentinel() -> void:
	_place_joint(_rotor,Vector3(0,.17,.114))
	var pendulum_pin:=Vector3(0,-.31,.014)
	_hinges.append(_joint("Pendulum",_root_bone,pendulum_pin))
	if not _sculpting:return
	# Hanging marine chronometer in a brass fork. Separate dial wheel carries
	# the pointer so anticipation stays readable even with its lens unlit.
	_oval("Chassis",Vector3(0,.16,-.048),Vector3(.424,.409,.222),VIOLET,22,10)
	_oval("Chassis",Vector3(0,.163,.105),Vector3(.368,.348,.088),SOOT,20,7)
	_hoop("Chassis",Vector3(0,.17,.148),.378,.036,GOLD,Basis.IDENTITY,0,TAU,38)
	_hoop("Chassis",Vector3(0,.17,.182),.363,.008,CREAM,Basis.IDENTITY,-.11,PI*1.33,35)
	_hoop("Chassis",Vector3(0,.17,.183),.360,.007,BRONZE,Basis.IDENTITY,PI*1.45,TAU-.25,23)
	_hoop("Chassis",Vector3(0,.17,.172),.305,.010,PEWTER,Basis.IDENTITY,0,TAU,32)
	var pivot:=Vector3(0,.17,.200)
	for j in 4:
		var a:float=float(j)*PI*.5+PI*.25
		var pr:=Vector3(cos(a),sin(a),0)
		var cr:=Vector3(-pr.y,pr.x,0)
		var head:=pivot+pr*.348
		_oval("Chassis",head,Vector3(.024,.024,.014),BRONZE,12,5)
		_trace("Chassis",[head+Vector3.BACK*.015-cr*.014,head+Vector3.BACK*.015+cr*.014],[.003,.003],SOOT,pr)
	_hoop("Chassis",pivot,.238,.005,BRONZE,Basis.IDENTITY,.05,PI-.05,22)
	for i in 7:
		var a:=.50+i*.355;var n:=Vector3(cos(a),sin(a),0)
		var cross:=Vector3(-n.y,n.x,0)
		var p:=pivot+n*.20
		_trace("Chassis",[p-n*.010,p+n*.011],[.0025,.0025],PEWTER,cross)
		if i%3==0:
			_trace("Chassis",[p-n*.011+cross*.011,p+n*.011+cross*.011],[.002,.002],GOLD,cross)
	# Maker's small lozenge set into the face below the needle.
	_foil("Chassis",PackedVector2Array([Vector2(-.059,.030),Vector2(0,.066),Vector2(.059,.030),Vector2(0,.004)]),.184,.001,BRONZE)
	_trace("Chassis",[Vector3(-.028,.026,.188),Vector3(0,.042,.188),Vector3(.028,.026,.188)],[.002,.005,.002],CREAM)
	for i in 23:
		var a:=deg_to_rad(-35.+i*(250./22.));var n:=Vector3(cos(a),sin(a),0)
		var p:=Vector3(0,.17,.197)
		_rod("Chassis",p+n*.27,p+n*(.315 if i%3==0 else .292),.011 if i%3==0 else .006,CREAM)
	_foil("Mechanism",PackedVector2Array([Vector2(-.035,-.07),Vector2(.001,.282),Vector2(.028,.076),Vector2(.035,-.07)]),.127,.009,RED,.014)
	_reel("Mechanism",Vector3(0,0,.126),.061,Basis.IDENTITY,BRONZE,false)
	for sgn in [-1.,1.]:
		var s:float=sgn
		_tube("Chassis",[Vector3(s*.36,.23,-.038),Vector3(s*.45,.19,-.05),Vector3(s*.46,-.035,-.067),Vector3(s*.33,-.24,-.035),Vector3(s*.13,-.32,.006)],[.044,.04,.038,.037,.028],BRONZE,8)
		_tube("Chassis",[Vector3(s*.115,-.26,0),Vector3(s*.10,-.46,0),Vector3(s*.075,-.59,.02)],[.065,.075,.028],VIOLET,12)
	_oval("Chassis",Vector3(0,-.125,.149),Vector3(.119,.085,.101),BRONZE)
	_tube("Pendulum",[pendulum_pin,Vector3(0,-.51,.03),Vector3(0,-.64,.03)],[.040,.028,.016],GOLD)
	_oval("Pendulum",Vector3(0,-.65,.03),Vector3(.068,.086,.065),BRONZE)
	_relocate_part("Pendulum",pendulum_pin)
	_hoop("Chassis",Vector3(0,.64,-.04),.075,.018,GOLD,Basis.IDENTITY,0,TAU,16)

func _ribbon() -> void:
	var last:int=_root_bone
	for i in 6:
		var k:="Vertebra%d"%i;var r:=1.-float(i)*.105
		var n:=_joint(k,last,Vector3(0,-.015,-.19) if i else Vector3(0,-.012,-.13))
		last=n;_wings.append(n)
		var fork:=Vector3(0,.01,-.159)
		if i==5:
			_hinges.append(_joint("TailFluke",n,fork))
		if not _sculpting: continue
		_loft(k,Vector3.ZERO,[Vector4(-.22,.014,.075*r,.065*r),Vector4(-.15,.01,.117*r,.108*r),Vector4(-.033,.004,.165*r,.127*r),Vector4(.018,.002,.134*r,.103*r)],JADE if i%2==0 else MOSS,14)
		_hoop(k,Vector3(0,.008,-.019),.123*r,.012*r,GOLD,Basis.IDENTITY,0,TAU,16)
		for sgn in [-1.,1.]:
			var s:float=sgn
			_foil(k,PackedVector2Array([Vector2(s*.085*r,.025*r),Vector2(s*.20*r,.10*r),Vector2(s*.245*r,.12*r),Vector2(s*.18*r,-.015*r),Vector2(s*.10*r,-.045*r)]),-.097,.010,BRONZE,.015)
			# Stamp flows across the dorsal fin; this stays bound to its bone.
			_trace(k,[Vector3(s*.136*r,.033*r,-.081),Vector3(s*.184*r,.068*r,-.083),Vector3(s*.219*r,.093*r,-.091)],[.002,.004,.0015],CREAM)
			var bx:=s*.100*r
			_trace(k,[Vector3(bx,.106*r,-.027),Vector3(bx*.92,.108*r,-.073),Vector3(bx*.85,.100*r,-.112)],[.003,.006,.002],MOSS,Vector3.RIGHT)
			# Scale impressions follow each vertebra instead of joining parts
			# with a texture that slips across the articulated seam.
			for q in 3:
				var depth:float=-.054-q*.021
				_trace(k,[Vector3(s*.114*r,.102*r,depth),Vector3(s*.136*r,.092*r,depth-.011),Vector3(s*.145*r,.079*r,depth-.003)],[.002,.004,.002],BRONZE,Vector3.UP)
			var cover:=[Vector3(s*.143*r,.062*r,-.018),Vector3(s*.151*r,.069*r,-.047),Vector3(s*.136*r,.065*r,-.098),Vector3(s*.111*r,.053*r,-.151)]
			_trace(k,cover,[.005,.012,.010,.002],JADE.lightened(.32),Vector3.UP)
		if i==5:
			for sgn in [-1.,1.]:
				var s:float=sgn
				_tube("TailFluke",[Vector3(s*.028,0,-.14),Vector3(s*.11,.05,-.27),Vector3(s*.16,.08,-.37),Vector3(s*.21,.10,-.44)],[.057,.071,.049,.004],JADE,9)
			_relocate_part("TailFluke",fork)
	if not _sculpting: return
	_loft("Chassis",Vector3.ZERO,[Vector4(-.22,0,.11,.109),Vector4(-.12,.02,.183,.166),Vector4(.06,.054,.226,.192),Vector4(.24,.05,.205,.151),Vector4(.42,.036,.117,.087),Vector4(.48,.041,.071,.04)],JADE,20)
	for sgn in [-1.,1.]:
		var s:float=sgn
		_tube("Chassis",[Vector3(s*.062,.139,.40),Vector3(s*.10,.205,.25),Vector3(s*.17,.216,.10),Vector3(s*.30,.195,-.033),Vector3(s*.38,.181,-.14)],[.010,.021,.030,.023,.004],CREAM)
		_oval("Chassis",Vector3(s*.178,.104,.24),Vector3(.055,.050,.058),GOLD,12,5)
		_oval("Chassis",Vector3(s*.207,.112,.267),Vector3(.029,.032,.028),SOOT,10,4)
		for j in 3:
			_tube("Chassis",[Vector3(s*.192,.114,.12-j*.058),Vector3(s*.228,.045,.097-j*.054),Vector3(s*.211,-.049,.059-j*.051)],[.010,.014,.007],BRONZE)
		_tube("Chassis",[Vector3(s*.078,.014,.415),Vector3(s*.156,-.012,.55),Vector3(s*.234,-.02,.578),Vector3(s*.32,-.019,.51)],[.022,.016,.011,.003],GOLD)
		for j in 4:
			var z:=.25-j*.065
			var x:=s*(.086+j*.008)
			var y:=.182+j*.014
			_trace("Chassis",[Vector3(x,y,z),Vector3(x+s*.044,y-.019,z-.019),Vector3(x+s*.068,y-.028,z-.014)],[.0015,.006,.002],MOSS,Vector3.FORWARD)

func _animate(dt: float) -> void:
	var warn:=_mode==Move.WARN;var dive:=_mode==Move.DIVE;var t:=_phase
	var wave:=sin(t*3.8);var charge:=1. if warn else 0.
	_body.position.y=float([1.10,.74,1.03,1.43,1.28,.88][kind])+wave*float([.078,.025,.035,.052,.063,.070][kind])
	_body.rotation.x=lerpf(_body.rotation.x,-.23 if dive else (sin(t*15.)*.034 if warn else 0.),minf(1.,dt*12.))
	_body.rotation.z=_impact*1.15
	_lens.scale=_lens_size*((1.28+.20*sin(t*17.) if warn else 1.0+.035*wave)+_impact*1.6)
	_set_charge(warn)
	_reel_angle=fmod(_reel_angle+dt*(3.2 if warn else .61),TAU)
	match kind:
		0:
			for i in _wings.size():
				var s:float=-1. if i==0 else 1.
				var f:=sin(t*(15. if warn else 8.5))
				_turn_joint(_wings[i],Vector3(0.,s*(f*.46+(.27 if dive else 0.)),s*(.08*sin(t*7.)+.14*charge)))
				var follow:=sin(t*(15. if warn else 8.5)-.42)
				_turn_joint(_hinges[i],Vector3(.12*follow,s*.24*follow,s*.13*follow))
			_turn_joint(_rotor,Vector3(0,0,_reel_angle))
		1:
			for i in _wings.size():
				var roll:=fmod(-_reel_angle*4.,TAU)
				_turn_joint(_wings[i],Vector3(roll,0,0))
				var mount:=_skeleton.get_bone_rest(_wings[i]).origin
				mount.y+=sin(t*5.0+float(i)*PI)*(.021 if not warn else .010)
				_skeleton.set_bone_pose_position(_wings[i],mount)
			_body.rotation.z+=sin(t*2.4)*.07
			_turn_joint(_rotor,Vector3(0,_reel_angle,0))
		2:
			for i in _wings.size():
				var f:=sin(t*(8. if warn else 4.2)+PI*float((i+i/2)%2))
				var s:float=1. if i%2 else -1.
				_turn_joint(_wings[i],Vector3(0,.12*cos(t*4.2+PI*float(i%2)),s*(.10*f-.13*charge)))
				_turn_joint(_hinges[i],Vector3(.11*f,0.,s*(-.18*f-.10*charge)))
			_turn_joint(_rotor,Vector3(0,_reel_angle,0))
		3:
			var shifting:=boss_shift_active()
			var recovering:=_mode==Move.REST
			var second:=boss_phase()==2
			if not warn:
				var bead:=_boss_rest_bead if recovering else _glow
				if _lens.material_override!=bead: _lens.material_override=bead
			if recovering:
				_body.position.y-=.26 if shifting else .15
			for i in _wings.size():
				var s:float=-1. if i==0 else 1.
				var reset:=.18 if shifting else (.11 if recovering else 0.)
				var open:=.095 if second and not recovering else 0.
				var swing:=s*(.065*sin(t*2.1+float(i))+.33*charge+open-reset)
				_turn_joint(_wings[i],Vector3(-.49*charge+sin(t*2.7+float(i))*.055+reset,0,swing))
				var closing:=.32*charge if not recovering else -.18
				_turn_joint(_hinges[i],Vector3(closing+sin(t*2.7+float(i)-.45)*.115,s*.065*charge,0.))
			var turn:=0.08 if shifting else ((2.04 if second else 1.54) if warn else (.48 if second else .293))
			_clockwork=fmod(_clockwork+dt*turn,TAU)
			_turn_joint(_rotor,Vector3(0,0,_clockwork))
		4:
			var beat:=sentinel_beat()
			_show_sentinel_beat(beat)
			var desired:=sin(t*1.7)*.82 if not warn else -1.05+sin(t*16.)*.14
			if beat==1:desired=0. # Needle locks vertically, not just a color change.
			elif beat==2:
				desired=1.30
				_body.position.y-=.22
				_body.rotation.z-=.27
			_dial_angle=lerpf(_dial_angle,desired,minf(1.,dt*19.))
			_turn_joint(_rotor,Vector3(0,0,_dial_angle))
			_turn_joint(_hinges[0],Vector3(.055*sin(t*2.),0.,sin(t*2.1-.66)*(.24 if not warn else .095)))
			_body.rotation.z+=sin(t*2.)*.066
		5:
			for i in _wings.size():
				var bend:=sin(t*(7.4 if dive else 3.9)-i*.67)*(.23 if warn else .17)
				_turn_joint(_wings[i],Vector3(.057*cos(t*3.-i*.48),bend,0.))
			_turn_joint(_hinges[0],Vector3(.11*sin(t*3.9-2.3),.25*sin(t*(7.4 if dive else 3.9)-4.1),.06*cos(t*4.7)))
