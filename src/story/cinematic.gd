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
const COMIC_MEMORY:=preload("res://src/world/monsoon_comic.gd")
const CINEMATIC_ACTORS:=preload("res://src/story/cinematic_actors.gd")
const REDESIGN_STORY:=preload("res://src/story/redesign_story.gd")
const MARKET_MEMORY_START:=8.0
const RUN_LENGTH := {"market": 33.0, "school": 21.0, "pump": 24.0, "intro": 24.0, "tower": 28.0, "last_tape": 22.0, "ending": 18.0, "ending_reply": 18.0}
const KLA_FINAL_TH := "พี่ไม่ต้องมาตามผมก็ได้ แค่กลับบ้านให้ถึงก็พอ"
const KLA_FINAL_EN := "You don’t have to come looking for me. Just make it home."
const ARCHIVE_TABLE := Vector3(-82.4,1.43,-78.4)
const RADIO_DESK := Vector3(-.8,1.43,-170.1)
var _title_cam: Camera3D
var _title_return: Camera3D
var _title_t := 0.0
var _reduced_motion := false
var _route := ""
var _epilogue_prop: Node3D
var _stop_reel_at := 0.0
var typeface: Font
var running := false
var allow_local_pause:=true
var film_paused:=false
var pause_button:Button
var skip_guard:Callable
var elapsed := 0.0
var total_duration := 0.0
var _kind := ""
var _thai := false
var _return_cam: Camera3D
var _shot: Camera3D
var _rig: Node3D
var _actors: Node3D
var _deck: Node3D
var _reels: Array[Node3D] = []
var _overlay: Control
var _market_memory:Control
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
		var millimeters:=PackedVector2Array()
		for tick in range(13):
			var gx:=tick*size.x/12.0
			var ht:=size.y*(.19 if tick%3==0 else .09)
			millimeters.append(Vector2(gx,mid-ht))
			millimeters.append(Vector2(gx,mid+ht))
		draw_multiline(millimeters,Color(c,.33),1.)
		var samples:=PackedVector2Array([Vector2(0,mid)])
		for n in range(1,97):
			var x := float(n)/96.0
			var envelope := pow(maxf(0.0,sin(x * 14.0 - time * 2.8)),3.0) * sin(x*PI)
			var amp := (sin(x*119.0+time*4.0)+sin(x*263.0-time*7.0)*0.32)*envelope
			samples.append(Vector2(x*size.x,mid-amp*0.38*size.y))
		draw_polyline(samples,Color(c,.86),1.4,true)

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

func title_loop(cam: Camera3D) -> void:
	if running or is_instance_valid(_title_cam) or not is_instance_valid(cam): return
	_title_return=cam
	_title_cam=Camera3D.new()
	_title_cam.name="TitleDolly"
	cam.get_parent().add_child(_title_cam)
	_title_cam.top_level=true
	_title_cam.near=.08
	_title_cam.far=420.
	_title_t=0.
	_reduced_motion=false
	if OS.has_feature("web"):
		var browser=JavaScriptBridge.get_interface("window")
		if browser!=null: _reduced_motion=bool(browser.matchMedia("(prefers-reduced-motion: reduce)").matches)
	_stage_title()
	_title_cam.make_current()
	set_process(not _reduced_motion)

func stop_title_loop() -> void:
	if not is_instance_valid(_title_cam): return
	if is_instance_valid(_title_return): _title_return.make_current()
	_title_cam.queue_free()
	_title_cam=null
	_title_return=null
	if not running: set_process(false)

func _stage_title() -> void:
	# Continuous loop, not a reset/cross-fade: roofs, banks and boats parallax
	# against the moving canal reflections. On reduced-motion it stays still.
	var f:=TAU*_title_t/30.
	var p:=Vector3(-41.5-.62*sin(f),2.13+.48*sin(f)+.14*sin(f*2.),15.1+3.2*(1.-cos(f)))
	var aim:=Vector3(-47.8+.45*sin(f),1.70+.24*sin(f),-17.0)
	_title_cam.global_position=p
	_title_cam.look_at(aim,Vector3.UP)
	_title_cam.fov=76.0+1.2*sin(f)

func play(cam: Camera3D, lang: String, kind: String = "intro", route: String = "") -> void:
	if running: return
	stop_title_loop()
	_route=route
	if not is_instance_valid(cam) or not cam.is_inside_tree():
		finished.emit(kind, true)
		return
	_kind=kind if RUN_LENGTH.has(kind) else "intro"
	if kind=="ending" and route=="reply": _kind="ending_reply"
	_thai=lang.to_lower().begins_with("th")
	total_duration=RUN_LENGTH[_kind]
	elapsed=0.0
	_previous_beat=-1
	_stop_reel_at=0.0
	_return_cam=cam
	_prior_mouse=Input.mouse_mode
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	running=true
	film_paused=false
	_rig=Node3D.new()
	_rig.name="FilmRig"
	cam.get_parent().add_child(_rig)
	_rig.top_level=true
	_rig.global_transform=Transform3D.IDENTITY
	_shot=Camera3D.new()
	_rig.add_child(_shot)
	_shot.near=0.025
	_shot.far=420.0
	_actors=CINEMATIC_ACTORS.new()
	_rig.add_child(_actors)
	_actors.begin(_actor_scene(_kind,total_duration,_route),{"reduced_motion":_reduced_motion})
	if _kind=="market":_build_receipt()
	if _kind=="intro": _build_recorder()
	if _kind=="ending": _build_epilogue()
	if _kind=="last_tape": _build_last_tape()
	if _kind=="ending_reply": _build_reply()
	_build_overlay()
	_stage()
	_shot.make_current()
	set_process(true)
	set_process_input(true)

func _words(en: String, th: String) -> String:
	return th if _thai else en

func _speaker_name(id:String) -> String:
	var thai_names:={
		"ton":"ต้น","khim":"ขิม","aom":"อ้อม","ek":"เอก","mali":"ป้ามะลิ","yaem":"ครูแย้ม","rit":"ลุงฤทธิ์","fon":"ฝน",
		"somphon":"สมพร","kla":"กล้า","sek":"เสก","chuen":"ชวน","kwan":"ลุงขวัญ","preecha":"ปรีชา","pheng":"พ่อครูเพ็ง",
		"nop":"นพ","phanom":"พนม","det":"เสี่ยเดช","chuap":"ผู้ใหญ่จวบ","driver":"คนขับรถ","child":"เด็ก","child_voice":"เสียงเด็ก",
		"paeng":"แป้ง","tawi":"ทวี","ghost":"เสียงที่ถูกผูก"
	}
	if _thai: return str(thai_names.get(id,id))
	return str(thai_names.get(id,id.capitalize())) if id in ["mali","yaem","rit","fon"] else id.capitalize()

func _channel_name(channel:String) -> String:
	var thai_labels:={
		"tape":"ในเทป","edited_tape":"เทปตัดต่อ","radio_live":"วิทยุสด","edited_radio":"วิทยุตัดต่อ",
		"bound_voice":"เสียงที่ถูกผูก","memory":"ความทรงจำ"
	}
	var english_labels:={
		"tape":"on tape","edited_tape":"edited tape","radio_live":"live radio","edited_radio":"edited radio",
		"bound_voice":"bound voice","memory":"memory"
	}
	var labels:Dictionary=thai_labels if _thai else english_labels
	return str(labels.get(channel,channel.replace("_"," ")))

