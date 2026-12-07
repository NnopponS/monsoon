extends CharacterBody3D
## Living interference on a damaged recording, not a human or religious figure.
## Pulse damage returns true only on the first hit that disperses the echo.
signal defeated(world_at: Vector3, strength: int)
signal strike(damage: float)

enum Move { SEEK, WARN, DIVE, REST }
const TITLES := ["Splice moth", "Reel skater", "Carrier shell", "The dead channel", "Dial sentinel", "Flood ribbon"]
const PALETTE := [Color("#ffd783"), Color("#74dfdd"), Color("#ff9e9a"), Color("#f6e9bd"),Color("#bda0ff"),Color("#a7ef96")]
const WAKE_DISTANCE := 52.0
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
var _last_attack := 0
var _spent := false
var _alive := false
var _impact := 0.0
var _goal := Vector3.ZERO
var _aim := Vector3.FORWARD
var _home := Vector3.ZERO
var _rotor: Node3D
var _body: Node3D
var _marker: MeshInstance3D
var _lens: MeshInstance3D
var _wings: Array[Node3D] = []
var _warning_mat: StandardMaterial3D
var _ink: StandardMaterial3D
var _brass: StandardMaterial3D
var _glow: StandardMaterial3D
var _turn_side := 1.0
var _detour := 0.0
var _wake := false

func _ready() -> void:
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

func setup(who: Node3D, power: int, form: int) -> void:
	target = who
	strength = maxi(1, power)
	kind = clampi(form, 0, 5)
	max_health = float([27, 33, 53, 112, 44, 39][kind]) + float(mini(strength - 1, 20)) * (8.0 if kind != 3 else 12.0)
	health = max_health
	_alive = true
	_mode = Move.SEEK
	_clock = 0.0
	_impact = 0.0
	_home = position
	_turn_side = -1.0 if int(absf(_home.x + _home.z)) % 2 == 0 else 1.0
	_phase = fmod(absf(_home.x * 0.48 + _home.z * 0.72), TAU)
	_delay = 0.45 + 0.07 * _phase
	if not is_instance_valid(_body):
		_build_shape()
	set_physics_process(true)

func hit(damage: float) -> bool:
	if not _alive or damage <= 0.0 or not is_finite(damage):
		return false
	health = maxf(0.0, health - damage)
	_impact = 0.18
	_wake = true
	if health > 0.0:
		return false
	_alive = false
	set_physics_process(false)
	_marker.visible = false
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

func _physics_process(dt: float) -> void:
	if not _alive or not is_instance_valid(target) or not target.is_inside_tree():
		return
	var toward := target.global_position - global_position
	toward.y = 0
	var dist := toward.length()
	if dist > WAKE_DISTANCE + (14.0 if _wake else 0.0):
		if _mode != Move.SEEK:
			_mode = Move.SEEK
			_marker.visible = false
		_wake = false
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
	var heading := toward / maxf(dist, 0.001)
	if _mode != Move.DIVE and heading.length_squared() > 0.05:
		rotation.y = lerp_angle(rotation.y, atan2(heading.x, heading.z), minf(1.0, dt * 9.0))
	var travel := Vector3.ZERO
	match _mode:
		Move.SEEK:
			var attack_id := _choose_attack(dist)
			var reach := [5.7, 9.7, 3.9][attack_id] as float
			var speed := float([3.45, 2.45, 2.15, 3.15, 2.65, 4.15][kind]) + minf(1.15, float(strength - 1) * 0.11)
			var tangent := Vector3(-heading.z, 0, heading.x) * _turn_side
			if kind == 4:
				travel=(tangent*0.35+heading*clampf((dist-8.2)*0.5,-1.0,1.0)).limit_length(1.0)*speed
			elif kind == 5 and dist < 8.5:
				travel=(tangent*0.70+heading*0.47).normalized()*speed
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
			if _clock <= 0:
				if _attack == 0:
					_mode = Move.DIVE
					_clock = clampf(_goal.distance_to(global_position) / 10.0 + 0.08, 0.28, 0.70)
					_marker.visible = false
				else:
					var center := _goal if _attack == 1 else global_position
					var radius := _attack_radius()
					if _horizontal_distance(target.global_position, center) <= radius and absf(target.global_position.y - center.y) < 2.4 and _clear_line():
						_strike_once()
					_finish_attack()
		Move.DIVE:
			travel = _aim * (11.2 if kind == 3 else 9.7)
			if dist < 1.5 and absf(target.global_position.y - global_position.y) < 2.2 and _clear_line():
				_strike_once()
			if _clock <= 0.0 or is_on_wall() or _spent:
				_finish_attack()
		Move.REST:
			if _clock <= 0.0:
				_mode = Move.SEEK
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

