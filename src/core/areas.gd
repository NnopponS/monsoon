extends Node3D
## Twenty hand-placed encounter yards. All geometry is authored, not RNG scatter.
## The four five-site circuits are independent of the existing six main landmarks.
# The Rain Gauge Garden is a separate plot west of the school footprint;
# all geometry, triggers, station offsets and route guidance share this anchor.
const SITES: Array[Dictionary] = [
	{"id": "icehouse", "title": "Rice Storehouse", "title_th": "โรงเก็บข้าว", "position": Vector3(-119,0,-86), "kind": "sequence", "goal": "Vent the storehouse, turn the grain wheel, release the rice sacks.", "goal_th": "เปิดพัดลมระบาย หมุนวาล์ว แล้วปล่อยข้าว", "tier": 1, "wing": "market", "foes": [0], "hold": 0, "stations": [Vector3(-4,0,1), Vector3(0,0,-3), Vector3(4,0,1)], "labels": ["Ventilation fan", "Gate wheel", "Rrice chute"], "labels_th": ["พัดลมระบาย", "วาล์วน้ำ", "รางข้าว"]},
	{"id": "looms", "title": "Silk Weavers’ Court", "title_th": "ลานกี่ทอผ้า", "position": Vector3(-135,0,-58), "kind": "collect", "goal": "Recover three dyed shuttles from the textile racks.", "goal_th": "เก็บกระสวยสามสีจากราวผ้า", "tier": 2, "wing": "market", "foes": [0, 1], "hold": 0, "stations": [Vector3(-4,0,-1), Vector3(2,0,-3), Vector3(4,0,2)], "labels": ["Indigo shuttle", "Lac shuttle", "Ochre shuttle"], "labels_th": ["กระสวยคราม", "กระสวยครั่ง", "กระสวยเหลือง"]},
	{"id": "kiln", "title": "Dragon Kiln", "title_th": "เตาเผาโอ่ง", "position": Vector3(-176,0,-71), "kind": "defend", "goal": "Hold the firing yard until the pottery cools.", "goal_th": "ยืนคุมลานเผาจนโอ่งเย็นลง", "tier": 3, "wing": "market", "foes": [1, 0, 0], "hold": 12, "stations": [Vector3(0,0,0)], "labels": ["Firing yard"], "labels_th": ["ลานเผา"]},
	{"id": "weighhouse", "title": "Rice Weigh House", "title_th": "โรงชั่งข้าว", "position": Vector3(-180,0,-105), "kind": "sequence", "goal": "Tare the scale, set the weight, print the docket.", "goal_th": "ตั้งศูนย์ชั่ง วางตุ้ม แล้วพิมพ์ใบชั่ง", "tier": 4, "wing": "market", "foes": [1, 2, 0], "hold": 0, "stations": [Vector3(-4,0,1), Vector3(0,0,-3), Vector3(4,0,1)], "labels": ["Tare dial", "Brass weight", "Ticket press"], "labels_th": ["หน้าปัดศูนย์", "ตุ้มน้ำหนัก", "แท่นพิมพ์"]},
	{"id": "shadow", "title": "Shadow Theatre", "title_th": "โรงหนังตะลุง", "position": Vector3(-178,0,-167), "kind": "purge", "goal": "Clear the troupe of paper echoes before curtain call.", "goal_th": "สลายเงากระดาษให้หมดก่อนเปิดม่าน", "tier": 5, "wing": "market", "foes": [0, 1, 2, 3], "hold": 0, "stations": [Vector3(0,0,0)], "labels": ["The shadow screen"], "labels_th": ["จอหนังตะลุง"]},
	{"id": "rainlab", "title": "Rain Gauge Garden", "title_th": "สวนวัดฝน", "position": Vector3(55,0,-116), "kind": "collect", "goal": "Read the gauges for yesterday, dawn, and the storm.", "goal_th": "อ่านมาตรวัดฝนเมื่อวาน ย่ำรุ่ง และช่วงพายุ", "tier": 1, "wing": "school", "foes": [0, 1], "hold": 0, "stations": [Vector3(-4,0,1), Vector3(0,0,-3), Vector3(4,0,1)], "labels": ["Yesterday gauge", "Dawn gauge", "Storm gauge"], "labels_th": ["มาตรเมื่อวาน", "มาตรรุ่งเช้า", "มาตรพายุ"]},
	{"id": "observatory", "title": "Tin Roof Observatory", "title_th": "หอดูดาวหลังคาสังกะสี", "position": Vector3(38,0,-155), "kind": "sequence", "goal": "Set azimuth, lift the lens, uncover the eyepiece.", "goal_th": "ตั้งมุม หมุนเลนส์ แล้วเปิดช่องตา", "tier": 2, "wing": "school", "foes": [1, 0], "hold": 0, "stations": [Vector3(-4,0,-1), Vector3(2,0,-3), Vector3(4,0,2)], "labels": ["Azimuth arch", "Lens wheel", "Eyepiece"], "labels_th": ["วงแหวนมุม", "วงล้อเลนส์", "ช่องตา"]},
	{"id": "botany", "title": "Orchid Shade House", "title_th": "เรือนกล้วยไม้", "position": Vector3(81,0,-164), "kind": "defend", "goal": "Keep the mist beds clear while cuttings take water.", "goal_th": "คุมแปลงพ่นหมอกจนกิ่งชำได้รับน้ำ", "tier": 3, "wing": "school", "foes": [0, 2, 1], "hold": 14, "stations": [Vector3(0,0,0)], "labels": ["Mist beds"], "labels_th": ["แปลงพ่นหมอก"]},
	{"id": "typeset", "title": "Letterpress Room", "title_th": "โรงพิมพ์ตัวเรียง", "position": Vector3(121,0,-173), "kind": "collect", "goal": "Retrieve the three surviving printing blocks.", "goal_th": "ตามเก็บบล็อกตัวพิมพ์ที่เหลือสามชิ้น", "tier": 4, "wing": "school", "foes": [2, 0, 1, 0], "hold": 0, "stations": [Vector3(-4,0,1), Vector3(0,0,-3), Vector3(4,0,1)], "labels": ["Weather block", "Ferry block", "Flood block"], "labels_th": ["บล็อกอากาศ", "บล็อกเรือ", "บล็อกน้ำหลาก"]},
	{"id": "masks", "title": "Mask Workshop", "title_th": "โรงหน้ากาก", "position": Vector3(177,0,-154), "kind": "purge", "goal": "Break the echo cast occupying the mask workshop.", "goal_th": "สลายกลุ่มเงาที่เข้ายึดโรงหน้ากาก", "tier": 5, "wing": "school", "foes": [2, 1, 0, 3], "hold": 0, "stations": [Vector3(0,0,0)], "labels": ["Mask stand"], "labels_th": ["แท่นหน้ากาก"]},
	{"id": "sluice", "title": "Three-Gate Sluice", "title_th": "ประตูน้ำสามบาน", "position": Vector3(-119,0,55), "kind": "sequence", "goal": "Open intake, equalize the basin, unlock the outflow.", "goal_th": "เปิดทางน้ำเข้า ปรับระดับ แล้วเปิดทางน้ำออก", "tier": 1, "wing": "pump", "foes": [1, 1], "hold": 0, "stations": [Vector3(-4,0,1), Vector3(0,0,-3), Vector3(4,0,1)], "labels": ["Intake", "Balance wheel", "Outflow"], "labels_th": ["ทางน้ำเข้า", "วงล้อปรับระดับ", "ทางน้ำออก"]},
	{"id": "pots", "title": "Fish Trap Yard", "title_th": "ลานสานลอบ", "position": Vector3(-165,0,64), "kind": "collect", "goal": "Find the three trap tags among bamboo creels.", "goal_th": "หาแผ่นป้ายลอบสามใบในลานเครื่องจักสาน", "tier": 2, "wing": "pump", "foes": [0, 1, 2], "hold": 0, "stations": [Vector3(-4,0,-1), Vector3(2,0,-3), Vector3(4,0,2)], "labels": ["Shallows tag", "Mangrove tag", "Deep tag"], "labels_th": ["ป้ายน้ำตื้น", "ป่าโกงกาง", "ป้ายน้ำลึก"]},
	{"id": "paddy", "title": "Terrace Seed Bank", "title_th": "ยุ้งเมล็ดพันธุ์", "position": Vector3(-178,0,114), "kind": "defend", "goal": "Stand in the seed yard while the grain seal dries.", "goal_th": "เฝ้าลานเมล็ดพันธุ์จนตราผนึกแห้ง", "tier": 3, "wing": "pump", "foes": [2, 1, 1], "hold": 15, "stations": [Vector3(0,0,0)], "labels": ["Seed yard"], "labels_th": ["ลานเมล็ด"]},
	{"id": "mill", "title": "River Paddle Mill", "title_th": "โรงสีริมน้ำ", "position": Vector3(-165,0,161), "kind": "sequence", "goal": "Free the axle, engage the belt, set the hopper.", "goal_th": "ปลดเพลา คล้องสายพาน แล้วเปิดกรวยข้าว", "tier": 4, "wing": "pump", "foes": [2, 1, 2, 0], "hold": 0, "stations": [Vector3(-4,0,1), Vector3(0,0,-3), Vector3(4,0,1)], "labels": ["Axle pin", "Drive belt", "Rice hopper"], "labels_th": ["สลักเพลา", "สายพาน", "กรวยข้าว"]},
	{"id": "boatyard", "title": "Long-tail Dry Dock", "title_th": "อู่เรือหางยาว", "position": Vector3(-90,0,181), "kind": "purge", "goal": "Silence the interference trapped beneath the hulls.", "goal_th": "สลายสัญญาณรบกวนที่ติดใต้ท้องเรือ", "tier": 5, "wing": "pump", "foes": [1, 2, 1, 3], "hold": 0, "stations": [Vector3(0,0,0)], "labels": ["Dry dock"], "labels_th": ["อู่เรือ"]},
	{"id": "kites", "title": "Kite Signal Field", "title_th": "ลานว่าวรับลม", "position": Vector3(110,0,124), "kind": "collect", "goal": "Recover the three wind pennants from kite reels.", "goal_th": "เก็บธงบอกลมสามผืนจากรอกว่าว", "tier": 1, "wing": "tower", "foes": [0, 0], "hold": 0, "stations": [Vector3(-4,0,1), Vector3(0,0,-3), Vector3(4,0,1)], "labels": ["East pennant", "West pennant", "Storm pennant"], "labels_th": ["ธงตะวันออก", "ธงตะวันตก", "ธงพายุ"]},
	{"id": "battery", "title": "Battery Exchange", "title_th": "โรงแบตเตอรี่", "position": Vector3(155,0,115), "kind": "sequence", "goal": "Isolate the bus, seat the cell, reconnect the line.", "goal_th": "ตัดวงจร ใส่เซลล์ แล้วต่อสายส่ง", "tier": 2, "wing": "tower", "foes": [1, 2], "hold": 0, "stations": [Vector3(-4,0,-1), Vector3(2,0,-3), Vector3(4,0,2)], "labels": ["Isolator", "Cell rack", "Line contact"], "labels_th": ["สวิตช์ตัด", "รางเซลล์", "หน้าสัมผัส"]},
	{"id": "gong", "title": "Rain Gong Pavilion", "title_th": "ศาลาฆ้องฝน", "position": Vector3(176,0,151), "kind": "defend", "goal": "Keep the resonant courtyard quiet for one long note.", "goal_th": "คุมลานกังวานให้เสียงฆ้องดังจนจบ", "tier": 3, "wing": "tower", "foes": [2, 0, 2], "hold": 16, "stations": [Vector3(0,0,0)], "labels": ["Gong court"], "labels_th": ["ลานฆ้อง"]},
	{"id": "relay", "title": "Wire Spool Depot", "title_th": "ลานม้วนสายสัญญาณ", "position": Vector3(130,0,173), "kind": "collect", "goal": "Salvage one cable end from each of three drums.", "goal_th": "เก็บปลายสายจากม้วนสายทั้งสาม", "tier": 4, "wing": "tower", "foes": [1, 2, 0, 1], "hold": 0, "stations": [Vector3(-4,0,1), Vector3(0,0,-3), Vector3(4,0,1)], "labels": ["Copper lead", "Return lead", "Ground braid"], "labels_th": ["สายทองแดง", "สายกลับ", "สายถักดิน"]},
	{"id": "antenna", "title": "Storm Listening Array", "title_th": "ลานจานฟังพายุ", "position": Vector3(81,0,184), "kind": "purge", "goal": "Clear the last broadcast haunting the dish field.", "goal_th": "สลายเงาของคลื่นสุดท้ายในลานจานรับสัญญาณ", "tier": 5, "wing": "tower", "foes": [0, 2, 2, 3], "hold": 0, "stations": [Vector3(0,0,0)], "labels": ["Receiver hub"], "labels_th": ["ฐานจานรับคลื่น"]},
]

