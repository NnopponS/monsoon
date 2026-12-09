extends Node3D
## Civilian figures are visual only. The expedition owns dialogue and
## discovery rules; this rig never adds bodies to the walking/collision layer.

const POSITIONS := {"yaem":Vector3(90.2,0.,-88.35),"rit":Vector3(-89.3,0.,87.1),"fon":Vector3(102.,0.,90.4)}
const TITLES := {"yaem":["Teacher Yaem","ครูแย้ม"],"rit":["Uncle Rit","ลุงฤทธิ์"],"fon":["Fon","ฝน"]}
const EXTRA_TITLES := {
	"somphon":["Somphon","สมพร"],"kla":["Kla","กล้า"],"sek":["Sek","เสก"],"chuen":["Chuen","ชวน"],
	"kwan":["Uncle Kwan","ลุงขวัญ"],"preecha":["Preecha","ปรีชา"],"pheng":["Phor Khru Pheng","พ่อครูเพ็ง"],
	"nop":["Nop","นพ"],"phanom":["Phanom","พนม"],"det":["Sia Det","เสี่ยเดช"],"chuap":["Village Head Chuap","ผู้ใหญ่จวบ"],
	"driver":["Bus Driver","คนขับรถ"],"child":["Child","เด็ก"],"child_voice":["Child Voice","เสียงเด็ก"],
	"paeng":["Paeng","แป้ง"],"tawi":["Tawi","ทวี"]
}
const ORDER := ["yaem","rit","fon"]
const YAW := {"yaem":-.88,"rit":1.82,"fon":-1.14}
const SKIN := .14
const WOVEN := .37
const METAL := .62
const HARD := .83
const LEATHER := .49
const HAIR := .24
const INK := Color("#292c32")
const COPPER := Color("#ac7853")
const BRASS := Color("#c6a26e")
const PAPER := Color("#e5d5ac")
const EYE := Color("#e5cfae")
const PROFILE := {
	"yaem":{"skin":Color("#ab7c60"),"hair":Color("#6e6965"),"cloth":Color("#3e6f69"),"trim":Color("#7e9c83"),"lower":Color("#3a4356"),"shoes":Color("#55473d"),"width":.93,"height":.95},
	"rit":{"skin":Color("#a06a48"),"hair":Color("#655b50"),"cloth":Color("#a48250"),"trim":Color("#6f785a"),"lower":Color("#4e5354"),"shoes":Color("#343637"),"width":1.14,"height":1.04},
	"fon":{"skin":Color("#bf8c69"),"hair":Color("#34343a"),"cloth":Color("#ad6953"),"trim":Color("#d8ab82"),"lower":Color("#566a71"),"shoes":Color("#574d48"),"width":.94,"height":1.03}
}
const PAINT_CODE := """
shader_type spatial;
render_mode cull_disabled;
uniform sampler2D swatch : repeat_enable, filter_linear_mipmap;
void fragment() {
	vec3 strand = texture(swatch, UV).rgb;
	float region = COLOR.a;
	float tone = 1.0;
	float rough = 0.76;
	float metal = 0.0;
	if (region > 0.31 && region < 0.44) {
		rough = 0.86;
		tone = mix(0.89, 1.03, strand.r);
	} else if (region > 0.44 && region < 0.55) {
		rough = .75;
		tone = mix(.86, 1.02, strand.g);
	} else if (region > 0.55 && region < 0.72) {
		rough = .46;
		metal = .45;
		tone = mix(.83, 1.05, strand.b);
	} else if (region > 0.72) {
		rough = 0.57;
	}
	ALBEDO = COLOR.rgb * tone;
	ROUGHNESS = rough;
	METALLIC = metal;
	SPECULAR = .31;
}
"""

static var _paint: ShaderMaterial
static var _atlas: Dictionary={}
var _actors: Dictionary={}
var _poses: Dictionary={}
var _fon_enabled:=false
var _phase:=0.0
var _reduce_motion:=false
var _build_id:=""
var _build_bones:Dictionary={}
var _verts:=PackedVector3Array()
var _normals:=PackedVector3Array()
var _colors:=PackedColorArray()
var _uv:=PackedVector2Array()
var _indices:=PackedInt32Array()
var _weights:=PackedFloat32Array()
var _bindings:=PackedInt32Array()

func display_name(id:String,language:String) -> String:
	var names:Dictionary=TITLES if TITLES.has(id) else EXTRA_TITLES
	return String(names.get(id,["",""])[1 if language=="th" else 0])

func _profile_for(id:String) -> Dictionary:
	if PROFILE.has(id): return PROFILE[id]
	var h:=absi(hash(id))
	var hue:=fposmod(float(h%997)/997.0,1.0)
	var childlike:=id in ["child","child_voice","kla","paeng","tawi"]
	return {
		"skin":Color.from_hsv(.065+hue*.035,.32+.08*float((h>>3)%3),.58+.14*float((h>>5)%4)/3.0),
		"hair":Color.from_hsv(.06+hue*.05,.28+.22*float((h>>7)%4)/3.0,.12+.16*float((h>>9)%4)/3.0),
		"cloth":Color.from_hsv(hue,.34+.18*float((h>>11)%4)/3.0,.34+.18*float((h>>13)%4)/3.0),
		"trim":Color.from_hsv(fposmod(hue+.13,1.0),.30,.58),
		"lower":Color.from_hsv(fposmod(hue+.55,1.0),.24+.14*float((h>>15)%3)/2.0,.24+.12*float((h>>17)%3)/2.0),
		"shoes":Color("#3e3934"),
		"width":.88+.16*float((h>>19)%5)/4.0,
		"height":(.78+.08*float((h>>21)%3)/2.0) if childlike else (.93+.12*float((h>>21)%5)/4.0)
	}

func ensure_actor(id:String) -> Node3D:
	if _actors.has(id): return _actors[id]
	if not (TITLES.has(id) or EXTRA_TITLES.has(id)): return null
	_assemble(id)
	return _actors.get(id)

func actor(id:String) -> Node3D:
	return _actors.get(id)