func _choose_attack(dist: float) -> int:
	if kind==4: return 1
	if kind==5: return 0 if dist>2.4 else 2
	if kind != 3:
		return kind
	if dist > 6.0:
		return 1
	return _last_attack % 3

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
	if _attack == 1:
		return 2.25 if kind==4 else (1.65 if kind == 3 else 1.4)
	return 4.5 if kind == 3 else 3.9

func _begin_warn(which: int, direction: Vector3) -> void:
	_attack = which
	_last_attack = which + 1
	_mode = Move.WARN
	_spent = false
	_aim = direction
	_goal = target.global_position
	_clock = (1.48 if kind==4 else (0.62 if kind==5 else [0.7, 1.12, 1.2][which]))
	if which != 0:
		_marker.visible = true
		_marker.global_position = (_goal if which == 1 else global_position) + Vector3.UP * 0.12
		var radius := _attack_radius()
		_marker.scale = Vector3(radius, 1, radius)

func _strike_once() -> void:
	if not _spent and _alive:
		_spent = true
		strike.emit(float([6, 8, 11, 14, 10, 8][kind]) + minf(12.0, float(strength - 1) * 1.2))

func _finish_attack() -> void:
	_marker.visible = false
	_mode = Move.REST
	_clock = 0.64 if kind == 3 else 0.75
	_delay = 1.55 if kind == 3 else 2.5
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

func _ring(outer: float, inner: float) -> TorusMesh:
	var t := TorusMesh.new()
	t.outer_radius = outer
	t.inner_radius = inner
	t.rings = 20
	t.ring_segments = 4
	return t

# The salvaged machines are sculpted as colored, indexed geometry. One immutable
# mesh per articulated group is shared by all echos of the same kind. Etching,
# shell lips, screws and grille details add no extra draw calls or scene nodes.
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
static var _metal: StandardMaterial3D
var _rig_nodes: Dictionary = {}
var _bins: Dictionary = {}
var _joint_keys: Array[String] = []
var _joint_nodes: Array[Node3D] = []
var _sculpting := false
var _lens_size := Vector3(.15,.15,.10)
var _reel_angle := 0.0

func _joint(key: String, parent: Node3D, at: Vector3, twist:=Vector3.ZERO) -> Node3D:
	var n := Node3D.new()
	n.name=key; parent.add_child(n); n.position=at; n.rotation=twist
	_rig_nodes[key]=n
	_joint_keys.append(key); _joint_nodes.append(n)
	if _sculpting: _bins[key]=[[],[],[],[]]
	return n

# Quads have shared vertices within each surface, with outward normal overrides
# for smooth rolled edges. Double-sided metal accommodates pressed foil parts.
func _v(b: Array, p: Vector3, n: Vector3, c: Color) -> int:
	var i: int = b[0].size()
	b[0].append(p); b[1].append(n); b[2].append(c); return i
func _quad(b: Array, a: int, d: int, e: int, f: int) -> void:
	b[3].append_array([a,e,d,a,f,e])