const TIMBER := Color("#724a39")
const TEAK := Color("#aa7653")
const RATTAN := Color("#c49a5b")
const INK := Color("#343d4b")
const PAPER := Color("#d3c2a0")
const INDIGO := Color("#485c8c")
const RUST := Color("#b35646")
const JADE := Color("#589183")
const BRASS := Color("#cf9c48")
const SLATE := Color("#6f8590")
const LIGHT := Color("#ffd793")
const AQUA := Color("#91e2d8")
# A single periodic atlas packs wood fibres, over-under silk, lime/grit and
# hammered metal in RGBA; the family index is constant across an entire face.
const STOCK: Array[Color] = [TIMBER, TEAK, RATTAN, INDIGO, JADE, PAPER, RUST, INK, SLATE, BRASS, AQUA]
const STOCK_FAMILY: Array[int] = [0, 0, 0, 1, 1, 1, 2, 3, 3, 3, 3]
const GROUND: Array[Color] = [Color("#7a6653"), Color("#6e7669"), Color("#615e46"), Color("#756c61")]
const MID_SOIL := Color("#505947")
const FERN := Color("#688a65")
const DEEP_FERN := Color("#3b5748")
var _families := {}
var _material_override: int = -1
var _lamp_x: float = -6.0
var _lamp_z: float = 4.6
var _origin := Vector3.ZERO
var _base := SurfaceTool.new()
var _light := SurfaceTool.new()
var _base_dirty := false
var _light_dirty := false
var _stage_part := 0
var _lamp_part := 0
var _craft_material: ShaderMaterial
var _lamp_material: StandardMaterial3D
var _plain_material: StandardMaterial3D

static func site_data(id: String) -> Dictionary:
	for s in SITES:
		if s.id == id: return s
	return {}

static func station_position(id: String, i: int) -> Vector3:
	var s := site_data(id)
	if s.is_empty() or i < 0 or i >= s.stations.size(): return Vector3.INF
	return s.position + s.stations[i]

static func fresh_progress(id: String) -> Dictionary:
	return {"id":id, "bits":0, "kills":0, "held":0.0, "done":false}

static func advance(id: String, progress: Dictionary, event: String, value: float=1.0) -> Dictionary:
	var s := site_data(id)
	var p := progress.duplicate()
	if s.is_empty() or p.get("id","") != id or p.get("done",false) or not is_finite(value): return p
	var bits := int(p.bits)
	var full: int = (1 << int(s.stations.size())) - 1
	match event:
		"interact":
			if not s.kind in ["sequence","collect"] or value != floorf(value) or value < 0 or value >= s.stations.size(): return p
			var i := int(value)
			if s.kind == "sequence" and bits != (1 << i) - 1: return p
			p.bits = bits | (1 << i)
		"hold":
			if s.kind != "defend" or value < 0.0: return p
			p.held = minf(float(s.hold),float(p.held)+value)
		"defeat":
			if value != 1.0: return p
			p.kills = mini(s.foes.size(),int(p.kills)+1)
		_: return p
	p.done = int(p.kills) == s.foes.size() and (s.kind == "purge" or (s.kind == "defend" and float(p.held) >= float(s.hold)) or (s.kind in ["sequence","collect"] and int(p.bits) == full))
	return p

func build_sites(_seed: int) -> void:
	# Synchronous path for headless tooling and native tests. The browser boot
	# drives the same units through site_steps() across several frames.
	for step in site_steps():
		step.call()

func site_steps() -> Array[Callable]:
	# Per-site construction units with batched mesh flushes, so a staged boot
	# can spread the twenty yards across frames and show them appearing.
	if get_node_or_null("StageCraft") != null: return []
	_base.begin(Mesh.PRIMITIVE_TRIANGLES)
	_light.begin(Mesh.PRIMITIVE_TRIANGLES)
	var out: Array[Callable] = []
	for i in SITES.size():
		out.append(_build_site.bind(i))
		if (i+1)%5==0: out.append(_flush_meshes)
	out.append(func(): _flush_meshes(true))
	return out

func _build_site(i: int) -> void:
	var s: Dictionary = SITES[i]
	_origin = s.position
	_lamp_x = -6.15 if i%2==0 else 6.15
	_lamp_z = 4.6 + (i%3)*.19
	_floor(s.wing,i)
	_ground_contact(s.id,i)
	_surrounds(s.wing,s.id,i)
	_draw_site(s.id)
	_trade_dress(s.id)
	_route_marker(i)
	for j in s.stations.size():
		var v: Vector3 = s.stations[j]
		if s.kind in ["sequence","collect"]:
			# Data-aware consoles stand behind their use points, never on the player.
			_console(v+Vector3(0,0,-0.8),s.id,j)
		else:
			_ring(v+Vector3.UP*.095,3.1,.14,AQUA if s.kind=="defend" else BRASS, false,18)

func _flush_meshes(final: bool=false) -> void:
	if _base_dirty or final:
		_finish(_base,"StageCraft",false)
		_base_dirty = false
	if _light_dirty or final:
		_finish(_light,"StageLamps",true)
		_light_dirty = false
	if not final:
		_base.begin(Mesh.PRIMITIVE_TRIANGLES)
		_light.begin(Mesh.PRIMITIVE_TRIANGLES)

func stage_mesh_faces() -> PackedVector3Array:
	# Geometry-level view of the yards across every committed slice. Tests read
	# this rather than coupling to how the mesh is partitioned.
	var all := PackedVector3Array()
	for kid in get_children():
		if kid is MeshInstance3D and String(kid.name).begins_with("StageCraft") and kid.mesh != null:
			all.append_array(kid.mesh.get_faces())
	return all

func _finish(tool: SurfaceTool, title: String, glow: bool) -> void:
	if glow:
		if _lamp_material == null:
			var mat := StandardMaterial3D.new()
			mat.vertex_color_use_as_albedo = true
			mat.vertex_color_is_srgb = true
			mat.roughness = .93
			mat.cull_mode = BaseMaterial3D.CULL_DISABLED
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			_lamp_material = mat
		tool.set_material(_lamp_material)
	elif ResourceLoader.exists("res://assets/yards/craft-grain.png"):
		if _craft_material == null:
			var medium := ShaderMaterial.new()
			medium.shader = preload("res://assets/yards/craft.gdshader")
			medium.set_shader_parameter("grain",load("res://assets/yards/craft-grain.png"))
			medium.set_shader_parameter("plates",load("res://assets/world/river-plates.jpg"))
			_craft_material = medium
		tool.set_material(_craft_material)
	else:
		if _plain_material == null:
			var fallback := StandardMaterial3D.new()
			fallback.vertex_color_use_as_albedo = true
			fallback.vertex_color_is_srgb = true
			fallback.roughness = .93
			fallback.cull_mode = BaseMaterial3D.CULL_DISABLED
			_plain_material = fallback
		tool.set_material(_plain_material)
	tool.index()
	var packed := tool.commit()
	if packed == null: return
	var m := MeshInstance3D.new()
	if title == "StageCraft":
		_stage_part += 1
		m.name = "StageCraft" if _stage_part == 1 else "StageCraft"+str(_stage_part)
	elif title == "StageLamps":
		_lamp_part += 1
		m.name = "StageLamps" if _lamp_part == 1 else "StageLamps"+str(_lamp_part)
	else:
		m.name = title
	m.mesh = packed
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)

func _t(a:Vector3,b:Vector3,c:Vector3,col:Color,lit:bool=false,cb:Color=Color.TRANSPARENT,cc:Color=Color.TRANSPARENT) -> void:
	var n := (b-a).cross(c-a)
	if n.length_squared()<0.0000001: return
	n=n.normalized()
	var tool := _light if lit else _base
	if lit: _light_dirty = true
	else: _base_dirty = true
	var face: int = 1 if absf(n.y) >= maxf(absf(n.x),absf(n.z)) else (0 if absf(n.x)>absf(n.z) else 2)
	var fam: float = 0.0 if lit else (_material_override if _material_override>=0 else _material_family(col))
	var painted := cb.a>0.0 and cc.a>0.0
	for v:Vector3 in [a,c,b]:
		if not lit:
			var uv:Vector2 = Vector2(v.x,v.z) if face==1 else (Vector2(v.z,v.y) if face==0 else Vector2(v.x,v.y))
			tool.set_uv(uv*Vector2(.75,.52))
			# Vertex-level bounce is baked from two actual fixtures per yard.
			# No realtime shadow maps, per-prop lights, or transparency batches.
			var f := maxf(0.0,1.0-v.distance_squared_to(Vector3(_lamp_x,1.62,_lamp_z))*.098)
			var back := maxf(0.0,1.0-v.distance_squared_to(Vector3(-_lamp_x,1.89,-6.3))*.073)
			tool.set_uv2(Vector2(fam/3.0,maxf(f*f,back*back*.84)))
		tool.set_color((cb if v==b else (cc if v==c else col)) if painted else col)
		tool.set_normal(n)
		tool.add_vertex(_origin+v)

func _material_family(c:Color) -> int:
	var key := c.to_rgba32()
	if not _families.has(key):
		var nearest := INF
		var which := 2
		for i in STOCK.size():
			var h := STOCK[i]-c
			var dist := h.r*h.r+h.g*h.g+h.b*h.b
			if dist<nearest:
				which=STOCK_FAMILY[i]
				nearest=dist
		_families[key]=which
	return int(_families[key])

func _q(a:Vector3,b:Vector3,c:Vector3,d:Vector3,col:Color,lit:bool=false) -> void:
	_t(a,b,c,col,lit)
	_t(a,c,d,col,lit)

func _box(p:Vector3,sz:Vector3,col:Color,lit:bool=false) -> void:
	var h := sz*.5
	var v:Array[Vector3]=[]
	for y: float in [-1.,1.]:
		for z: float in [-1.,1.]:
			for x: float in [-1.,1.]:
				v.append(p+Vector3(x*h.x,y*h.y,z*h.z))
	for f:Array in [[0,1,3,2],[4,6,7,5],[0,4,5,1],[2,3,7,6],[0,2,6,4],[1,5,7,3]]:
		_q(v[f[0]],v[f[1]],v[f[2]],v[f[3]],col,lit)

func _tube(a:Vector3,b:Vector3,r:float,rr:float,col:Color,n:int=10,lit:bool=false) -> void:
	var axis:Vector3=(b-a).normalized()
	var u:Vector3=axis.cross(Vector3.UP if absf(axis.y)<.9 else Vector3.BACK).normalized()
	var v:Vector3=axis.cross(u)
	for k in n:
		var d:=u*cos(TAU*k/n)+v*sin(TAU*k/n)
		var e:=u*cos(TAU*(k+1)/n)+v*sin(TAU*(k+1)/n)
		_q(a+r*d,a+r*e,b+rr*e,b+rr*d,col,lit)
		_t(b,b+rr*d,b+rr*e,col,lit)
		_t(a,a+r*e,a+r*d,col,lit)

func _rod(a:Vector3,b:Vector3,r:float,col:Color) -> void:
	# Thin laced strips terminate inside their adjacent joint. Omit invisible cap
	# fans: most of the ornament is under 8 cm wide in the 16 m playable yard.
	if r >= .085:
		_tube(a,b,r,r,col,6)
		return
	var axis:=(b-a).normalized()
	var u:=axis.cross(Vector3.UP if absf(axis.y)<.9 else Vector3.BACK).normalized()*r
	var v:=axis.cross(u)
	var ribs:int=4 if r<.044 else 5
	for j in ribs:
		var d:=u*cos(TAU*j/ribs)+v*sin(TAU*j/ribs)
		var e:=u*cos(TAU*(j+1)/ribs)+v*sin(TAU*(j+1)/ribs)
		_q(a+d,a+e,b+e,b+d,col)

func _post(x:float,z:float,h:float,c:Color=TEAK) -> void:
	_box(Vector3(x,h*.5,z),Vector3(.24,h,.24),c)

func _pot(p:Vector3,r:float,h:float,c:Color) -> void:
	_tube(p,p+Vector3.UP*h*.46,r*.55,r,c)
	_tube(p+Vector3.UP*h*.46,p+Vector3.UP*h*.9,r,r*.68,c)
	_tube(p+Vector3.UP*h*.9,p+Vector3.UP*h,r*.65,r*.74,c.lightened(.12))

