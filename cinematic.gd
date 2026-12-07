extends CanvasLayer
## Camera-only story direction. No progression, player transforms or save data
## are owned here; every exit goes through the same handback.
signal finished(kind: String, skipped: bool)
signal cue_requested(id: String, db: float)

const TYPEFACE := preload("res://assets/NotoSansThai-Regular.ttf")
const INK := Color("#050b0c")
const IVORY := Color("#fff1d2")
const GOLD := Color("#eac184")
const ANCHOR := Vector3(-46, 0.76, 4.4)
const RUN_LENGTH := {"intro": 24.0, "tower": 8.3, "ending": 9.6}
var typeface: Font
var running := false
var elapsed := 0.0
var total_duration := 0.0
var _kind := ""
var _thai := false
var _return_cam: Camera3D
var _shot: Camera3D
var _rig: Node3D
var _deck: Node3D
var _reels: Array[Node3D] = []
var _overlay: Control
var _curtain: ColorRect
var _w: Control
var _phase: Label
var _line: Label
var _head: Label
var _skip: Button
var _prior_mouse := Input.MOUSE_MODE_VISIBLE
var _previous_beat := -1

class RecordingTrace extends Control:
	var time := 0.0
	func _draw() -> void:
		var mid := size.y * 0.5
		var c := Color("#ede6d1")
		draw_line(Vector2(0,mid),Vector2(size.x,mid),Color(c,0.23),1.0)
		for tick in range(13):
			var gx:=tick*size.x/12.0
			var ht:=size.y*(.19 if tick%3==0 else .09)
			draw_line(Vector2(gx,mid-ht),Vector2(gx,mid+ht),Color(c,.33),1)
		var pos := Vector2(0,mid)
		for n in range(1,97):
			var x := float(n)/96.0
			var envelope := pow(maxf(0.0,sin(x * 14.0 - time * 2.8)),3.0) * sin(x*PI)
			var amp := (sin(x*119.0+time*4.0)+sin(x*263.0-time*7.0)*0.32)*envelope
			var next := Vector2(x*size.x,mid-amp*0.38*size.y)
			draw_line(pos,next,Color(c,0.86),1.4,true)
			pos=next

func _ready() -> void:
	# The bundled Thai subset lacks Latin letters and punctuation. Godot ships
	# a Latin face; make it an explicit fallback, also on Web and in 3D labels.
	var mixed := FontVariation.new()
	mixed.base_font=TYPEFACE
	mixed.fallbacks=[ThemeDB.fallback_font]
	typeface=mixed
	layer=70
	set_process(false)
	set_process_input(false)

func play(cam: Camera3D, lang: String, kind: String = "intro") -> void:
	if running: return
	if not is_instance_valid(cam) or not cam.is_inside_tree():
		finished.emit(kind, true)
		return
	_kind=kind if RUN_LENGTH.has(kind) else "intro"
	_thai=lang.to_lower().begins_with("th")
	total_duration=RUN_LENGTH[_kind]
	elapsed=0.0
	_previous_beat=-1
	_return_cam=cam
	_prior_mouse=Input.mouse_mode
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	running=true
	_rig=Node3D.new()
	_rig.name="FilmRig"
	cam.get_parent().add_child(_rig)
	_rig.top_level=true
	_rig.global_transform=Transform3D.IDENTITY
	_shot=Camera3D.new()
	_rig.add_child(_shot)
	_shot.near=0.025
	_shot.far=420.0
	if _kind=="intro": _build_recorder()
	_build_overlay()
	_stage()
	_shot.make_current()
	set_process(true)
	set_process_input(true)

func _words(en: String, th: String) -> String:
	return th if _thai else en

func _process(dt: float) -> void:
	if not running: return
	elapsed=minf(elapsed+dt,total_duration)
	if elapsed>=total_duration:
		_finish(false)
		return
	_stage()

func _input(e: InputEvent) -> void:
	if not running: return
	if e is InputEventKey and e.pressed and not e.echo and (e.keycode in [KEY_ESCAPE, KEY_SPACE, KEY_ENTER, KEY_KP_ENTER]):
		get_viewport().set_input_as_handled()
		skip()

func skip() -> void:
	if running: _finish(true)

func _finish(was_skipped: bool) -> void:
	if not running: return
	running=false
	set_process(false)
	set_process_input(false)
	if is_instance_valid(_return_cam): _return_cam.make_current()
	if is_instance_valid(_rig): _rig.queue_free()
	if is_instance_valid(_overlay):
		_overlay.mouse_filter=Control.MOUSE_FILTER_IGNORE
		_overlay.hide()
		_overlay.queue_free()
	_reels.clear()
	_deck=null
	_shot=null
	Input.mouse_mode=_prior_mouse
	finished.emit(_kind,was_skipped)