func _tube(k: String, path: Array, rr: Array, c: Color, sides:=6) -> void:
	var b: Array=_bins[k]; var first: int=b[0].size()
	for j in path.size():
		var p: Vector3=path[j]
		var t: Vector3=(Vector3(path[mini(j+1,path.size()-1)])-Vector3(path[maxi(0,j-1)])).normalized()
		var u: Vector3=t.cross(Vector3.UP if absf(t.y)<.88 else Vector3.RIGHT).normalized()
		var w:=t.cross(u).normalized()
		for i in sides:
			var a:=TAU*i/sides
			var n:=u*cos(a)+w*sin(a)
			_v(b,p+n*float(rr[j]),n,c)
	for j in range(path.size()-1):
		for i in sides:
			var a:=first+j*sides+i; var d:=first+j*sides+(i+1)%sides
			_quad(b,a,d,d+sides,a+sides)

# Cross sections are (z, center y, horizontal radius, vertical radius).
# Non-elliptical tapers and offset seam profiles set each creature's silhouette.
func _loft(k: String, ctr: Vector3, sections: Array, c: Color, sides:=14) -> void:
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
	var rings: Array=[]
	for j in range(lat+1):
		var a:float=-PI*.5+PI*j/lat; var rad:=maxf(.002,cos(a))
		rings.append(Vector4(sz.z*sin(a),0,sz.x*rad,sz.y*rad))
	_loft(k,p,rings,c,lon)

# XY plate, optionally cambered along Z. Inset pieces of different materials
# and stroked wire seams form the recognizable wing pattern at all distances.
func _foil(k:String,outline:PackedVector2Array,z:float,depth:float,c:Color,camber:=.0) -> void:
	var b:Array=_bins[k]; var center:=Vector2.ZERO
	for p in outline: center+=p
	center/=outline.size()
	var mid:=_v(b,Vector3(center.x,center.y,z+camber),Vector3.BACK,c)
	var face:Array=[]
	for p in outline:
		var rel:Vector2=p-center
		face.append(_v(b,Vector3(p.x,p.y,z),Vector3(rel.x*.35,rel.y*.35,1).normalized(),c))
	for i in outline.size():
		var a:=outline[i];var next:=outline[(i+1)%outline.size()]
		b[3].append_array([mid,face[(i+1)%outline.size()],face[i]])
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

func _publish_mesh(key:String, cache:Dictionary) -> void:
	var b:Array=_bins[key]; if b[0].is_empty(): return
	var arr:=[];arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX]=PackedVector3Array(b[0]);arr[Mesh.ARRAY_NORMAL]=PackedVector3Array(b[1])
	arr[Mesh.ARRAY_COLOR]=PackedColorArray(b[2]);arr[Mesh.ARRAY_INDEX]=PackedInt32Array(b[3])
	var uv:=PackedVector2Array(); uv.resize(b[0].size())
	for i in b[0].size():
		var p:Vector3=b[0][i]
		uv[i]=Vector2(p.x*.85+p.z*.45,p.y+p.z*.58)*1.85
	arr[Mesh.ARRAY_TEX_UV]=uv
	var m:=ArrayMesh.new();m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arr);m.surface_set_material(0,_metal)
	cache[key]=m

# Tiny repeatable graphite scuffs and brushed ribs, rasterized once. Unlike a
# shader-noise overlay this costs one mipped sample with no per-pixel loops.
func _finish_texture() -> ImageTexture:
	var im:=Image.create(96,96,false,Image.FORMAT_RGB8)
	for y in 96:
		for x in 96:
			var hashv:=posmod(x*73+y*37+x*y*13,37)
			var v:=.935+float(hashv)/37.*.056
			if y%13==3 and (x+y*7)%43<17:v-=.045
			im.set_pixel(x,y,Color(v,v,v))
	for j in 24:
		var px:=(j*47+19)%96;var py:=(j*29+4)%96
		for l in (2+j%5):
			var v:=.77 if j%3 else 1.0
			im.set_pixel((px+l)%96,(py+int(l/3))%96,Color(v,v,v))
	im.generate_mipmaps();return ImageTexture.create_from_image(im)