func _ring(p:Vector3,r:float,w:float,c:Color,lit:bool=false,sides:int=14) -> void:
	for i in sides:
		var a:=Vector3(cos(TAU*i/sides),0,sin(TAU*i/sides))
		var b:=Vector3(cos(TAU*(i+1)/sides),0,sin(TAU*(i+1)/sides))
		_q(p+a*r,p+b*r,p+b*(r-w),p+a*(r-w),c,lit)

func _wheel(p:Vector3,r:float,c:Color,spokes:int=10) -> void:
	for j in spokes:
		var a:=Vector3(cos(TAU*j/spokes),sin(TAU*j/spokes),0)
		var b:=Vector3(cos(TAU*(j+1)/spokes),sin(TAU*(j+1)/spokes),0)
		_rod(p+a*r,p+b*r,r*.095,c)
		_rod(p,p+a*r,r*.047,c)
	_tube(p+Vector3.FORWARD*.15,p+Vector3.BACK*.19,r*.19,r*.19,BRASS)

func _awning(x:float,z:float,w:float,d:float,h:float,c:Color) -> void:
	for dx:float in [-1.,1.]:
		for dz:float in [-1.,1.]: _post(x+dx*(w*.5-.18),z+dz*(d*.5-.18),h)
	var a:=Vector3(x-w*.5,h,z-d*.5)
	var b:=Vector3(x+w*.5,h,z-d*.5)
	var c1:=Vector3(x+w*.5,h,z+d*.5)
	var e:=Vector3(x-w*.5,h,z+d*.5)
	var peak:=a+Vector3(0,w*.15,d*.5)
	_q(a,b,peak+Vector3.RIGHT*w,peak,c)
	_q(peak,peak+Vector3.RIGHT*w,c1,e,c.darkened(.1))
	_rod(peak,peak+Vector3.RIGHT*w,.1,BRASS)
	# Housed framing, cap rails and visible rafter tails belong to the canopy.
	_box((e+c1)*.5+Vector3.UP*.025,Vector3(w+.18,.16,.18),TEAK)
	for i in 7:
		var f := (i+.5)/7.
		var front := e.lerp(c1,f)
		var ridge := peak+Vector3.RIGHT*w*f
		_rod(front+Vector3(0,-.035,.12),ridge+Vector3.UP*.045,.047,TIMBER)
		_rod(ridge+Vector3.UP*.045,a.lerp(b,f),.041,TIMBER)
	for sign_i in [-1,1]:
		var joint:=Vector3(x+sign_i*(w*.5-.18),h-.14,z+d*.5-.18)
		_rod(joint+Vector3.DOWN*.76,joint+Vector3.LEFT*sign_i*.84,.083,TEAK)
		_box(joint+Vector3.DOWN*.30,Vector3(.26,.13,.26),BRASS)

func _floor(wing:String,idx:int) -> void:
	var tone:=GROUND[idx/5]
	_material_override=2
	# Interlocking grades, rather than one lifted game-pad. Closer to the entry,
	# the central lane feathers into the village spur at +Z with no hard ledge.
	var rim: Array[Vector2]=[Vector2(-9,-7),Vector2(-5.2,-8.3),Vector2(.4,-8.0),Vector2(4.6,-9),Vector2(9.3,-6.8),Vector2(9.8,-2.6),Vector2(9.1,2),Vector2(7.5,6.2),Vector2(3.6,8.7),Vector2(1.8,10.7),Vector2(-1.7,10.9),Vector2(-4,7.9),Vector2(-7.7,6.4),Vector2(-9.6,3.2),Vector2(-10.0,-2)]
	var outer:Array[Vector3]=[]
	var lip:Array[Vector3]=[]
	var inner:Array[Vector3]=[]
	for i in rim.size():
		var v:=rim[i]
		v.x+=sin(idx*2.1+i*7.0)*.39
		var normal:=Vector2(v.x,v.y*.7).normalized()
		inner.append(Vector3(v.x,.067-(i%3)*.003,v.y))
		lip.append(Vector3(v.x+normal.x*.5,.046,v.y+normal.y*.45))
		outer.append(Vector3(v.x+normal.x*1.32,.020+(i%4)*.003,v.y+normal.y*.95))
	for i in rim.size():
		var n: int=(i+1)%rim.size()
		var muted:=tone.lightened(((i*7+idx)%4)*.018)
		_t(Vector3(.21,.070,-.55),inner[n],inner[i],muted)
		_q(inner[i],inner[n],lip[n],lip[i],tone.lerp(MID_SOIL,.57))
		# Interrupted edge cover, with humps beyond the quarried surface.
		_q(lip[i],lip[n],outer[n],outer[i],MID_SOIL.lerp(DEEP_FERN,.09*(i%4)))
	# Central access stones. Quiet enough to leave markers/readable interactions.
	var lane:=tone.lightened(.14)
	for row in 9:
		var z:float=-4.3+row*1.68
		var x:=sin(row*.75+idx*.37)*.42
		if row<3 and (idx+row)%2==0: continue
		for lap in 2:
			var cx:=x+(.63 if lap else -.63)
			var from_yard:bool=z>7.
			var h:=.083 if not from_yard else lerpf(.080,.045,(z-7.)/4.3)
			_stone_tile(Vector3(cx,h,z),1.17+.05*((idx+row)%3),1.18+lap*.09,lane.darkened(.035*((row+lap)%4)),idx+row+lap)
	# Traffic scuffs are small, non-uniform patches; stone paving never covers
	# the entire site, and planted beds remain visually separate from this aisle.
	for row in 5:
		for c in 7:
			if (row*3+c+idx)%4==0: continue
			var x:float=(4.06+c*.48)*(-1.0 if (row+idx)%2 else 1.0)
			var z:float=-6.9+row*2.1+sin(c*1.86+idx)*.42
			var s:float=((c*7+idx*3+row)%5)*.08
			if wing=="pump":
				_quad_ground(Vector3(x,.081,z),.41,1.78,TEAK.darkened(.19+s*.26))
			elif wing=="school":
				_stone_tile(Vector3(x,.08,z),.43,1.21,tone.lightened(.06+s*.32),c+row)
			elif wing=="market":
				_stone_tile(Vector3(x,.081,z),.44,.69,tone.lerp(RUST,.13+s*.21),c+row)
			else:
				_stone_tile(Vector3(x,.080,z),.45,1.48,tone.lerp(SLATE,.16+s*.15),c+row)
	_material_override=-1

func _stone_tile(p:Vector3,w:float,d:float,col:Color,seed_i:int) -> void:
	var a:=p+Vector3(-w*.43,0,-d*.51)
	var b:=p+Vector3(-w*.52,.002,d*.32)
	var c:=p+Vector3(-w*.29,0,d*.51)
	var e:=p+Vector3(w*.50,.002,d*.43)
	var f:=p+Vector3(w*.46,0,-d*.41)
	_t(a,b,c,col.darkened(.045))
	_q(a,c,e,f,col.lightened(.025*(seed_i%3)))
	_t(c,e,e+Vector3(-w*.06,.006,-d*.37),col.lightened(.055))

func _quad_ground(p:Vector3,w:float,d:float,c:Color) -> void:
	var a:=Vector3(w*.5,0,0)
	var b:=Vector3(0,0,d*.5)
	_q(p-a-b,p-a+b,p+a+b,p+a-b,c)

func _console(p:Vector3,id:String,j:int) -> void:
	var c:Color=[JADE,BRASS,RUST][j]
	_box(p+Vector3.UP*.27,Vector3(.83,.54,.68),TIMBER)
	match id:
		"icehouse","sluice","mill","battery","observatory":
			_wheel(p+Vector3(0,.95,0),.4,c,7)
		"looms","typeset","kites","relay":
			_tube(p+Vector3(-.45,.77,0),p+Vector3(.45,.77,0),.21,.21,c,8)
			_rod(p+Vector3(-.45,.77,0),p+Vector3(.48,1.08,.12),.04,PAPER)
		"rainlab","pots":
			_pot(p+Vector3.UP*.56,.31,.64,c)
		_:
			_box(p+Vector3.UP*.76,Vector3(.63,.3,.45),c)
	# Inset face, bronze corner fasteners and embossed index strips identify usable fittings.
	_box(p+Vector3(0,.31,.344),Vector3(.755,.365,.024),INK)
	for side in [-1,1]:
		_box(p+Vector3(side*.32,.31,.36),Vector3(.025,.29,.024),BRASS)
		var bolt:=p+Vector3(side*.272,.449,.367)
		_tube(bolt,bolt+Vector3.BACK*.019,.034,.031,BRASS,6)
	# One, two, three luminous ticks: feedback matched to physical site labels.
	for k in j+1: _box(p+Vector3((k-j*.5)*.14,.33,.365),Vector3(.072,.16,.018),LIGHT,true)

