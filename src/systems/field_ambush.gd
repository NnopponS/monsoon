extends Node3D
## The pump's optional Far Shore overload. The market's regular encounters,
## chapter objectives and both room modes are unchanged by this solo trial.

const POINT := Vector3(-95.0, 0.08, 68.0)
const ANCHOR := Vector3(-95.0, 0.10, 78.0)
const REG := "far-shore-overload"
const ECHO := preload("res://src/core/echo.gd")
const WAVE_SHAPES := [[0,0,1],[5,0,1]]
const WAVE_POINTS := [
	[Vector3(-4.8,0,-.7),Vector3(4.5,0,2.5),Vector3(1.5,0,7.5)],
	[Vector3(-1.5,0,7.5),Vector3(-5.6,0,1.5),Vector3(5.6,0,4.0)]
]
const RETURN_CHARGE := 26.0
const LIMIT := 27.0
var g
var wave:=0
var pause:=0.0
var active:=false
var scrape_played:=false
var silhouettes:Array[Node3D]=[]

func install(game:Node3D)->void:
	g=game

func reset()->void:
	silhouettes.clear()
	wave=0
	pause=0.
	active=false
	scrape_played=false
	if is_instance_valid(g.recorder):g.recorder.set_overload_style(false)

func can_start()->bool:
	return (not active and g.rpg.active and g.screen=="play" and not g.progress.get(REG,false)
		and not g.coop.host() and not g.coop.guest() and g.active_area.is_empty() and g._alive_at("pump")==0)

func start()->bool:
	if not can_start():return false
	active=true
	g.recorder.set_overload_style(true)
	g._refresh_marks()
	# Initial approach is calm. Starting the switch gives a whole second to read the yard.
	pause=1.0
	g.ui.toast(g.t("วงจรทดสอบเริ่มทำงาน • ยิงขณะเคลื่อนที่","Test loop armed · fire on the move"))
	g.sound.directional("switch",POINT+Vector3.UP,-18.)
	return true

func running()->bool:
	return active

func step(dt:float)->void:
	if not active:return
	if g.coop.host() or g.coop.guest() or g.player.position.distance_squared_to(ANCHOR)>LIMIT*LIMIT:
		abort()
		return
	if pause>0.:
		pause=maxf(0.,pause-dt)
		if is_zero_approx(pause):_spawn_wave()
		return
	if g._alive_at(REG)>0:return
	g.energy=minf(100.,g.energy+RETURN_CHARGE)
	if wave>=WAVE_SHAPES.size():
		active=false
		g.recorder.set_overload_style(false)
		g.progress[REG]=true
		g._refresh_marks()
		g.sound.directional("open",POINT+Vector3.UP,-17.)
		g.ui.toast(g.t("วงจรทดสอบเสถียรแล้ว","Test loop stabilized"))
		g._write()
	else:
		pause=.85
		g.ui.toast(g.t("เติมพลังจากวงจร • สลับเครื่องมือได้","Field current recovered · switch tools now"))

func abort()->void:
	for echo:Node3D in silhouettes:
		if is_instance_valid(echo) and not echo.get_meta("dead",false):
			echo.set_meta("dead",true)
			echo.queue_free()
	reset()
	g._refresh_marks()
	g.ui.toast(g.t("ออกจากวงจรทดสอบแล้ว","Test loop reset"))