func _build_shape() -> void:
	if _metal==null:
		_metal=StandardMaterial3D.new(); _metal.vertex_color_use_as_albedo=true
		_metal.metallic=.23;_metal.roughness=.57;_metal.cull_mode=BaseMaterial3D.CULL_DISABLED
		_metal.albedo_texture=_finish_texture()
	_sculpting=not _rig_cache.has(kind)
	_glow=_material(PALETTE[kind],true);_warning_mat=_material(Color("#ff6446"),true)
	_body=_joint("Chassis",self,Vector3.ZERO); _rotor=_joint("Mechanism",_body,Vector3.ZERO)
	match kind:
		0: _moth()
		1: _skater()
		2: _carrier()
		3: _dead_channel()
		4: _sentinel()
		5: _ribbon()
	var cache: Dictionary=_rig_cache.get(kind,{})
	if _sculpting:
		for key in _joint_keys: _publish_mesh(key,cache)
		_rig_cache[kind]=cache
	for key in _joint_keys:
		if cache.has(key):
			var piece:=MeshInstance3D.new();piece.mesh=cache[key];piece.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;_rig_nodes[key].add_child(piece)
	_bins.clear()
	var pearl:=SphereMesh.new();pearl.radial_segments=14;pearl.rings=6
	var lp:Vector3=[Vector3(0,.13,.28),Vector3(0,.08,.57),Vector3(0,-.042,.572),Vector3(0,.25,.615),Vector3(0,-.12,.24),Vector3(0,.075,.47)][kind]
	_lens_size=[Vector3(.14,.12,.075),Vector3(.24,.07,.09),Vector3(.19,.075,.085),Vector3(.23,.11,.09),Vector3(.16,.09,.1),Vector3(.15,.065,.075)][kind]
	_lens=_part(_body,pearl,lp,_lens_size,_glow)
	_marker=_part(self,_ring(1.,.95),Vector3.ZERO,Vector3.ONE,_warning_mat)
	_marker.top_level=true;_marker.visible=false
	_animate(0.)

func _moth() -> void:
	for side in [-1.,1.]:
		var s:float=side;var k:="WingL" if s<0 else "WingR"
		_wings.append(_joint(k,_body,Vector3(s*.10,.04,-.015)))
		if not _sculpting: continue
		var outline:=PackedVector2Array()
		for t in [Vector2(0,0),Vector2(.15,.25),Vector2(.52,.53),Vector2(.88,.62),Vector2(.96,.55),Vector2(.83,.30),Vector2(.67,.11),Vector2(.47,.08),Vector2(.31,-.01),Vector2(.15,-.075)]:
			outline.append(Vector2(s*t.x,t.y))
		# Subtly rolled perimeter rather than a sharply triangulated flat wing.
		var rounded:=PackedVector2Array()
		for j in outline.size():
			var a:=outline[j];var b:=outline[(j+1)%outline.size()]
			rounded.append(a.lerp(b,.13));rounded.append(b.lerp(a,.13))
		_foil(k,rounded,-.025,.026,BRONZE,.065)
		for idx in 3:
			var ty:float=[.22,.13,.055][idx]; var aa:float=[.76,.47,.25][idx]
			_foil(k,PackedVector2Array([Vector2(s*.105,.024),Vector2(s*(aa*.65),ty+.17),Vector2(s*aa,ty+.29),Vector2(s*(aa-.055),ty+.12),Vector2(s*(aa*.52),ty*.6)]),.013,.008,[CREAM,JADE,RED][idx],.033)
		_foil(k,PackedVector2Array([Vector2(s*.02,-.024),Vector2(s*.43,.055),Vector2(s*.65,-.03),Vector2(s*.59,-.17),Vector2(s*.35,-.30),Vector2(s*.28,-.41),Vector2(s*.11,-.21)]),-.12,.025,JADE,.024)
		_hoop(k,Vector3(s*.39,-.11,-.075),.091,.015,GOLD,Basis.IDENTITY,0.,TAU,15)
		_hoop(k,Vector3(s*.39,-.11,-.072),.047,.016,CREAM,Basis.IDENTITY,0.,TAU,12)
		for q in 3:
			_rod(k,Vector3(s*.045,.02,.035),Vector3(s*(.39+.2*q),.10+.20*q,.044),.009,GOLD)
	if not _sculpting: return
	_oval("Chassis",Vector3(0,-.13,-.03),Vector3(.133,.33,.13),SOOT)
	_oval("Chassis",Vector3(0,.025,.045),Vector3(.18,.21,.17),BRONZE)
	_oval("Chassis",Vector3(0,.14,.17),Vector3(.14,.13,.13),JADE)
	for i in 4: _hoop("Chassis",Vector3(0,-.17-i*.063,-.024),.118-i*.017,.014,BRONZE,Basis(Vector3.RIGHT,PI/2.),0,TAU,16)
	for side in [-1.,1.]:
		var s:float=side
		_tube("Chassis",[Vector3(s*.08,.22,.16),Vector3(s*.15,.38,.17),Vector3(s*.22,.46,.19),Vector3(s*.27,.47,.22)],[.025,.017,.014,.003],GOLD)
		_oval("Chassis",Vector3(s*.105,.165,.24),Vector3(.048,.044,.04),RED,10,5)
	_reel("Mechanism",Vector3(0,-.04,.21),.081,Basis.IDENTITY,BRONZE,false)

