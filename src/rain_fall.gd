extends GPUParticles3D
## Camera-following monsoon rain: streaks falling in a box volume that recenters
## on the player. Density scales with ambience rain intensity.

func _ready() -> void:
	amount = 480
	lifetime = 0.75
	visibility_aabb = AABB(Vector3(-22, -12, -22), Vector3(44, 30, 44))
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(0.06, -1.0, 0.03)
	pm.spread = 3.0
	pm.initial_velocity_min = 13.0
	pm.initial_velocity_max = 16.0
	pm.gravity = Vector3(0, -9.0, 0)
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(17.0, 1.0, 17.0)
	pm.scale_min = 0.55
	pm.scale_max = 1.15
	pm.damping_min = 0.0
	pm.damping_max = 0.0
	process_material = pm
	var quad := QuadMesh.new()
	quad.size = Vector2(0.009, 0.30)
	quad.orientation = QuadMesh.FACE_Z
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.55, 0.65, 0.78, 0.26)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	quad.material = mat
	draw_pass_1 = quad
	emitting = true

var host: Node3D = null
var intensity := 1.0
var quality_scale: float = 1.0

func _process(_dt: float) -> void:
	if host:
		var hp := host.global_position
		global_position = Vector3(hp.x, hp.y + 9.5, hp.z)
	amount_ratio = clampf(intensity * quality_scale, 0.15, 1.0)
	# heavier rain reads heavier: streaks go from misty threads to full monsoon ropes
	var qm := draw_pass_1.material as StandardMaterial3D
	if qm: qm.albedo_color.a = 0.16 + 0.30 * clampf(intensity, 0.0, 1.0)