func _spawn_wave()->void:
	for i in WAVE_SHAPES[wave].size():
		var foe:Node3D=ECHO.new()
		g.encounter_root.add_child(foe)
		foe.position=ANCHOR+Vector3(WAVE_POINTS[wave][i])
		foe.set_meta("region",REG)
		foe.set_meta("reward",REG+"-"+str(wave)+"-"+str(i))
		foe.set_meta("dead",false)
		foe.defeated.connect(g._defeated.bind(foe))
		foe.strike.connect(g._enemy_hit.bind(foe))
		foe.setup(g.player,1,WAVE_SHAPES[wave][i],1,g._difficulty_id() if g.has_method("_difficulty_id") else "standard")
		# Readable staggered pressure: the first and second echoes cannot wind up simultaneously.
		foe._delay=.12+.34*float(i)
		g.live.append(foe)
		silhouettes.append(foe)
	wave+=1
	if wave==2 and not scrape_played:
		scrape_played=true
		# Short in-world reveal, not a screen overlay. No surprise cue or
		# camera motion for reduced-motion players.
		if not g.player.reduced_motion:
			var at:=ANCHOR+Vector3(-1.5,.8,7.5)
			if "threat_scrape" in g.sound.clips:g.sound.directional("threat_scrape",at,-21.)
			else:g.sound.directional("switch",at,-22.)

func objective()->String:
	if pause>0. and wave==0:return g.t("เตรียมรับคลื่นรบกวน","The test loop is waking")
	if pause>0.:return g.t("สลับเครื่องมือระหว่างระลอก","Swap tools before the next surge")
	return g.t("ระลอกสัญญาณ","Signal surge")+" %d / 2 · %d"%[wave,g._alive_at(REG)]

func repeat_held()->bool:
	if not active or pause>0.:return false
	# Flash/tap joystick/touch stay single-pulse. Standard native inputs
	# additionally let the trigger repeat at each tool's existing cooldown.
	if Input.is_physical_key_pressed(KEY_F):return true
	if Input.mouse_mode==Input.MOUSE_MODE_CAPTURED and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):return true
	var pad:int=g.player.pad_device
	return pad>=0 and (Input.is_joy_button_pressed(pad,JOY_BUTTON_RIGHT_SHOULDER)
		or bool(g.player._pad_trigger.get(pad,false)))

func feedback(origin:Vector3,aim:Vector3,tint:Color,first_target:Node3D)->void:
	var endpoint:=origin+aim*18.
	if is_instance_valid(first_target):endpoint=first_target.global_position+Vector3.UP*.88
	else:
		var q:=PhysicsRayQueryParameters3D.create(origin,endpoint,1,[g.player.get_rid()])
		var hit:=get_world_3d().direct_space_state.intersect_ray(q)
		if not hit.is_empty():endpoint=hit.position
	if is_instance_valid(first_target) and "signal_hit" in g.sound.clips:
		g.sound.directional("signal_hit",endpoint,-16.)
	var socket:Vector3=g.recorder.flare_socket()
	var launch:= socket if socket.is_finite() else origin+aim*.8
	var distance:=launch.distance_to(endpoint)
	if distance<.28:return
	# Fast-moving, thin luminous tracer; the ray is the gameplay authority.
	# The visual is stationary and fades immediately when reduced motion is on.
	var shot:=MeshInstance3D.new()
	var tube:=CylinderMesh.new()
	tube.top_radius=.018
	tube.bottom_radius=.027
	tube.height=minf(distance,1.8)
	tube.radial_segments=5
	shot.mesh=tube
	var mat:=StandardMaterial3D.new()
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color=tint
	mat.emission_enabled=true
	mat.emission=tint
	mat.emission_energy_multiplier=.42
	shot.material_override=mat
	shot.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(shot)
	var heading:=launch.direction_to(endpoint)
	shot.global_position=launch.lerp(endpoint,.12)
	var axis:=Vector3.UP.cross(heading)
	shot.basis=Basis(axis.normalized(),acos(clampf(Vector3.UP.dot(heading),-1.,1.))) if axis.length_squared()>.001 else Basis.IDENTITY
	if g.player.reduced_motion:
		get_tree().create_timer(.075).timeout.connect(shot.queue_free)
		return
	var anim:=shot.create_tween()
	anim.tween_property(shot,"global_position",endpoint,.085)
	anim.tween_property(shot,"scale",Vector3.ONE*.27,.055)
	anim.tween_callback(shot.queue_free)