func build() -> void:
	if not _actors.is_empty(): return
	if _paint==null:
		var shader:=Shader.new();shader.code=PAINT_CODE
		_paint=ShaderMaterial.new();_paint.shader=shader
		_paint.set_shader_parameter("swatch",_fabric())
	for id:String in ORDER: _assemble(id)
	set_fon_visible(_fon_enabled)
	if OS.has_feature("web"):
		var view:=JavaScriptBridge.get_interface("window")
		if view!=null: _reduce_motion=bool(view.matchMedia("(prefers-reduced-motion: reduce)").matches)

func set_fon_visible(shown:bool) -> void:
	_fon_enabled=shown
	if is_instance_valid(actor("fon")): actor("fon").visible=shown

func greet(id:String,toward_world:Vector3) -> void:
	var subject:=actor(id)
	if not is_instance_valid(subject) or not subject.visible or not toward_world.is_finite(): return
	var ahead:=subject.to_local(toward_world)
	_poses[id].gaze=clampf(atan2(ahead.x,maxf(.30,ahead.z)),-.55,.55)
	_poses[id].greet=1.65

func _fabric()->ImageTexture:
	const PERIOD:=96
	var src:=Image.create(PERIOD,PERIOD,false,Image.FORMAT_RGB8)
	for row in PERIOD:
		for col in PERIOD:
			var x:=float(col)*TAU/PERIOD;var y:=float(row)*TAU/PERIOD
			var over:=posmod(int(float(col)*.5)+int(float(row)*.5),2)==0
			var warp:=.5+.5*sin(x*24.0);var weft:=.5+.5*cos(y*24.0)
			var weave:=.46+.51*(warp if over else weft)
			var grain:=.79+.16*sin(x)*sin(y*2.0-x)
			var brushed:=.78+.18*sin(y*23.0+.33*sin(x*3.0))
			src.set_pixel(col,row,Color(weave,grain,brushed))
	src.generate_mipmaps()
	return ImageTexture.create_from_image(src)

func _make_bone(arm:Skeleton3D,key:String,parent:String,at:Vector3,positions:Dictionary) -> void:
	var i:=arm.get_bone_count()
	arm.add_bone(key)
	var p:Vector3=positions.get(parent,Vector3.ZERO)
	if not parent.is_empty(): arm.set_bone_parent(i,int(_build_bones[parent]))
	positions[key]=at
	arm.set_bone_rest(i,Transform3D(Basis.IDENTITY,at-p))
	arm.set_bone_pose_position(i,at-p)
	_build_bones[key]=i

func _assemble(id:String) -> void:
	var person:=Node3D.new()
	person.name=id.capitalize();person.position=POSITIONS.get(id,Vector3.ZERO);person.rotation.y=float(YAW.get(id,0.0))
	add_child(person)
	_actors[id]=person
	var fit:Dictionary=_profile_for(id)
	person.scale=Vector3(float(fit.width),float(fit.height),1.)
	var bones:=Skeleton3D.new();bones.name="VillageArmature";person.add_child(bones)
	_build_id=id;_build_bones={}
	var at:Dictionary={}
	var pin:Dictionary=_pose_pins(id)
	_make_bone(bones,"Hips","",Vector3(0,.89,0),at)
	for side:String in ["L","R"]:
		var sx:float=-1.0 if side=="L" else 1.0
		_make_bone(bones,"Thigh"+side,"Hips",Vector3(sx*.087,.84,.002),at)
		_make_bone(bones,"Knee"+side,"Thigh"+side,Vector3(sx*.092,.48,.006),at)
		_make_bone(bones,"Ankle"+side,"Knee"+side,Vector3(sx*.096,.13,.018),at)
	_make_bone(bones,"Chest","Hips",Vector3(0,1.2,0),at)
	_make_bone(bones,"Head","Chest",Vector3(0,1.434,.006),at)
	for side:String in ["L","R"]:
		_make_bone(bones,"Shoulder"+side,"Chest",pin["Shoulder"+side],at)
		_make_bone(bones,"Elbow"+side,"Shoulder"+side,pin["Elbow"+side],at)
		_make_bone(bones,"Hand"+side,"Elbow"+side,pin["Hand"+side],at)
	_make_bone(bones,"EyeL","Head",Vector3(-.046,1.543,.117),at)
	_make_bone(bones,"EyeR","Head",Vector3(.046,1.543,.117),at)
	if id=="fon" or EXTRA_TITLES.has(id): _make_bone(bones,"Ponytail","Head",Vector3(0,1.577,-.109),at)
	if not _atlas.has(id):
		_clear_vertices()
		_figure(id,fit,pin)
		var hull:=_bake()
		var skin:=Skin.new()
		for i in bones.get_bone_count():
			skin.add_bind(i,bones.get_bone_global_rest(i).affine_inverse())
		_atlas[id]={"mesh":hull,"skin":skin}
		_clear_vertices()
	var model:=MeshInstance3D.new()
	model.name="HandmadeFigure"
	model.mesh=_atlas[id].mesh
	model.skin=_atlas[id].skin
	model.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	person.add_child(model)
	model.skeleton=model.get_path_to(bones)
	model.custom_aabb=model.mesh.get_aabb().grow(.3)
	_poses[id]={"bones":bones,"ids":_build_bones.duplicate(),"gaze":0.0,"greet":0.0,"seed":(float(ORDER.find(id))*1.91) if ORDER.has(id) else float(absi(hash(id))%23)*.37+5.0}
	_animate(id,0.0,true)

func _pose_pins(id:String)->Dictionary:
	match id:
		"yaem":return {"ShoulderL":Vector3(-.192,1.288,.005),"ElbowL":Vector3(-.232,1.091,.078),"HandL":Vector3(-.145,1.046,.262),"ShoulderR":Vector3(.192,1.288,.005),"ElbowR":Vector3(.242,1.081,.027),"HandR":Vector3(.246,.901,.097)}
		"rit":return {"ShoulderL":Vector3(-.205,1.282,.006),"ElbowL":Vector3(-.261,1.046,.003),"HandL":Vector3(-.17,1.016,.245),"ShoulderR":Vector3(.205,1.282,.006),"ElbowR":Vector3(.261,1.074,.017),"HandR":Vector3(.280,.888,.052)}
		_:return {"ShoulderL":Vector3(-.181,1.295,.009),"ElbowL":Vector3(-.236,1.122,.080),"HandL":Vector3(-.073,1.123,.294),"ShoulderR":Vector3(.182,1.294,.009),"ElbowR":Vector3(.229,1.117,.082),"HandR":Vector3(.082,1.134,.285)}

