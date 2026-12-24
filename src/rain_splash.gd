extends GPUParticles3D
## Rain impact splashes: tiny upward puffs in a wide flat volume around the player.

func _ready() -> void:
	amount = 160
	lifetime = 0.22
	visibility_aabb = AABB(Vector3(-16, -2, -16), Vector3(32, 6, 32))
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(0, 1.0, 0)
	pm.spread = 40.0
	pm.initial_velocity_min = 0.28
	pm.initial_velocity_max = 0.55
	pm.gravity = Vector3(0, -7.0, 0)
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(13.0, 0.05, 13.0)
	pm.scale_min = 0.5
	pm.scale_max = 1.4
	process_material = pm
	var quad := QuadMesh.new()
	quad.size = Vector2(0.05, 0.018)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.7, 0.78, 0.88, 0.22)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	quad.material = mat
	draw_pass_1 = quad
	emitting = true

var host: Node3D = null
var quality_scale: float = 1.0

func _process(_dt: float) -> void:
	if host:
		var hp := host.global_position
		global_position = Vector3(hp.x, hp.y + 0.06, hp.z)
	amount_ratio = clampf(quality_scale, 0.15, 1.0)
