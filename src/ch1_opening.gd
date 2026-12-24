extends Node3D
## SCN-P00. The recordings are transcribed, never voiced or authenticated here.
## The entire set lives only between the title's New Game and the market entrance.
const ROOM := "res://assets/ch1_p00/rental_room.tscn"
const BEATS := ["package","phone","fon","unsigned","doubt","departure"]
const SHOTS := ["Wide","Phone","TapeFon","TapeBlank","Recorder","Desk"]
const TARGETS := ["Envelope","Phone","TapeBlank","TapeBlank","Recorder","Desk"]
const TIMINGS := [.40,.67,1.52]
var host
var room:Node3D
var camera:=Camera3D.new()
var beat:="package"
var gate_time:=0.0
var pulse_count:=0
var clue_finished:=false
var meter:=Control.new()
var lamp_levels:=[0.0,0.0,0.0]
var pause_index:=0
var phone_clock:=0.
var phone_marker:Node3D
var active:=true
var pickup_tween:Tween
var last_frame_size:=Vector2.ZERO

func setup(owner_game):
	host=owner_game
	name="TonRentalRoomOpening"
	position=Vector3(0,100,0)
	room=load(ROOM).instantiate();add_child(room)
	phone_marker=room.get_node("PhoneFocus")
	camera.name="OpeningCamera";camera.near=.025
	add_child(camera)
	# Use authored practicals inside the set, not the market's fog and skylight.
	var env:=Environment.new()
	env.background_mode=Environment.BG_COLOR;env.background_color=Color("#192127")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("#aeac94");env.ambient_light_energy=.33
	camera.environment=env
	meter.name="CassetteLevel";meter.mouse_filter=Control.MOUSE_FILTER_IGNORE
	host.ui.root.add_child(meter)
	pause_index=host.ui.pause_button.get_index()
	host.ui.root.move_child(host.ui.pause_button,-1)
	meter.z_index=2
	meter.draw.connect(draw_meter)
	host.world.hide()
	show_beat()

func tr_line(th:String,en:String)->String:return host.t(th,en)

const DBScript = preload("res://src/dialogue_db.gd")
var _db=null
func db():
	if _db==null:
		_db=DBScript.new()
		_db.load_from(DBScript.PATH)
	return _db

## Spoken line from redesign canon ("SCN-P00-00X") formatted as "speaker: text"
## in the active language. Falls back to the legacy hardcoded string when the
## database is unavailable (e.g. stripped export) so the scene never breaks.
func canon(line_id:String,legacy_th:String,legacy_en:String)->String:
	var d=db()
	if d==null or not d.line_index.has(line_id):return tr_line(legacy_th,legacy_en)
	var line:Dictionary=d.line_index[line_id]
	var speaker_th:String=str(line.get("speaker",""))
	var canon_id:String=str(d.character_of(line))
	var en_name:=canon_id.capitalize().replace(" ","") if canon_id!="narrator" else ""
	if host.ui.th:
		var pre:String=(speaker_th+": ") if speaker_th!="" else ""
		return pre+str(line.get("th",""))
	var pre_en:=(en_name+": ") if en_name!="" else ""
	return pre_en+str(line.get("en",""))