func _clear_vertices() -> void:
	_verts.clear();_normals.clear();_colors.clear();_uv.clear();_indices.clear();_weights.clear();_bindings.clear()

func _v(p:Vector3,n:Vector3,c:Color,matter:float,bone:String,uv_at:=Vector2.INF,soft:=0.0) -> int:
	var i:=_verts.size()
	var dye:=c
	var target:=bone
	if bone=="LegL" or bone=="LegR":
		var side:=bone.substr(3,1)
		if p.y<.145: target="Ankle"+side
		elif p.y<.515: target="Knee"+side
		else: target="Thigh"+side
	var fallback:="Hips"
	if target.begins_with("Knee"): fallback="Thigh"+target.substr(4,1)
	elif target.begins_with("Ankle"): fallback="Knee"+target.substr(5,1)
	_verts.append(p);_normals.append(n);_colors.append(Color(dye.r,dye.g,dye.b,matter))
	_uv.append(Vector2(p.x+p.z*.37,p.y+p.z*.24)*1.85 if not uv_at.is_finite() else uv_at)
	_bindings.append(int(_build_bones[target]));_bindings.append(int(_build_bones[fallback]));_bindings.append(0);_bindings.append(0)
	_weights.append(1.0-soft);_weights.append(soft);_weights.append(0.0);_weights.append(0.0)
	return i

func _quad(a:int,b:int,c:int,d:int) -> void:
	_indices.append_array([a,c,b,a,d,c])

func _bake() -> ArrayMesh:
	var bundle:=[];bundle.resize(Mesh.ARRAY_MAX)
	bundle[Mesh.ARRAY_VERTEX]=_verts;bundle[Mesh.ARRAY_NORMAL]=_normals;bundle[Mesh.ARRAY_COLOR]=_colors
	bundle[Mesh.ARRAY_INDEX]=_indices;bundle[Mesh.ARRAY_TEX_UV]=_uv
	bundle[Mesh.ARRAY_BONES]=_bindings;bundle[Mesh.ARRAY_WEIGHTS]=_weights
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,bundle)
	mesh.surface_set_material(0,_paint)
	return mesh

# A repeating silhouette of pressed folds, not a faceted stack of cylinders.
# Rings are (y, mid-z, width radius, depth radius) counted from the foot up.
func _smooth_value(a:float,b:float,c:float,d:float,t:float) -> float:
	var t2:=t*t
	var y:=.5*(2.*b+(-a+c)*t+(2.*a-5.*b+4.*c-d)*t2+(-a+3.*b-3.*c+d)*t2*t)
	return clampf(y,minf(b,c)-.004,maxf(b,c)+.004)

func _sew_rings(raw:Array) -> Array:
	var out:Array=[]
	for j in range(raw.size()-1):
		var a:Vector4=raw[maxi(0,j-1)];var b:Vector4=raw[j]
		var c:Vector4=raw[j+1];var d:Vector4=raw[mini(j+2,raw.size()-1)]
		var n:=clampi(ceili(absf(c.x-b.x)/.027),2,4)
		for row in n:
			var t:=float(row)/n
			out.append(Vector4(lerpf(b.x,c.x,t),_smooth_value(a.y,b.y,c.y,d.y,t),maxf(.001,_smooth_value(a.z,b.z,c.z,d.z,t)),maxf(.001,_smooth_value(a.w,b.w,c.w,d.w,t))))
	out.append(raw.back());return out

func _lathe(x:float,rings:Array,c:Color,region:float,bone:String,radial:=24,fold:=0.0,blend:=false) -> void:
	if radial>=31 and rings.size()>=6: rings=_sew_rings(rings)
	var k:=_verts.size()
	for ri in rings.size():
		var r:Vector4=rings[ri]
		var arow:Vector4=rings[maxi(ri-1,0)];var brow:Vector4=rings[mini(ri+1,rings.size()-1)]
		for j in radial:
			var i:=TAU*float(j)/radial
			var co:=cos(i);var si:=sin(i)
			var drape:=1.+fold*sin(6.*i+r.x*4.)+fold*.53*sin(10.*i-r.x*5.)
			var p:=Vector3(x+r.z*co*drape,r.x,r.y+r.w*si*drape)
			var clockwise:=Vector3(-r.z*si,0.,r.w*co)
			var along:=Vector3((brow.z-arow.z)*co,brow.x-arow.x,(brow.y-arow.y)+(brow.w-arow.w)*si)
			var n:=along.cross(clockwise).normalized()
			var weight:=clampf((1.10-r.x)*2.8,0.0,.58) if blend else 0.0
			var shade:=sin(6.*i+r.x*4.)*fold*.28+sin(i+r.x*1.71)*.018
			_v(p,n,c.lightened(shade) if shade>=0.0 else c.darkened(-shade),region,bone,Vector2(i*.41,r.x*2.15),weight)
	for ri in range(rings.size()-1):
		for j in radial:
			var i:=k+ri*radial+j;var m:=k+ri*radial+(j+1)%radial
			_quad(i,m,m+radial,i+radial)

func _oval(p:Vector3,r:Vector3,c:Color,matter:float,bone:String,lon:=20,lat:=10) -> void:
	var rows:Array=[]
	for j in range(lat+1):
		var a:float=PI*(float(j)/lat-.5)
		var b:=maxf(.002,cos(a))
		rows.append(Vector4(p.y+r.y*sin(a),p.z,r.x*b,r.z*b))
	_lathe(p.x,rows,c,matter,bone,lon)

func _strand(path:Array,radii:Array,c:Color,matter:float,bone:String,sides:=12) -> void:
	var k:=_verts.size()
	var tangent_side:=Vector3.ZERO
	for row in path.size():
		var p:Vector3=path[row]
		var t:Vector3=(Vector3(path[mini(row+1,path.size()-1)])-Vector3(path[maxi(row-1,0)])).normalized()
		var a:=tangent_side-t*tangent_side.dot(t)
		if a.length_squared()<.00001:a=t.cross(Vector3.UP if absf(t.y)<.90 else Vector3.RIGHT)
		a=a.normalized();tangent_side=a
		var b:=t.cross(a).normalized()
		for i in sides:
			var theta:=TAU*float(i)/sides
			var n:=a*cos(theta)+b*sin(theta)
			_v(p+n*float(radii[row]),n,c,matter,bone)
	for row in range(path.size()-1):
		for i in sides:
			var a:=k+row*sides+i;var b:=k+row*sides+(i+1)%sides
			_quad(a,b,b+sides,a+sides)