func _story_dialogue_rows(kind:String) -> Array:
	var district:String=str({"market":"market","school":"school_temple","pump":"pump","tower":"river_tower"}.get(kind,""))
	if district.is_empty() and not kind in ["intro","last_tape","ending","ending_reply"]: return []
	var meta:Dictionary=REDESIGN_STORY.district_metadata().get(district,{})
	var scene_ids:Array=meta.get("ordered_scene_ids",[])
	if kind=="intro":
		scene_ids=["SCN-P00","SCN-P01","SCN-P02","SCN-P03","SCN-P04","SCN-P05","SCN-P06"]
	elif kind=="last_tape":
		scene_ids=["SCN-A301","SCN-A303","SCN-A305","SCN-A307","SCN-A308","SCN-A310","SCN-A311"]
	elif kind in ["ending","ending_reply"]:
		scene_ids=["SCN-A402","SCN-A404","SCN-A406"]
	var rows:Array=[]
	for scene_id in scene_ids:
		var record:Dictionary=REDESIGN_STORY.scene_record(str(scene_id))
		var chosen:Dictionary={}
		var chosen_index:=-1
		var record_lines:Array=record.get("lines",[])
		for line_index in range(record_lines.size()):
			var raw:Variant=record_lines[line_index]
			if not raw is Dictionary: continue
			var line:Dictionary=raw
			var speaker:=str(line.get("speaker",""))
			if speaker.is_empty() or not CINEMATIC_ACTORS.is_known_actor(speaker): continue
			if chosen.is_empty() or (record.get("actor_presence",[]).has(speaker) and not CINEMATIC_ACTORS.PARTY_IDS.has(speaker)):
				chosen=line
				chosen_index=line_index
				if record.get("actor_presence",[]).has(speaker) and not CINEMATIC_ACTORS.PARTY_IDS.has(speaker): break
		if not chosen.is_empty():
			rows.append({"scene":str(record.get("title_th","")),"actor":str(chosen.get("speaker","")),"text":str(chosen.get("text_th","")),"channel":str(chosen.get("channel","")),"source_scene":str(scene_id),"line_index":chosen_index})
	return rows

func _actor_scene(kind: String, duration: float, route: String = "") -> Dictionary:
	var beats:=_layout_beats(kind,duration,route)
	var entries:Array=[]
	var presence_ids:Array=[]
	for i in range(4):
		var id:String=CINEMATIC_ACTORS.PARTY_IDS[i]
		entries.append({"actor":id,"kind":"party","source":"spawn","required":true,"category":"party","party_index":i})
		presence_ids.append(id)
	var npc:= ""
	match kind:
		"market": npc="mali"
		"school": npc="yaem"
		"pump": npc="rit"
		"tower","last_tape": npc="fon"
	if not npc.is_empty() and not presence_ids.has(npc):
		entries.append({"actor":npc,"kind":"merchant" if npc=="mali" else "npc","source":"spawn","required":false,"category":"primary_npc"})
		presence_ids.append(npc)
	if kind in ["tower","last_tape","ending_reply"] and not presence_ids.has("ghost"):
		entries.append({"actor":"ghost","kind":"echo","source":"spawn","required":false,"category":"echo"})
		presence_ids.append("ghost")
	var dialogue:=_story_dialogue_rows(kind)
	for row:Dictionary in dialogue:
		var speaker:=str(row.get("actor",""))
		if speaker.is_empty() or presence_ids.has(speaker): continue
		var speaker_kind:=CINEMATIC_ACTORS.kind_for_actor(speaker)
		if speaker_kind.is_empty(): continue
		entries.append({"actor":speaker,"kind":speaker_kind,"source":"spawn","required":false,"category":"echo" if speaker_kind=="echo" else "npc"})
		presence_ids.append(speaker)
	var placements:Array=[]
	for beat:Dictionary in beats:
		placements.append(_layout_positions(beat,entries))
	var entrances:Array=[]
	for beat_index in range(beats.size()):
		var beat_entrances:={}
		var beat:Dictionary=beats[beat_index]
		for entry:Dictionary in entries:
			var id:=str(entry.actor)
			beat_entrances[id]=_entrance_position(beat,placements[beat_index].get(id,{}))
		entrances.append(beat_entrances)
	var presence:Array=[]
	for entry:Dictionary in entries:
		var id:=str(entry.actor)
		var first:Dictionary=placements[0].get(id,{})
		var first_at:Vector3=entrances[0].get(id,first.get("position",Vector3.ZERO))
		var final_at:Vector3=first.get("position",first_at)
		var first_yaw:=CINEMATIC_ACTORS.yaw_to_face(first_at,final_at) if first_at.distance_squared_to(final_at)>.0001 else float(first.get("yaw",0.0))
		presence.append({"actor":id,"kind":str(entry.kind),"source":str(entry.source),"required":bool(entry.required),"at":_array3(first_at),"yaw":first_yaw})
	var tracks:Array=[]
	# Each beat opens with a short inward walk, then holds the composed mark.
	# Hard location cuts may still teleport the cast between beats; the camera cut
	# hides that transition. Within the visible shot the actors no longer stand
	# frozen on their marks. The zero-amount turn_step rows are holds, not steps.
	for beat_index in range(beats.size()):
		var beat:Dictionary=beats[beat_index]
		var beat_start:=float(beat.start)
		var beat_end:=float(beat.end)
		var move_span:=clampf((beat_end-beat_start)*.24,.85,1.45)
		var move_end:=minf(beat_end,beat_start+move_span)
		for entry:Dictionary in entries:
			var id:=str(entry.actor)
			var placement:Dictionary=placements[beat_index].get(id,{})
			var at:Vector3=placement.get("position",Vector3.ZERO)
			var from_at:Vector3=entrances[beat_index].get(id,at)
			var final_yaw:=float(placement.get("yaw",0.0))
			var move_yaw:=CINEMATIC_ACTORS.yaw_to_face(from_at,at) if from_at.distance_squared_to(at)>.0001 else final_yaw
			if from_at.distance_squared_to(at)>.0001:
				tracks.append({"actor":id,"animation":"locomote","start":beat_start,"end":move_end,"layer":-1,"amount":0.9,"from":_array3(from_at),"to":_array3(at),"from_yaw":move_yaw,"to_yaw":final_yaw})
			tracks.append({"actor":id,"animation":"turn_step","start":move_end,"end":beat_end,"layer":-1,"amount":0.0,"at":_array3(at),"yaw":final_yaw})
	for entry:Dictionary in entries:
		tracks.append({"actor":str(entry.actor),"animation":"idle_breathe","start":0.0,"end":duration,"layer":0})
	var lines:Array=[]
	if not dialogue.is_empty():
		var span:=maxf(2.1,(duration-2.4)/float(dialogue.size()))
		for i in range(dialogue.size()):
			var row:Dictionary=dialogue[i]
			var start_time:=1.05+float(i)*span
			var end_time:=minf(duration-.35,start_time+span*.86)
			# Do not carry a conversational orientation target across a hard
			# blocking cut. The next line re-establishes the group in the new beat.
			for beat:Dictionary in beats:
				var cut:=float(beat.end)
				if cut<duration-.2 and start_time<cut-.45 and end_time>cut:
					end_time=minf(end_time,cut-.12)
			var speaker:=str(row.get("actor",""))
			var listener:=_listener_for_dialogue(row,speaker,presence_ids)
			lines.append({"actor":speaker,"listener":listener,"start":start_time,"end":end_time,"text":str(row.get("text","")),"scene":str(row.get("scene","")),"channel":str(row.get("channel","")),"source_scene":str(row.get("source_scene","")),"line_index":int(row.get("line_index",-1))})
			var midpoint:=(start_time+end_time)*.5
			var speaker_pos:=_position_in_layout(placements,beats,speaker,midpoint)
			var listener_pos:=_position_in_layout(placements,beats,listener,midpoint)
			tracks.append({"actor":speaker,"animation":"talk","start":start_time,"end":end_time,"layer":4,"face":_array3(listener_pos)})
			var action:=_line_action(row,speaker)
			if not action.is_empty() and action!="talk":
				tracks.append({"actor":speaker,"animation":action,"start":start_time,"end":end_time,"layer":3,"amount":0.72,"face":_array3(listener_pos)})
			for listener_id:String in presence_ids:
				if listener_id==speaker: continue
				var listener_amount:=0.9 if listener_id==listener else 0.48
				tracks.append({"actor":listener_id,"animation":"listen","start":start_time,"end":end_time,"layer":2,"amount":listener_amount,"face":_array3(speaker_pos)})
	if kind in ["tower","last_tape","ending_reply"]:
		tracks.append({"actor":"ghost","animation":"ghost_emerge_submerge","start":0.0,"end":duration*.38,"layer":5})
		tracks.append({"actor":"ghost","animation":"ghost_stalk_attack","start":duration*.38,"end":duration*.78,"layer":5})
		tracks.append({"actor":"ghost","animation":"ghost_release_dissolve","start":duration*.78,"end":duration,"layer":5})
	return {"schema_version":1,"scene_id":"film_"+kind,"duration":duration,"actor_presence":presence,"shots":_film_shots(kind,duration,route),"lines":lines,"tracks":tracks}