# Inputs are field-of-view, rail endpoints and where the lens is racked.
func _rail(from: Vector3, to: Vector3, near_mark: Vector3, far_mark: Vector3, f0: float, f1: float, u: float) -> void:
	var s := smoothstep(0.0,1.0,clampf(u,0.0,1.0))
	_shot.global_position=from.lerp(to,s)
	_shot.look_at(near_mark.lerp(far_mark,s),Vector3.UP)
	_shot.fov=lerpf(f0,f1,s)

func _fade_in(t: float, length: float) -> float:
	return smoothstep(0.0,length,t)

func _beat(n: int, db: float = -21.0, cue: String = "") -> void:
	if _previous_beat==n: return
	_previous_beat=n
	if not cue.is_empty(): cue_requested.emit(cue,db)

func _stage() -> void:
	var t := elapsed
	var line := ""
	var title := ""
	var label := ""
	var trace := false
	var a := 1.0
	if _kind=="intro":
		# Waterline arrival: actual moored boats, opposite bank and ferry roof.
		if t<5.8:
			_beat(0)
			_rail(Vector3(-64,3.2,13),Vector3(-54,1.7,8),Vector3(-43,.68,4),Vector3(-44,.78,3),58,46,t/5.8)
			label=_words("KHIM  /  FIELD TAPE 01","ขิม  /  เทปภาคสนาม ๐๑")
			if t>1.1 and t<5.3: line=_words("The last boat should have left an hour ago.","เรือเที่ยวสุดท้ายน่าจะออกไปตั้งแต่ชั่วโมงก่อน")
		elif t<12.4:
			_beat(1,-19.0,"cassette")
			var u := (t-5.8)/6.6
			_rail(ANCHOR+Vector3(.33,.32,.55),ANCHOR+Vector3(.13,.24,.37),ANCHOR+Vector3(0,.042,0),ANCHOR+Vector3(-.018,.045,0),46,43,u)
			for r in _reels: r.rotation.y=-t*2.3
			label=_words("SIDE A  /  FOUND AT THE PIER","หน้าเอ  /  พบที่ท่าเรือ")
			trace=true
			if t>6.6 and t<11.95: line=_words("Two knocks. A pause. One more. Fon.","เคาะสองที เว้นจังหวะ แล้วอีกที… ฝน")
		elif t<17.0:
			_beat(2,-24.0,"switch")
			_rail(Vector3(85,12,124),Vector3(91,16,120),Vector3(110.5,17,98),Vector3(111,23.2,98),48,42,(t-12.4)/4.6)
			label=_words("ON TAPE  /  FON","เสียงในเทป  /  ฝน")
			if t>12.65 and t<16.8: line=_words("“Khim, don't come back …”  Then the tape catches.","“ขิม อย่ากลับมา…” แล้วเทปก็ติด")
		else:
			_beat(3)
			var m := _return_cam.global_position
			var g := m - _return_cam.global_transform.basis.z * 9.0
			_rail(Vector3(1.6,5.8,2),m,Vector3(-.3,1.9,-10),g,56.0,_return_cam.fov,(t-17.0)/7.0)
			if t>17.15 and t<22.6:
				title=_words("THE LAST NIGHT","คืนสุดท้าย")
				label=_words("M O N S O O N","มรสุม")
				a=_fade_in(t-17.15,.9)*(1.0-_fade_in(t-21.8,.8))
	elif _kind=="tower":
		if t<4.0:
			_beat(0,-20.0,"switch")
			_rail(Vector3(105,3.8,109),Vector3(103.2,7.5,109),Vector3(111,14,98),Vector3(111,24.5,98),57,49,t/4.0)
			if t>.5: line=_words("Not a new message. The end of the old one.","ไม่ใช่ข้อความใหม่ แต่เป็นท้ายประโยคที่ขาดไป")
		else:
			_beat(1)
			_rail(Vector3(5,9,-125),Vector3(3.8,8.3,-132),Vector3(-.7,4,-174),Vector3(0,3.2,-177),46,42,(t-4.0)/4.3)
			line=_words("“Not by the lower pier.” The upper road runs to the bell.","“อย่ามาทางท่าน้ำล่าง” ถนนเส้นบนทอดไปถึงหอระฆัง")
	else:
		if t<4.6:
			_beat(0)
			_rail(Vector3(1.6,3.55,-171.2),Vector3(-.9,3.2,-171.8),Vector3(0,3.66,-177),Vector3(0,3.44,-177),49,44,t/4.6)
			if t>.45: line=_words("For once, no one speaks over the answer.","คราวนี้ไม่มีใครพูดกลบเสียงตอบ")
		else:
			_beat(1)
			_rail(Vector3(-56,2.5,11),Vector3(-64,6.5,18),Vector3(-43,.8,2),Vector3(-31,2,-5),51,62,(t-4.6)/5)
			if t<8.75: line=_words("Across the canal: “The high road. We heard you.”","อีกฝั่งคลองตอบว่า “เส้นบน ได้ยินแล้ว”")
	_phase.text=label
	_phase.modulate.a=a
	_head.text=title
	_head.modulate.a=a
	_line.text=line
	_w.visible=trace
	if trace:
		_w.set("time",t)
		_w.queue_redraw()
	# Let a single shot breathe. No wipe or black frame between cuts.
	var fade := 1.0-_fade_in(t,.48)
	if _kind!="intro": fade=maxf(fade,_fade_in(t-(total_duration-.4),.4))
	_curtain.color=Color(INK,fade)