# The occupied volume is concentrated at the back and sides of each playable yard.
# Assemblies deliberately have different silhouettes at dusk and from the road.
func _draw_site(id: String) -> void:
	match id:
		"icehouse":
			_awning(0,-5.8,8,2.2,3.2,SLATE)
			_box(Vector3(-1.8,1,-5.8),Vector3(2.7,2,1.4),SLATE)
			for k in 7:
				_box(Vector3(-2.75+k*.32,1,-5.03),Vector3(.12,1.46,.1),AQUA)
			for k in 4:
				_box(Vector3(2+(k%2)*.9,.43+floorf(k/2.)*.64,-5.45),Vector3(.83,.66,.8),Color("#a8d0cb"))
			_rod(Vector3(3.4,1.7,-5.7),Vector3(5.6,.35,-3.4),.18,SLATE)
		"looms":
			for k in 3:
				var x:float=-5.5+k*5.4
				_post(x-1.05,-5.4,3.25); _post(x+1.05,-5.4,3.25)
				_rod(Vector3(x-1.2,3,-5.4),Vector3(x+1.2,3,-5.4),.12,TEAK)
				var c:Color=[INDIGO,RUST,JADE][k]
				for j in 9:
					var z:float=-5.4+sin(j*.8)*.14
					_box(Vector3(x-.87+j*.215,2.02,z),Vector3(.221,1.92,.07),c.lightened(.12*(j%3)))
				_rod(Vector3(x-1.28,1,-5.35),Vector3(x+1.28,1,-5.35),.12,BRASS)
				for j in 6: _box(Vector3(x-.75+j*.29,.86,-5.23),Vector3(.06,.23,.04),PAPER)
		"kiln":
			_tube(Vector3(0,0,-5.8),Vector3(0,1.6,-5.8),2.46,2.34,RUST,16)
			_tube(Vector3(0,1.6,-5.8),Vector3(0,3.15,-5.8),2.36,.83,RUST,16)
			_tube(Vector3(0,3.1,-5.8),Vector3(0,4.3,-5.8),.82,.55,INK)
			_box(Vector3(0,.75,-3.52),Vector3(1.56,1.5,.15),INK)
			for j in 7: _box(Vector3(-.55+j*.18,.6,-3.416),Vector3(.06,.78,.03),[RUST,LIGHT][j%2],true)
			for j in 8: _pot(Vector3([-5.8,5.8][j%2],0,-4+(j/2)*1.7),.6+.15*(j%3),1.1+.15*(j%2),[RUST,TEAK][j%2])
		"weighhouse":
			_awning(0,-5.8,8,2.4,3.9,TIMBER)
			_post(0,-5.1,3.1)
			_rod(Vector3(-2.35,2.77,-5.1),Vector3(2.35,3.02,-5.1),.11,BRASS)
			for j in [-1,1]:
				var v:=Vector3(j*1.91,1.6,-5.1)
				_tube(v,v+Vector3.UP*.2,.53,.85,BRASS)
				for sign_i in [-1,1]: _rod(v+Vector3(.68*sign_i,.2,0),v+Vector3(0,1.26,0),.036,INK)
			for j in 6: _pot(Vector3(-6+(j%2)*1.1,0,-5+(j/2)*1.08),.63,.92,RATTAN)
		"shadow":
			_post(-3.8,-5.8,4.55); _post(3.8,-5.8,4.55)
			_box(Vector3(0,2.52,-5.87),Vector3(7.35,3.62,.12),PAPER)
			_rod(Vector3(-4,4.52,-5.8),Vector3(4,4.52,-5.8),.15,BRASS)
			for j in 3:
				var v:=Vector3(-2.5+j*2.45,2.2,-5.76)
				_t(v+Vector3(-.49,-.72,0),v+Vector3(.53,-.7,0),v+Vector3(.1,.68,.01),INK)
				_tube(v+Vector3(.07,.66,.01),v+Vector3(.07,.68,.07),.24,.26,INK,9)
				_rod(v+Vector3(.08,.15,.05),v+Vector3(.81,.44,.07),.07,INK)
				_rod(v+Vector3(.81,.44,.07),v+Vector3(.7,.82,.07),.055,INK)
				_rod(v+Vector3.DOWN*.56,v+Vector3.DOWN*1.42,.035,TEAK)
			for j in 5: _box(Vector3(-3.4+j*1.7,.3,4.7),Vector3(1.23,.34,.39),TEAK)
		"rainlab":
			for j in 3:
				var x:float=-5+j*5
				_post(x,-5.4,1.8,SLATE)
				_tube(Vector3(x,1.8,-5.4),Vector3(x,2.55,-5.4),.23,.87,SLATE)
				_rod(Vector3(x-.6,.2,-5.12),Vector3(x-.6,2.9,-5.12),.09,PAPER)
				for k in 8: _box(Vector3(x-.53,.46+k*.29,-4.99),Vector3(.19 if k%2==0 else .12,.045,.04),INK)
			for j in 3: _ring(Vector3(-5+j*5,.1,-5.45),1.7,.08,AQUA)
		"observatory":
			var p:=Vector3(0,.1,-5.55)
			for i in 3: _rod(p+Vector3(cos(i*TAU/3)*1.4,0,sin(i*TAU/3)*1.4),p+Vector3.UP*2.25,.14,TEAK)
			var a:=p+Vector3(-1.35,1.8,.38)
			var b:=p+Vector3(1.95,3.63,-.38)
			_tube(a,b,.33,.58,INDIGO,12)
			_tube(b,b+(b-a).normalized()*.16,.61,.62,BRASS,12)
			_tube(b+(b-a).normalized()*.17,b+(b-a).normalized()*.19,.51,.51,AQUA,12,true)
			for j in 4:
				var v:=Vector3(-6.2,.1,-4.9+j*1.4)
				_tube(v,v+Vector3.UP*.55,.48,.41,SLATE)
				_tube(v+Vector3.UP*.55,v+Vector3.UP*.69,.25,.14,BRASS)
		"botany":
			for k in 3:
				var x:float=-5.5+k*5.45
				_awning(x,-5.5,3.8,2.8,3.4,JADE.darkened(.3))
				for j in 4:
					var v:=Vector3(x-1.1+j*.71,1.32+float(j%2)*.37,-4.83-(j%2)*.8)
					_rod(v+Vector3.UP*.3,Vector3(v.x,3.37,v.z),.024,TEAK)
					_pot(v,.23,.36,RATTAN)
					for leaf in 3:
						var d:=Vector3(cos(leaf*2.+j),0,sin(leaf*2.+j))
						_t(v+Vector3.UP*.35,v+Vector3.UP*.67+d*.17,v+Vector3.UP*.45+d*.62,JADE)
					_tube(v+Vector3.UP*.42,v+Vector3(.05,.76,.08),.095,.14,[RUST,PAPER,INDIGO][j%3],5)
		"typeset":
			_awning(0,-5.7,8.8,2.6,3.4,SLATE)
			_box(Vector3(0,.68,-5.2),Vector3(3.35,.22,1.5),TEAK)
			_post(-1.25,-5.65,2.8,INK); _post(1.25,-5.65,2.8,INK)
			_box(Vector3(0,2.71,-5.61),Vector3(3.2,.33,.53),INK)
			_tube(Vector3(0,1.32,-5.43),Vector3(0,2.65,-5.43),.18,.17,BRASS)
			_box(Vector3(0,1.18,-5.35),Vector3(2.2,.28,1.13),INK)
			_wheel(Vector3(1.53,1.45,-5.05),.74,BRASS)
			for j in 14:
				var v:=Vector3(-5.8+(j%5)*.4,.36+floorf(j/5.)*.53,-5.4)
				_box(v,Vector3(.33,.34,.51),TEAK)
				_box(v+Vector3.BACK*.27,Vector3(.14,.14,.04),PAPER)
		"masks":
			for j in 5:
				var v:=Vector3(-5.4+j*2.65,1.85+float(j%2)*.27,-5.35)
				_post(v.x,v.z,v.y,TEAK)
				var col:Color=[JADE,RUST,PAPER,INDIGO,BRASS][j]
				_tube(v+Vector3.DOWN*.54,v,.36,.67,col)
				_tube(v,v+Vector3.UP*.69,.67,.39,col)
				_tube(v+Vector3.UP*.65,v+Vector3.UP*(1.46+(j%2)*.37),.39,.05,BRASS)
				for side in [-1,1]:
					_box(v+Vector3(side*.25,.11,.58),Vector3(.23,.094,.09),INK)
					_t(v+Vector3(side*.45,.16,.4),v+Vector3(side*.85,.47,.23),v+Vector3(side*.54,-.08,.37),col)
				_box(v+Vector3(0,-.22,.51),Vector3(.35,.09,.06),PAPER)
		"sluice":
			for j in 3:
				var x:float=-5.2+j*5.1
				for s in [-1,1]: _post(x+1.36*s,-5.4,3.0,SLATE)
				for k in 5: _box(Vector3(x,.54+k*.34+(j%2)*.22,-5.46),Vector3(2.56,.28,.28),JADE.darkened(.09*(k%2)))
				_box(Vector3(x,2.97,-5.42),Vector3(3.21,.23,.39),SLATE)
				_wheel(Vector3(x,3.15,-5.08),.48,BRASS,7)
				_box(Vector3(x,.084,-4.46),Vector3(2.48,.015,1.55),AQUA.darkened(.30))
		"pots":
			for j in 9:
				var v:=Vector3(-6.2+(j%5)*2.75,.12,-6+floorf(j/5.)*1.3)
				var a:=v+Vector3.LEFT*.94
				var b:=v+Vector3.RIGHT
				for rib in 9:
					var d:=Vector3(0,cos(TAU*rib/9)*.48,sin(TAU*rib/9)*.48)
					_rod(a+Vector3.UP*.57+d*.42,b+Vector3.UP*.57+d,.035,RATTAN)
				for hoop in 4:
					var h:Vector3=a.lerp(b,hoop/3.)+Vector3.UP*.57
					var r:float=lerpf(.2,.48,hoop/3.)
					for i in 8:
						_rod(h+Vector3(0,cos(TAU*i/8)*r,sin(TAU*i/8)*r),h+Vector3(0,cos(TAU*(i+1)/8)*r,sin(TAU*(i+1)/8)*r),.038,TEAK)
		"paddy":
			for j in 3:
				var x:float=-5.4+j*5.4
				for s in [-1,1]:
					_post(x+s*1.12,-5.75,1.34)
					_post(x+s*1.12,-4.3,1.34)
				_tube(Vector3(x,1.22,-5),Vector3(x,3,-5),1.22,1.5,RATTAN,8)
				_tube(Vector3(x,3,-5),Vector3(x,4.3,-5),1.9,.10,TIMBER,8)
				for h:float in [1.53,2.,2.65]: _ring(Vector3(x,h,-5),lerpf(1.22,1.5,(h-1.22)/1.78)+.05,.13,TEAK,false,8)
				for k in 5: _rod(Vector3(x+.44,.1,-3.84+k*.15),Vector3(x+.44,.1+k*.24,-3.84-k*.2),.065,RATTAN)
		"mill":
			var v:=Vector3(-1.15,2.58,-5.2)
			_post(v.x,-6,3.25,TIMBER)
			_wheel(v,2.33,TEAK,12)
			for j in 12:
				var d:=Vector3(cos(TAU*j/12),sin(TAU*j/12),0)
				var h:=v+d*1.99
				_box(h,Vector3(.42,.45,1.25),RATTAN)
			_tube(Vector3(4.46,1.12,-5.8),Vector3(4.46,2.69,-5.8),.32,1.41,RATTAN,6)
			for j in [-1,1]: _post(4.46+j*.94,-5.8,2.45)
			_rod(Vector3(.95,2.6,-5.4),Vector3(3.51,1.4,-5.4),.10,INK)
		"boatyard":
			for j in 2:
				var o:=Vector3(-4.2+j*8.35,.69,-4.85)
				var hull:Color=[INDIGO,RUST][j]
				for k in 6:
					var zz:float=-3.6+k*1.12; var nz:=zz+1.12
					var w:=.22+sin(PI*k/6.)*.79; var nw:=.22+sin(PI*(k+1)/6.)*.79
					for ss in [-1,1]:
						_q(o+Vector3(ss*w,.67,zz),o+Vector3(ss*nw,.67,nz),o+Vector3(0,-.05,nz),o+Vector3(0,-.05,zz),hull)
					_box(o+Vector3(0,.45,zz),Vector3(w*1.8,.10,.25),TEAK)
				var bow:=o+Vector3(0,.65,-3.6)
				_rod(bow,bow+Vector3(0,.98,-.42),.18,TEAK)
				_rod(o+Vector3(.2,.85,2.2),o+Vector3(.9,.45,4.92),.09,SLATE)
				_box(o+Vector3(0,.75,2),Vector3(.78,.7,.75),INK)
				for zz in [-1.55,1.1]: _box(o+Vector3(0,-.36,zz),Vector3(2.09,.49,.46),TEAK)
		"kites":
			for j in 4:
				var v:=Vector3(-5+j*3.18,3.4+(j%2)*.9,-5.6)
				var c:Color=[RUST,INDIGO,JADE,BRASS][j]
				_t(v+Vector3.UP*1.25,v+Vector3.RIGHT*.98,v+Vector3.DOWN*1.24,c)
				_t(v+Vector3.UP*1.25,v+Vector3.DOWN*1.24,v+Vector3.LEFT*.98,c.lightened(.15))
				_rod(v+Vector3.UP*1.21,v+Vector3.DOWN*1.24,.044,PAPER)
				var tail:=v+Vector3.DOWN*1.2
				for k in 3:
					var end:=tail+Vector3(.12*(-1 if k%2 else 1),-.38,.08)
					_rod(tail,end,.048,c); tail=end
				_rod(v+Vector3.BACK*.05,Vector3(v.x-1,.41,-3.85),.023,RATTAN)
		"battery":
			for j in 6:
				var v:=Vector3(-5.8+j*2.18,.13,-5.5)
				_box(v+Vector3.UP*.69,Vector3(1.3,1.4,.96),INK)
				for s in [-1,1]: _tube(v+Vector3(s*.38,1.38,0),v+Vector3(s*.38,1.62,0),.12,.12,BRASS)
				_box(v+Vector3(0,.82,.49),Vector3(.85,.38,.025),PAPER)
				_box(v+Vector3(.18,.82,.51),Vector3(.23,.07,.026),RUST)
				if j<5: _rod(v+Vector3(.37,1.66,0),v+Vector3(1.78,1.67,0),.07,JADE)
			_post(-5.8,-6.7,3.6,SLATE); _post(5.39,-6.7,3.6,SLATE)
			_rod(Vector3(-5.8,3.45,-6.7),Vector3(5.4,3.45,-6.7),.11,BRASS)
		"gong":
			_awning(0,-5.6,8,2.8,4.35,RUST)
			_tube(Vector3(0,2.37,-5.51),Vector3(0,2.37,-5.25),1.54,1.58,BRASS,24)
			_tube(Vector3(0,2.37,-5.24),Vector3(0,2.37,-4.84),.53,.28,BRASS.lightened(.19),16)
			for j in [-1,1]:
				_rod(Vector3(j*.83,3.64,-5.46),Vector3(j*1.13,4.32,-5.46),.04,INK)
				var v:=Vector3(j*3.83,.1,-4.8)
				_tube(v,v+Vector3.UP*.89,.63,.72,RUST)
				_tube(v+Vector3.UP*.89,v+Vector3.UP*.98,.72,.73,PAPER)
			_rod(Vector3(1.5,.21,-4.5),Vector3(2.54,1.39,-4.9),.094,TEAK)
		"relay":
			for j in 4:
				var v:=Vector3(-5.7+j*3.58,1.12,-5.7+(j%2)*.5)
				_tube(v+Vector3.LEFT*.58,v+Vector3.RIGHT*.58,.78,.78,Color("#9b6449"),14)
				for side in [-1,1]: _tube(v+Vector3.RIGHT*side*.57,v+Vector3.RIGHT*side*.74,1.1,1.1,TEAK,14)
				for k in 8:
					var p:=v+Vector3.LEFT*.48+Vector3.RIGHT*k*.136
					_tube(p,p+Vector3.RIGHT*.035,.807,.807,BRASS,12)
				_rod(v+Vector3(0,-.65,.6),v+Vector3(.41,-.98,1.9),.075,INK)
		"antenna":
			for j in 3:
				var x:float=-5.1+j*5.12
				var h:float=[1.25,2.05,1.5][j]
				_post(x,-5.5,h+.35,SLATE)
				var o:=Vector3(x,h+.4,-5.5)
				var axis:=Vector3(.23*j,.86,.58).normalized()
				var u:=Vector3.RIGHT.cross(axis).normalized()
				var v:=axis.cross(u)
				var r:float=1.62+.2*(j%2)
				for k in 14:
					var a:=u*cos(TAU*k/14)+v*sin(TAU*k/14)
					var b:=u*cos(TAU*(k+1)/14)+v*sin(TAU*(k+1)/14)
					var aa:=o+a*r+axis*.73
					var bb:=o+b*r+axis*.73
					_t(o,aa,bb,SLATE if k%2 else PAPER)
					_rod(aa,bb,.042,TEAK)
					if k%5==0: _rod(aa,o+axis*1.36,.034,SLATE)
				_tube(o+axis*1.2,o+axis*1.44,.09,.18,AQUA,8,true)