func _round_band(center:Vector3,radius:float,wire:float,c:Color,matter:float,bone:String,ratio:=1.0,start:=0.0,end:=TAU) -> void:
	var path:Array=[];var r:Array=[]
	for i in 25:
		var q:=lerpf(start,end,float(i)/24.)
		path.append(center+Vector3(cos(q)*radius,sin(q)*radius*ratio,0.));r.append(wire)
	_strand(path,r,c,matter,bone,6)

func _plate(center:Vector3,size:Vector3,corner:float,c:Color,matter:float,bone:String) -> void:
	var outline:Array=[]
	var half:=size*.5
	for i in 4:
		var a:=float(i)*PI*.5
		var sign_x:float=1.0 if i in [0,3] else -1.0
		var sign_y:float=1.0 if i<2 else -1.0
		var base:=Vector3(sign_x*(half.x-corner),sign_y*(half.y-corner),0)
		for j in 4:
			var u:=a+PI*.5*float(j)/3.
			outline.append(base+Vector3(cos(u)*corner,sin(u)*corner,0))
	var face:=_v(center+Vector3.BACK*half.z,Vector3.BACK,c,matter,bone)
	var back:=_v(center+Vector3.FORWARD*half.z,Vector3.FORWARD,c.darkened(.12),matter,bone)
	for i in outline.size():
		var a:Vector3=outline[i];var b:Vector3=outline[(i+1)%outline.size()]
		var fa:=_v(center+a+Vector3.BACK*half.z,Vector3.BACK,c,matter,bone)
		var fb:=_v(center+b+Vector3.BACK*half.z,Vector3.BACK,c,matter,bone)
		var ba:=_v(center+a+Vector3.FORWARD*half.z,Vector3.FORWARD,c.darkened(.12),matter,bone)
		var bb:=_v(center+b+Vector3.FORWARD*half.z,Vector3.FORWARD,c.darkened(.12),matter,bone)
		_indices.append_array([face,fb,fa,back,ba,bb])
		var n:=Vector3(b.y-a.y,a.x-b.x,0.).normalized()
		var x0:=_v(center+a+Vector3.BACK*half.z,n,c.darkened(.16),matter,bone)
		var x1:=_v(center+b+Vector3.BACK*half.z,n,c.darkened(.16),matter,bone)
		var x2:=_v(center+b+Vector3.FORWARD*half.z,n,c.darkened(.16),matter,bone)
		var x3:=_v(center+a+Vector3.FORWARD*half.z,n,c.darkened(.16),matter,bone)
		_quad(x0,x1,x2,x3)