func _anchors(c: Control,l: float,t: float,r: float,b: float) -> void:
	c.anchor_left=l;c.anchor_top=t;c.anchor_right=r;c.anchor_bottom=b
	c.offset_left=0;c.offset_right=0;c.offset_top=0;c.offset_bottom=0

func _label(px: int, color: Color,align: HorizontalAlignment) -> Label:
	var l := Label.new()
	l.horizontal_alignment=align
	l.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_override("font",typeface)
	l.add_theme_font_size_override("font_size",px)
	l.add_theme_color_override("font_color",color)
	l.add_theme_color_override("font_shadow_color",Color(0.02,0.035,0.04,0.91))
	l.add_theme_constant_override("shadow_offset_x",1)
	l.add_theme_constant_override("shadow_offset_y",2)
	l.mouse_filter=Control.MOUSE_FILTER_IGNORE
	_overlay.add_child(l)
	return l

func _band(y0: float,y1: float) -> void:
	var b := ColorRect.new()
	b.color=INK
	b.mouse_filter=Control.MOUSE_FILTER_IGNORE
	_overlay.add_child(b)
	_anchors(b,0,y0,1,y1)

func _build_overlay() -> void:
	_overlay=Control.new()
	add_child(_overlay)
	_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_overlay.mouse_filter=Control.MOUSE_FILTER_STOP
	_band(0,.077); _band(.884,1)
	_phase=_label(15,GOLD,HORIZONTAL_ALIGNMENT_LEFT)
	_anchors(_phase,.036,0,.78,.077)
	_line=_label(24,IVORY,HORIZONTAL_ALIGNMENT_CENTER)
	_anchors(_line,.04,.882,.96,.998)
	_line.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	_head=_label(60,IVORY,HORIZONTAL_ALIGNMENT_CENTER)
	_anchors(_head,.03,.382,.97,.56)
	_w=RecordingTrace.new()
	_w.mouse_filter=Control.MOUSE_FILTER_IGNORE
	_overlay.add_child(_w)
	_anchors(_w,.37,.808,.63,.852)
	_curtain=ColorRect.new()
	_curtain.mouse_filter=Control.MOUSE_FILTER_IGNORE
	_overlay.add_child(_curtain)
	_curtain.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_skip=Button.new()
	_skip.text=_words("Skip  ›","ข้าม  ›")
	_skip.accessibility_name=_words("Skip cinematic","ข้ามฉากคั่น")
	_skip.focus_mode=Control.FOCUS_ALL
	_skip.flat=true
	_skip.add_theme_font_override("font",typeface)
	_skip.add_theme_font_size_override("font_size",19)
	_skip.add_theme_color_override("font_color",IVORY)
	_skip.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	_overlay.add_child(_skip)
	_anchors(_skip,1,0,1,0)
	_skip.offset_right=-14
	_skip.offset_left=-116
	_skip.offset_top=2
	_skip.offset_bottom=48
	_skip.pressed.connect(skip)