# Flat stamped/cut motifs sit on the actual objects, not camera-facing billboards.
# These helpers emit into StageCraft, never spawn decorative nodes or materials.
func _stitch(a:Vector3,b:Vector3,w:float,c:Color) -> void:
	var v:=Vector3(b.y-a.y,a.x-b.x,0).normalized()*w*.5
	_q(a-v,a+v,b+v,b-v,c)

func _bezel(p:Vector3,r:float,w:float,c:Color,segments:int=24) -> void:
	for j in segments:
		var a:=Vector3(cos(TAU*j/segments),sin(TAU*j/segments),0)
		var b:=Vector3(cos(TAU*(j+1)/segments),sin(TAU*(j+1)/segments),0)
		_q(p+b*r,p+a*r,p+a*(r-w),p+b*(r-w),c)

func _petal(p:Vector3,d:Vector3,len:float,w:float,c:Color) -> void:
	d=d.normalized()
	var wing:=Vector3(d.y,-d.x,0)*w
	var tip:=p+d*len
	var mid:=p+d*(len*.47)+Vector3.BACK*.015
	for side: float in [-1.,1.]:
		var m:=mid+wing*side
		_q(p,p+d*(len*.23)+wing*(side*.72),m,mid,c)
		_q(mid,m,p+d*(len*.76)+wing*(side*.63),tip,c.lightened(.035 if side<0 else .09))

func _meter(p:Vector3,r:float,phase:float) -> void:
	_tube(p,p+Vector3.BACK*.07,r,r,BRASS,20)
	var q:=p+Vector3.BACK*.078
	_tube(q,q+Vector3.BACK*.009,r*.84,r*.84,PAPER,20)
	q.z+=.016
	for tick in 9:
		var a:float=lerpf(PI*.04,PI*.96,tick/8.0)
		var d:=Vector3(cos(a),sin(a),0)
		_stitch(q+d*r*.58,q+d*r*.78,.022,INK)
	var d:=Vector3(cos(phase*PI),sin(phase*PI),0)
	_stitch(q,q+d*r*.67,.042,RUST)
	_bezel(q+Vector3.BACK*.001,r*.18,.027,INK,10)

func _trade_dress(id:String) -> void:
	match id:
		"icehouse":
			# Copper return bends connect the cooler fins. Cast flange, dial and frost.
			for j in 3:
				var x:float=-2.73+j*.64
				var p:=Vector3(x,1.79,-4.97)
				_rod(p,p+Vector3(.07,.16,0),.059,BRASS)
				_rod(p+Vector3(.07,.16,0),p+Vector3(.25,.16,0),.059,BRASS)
				_rod(p+Vector3(.25,.16,0),p+Vector3(.32,0,0),.059,BRASS)
			_meter(Vector3(-.76,1.1,-4.93),.34,.33)
			_bezel(Vector3(3.41,1.70,-5.48),.33,.07,SLATE)
			for k in 4:
				var q:=Vector3(2+(k%2)*.9,.46+floorf(k/2.)*.64,-5.036)
				_stitch(q+Vector3(-.31,.24,0),q+Vector3(-.13,.035,0),.033,PAPER)
				_stitch(q+Vector3(-.13,.035,0),q+Vector3(.16,-.12,0),.029,PAPER)
				_stitch(q+Vector3(-.13,.035,0),q+Vector3(-.09,-.23,0),.024,AQUA)
		"looms":
			for k in 3:
				var x:float=-5.5+k*5.4
				var thread:Color=[PAPER,BRASS,Color("#e9b6a0")][k]
				for row in 3:
					for cell in 5:
						# Follow the ripple of each hanging warp, not a flat decal through it.
						var p:=Vector3(x-.77+cell*.39,1.38+row*.47,-5.4+sin((cell*1.84+.54)*.8)*.14+.097)
						for dx in [-1,1]:
							var tip:=p+Vector3(dx*.15,0,0)
							_stitch(tip,p+Vector3.UP*.115,.045,thread)
							_stitch(tip,p+Vector3.DOWN*.115,.045,thread)
				for y:float in [1.19,2.81]:
					for cell in 8:
						var z1:float=-5.4+sin(cell*.8)*.14+.06
						var z2:float=-5.4+sin((cell+1)*.8)*.14+.06
						_stitch(Vector3(x-.87+cell*.215,y,z1),Vector3(x-.87+(cell+1)*.215,y,z2),.04,thread)
		"kiln":
			var o:=Vector3(0,0,-5.8)
			for j in 4:
				var h:float=.35+j*.31
				var r:float=lerpf(2.46,2.34,h/1.6)+.018
				_ring(o+Vector3.UP*h,r+.06,.095,TEAK.darkened(.15),false,16)
				for n in 13:
					var a:float=TAU*(n+(j%2)*.45)/13
					var p:=o+Vector3(sin(a)*r,h,cos(a)*r)
					_rod(p,p+Vector3.UP*.235,.022,TIMBER)
			for j in 9:
				var ang:float=PI*j/8.
				var q:=Vector3(cos(ang)*.89,.99+sin(ang)*.71,-3.427)
				_stitch(q,q+Vector3(cos(ang),sin(ang),0)*.22,.095,BRASS.darkened(.22))
			for j in 8:
				var q:=Vector3([-5.8,5.8][j%2],0,-4+(j/2)*1.7)
				var w:float=.6+.15*(j%3)
				_ring(q+Vector3.UP*(1.1+.15*(j%2))*.46,w+.04,.08,JADE,false,10)
		"weighhouse":
			for side in [-1,1]:
				for k in 3:
					var v:=Vector3(side*1.91+(k-1)*.29,1.78,-5.04)
					_tube(v,v+Vector3.UP*(.16+k*.09),.17,.12,INK,8)
					_bezel(v+Vector3(0,.20+k*.09,.025),.085,.035,BRASS,12)
			_meter(Vector3(.02,2.75,-4.90),.42,.55)
			for j in 6:
				var v:=Vector3(-6+(j%2)*1.1,.87,-5+(j/2)*1.08)
				_ring(v,.455,.065,PAPER,false,10)
				_rod(v+Vector3(.34,-.02,.09),v+Vector3(.52,-.23,.22),.041,TIMBER)
		"shadow":
			# Perforated hide profiles: bowed hunter, crowned dancer, long-beaked bird.
			for j in 3:
				var p:=Vector3(-2.5+j*2.45,2.2,-5.67)
				var head:=p+Vector3(.07,.71,0)
				if j==2:
					_petal(head+Vector3(.15,0,0),Vector3(1,-.12,0),.43,.064,INK)
					for k in 4: _petal(p+Vector3(-.26,-.07*k,0),Vector3(-1,.83-k*.19,0),.59,.095,INK)
				else:
					for k in 3+j*2: _petal(head+Vector3((k-1-j)*.079,.12,0),Vector3((k-1-j)*.23,1,0),.28-(absf(k-1-j))*.025,.061,INK)
					_petal(head+Vector3(.18,.045,0),Vector3(1,-.18,0),.21,.062,INK)
				for k in 4:
					_bezel(p+Vector3(-.18+k*.1,-.36+(k%2)*.09,.024),.046,.025,PAPER,10)
				_bezel(head+Vector3(.14,.06,.018),.053,.029,PAPER,10)
				_stitch(p+Vector3(-.14,.17,0),p+Vector3(-.51,.34-j*.11,0),.11,INK)
				_stitch(p+Vector3(-.51,.34-j*.11,0),p+Vector3(-.72,.12+j*.09,0),.083,INK)
			for i in 14:
				var p:=Vector3(-3.39+i*.51,4.12,-5.75)
				_petal(p,Vector3.DOWN,.29,.14,RUST)
		"rainlab":
			for k in 3:
				var x:float=-5+k*5
				var p:=Vector3(x,.17,-4.60)
				_tube(p,p+Vector3.UP*1.02,.25,.25,SLATE,16)
				_tube(p+Vector3.UP*.04,p+Vector3.UP*(.41+.17*k),.259,.259,AQUA,16)
				_ring(p+Vector3.UP*1.03,.30,.06,BRASS,false,16)
				_rod(Vector3(x,1.8,-5.32),p+Vector3.UP*1.10,.075,TEAK)
				for i in 5: _stitch(p+Vector3(.05,.22+i*.155,.27),p+Vector3(.17,.22+i*.155,.27),.025,PAPER)
				_meter(Vector3(x+.31,1.12,-5.21),.24,.22+k*.21)
		"observatory":
			var a:=Vector3(-1.35,1.90,-5.17)
			var b:=Vector3(1.95,3.73,-5.93)
			var d:=(b-a).normalized()
			for k in 4:
				var q:=a.lerp(b,.15+.18*k)
				var r:float=.375+.048*k
				_tube(q,q+d*.085,r,r,BRASS,16)
			var f:=a.lerp(b,.54)+Vector3(0,.36,.32)
			_tube(f-d*.47,f+d*.63,.113,.153,TIMBER,12)
			_tube(f+d*.62,f+d*.73,.17,.17,BRASS,12)
			_meter(Vector3(.02,2.21,-5.09),.38,.62)
		"botany":
			for k in 3:
				for j in 4:
					var p:=Vector3(-5.5+k*5.45-1.1+j*.71,1.32+(j%2)*.37,-4.83-(j%2)*.8)
					var tip:=p+Vector3(.03,.70,.21)
					_stitch(p+Vector3.UP*.34,tip,.028,JADE)
					for n in 5:
						var ang:=TAU*n/5+.22
						_petal(tip,Vector3(cos(ang),sin(ang),0),.175+.035*(j%2),.080,[Color("#e8a1ac"),PAPER,Color("#b786bd")][(k+j)%3])
					_bezel(tip+Vector3.BACK*.025,.055,.038,BRASS,10)
					_petal(p+Vector3(-.03,.41,.2),Vector3(-1,.13+.15*j,0),.39,.081,JADE)
					_petal(p+Vector3(.02,.38,.2),Vector3(1,-.24,0),.32,.091,JADE.lightened(.17))
		"typeset":
			for k in 10:
				var h:=1.39+k*.13
				_tube(Vector3(0,h,-5.43),Vector3(0,h+.042,-5.43),.205,.222,TEAK,12)
			_quad_ground(Vector3(.0,.806,-5.0),1.65,.69,PAPER)
			for i in 5:
				_quad_ground(Vector3(-.20,.81,-5.23+i*.12),1.02-(i%2)*.17,.018,INK)
			for k in 14:
				var p:=Vector3(-5.8+(k%5)*.4,.36+floorf(k/5.)*.53,-5.089)
				_stitch(p+Vector3(-.049,-.052,0),p+Vector3(-.01,.051,0),.017,INK)
				_stitch(p+Vector3(-.01,.051,0),p+Vector3(.051,-.019+.018*(k%3),0),.018,INK)
		"masks":
			for j in 5:
				var p:=Vector3(-5.4+j*2.65,1.85+(j%2)*.27,-4.702)
				for side in [-1,1]:
					var q:=p+Vector3(side*.25,.17,0)
					_petal(q,Vector3(side,.35,0),.235,.058,BRASS)
					_petal(q+Vector3(0,-.071,.008),Vector3(-side,.04,0),.155,.045,PAPER)
					_stitch(p+Vector3(side*.38,-.02,0),p+Vector3(side*.29,-.19,.017),.055,RUST.darkened(.18))
					_petal(p+Vector3(side*.15,-.27,0),Vector3(-side,-.17,0),.175,.039,RUST)
				_petal(p+Vector3(0,.057,0),Vector3.DOWN,.188,.052,BRASS)
				for k in 3:
					var y:=.67+k*.15
					_ring(Vector3(p.x,p.y+y,p.z-.648),.39-k*.066,.065,RUST if k==1 else BRASS,false,12)
		"sluice":
			for j in 3:
				var x:float=-5.2+j*5.1
				for side in [-1,1]:
					var q:=Vector3(x+side*.91,.43+(j%2)*.22,-5.298)
					_stitch(q,q+Vector3(-side*.68,1.44,0),.115,TEAK)
					for i in 5:
						var a:=q+Vector3(-side*.68,1.44,0)*(i/4.0)
						_bezel(a+Vector3.BACK*.012,.049,.032,SLATE,8)
				_tube(Vector3(x,2.18,-5.35),Vector3(x,2.92,-5.35),.095,.095,BRASS,8)
				for i in 5: _ring(Vector3(x,2.24+i*.11,-5.35),.132,.041,INK,false,8)
		"pots":
			# Cross-woven bamboo knots follow each taper (not a flat cylinder).
			for j in 9:
				var p:=Vector3(-6.2+(j%5)*2.75-.94,.69,-6+floorf(j/5.)*1.3)
				for turn in [-1,1]:
					for s in 4:
						var prev:=Vector3.ZERO
						for k in 8:
							var f:=k/7.
							var a:float=TAU*(s*.25+turn*f*.49)
							var r:=lerpf(.21,.494,f)
							var pt:=p+Vector3(f*1.94,cos(a)*r,sin(a)*r)
							if k>0: _rod(prev,pt,.021,TEAK.lightened(.16) if turn==-1 else RATTAN)
							prev=pt
		"paddy":
			for j in 3:
				var x:float=-5.4+j*5.4
				# Split-bamboo seams, overlapping roof reeds and hand-tied ladders.
				for l in 12:
					var a:=TAU*l/12
					var d:=Vector3(sin(a),0,cos(a))
					var base:=Vector3(x,0,-5)
					_rod(base+Vector3.UP*1.25+d*1.23,base+Vector3.UP*2.98+d*1.51,.044,TEAK)
					_rod(base+Vector3.UP*3.02+d*1.91,base+Vector3.UP*4.12+d*.33,.039,RATTAN)
				for side in [-1,1]:
					_rod(Vector3(x+.47*side,.11,-3.02),Vector3(x+.47*side,1.54,-3.87),.084,TEAK)
				for i in 5:
					var v:=Vector3(x,.22+i*.28,-3.11-i*.166)
					_rod(v+Vector3.LEFT*.53,v+Vector3.RIGHT*.53,.053,RATTAN)
		"mill":
			var p:=Vector3(-1.15,2.58,-4.50)
			_bezel(p,2.13,.095,RATTAN,32)
			_bezel(p+Vector3.BACK*.014,.37,.125,INK)
			for j in 12:
				var r:=Vector3(cos(TAU*j/12),sin(TAU*j/12),0)
				_bezel(p+r*2.0,.088,.056,INK,10)
			for side in [-1,1]:
				_rod(Vector3(-4.78,3.62,-5.81+side*.29),Vector3(-2.86,3.17,-5.34+side*.29),.12,TEAK)
			_box(Vector3(-4.48,3.33,-5.71),Vector3(.21,.43,.90),TIMBER)
		"boatyard":
			for j in 2:
				var o:=Vector3(-4.2+j*8.35,.69,-4.85)
				for side in [-1,1]:
					for k in 6:
						var w:float=.22+sin(PI*k/6.)*.79
						var nw:float=.22+sin(PI*(k+1)/6.)*.79
						var a:=o+Vector3(side*w*.9,.57,-3.6+k*1.12)
						var b:=o+Vector3(side*nw*.9,.57,-3.6+(k+1)*1.12)
						_rod(a,b,.038,BRASS)
				for k in 3:
					var v:=o+Vector3(0,.79+k*.16,-3.66-k*.067)
					_tube(v,v+Vector3(0,.105,-.045),.205,.20,[RUST,PAPER,JADE][k],10)
				for k in 5:
					_box(o+Vector3(-.345+k*.164,1.105,2),Vector3(.074,.085,.67),SLATE)
				_tube(o+Vector3(.16,.92,1.75),o+Vector3(.51,1.22,1.72),.107,.091,SLATE,8)
		"kites":
			for j in 4:
				var p:=Vector3(-5+j*3.18,3.4+(j%2)*.9,-5.57)
				for side in [-1,1]:
					_stitch(p+Vector3(0,.98,0),p+Vector3(side*.75,.05,0),.07,PAPER)
					_stitch(p+Vector3(side*.75,.05,0),p+Vector3(0,-.91,0),.053,BRASS)
					_petal(p+Vector3(0,.12,0),Vector3(side,.13,0),.55,.102,PAPER)
				for n in 3:
					var q:=p+Vector3(.02,-1.37-n*.32,.05)
					_petal(q,Vector3(-1,.26,0),.165,.063,BRASS)
					_petal(q,Vector3(1,.31,0),.159,.061,PAPER)
		"battery":
			for j in 6:
				var p:=Vector3(-5.8+j*2.18,.13,-5.5)
				for i in 5:
					_box(p+Vector3(-.5+i*.25,.225,.501),Vector3(.057,.38,.044),SLATE.darkened(.23))
				for side in [-1,1]:
					var q:=p+Vector3(side*.38,1.56,0)
					_ring(q,.158,.061,BRASS,false,12)
					_box(p+Vector3(side*.34,.98,.517),Vector3(.096,.018,.015),INK)
				_box(p+Vector3(-.34,.98,.518),Vector3(.018,.089,.015),INK)
			_meter(Vector3(-5.8,2.77,-6.49),.47,.36)
		"gong":
			var p:=Vector3(0,2.37,-5.227)
			for r:float in [.72,1.18,1.43]:
				_bezel(p,r,.028,TIMBER,36)
			for j in 12:
				var v:=Vector3(cos(TAU*j/12),sin(TAU*j/12),0)
				_petal(p+v*.77,v,.32,.059,TEAK.darkened(.24))
			for side in [-1,1]:
				var q:=Vector3(side*3.83,.1,-4.8)
				for k in 10:
					var a:=TAU*k/10
					var b:=TAU*(k+.5)/10
					_rod(q+Vector3(sin(a)*.643,.17,cos(a)*.643),q+Vector3(sin(b)*.72,.81,cos(b)*.72),.027,PAPER)
		"relay":
			for j in 4:
				var v:=Vector3(-5.7+j*3.58,1.12,-5.7+(j%2)*.5)
				var a:=v+Vector3(0,-.65,.6)
				var b:=v+Vector3(.41,-.96,1.93)
				for k in 6:
					var p:=a.lerp(b,k/6.0)
					_tube(p,p+(b-a).normalized()*.047,.089,.089,JADE,8)
				var hut:=v+Vector3(.42,-.88,2)
				_box(hut,Vector3(.56,.43,.57),TEAK)
				_meter(hut+Vector3(0,.10,.295),.147,.29+j*.11)
		"antenna":
			for j in 3:
				var x:float=-5.1+j*5.12
				var p:=Vector3(x,[1.25,2.05,1.50][j]+.4,-5.5)
				var axis:=Vector3(.23*j,.86,.58).normalized()
				var u:=Vector3.RIGHT.cross(axis).normalized()
				var v:=axis.cross(u)
				var r:float=1.62+.2*(j%2)
				for k in 14:
					var a:=u*cos(TAU*k/14)+v*sin(TAU*k/14)
					var b:=u*cos(TAU*(k+1)/14)+v*sin(TAU*(k+1)/14)
					_rod(p+axis*.052,p+a*r+axis*.76,.026,TEAK)
					for f:float in [.38,.71]:
						_rod(p+a*r*f+axis*(.73*f+.03),p+b*r*f+axis*(.73*f+.03),.019,SLATE.darkened(.28))
				_meter(Vector3(x,.73,-5.29),.214,.21+.15*j)