func _figure(id:String,fit:Dictionary,pin:Dictionary) -> void:
	var skin:Color=fit.skin
	var shirt:Color=fit.cloth
	var trim:Color=fit.trim
	var pants:Color=fit.lower
	var shoes:Color=fit.shoes
	if id=="yaem":
		# Cottons drape in a large tube skirt, with a hand-painted hem strip
		# and repeated split-diamond weave borrowed from no stock pattern.
		_lathe(0.,[Vector4(.205,.019,.169,.117),Vector4(.232,.017,.184,.131),Vector4(.284,.023,.172,.125),Vector4(.377,.016,.167,.14),Vector4(.566,.007,.181,.151),Vector4(.79,.005,.176,.131),Vector4(.929,.007,.144,.119)],pants,WOVEN,"Hips",33,.069)
		_lathe(0.,[Vector4(.214,.020,.173,.123),Vector4(.237,.019,.186,.134),Vector4(.258,.022,.185,.133),Vector4(.276,.023,.177,.129)],Color("#875a5d"),WOVEN,"Hips",33,.065)
		for strip in [.229,.269]:
			for i in 13:
				var theta:=.14+i*.235
				var p:=Vector3(cos(theta)*.187,float(strip),.025+sin(theta)*.134)
				_strand([p+Vector3(0,-.013,0),p+Vector3(0,.009,0)],[.0017,.0012],PAPER,WOVEN,"Hips",5)
		for s in [-1.,1.]:
			_lathe(s*.083,[Vector4(.075,.006,.041,.045),Vector4(.13,.003,.047,.049),Vector4(.215,.018,.05,.052),Vector4(.249,.012,.049,.049)],skin,SKIN,"LegL" if s<0.0 else "LegR",18)
	else:
		var wide:float=.102 if id=="rit" else .087
		for s in [-1.,1.]:
			var x:float=s*wide
			_lathe(x,[Vector4(.076,-.003,.047,.046),Vector4(.105,-.011,.055,.052),Vector4(.155,-.012,.056,.053),Vector4(.256,.005,.058,.063),Vector4(.362,.015,.065,.068),Vector4(.495,.023,.065,.071),Vector4(.556,.019,.072,.074),Vector4(.683,.008,.078,.086),Vector4(.813,.001,.085,.100),Vector4(.881,.001,.083,.102),Vector4(.920,-.009,.061,.072)],pants,WOVEN,"LegL" if s<0.0 else "LegR",23,.080)
			_lathe(x,[Vector4(.086,-.007,.049,.049),Vector4(.109,-.011,.058,.056),Vector4(.139,-.012,.059,.057)],pants.lightened(.16),WOVEN,"LegL" if s<0.0 else "LegR",20,.067)
			_strand([Vector3(x+s*.043,.170,.035),Vector3(x+s*.053,.323,.047),Vector3(x+s*.059,.509,.049),Vector3(x+s*.074,.677,.049),Vector3(x+s*.079,.841,.066)],[.002,.003,.003,.003,.002],pants.lightened(.27),WOVEN,"LegL" if s<0.0 else "LegR",6)
		if id!="yaem":
			_lathe(0.,[Vector4(.785,.002,.131,.103),Vector4(.835,.012,.176,.119),Vector4(.884,.004,.180,.108),Vector4(.926,-.002,.152,.094)],pants,WOVEN,"Hips",29,.047)
	for s in [-1.,1.]:
		var x:float=s*(.105 if id=="rit" else .084)
		var front:=.104 if id=="rit" else .074
		_oval(Vector3(x,.030,front),Vector3(.071,.027,.125),INK,HARD,"AnkleL" if s<0.0 else "AnkleR",22,8)
		_oval(Vector3(x,.056,front),Vector3(.067,.036,.116),shoes,LEATHER,"AnkleL" if s<0.0 else "AnkleR",21,10)
		if id=="yaem":
			_oval(Vector3(x,.079,.106),Vector3(.047,.025,.074),skin,SKIN,"AnkleL" if s<0.0 else "AnkleR",17,7)
			_strand([Vector3(x-.053,.058,.138),Vector3(x-.035,.096,.139),Vector3(x,.109,.145),Vector3(x+.041,.088,.145),Vector3(x+.058,.063,.142)],[.008,.010,.010,.010,.007],shoes,LEATHER,"AnkleL" if s<0.0 else "AnkleR",9)
		else:
			for row in 3:
				var z:=.095+row*.021
				_strand([Vector3(x-.035,.086,z),Vector3(x,.095,z+.002),Vector3(x+.032,.084,z)],[.0015,.0022,.0015],shoes.lightened(.35),LEATHER,"AnkleL" if s<0.0 else "AnkleR",5)
	var chest:float=.198 if id=="rit" else .171
	_lathe(0.,[Vector4(.860,.005,.167,.121),Vector4(.884,.004,.184,.137),Vector4(.931,.008,.181,.134),Vector4(.981,.004,.160,.116),Vector4(1.038,.007,.162,.121),Vector4(1.108,.011,.178,.136),Vector4(1.175,.014,chest,.142),Vector4(1.230,.014,chest+.006,.135),Vector4(1.277,.008,chest-.004,.112),Vector4(1.318,.006,.167,.101),Vector4(1.346,.008,.118,.081),Vector4(1.373,.010,.077,.066),Vector4(1.390,.010,.062,.055)],shirt,WOVEN,"Chest",37,.062,true)
	_strand([Vector3(0,1.342,.003),Vector3(0,1.378,.006),Vector3(0,1.424,.010),Vector3(0,1.458,.009)],[.057,.057,.052,.057],skin,SKIN,"Head",22)
	var placket:float=.155
	_lathe(0.,[Vector4(.868,.006,.173,.129),Vector4(.880,.006,.184,.140),Vector4(.895,.009,.187,.144),Vector4(.905,.010,.181,.137)],shirt.darkened(.08),WOVEN,"Chest",31,.052,true)
	_lathe(0.,[Vector4(1.359,.010,.084,.067),Vector4(1.381,.011,.067,.060),Vector4(1.401,.013,.061,.056),Vector4(1.409,.012,.057,.054)],shirt.darkened(.15),WOVEN,"Chest",27,.012)
	# Worn placket piping, folded collar and stitched buttons. These house
	# curves, hardware or weave depending on the resident.
	_strand([Vector3(-.006,1.004,.135),Vector3(-.007,1.081,.153),Vector3(-.007,1.171,placket),Vector3(-.020,1.248,.148),Vector3(-.019,1.322,.097)],[.003,.005,.005,.005,.002],trim,WOVEN,"Chest",9)
	for s in [-1.,1.]:
		if id=="fon":
			_strand([Vector3(s*.061,1.351,.051),Vector3(s*.086,1.328,.080),Vector3(s*.068,1.269,.109),Vector3(s*.023,1.213,.164)],[.015,.019,.013,.003],trim,WOVEN,"Chest",11)
		else:
			_strand([Vector3(s*.058,1.352,.047),Vector3(s*.085,1.326,.082),Vector3(s*.098,1.290,.112),Vector3(s*.064,1.251,.136),Vector3(s*.022,1.290,.107)],[.012,.016,.013,.009,.003],shirt.lightened(.21),WOVEN,"Chest",10)
	for i in 5:
		var y:=.976+i*.071
		var front:float=.128+sin(float(i)*.61)*.024
		_oval(Vector3(.005,y,front+.004),Vector3(.009,.010,.004),BRASS.darkened(.13) if id=="rit" else PAPER,WOVEN,"Chest",12,5)
	if id=="rit":
		# A broad woven work shirt with a visibly bound flap and a rolled
		# handkerchief at the waist instead of a duplicate adventurer harness.
		for i in 6:
			var y:=.951+i*.062
			var z:float=.114+sin(float(i)*.55)*.043
			_strand([Vector3(-.155,y,z-.056),Vector3(-.092,y,z-.005),Vector3(-.038,y,z),Vector3(.043,y,z),Vector3(.102,y,z-.018),Vector3(.159,y,z-.065)],[.0015,.0024,.0024,.0023,.0021,.0014],trim.darkened(.17),WOVEN,"Chest",6)
		_plate(Vector3(.103,1.192,.13),Vector3(.076,.063,.016),.009,shirt.lightened(.11),WOVEN,"Chest")
		_strand([Vector3(.150,.906,.080),Vector3(.166,.833,.070),Vector3(.160,.758,.068),Vector3(.140,.692,.059)],[.025,.033,.028,.020],Color("#c2b187"),WOVEN,"Hips",13)
	elif id=="fon":
		# The camera strap drapes continuously from shoulder to opposite
		# ribs, with bright whip stitching along its real fabric edge.
		for dx in [0.0,.019]:
			var line:Array=[Vector3(-.122+dx,1.343,.055),Vector3(-.089+dx,1.300,.106),Vector3(-.055+dx,1.264,.137),Vector3(-.017+dx,1.217,.160),Vector3(.025+dx,1.165,.159),Vector3(.078+dx,1.115,.137),Vector3(.117+dx,1.050,.106)]
			_strand(line,[.008,.010,.011,.010,.010,.009,.005],Color("#574646") if dx==0. else Color("#be9774"),LEATHER,"Chest",8)
	else:
		# Small cloth front tucks and the outline of an old embroidered
		# school pocket, placed above the held folio rather than floating.
		for j in 3:
			var x:=.087+j*.019
			_strand([Vector3(x,1.32,.082),Vector3(x,1.296,.115),Vector3(x,1.250,.138)],[.0017,.0036,.0013],trim.lightened(.09),WOVEN,"Chest",6)
	for lk:String in ["L","R"]:
		_arm(lk,id,skin,shirt,trim,pin)
	_face(id,skin,fit.hair)
	match id:
		"yaem": _folio(pin.HandL)
		"rit": _tester(pin.HandL)
		"fon": _camera(pin.HandR)