func line_set()->Array:
	match beat:
		"package":
			return [tr_line("ห้องเช่าต้น  ·  พลบค่ำ ตุลาคม ๒๕๔๗","Ton’s rented room  ·  Dusk, October 2004"),canon("SCN-P00-001","ต้น: ใครวะ... ส่งมาตอนนี้","Ton: Who’d send me something now?"),tr_line("เปิดซองเปียกฝน","Open the rain-soaked envelope")]
		"phone":
			return [tr_line("ซองของต้น","Inside the envelope"),tr_line("ม้วนหนึ่งเป็นลายมือฝน อีกม้วนไม่มีชื่อ\n[โทรศัพท์บ้านดัง]","One cassette bears Fon’s handwriting. The other has no name.\n[The landline rings.]"),tr_line("รับสาย แล้วเปิดม้วนของฝน","Answer, then play Fon’s tape")]
		"fon":
			return [tr_line("ม้วนที่เขียนว่า “ฝน”","The cassette marked “Fon”"),tr_line("[ปลายสายเงียบ]\n","[The line is dead.]\n")+canon("SCN-P00-002","ฝน: ต้น กูฝนเองนะ ถ้ามึงได้ฟังแล้ว โทรกลับด้วย อย่าเพิ่งลงมาคลองตาลคนเดียว... เขาจะรื้อประตูน้ำวันมะรืน","Fon: Ton, it’s me. Call me back. Don’t come to Khlong Tan alone… They’re tearing down the floodgate the day after tomorrow."),tr_line("เปิดม้วนที่ไม่มีชื่อ","Play the unsigned tape")]
		"unsigned":
			return [tr_line("ม้วนไม่มีชื่อ","Unsigned cassette"),canon("SCN-P00-003","“พี่... ถ้าพี่ยังอยากเจอผม มาที่ท่าน้ำล่างก่อนฟ้าสางนะ”","“If you still want to see me, come to the lower pier before dawn.”")+"\n"+canon("SCN-P00-004","ต้น: กล้า?","Ton: Kla?")+"\n"+canon("SCN-P00-005","“อย่าบอกใครว่าพี่จะมา”","“Don’t tell anyone you’re coming.”"),tr_line("หยุดเทป","Stop the tape")]
		"doubt":
			return [tr_line("รอยสลักบนเครื่องอัดเทป","Engraved on the recorder"),canon("SCN-P00-006","ต้น: มึงจะให้กูเชื่อยังไงวะ...","Ton: How am I supposed to believe you?")+"\n"+tr_line("ที่ตัวเครื่องมีชื่อ “สมพร”","The engraving reads “Somphon.”"),tr_line("หยิบเครื่องอัดเทปของพ่อ","Take Dad’s recorder")]
	return [tr_line("คืนก่อนเดินทาง","The night before the journey"),canon("SCN-P00-007","ต้น: ถ้ายังอยู่จริง... พี่จะไป","Ton: If you’re really still there… I’ll go."),tr_line("ออกเดินทางไปคลองตาล","Leave for Khlong Tan")]

const BEAT_VO := {
	"package": ["SCN-P00-001"],
	"fon": ["SCN-P00-002"],
	"unsigned": ["SCN-P00-003","SCN-P00-004","SCN-P00-005"],
	"doubt": ["SCN-P00-006"],
	"departure": ["SCN-P00-007"],
}
var vo_queue: Array = []
var vo_pl: AudioStreamPlayer = null

func _play_beat_vo(b: String) -> void:
	vo_queue = BEAT_VO.get(b, []).duplicate()
	_vo_step()

func _vo_step() -> void:
	if vo_queue.is_empty():
		if host != null and host.get("audio_mix") != null:
			host.audio_mix.set_vo_playing(false)
		return
	var lid: String = vo_queue.pop_front()
	var path := "res://vo/%s/%s.ogg" % ["th" if host.ui.th else "en", lid]
	if not ResourceLoader.exists(path):
		_vo_step()
		return
	if vo_pl == null:
		vo_pl = AudioStreamPlayer.new()
		add_child(vo_pl)
		vo_pl.finished.connect(_vo_step)
	vo_pl.bus = AudioMix.vo_bus_for_line(lid)
	vo_pl.stream = load(path)
	vo_pl.play()
	if host != null and host.get("audio_mix") != null:
		host.audio_mix.set_vo_playing(true)

func show_beat():
	active=true
	host.p.locked=true;host.page="p00"
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	var idx:int=BEATS.find(beat)
	var closed:bool=idx==0
	room.get_node("Envelope/EnvelopeClosed").visible=closed
	room.get_node("Envelope/EnvelopeOpen").visible=not closed
	room.get_node("TapeFon").visible=not closed
	room.get_node("TapeBlank").visible=not closed
	if beat!="departure":room.get_node("Recorder").visible=true
	compose_view()
	camera.current=true
	var copy:=line_set()
	var opts:Array=[["p00_next",copy[2]]]
	if beat=="unsigned":opts.append(["p00_replay",tr_line("ฟังอีกครั้ง","Play again")])
	# impatient players can bail on the whole prologue from any beat — the
	# recorder and the letter both end up in the bag either way
	opts.append(["p00_skipall",tr_line("ข้ามฉากเปิด","Skip the prologue")])
	host.allowed_choices.clear()
	for option in opts:host.allowed_choices[option[0]]=true
	host.ui.show_sheet("",copy[0],copy[1],opts);host.ui.visual_mode("p00")
	_play_beat_vo(beat)
	# A real 44px pause target outside the reading rail. Avoid swallowing GUI clicks.
	host.ui.pause_button.show()
	host.ui.pause_button.z_index=3
	meter.visible=beat in ["phone","unsigned"]
	if beat=="unsigned" and clue_finished:show_join_caption()
	update_clue_button()