func _shadow_on_dirt(p:Vector3,extent:Vector2,axis:float,col:Color) -> void:
	# Soft occlusion from contact geometry: tight dark at the foot, diffuse at
	# the edge. Still opaque, in StageCraft, and the light source can vary.
	var dark:=col.darkened(.41)
	var middle:=col.darkened(.22)
	var edge:=col.darkened(.027)
	var center:=p+Vector3.UP*.003
	for i in 12:
		var a:=TAU*i/12.
		var b:=TAU*(i+1)/12.
		var first:=Vector2(cos(a)*extent.x,sin(a)*extent.y).rotated(axis)
		var second:=Vector2(cos(b)*extent.x,sin(b)*extent.y).rotated(axis)
		var u:=Vector3(first.x,0,first.y)
		var v:=Vector3(second.x,0,second.y)
		_t(center,p+v*.47,p+u*.47,dark,false,middle,middle)
		_t(p+u*.47,p+v*.47,p+v,middle,false,middle,edge)
		_t(p+u*.47,p+v,p+u,middle,false,edge,edge)

func _ground_contact(id:String,i:int) -> void:
	var floor_tone:=GROUND[i/5].lightened(.021)
	var s:=signf(_lamp_x)
	_material_override=2
	_shadow_on_dirt(Vector3(_lamp_x+.32,.087,_lamp_z+.15),Vector2(.94,.36),.31,floor_tone)
	_shadow_on_dirt(Vector3(-_lamp_x+.32,.087,-6.17),Vector2(.94,.36),.31,floor_tone)
	_shadow_on_dirt(Vector3(-s*7.55,.086,.39),Vector2(1.80,1.21),.23,floor_tone)
	match id:
		"kiln":
			_shadow_on_dirt(Vector3(.38,.085,-5.63),Vector2(2.73,2.12),.3,floor_tone)
		"icehouse","weighhouse","shadow","typeset","gong":
			_shadow_on_dirt(Vector3(.21,.085,-5.45),Vector2(3.64,1.82),-.085,floor_tone)
		"mill":
			_shadow_on_dirt(Vector3(-.13,.085,-5.14),Vector2(3.32,1.48),.13,floor_tone)
		"boatyard":
			for v in [-4.1,4.15]: _shadow_on_dirt(Vector3(v,.085,-4.71),Vector2(1.06,3.13),.035,floor_tone)
		"antenna","observatory":
			_shadow_on_dirt(Vector3(.23,.085,-5.20),Vector2(2.15,1.67),.33,floor_tone)
		_:
			for v in [-4.78,.1,4.99]: _shadow_on_dirt(Vector3(v,.085,-5.31),Vector2(2.18,.87),.11,floor_tone)
	_material_override=-1

func _surrounds(wing:String,id:String,i:int) -> void:
	# View of the yard comes in three depths: close gate silhouette, an open
	# work apron with the gameplay props, and a lower service edge behind them.
	# All hard dressing is beyond 6 m X or 7.5 m Z, never beside a usable station.
	var near_side := signf(_lamp_x)
	var far_side := -near_side
	var light_front := Vector3(_lamp_x,.069,_lamp_z)
	var light_back := Vector3(-_lamp_x,.065,-6.3)
	_oil_lamp(light_front,false,wing)
	_oil_lamp(light_back,true,wing)
	match wing:
		"market":
			_market_edge(near_side,id,i)
		"school":
			_school_edge(near_side,id,i)
		"pump":
			_pump_edge(near_side,id,i)
		"tower":
			_tower_edge(near_side,id,i)
	for j in 10:
		var edge:float=near_side if j%3==0 else far_side
		var x:float=edge*(9.37+sin(j*1.8+i)*1.51)
		var z:float=-7.65+j*1.8+(i%3)*.35
		if (j+i)%5==0:
			_rubble(Vector3(x,.018,z),.56+.13*(j%3),GROUND[i/5].darkened(.23),j+i)
		_grass(Vector3(x,.028,z),.24+.08*((j*7+i)%5),j*11+i,FERN if j%3==0 else DEEP_FERN)
		if j%3==1:
			_grass(Vector3(x+edge*.64,.024,z-.48),.17,j+i,FERN)
	_grass(Vector3(4.83*far_side,.028,8.78),.46,i,FERN)
	_grass(Vector3(5.04*near_side,.028,8.21),.31,i+6,DEEP_FERN)
	# Outer backing is grouped but not a full enclosure. Wind silhouettes at
	# different heights keep the horizon from bisecting the workshop props.
	var rim := Vector3(far_side*(10.35+i%2*.8),.023,-5.6-(i%4)*.72)
	if id not in ["antenna","kites","observatory"]:
		_corner_tree(rim,4.3+.53*(i%4),i)
	elif id=="observatory":
		_corner_tree(rim+Vector3(0,0,-2.4),4.1,i)