func _arm(side:String,id:String,skin:Color,shirt:Color,trim:Color,pin:Dictionary) -> void:
	var shoulder:Vector3=pin["Shoulder"+side]
	var elbow:Vector3=pin["Elbow"+side]
	var hand:Vector3=pin["Hand"+side]
	var edge:=shoulder.lerp(elbow,.63 if id=="yaem" else .89)
	var sz:float=1.07 if id=="rit" else .91
	var s:=1.0 if side=="R" else -1.0
	var u:=shoulder.lerp(elbow,.28)
	var cap_at:=shoulder+Vector3(-s*.014,-.020,.003)
	_oval(cap_at,Vector3(.075,.076,.074)*sz,shirt,WOVEN,"Shoulder"+side,28,12)
	_strand([shoulder+Vector3(-s*.033,.017,-.007),shoulder.lerp(u,.45),u,shoulder.lerp(edge,.74),edge],[.035*sz,.063*sz,.072*sz,.061*sz,.052*sz],shirt,WOVEN,"Shoulder"+side,23)
	var hem_vec:Vector3=(elbow-shoulder).normalized()*.018
	_strand([edge-hem_vec,edge,edge+hem_vec],[.052*sz,.053*sz,.047*sz],trim,WOVEN,"Shoulder"+side,16)
	_strand([edge+hem_vec,edge.lerp(elbow,.77),elbow],[.048*sz,.042*sz,.041*sz],skin,SKIN,"Shoulder"+side,17)
	_oval(elbow,Vector3(.040,.040,.042)*sz,skin,SKIN,"Elbow"+side,18,8)
	_strand([elbow,elbow.lerp(hand,.25),elbow.lerp(hand,.63),hand],[.043*sz,.046*sz,.036*sz,.025*sz],skin,SKIN,"Elbow"+side,18)
	var clenched:bool=side=="L" or id=="fon"
	var tip:Vector3=hand+Vector3(-s*.009,-.018,.029 if clenched else .011)
	_oval(tip,Vector3(.031,.040,.029),skin,SKIN,"Hand"+side,19,9)
	for i in 4:
		var x:=.015-i*.009
		var from:=tip+Vector3(x,-.018,.005)
		var y:float=-.033-absf(1.25-i)*.002
		var end:=from+Vector3(-s*.003,y*.68,.020 if clenched else .006)
		_strand([from,from.lerp(end,.55)+Vector3.BACK*.003,end],[.0077,.0073,.0041],skin.lightened(.055),SKIN,"Hand"+side,9)
	_strand([tip+Vector3(s*.020,.007,.002),tip+Vector3(s*.029,-.006,.014),tip+Vector3(s*.025,-.014,.020)],[.010,.009,.005],skin,SKIN,"Hand"+side,9)