func compose_view():
	var idx:=BEATS.find(beat)
	var mount:=room.get_node("Camera"+str(SHOTS[idx])) as Node3D
	var aim:=room.get_node(str(TARGETS[idx])+"Focus") as Node3D
	camera.global_position=mount.global_position
	camera.look_at(aim.global_position,Vector3.UP)
	camera.fov=38 if idx==0 else (40 if idx==5 else 34)
	if beat=="fon":frame_pair()
	var viewport_size:=get_viewport().get_visible_rect().size
	var ratio:float=viewport_size.x/maxf(viewport_size.y,1.)
	if ratio>=1. and beat=="doubt":
		# Keep the top of Somphon’s owner plate inside the short landscape frame.
		camera.global_position=aim.global_position+(camera.global_position-aim.global_position)*1.10
	if ratio<.64 and beat in ["phone","unsigned","doubt"]:
		# Keep the entire cassette and the recorder's engraved plate inside tall phone frames.
		var offset:Vector3=camera.global_position-aim.global_position
		camera.global_position=aim.global_position+offset*minf(1.76,.67/maxf(.24,ratio))
	# Slightly lower the optical axis: cassette/handset stay above the subtitle rail.
	camera.rotate_object_local(Vector3.RIGHT,-.045 if beat=="package" else -.07)
	last_frame_size=get_viewport().get_visible_rect().size

func next()->bool:
	if not active or (beat=="unsigned" and not clue_finished):return false
	if beat=="departure":return true
	beat=BEATS[BEATS.find(beat)+1]
	if beat=="unsigned":reset_clue()
	show_beat()
	if beat=="departure":
		var item:=room.get_node("Recorder") as Node3D
		if host.reduced_motion:item.hide()
		else:
			# The cloth stays put as the actual recorder rises toward Ton, then out of shot.
			pickup_tween=create_tween().set_parallel(true)
			pickup_tween.tween_property(item,"position",item.position+Vector3(.035,.26,.24),.50).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
			pickup_tween.tween_property(item,"rotation:x",item.rotation.x-.32,.50)
			pickup_tween.chain().tween_callback(item.hide)
	return false

func reset_clue():
	pulse_count=0;gate_time=0.;clue_finished=false;lamp_levels=[0.,0.,0.]
func replay():
	if beat!="unsigned" or not active:return
	reset_clue();show_beat()
func suspend():
	active=false;meter.hide();
	if pickup_tween:pickup_tween.pause()
func resume():
	if pickup_tween:pickup_tween.play()
	show_beat()
func finish():
	active=false
	vo_queue=[]
	if vo_pl: vo_pl.stop()
	host.world.show();host.ui.pause_button.z_index=0
	host.ui.root.move_child(host.ui.pause_button,pause_index)
	if pickup_tween:pickup_tween.kill()
	meter.hide();meter.queue_free()
	queue_free()

# A separate audible discontinuity in the locked script survives the silent prototype:
# never identify the participant or tell the player what conclusion to draw.
func show_join_caption():
	var text:=str(line_set()[1])+"\n"+tr_line("[เสียงพื้นหลังในเทปเปลี่ยนไป]","[The room tone shifts.]")
	host.ui.source_copy=text;host.ui.body.text=text

func update_clue_button():
	if beat!="unsigned":return
	host.ui.buttons.get_child(0).disabled=not clue_finished
	if not clue_finished:host.ui.buttons.get_child(0).release_focus()
	else:host.ui.buttons.get_child(0).grab_focus()