func _skater() -> void:
	_rotor.position=Vector3(0,.19,-.12)
	for side in [-1.,1.]:
		var s:float=side;var k:="AxleL" if s<0 else "AxleR"
		_wings.append(_joint(k,_body,Vector3(s*.325,-.22,.01)))
		if _sculpting: _reel(k,Vector3.ZERO,.30,Basis(Vector3.UP,s*PI/2.),JADE)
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
	_reel("Mechanism",Vector3.ZERO,.14,Basis(Vector3.RIGHT,-PI/2.),BRONZE,false)

func _carrier() -> void:
	_rotor.position=Vector3(0,.122,-.16)
	for i in 6:
		var s:float=-1. if i%2==0 else 1.;var j:=float(i/2);var z:=.28-j*.30;var k:="Foot%d"%i
		_wings.append(_joint(k,_body,Vector3(s*.34,-.20,z)))
		if not _sculpting:continue
		_tube(k,[Vector3.ZERO,Vector3(s*.21,.04,z*.14),Vector3(s*.34,-.08,z*.25),Vector3(s*.39,-.32,z*.44),Vector3(s*.46,-.35,z*.52)],[.07,.068,.055,.022,.005],LEATHER)
		_oval(k,Vector3(s*.28,-.04,z*.23),Vector3(.10,.071,.105),BRONZE,10,5)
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
		_tube("Chassis",[Vector3(s*.205,.06,.338),Vector3(s*.22,.08,.249),Vector3(s*.23,.105,.19)],[.013,.017,.007],GOLD)
		_tube("Chassis",[Vector3(s*.12,-.11,.45),Vector3(s*.22,-.145,.53),Vector3(s*.25,-.10,.63),Vector3(s*.19,-.07,.69)],[.046,.050,.033,.004],CREAM)
	_reel("Mechanism",Vector3.ZERO,.125,Basis(Vector3.RIGHT,-PI/2.),BRONZE,false)