func _array3(v:Vector3) -> Array:
	return [v.x,v.y,v.z]

func _layout_beats(kind: String, duration: float, route: String = "") -> Array:
	var school:=Vector3(85.0,0,-95.0)
	var rig:=Vector3(-105.3,0,90.3)
	var witness:=Vector3(-89.3,0,87.1)
	var slip:=Vector3(-92.18,0,-96.72)
	var tape_table:=Vector3(RADIO_DESK.x,0.0,RADIO_DESK.z)
	var archive_table:=Vector3(ARCHIVE_TABLE.x,0.0,ARCHIVE_TABLE.z)
	match kind:
		"intro":
			return [_layout_beat(0.0,duration,Vector3(ANCHOR.x,0.0,ANCHOR.z),Vector3(-54.0,1.7,8.0),ANCHOR)]
		"market":
			return [_layout_beat(0.0,duration,slip,slip+Vector3(.12,.42,.55),Vector3(-92.18,.90,-96.72))]
		"school":
			return [_layout_beat(0.0,duration,school,school+Vector3(-1.4,1.55,3.0),school+Vector3(0,1.2,0))]
		"pump":
			if duration>5.2:
				return [
					_layout_beat(0.0,4.6,rig,rig+Vector3(1.69,1.15,1.82),rig+Vector3(0,1.1,.62)),
					_layout_beat(4.6,duration,witness,witness+Vector3(2.05,1.62,-.58),witness+Vector3(0,1.49,0))
				]
			return [_layout_beat(0.0,duration,rig,rig+Vector3(1.69,1.15,1.82),rig+Vector3(0,1.1,.62))]
		"tower":
			if duration>4.8:
				return [
					_layout_beat(0.0,4.0,Vector3(104.8,0,107.0),Vector3(103.2,7.5,109.0),Vector3(111.0,14.0,98.0)),
					_layout_beat(4.0,duration,tape_table,Vector3(3.8,8.3,-132.0),Vector3(0.0,3.2,-177.0))
				]
			return [_layout_beat(0.0,duration,Vector3(104.8,0,107.0),Vector3(103.2,7.5,109.0),Vector3(111.0,14.0,98.0))]
		"last_tape":
			return [_layout_beat(0.0,duration,tape_table,RADIO_DESK+Vector3(.40,.36,.50),RADIO_DESK)]
		"ending_reply":
			return [_layout_beat(0.0,duration,Vector3(ANCHOR.x,0.0,ANCHOR.z),ANCHOR+Vector3(.27,.24,.43),ANCHOR)]
		"ending":
			var table:=archive_table if route=="archive" else tape_table
			var focus:=ARCHIVE_TABLE if route=="archive" else RADIO_DESK
			return [_layout_beat(0.0,duration,table,focus+Vector3(.35,.48,.52),focus)]
	return [_layout_beat(0.0,duration,Vector3(0,0,10),Vector3(0,1.6,13),Vector3(0,1.1,10))]

func _layout_beat(start_time: float, end_time: float, anchor: Vector3, camera: Vector3, focus: Vector3) -> Dictionary:
	return {"start":start_time,"end":end_time,"anchor":anchor,"camera":camera,"focus":focus,"ground_y":0.0}

func _entrance_position(beat: Dictionary, placement: Dictionary) -> Vector3:
	var at:Vector3=placement.get("position",Vector3.ZERO)
	var anchor:Vector3=beat.get("anchor",at)
	var outward:=at-anchor
	outward.y=0.0
	if outward.length_squared()<.01:
		var camera:Vector3=beat.get("camera",anchor+Vector3(0,1.6,3))
		var focus:Vector3=beat.get("focus",anchor)
		outward=focus-camera
		outward.y=0.0
	if outward.length_squared()<.0001: outward=Vector3.FORWARD
	else: outward=outward.normalized()
	var entrance:=at+outward*.82
	entrance.y=at.y
	return entrance

func _layout_positions(beat: Dictionary, entries: Array) -> Dictionary:
	var anchor:Vector3=beat.get("anchor",Vector3.ZERO)
	var camera:Vector3=beat.get("camera",anchor+Vector3(0,1.6,3))
	var focus:Vector3=beat.get("focus",anchor)
	var forward:=focus-camera
	forward.y=0.0
	if forward.length_squared()<0.0001: forward=Vector3.FORWARD
	else: forward=forward.normalized()
	var right:=forward.cross(Vector3.UP)
	if right.length_squared()<0.0001: right=Vector3.RIGHT
	else: right=right.normalized()
	var ground_y:=float(beat.get("ground_y",0.0))
	var camera_distance:=maxf(camera.distance_to(anchor),0.8)
	var cast_scale:=1.0+maxf(0.0,float(entries.size()-5))*0.09
	var spread:=clampf(camera_distance*0.32,1.05,2.10)*minf(cast_scale,1.45)
	var out:={}
	var npc_index:=0
	var echo_index:=0
	for entry:Dictionary in entries:
		var id:=str(entry.actor)
		var category:=str(entry.get("category","npc"))
		var x:=0.0
		var z:=1.0
		match category:
			"party":
				var lane:=float(entry.get("party_index",0))-1.5
				x=lane*spread*0.72
				z=1.48+absf(lane)*0.24
			"primary_npc":
				x=-spread*0.92
				z=0.52
				npc_index+=1
			"echo":
				var echo_side:=1.0 if echo_index%2==0 else -1.0
				x=echo_side*spread*(1.46+0.16*float(echo_index))
				z=1.30+0.38*float(echo_index)
				echo_index+=1
			_:
				var side:=-1.0 if npc_index%2==0 else 1.0
				var row:=int(npc_index/2)
				x=side*spread*(0.98+0.22*float(row))
				z=0.56+0.48*float(row)
				npc_index+=1
		var position:=anchor+right*x+forward*z
		position.y=ground_y
		# Party members open toward the evidence/NPC lane; non-party performers
		# answer toward the party semicircle. Line tracks refine this base blocking.
		var target:=anchor+forward*(0.42 if category=="party" else 1.30)
		target.y=ground_y
		out[id]={"position":position,"yaw":CINEMATIC_ACTORS.yaw_to_face(position,target)}
	return out

func _position_in_layout(placements: Array, beats: Array, id: String, time: float) -> Vector3:
	if placements.is_empty() or id.is_empty(): return Vector3.ZERO
	for i in range(beats.size()):
		var beat:Dictionary=beats[i]
		if time>=float(beat.start) and time<=float(beat.end):
			return placements[i].get(id,{}).get("position",Vector3.ZERO)
	return placements[placements.size()-1].get(id,{}).get("position",Vector3.ZERO)

func _listener_for_dialogue(row: Dictionary, speaker: String, cast_ids: Array) -> String:
	var record:=REDESIGN_STORY.scene_record(str(row.get("source_scene","")))
	var record_lines:Array=record.get("lines",[])
	var chosen_index:=int(row.get("line_index",-1))
	if chosen_index>=0:
		for i in range(chosen_index+1,record_lines.size()):
			var next_id:=str(record_lines[i].get("speaker",""))
			if next_id!=speaker and cast_ids.has(next_id): return next_id
		for i in range(chosen_index-1,-1,-1):
			var previous_id:=str(record_lines[i].get("speaker",""))
			if previous_id!=speaker and cast_ids.has(previous_id): return previous_id
	if speaker in CINEMATIC_ACTORS.PARTY_IDS:
		for id: String in cast_ids:
			if not id in CINEMATIC_ACTORS.PARTY_IDS and id!=speaker: return id
	elif cast_ids.has("ton") and speaker!="ton":
		return "ton"
	for id: String in cast_ids:
		if id!=speaker: return id
	return ""

