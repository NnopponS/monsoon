extends Node3D
## Cosmetic story prop, attached directly to the listening Camera3D.
## No world collision, player input, audio, timers or investigation-state mutation.
const RECORDER := preload("res://assets/models/weapons/reel_recorder.glb")
const HANDS := preload("res://assets/ch1_player_hands/recorder_grips.glb")
const SLEEVE_CANVAS := preload("res://assets/models/weapons/fp_hands_cloth.png")
const PROP_LAYER := 1 << 18

var drawn := false
var _reduced := false
var _raise := 0.0
var _needle_target := 0.0
var _transport_target := 0.0
var _transport := 0.0
var _needle: Node3D
var _reel_l: Node3D
var _reel_r: Node3D
var _mount: Node3D
var _sleeve_cloth:Material

func _ready() -> void:
	_mount = Node3D.new()
	add_child(_mount)
	# Preserve the recorder's established camera pose; both grips are authored
	# in the casting's own space so hands cannot slide away during a raise/turn.
	var r := Node3D.new()
	_mount.add_child(r)
	r.position = Vector3(0.17,-0.178,-0.62)
	r.rotation_degrees = Vector3(0,-13,-8)
	var device: Node3D = RECORDER.instantiate()
	r.add_child(device)
	device.rotation_degrees.y = -24
	var grip := device.find_child("GripSocket",true,false) as Node3D
	device.position = -r.to_local(grip.global_position) + Vector3(-0.041,0.029,-0.029)
	var hands:Node3D=HANDS.instantiate()
	device.add_child(hands)
	var cloth:=StandardMaterial3D.new()
	cloth.albedo_texture=SLEEVE_CANVAS
	cloth.roughness=.89
	cloth.cull_mode=BaseMaterial3D.CULL_DISABLED
	_sleeve_cloth=cloth
	_sew_sleeve(device,true)
	_sew_sleeve(device,false)
	_needle = device.find_child("MeterNeedle",true,false) as Node3D
	_light_meter_face(device)
	_reel_l = device.find_child("Reel_L",true,false) as Node3D
	_reel_r = device.find_child("Reel_R",true,false) as Node3D
	for m: MeshInstance3D in _mount.find_children("*","MeshInstance3D",true,false):
		m.layers = PROP_LAYER
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Gentle reflected sky fill on this rig only; no light/casts on the pier.
	var fill := OmniLight3D.new()
	fill.light_cull_mask = PROP_LAYER
	fill.light_color = Color("#ccd7db")
	fill.light_energy = 0.48
	fill.omni_range = 1.25
	fill.omni_attenuation = 0.8
	fill.position = Vector3(-0.18,0.21,-0.05)
	add_child(fill)
	visible = drawn
	set_process(drawn)
	if _reduced and drawn: _raise = 1.0
	_pose()
	_gauge(0.0)

## A faint backlit scale, not a lamp on the housing. The printed ticks mask the
## face emission, so they stay dark; the moving index retains its own red paint.
func _light_meter_face(device: Node3D) -> void:
	for part: String in ["Analog register", "Needle"]:
		var mesh := device.find_child(part,true,false) as MeshInstance3D
		if not mesh: continue
		var source := mesh.get_active_material(0) as StandardMaterial3D
		if not source: continue
		var local := source.duplicate() as StandardMaterial3D
		local.emission_enabled = true
		if part == "Analog register":
			local.emission = Color("#f0c386")
			local.emission_texture = local.albedo_texture
			local.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
			local.emission_energy_multiplier = 0.42
		else:
			local.emission = Color("#b9542e")
			local.emission_energy_multiplier = 0.18
		mesh.set_surface_override_material(0,local)