func _dead_channel() -> void:
	# Unequal brass horns, a massive radio-speaker breastplate, a counterweighted
	# pair of manipulator arms, and a rotating broadcast wheel behind the neck.
	for side in [-1.,1.]:
		var s:float=side;var k:="YokeL" if s<0 else "YokeR"
		_wings.append(_joint(k,_body,Vector3(s*.49,.24,.02)))
		if not _sculpting:continue
		_oval(k,Vector3(s*.135,.055,-.028),Vector3(.25,.216,.234),RED)
		_reel(k,Vector3(s*.223,.064,.223),.15,Basis(Vector3.UP,s*.42),BRONZE,false)
		_tube(k,[Vector3(s*.11,-.025,0),Vector3(s*.23,-.19,.055),Vector3(s*.29,-.38,.12),Vector3(s*.38,-.53,.21)],[.13,.126,.089,.066],IRON,12)
		_tube(k,[Vector3(s*.30,-.30,.11),Vector3(s*.45,-.325,.17),Vector3(s*.49,-.46,.21),Vector3(s*.40,-.54,.23)],[.092,.09,.085,.068],RED,12)
		_hoop(k,Vector3(s*.32,-.32,.205),.083,.02,GOLD)
		for j in 3:
			var offset:float=float(j-1)*.069
			_tube(k,[Vector3(s*(.385+offset),-.49,.22),Vector3(s*(.43+offset),-.65,.26),Vector3(s*(.39+offset),-.74,.33),Vector3(s*(.32+offset),-.76,.35)],[.047,.041,.025,.003],GOLD,7)
	if not _sculpting:
		_rotor.position=Vector3(0,.40,-.25)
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
		for j in 4:
			var y:=.37-j*.186
			_oval("Chassis",Vector3(s*(.37-j*.021),y,.36),Vector3(.018,.018,.012),CREAM,9,4)
	_oval("Chassis",Vector3(0,-.15,.35),Vector3(.245,.27,.15),BRONZE,22,9)
	# A ribbed loudspeaker diaphragm slopes into a central voice-coil.
	for j in 5:
		var rad:=.215-j*.032
		_hoop("Chassis",Vector3(0,-.15,.457+j*.006),rad,.017 if j==0 else .010,GOLD if j==0 else IRON,Basis.IDENTITY,0.,TAU,26)
	_oval("Chassis",Vector3(0,-.15,.465),Vector3(.073,.073,.07),SOOT)
	_oval("Chassis",Vector3(0,.28,.285),Vector3(.267,.233,.282),BRONZE,21,8)
	_oval("Chassis",Vector3(0,.245,.475),Vector3(.189,.118,.107),IRON)
	for side in [-1.,1.]:
		var s:float=side
		_tube("Chassis",[Vector3(s*.015,.32,.55),Vector3(s*.12,.355,.50),Vector3(s*.228,.393,.394)],[.039,.042,.023],CREAM,8)
	_rotor.position=Vector3(0,.40,-.25)
	_hoop("Mechanism",Vector3.ZERO,.646,.036,IRON,Basis.IDENTITY,0,TAU,44)
	_hoop("Mechanism",Vector3(0,0,.015),.599,.021,GOLD,Basis.IDENTITY,0,TAU,40)
	for i in 9:
		var a:=i*TAU/9;var n:=Vector3(cos(a),sin(a),0);var t:=Vector3(-sin(a),cos(a),0)
		_tube("Mechanism",[n*.31,n*.47+t*.073,n*.604+t*.030],[.013,.028,.013],BRONZE)
		_tube("Mechanism",[n*.60,n*.674,n*.72+t*.04],[.030,.023,.003],CREAM)
	_reel("Mechanism",Vector3.ZERO,.27,Basis.IDENTITY,BRONZE)

func _sentinel() -> void:
	_rotor.position=Vector3(0,.17,.114)
	if not _sculpting:return
	# Hanging marine chronometer in a brass fork. Separate dial wheel carries
	# the pointer so anticipation stays readable even with its lens unlit.
	_oval("Chassis",Vector3(0,.16,-.048),Vector3(.424,.409,.222),VIOLET,22,10)
	_oval("Chassis",Vector3(0,.163,.105),Vector3(.368,.348,.088),SOOT,20,7)
	_hoop("Chassis",Vector3(0,.17,.148),.378,.036,GOLD,Basis.IDENTITY,0,TAU,32)
	_hoop("Chassis",Vector3(0,.17,.172),.305,.010,PEWTER,Basis.IDENTITY,0,TAU,32)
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
	_tube("Chassis",[Vector3(0,-.31,.014),Vector3(0,-.51,.03),Vector3(0,-.64,.03)],[.040,.028,.016],GOLD)
	_oval("Chassis",Vector3(0,-.65,.03),Vector3(.068,.086,.065),BRONZE)
	_hoop("Chassis",Vector3(0,.64,-.04),.075,.018,GOLD,Basis.IDENTITY,0,TAU,16)