func _line_action(row: Dictionary, speaker: String) -> String:
	var scene_id:=str(row.get("source_scene",""))
	var channel:=str(row.get("channel",""))
	var text:=str(row.get("text",""))
	var speaker_kind:=CINEMATIC_ACTORS.kind_for_actor(speaker)
	if speaker_kind=="echo":
		return "ghost_stalk_attack" if scene_id=="SCN-A402" else "ghost_emerge_submerge"
	if channel=="radio_live": return "use_handheld"
	if scene_id=="SCN-A308" and speaker=="ton": return "recoil_down_getup"
	var document_scenes:=["SCN-M01","SCN-M02","SCN-M04","SCN-M06","SCN-S01","SCN-S02","SCN-S05","SCN-R05","SCN-A307","SCN-A404"]
	var document_terms:=["บัญชี","ใบรับ","รายงาน","ลายมือ","สมุด","ฟิล์ม","รูป","แผน","หลักฐาน","เทป","ม้วน","ผ้า"]
	if scene_id in document_scenes and _text_has_any(text,document_terms): return "inspect_carry"
	var pump_scenes:=["SCN-PM01","SCN-PM02","SCN-PM03","SCN-PM04","SCN-PM06","SCN-A301","SCN-A305"]
	var machine_terms:=["ปั๊ม","วาล์ว","แผง","กล่อง","บาน","สวิตช์","ไฟ","สาย","กุญแจ","หัวเทป"]
	if scene_id in pump_scenes and (speaker=="ek" or _text_has_any(text,machine_terms)): return "repair_tie"
	var urgent_terms:=["หลบ","รีบ","เร็วเข้า","หยุด","อย่า","ไม่ยอม","ตะโกน"]
	if speaker in CINEMATIC_ACTORS.PARTY_IDS and _text_has_any(text,urgent_terms): return "gesture"
	return ""

func _text_has_any(text: String, needles: Array) -> bool:
	for needle: Variant in needles:
		if text.contains(str(needle)): return true
	return false

func _camera_shot(id: String, start_time: float, end_time: float, camera_from: Vector3, camera_to: Vector3, focus_from: Vector3, focus_to: Vector3, fov_from: float, fov_to: float, coverage: bool = true) -> Dictionary:
	return {"id":id,"start":start_time,"end":end_time,"camera_from":_array3(camera_from),"camera_to":_array3(camera_to),"focus_from":_array3(focus_from),"focus_to":_array3(focus_to),"fov_from":fov_from,"fov_to":fov_to,"coverage":coverage}

func _film_shots(kind: String, duration: float, route: String = "") -> Array:
	var shots:Array=[]
	match kind:
		"intro":
			shots.append(_camera_shot("arrival_wide",0.0,5.8,Vector3(-64,3.2,13),Vector3(-54,1.7,8),Vector3(-43,.68,4),Vector3(-44,.78,3),58,46))
			shots.append(_camera_shot("recorder_close",5.8,12.4,ANCHOR+Vector3(.33,.32,.55),ANCHOR+Vector3(.13,.24,.37),ANCHOR+Vector3(0,.042,0),ANCHOR+Vector3(-.018,.045,0),46,43))
			shots.append(_camera_shot("canal_tape",12.4,17.0,Vector3(-44.37,1.66,10.6),Vector3(-45.01,2.05,8.88),Vector3(-46.52,1.65,-10.0),Vector3(-46.46,1.9,-12.1),60,55))
			shots.append({"id":"return_home","start":17.0,"end":duration})
		"market":
			var counter:=Vector3(-93.7,0,-98.1)
			var slip:=Vector3(-92.18,.90,-96.72)
			var memory_end:=MARKET_MEMORY_START+COMIC_MEMORY.LENGTH
			shots.append(_camera_shot("counter",0.0,4.2,counter+Vector3(-1.2,1.63,3.55),counter+Vector3(.36,1.5,2.84),counter+Vector3(0,1.33,0),counter+Vector3(-.18,1.30,0),54,48))
			shots.append(_camera_shot("receipt",4.2,MARKET_MEMORY_START,slip+Vector3(.12,.42,.55),slip+Vector3(.04,.34,.4),slip,slip+Vector3(.015,.04,-.02),40,36))
			shots.append(_camera_shot("memory_overlay",MARKET_MEMORY_START,memory_end,slip+Vector3(.04,.34,.4),slip+Vector3(.04,.34,.4),slip,slip,36,36,false))
			shots.append(_camera_shot("receipt_return",memory_end,duration,slip+Vector3(.04,.34,.4),slip+Vector3(.28,.49,.84),slip,slip+Vector3(0,.071,0),36,42))
		"school":
			var school:=Vector3(85.0,0,-95.0)
			shots.append(_camera_shot("school_wide",0.0,7.0,school+Vector3(-4.2,2.1,5.2),school+Vector3(-1.4,1.55,3.0),school+Vector3(0,1.2,0),school+Vector3(.2,1.35,-.4),54,47))
			shots.append(_camera_shot("film_frame",7.0,14.0,school+Vector3(.4,1.6,2.5),school+Vector3(.2,1.35,1.45),school+Vector3(0,1.1,-.8),school+Vector3(-.2,1.2,-1.1),43,38))
			shots.append(_camera_shot("register",14.0,duration,school+Vector3(2.2,1.7,-2.2),school+Vector3(3.4,2.4,-4.0),school+Vector3(0,1.2,0),school+Vector3(0,2.0,-4.5),45,52))
		"pump":
			var rig:=Vector3(-105.3,0,90.3)
			var witness:=Vector3(-89.3,0,87.1)
			shots.append(_camera_shot("pump_panel",0.0,4.6,rig+Vector3(2.54,1.56,2.50),rig+Vector3(1.69,1.15,1.82),rig+Vector3(-.12,1.20,.20),rig+Vector3(0,1.1,.62),47,42))
			shots.append(_camera_shot("witness",4.6,duration,witness+Vector3(2.5,1.7,-.72),witness+Vector3(2.05,1.62,-.58),witness+Vector3(0,1.42,0),witness+Vector3(0,1.49,0),42,37))
		"tower":
			shots.append(_camera_shot("tower_reveal",0.0,4.0,Vector3(105,3.8,109),Vector3(103.2,7.5,109),Vector3(111,14,98),Vector3(111,24.5,98),57,49))
			shots.append(_camera_shot("signal_descent",4.0,duration,Vector3(4.8,2.25,-156.5),Vector3(3.55,2.05,-162.0),RADIO_DESK+Vector3(0.0,1.02,0.0),RADIO_DESK+Vector3(-.15,1.12,-.4),47,43))
		"last_tape":
			shots.append(_camera_shot("radio_wide",0.0,3.35,Vector3(3.9,4.25,-153.6),Vector3(3.25,4.2,-155.2),Vector3(-.2,3.1,-174.5),Vector3(-.5,3.1,-174.8),52,50))
			shots.append(_camera_shot("radio_close",3.35,duration,RADIO_DESK+Vector3(.52,.43,.58),RADIO_DESK+Vector3(.40,.36,.50),RADIO_DESK+Vector3(-.04,.07,0),RADIO_DESK+Vector3(-.045,.075,0),45,44))
		"ending_reply":
			shots.append(_camera_shot("ferry_return",0.0,4.25,Vector3(-42.2,2.55,17.5),Vector3(-42.4,2.25,15.4),Vector3(-47.5,1.3,-14.0),Vector3(-47.4,1.4,-14.0),63,60))
			shots.append(_camera_shot("reply_recorder",4.25,10.05,ANCHOR+Vector3(.48,.26,.49),ANCHOR+Vector3(.27,.24,.43),ANCHOR+Vector3(.02,.05,-.037),ANCHOR+Vector3(-.01,.05,-.042),46,44))
			shots.append(_camera_shot("not_broadcast",10.05,duration,Vector3(-47.4,1.7,14.7),Vector3(-47.1,2.25,16.9),Vector3(-45.65,1.25,-28.0),Vector3(-45.45,1.7,-30.0),57,63))
		"ending":
			var at:=ARCHIVE_TABLE if route=="archive" else RADIO_DESK
			shots.append(_camera_shot("morning_wide",0.0,4.15,Vector3(-41.35,2.5,15.1),Vector3(-41.75,4.85,19),Vector3(-47.6,1.25,-11),Vector3(-47.2,2.4,-17),61,70))
			shots.append(_camera_shot("epilogue_table",4.15,9.5,at+Vector3(.68,.53,.65),at+Vector3(.35,.48,.52),at+Vector3(0,.06,0),at+Vector3(0,.085,0),45,43))
			shots.append(_camera_shot("last_house",9.5,duration,Vector3(-15,5.5,-159),Vector3(-20,8.5,-155),Vector3(0,4.2,-176),Vector3(1,7.5,-177),49,55))
	if shots.is_empty(): shots.append({"id":"film","start":0.0,"end":duration})
	return shots