func _process(dt:float):
	if not active:return
	if last_frame_size!=get_viewport().get_visible_rect().size:compose_view()
	if beat not in ["phone","unsigned"]:return
	meter.size=Vector2(86,18)
	if beat=="phone":
		var aim:Vector2=camera.unproject_position(phone_marker.global_position)
		var area:=get_viewport().get_visible_rect().size
		meter.position=Vector2(clampf(aim.x+30,12,area.x-70),clampf(aim.y-26,10,area.y*.5))
		phone_clock+=dt
		meter.queue_redraw();return
	meter.position=Vector2(22,24)
	gate_time+=minf(dt,.17)
	for i in 3:
		lamp_levels[i]=maxf(0.,lamp_levels[i]-dt*1.5)
		if pulse_count==i and gate_time>=TIMINGS[i]:
			pulse_count+=1;lamp_levels[i]=1.
	if not clue_finished and gate_time>=1.82:
		clue_finished=true;show_join_caption();update_clue_button()
		var note:=tr_line("เสียงเคาะสองครั้ง เว้น แล้วอีกหนึ่งครั้ง","Two knocks, a pause, then one knock")
		meter.accessibility_name=note
		host.ui.buttons.get_child(1).tooltip_text=note
	meter.queue_redraw()

# Caption-independent visual equivalent: the same impulse moves the tiny three-segment
# VU strip. The longer gap is spatial as well as temporal; no flashing full-screen light.
func draw_meter():
	if beat=="phone":
		# Faint vibration marks at the handset; they cease the moment Ton takes the call.
		var alpha:=.28 if host.reduced_motion else .35+.17*cos(phone_clock*10.)
		for x in [0.,7.]:
			meter.draw_arc(Vector2(x,0),13.,-.80,.80,9,Color(.90,.83,.65,alpha),2,true)
		return
	meter.draw_rect(Rect2(-4,-3,78,18),Color(.045,.055,.045,.77))
	for i in 3:
		var x:float=[2.,19.,52.][i]
		var tint:=Color("#4a5046").lerp(Color("#e8d4a0"),float(lamp_levels[i]))
		# A dim latched trace preserves the grouping when audio is disabled.
		if i<pulse_count:tint=tint.lerp(Color("#b0b29c"),.35)
		meter.draw_rect(Rect2(x,3,11,5),tint)

func hit(pos:Vector2)->bool:
	if not active:return false
	# Leave the GUI's buttons and reading strip to Godot, not 3-D hit testing.
	if host.ui.panel.get_global_rect().has_point(pos) or host.ui.pause_button.get_global_rect().has_point(pos):return false
	var id:String=TARGETS[BEATS.find(beat)]
	var target:=room.get_node(str(id)+"Focus") as Node3D
	var at:Vector3=target.global_position
	if not camera.is_position_in_frustum(at):return false
	var center:=camera.unproject_position(at)
	var radius:=clampf(center.distance_to(camera.unproject_position(at+camera.global_basis.x*(.24 if beat=="departure" else .08))),28.,145.)
	return center.distance_to(pos)<=radius

# P00 is deliberately subtitled and silent until licensed location recordings exist.
# Do not substitute generated noise for the rotary phone, tape deck, or knock clue.

func frame_pair():
	var a:=room.get_node("TapeFonFocus") as Node3D
	var b:=room.get_node("TapeBlankFocus") as Node3D
	var left:=room.get_node("CameraTapeFon") as Node3D
	var right:=room.get_node("CameraTapeBlank") as Node3D
	var mid:Vector3=(a.global_position+b.global_position)*.5
	var center:Vector3=(left.global_position+right.global_position)*.5
	var back:Vector3=(center-mid).normalized()
	var sz:=get_viewport().get_visible_rect().size
	var aspect:float=maxf(.28,sz.x/maxf(1.,sz.y))
	# A centred pair must fit the narrower portrait horizontal film gate too.
	var d:float=maxf(center.distance_to(mid),(.15/(tan(deg_to_rad(18.))*minf(1.,aspect)))*1.2)
	camera.global_position=mid+back*d
	camera.look_at(mid,Vector3.UP)
	camera.fov=36