func _face(id:String,skin:Color,hair:Color) -> void:
	var wide:float=.117 if id=="rit" else (.110 if id=="yaem" else .106)
	_lathe(0.,[Vector4(1.415,.035,.020,.027),Vector4(1.439,.031,.056,.058),Vector4(1.465,.026,.079,.081),Vector4(1.489,.018,wide*.89,.100),Vector4(1.519,.015,wide,.113),Vector4(1.548,.012,wide,.116),Vector4(1.578,.008,wide*.98,.112),Vector4(1.606,-.001,wide*.95,.106),Vector4(1.636,-.018,wide*.72,.088),Vector4(1.660,-.017,.041,.058),Vector4(1.669,-.017,.004,.008)],skin,SKIN,"Head",42)
	for s in [-1.,1.]:
		_oval(Vector3(s*wide*.97,1.534,-.003),Vector3(.020,.032,.023),skin.darkened(.04),SKIN,"Head",19,9)
		_oval(Vector3(s*wide*1.078,1.534,.008),Vector3(.008,.019,.009),skin.darkened(.24),SKIN,"Head",14,6)
		var x:float=s*.046
		var eye_y:=1.548 if id=="fon" else 1.541
		var k:="EyeL" if s<0. else "EyeR"
		_oval(Vector3(x,eye_y,.129),Vector3(.024,.010,.006),EYE,SKIN,k,19,8)
		_oval(Vector3(x-s*.004,eye_y,.135),Vector3(.0085,.0088,.0035),Color("#392c29"),HARD,k,16,7)
		_oval(Vector3(x+s*.003,eye_y+.002,.1385),Vector3(.0024,.0028,.0011),PAPER,HARD,k,9,4)
		_strand([Vector3(x-.025,eye_y+.001,.129),Vector3(x-.017,eye_y+.008,.135),Vector3(x,eye_y+.010,.137),Vector3(x+.016,eye_y+.007,.134),Vector3(x+.024,eye_y+.001,.130)],[.0017,.0025,.0030,.0023,.0011],skin.darkened(.53),SKIN,"Head",7)
		var brow_y:=1.570 if id=="fon" else 1.568
		_strand([Vector3(x-.025,brow_y-.002,.122),Vector3(x-.013,brow_y+.005,.132),Vector3(x+.007,brow_y+.004,.131),Vector3(x+.024,brow_y-.004,.119)],[.0018,.0047,.0043,.0015],hair.darkened(.21),HAIR,"Head",9)
		if id!="fon":
			# Fine laugh lines and lower-lid contours; keep soft flesh instead
			# of putting full-strength drawn lines over everybody's face.
			_strand([Vector3(s*.069,eye_y-.002,.124),Vector3(s*.081,eye_y-.008,.116),Vector3(s*.085,eye_y-.014,.112)],[.0009,.0016,.0008],skin.darkened(.19),SKIN,"Head",6)
			_strand([Vector3(s*.029,eye_y-.014,.126),Vector3(s*.043,eye_y-.019,.128),Vector3(s*.061,eye_y-.015,.123)],[.0011,.0020,.0010],skin.darkened(.15),SKIN,"Head",7)
			_strand([Vector3(s*.025,1.507,.130),Vector3(s*.037,1.489,.125),Vector3(s*.045,1.473,.111)],[.001,.0022,.0010],skin.darkened(.18),SKIN,"Head",6)
	var nose:float=.153 if id=="rit" else .146
	_strand([Vector3(0,1.562,.123),Vector3(0,1.543,.133),Vector3(0,1.525,nose-.006),Vector3(0,1.506,nose),Vector3(0,1.495,nose-.007)],[.009,.009,.012,.016,.007],skin.lightened(.055),SKIN,"Head",22)
	for s in [-1.,1.]:
		_oval(Vector3(s*.014,1.502,nose-.010),Vector3(.010,.007,.011),skin.darkened(.045),SKIN,"Head",16,7)
		_oval(Vector3(s*.011,1.498,nose-.002),Vector3(.0040,.0028,.0021),skin.darkened(.29),SKIN,"Head",10,5)
	# Parted lips above the softly rounded chin, with an individualized shape.
	var mouth_y:float=1.470 if id=="yaem" else (1.469 if id=="rit" else 1.473)
	_strand([Vector3(-.030,mouth_y,.109),Vector3(-.016,mouth_y+.004,.120),Vector3(0.,mouth_y+.002,.122),Vector3(.017,mouth_y+.002,.120),Vector3(.030,mouth_y-.001,.108)],[.0014,.0035,.0038,.003,.0011],skin.darkened(.27),SKIN,"Head",10)
	_strand([Vector3(-.020,mouth_y-.004,.116),Vector3(0,mouth_y-.008,.123),Vector3(.019,mouth_y-.004,.116)],[.0014,.0042,.0013],skin.lightened(.085),SKIN,"Head",10)
	_oval(Vector3(0,1.613,-.032),Vector3(wide*1.035,.083,.099),hair,HAIR,"Head",32,12)
	for s in [-1.,1.]:
		_strand([Vector3(s*.089,1.625,.039),Vector3(s*.104,1.607,.043),Vector3(s*.106,1.581,.034),Vector3(s*.101,1.560,.019)],[.011,.013,.011,.003],hair.lightened(.08),HAIR,"Head",10)
	match id:
		"yaem":
			_oval(Vector3(0,1.558,-.129),Vector3(.063,.051,.060),hair.darkened(.17),HAIR,"Head",28,12)
			for i in range(-3,4):
				var x:=i*.024
				_strand([Vector3(x,1.642,.047),Vector3(x*.86,1.677,-.024),Vector3(x*.65,1.647,-.089)],[.0023,.0024,.0015],hair.lightened(.17),HAIR,"Head",7)
			for sg in [-1.,1.]:
				var x:float=sg*.047
				_round_band(Vector3(x,1.542,.140),.031,.0024,BRASS,METAL,"Head",.71)
				_strand([Vector3(x+sg*.028,1.544,.14),Vector3(x+sg*.052,1.547,.079),Vector3(sg*.114,1.546,.012)],[.0027,.0024,.0015],BRASS.darkened(.22),METAL,"Head",8)
			_strand([Vector3(-.018,1.545,.147),Vector3(0.,1.552,.150),Vector3(.018,1.545,.147)],[.0021,.0028,.0021],BRASS,METAL,"Head",8)
		"rit":
			_oval(Vector3(0.,1.633,-.022),Vector3(.123,.081,.115),Color("#43534c"),WOVEN,"Head",31,13)
			_oval(Vector3(0.,1.615,.087),Vector3(.124,.021,.112),Color("#484d43"),WOVEN,"Head",28,10)
			_strand([Vector3(-.100,1.623,.107),Vector3(-.061,1.630,.177),Vector3(0.,1.631,.197),Vector3(.063,1.630,.175),Vector3(.102,1.622,.107)],[.0015,.0027,.0032,.0026,.0015],Color("#a69d70"),WOVEN,"Head",8)
			_oval(Vector3(0,1.699,-.011),Vector3(.010,.012,.011),Color("#6d765b"),WOVEN,"Head",12,6)
			for sg in [-1.,1.]:
				_strand([Vector3(sg*.005,1.490,.134),Vector3(sg*.018,1.489,.131),Vector3(sg*.031,1.482,.121),Vector3(sg*.038,1.478,.112)],[.003,.006,.005,.0015],hair.lightened(.17),HAIR,"Head",11)
		_:
			# Tight parted bangs and a low folded ponytail; no shared avatar hair.
			for i in 5:
				var x:float=-.087+i*.018
				_strand([Vector3(x,1.624,.062),Vector3(x+.025,1.644,.065),Vector3(x+.072,1.637,.043),Vector3(x+.096,1.612,.031)],[.0058,.008,.007,.002],hair.lightened(.07+i*.018),HAIR,"Head",11)
			_strand([Vector3(0,1.578,-.112),Vector3(-.019,1.557,-.150),Vector3(-.049,1.519,-.170),Vector3(-.062,1.455,-.160),Vector3(-.038,1.394,-.146),Vector3(-.027,1.372,-.127)],[.027,.042,.044,.035,.024,.008],hair,HAIR,"Ponytail",19)
			_oval(Vector3(-.006,1.574,-.123),Vector3(.026,.021,.024),Color("#a77664"),WOVEN,"Ponytail",18,8)
			for s in [-1.,1.]:
				_oval(Vector3(s*.113,1.508,.016),Vector3(.006,.009,.004),BRASS,METAL,"Head",13,6)

func _spindle(center:Vector3,r:float,thickness:float,ink:Color,region:float,bone:String) -> void:
	_round_band(center-Vector3.BACK*thickness*.28,r,thickness*.33,ink,region,bone)
	_round_band(center+Vector3.BACK*thickness*.30,r*.98,thickness*.28,ink.lightened(.14),region,bone)
	_oval(center,Vector3(r*.94,r*.94,thickness*.34),ink.darkened(.15),region,bone,21,8)