func _ribbon() -> void:
	var last:Node3D=_body
	for i in 6:
		var k:="Vertebra%d"%i;var r:=1.-float(i)*.105
		var n:=_joint(k,last,Vector3(0,-.015,-.19) if i else Vector3(0,-.012,-.13))
		last=n;_wings.append(n)
		if not _sculpting: continue
		_loft(k,Vector3.ZERO,[Vector4(-.22,.014,.075*r,.065*r),Vector4(-.15,.01,.117*r,.108*r),Vector4(-.033,.004,.165*r,.127*r),Vector4(.018,.002,.134*r,.103*r)],JADE if i%2==0 else MOSS,14)
		_hoop(k,Vector3(0,.008,-.019),.123*r,.012*r,GOLD,Basis.IDENTITY,0,TAU,16)
		for sgn in [-1.,1.]:
			var s:float=sgn
			_foil(k,PackedVector2Array([Vector2(s*.085*r,.025*r),Vector2(s*.20*r,.10*r),Vector2(s*.245*r,.12*r),Vector2(s*.18*r,-.015*r),Vector2(s*.10*r,-.045*r)]),-.097,.010,BRONZE,.015)
		if i==5:
			for sgn in [-1.,1.]:
				var s:float=sgn
				_tube(k,[Vector3(s*.028,0,-.14),Vector3(s*.11,.05,-.27),Vector3(s*.16,.08,-.37),Vector3(s*.21,.10,-.44)],[.057,.071,.049,.004],JADE,9)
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

func _animate(dt: float) -> void:
	var warn:=_mode==Move.WARN;var dive:=_mode==Move.DIVE;var t:=_phase
	var wave:=sin(t*3.8);var charge:=1. if warn else 0.
	_body.position.y=float([1.10,.74,1.03,1.43,1.28,.88][kind])+wave*float([.078,.025,.035,.052,.063,.070][kind])
	_body.rotation.x=lerpf(_body.rotation.x,-.23 if dive else (sin(t*15.)*.034 if warn else 0.),minf(1.,dt*12.))
	_body.rotation.z=_impact*1.15
	_lens.scale=_lens_size*((1.28+.20*sin(t*17.) if warn else 1.0+.035*wave)+_impact*1.6)
	_lens.material_override=_warning_mat if warn else _glow
	_reel_angle=fmod(_reel_angle+dt*(3.2 if warn else .61),TAU)
	match kind:
		0:
			for i in _wings.size():
				var s:float=-1. if i==0 else 1.
				_wings[i].rotation.y=s*(sin(t*(15. if warn else 8.5))*.46+(.27 if dive else 0.))
				_wings[i].rotation.z=s*(.08*sin(t*7.)+.14*charge)
			_rotor.rotation.z=_reel_angle
		1:
			for i in _wings.size():_wings[i].rotation.x=fmod(-_reel_angle*4.,TAU)
			_body.rotation.z+=sin(t*2.4)*.07
			_rotor.rotation.y=_reel_angle
		2:
			for i in _wings.size():
				var f:=sin(t*(8. if warn else 4.2)+PI*float((i+i/2)%2))
				_wings[i].rotation.z=(1. if i%2 else -1.)*(.10*f-.13*charge)
				_wings[i].rotation.y=.12*cos(t*4.2+PI*float(i%2))
			_rotor.rotation.y=_reel_angle
		3:
			for i in _wings.size():
				var s:float=-1. if i==0 else 1.
				_wings[i].rotation.z=s*(.065*sin(t*2.1+float(i))+.33*charge)
				_wings[i].rotation.x=-.49*charge+sin(t*2.7+float(i))*.055
			_rotor.rotation.z=_reel_angle*.48
		4:
			_rotor.rotation.z=sin(t*1.7)*.82 if not warn else -1.05+sin(t*16.)*.14
			_body.rotation.z+=sin(t*2.)*.066
		5:
			for i in _wings.size():
				_wings[i].rotation.y=sin(t*(7.4 if dive else 3.9)-i*.67)*(.23 if warn else .17)
				_wings[i].rotation.x=.057*cos(t*3.-i*.48)