func _oil_lamp(p:Vector3,rear:bool,wing:String) -> void:
	var high:=2.15 if rear else 1.88
	var head:=p+Vector3.UP*high
	var trim:= BRASS.darkened(.32) if wing in ["school","tower"] else TIMBER
	_tube(p,p+Vector3.UP*.18,.24,.19,SLATE.darkened(.26),8)
	_box(p+Vector3.UP*(high*.5-.17),Vector3(.126,high-.31,.14),TEAK)
	_tube(head+Vector3.DOWN*.27,head+Vector3.DOWN*.19,.18,.12,trim,8)
	_tube(head+Vector3.DOWN*.17,head+Vector3.UP*.14,.11,.105,Color("#f0b760"),8,true)
	var glow_core:=head+Vector3(.013,.025,.008)
	_tube(glow_core+Vector3.DOWN*.15,glow_core+Vector3.UP*.076,.075,.067,Color("#fff0ba"),8,true)
	_tube(head+Vector3.UP*.15,head+Vector3.UP*.26,.184,.076,trim,8)
	_tube(head+Vector3.UP*.26,head+Vector3.UP*.30,.064,.043,BRASS,7)
	for dx in [-1,1]:
		for dz in [-1,1]:
			_box(head+Vector3(dx*.092,-.009,dz*.085),Vector3(.027,.38,.025),trim)
	var base := head+Vector3.DOWN*.07
	_bezel(Vector3(base.x,base.y,base.z+.122),.119,.02,trim,12)


func _rubble(p:Vector3,r:float,c:Color,n:int) -> void:
	var a:=p+Vector3(-r*.48,.05,-r*.22)
	var b:=p+Vector3(-r*.31,.036,r*.51)
	var d:=p+Vector3(r*.38,.052,r*.46)
	var e:=p+Vector3(r*.57,.025,-r*.27)
	var crest:=p+Vector3(r*.11,r*(.33+.09*(n%3)),-r*.05)
	_material_override=2
	_t(a,b,crest,c)
	_t(b,d,crest,c.lightened(.11))
	_t(d,e,crest,c.darkened(.14))
	_t(e,a,crest,c.lightened(.17))
	_material_override=-1

func _grass(p:Vector3,h:float,n:int,c:Color) -> void:
	for k in 5:
		var a:float=TAU*k/5.+n*1.128
		var d:=Vector3(sin(a),0,cos(a))
		var foot:=p+d*h*.061
		var tip:=foot+d*h*(.44+(k%2)*.5)+Vector3.UP*h*(.7+((n+k)%4)*.15)
		var mid:=foot.lerp(tip,.61)+Vector3.UP*h*.22
		var w:=Vector3(d.z,0,-d.x)*h*.12
		_t(foot-w,foot+w,mid+w*.56,c)
		_q(foot-w,mid+w*.56,tip,mid-w*.49,c.lightened(.125 if k%2 else .035))

func _corner_tree(p:Vector3,h:float,i:int) -> void:
	var crown:=p+Vector3(.43,h,-.45)
	var hinge:=p+Vector3(.18,h*.51,-.11)
	_tube(p,hinge,.23,.164,TIMBER,7)
	_tube(hinge,crown,.164,.105,TEAK.darkened(.29),7)
	_box(p+Vector3(.10,.095,-.02),Vector3(.57,.18,.61),DEEP_FERN.darkened(.12))
	for j in 6:
		var a:float=j*TAU/6.+i*.90
		var d:=Vector3(cos(a),0,sin(a))
		var root:=crown+d*.16
		var top:=root+d*h*.30+Vector3.UP*(.37-(j%2)*.24)
		var tip:=root+d*h*(.50+(j%2)*.07)+Vector3.DOWN*(.69+(j%3)*.35)
		_rod(root,top,.045,FERN)
		_rod(top,tip,.034,FERN)
		for k in 5:
			var t:=.16+k*.167
			var mid:=root.lerp(top,t/.52) if t<=.52 else top.lerp(tip,(t-.52)/.48)
			var w:=Vector3(d.z,0,-d.x)*(h*.15*sin(t*PI))
			for side in [-1,1]:
				var e:Vector3=mid+w*side+d*.18+Vector3.DOWN*.38
				var end:Vector3=e+w*side*.29+d*.31+Vector3.DOWN*.15
				var c:Color=FERN.darkened(.14+(j%3)*.08) if side==1 else FERN.lightened(.05)
				_q(mid,mid+d*.22,e,end,c)

func _stake_line(points:Array[Vector3],height:float,color:Color,solid:bool) -> void:
	for i in points.size():
		var p:=points[i]
		_rubble(p+Vector3(0,.02,0),.48,SLATE.darkened(.3),i)
		_box(p+Vector3.UP*height*.5,Vector3(.156,height,.156),color)
		_tube(p+Vector3.UP*(height-.02),p+Vector3.UP*(height+.155),.11,.028,color.lightened(.24),4)
		if i+1>=points.size(): continue
		var q:=points[i+1]
		for h:float in [.28,.61]:
			_rod(p+Vector3.UP*height*h,q+Vector3.UP*height*h,.062,color.darkened(.12))
		if solid:
			for k in 3:
				var r:=p.lerp(q,(k+1)/4.0)
				_box(r+Vector3.UP*height*.40,Vector3(.092,height*.72,.092),color.lightened(.11))
		else:
			_rod(p+Vector3.UP*height*.72,p.lerp(q,.53)+Vector3.UP*height*.51,.035,RATTAN)
			_rod(p.lerp(q,.53)+Vector3.UP*height*.51,q+Vector3.UP*height*.72,.035,RATTAN)

func _locker(p:Vector3,sz:Vector3,c:Color,i:int) -> void:
	var half:=sz*.5
	var o:=p+Vector3.UP*half.y
	_box(o,sz,c)
	_box(o+Vector3.UP*half.y,Vector3(sz.x+.075,.078,sz.z+.09),c.lightened(.18))
	for row in 3:
		_box(o+Vector3(0,-half.y+sz.y*(row+1)/4.0,half.z+.009),Vector3(sz.x,.032,.028),c.darkened(.26))
	for side in [-1,1]:
		var z:=o+Vector3(side*half.x*.76,0,half.z+.016)
		_box(z,Vector3(.12,sz.y,.043),TEAK)
		_box(z+Vector3.UP*sz.y*.24,Vector3(.079,.085,.057),BRASS.darkened(.12))
	_box(o+Vector3(0,sz.y*.16,half.z+.022),Vector3(sz.x*.33,.13,.05),[RUST,JADE,PAPER][i%3])

func _drapery(p:Vector3,w:float,d:float,lift:float,tone:Color,trim:Color) -> void:
	# Scalloped awning. Board-straight hardware frames genuinely irregular cloth.
	# Open under the eaves: readable station lights in front of the silhouette.
	var y:=p.y+lift
	for sign_i in [-1,1]:
		_post(p.x+sign_i*w*.48,p.z-d*.45,y-.24,TIMBER)
		_post(p.x+sign_i*w*.48,p.z+d*.43,y-.66,TEAK)
	var a:=p+Vector3(-w*.5,lift,-d*.5)
	var e:=p+Vector3(-w*.5,lift-.52,d*.5)
	_rod(a,a+Vector3.RIGHT*w,.092,TIMBER)
	_rod(e,e+Vector3.RIGHT*w,.071,TEAK)
	for i in 9:
		var t:=i/9.0
		var t1:=(i+1)/9.0
		var u:=a+Vector3.RIGHT*w*t
		var v:=a+Vector3.RIGHT*w*t1
		var x:=e+Vector3.RIGHT*w*t-Vector3.UP*((i%2)*.051)
		var z:=e+Vector3.RIGHT*w*t1-Vector3.UP*(((i+1)%2)*.051)
		var mid1:=u.lerp(x,.54)+Vector3.DOWN*.105
		var mid2:=v.lerp(z,.54)+Vector3.DOWN*.111
		var c:=tone.lightened(.07*(i%3))
		_q(u,v,mid2,mid1,c)
		_q(mid1,mid2,z,x,c.darkened(.14))
		var peak:=x.lerp(z,.53)+Vector3.DOWN*.32+Vector3.BACK*.015
		_t(x+Vector3.DOWN*.13,z+Vector3.DOWN*.13,peak,trim)
		_q(x,z,z+Vector3.DOWN*.14,x+Vector3.DOWN*.14,c)

func _market_edge(s:float,id:String,i:int) -> void:
	var plaster:=Color("#9b775d")
	# Two unequal wings leave an opening on the side for circulation.
	_stake_line([Vector3(9.7*s,.04,4.95),Vector3(8.57*s,.04,6.7),Vector3(6.35*s,.04,7.25)],.89,TEAK,true)
	_stake_line([Vector3(2.9*s,.04,-9.57),Vector3(6.8*s,.04,-8.79),Vector3(9.4*s,.04,-7.75)],1.93,TIMBER,true)
	var p:=Vector3(-s*(7.63+(i%2)*.38),.0,.84-(i%3)*1.21)
	match id:
		"icehouse":
			_drapery(p,3.8,3.6,3.13,INDIGO,JADE)
			_locker(p+Vector3(.43,.075,.22),Vector3(1.55,1.19,1.26),SLATE,i)
			_rod(p+Vector3(.70,1.3,.40),p+Vector3(1.41,1.3,.40),.091,BRASS)
			_tube(p+Vector3(.61,1.25,.31),p+Vector3(.61,1.25,.53),.154,.161,TEAK,9)
		"looms":
			_drapery(p+Vector3(0,0,1.0),3.7,4.0,3.35,RUST,BRASS)
			_locker(p+Vector3(0,.1,-.17),Vector3(2.45,.52,1.23),TIMBER,0)
			for j in 5:
				var o:=p+Vector3(-.83+j*.40,.78,.03)
				_tube(o+Vector3.FORWARD*.42,o+Vector3.BACK*.53,.144,.147,[INDIGO,RUST,JADE,PAPER][j%4],9)
		"kiln":
			_box(p+Vector3(0,1.28,-.63),Vector3(2.94,2.45,.27),plaster.darkened(.24))
			_box(p+Vector3(0,2.62,-.60),Vector3(3.1,.24,.47),RUST)
			for j in 4:
				_pot(p+Vector3(-.31+(j%2)*.81,.081,.13+(j/2)*.83),.33+(j%3)*.075,.68+(j%2)*.21,RUST.lerp(TEAK,j*.17))
		"weighhouse":
			_drapery(p,3.5,3.6,3.21,Color("#8f7654"),RATTAN)
			for j in 5:
				var q:=p+Vector3(-.81+(j%3)*.78,.10,-.52+(j/3)*.87)
				_tube(q,q+Vector3.UP*.36,.37,.45,Color("#a68d63"),7)
				_tube(q+Vector3.UP*.36,q+Vector3.UP*.71,.45,.24,RATTAN,7)
				_ring(q+Vector3.UP*.70,.28,.09,TEAK,false,8)
		"shadow":
			_drapery(p,3.72,4.24,3.96,RUST.darkened(.39),BRASS)
			for k in 8:
				var a:=p+Vector3(-s*.57+sin(k*.6)*.12,3.37,-2+k*.50)
				_box(a+Vector3.DOWN*1.48,Vector3(.155,2.99,.57),RUST.darkened(.39+.09*(k%2)))
			_locker(p+Vector3(.19,.075,.48),Vector3(1.33,.49,.79),TIMBER,1)