func _folio(hand:Vector3) -> void:
	var at:=hand+Vector3(.039,.102,.039)
	_plate(at,Vector3(.177,.207,.034),.017,Color("#5f4539"),LEATHER,"HandL")
	_plate(at+Vector3(.005,.002,.017),Vector3(.159,.184,.010),.011,Color("#ae9873"),WOVEN,"HandL")
	_plate(at+Vector3(.018,-.012,.024),Vector3(.107,.097,.005),.008,Color("#70877d"),WOVEN,"HandL")
	_plate(at+Vector3(.019,-.007,.027),Vector3(.091,.084,.004),.003,Color("#b5b29b"),HARD,"HandL")
	for j in 5:
		var x:float=at.x-.02+j*.018
		_strand([Vector3(x,at.y-.021,at.z+.031),Vector3(x,at.y+.005,at.z+.031)],[.0014,.001],Color("#777361"),HARD,"HandL",6)
	_strand([at+Vector3(-.074,-.089,.018),at+Vector3(-.076,0,.018),at+Vector3(-.075,.088,.018)],[.004,.005,.004],BRASS,METAL,"HandL",8)

func _tester(hand:Vector3) -> void:
	var at:=hand+Vector3(.031,.071,.034)
	_plate(at,Vector3(.130,.140,.041),.013,Color("#655746"),LEATHER,"HandL")
	_plate(at+Vector3(0,.016,.022),Vector3(.103,.084,.018),.010,INK,HARD,"HandL")
	_spindle(at+Vector3(0,.024,.034),.033,.009,BRASS,METAL,"HandL")
	_oval(at+Vector3(0,.024,.039),Vector3(.027,.027,.004),PAPER,HARD,"HandL",17,8)
	_round_band(at+Vector3(0,.017,.042),.018,.0018,INK,HARD,"HandL",.97,.13,PI-.13)
	_strand([at+Vector3(0,.018,.043),at+Vector3(-.011,.044,.043)],[.0020,.0012],Color("#a2523e"),HARD,"HandL",6)
	_strand([at+Vector3(.031,-.046,.027),at+Vector3(.050,-.101,.029),at+Vector3(.035,-.134,.042),at+Vector3(.009,-.100,.041)],[.0036,.0036,.0035,.0031],Color("#8f5e50"),LEATHER,"HandL",9)

func _camera(hand:Vector3) -> void:
	var at:=hand+Vector3(-.081,.034,.050)
	_plate(at,Vector3(.172,.094,.062),.014,Color("#42464a"),METAL,"HandR")
	_plate(at+Vector3(0,-.001,.031),Vector3(.156,.066,.010),.008,Color("#454442"),LEATHER,"HandR")
	_plate(at+Vector3(0,.038,.002),Vector3(.145,.028,.059),.010,Color("#9f9990"),METAL,"HandR")
	var lens:=at+Vector3(-.009,-.004,.052)
	_spindle(lens,.036,.024,Color("#7e8987"),METAL,"HandR")
	_spindle(lens+Vector3.BACK*.017,.032,.016,INK,METAL,"HandR")
	_round_band(lens+Vector3.BACK*.027,.026,.0036,Color("#b3a182"),METAL,"HandR")
	_oval(lens+Vector3(-.001,.001,.028),Vector3(.022,.023,.006),Color("#497b80"),HARD,"HandR",21,10)
	_oval(lens+Vector3(-.007,.009,.033),Vector3(.008,.006,.002),Color("#b2c6b9"),HARD,"HandR",12,7)
	_plate(at+Vector3(-.050,.026,.035),Vector3(.028,.014,.006),.003,Color("#759a92"),HARD,"HandR")
	for j in 3:
		_oval(at+Vector3(.046+j*.009,.055,-.006),Vector3(.007,.004,.007),Color("#c3a074"),METAL,"HandR",13,6)

func _turn(poses:Dictionary,key:String,angle:Vector3) -> void:
	var arm:Skeleton3D=poses.bones
	arm.set_bone_pose_rotation(int(poses.ids[key]),Quaternion.from_euler(angle))

func _animate(id:String,dt:float,soft:bool) -> void:
	var node:Dictionary=_poses[id]
	node.greet=maxf(0.0,float(node.greet)-dt)
	if node.greet<=0.0: node.gaze=move_toward(float(node.gaze),0.0,dt*.50)
	var gain:=.25 if soft else 1.0
	var t:float=_phase+float(node.seed)
	var pulse:=sin(t*1.71)
	var greet:=smoothstep(0.0,.52,float(node.greet))*gain
	var offset:=.014*pulse*gain
	_turn(node,"Chest",Vector3(.018 if id=="yaem" else .010,offset,.016*sin(t*1.08)*gain))
	_turn(node,"Head",Vector3(-.035*greet+.030*sin(t*1.28)*gain,float(node.gaze)+.064*sin(t*.79)*gain,.021*pulse*gain))
	var arm_lift:float=.16 if id=="yaem" else (.13 if id=="rit" else .25)
	_turn(node,"ShoulderR",Vector3(-arm_lift*greet+.022*pulse*gain,.035*sin(t*.91)*gain,-.066*greet))
	_turn(node,"ElbowR",Vector3(-.18*greet,.021*pulse*gain,-.04*greet))
	_turn(node,"HandR",Vector3(.036*pulse*gain,.059*greet,.018*sin(t*2.04)*gain))
	_turn(node,"ShoulderL",Vector3(.018*sin(t*1.27-.28)*gain-(.15*greet if id=="fon" else 0.0),-.019*pulse*gain,0.))
	_turn(node,"ElbowL",Vector3(.017*pulse*gain-(.14*greet if id=="fon" else .03*greet),0.,0.))
	if id=="fon": _turn(node,"Ponytail",Vector3(.032*pulse*gain,.081*sin(t*1.24-.42)*gain,.027*pulse*gain))
	var blink_time:=fmod(t,4.1)
	var amount:=.20 if blink_time<.066 else (lerpf(.2,1.,(blink_time-.066)/.089) if blink_time<.155 else 1.)
	var arm:Skeleton3D=node.bones
	for eye:String in ["EyeL","EyeR"]:arm.set_bone_pose_scale(int(node.ids[eye]),Vector3(1.,amount,1.))

func _process(dt:float) -> void:
	_phase+=dt
	var camera:=get_viewport().get_camera_3d()
	for id:String in ORDER:
		var resident:=actor(id)
		if not is_instance_valid(resident) or not resident.visible or not resident.is_inside_tree(): continue
		if camera!=null and resident.global_position.distance_squared_to(camera.global_position)>720.0: continue
		_animate(id,dt,_reduce_motion)