func _process(dt: float) -> void:
	if not running:
		if is_instance_valid(_title_cam) and not _reduced_motion:
			_title_t=fposmod(_title_t+dt,30.)
			_stage_title()
		return
	if film_paused:return
	elapsed=minf(elapsed+dt,total_duration)
	if elapsed>=total_duration:
		_finish(false)
		return
	_stage()

func _input(e: InputEvent) -> void:
	if not running: return
	if e is InputEventKey and e.pressed and not e.echo and e.keycode==KEY_P and allow_local_pause:
		get_viewport().set_input_as_handled();toggle_pause();return
	# Once a player tabs to Pause/Resume or Skip, Enter/Space belong to
	# that control. ESC remains a global skip (or a co-op skip vote).
	if e is InputEventKey and e.keycode in [KEY_SPACE,KEY_ENTER,KEY_KP_ENTER] and is_instance_valid(_overlay):
		var focused:=get_viewport().gui_get_focus_owner()
		if focused is BaseButton and _overlay.is_ancestor_of(focused):return
	if e is InputEventKey and e.pressed and not e.echo and (e.keycode in [KEY_ESCAPE, KEY_SPACE, KEY_ENTER, KEY_KP_ENTER]):
		get_viewport().set_input_as_handled()
		skip()

func toggle_pause()->void:
	if not running or not allow_local_pause:return
	film_paused=not film_paused
	if is_instance_valid(pause_button):pause_button.text=_words("Resume","เล่นต่อ") if film_paused else _words("Pause","พัก")

func skip() -> void:
	if running and (not skip_guard.is_valid() or bool(skip_guard.call())): _finish(true)

func _finish(was_skipped: bool) -> void:
	if not running: return
	running=false
	set_process(false)
	set_process_input(false)
	if is_instance_valid(_return_cam): _return_cam.make_current()
	if is_instance_valid(_actors): _actors.finish(was_skipped)
	_actors=null
	if is_instance_valid(_rig): _rig.queue_free()
	if is_instance_valid(_overlay):
		_overlay.mouse_filter=Control.MOUSE_FILTER_IGNORE
		_overlay.hide()
		_overlay.queue_free()
	_market_memory=null
	_reels.clear()
	_deck=null
	_epilogue_prop=null
	_shot=null
	Input.mouse_mode=_prior_mouse
	finished.emit(_kind,was_skipped)

