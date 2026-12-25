class_name PbdStyle
extends RefCounted
## Runtime POSTAL: Brain Damaged-inspired retro-comic stylizer for Godot 4.7.2 (GL Compatibility).
## Applies toon diffuse/specular, nearest-mipmap retro texel filtering, comic rim highlights,
## and shared inverted-hull ink outlines while strictly preserving protected surfaces
## (water, paper/ledger prints, sign lamp glass, and existing ShaderMaterials).

const OUTLINE_SHADER_PATH := "res://assets/shaders/pbd_outline.gdshader"
const SKIP_EXACT := ["Counter_and_ledger", "Sign_lamp_glass", "Khlong_current", "TaLang_current"]
const SKIP_SUBSTR := ["water", "paper", "ledger"]

static var _outline_shader: Shader = null
static var _outline_cache: Dictionary = {}  # key: "width:hex" -> ShaderMaterial


static func _get_outline_mat(width: float, col: Color = Color(0.05, 0.07, 0.09)) -> ShaderMaterial:
	if _outline_shader == null and ResourceLoader.exists(OUTLINE_SHADER_PATH):
		_outline_shader = load(OUTLINE_SHADER_PATH)
	if _outline_shader == null:
		return null
	var key := "%.4f:%s" % [width, col.to_html(false)]
	if _outline_cache.has(key):
		return _outline_cache[key]
	var sm := ShaderMaterial.new()
	sm.shader = _outline_shader
	sm.set_shader_parameter("outline_color", col)
	sm.set_shader_parameter("outline_width", width)
	sm.set_meta("pbd_outline_mat", true)
	_outline_cache[key] = sm
	return sm


static func _should_skip_node(n: Node) -> bool:
	var nm := str(n.name)
	if nm in SKIP_EXACT:
		return true
	var low := nm.to_lower()
	for sub in SKIP_SUBSTR:
		if sub in low:
			return true
	return false


static func apply_tree(root_node: Node, outline_width: float = 0.006, enable_outline: bool = false, outline_color: Color = Color(0.05, 0.07, 0.09)) -> void:
	if root_node == null:
		return
	var mat_cache: Dictionary = {}
	var outline_mat := _get_outline_mat(outline_width, outline_color) if (enable_outline and outline_width > 0.0005) else null
	var nodes: Array[Node] = []
	if root_node is MeshInstance3D:
		nodes.append(root_node)
	nodes.append_array(root_node.find_children("*", "MeshInstance3D", true, false))

	for nd in nodes:
		var mi := nd as MeshInstance3D
		if mi == null or mi.mesh == null or _should_skip_node(mi):
			continue
		if mi.material_override is ShaderMaterial:
			continue
		if mi.material_override is BaseMaterial3D:
			var sm_ov := _style_base_mat(mi.material_override as BaseMaterial3D, outline_mat, mat_cache)
			if sm_ov != null:
				mi.material_override = sm_ov
			continue
		var scount := mi.mesh.get_surface_count()
		for si in scount:
			var src: Material = mi.get_surface_override_material(si)
			if src == null:
				src = mi.mesh.surface_get_material(si)
			if src == null or src is ShaderMaterial:
				continue
			if src is BaseMaterial3D:
				var mname := src.resource_name.to_lower()
				if "paper" in mname or "water" in mname or "glass" in mname:
					continue
				var styled := _style_base_mat(src as BaseMaterial3D, outline_mat, mat_cache)
				if styled != null:
					mi.set_surface_override_material(si, styled)


static func _style_base_mat(src: BaseMaterial3D, outline_mat: ShaderMaterial, mat_cache: Dictionary) -> BaseMaterial3D:
	if src.has_meta("pbd_styled"):
		if outline_mat != null and src.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED:
			src.next_pass = outline_mat
			src.set_meta("pbd_saved_outline", outline_mat)
		elif outline_mat == null and src.next_pass != null and src.next_pass.has_meta("pbd_outline_mat"):
			src.next_pass = null
		return src
	var rid_key := str(src.get_rid().get_id()) + ":" + (str(outline_mat.get_rid().get_id()) if outline_mat != null else "no")
	if mat_cache.has(rid_key):
		return mat_cache[rid_key]
	var m := src.duplicate() as BaseMaterial3D
	m.diffuse_mode = BaseMaterial3D.DIFFUSE_BURLEY
	m.specular_mode = BaseMaterial3D.SPECULAR_SCHLICK_GGX
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	m.roughness = clampf(m.roughness, 0.25, 0.90)
	m.rim_enabled = true
	m.rim = 0.28
	m.rim_tint = 0.55
	if outline_mat != null and m.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED and m.next_pass == null:
		m.next_pass = outline_mat
		m.set_meta("pbd_saved_outline", outline_mat)
	m.set_meta("pbd_styled", true)
	mat_cache[rid_key] = m
	return m


static func set_outlines_enabled(root_node: Node, enabled: bool) -> void:
	if root_node == null:
		return
	var nodes: Array[Node] = []
	if root_node is MeshInstance3D:
		nodes.append(root_node)
	nodes.append_array(root_node.find_children("*", "MeshInstance3D", true, false))
	for nd in nodes:
		var mi := nd as MeshInstance3D
		if mi == null or mi.mesh == null or _should_skip_node(mi):
			continue
		if mi.material_override is BaseMaterial3D and mi.material_override.has_meta("pbd_styled"):
			_toggle_mat_outline(mi.material_override as BaseMaterial3D, enabled)
		for si in mi.mesh.get_surface_count():
			var sm := mi.get_surface_override_material(si)
			if sm is BaseMaterial3D and sm.has_meta("pbd_styled"):
				_toggle_mat_outline(sm as BaseMaterial3D, enabled)


static func _toggle_mat_outline(m: BaseMaterial3D, enabled: bool) -> void:
	if enabled:
		if m.next_pass == null and m.has_meta("pbd_saved_outline"):
			m.next_pass = m.get_meta("pbd_saved_outline")
	else:
		if m.next_pass != null and m.next_pass.has_meta("pbd_outline_mat"):
			m.next_pass = null