# A real analogue field recorder propped on the cross-bench of the middle skiff.
# Lens, shadow and parallax come from the same 3D scene as the playable village.
func _build_recorder() -> void:
	_deck=Node3D.new()
	_rig.add_child(_deck)
	_deck.position=ANCHOR
	_deck.rotation.y=-.18
	var shell := _material("#363d40")
	var ebony := _material("#20242a")
	var brass := _material("#ba9269",.32)
	var steel := _material("#acb3aa",.37)
	var paper := _material("#fff3d7")
	paper.albedo_texture=preload("res://assets/ui/recorder-label.png")
	paper.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var red := _material("#ab5945")
	var tape := _material("#413832")
	_box(_deck,Vector3(0,-.015,0),Vector3(.34,.037,.22),ebony)
	_box(_deck,Vector3(0,.007,0),Vector3(.335,.025,.215),shell)
	_box(_deck,Vector3(-.029,.025,0),Vector3(.225,.018,.155),ebony)
	_box(_deck,Vector3(-.03,.039,-.003),Vector3(.209,.013,.135),paper)
	_box(_deck,Vector3(-.029,.047,.025),Vector3(.166,.002,.041),tape)
	_box(_deck,Vector3(-.03,.047,-.019),Vector3(.201,.003,.005),red)
	_box(_deck,Vector3(-.03,.048,.052),Vector3(.19,.002,.004),brass)
	for x in [-.085,.025]:
		var turn := Node3D.new()
		_deck.add_child(turn)
		turn.position=Vector3(x,.049,.021)
		_reels.append(turn)
		_disc(turn,Vector3.ZERO,.019,.004,steel)
		_disc(turn,Vector3(0,.003,0),.011,.002,ebony)
		for n in 3:
			var angle := n*TAU/3.0
			var tooth := _box(turn,Vector3(sin(angle)*.013,.004,cos(angle)*.013),Vector3(.004,.002,.007),ebony)
			tooth.rotation.y=angle
	_mark(_deck,Vector3(-.032,.048,-.044),_words("FON  /  SIDE A","ฝน  /  หน้าเอ"),.00058)
	# Thumbwheel, rocker key, red record key, cut grille and stamped screws.
	for z in range(8):
		_box(_deck,Vector3(.117,.024,-.072+z*.013),Vector3(.054,.003,.004),ebony)
	for z in range(3):
		_box(_deck,Vector3(.099+z*.024,.024,.069),Vector3(.018,.01,.031),red if z==0 else steel)
	for x in [-.149,.149]:
		for z in [-.089,.089]:
			_disc(_deck,Vector3(x,.023,z),.0045,.003,steel)
			_box(_deck,Vector3(x,.0251,z),Vector3(.006,.001,.0014),ebony)
	# Bakelite right-hand edge: recessed level meter and individual playback marks.
	_box(_deck,Vector3(.118,.024,.038),Vector3(.063,.002,.011),ebony)
	for tick in 10:
		_box(_deck,Vector3(.092+tick*.0058,.0258,.038),Vector3(.002,.001,.005 if tick%3==0 else .003),red if tick>6 else brass)
	for tick in 6:
		_box(_deck,Vector3(-.004+tick*.004,.024,.092),Vector3(.002,.002,.009),brass)
	var practical := OmniLight3D.new()
	_deck.add_child(practical)
	practical.position=Vector3(.1,.45,.18)
	practical.light_color=Color("#f4cb89")
	practical.light_energy=.55
	practical.omni_range=1.1
	practical.shadow_enabled=false

func _material(hex: String, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color=Color(hex)
	m.metallic=metal
	m.roughness=.73
	return m

func _box(p: Node3D, where: Vector3, dims: Vector3, mat: StandardMaterial3D) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size=dims
	var item := MeshInstance3D.new()
	item.mesh=mesh
	item.material_override=mat
	p.add_child(item)
	item.position=where
	return item

func _disc(p: Node3D, where: Vector3, radius: float, depth: float, mat: StandardMaterial3D) -> void:
	var mesh := CylinderMesh.new()
	mesh.radial_segments=18
	mesh.rings=1
	mesh.top_radius=radius
	mesh.bottom_radius=radius
	mesh.height=depth
	var item := MeshInstance3D.new()
	item.mesh=mesh
	item.material_override=mat
	p.add_child(item)
	item.position=where

func _mark(p: Node3D, where: Vector3, words: String, px: float) -> void:
	var ink := Label3D.new()
	ink.font=typeface
	ink.font_size=32
	ink.outline_size=0
	ink.modulate=Color("#161c1b")
	ink.text=words
	ink.pixel_size=px
	ink.double_sided=false
	p.add_child(ink)
	ink.position=where
	ink.rotation.x=-PI*.5