# Inputs are field-of-view, rail endpoints and where the lens is racked.
func _rail(from: Vector3, to: Vector3, near_mark: Vector3, far_mark: Vector3, f0: float, f1: float, u: float) -> void:
	var s := .56 if _reduced_motion else smoothstep(0.0,1.0,clampf(u,0.0,1.0))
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
	if is_instance_valid(_actors): _actors.evaluate("film_"+_kind,t)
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
			if t>.82: line=_words("KHIM: I hadn’t been home in years. Then Fon sent the tape.","ขิม: ไม่ได้กลับบ้านมาหลายปี จนฝนส่งเทปม้วนนี้มา")
		elif t<12.4:
			if t<8.95: _beat(1,-19.0,"cassette")
			var u := (t-5.8)/6.6
			_rail(ANCHOR+Vector3(.33,.32,.55),ANCHOR+Vector3(.13,.24,.37),ANCHOR+Vector3(0,.042,0),ANCHOR+Vector3(-.018,.045,0),46,43,u)
			if not _reduced_motion: _set_deck_motion(maxf(0.,t-6.08),false)
			label=_words("SIDE A  /  FOUND AT THE PIER","หน้าเอ  /  พบที่ท่าเรือ")
			trace=true
			if t>=9.02 and t<9.38: _beat(6,-24.0,"switch")
			elif t>=9.38 and t<9.90: _beat(7,-25.0,"switch")
			elif t>=10.65 and t<11.40: _beat(8,-22.0,"switch")
			if t>6.2 and t<8.95: line=_words("KHIM: Dad’s recorder still worked.","ขิม: เครื่องอัดของพ่อยังใช้ได้")
			elif t>=9.02: line=_words("[Two knocks. A pause. One more.]","[เคาะสองที เว้นจังหวะ แล้วอีกที]")
		elif t<17.0:
			if t<15.97: _beat(2)
			# The tape continues over the darkness of the same canal. Save
			# the tower reveal for the recovered part of the sentence.
			_rail(Vector3(-44.37,1.66,10.6),Vector3(-45.01,2.05,8.88),Vector3(-46.52,1.65,-10.0),Vector3(-46.46,1.9,-12.1),60,55,(t-12.4)/4.6)
			label=_words("SIDE A  /  FON’S RECORDING","หน้าเอ  /  เสียงบันทึกของฝน")
			if t>12.52 and t<15.97: line=_words("If you hear this, don’t come back to the village…","ถ้าได้ยินเทปนี้ อย่ากลับมาที่หมู่บ้าน…")
			elif t>=15.97:
				_beat(9,-26.0,"switch")
				line=_words("[The tape snags.]","[เทปติด]")
		else:
			_beat(3)
			var m := _return_cam.global_position
			var g := m - _return_cam.global_transform.basis.z * 9.0
			_rail(Vector3(1.6,5.8,2),m,Vector3(-.3,1.9,-10),g,56.0,_return_cam.fov,(t-17.0)/7.0)
			if t>17.15 and t<22.6:
				title=_words("MONSOON","มรสุม")
				label=_words("Voices Across the Water","เสียงจากอีกฝั่ง")
				if t>19.15: line=_words("KHIM: I never heard how that sentence ended.","ขิม: ผมไม่ได้ยินว่าฝนพูดอะไรต่อ")
				a=_fade_in(t-17.15,.9)*(1.0-_fade_in(t-21.8,.8))
	elif _kind=="market":
		label=_words("MALI  /  THE LAST DELIVERY","ป้ามะลิ  /  ของเที่ยวสุดท้าย")
		var counter:=Vector3(-93.7,0,-98.1)
		var slip:=Vector3(-92.18,.90,-96.72)
		var back_to_receipt:=MARKET_MEMORY_START+COMIC_MEMORY.LENGTH
		if t<4.2:
			_beat(0)
			_rail(counter+Vector3(-1.2,1.63,3.55),counter+Vector3(.36,1.5,2.84),counter+Vector3(0,1.33,0),counter+Vector3(-.18,1.30,0),54,48,t/4.2)
			line=_words("KHIM: The rain got to the whole ledger… except this corner.","ขิม: ฝนทำบัญชีเปียกหมด… ยกเว้นตรงมุมนี้")
		elif t<MARKET_MEMORY_START:
			_beat(1)
			_rail(slip+Vector3(.12,.42,.55),slip+Vector3(.04,.34,.4),slip,slip+Vector3(.015,.04,-.02),40,36,(t-4.2)/3.8)
			line=_words("MALI: I folded it over the thumbprint. That was the one thing I wanted to bring back.","ป้าพับกระดาษไว้กันรอยนิ้วมือเปียก นั่นแหละที่ป้าอยากเอากลับมา")
		elif t<back_to_receipt:
			_beat(2)
			_rail(slip+Vector3(.04,.34,.4),slip+Vector3(.04,.34,.4),slip,slip,36,36,0.)
		else:
			_beat(3)
			_rail(slip+Vector3(.04,.34,.4),slip+Vector3(.28,.49,.84),slip,slip+Vector3(0,.071,0),36,42,(t-back_to_receipt)/(total_duration-back_to_receipt))
			line=_words("KHIM: Then why does the warning log say nobody was there?","ขิม: แล้วทำไมสมุดแจ้งเตือนถึงบอกว่าไม่มีใครอยู่ฝั่งนั้นล่ะครับ")
		if is_instance_valid(_market_memory):
			_market_memory.present(t-MARKET_MEMORY_START,_reduced_motion)
			if _market_memory.visible:
				label=""
				line=""
	elif _kind=="school":
		label=_words("YAEM  /  THE FULL FRAME","ครูแย้ม  /  ฟิล์มเต็มกรอบ")
		var school:=Vector3(85.0,0,-95.0)
		if t<7.0:
			_beat(0,-22.0,"switch")
			_rail(school+Vector3(-4.2,2.1,5.2),school+Vector3(-1.4,1.55,3.0),school+Vector3(0,1.2,0),school+Vector3(.2,1.35,-.4),54,47,t/7.0)
			line=_words("YAEM: The wall photograph was cropped for the parents, not for the truth.","ครูแย้ม: รูปบนผนังถูกตัดเพื่อให้ดูเรียบร้อย ไม่ใช่เพราะบ้านพวกนั้นไม่มีจริง")
		elif t<14.0:
			_beat(1)
			_rail(school+Vector3(.4,1.6,2.5),school+Vector3(.2,1.35,1.45),school+Vector3(0,1.1,-.8),school+Vector3(-.2,1.2,-1.1),43,38,(t-7.0)/7.0)
			line=_words("KHIM: Three more stilt houses. And a fourth drawn by a child.","ขิม: มีบ้านใต้ถุนสูงเพิ่มสามหลัง และเด็กวาดอีกหลังไว้ข้างหลัง")
		else:
			_beat(2,-24.0,"cassette")
			_rail(school+Vector3(2.2,1.7,-2.2),school+Vector3(3.4,2.4,-4.0),school+Vector3(0,1.2,0),school+Vector3(0,2.0,-4.5),45,52,(t-14.0)/(total_duration-14.0))
			line=_words("YAEM: The register hid the names nobody came back to ask about.","ครูแย้ม: สมุดชื่อถูกซ่อนไว้เพราะไม่มีใครกลับมาถามหาคนพวกนั้นอีก")
	elif _kind=="pump":
		label=_words("RIT  /  RETURN SIGNAL","ลุงฤทธิ์  /  สัญญาณตอบกลับ")
		var rig:=Vector3(-105.3,0,90.3)
		if t<4.6:
			_beat(0,-25.0,"switch")
			_rail(rig+Vector3(2.54,1.56,2.50),rig+Vector3(1.69,1.15,1.82),rig+Vector3(-.12,1.20,.20),rig+Vector3(0,1.1,.62),47,42,t/4.6)
			line=_words("RIT: I heard the switch click. I ticked the box.","ลุงฤทธิ์: ผมได้ยินสวิตช์ดัง ก็เลยขีดว่ารับแล้ว")
		else:
			_beat(1)
			var witness:=Vector3(-89.3,0,87.1)
			_rail(witness+Vector3(2.5,1.7,-.72),witness+Vector3(2.05,1.62,-.58),witness+Vector3(0,1.42,0),witness+Vector3(0,1.49,0),42,37,(t-4.6)/5.)
			line=_words("RIT: I never heard the house on the far bank answer.","ลุงฤทธิ์: แต่ผมไม่เคยได้ยินบ้านฝั่งโน้นตอบกลับมาเลย")
	elif _kind=="tower":
		if t<4.0:
			_beat(0,-20.0,"switch")
			_rail(Vector3(105,3.8,109),Vector3(103.2,7.5,109),Vector3(111,14,98),Vector3(111,24.5,98),57,49,t/4.0)
			if t>.5: line=_words("Not a new message. The end of the old one.","ไม่ใช่ข้อความใหม่ แต่เป็นท้ายประโยคที่ขาดไป")
		else:
			_beat(1)
			_rail(Vector3(4.8,2.25,-156.5),Vector3(3.55,2.05,-162.0),RADIO_DESK+Vector3(0.0,1.02,0.0),RADIO_DESK+Vector3(-.15,1.12,-.4),47,43,(t-4.0)/4.3)
			line=_words("FON, ON TAPE: “…by the lower pier.” Take the high road to the bell.","ฝน (ในเทป): “…ทางท่าล่าง” ให้ใช้ทางเส้นบนไปถึงหอระฆัง")
	elif _kind=="last_tape":
		# No voice track: the tape motor/key and a still, readable caption
		# bear the scene. The receiver is Khim; the private recording is Kla's.
		label=_words("KLA  /  PRIVATE TAPE","กล้า  /  เทปส่วนตัว")
		var at:=RADIO_DESK
		if t<3.35:
			_beat(0)
			_rail(Vector3(3.9,4.25,-153.6),Vector3(3.25,4.2,-155.2),Vector3(-.2,3.1,-174.5),Vector3(-.5,3.1,-174.8),52.,50.,t/3.35)
		else:
			_rail(at+Vector3(.52,.43,.58),at+Vector3(.40,.36,.50),at+Vector3(-.04,.07,0),at+Vector3(-.045,.075,0),45.,44.,minf((t-3.35)/8.4,1.))
			if t<4.35:
				_beat(1,-23.0,"cassette")
				line=_words("[Tape motor starts.]","[มอเตอร์เครื่องเล่นเทปเริ่มหมุน]")
			elif t<6.0:
				line=_words("KHIM: Kla?","ขิม: กล้าเหรอ")
			elif t<12.6:
				label=_words("KLA  /  ENGLISH TRANSLATION","กล้า  /  เสียงในเทป")
				line=_words(KLA_FINAL_EN,KLA_FINAL_TH)
			elif t<14.1:
				_beat(2,-26.0,"switch")
				line=_words("[The tape stops.]","[เทปหยุดหมุน]")
			_set_deck_motion(clampf(t-3.55,0.,9.04),t>=12.60)
	elif _kind=="ending_reply":
		# Return to the same ferry. From side B, Khim chooses to speak
		# rather than replay the private message for the village.
		label=_words("SIDE B  /  KHIM’S REPLY","หน้าบี  /  เสียงตอบของขิม")
		if t<4.25:
			_beat(0)
			_rail(Vector3(-42.2,2.55,17.5),Vector3(-42.4,2.25,15.4),Vector3(-47.5,1.3,-14.0),Vector3(-47.4,1.4,-14.0),63.,60.,t/4.25)
		elif t<10.05:
			if t<9.45: _beat(1,-23.0,"cassette")
			_rail(ANCHOR+Vector3(.48,.26,.49),ANCHOR+Vector3(.27,.24,.43),ANCHOR+Vector3(.02,.05,-.037),ANCHOR+Vector3(-.01,.05,-.042),46.,44.,(t-4.25)/5.80)
			_set_deck_motion(clampf(t-4.5,0.,4.95),t>=9.45)
			if t<5.65: line=_words("[Record key clicks.]","[เสียงกดปุ่มอัด]")
			elif t<9.45: line=_words("KHIM: I made it home, Kla.","ขิม: พี่กลับถึงบ้านแล้วนะ กล้า")
			else: _beat(2,-26.0,"switch")
		else:
			_beat(3)
			_rail(Vector3(-47.4,1.7,14.7),Vector3(-47.1,2.25,16.9),Vector3(-45.65,1.25,-28.0),Vector3(-45.45,1.7,-30.0),57.,63.,(t-10.05)/3.75)
			label=_words("FOR KLA  /  NOT FOR BROADCAST","ถึงกล้า  /  ไม่ออกอากาศ")

	else:
		label=_words("SIDE B  /  THE MORNING AFTER","หน้าบี  /  เช้าวันถัดมา")
		var at:=ARCHIVE_TABLE if _route=="archive" else RADIO_DESK
		if t<4.15:
			_beat(0)
			_rail(Vector3(-41.35,2.5,15.1),Vector3(-41.75,4.85,19),Vector3(-47.6,1.25,-11),Vector3(-47.2,2.4,-17),61,70,t/4.15)
			if t>.45: line=_words("KHIM: The last house heard us. The canal is quiet now.","ขิม: บ้านท้ายคลองได้ยินเราแล้ว ตอนนี้ทั้งคลองเงียบลง")
		elif t<9.5:
			_beat(1,-25.0,"cassette" if _route=="silence" else "switch")
			_rail(at+Vector3(.68,.53,.65),at+Vector3(.35,.48,.52),at+Vector3(0,.06,0),at+Vector3(0,.085,0),45,43,(t-4.15)/5.35)
			match _route:
				"archive":
					line=_words("FON: Leave the edges. That’s my house, behind the mango tree.","ฝน: อย่าตัดขอบนะ ตรงหลังต้นมะม่วงนั่นบ้านฉัน")
				"witness":
					line=_words("VOICE FROM ACROSS THE CANAL: The high road. All of us heard.","เสียงจากอีกฝั่งคลอง: ใช้ทางเส้นบน พวกเราได้ยินกันครบแล้ว")
				"silence":
					line=_words("FON: My mother’s tape comes home with me. Thank you.","ฝน: เทปแม่ฉันขอเอากลับบ้านนะ ขอบใจมาก")
				_:
					line=_words("FON, LIVE: Ban Tha Khit, this is Fon. Is the last house with us?","ฝน ออกอากาศสด: บ้านท่าขีด นี่ฝนนะ บ้านท้ายคลองได้ยินไหม")
		else:
			_beat(2)
			_rail(Vector3(-15,5.5,-159),Vector3(-20,8.5,-155),Vector3(0,4.2,-176),Vector3(1,7.5,-177),49,55,(t-9.5)/3.7)
			if _route=="archive": line=_words("[The full photograph is pinned above the market table.]","[ภาพเต็มถูกหนีบไว้เหนือโต๊ะตลาด]")
			elif _route=="silence": line=_words("[The tape stops. The morning carries on.]","[เทปหยุดหมุน เช้าวันใหม่ยังดำเนินต่อ]")
			elif _route=="witness": line=_words("KHIM: Good. That’s the part I wanted on tape.","ขิม: ดีแล้ว นี่แหละที่อยากบันทึกไว้")
			else: line=_words("VOICE FROM THE LAST HOUSE: We’re here.","เสียงจากบ้านท้ายคลอง: พวกเราอยู่นี่")

	if is_instance_valid(_actors) and not _actors.active_lines.is_empty() and not (is_instance_valid(_market_memory) and _market_memory.visible):
		var active_line:Dictionary=_actors.active_lines[_actors.active_lines.size()-1]
		var speaker_id:=str(active_line.get("actor",""))
		var prefix:=_speaker_name(speaker_id)
		var channel:=str(active_line.get("channel",""))
		if not channel.is_empty(): prefix+=" · "+_channel_name(channel)
		line=prefix+": "+str(active_line.get("text",""))
		var scene_title:=str(active_line.get("scene",""))
		if not scene_title.is_empty(): label=scene_title
	_phase.text=label
	_phase.modulate.a=a
	_head.text=title
	_head.modulate.a=a
	_line.text=line
	_w.visible=trace
	if trace and not _reduced_motion:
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
	_band(0,.077) # Phase and controls only; no backing behind spoken captions.
	_phase=_label(15,GOLD,HORIZONTAL_ALIGNMENT_LEFT)
	_anchors(_phase,.036,0,.78,.077)
	_line=_label(24,IVORY,HORIZONTAL_ALIGNMENT_CENTER)
	_anchors(_line,.07,.873,.93,.978)
	_line.add_theme_color_override("font_outline_color",Color("#081316"))
	_line.add_theme_constant_override("outline_size",7)
	_line.add_theme_constant_override("shadow_outline_size",8)
	_line.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	_head=_label(60,IVORY,HORIZONTAL_ALIGNMENT_CENTER)
	_anchors(_head,.03,.382,.97,.56)
	_w=RecordingTrace.new()
	_w.mouse_filter=Control.MOUSE_FILTER_IGNORE
	_overlay.add_child(_w)
	_anchors(_w,.37,.808,.63,.852)
	if _kind=="market":
		_market_memory=COMIC_MEMORY.new()
		_market_memory.localized_th=_thai;_market_memory.tune=typeface
		_overlay.add_child(_market_memory)
		_market_memory.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_market_memory.hide()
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
	if allow_local_pause:
		pause_button=Button.new();pause_button.name="PauseFilm";pause_button.text=_words("Pause","พัก");pause_button.flat=true
		pause_button.add_theme_font_override("font",typeface);pause_button.add_theme_font_size_override("font_size",19)
		_overlay.add_child(pause_button);_anchors(pause_button,1,0,1,0);pause_button.offset_left=-226;pause_button.offset_right=-122;pause_button.offset_top=2;pause_button.offset_bottom=48
		pause_button.pressed.connect(toggle_pause)