func _school_edge(s:float,id:String,i:int) -> void:
	# A low pale plaster garden edge, topped in oxidised tiles, is readable
	# against the market's busy grille without making every yard a clone.
	var wall:=Color("#a0937a")
	for k in 5:
		var p:=Vector3(s*(8.1+(k%2)*.12),.29,-7.05+k*2.13)
		_box(p,Vector3(.56,.55,2.1),wall.darkened((k%3)*.045))
		_box(p+Vector3.UP*.34,Vector3(.71,.16,2.16),JADE.darkened(.31))
	for j in 3:
		var p:=Vector3(-s*(6.7+(j%2)*.52),.084,2.65+j*1.66)
		_tube(p,p+Vector3.UP*.47,.42,.53,RUST,8)
		_tube(p+Vector3.UP*.47,p+Vector3.UP*.502,.57,.57,RUST.lightened(.18),8)
		_tube(p+Vector3.UP*.503,p+Vector3.UP*.514,.42,.42,TIMBER.darkened(.35),8)
		_grass(p+Vector3.UP*.52,.77+(j%2)*.2,i+j,FERN)
	var q:=Vector3(-s*7.33,.072,-4.2)
	match id:
		"rainlab":
			_drapery(q,3.75,3.38,3.44,SLATE,JADE)
			_locker(q+Vector3(0,0,.4),Vector3(2.44,.82,1.07),WALL_COLOR,0)
			for j in 3:
				var p:=q+Vector3(-.60+j*.64,.91,-.18)
				_tube(p,p+Vector3.UP*.46,.15,.17,AQUA.darkened(.24),8)
				_ring(p+Vector3.UP*.47,.195,.065,BRASS,false,10)
		"observatory":
			_box(q+Vector3(0,.64,0),Vector3(2.36,1.26,1.87),SLATE.darkened(.17))
			_locker(q+Vector3(.1,1.27,.16),Vector3(1.18,.51,.87),TIMBER,1)
			_meter(q+Vector3(0,1.04,.96),.35,.29)
		"botany":
			_drapery(q+Vector3(0,0,.61),3.36,4.28,3.27,DEEP_FERN,FERN)
			for k in 4:
				var p:=q+Vector3(.26,.81+k%2*.23,-.89+k*.87)
				_rod(p+Vector3.UP*.50,p+Vector3.UP*1.92,.025,TEAK)
				_pot(p,.24,.35,RUST)
				_grass(p+Vector3.UP*.38,.55,i+k,FERN)
		"typeset":
			_drapery(q,3.66,4.08,3.28,Color("#4d5c60"),RATTAN)
			_locker(q+Vector3(0,0,.61),Vector3(2.85,.68,.86),TIMBER,2)
			for k in 7:
				_quad_ground(q+Vector3(.07+.123*k,.765,.34+k*.052),1.25,.52,PAPER.darkened(.034*(k%2)))
		"masks":
			_drapery(q,3.74,4.08,3.67,JADE.darkened(.31),BRASS)
			_locker(q+Vector3(0,0,.51),Vector3(2.13,.83,1.06),RUST.darkened(.29),1)
			for j in 3:
				var p:=q+Vector3(-.62+j*.64,.9,.62)
				_pot(p,.21,.41,BRASS.darkened(.09*j))
				_rod(p+Vector3.UP*.36,p+Vector3(.17,.81,.04),.033,TIMBER)

const WALL_COLOR := Color("#817f71")

func _pump_edge(s:float,id:String,i:int) -> void:
	# Mud shoulders and open drains set a damp agricultural edge. Inlets and
	# timber toe boards live beside, not across, the walkable centre.
	var x:=s*(8.35 if id!="boatyard" else 8.76)
	var water:=Color("#496f60")
	var mud:=Color("#4b5948")
	_material_override=2
	for k in 7:
		var z:float=-8.7+k*2.23
		var p:=Vector3(x+s*sin(k*.73)*.41,.056,z)
		_quad_ground(p,1.67,2.38,mud.lightened(.035*(k%3)))
		_quad_ground(p+Vector3(s*.23,.005,.0),.94,2.24,water.darkened(.034*(k%3)))
		for j in 2:
			_quad_ground(p+Vector3(s*(.16+j*.22),.007,-.77+j*.68),.29+.19*(k%2),.045,AQUA.darkened(.41+.05*(j%2)))
		_box(p+Vector3(-s*.91,.13,0),Vector3(.15,.20,2.23),TEAK.darkened(.15))
	_material_override=-1
	_stake_line([Vector3(-s*8.81,.016,6.95),Vector3(-s*8.57,.041,3.7),Vector3(-s*8.95,.041,1.2)],1.06,TEAK,false)
	for j in 5:
		var p:=Vector3(x+s*.65,.054,-7.84+j*3.13)
		_grass(p,.65+.11*((j+i)%3),i+j,FERN)
		_grass(p+Vector3(s*.54,0,.38),.43,i+j*2,DEEP_FERN)
	var o:=Vector3(-s*7.35,.076,1.02-(i%3)*1.23)
	match id:
		"sluice":
			_locker(o,Vector3(1.59,.83,1.26),TEAK,0)
			_meter(o+Vector3(0,1.13,-.03),.31,.53)
			for j in 3:
				_rod(o+Vector3(-.34+j*.3,.68,-.44),o+Vector3(-.34+j*.3,-.04,-1.96),.071,SLATE)
		"pots":
			for k in 2:
				var p:=o+Vector3(-.6+k*1.18,0,.53)
				_post(p.x,p.z,2.12)
				_post(p.x,p.z-1.63,1.51)
				_rod(p+Vector3.UP*2.03,p+Vector3(0,1.49,-1.63),.064,TEAK)
			_rod(o+Vector3(-.74,2.02,.53),o+Vector3(.74,2.02,.53),.071,TEAK)
			for k in 4:
				_rod(o+Vector3(-.49+k*.30,2.02,.52),o+Vector3(-.36+k*.30,1.22+(k%2)*.28,.58),.035,RATTAN)
		"paddy":
			for j in 4:
				var q:=o+Vector3(-.51+(j%2)*.93,0,-.42+(j/2)*.93)
				_grass(q,1.03+(j%2)*.22,i+j,RATTAN)
				_tube(q,q+Vector3.UP*.57,.088,.108,RATTAN,7)
				_ring(q+Vector3.UP*.58,.127,.04,TIMBER,false,8)
			_locker(o+Vector3(0,0,-1.18),Vector3(1.74,.63,.89),TEAK,2)
		"mill":
			var box_o:=o+Vector3(0,.59,0)
			_locker(o+Vector3(0,.59,0),Vector3(1.48,.61,1.37),TIMBER,1)
			for side in [-1,1]:
				_wheel(box_o+Vector3(0,-.09,side*.74),.49,TEAK,7)
				_rod(box_o+Vector3(.62,.43,side*.57),box_o+Vector3(1.54,.83,side*.42),.057,TEAK)
		"boatyard":
			for j in 2:
				var p:=o+Vector3(0,0,-.71+j*1.38)
				_rod(p+Vector3(-.71,0,0),p+Vector3(.36,1.29,0),.10,TEAK)
				_rod(p+Vector3(.82,.025,0),p+Vector3(-.30,1.36,0),.088,TEAK)
			for j in 4:
				var p:=o+Vector3(-.23+j*.17,.68+j*.11,-1.02)
				_rod(p,p+Vector3(-.233,.06,2.58),.052,[TEAK,BRASS,INDIGO,RUST][j])

func _tower_edge(s:float,id:String,i:int) -> void:
	var e:=s*(8.53+(i%2)*.48)
	var q:=Vector3(-e,.068,-3.26)
	var bed:=Vector3(e,.068,-1.4)
	# Riveted perimeter raceway runs into a simple isolator and low side wall.
	# Pole lines hang from supports and are not disconnected neon doodles.
	_material_override=2
	for row in 5:
		var z:float=-6.9+row*1.53
		_box(Vector3(e,.21,z),Vector3(.58,.35,1.43),SLATE.darkened(.33-.035*(row%2)))
		_box(Vector3(e,.43,z),Vector3(.71,.11,1.39),SLATE.lightened(.05))
		_quad_ground(Vector3(e-s*.52,.083,z),.14,1.49,TIMBER.darkened(.24))
		_quad_ground(Vector3(e-s*.68,.085,z),.065,1.28,BRASS.darkened(.25))
	_material_override=-1
	_stake_line([Vector3(6.3*s,.051,7.26),Vector3(8.0*s,.048,6.43),Vector3(9.28*s,.037,4.95)],.91,SLATE.darkened(.24),false)
	for k in [-1,1]:
		var p:=Vector3(-e+k*1.24,.081,-8.2-(i%2)*.42)
		_post(p.x,p.z,3.05+(i%3)*.48,SLATE.darkened(.26))
		var head:=p+Vector3.UP*(2.73+(i%3)*.48)
		_tube(head,head+Vector3.UP*.17,.11,.09,AQUA.darkened(.37),7)
		var mid:=p+Vector3(-k*1.24,2.41+(i%3)*.48,0)
		_rod(head,mid,.028,INK)
	match id:
		"kites":
			var p:=q+Vector3(.45,.01,.95)
			_stake_line([p+Vector3.LEFT*.64,p,p+Vector3.RIGHT*.68],1.68,TEAK,true)
			_petal(p+Vector3(0,1.26,.08),Vector3(1,.14,0),.57,.153,RUST)
			_petal(p+Vector3(0,1.26,.08),Vector3(-1,.28,0),.61,.141,BRASS)
		"battery":
			_locker(q,Vector3(1.7,1.63,1.44),SLATE.darkened(.2),2)
			for axis in [-1,1]:
				_tube(q+Vector3(axis*.43,1.66,.1),q+Vector3(axis*.43,1.85,.1),.115,.11,BRASS,8)
			_meter(q+Vector3(0,1.23,.746),.269,.33)
			_rod(q+Vector3(.41,1.74,-.08),q+Vector3(.72,.26,-1.17),.041,INK)
		"gong":
			_drapery(q,3.15,3.94,3.32,RUST.darkened(.3),BRASS)
			var v:=q+Vector3(-.19,0,.89)
			_wheel(v+Vector3(0,.62,0),.49,TEAK,6)
			_pot(v+Vector3(.58,0,-.21),.34,.68,RATTAN)
		"relay":
			_locker(q,Vector3(2.07,.59,1.35),TIMBER,1)
			for i2 in 3:
				var v:=q+Vector3(-.61+i2*.59,.84,.16)
				_tube(v+Vector3.FORWARD*.25,v+Vector3.BACK*.27,.25,.25,BRASS.darkened(.24),8)
				_bezel(v+Vector3.BACK*.29,.26,.074,TEAK,12)
		"antenna":
			_locker(q,Vector3(1.75,1.31,1.55),SLATE.darkened(.17),0)
			_meter(q+Vector3(-.41,1.05,.805),.21,.59)
			_meter(q+Vector3(.29,1.05,.805),.21,.24)
			_rod(bed+Vector3(0,.33,0),bed+Vector3(-s*.74,.18,-2.21),.047,BRASS.darkened(.34))


func _route_marker(i: int) -> void:
	# Fitted enamel route plate on a low yard marker. Supports sit to the
	# side of the entrance channel, never in the measured gameplay probes.
	var sx := -signf(_lamp_x)
	var p := Vector3(sx*4.95,1.35,7.33)
	_box(p+Vector3(0,-.67,-.19),Vector3(.14,1.34,.19),TIMBER)
	_box(p+Vector3(0,-.085,-.11),Vector3(2.30,.90,.13),TEAK.darkened(.34))
	var h := Vector3(1.10,.368,0)
	var c := p+Vector3(0,-.075,-.034)
	var corners: Array[Vector3] = [c+Vector3(-h.x,h.y,0),c+Vector3(-h.x,-h.y,0),c+Vector3(h.x,-h.y,0),c+Vector3(h.x,h.y,0)]
	var uv: Array[Vector2] = [Vector2.ZERO,Vector2.DOWN,Vector2.ONE,Vector2.RIGHT]
	var cell := Vector2(i%4,int(i/4))
	for j: int in [0,2,1,0,3,2]:
		_base.set_normal(Vector3.BACK)
		_base.set_color(Color.WHITE)
		_base.set_uv((cell+(uv[j]*.91)+Vector2(.045,.045))/Vector2(4,7))
		_base.set_uv2(Vector2(2.,0.))
		_base.add_vertex(_origin+corners[j])
	var bracket := p+Vector3(0,.42,-.126)
	_box(bracket,Vector3(.71,.23,.28),INK.darkened(.10))
	_box(bracket+Vector3(0,.003,.159),Vector3(.66,.17,.028),BRASS.darkened(.25))
	_box(bracket+Vector3(0,.003,.182),Vector3(.61,.13,.012),JADE.darkened(.44))
	for x:float in [-.16,.16]:
		var d:=bracket+Vector3(x,0,.191)
		_tube(d,d+Vector3.BACK*.011,.051,.049,BRASS,10)
		_tube(d+Vector3.BACK*.012,d+Vector3.BACK*.015,.033,.033,INK,9)
		_box(d+Vector3(.016,.018,.020),Vector3(.021,.015,.012),AQUA.darkened(.25),true)
	_tube(bracket+Vector3(.27,.10,-.065),bracket+Vector3(.37,.57,-.065),.018,.008,TEAK,6)