# Match the cut plane of each actual Blender wrist. A double-turned canvas
# opening overlaps the heel a few millimetres before tapering toward the elbow.
func _sew_sleeve(rig:Node3D,right:bool):
	var side:=1.0 if right else -1.0
	var direction:=Vector3(side*.27,-.75,.60).normalized()
	var wrist:=Vector3(side*.190,-.103 if right else -.113,.062)
	var cuff:=wrist-direction*.005
	var broad:=Vector3(0,.88,.40)
	var along_x:=(broad-direction*direction.dot(broad)).normalized()
	var along_z:=along_x.cross(direction).normalized()
	var seam:=SurfaceTool.new();seam.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings:=[0.0,.002,.006,.010,.016,.036,.070,.138,.204,.259,.290]
	var widths:=[.031,.0325,.0324,.0320,.031,.032,.035,.040,.045,.050,.052]
	var depths:=[.0198,.021,.021,.0208,.0198,.022,.026,.031,.037,.042,.044]
	var segs:=16
	for i in rings.size():
		for j in segs+1:
			var theta:=TAU*j/segs
			var fold:=1.0+.026*sin(3*theta+i*.8)
			var radius:Vector3=(along_x*cos(theta)*float(widths[i])+along_z*sin(theta)*float(depths[i]))*fold
			seam.set_normal((along_x*cos(theta)/float(widths[i])+along_z*sin(theta)/float(depths[i])).normalized())
			seam.set_uv(Vector2(float(j)/segs,float(rings[i])*4.0))
			seam.add_vertex(cuff+direction*float(rings[i])+radius)
	for i in rings.size()-1:
		for j in segs:
			var a:=i*(segs+1)+j
			var b:=a+segs+1
			for v:int in [a,a+1,b,a+1,b+1,b]:seam.add_index(v)
	var sh:=MeshInstance3D.new()
	sh.name="RecorderSleeveR" if right else "RecorderSleeveL"
	sh.mesh=seam.commit()
	if _sleeve_cloth:sh.material_override=_sleeve_cloth
	rig.add_child(sh)

func set_drawn(active: bool) -> void:
	if drawn == active: return
	drawn = active
	if not drawn:
		_needle_target = 0.0
		_transport_target = 0.0
		_transport = 0.0
		if _needle:
			_needle.rotation.z = 0.0
			_gauge(0.0)
	if not _mount: return
	if active: visible = true
	set_process(true)
	var camera := get_parent() as Camera3D
	if _reduced or (not active and camera and not camera.current):
		_raise = 1.0 if active else 0.0
		_pose()
		visible = active
		set_process(active)

## level = actual observed knocks (0–3), sequence_index = solved groups (0–3).
## Same state is idempotent. Only real signal changes displace the archive needle.
func set_group(level: int, sequence_index: int, completed: bool = false) -> void:
	if not drawn: return
	_needle_target = deg_to_rad(44.0*clampi(level,0,3)/3.0)
	_transport_target = deg_to_rad(28.0*(3 if completed else clampi(sequence_index,0,3)))
	if _reduced and _needle: _gauge(1.0)

func set_reduced_motion(active: bool) -> void:
	_reduced = active
	if _mount and _reduced: _process(1.0)

func _process(delta: float) -> void:
	var camera := get_parent() as Camera3D
	if not drawn and camera and not camera.current:
		_raise = 0.0
	else:
		_raise = move_toward(_raise,1.0 if drawn else 0.0,1.0 if _reduced else delta*4.6)
	_pose()
	_gauge(delta)
	if not drawn and _raise == 0.0:
		visible = false
		set_process(false)

func _pose() -> void:
	var v := get_viewport().get_visible_rect().size
	var aspect := v.x/maxf(v.y,1.0)
	var portrait := 1.0-smoothstep(0.46,1.25,aspect)
	var rest := 1.0-smoothstep(0.0,1.0,_raise)
	# Rotate / translate as one physical assembly. A 308 mm lid does not
	# shrink to 114 mm when the player turns a phone upright.
	_mount.position = portrait*Vector3(-.108,-.065,-.285)+Vector3.DOWN*rest*.27
	# Translate both wrists as one unit. A little more camera distance makes
	# the case smaller without changing the grip relationship or portrait fit.
	var wide := smoothstep(1.0,1.6,aspect)
	_mount.position += wide * Vector3(0.053,-0.038,-0.073)
	_mount.rotation_degrees.x = rest*10.0

func _gauge(delta: float) -> void:
	_needle.rotation.z = move_toward(_needle.rotation.z,_needle_target,TAU if _reduced else delta*4.6)
	_transport = move_toward(_transport,_transport_target,TAU if _reduced else delta*5.5)
	_reel_l.rotation.z = _transport
	_reel_r.rotation.z = _transport