# A real analogue field recorder propped on the cross-bench of the middle skiff.
# Lens, shadow and parallax come from the same 3D scene as the playable village.
func _build_recorder(inscription: String = "") -> void:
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
	_mark(_deck,Vector3(-.032,.048,-.044),_words("FON  /  SIDE A","ฝน  /  หน้าเอ") if inscription.is_empty() else inscription,.00058)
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

func _build_epilogue() -> void:
	var at:=ARCHIVE_TABLE if _route=="archive" else RADIO_DESK
	_epilogue_prop=Node3D.new();_rig.add_child(_epilogue_prop)
	_epilogue_prop.position=at
	var teak:=_material("#60382e")
	var ink:=_material("#3b3835")
	var brass:=_material("#bb9871",.33)
	var card:=_material("#e8cd9c")
	_box(_epilogue_prop,Vector3(0,-.055,0),Vector3(1.45,.10,.98),teak)
	for plank in range(6):
		_box(_epilogue_prop,Vector3(0,-.002,(plank-2.5)*.16),Vector3(1.44,.008,.152),teak)
	for x:float in [-.56,.56]:
		for z:float in [-.36,.36]: _box(_epilogue_prop,Vector3(x,-.74,z),Vector3(.09,1.4,.09),teak)
	if _route=="archive":
		var mat:=_material("#fff3d8")
		mat.albedo_texture=preload("res://assets/ui/market-print.svg")
		_box(_epilogue_prop,Vector3(0,.019,0),Vector3(.57,.022,.38),card)
		var print_mesh:=PlaneMesh.new();print_mesh.size=Vector2(.538,.354)
		var sheet:=MeshInstance3D.new();sheet.mesh=print_mesh;sheet.material_override=mat
		_epilogue_prop.add_child(sheet);sheet.position=Vector3(0,.032,0)
		for x:float in [-.218,.224]:
			var clip:=_box(_epilogue_prop,Vector3(x,.039,-.154),Vector3(.037,.018,.041),brass)
			clip.rotation.y=-x*.65
		var slip:=_box(_epilogue_prop,Vector3(-.31,.012,.12),Vector3(.14,.005,.18),card)
		slip.rotation.y=.35
	elif _route=="silence":
		_build_recorder();_deck.position=at+Vector3(0,.034,0)
		_deck.rotation.y=.11
		_box(_epilogue_prop,Vector3(0,.012,0),Vector3(.57,.017,.39),card)
		_mark(_epilogue_prop,Vector3(0,.022,.155),_words("PRIVATE  /  RETURN TO FON","ส่วนตัว  /  คืนให้ฝน"),.0006)
	else:
		_box(_epilogue_prop,Vector3(0,.083,0),Vector3(.31,.16,.235),ink)
		_box(_epilogue_prop,Vector3(0,.172,0),Vector3(.281,.012,.204),brass)
		_disc(_epilogue_prop,Vector3(-.04,.183,-.012),.055,.014,ink)
		_disc(_epilogue_prop,Vector3(-.04,.205,-.012),.013,.038,brass)
		_disc(_epilogue_prop,Vector3(-.04,.267,-.012),.036,.046,ink)
		for tick in 7:
			_box(_epilogue_prop,Vector3(-.063+tick*.0074,.292,-.012),Vector3(.0016,.001,.036),brass)
		var on_air:=_material("#dc604c")
		on_air.emission_enabled=true;on_air.emission=Color("#c53b20");on_air.emission_energy_multiplier=.70
		_disc(_epilogue_prop,Vector3(.10,.186,.019),.014,.009,on_air)
		_mark(_epilogue_prop,Vector3(.043,.185,.064),_words("LIVE / 04","สด / ๐๔"),.00065)
	var practical:=OmniLight3D.new();_epilogue_prop.add_child(practical)
	practical.position=Vector3(.46,.62,.1);practical.light_color=Color("#ffd4ae")
	practical.light_energy=.72;practical.omni_range=1.9
	practical.shadow_enabled=false

func _set_deck_motion(progress: float, end: bool) -> void:
	if _reduced_motion: return
	if end:
		if _stop_reel_at<=0.: _stop_reel_at=progress
		progress=_stop_reel_at
	for j in _reels.size():
		_reels[j].rotation.y=-progress*(2.42 if j==0 else 2.08)

func _build_last_tape() -> void:
	_epilogue_prop=Node3D.new();_rig.add_child(_epilogue_prop)
	_epilogue_prop.position=RADIO_DESK
	var teak:=_material("#6f4633")
	var endgrain:=_material("#604332")
	var envelope:=_material("#c6b28c")
	_box(_epilogue_prop,Vector3(0,-.049,0),Vector3(1.18,.075,.81),endgrain)
	for i in range(5):
		_box(_epilogue_prop,Vector3(0,-.004,-.314+i*.157),Vector3(1.18,.009,.153),teak)
	for x:float in [-.49,.49]:
		_box(_epilogue_prop,Vector3(x,-.696,0),Vector3(.07,1.32,.69),teak)
	_box(_epilogue_prop,Vector3(-.18,.004,-.10),Vector3(.39,.006,.29),envelope).rotation.y=-.17
	_build_recorder(_words("KLA  /  SIDE B","กล้า  /  หน้าบี"))
	_deck.position=RADIO_DESK+Vector3(0,.052,0)
	_deck.rotation.y=-.12
	_house_key(_epilogue_prop,Vector3(.15,.016,-.052))

func _build_reply() -> void:
	_build_recorder(_words("FOR KLA  /  B","ถึงกล้า  /  บี"))
	_deck.rotation.y=-.03
	_house_key(_deck,Vector3(-.193,-.005,.028))

func _house_key(parent: Node3D, at: Vector3) -> void:
	# One repeated, readable object gives the return-to-home line a physical image.
	var base:=Node3D.new();parent.add_child(base);base.position=at;base.rotation.y=-.43
	var worn:=_material("#9a8057",.36)
	var occluded:=_material("#61412b")
	_disc(base,Vector3.ZERO,.025,.005,worn)
	_disc(base,Vector3(0,.003,0),.010,.001,occluded)
	_box(base,Vector3(.046,0,0),Vector3(.051,.004,.015),worn)
	for i in 3:
		_box(base,Vector3(.041+i*.012,0,.009),Vector3(.006,.004,.009 if i==0 else .005),worn)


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

# A damp folded delivery slip with a brass token holding the original down.
func _build_receipt()->void:
	var exhibit:=Node3D.new();exhibit.name="MarketDeliveryReceipt";_rig.add_child(exhibit);exhibit.position=Vector3(-92.18,.90,-96.72)
	var wood:=_material("#66513c");var paper:=_material("#c9ba92");var ink:=_material("#64584e")
	_box(exhibit,Vector3(0,-.065,0),Vector3(.55,.11,.42),wood)
	for x:float in [-.22,.22]:
		for z:float in [-.15,.15]:_box(exhibit,Vector3(x,-.49,z),Vector3(.035,.85,.035),wood)
	_box(exhibit,Vector3(0,0,0),Vector3(.32,.004,.22),paper)
	var flap:=_box(exhibit,Vector3(0,.022,-.055),Vector3(.32,.003,.10),paper);flap.rotation.x=-.40
	var rule:=_material("#748989");var red:=_material("#a1654d");var blue:=_material("#324a61")
	for n in 4:_box(exhibit,Vector3(-.015,.004,.013+n*.019),Vector3(.253,.001,.001),rule)
	for x in [-.12,-.059,.041,.103]:_box(exhibit,Vector3(x,.004,.045),Vector3(.001,.001,.066),rule)
	_mark(exhibit,Vector3(-.077,.005,.010),"2547",.00039)
	_mark(exhibit,Vector3(-.083,.006,.036),"03",.00055)
	_mark(exhibit,Vector3(-.007,.006,.035),"FERRY",.00035)
	for row in 2:
		var start:=Vector3(-.048,.006,.061+row*.013)
		for j in 11:
			var f:=float(j);var xs:=.007*f
			var pa:=start+Vector3(xs,0,sin(f*1.7+row)*.005-f*.0004)
			var pb:=start+Vector3(xs+.007,0,sin((f+1.)*1.7+row)*.005-(f+1.)*.0004)
			_inkline(exhibit,pa,pb,.0016,blue)
	# Perforation, faded ink seal and handwritten corrections form three separate layers.
	for i in 18:_box(exhibit,Vector3(-.151+i*.0168,.005,.094),Vector3(.007,.001,.0014),ink)
	var center:=Vector3(.073,.006,.050)
	for i in 23:
		var a:=TAU*i/24.;var b:=TAU*(i+1)/24.
		_inkline(exhibit,center+Vector3(cos(a)*.027,0,sin(a)*.015),center+Vector3(cos(b)*.027,0,sin(b)*.015),.0014,red)
	_mark(exhibit,center+Vector3.UP*.002,"04",.00046)
	var brass:=_material("#b59055",.48);var patina:=_material("#68563d",.32)
	var coin:=Vector3(.116,.010,-.011)
	_disc(exhibit,coin,.032,.010,patina);_disc(exhibit,coin+Vector3.UP*.005,.030,.003,brass)
	for i in 18:
		var a:=TAU*i/18.;var ridge:=_box(exhibit,coin+Vector3(cos(a)*.027,.007,sin(a)*.027),Vector3(.002,.001,.004),patina);ridge.rotation.y=-a
	_mark(exhibit,coin+Vector3.UP*.009,"๒",.00052)
	var lamp:=OmniLight3D.new();exhibit.add_child(lamp);lamp.position=Vector3(-.42,.62,.22);lamp.omni_range=1.6;lamp.light_energy=.42;lamp.light_color=Color("#ffdaae")
func _inkline(p:Node3D,a:Vector3,b:Vector3,width:float,mat:Material)->void:
	var d:=b-a
	var line:=_box(p,(a+b)*.5,Vector3(d.length(),.0006,width),mat)
	line.rotation.y=-atan2(d.z,d.x)
