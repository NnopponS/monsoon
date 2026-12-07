extends Node3D

const P = preload("res://player.gd")
const W = preload("res://world.gd")
const R = preload("res://rpg.gd")
const H = preload("res://hud.gd")
const E = preload("res://echo.gd")
const A = preload("res://atmosphere.gd")
const I = preload("res://instrument.gd")
const G = preload("res://gear.gd")
const C = preload("res://captions.gd")
const V = preload("res://weather.gd")
const CL = preload("res://classes.gd")
const ST = preload("res://story_arc.gd")
const NT = preload("res://narrative_text.gd")
const NS = preload("res://narrative_progress.gd")
const NP = preload("res://narrative_props.gd")
const SAL = preload("res://salvage.gd")
const CASE = preload("res://salvage_case.gd")
const QR = preload("res://quest_routes.gd")
const CG = preload("res://coop_game.gd")
const Q = preload("res://quest_data.gd")
const SPOTS = {
	"hub":Vector3(0,0,0),"market":Vector3(-85,0,-85),"school":Vector3(85,0,-95),
	"pump":Vector3(-95,0,80),"tower":Vector3(95,0,95),"finale":Vector3(0,0,-155)
}
const PROVINCES = ["market","school","pump","tower"]
const LABELS = {"hub":["ศาลาริมทาง","Roadside Shelter"],"market":["ตลาดริมน้ำ","Riverside Market"],"school":["โรงเรียนเก่า","Old School"],"pump":["โรงสูบน้ำ","Pump House"],"tower":["หอกระจายข่าว","Radio Tower"],"finale":["ท่าน้ำปลายคลอง","Canal Landing"]}
const BRASS = Color("#ffbf73")
const MINT = Color("#91f0d1")
const VIOLET = Color("#bca4ee")
var world: Node3D
var valley_light: Node3D
var player: CharacterBody3D
var ui: CanvasLayer
var coop:Node
var normal_save_path := ""
var pad_used := false
var pad_type := "xbox"
var sound: Node
var recorder: Node3D
var subtitles: CanvasLayer
var merchant: Node3D
var areas: Node3D
var active_area := ""
var site_live: Dictionary = {}
var film: CanvasLayer
var film_camera: Camera3D
var film_after := "play"
var film_data: Dictionary = {}
var equipped := "recorder"
var selected_class := "listener"
var story_choice_open := false
var narrative_active := ""
var salvage_id := ""
var salvage_state:Dictionary = {}
var narrative_art
var entering_signal := false
var return_pattern:Array[String] = []
var final_tape_played := false
var remote_film_active := false
const NARRATIVE_REGIONS := {"ack":"pump","far_shore":"market","childhood":"school","kla":"market","father":"pump","fon":"tower","recordings":"finale"}
var recon_active := ""
var rpg = R.new()
var encounter_root := Node3D.new()
var interact_root := Node3D.new()
var live: Array[Node3D] = []
var nodes: Array[Dictionary] = []
var progress: Dictionary = {}
var lang := "th"
var screen := "title"
var hp := 100.0
var energy := 100.0
var cooldown := 0.0
var time_played := 0.0
var update_clock := 0.0
var save_clock := 0.0
var closest: Dictionary = {}
var nearest_region := "hub"
var final_wave := 0
var final_alive := 0
var replay_context := false
var opened := false
var game_stats: Dictionary = {}
var legacy_back := "title"
var help_from := "title"
var browser_playtest = null

func _ready() -> void:
	DisplayServer.window_set_title("MONSOON: Voices Across the Water")
	rpg.load_game()
	world = W.new()
	add_child(world)
	world.build_world()
	if ResourceLoader.exists("res://areas.gd"):
		var area_script: Script=load("res://areas.gd")
		if area_script!=null and area_script.can_instantiate():
			areas=area_script.new()
			add_child(areas)
			areas.build_sites(23917)
	narrative_art=NP.new()
	add_child(narrative_art)
	narrative_art.build()
	add_child(interact_root)
	add_child(encounter_root)
	sound = A.new()
	add_child(sound)
	subtitles=C.new()
	add_child(subtitles)
	sound.heard.connect(subtitles.note)
	if ResourceLoader.exists("res://merchant.gd"):
		merchant=load("res://merchant.gd").new()
		add_child(merchant)
		merchant.position=Vector3(-3.4,0,5.2)
	if ResourceLoader.exists("res://cinematic.gd") and DisplayServer.get_name()!="headless":
		film=load("res://cinematic.gd").new()
		add_child(film)
		film.finished.connect(_film_ended)
		film.skip_guard=_request_film_skip
		if film.has_signal("cue_requested"): film.connect("cue_requested",func(id:String,db:float): sound.cue(id,db))
	player = P.new()
	add_child(player)
	player.position = Vector3(0, 1.1, 12)
	valley_light=V.new()
	add_child(valley_light)
	valley_light.install(world,player)
	recorder = I.new()
	player.camera.add_child(recorder)
	recorder.hide()
	player.use_request.connect(_interact)
	player.pulse_request.connect(_pulse)
	player.took_step.connect(func(): sound.footstep(_step_surface(player.global_position)))
	player.dashed.connect(func(): sound.cue("dash",-12.0))
	ui = H.new()
	add_child(ui)
	ui.action.connect(_action,CONNECT_DEFERRED)
	if ui.has_signal("touch_axes"): ui.connect("touch_axes",_touch_axes)
	ui.set_language(lang)
	_install_pad_menu()
	coop=CG.new()
	add_child(coop)
	coop.install(self)
	normal_save_path=rpg.save_path
	_setup_web_playtest()
	_title()

func _setup_web_playtest() -> void:
	if not OS.has_feature("web") and OS.get_name().to_lower() != "web": return
	var target = JavaScriptBridge.get_interface("window")
	if target == null: return
	var query := String(target.location.search)
	if not query.trim_prefix("?").split("&").has("playtest=1"): return
	browser_playtest = target

func _playtest_snapshot() -> void:
	if browser_playtest == null: return
	var p: Vector3 = player.position
	var visible_targets: Array = []
	for o in nodes:
		if is_instance_valid(o.decor) and o.decor.visible: visible_targets.append([o.id,o.position.x,o.position.z])
	var state:Dictionary={"screen":screen,"x":p.x,"y":p.y,"z":p.z,"heading":player.yaw,"hp":hp,"energy":energy,"level":rpg.level,"skill_points":rpg.skill_points,"restored":_restored(),"final_wave":final_wave,"active_echoes":_alive_at(nearest_region),"objective":_objective(),"targets":visible_targets,"area_count":areas.SITES.size() if is_instance_valid(areas) else 0,"caption":subtitles.phrase.text if is_instance_valid(subtitles.plate) and subtitles.plate.visible else "","intro_elapsed":film.elapsed if is_instance_valid(film) and screen=="cinematic" else 0,"gear":equipped,"balance":rpg.fragments,"music_track":"monsoon" if sound.music.stream!=null and sound.music.stream==sound.clips.get("monsoon") else "fallback","music_playing":sound.music.playing}
	if ui.has_method("playtest_button_center"):
		state["start_button_center"]=ui.playtest_button_center("new")
		state["skill_button_center"]=ui.playtest_button_center("buy_skill","echo")
		state["shop_back_center"]=ui.playtest_button_center("resume")
		state["coop_menu_center"]=ui.playtest_button_center("coop_menu")
		state["coop_host_center"]=ui.playtest_button_center("coop_host")
		state["coop_join_center"]=ui.playtest_button_center("coop_join")
	state["music_track"]=sound.score_key if not sound.score_key.is_empty() else state["music_track"]
	state["music_stage"]=sound.current_mood
	state["recorded_field_bed"]=sound.bed_name
	state["recorded_effect_count"]=sound.FIELD_KEYS.size()
	state["party_note"]=String(coop.note) if is_instance_valid(coop) else ""
	state["party_status"]=coop.state if is_instance_valid(coop) else "idle"
	state["room_code"]=coop.code if is_instance_valid(coop) else ""
	state["party_peers"]=coop.peers.size() if is_instance_valid(coop) else 0
	state["class"]=selected_class
	state["controller_active"]=pad_used
	state["controller_type"]=pad_type
	var remote:Array=[]
	if is_instance_valid(coop):
		for id in coop.peers:
			var p0:Node3D=coop.peers[id]
			if is_instance_valid(p0): remote.append([id,p0.position.x,p0.position.z])
	state["remote_poses"]=remote
	browser_playtest.__LAST_NIGHT_TEST_STATE__=JSON.stringify(state)

func _touch_axes(move: Vector2, look: Vector2) -> void:
	player.touch_move=move
	player.touch_look=look

func t(th: String, en: String) -> String:
	return th if lang == "th" else en

func loc(id: String) -> String:
	var x: Array = LABELS.get(id, LABELS["hub"])
	return x[0] if lang == "th" else x[1]

func _title() -> void:
	var invite: Dictionary = coop.menu() if is_instance_valid(coop) else {}
	_screen("title",{"continue":rpg.has_save() and rpg.active,"can_continue":rpg.has_save() and rpg.active,"shards":rpg.bank,"seed":rpg.run_seed,"subtitle":t("บ้านท่าขีด · พ.ศ. ๒๕๔๗","Ban Tha Khit · 2004"),"role":CL.get_role(selected_class).get(lang,""),"invite_code":invite.get("invite_code","")})

func _screen(name: String, data: Dictionary = {}) -> void:
	if name=="help": help_from=screen
	screen = name
	ui.visible=name!="cinematic"
	if is_instance_valid(subtitles): subtitles.visible = name=="play"
	if is_instance_valid(valley_light) and name in ["title","ending","death"]: valley_light.mood(name=="ending")
	player.active = name == "play"
	if is_instance_valid(recorder): recorder.visible=player.active
	if player.active:
		if opened:
			player.capture()
	else:
		player.release()
	encounter_root.process_mode = Node.PROCESS_MODE_INHERIT if (player.active or (is_instance_valid(coop) and coop.host())) else Node.PROCESS_MODE_DISABLED
	if is_instance_valid(film) and film.has_method("title_loop"):
		if name in ["title","coop"]:
			film.title_loop(player.camera)
			data["animated_title"]=true
		elif film.has_method("stop_title_loop"):
			film.stop_title_loop()
	ui.show_screen(name,data)
	if pad_used and name not in ["play","cinematic"]: _focus_pad.call_deferred()
	if is_instance_valid(coop): coop._refresh_ui()
	_status()

func _action(id: String, arg: String) -> void:
	match id:
		"new","retry":
			if is_instance_valid(coop) and coop.guest():
				coop.net.send("respawn",{})
				_new(true)
			else: _new()
		"continue": _continue()
		"resume","close","play":
			if screen == "help" and help_from == "title":
				_title()
				return
			if screen == "legacy":
				if legacy_back == "title": _title()
				else: _screen(legacy_back,{"title":t("พักก่อนเริ่มคืนใหม่","Rest before the next night"),"shards":rpg.bank})
			elif screen not in ["title","death","ending"]: _screen("play")
		"map": _toggle("map")
		"skills": _toggle("skills")
		"pause": _toggle("pause")
		"help": _screen("help",{"back":screen})
		"captions":
			subtitles.enabled=not subtitles.enabled
			_screen("pause",{"captions":subtitles.enabled})
		"gear": _show_gear()
		"classes": _class_picker()
		"pick_class":
			if String(CL.get_role(arg).id)==arg:
				selected_class=arg
				_title()
		"talk": _dialogue_choice()
		"equip": _equip(arg); _screen("play")
		"buy": _buy(arg)
		"skip":
			if screen=="cinematic":
				if is_instance_valid(film) and film.has_method("skip"): film.skip()
				else: _film_ended("",true)
		"quit_to_title","title","menu":
			if rpg.active: _write()
			if is_instance_valid(coop) and (coop.host() or coop.guest()): _leave_coop()
			_title()
		"coop_menu":
			_screen("coop",coop.menu())
		"coop_host":
			coop.start_host()
		"coop_join":
			coop.join_by(arg if not arg.is_empty() else String(coop.menu().invite_code))
		"coop_copy":
			coop.copy()
		"coop_leave":
			_leave_coop()
			_title()
		"language":
			if arg in ["th","en"]:
				lang = arg
				subtitles.language=lang
				ui.set_language(lang)
				narrative_art.set_language(lang)
				for o in nodes:
					if o.kind=="narrative": o.title=NT.clue(o.id,lang).title
				if screen == "title": _title()
				else: _screen(screen)
		"legacy":
			legacy_back = screen
			_screen("legacy")
		"mute":
			AudioServer.set_bus_mute(0,not AudioServer.is_bus_mute(0))
			if ui.has_method("set_muted"): ui.set_muted(AudioServer.is_bus_mute(0))
		"buy_skill":
			if screen=="legacy":
				if rpg.buy_legacy(arg): sound.cue("switch")
				_status()
				return
			if rpg.buy_skill(arg):
				sound.cue("switch")
				var stats: Dictionary = _stats()
				hp = minf(float(stats.get("max_hp",100.0)),hp + 8.0)
				_apply_stats()
				_write()
			_status()
		"buy_legacy":
			if rpg.buy_legacy(arg): sound.cue("switch")
			_status()
		"choice":
			if not salvage_id.is_empty():
				_salvage_choice(arg)
			elif not narrative_active.is_empty():
				_narrative_answer(arg)
			elif not recon_active.is_empty():
				_recon_answer(arg)
			elif story_choice_open:
				story_choice_open=false
				if arg in ["listen","preserve"]:
					progress["stance"]=arg
					_write()
				_show_shop()
			else: _end(arg)
		"interact": _interact()
		"pulse": _pulse()
		"jump": player.leap()
		"dash": player.sprint()

func _toggle(name: String) -> void:
	if screen in ["title","ending","death","choice"]: return
	if screen == name:
		_screen("play")
	else:
		if screen == "play": _write()
		_screen(name)

func _install_pad_menu() -> void:
	if player.has_signal("controller_used"):
		player.connect("controller_used",_pad_seen)
	Input.joy_connection_changed.connect(_pad_connection_changed)
	var keys:Dictionary={"ui_accept":JOY_BUTTON_A,"ui_up":JOY_BUTTON_DPAD_UP,"ui_down":JOY_BUTTON_DPAD_DOWN,"ui_left":JOY_BUTTON_DPAD_LEFT,"ui_right":JOY_BUTTON_DPAD_RIGHT}
	for id in keys:
		if not InputMap.has_action(id): InputMap.add_action(id)
		var exists:=false
		for old in InputMap.action_get_events(id):
			if old is InputEventJoypadButton and int(old.button_index)==int(keys[id]):exists=true
		if not exists:
			var e:=InputEventJoypadButton.new()
			e.device=-1
			e.button_index=int(keys[id])
			InputMap.action_add_event(id,e)
	var now:=Input.get_connected_joypads()
	if now.size()>0:_pad_seen(now[0])

func _pad_connection_changed(device:int, connected:bool) -> void:
	if connected:
		_pad_seen(device)
	elif Input.get_connected_joypads().is_empty():
		pad_used=false
		_status()

func _pad_seen(device:int) -> void:
	if device<0: return
	var n:=Input.get_joy_name(device).to_lower()
	var next:="ps" if n.contains("dualsense") or n.contains("dualshock") or n.contains("playstation") else "xbox"
	var changed:=not pad_used or next!=pad_type
	pad_type=next
	pad_used=true
	if changed:
		_status()
		_focus_pad.call_deferred()

func _focus_pad() -> void:
	if is_instance_valid(ui) and ui.has_method("focus_pad_menu") and screen not in ["play","cinematic"]:
		ui.focus_pad_menu()

func _input(event:InputEvent) -> void:
	if event is InputEventJoypadButton and event.pressed:
		_pad_seen(event.device)
		var consume:=true
		if screen=="cinematic" and event.button_index in [JOY_BUTTON_A,JOY_BUTTON_B,JOY_BUTTON_START]:
			if is_instance_valid(film): film.skip()
		elif event.button_index==JOY_BUTTON_START and screen in ["play","pause"]:
			_toggle("pause")
		elif event.button_index==JOY_BUTTON_BACK and screen in ["play","map"]:
			_toggle("map")
		elif event.button_index==JOY_BUTTON_Y and screen in ["play","skills"]:
			_toggle("skills")
		elif event.button_index==JOY_BUTTON_RIGHT_STICK and screen in ["play","gear"]:
			if screen=="gear":_screen("play")
			else:_show_gear()
		elif event.button_index==JOY_BUTTON_B and screen in ["coop","classes","legacy","help","pause","map","skills","gear","shop"]:
			if screen in ["coop","classes"]:_title()
			else:_action("resume","")
		else:consume=false
		if consume:get_viewport().set_input_as_handled()
	elif (event is InputEventKey and event.pressed and not event.echo) or (event is InputEventMouseButton and event.pressed) or (event is InputEventScreenTouch and event.pressed):
		if pad_used:
			pad_used=false
			_status()

func _unhandled_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	match event.physical_keycode:
		KEY_M: _toggle("map")
		KEY_I:
			if screen=="gear": _screen("play")
			elif screen=="play": _show_gear()
		KEY_K,KEY_TAB: _toggle("skills")
		KEY_1: _equip("recorder")
		KEY_2: _equip("bell")
		KEY_3: _equip("lantern")
		KEY_4: _equip("thread")
		KEY_ESCAPE:
			if screen == "play": _toggle("pause")
			elif screen in ["map","skills","help","pause","shop","gear"]: _screen("play")

func _leave_coop() -> void:
	coop.leave()
	if not normal_save_path.is_empty():
		rpg.save_path=normal_save_path
		rpg.load_game()

func _new(skip_opening:bool=false) -> void:
	if is_instance_valid(coop) and (coop.host() or coop.guest()):
		rpg.save_path="user://monsoon_room_progress.json"
	var durable: Dictionary = rpg.load_game()
	if not durable.get("ok",false) and rpg.has_save():
		ui.toast(t("โหลดของเดิมไม่ได้ เริ่มคืนใหม่","Previous save unreadable; starting a new night"))
	rpg.new_run(0)
	time_played = 0.0
	hp = float(_stats().get("max_hp",100.0))
	energy = 100.0
	final_wave = 0
	final_alive = 0
	progress = {}
	recon_active=""
	_reset_narrative_view()
	progress["narrative"]=NS.fresh()
	for rp in PROVINCES:
		progress[rp] = {"read":[],"solved":false,"challenge":0,"done":false,"spawned":false}
	progress["records"] = []
	progress["ending"] = ""
	progress["gear"] = ["recorder"]
	var starting:=String(CL.get_role(selected_class).gear)
	if starting!="recorder": progress.gear.append(starting)
	progress["stance"]=""
	progress["class"]=selected_class
	progress["districts"]={}
	active_area=""
	site_live.clear()
	equipped=starting
	recorder.change_tool(equipped,G.ITEMS[equipped].tint)
	_build_markers()
	player.position = Vector3(0,1.1,12)
	player.yaw = 0.0
	player.pitch = 0.0
	_apply_stats()
	opened = true
	sound.start()
	_screen("play")
	ui.toast(t("เทปของฝนชี้ไปสี่จุด เปิดแผนที่ด้วย M","Fon’s tape points to four sites. Open the map with M."))
	_write()
	if not skip_opening: _film("intro","play")

func _continue() -> void:
	var restored: Dictionary = rpg.load_game()
	if not restored.get("ok",false) or not rpg.active:
		ui.toast(t("ไม่มีคืนที่ค้างอยู่","No active night saved"))
		return
	var s: Dictionary = restored.get("extra",{})
	progress = s.get("progress",{})
	if not progress.has("market") or not progress.has("records"): _new(); return
	_reset_narrative_view()
	progress["narrative"]=NS.restore(progress.get("narrative",{}),progress)
	for rp in PROVINCES: progress[rp]["spawned"] = false
	active_area=""
	site_live.clear()
	if not progress.has("districts"): progress["districts"]={}
	selected_class=String(CL.get_role(String(progress.get("class","listener"))).id)
	final_wave = 0
	final_alive = 0
	var coords: Array = s.get("position", [0,1.1,12])
	if coords.size()<3: coords = [0,1.1,12]
	player.position = Vector3(clampf(float(coords[0]),-185,185), 1.1, clampf(float(coords[2]),-185,185))
	player.yaw = float(s.get("yaw",0.0))
	player.pitch = 0.0
	hp = clampf(float(s.get("hp",100.0)),1.0,float(_stats().get("max_hp",100.0)))
	energy = 100.0
	equipped="recorder"
	_equip(String(s.get("equipped","recorder")),true)
	time_played = float(s.get("time",0.0))
	_build_markers()
	_apply_stats()
	opened = true
	sound.start()
	_screen("play")

func _write() -> void:
	if not rpg.active or (is_instance_valid(coop) and coop.guest()): return
	rpg.save_game({"progress":progress,"position":[player.position.x,player.position.y,player.position.z],"yaw":player.yaw,"hp":hp,"equipped":equipped,"time":time_played})

func _clear() -> void:
	for p in interact_root.get_children(): p.queue_free()
	for p in encounter_root.get_children(): p.queue_free()
	nodes.clear()
	live.clear()
	closest = {}

func _material(color: Color, light: bool) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.83
	m.emission_enabled = light
	if light:
		m.emission = color * 0.72
		m.emission_energy_multiplier = 0.7
	return m

func _marker_part(host:Node3D, shape:Mesh, at:Vector3, color:Color, glow:bool=false) -> MeshInstance3D:
	var part:=MeshInstance3D.new()
	part.mesh=shape
	part.material_override=_material(color,glow)
	part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	part.visibility_range_end=42.0
	part.visibility_range_end_margin=5.0
	host.add_child(part)
	part.position=at
	return part

func _marker_box(host:Node3D, at:Vector3, size:Vector3, color:Color, glow:bool=false) -> MeshInstance3D:
	var b:=BoxMesh.new()
	b.size=size
	return _marker_part(host,b,at,color,glow)

func _marker_round(host:Node3D, at:Vector3, top:float, bottom:float,h:float,color:Color) -> MeshInstance3D:
	var b:=CylinderMesh.new()
	b.top_radius=top
	b.bottom_radius=bottom
	b.height=h
	b.radial_segments=16
	return _marker_part(host,b,at,color)

func _marker(region: String, id: String, at: Vector3, kind: String, color: Color, title: String) -> void:
	var decor := Node3D.new()
	interact_root.add_child(decor)
	decor.position = at
	var timber:=Color("#654a38")
	var dark:=Color("#253233")
	var brass:=Color("#a38254")
	var mechanical:=kind=="stash" and SAL.sealed(id)
	var paper:=Color("#cdbb93")
	match kind:
		"note":
			_marker_box(decor,Vector3(0,.16,0),Vector3(.71,.25,.48),timber)
			for i in range(3):
				_marker_box(decor,Vector3(.015*float(i),.294+float(i)*.015,-.014*float(i)),Vector3(.47,.016,.30),paper.darkened(float(i)*.055))
			_marker_box(decor,Vector3(-.061,.349,.002),Vector3(.038,.032,.22),Color("#b65f52"))
			for i in range(4):
				_marker_box(decor,Vector3(.060,.347,-.094+float(i)*.042),Vector3(.16-float(i%3)*.021,.003,.007),Color("#796346"))
		"stash":
			if mechanical:
				var vessel=CASE.new()
				decor.add_child(vessel)
				vessel.name="FieldCase"
				vessel.build(SAL.make(id,rpg.run_seed).kind)
				vessel.show_state(progress.get("records",[]).has(id))
				nodes.append({"region":region,"id":id,"position":at,"kind":kind,"title":t("กล่องเก็บเทปกันน้ำ","Watertight tape case"),"decor":decor,"glyph":null,"case":vessel})
				return
			_marker_box(decor,Vector3(0,.13,0),Vector3(.48,.18,.35),timber)
			for i in range(2):
				_marker_box(decor,Vector3(.16*float(2*i-1),.22,.009),Vector3(.025,.055,.36),brass)
			_marker_round(decor,Vector3(0,.35,0),.14,.156,.095,dark)
			_marker_round(decor,Vector3(0,.405,0),.10,.10,.021,paper)
			_marker_round(decor,Vector3(0,.427,0),.034,.034,.025,brass)
		"altar","finale":
			_marker_box(decor,Vector3(0,.09,0),Vector3(.94,.15,.67),Color("#52483b"))
			_marker_box(decor,Vector3(0,.28,0),Vector3(.65,.33,.46),timber)
			_marker_box(decor,Vector3(0,.49,0),Vector3(.76,.12,.53),brass)
			_marker_box(decor,Vector3(0,.55,0),Vector3(.72,.035,.48),dark)
			_marker_box(decor,Vector3(-.12,.595,.016),Vector3(.34,.07,.28),Color("#843d35"))
			_marker_box(decor,Vector3(-.118,.637,.016),Vector3(.27,.015,.21),Color("#a8b596"))
			for i in range(5):
				_marker_box(decor,Vector3(-.20+float(i)*.041,.648,.031),Vector3(.006,.004,.081),dark)
			_marker_round(decor,Vector3(.204,.657,-.115),.033,.045,.21,brass)
			_marker_round(decor,Vector3(.204,.821,-.115),.014,.018,.19,Color("#74594b"))
			_marker_round(decor,Vector3(.204,.929,-.115),.025,.025,.035,paper)
			for i in range(3): _marker_box(decor,Vector3(-.17+float(i)*.17,.33,.240),Vector3(.049,.023,.012),paper)
		"survey","merchant":
			_marker_box(decor,Vector3(0,.55,.04),Vector3(.13,1.08,.14),timber)
			_marker_box(decor,Vector3(0,.88,.118),Vector3(.68,.29,.088),brass)
			_marker_box(decor,Vector3(0,.886,.175),Vector3(.61,.23,.037),dark)
			for i in range(3): _marker_box(decor,Vector3(0,.824+float(i)*.058,.196),Vector3(.32-float(i%2)*.09,.008,.011),paper)
		"station":
			_marker_round(decor,Vector3(0,.073,0),.21,.24,.14,brass)
			_marker_round(decor,Vector3(0,.149,0),.15,.174,.034,dark)
		_:
			_marker_box(decor,Vector3(0,.14,0),Vector3(.62,.22,.53),timber)
			_marker_round(decor,Vector3(0,.40,0),.18,.19,.25,brass)
			_marker_round(decor,Vector3(0,.58,0),.14,.14,.15,dark)
	var glyph := MeshInstance3D.new()
	var spool := TorusMesh.new()
	spool.inner_radius = 0.163
	spool.outer_radius = 0.203
	spool.rings = 16
	spool.ring_segments = 7
	glyph.mesh = spool
	glyph.material_override = _material(color,kind not in ["survey","station"])
	glyph.rotation_degrees.x = 68
	glyph.position.y = .92 if kind in ["altar","finale"] else .69
	glyph.position.x = -.2 if kind in ["altar","finale"] else 0.0
	glyph.visibility_range_end=22.0
	glyph.visibility_range_end_margin=4.0
	decor.add_child(glyph)
	var sign := Label3D.new()
	sign.text = title
	var bilingual := FontVariation.new()
	bilingual.base_font=ThemeDB.fallback_font
	bilingual.fallbacks=[preload("res://assets/NotoSansThai-Regular.ttf")]
	sign.font = bilingual
	sign.font_size = 39
	sign.outline_size = 11
	sign.pixel_size = 0.007
	sign.position.y = 1.59 if kind in ["altar","finale","survey","merchant"] else 1.03
	if kind in ["survey","station","stash"]:
		sign.visibility_range_end=7.0
		sign.visibility_range_end_margin=1.25
		if kind in ["station","stash"]:glyph.hide()
	sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sign.modulate = color.lightened(0.45)
	decor.add_child(sign)
	nodes.append({"region":region,"id":id,"position":at,"kind":kind,"title":title,"decor":decor,"glyph":glyph})

func _build_markers() -> void:
	_clear()
	_marker("hub","camp",Vector3(2,0,2),"camp",MINT,t("ศาลาพัก","Shelter"))
	if is_instance_valid(merchant): _marker("hub","mali",Vector3(-2.4,0,7.9),"merchant",BRASS,t("ร้านป้ามะลิ","Mali’s shop"))
	for index in range(PROVINCES.size()):
		var rp: String = PROVINCES[index]
		var center: Vector3 = SPOTS[rp]
		var rotation_base := float(index) * 1.53
		_marker(rp,rp,center,"altar",BRASS,loc(rp))
		for k in range(2):
			var bend := rotation_base + float(k) * 2.75
			var d := Vector3(cos(bend),0,sin(bend)) * 13.0
			_marker(rp,rp+"-note-"+str(k),center+d,"note",MINT,t("หลักฐาน "+str(k+1),"Evidence "+str(k+1)))
	var stash_rng := RandomNumberGenerator.new()
	stash_rng.seed = rpg.run_seed + 218243
	for i in range(12):
		var a0 := TAU * float(i) / 12.0 + 0.17
		var radius := 61.0 + float(stash_rng.randi_range(0,18))
		var v := Vector3(cos(a0)*radius,0,sin(a0)*radius)
		_marker("hub","stash-"+str(i),v,"stash",VIOLET,t("เสียงแว่ว","Tape fragment"))
	_marker("finale","last",SPOTS["finale"],"finale",BRASS,loc("finale"))
	for id in NARRATIVE_REGIONS:
		var sense := Node3D.new()
		interact_root.add_child(sense)
		var at:Vector3=NP.POSITIONS[id]
		sense.position=at
		nodes.append({"region":NARRATIVE_REGIONS[id],"kind":"narrative","id":id,"position":at,"decor":sense,"glyph":null,"title":NT.clue(id,lang).title})
		narrative_art.set_observed(id,NS.seen(_narrative_state(),id))
	if is_instance_valid(areas):
		for site in areas.SITES:
			var id := String(site.id)
			_marker(id,id,site.position,"survey",VIOLET,String(site.get("title_th" if lang=="th" else "title",id)))
			for station in range(site.get("stations",[]).size() if String(site.kind) in ["sequence","collect"] else 0):
				var at: Vector3=areas.station_position(id,station)
				var route_labels: Array=site.get("labels_th" if lang=="th" else "labels",[])
				var station_label := String(route_labels[station]) if station<route_labels.size() else t("จุดสำรวจ ","Survey point ")+str(station+1)
				_marker(id,id+"-station-"+str(station),at,"station",MINT,station_label)
				nodes.back()["station"]=station
	_refresh_marks()

func _refresh_marks() -> void:
	for o in nodes:
		var off := false
		match String(o.kind):
			"note": off = progress.get(o.region,{}).get("read",[]).has(o.id)
			"stash":
				var taken:bool=progress.get("records",[]).has(o.id)
				if o.has("case"):o.get("case").show_state(taken)
				else:off=taken
			"altar": off = progress.get(o.region,{}).get("done",false)
			"survey": off = active_area==o.region or progress.get("districts",{}).get(o.region,{}).get("done",false)
			"station":
				var state: Dictionary=progress.get("districts",{}).get(o.region,{})
				off = active_area!=o.region or state.get("done",false) or (int(state.get("bits",0)) & (1 << int(o.get("station",0))))!=0
		o.decor.visible = not off

func _nearest() -> Dictionary:
	var best: Dictionary = {}
	var weight := 4.0
	for o in nodes:
		if not is_instance_valid(o.decor) or not o.decor.visible: continue
		if o.kind=="stash" and progress.get("records",[]).has(o.id):continue
		var dist: float = player.position.distance_to(o.position+Vector3.UP)
		if dist < weight:
			best = o
			weight = dist
	return best

func _entry(rp: String, key: String) -> String:
	var item: Dictionary = Q.LOCATIONS.get(rp,{})
	return String(item.get(key+"_th" if lang=="th" else key,loc(rp)))

func _interact() -> void:
	if screen != "play": return
	var o := _nearest()
	if o.is_empty():
		ui.toast(t("เข้าใกล้สัญลักษณ์หรือหลักฐานก่อน","Move closer to a marker or clue"))
		return
	if is_instance_valid(coop) and coop.guest() and String(o.kind) not in ["merchant","camp"]:
		if o.kind=="finale":
			ui.toast(t("ให้หัวหน้าห้องเปิดเครื่องท่าน้ำ","The room host starts the canal finale"))
			return
		coop.request_use(String(o.id))
		return
	_perform(o)

func _perform(o:Dictionary) -> void:
	var rp: String = o.region
	match String(o.kind):
		"camp":
			hp = float(_stats().get("max_hp",100.0))
			energy = 100.0
			sound.cue("open")
			ui.toast(t("พักและบันทึกแล้ว · กด K เพื่ออัปสกิล","Rested and saved · Press K for skills"))
			_write()
		"merchant":
			if merchant.has_method("greet"): merchant.greet()
			_show_shop()
		"stash":
			if o.has("case"):
				if player.position.distance_to(Vector3(o.position)+Vector3.UP)>4.1:return
				_salvage_open(String(o.id))
			else:_take_salvage(String(o.id),1)
		"note":
			var info: Dictionary = progress[rp]
			var pulled: Array = info.read
			var evidence_index:=0 if String(o.id).ends_with("-0") else 1
			progress["recon_"+rp]=QR.observe(rp,progress.get("recon_"+rp,{}),evidence_index)
			if not pulled.has(o.id):
				pulled.append(o.id)
				rpg.grant_xp(24)
				sound.cue("clue")
			ui.toast(_entry(rp,"line") if pulled.size()==1 else _entry(rp,"reveal"))
			_refresh_marks()
			_write()
		"narrative":
			_read_narrative(String(o.id))
		"altar":
			_altar(rp)
		"survey":
			_begin_area(rp)
		"station":
			_area_event(rp,"interact",int(o.get("station",0)))
		"finale":
			_finale()

func _take_salvage(id:String,reward:int) -> void:
	var record:Array=progress.get("records",[])
	if record.has(id):return
	record.append(id)
	progress["records"]=record
	rpg.award_encounter(id,reward)
	_apply_stats()
	sound.cue("reveal" if reward>1 else "clue")
	ui.toast(t("ได้เศษเทปและ XP","Tape recovered · XP earned"))
	_refresh_marks()
	_write()

func _salvage_open(id:String)->void:
	if not SAL.sealed(id) or progress.get("records",[]).has(id):return
	salvage_id=id
	salvage_state=SAL.make(id,rpg.run_seed)
	sound.cue("switch")
	_salvage_panel()

func _salvage_panel()->void:
	var options:Array=[]
	var head:=""
	var clue:=""
	var stage:=int(salvage_state.stage)
	var option_labels:Dictionary={}
	match salvage_state.kind:
		"tuner":
			head=t("กล่องปรับคลื่น","Frequency case")
			clue=t("หมุนเข็มให้ชี้รอยบากสีทอง แล้วลองจับสัญญาณ","Turn the needle to the brass notch, then check the return signal.")
			option_labels={"left":t("หมุนทวนเข็ม","Turn counterclockwise"),"right":t("หมุนตามเข็ม","Turn clockwise"),"check":t("ทดสอบสัญญาณกลับ","Check return signal")} if stage==0 else {"open":t("ปลดฝากล่อง","Release the lid")}
		"jumper":
			head=t("กล่องสายสัญญาณ","Junction locker")
			clue=t("ตัดไฟก่อน ต่อสายกลับ แล้วจึงจ่ายไฟส่งสัญญาณ","Isolate power, attach the return lead, then energize the line.")
			option_labels={"send":t("จ่ายไฟส่ง","Energize line"),"cut":t("ตัดไฟ","Isolate power"),"return":t("ต่อสายกลับ","Attach return lead")}
		"latch":
			head=t("กล่องไม้ติดสลัก","Warped teak chest")
			clue=t("รอยงัดเก่าชี้ให้ยกด้ามก่อน เลื่อนสลัก แล้วดึงฝา","The wear marks show: lift the handle, slide the latch, then pull.")
			option_labels={"pull":t("ดึงฝา","Pull lid"),"lift":t("ยกด้าม","Lift handle"),"slide":t("เลื่อนสลัก","Slide latch")}
	if not String(salvage_state.get("feedback","")).is_empty():
		clue+="\n"+t("กลไกยังไม่ยอมขยับ ลองอ่านรอยหรือเครื่องหมายอีกครั้ง","The mechanism holds. Check the markings and try again.")
	for key in option_labels:options.append({"id":"sal:"+key,"title":option_labels[key]})
	options.append({"id":"sal:leave","title":t("ถอยออก","Step away")})
	_screen("choice",{"title":head,"body":clue,"eyebrow":t("อุปกรณ์ภาคสนาม","FIELD HARDWARE"),"choices":options,"mechanism":salvage_state})

func _salvage_choice(arg:String)->void:
	if screen!="choice" or not arg.begins_with("sal:"):return
	var key:=arg.trim_prefix("sal:")
	if key=="leave":
		salvage_id=""
		salvage_state={}
		_screen("play")
		return
	salvage_state=SAL.step(salvage_state,key)
	for o in nodes:
		if o.id==salvage_id and o.has("case"):
			o.get("case").show_state(bool(salvage_state.done),int(salvage_state.needle))
			break
	if salvage_state.done:
		var solved:=salvage_id
		salvage_id=""
		salvage_state={}
		_screen("play")
		_take_salvage(solved,2)
		return
	sound.cue("switch" if String(salvage_state.feedback).is_empty() else "deny",-14.)
	_salvage_panel()

func _altar(rp: String, tuned: bool = false) -> void:
	var data: Dictionary = progress[rp]
	if data.done: return
	if data.read.size() < 2:
		ui.toast(t("เก็บหลักฐานสองชิ้นรอบ ๆ ก่อน","Collect both nearby clues first"))
		return
	if _alive_at(rp) > 0:
		ui.toast(t("สัญญาณถูกรบกวน สลายเงาที่เหลือก่อน","Clear the remaining echoes to restore the signal"))
		return
	if not data.solved:
		if _recon_open(rp): return
		match rp:
			"market":
				data.solved = true
				ui.toast(t("เปิดเสียงตอบจากท่าล่างแล้ว ป้องกันจุดรับสัญญาณ","Lower pier answering. Defend its receiver."))
			"school":
				data.challenge = 1
				if not tuned:
					ui.toast(t("ด้านเอเข้าที่แล้ว ส่งคลื่นใส่เครื่อง (F) เพื่อฟังด้านบี","Side A aligned. Pulse the machine (F) to play Side B."))
					return
				ui.toast(t("ทั้งสองหน้าประกบกันแล้ว","The two sides line up"))
				data.solved = true
			"pump":
				if energy < 60.0:
					ui.toast(t("รอให้พลังเทปกลับมาถึง 60 ก่อน","Recharge to 60 signal before syncing the pump"))
					return
				energy -= 50.0
				data.solved = true
				ui.toast(t("เปิดเครื่องสูบแล้ว คลื่นรบกวนกำลังเข้ามา","Pump tuned. Interference is inbound."))
			"tower":
				data.solved = true
				ui.toast(t("เปิดไมค์แล้ว ป้องกันจนได้ยินเสียงตอบ","Mic live. Hold it until a reply comes through."))
		_spawn_pack(rp,2 if rp=="market" else 3)
		sound.cue("switch")
		_write()
		return
	data.done = true
	rpg.award_encounter("site-"+rp,3)
	_apply_stats()
	hp = minf(hp+42.0,float(_stats().get("max_hp",100.0)))
	energy = 100.0
	sound.cue("open")
	ui.toast(t("คืนสัญญาณแล้ว: ","Signal restored: ")+loc(rp))
	_refresh_marks()
	if _restored()==3 and not progress.get("gear",[]).has("thread"):
		var gear: Array = progress.get("gear",["recorder"])
		gear.append("thread")
		progress.gear=gear
		ui.toast(t("ปลดล็อกกระสวยหยก กด 4","Jade Spool unlocked · Press 4"))
	_write()
	if rp=="tower": _film("tower","play")

func _recon_open(rp:String, feedback:String="") -> bool:
	var key:="recon_"+rp
	var saved:Dictionary=progress.get(key,{})
	for id in progress.get(rp,{}).get("read",[]):
		saved=QR.observe(rp,saved,0 if String(id).ends_with("-0") else 1)
	progress[key]=saved
	var panel:Dictionary=QR.panel(rp,saved,lang)
	if not bool(panel.get("ready",false)) or bool(panel.get("complete",false)):return false
	recon_active=rp
	var body:=String(panel.get("body",""))
	if not feedback.is_empty() and not body.begins_with(feedback):body=feedback+"\n\n"+body
	_screen("choice",{"title":String(panel.get("title","")),"body":body,"choices":panel.get("choices",[]),"eyebrow":t("บันทึกหลักฐาน","FIELD RECORD")})
	return true

func _recon_answer(id:String) -> void:
	if recon_active.is_empty() or not id.begins_with("recon:"+recon_active+":"):return
	var rp:=recon_active
	var result:Dictionary=QR.answer(rp,progress.get("recon_"+rp,{}),id,lang)
	progress["recon_"+rp]=result.get("state",{})
	_write()
	if bool(result.get("complete",false)):
		recon_active=""
		_screen("play")
		ui.toast(String(result.get("feedback","")))
		return
	_recon_open(rp,String(result.get("feedback","")))

func _reset_narrative_view() -> void:
	narrative_active=""
	salvage_id=""
	salvage_state={}
	entering_signal=false
	return_pattern.clear()
	final_tape_played=false

func _narrative_state() -> Dictionary:
	return progress.get("narrative",{})

func _read_narrative(id:String) -> void:
	if not NARRATIVE_REGIONS.has(id): return
	if is_instance_valid(coop) and coop.guest(): return
	narrative_active=id
	if id=="ack":
		sound.cue("switch")
	else:
		sound.cue("clue")
	_narrative_panel()

func _narrative_panel() -> void:
	var record:Dictionary=NT.clue(narrative_active,lang)
	var choices:Array=[]
	var body:String=record.get("body","")
	if narrative_active=="ack" and not NS.seen(_narrative_state(),"ack"):
		body+="\n\n"+t("เข็มฝั่งใกล้ตอบแล้ว แต่ช่องตอบกลับฝั่งไกลยังว่าง","The near meter moved. The far-bank return slot is blank.")
	if narrative_active=="father" and NS.seen(_narrative_state(),"ack"):
		body+="\n\n"+t("ตรารับเดิมตรงกับสายทดสอบวนกลับ","The old stamp matches the local test loop.")
	if narrative_active=="childhood":
		body+="\n\n"+t("บนไม้มีรอยเคาะสองครั้ง เว้นหนึ่งจังหวะ แล้วเคาะอีกที","Two knocks are marked in the wood, then a pause, then one more knock.")
	for choice in record.get("choices",[]):
		var verb:=String(choice.get("id",""))
		if verb in ["listen","mark","rush","seal"]:
			choices.append({"id":"narr:"+verb,"title":choice.get("title",verb),"description":choice.get("description","")})
	if narrative_active=="recordings" and NS.can_listen_signal(_narrative_state()) and not NS.signal_matched(_narrative_state()):
		choices.append({"id":"narr:signal","title":t("ลองตอบจากเครื่องรับส่วนตัว","Answer at the private receiver"),"description":""})
	_screen("choice",{"title":record.get("title",""),"body":body,"choices":choices,"eyebrow":t("หลักฐานริมคลอง","BANKSIDE EVIDENCE")})

func _signal_panel(feedback:String="") -> void:
	var pattern:=""
	for step in return_pattern:
		pattern+=" ● " if step=="tap" else " — "
	var choices:Array=[]
	if return_pattern.size()<4:
		choices.append({"id":"narr:tap","title":t("เคาะ","Knock"),"description":""})
		choices.append({"id":"narr:wait","title":t("เว้นจังหวะ","Leave a beat"),"description":""})
	if return_pattern.size()==4:
		choices.append({"id":"narr:transmit","title":t("ส่งคำตอบ","Send the reply"),"description":""})
	choices.append({"id":"narr:clear","title":t("เริ่มจังหวะใหม่","Clear the pattern"),"description":""})
	choices.append({"id":"narr:cancel","title":t("ถอยจากเครื่อง","Step away"),"description":""})
	_screen("choice",{"title":t("เครื่องรับฝั่งไกล","Far-bank receiver"),"body":t("เครื่องนี้ไม่ต่อกับลำโพงสาธารณะ","This receiver is not connected to the public speakers.")+"\n\n"+pattern+"\n"+feedback,"choices":choices})

func _narrative_answer(arg:String) -> void:
	if not arg.begins_with("narr:") or screen!="choice":return
	var verb:=arg.trim_prefix("narr:")
	var id:=narrative_active
	if entering_signal:
		match verb:
			"tap","wait":
				if return_pattern.size()<4:
					return_pattern.append(verb)
					if verb=="tap": sound.cue("switch")
					_signal_panel()
			"clear": return_pattern.clear(); _signal_panel()
			"cancel": entering_signal=false; return_pattern.clear(); _narrative_panel()
			"transmit":
				if return_pattern.size()!=4:return
				var before:Dictionary=_narrative_state()
				var after:Dictionary=NS.match_signal(before,return_pattern)
				return_pattern.clear()
				if not NS.signal_matched(after):
					_signal_panel(t("ฝั่งนี้ดัง แต่ฝั่งไกลไม่ตอบ","The near speaker clicks. The far bank stays quiet."))
					return
				progress["narrative"]=after
				_write()
				sound.cue("reveal")
				entering_signal=false
				narrative_active=""
				_screen("play")
				ui.toast(t("สัญญาณตอบกลับจากอีกฝั่ง ไม่ใช่เสียงวน","A return from the far bank. Not an echo."))
		return
	if verb=="signal" and id=="recordings" and NS.can_listen_signal(_narrative_state()):
		entering_signal=true
		return_pattern.clear()
		_signal_panel()
		return
	if verb not in ["listen","mark","rush","seal"] or (verb=="seal" and id!="recordings"):return
	if verb!="rush":
		var state:Dictionary=NS.discover(_narrative_state(),id)
		state=NS.choose(state,id,verb)
		if NS.can_reveal(state): state=NS.open_reveal(state)
		progress["narrative"]=state
		narrative_art.set_observed(id,true)
		_write()
	narrative_active=""
	_screen("play")
	if verb!="rush":
		var record:Dictionary=NT.clue(id,lang)
		sound.cue("clue")
		ui.toast(String(record.get("subtitle",record.get("title",""))))

func _ending_panel() -> Dictionary:
	var choices:Array = ST.choices(lang,_side_count(),String(progress.get("stance","")))
	if NS.can_last_reply(_narrative_state()):
		var reply:Dictionary=NT.ending(lang)
		choices.append({"id":"last_reply","title":reply.get("title","The Last Reply"),"description":reply.get("description","")})
	var body:=t("เทปส่วนตัวอยู่กับฝน ส่วนเสียงที่หมู่บ้านยินยอมให้เล่า คุณจะส่งต่ออย่างไร","Fon keeps the private tape. How will you share the stories the village consented to tell?")
	if final_tape_played:
		body=t("กล้า: พี่ไม่ต้องมาตามผมก็ได้ แค่กลับบ้านให้ถึงก็พอ","Kla: You don’t have to come looking for me. Just make it home.")+"\n\n"+body
	return {"title":t("ให้ใครเล่าเรื่องคืนนี้?","Who gets to tell this night?"),"body":body,"choices":choices}

func _restored() -> int:
	var n := 0
	for rp in PROVINCES:
		if progress.get(rp,{}).get("done",false): n+=1
	return n

func _finale() -> void:
	if _restored()<4:
		ui.toast(t("ปลายคลองยังเงียบ คืนสัญญาณให้ครบ 4 จุดก่อน","Restore all four sites before opening the canal relay"))
		return
	if final_alive>0:
		ui.toast(t("ยังมีเสียงแทรกอยู่","Interference still active"))
		return
	if final_wave<3:
		final_wave+=1
		_spawn_pack("finale",2+final_wave)
		final_alive = _alive_at("finale")
		sound.cue("open")
		ui.toast(t("คลื่นรบกวนระลอก ","Interference wave ")+str(final_wave)+"/3")
		return
	if not final_tape_played:
		final_tape_played=true
		_film("last_tape","choice",_ending_panel())
	else:
		_screen("choice",_ending_panel())

func _spawn_pack(rp: String, count: int) -> void:
	var at: Vector3 = SPOTS[rp]
	var angles := TAU * float(rpg.roll_int(0,359))/360.0
	for i in range(count):
		var e: Node3D = E.new()
		encounter_root.add_child(e)
		var a := angles + TAU * float(i)/float(count)
		e.position = at + Vector3(cos(a),0,sin(a)) * (6.5 + float(rpg.roll_int(0,2)))
		e.set_meta("region",rp)
		e.set_meta("dead",false)
		e.set_meta("reward",rp+"-"+str(final_wave)+"-"+str(progress.get(rp,{}).get("solved",false))+"-"+str(i))
		e.defeated.connect(_defeated.bind(e))
		e.strike.connect(_enemy_hit.bind(e))
		var boss := rp=="finale" and final_wave==3 and i==0
		var shape := 3 if boss else (4 if rp=="tower" and i==0 else (5 if rp=="pump" and i==0 else posmod(i+rpg.roll_int(0,2),3)))
		var squad:int=1+coop.peers.size() if is_instance_valid(coop) and coop.host() else 1
		if boss:
			e.boss_phase_changed.connect(func(_phase:int,_safe:float): sound.directional("boss_breath",e.global_position+Vector3.UP,-9.0))
			e.boss_attack_telegraphed.connect(func(key:String): sound.directional(key,e.global_position+Vector3.UP,-8.0))
		e.setup(coop.target_for(e) if is_instance_valid(coop) else player, 3 if boss else (2 if rp in ["tower","finale"] else 1),shape,squad)
		live.append(e)

func _alive_at(rp: String) -> int:
	var n := 0
	for e in live:
		if is_instance_valid(e) and e.get_meta("region","")==rp and not e.get_meta("dead",false): n+=1
	return n

func _defeated(at: Vector3, strength: int, e: Node3D) -> void:
	if not is_instance_valid(e) or e.get_meta("dead",false): return
	e.set_meta("dead",true)
	var area_id := String(e.get_meta("area",""))
	if not area_id.is_empty(): _area_event(area_id,"defeat",1)
	var rp := String(e.get_meta("region","hub"))
	rpg.award_encounter(String(e.get_meta("reward",rp+"-"+str(final_wave)+"-"+str(live.find(e)))),strength)
	if is_instance_valid(coop): coop.reward(at,strength)
	_apply_stats()
	hp = minf(hp+10,float(_stats().get("max_hp",100.0)))
	if rp=="finale": final_alive = maxi(0,final_alive-1)
	sound.cue("clue",-14)
	_status()

func _enemy_hit(d:float,e:Node3D) -> void:
	if is_instance_valid(coop) and coop.remote_hurt(e,d):return
	_damage(d)

func _damage(d: float) -> void:
	if screen!="play": return
	var armor := float(game_stats.get("ward",0.0))
	hp -= maxf(d*(1.0-armor), 1.0)
	sound.cue("shadow",-9)
	if hp<=0.0:
		hp=0.0
		var paid: int = rpg.end_run(false)
		rpg.save_game()
		_screen("death",{"title":t("คลื่นดับ","Signal lost"),"body":t("เศษเทปที่เก็บไว้ใช้ข้ามคืนได้","Banked fragments carry over to the next night"),"reward":paid,"shards":rpg.bank,"seconds":int(time_played)})

func _pulse() -> void:
	var spec: Dictionary=CL.tool_spec(selected_class,equipped)
	if cooldown > 0.0 or energy < float(spec.cost) or screen != "play": return
	var stats: Dictionary = _stats()
	var cur := _nearest()
	if not cur.is_empty() and cur.region=="school" and cur.kind=="altar" and int(progress["school"].challenge)==1 and not progress["school"].solved:
		if is_instance_valid(coop) and coop.guest(): coop.request_use("school-pulse")
		else: _altar("school",true)
		return
	energy -= float(spec.cost)
	cooldown = clampf(float(stats.get("pulse_cooldown",0.42))*float(spec.factor),0.15,2.5)
	sound.cue("pulse",-6,0.80 if equipped=="bell" else (1.23 if equipped=="thread" else 1.0))
	recorder.flash()
	var origin: Vector3 = player.camera.global_position
	var direction: Vector3 = -player.camera.global_transform.basis.z
	if is_instance_valid(coop) and coop.guest():
		coop.request_pulse(direction,equipped)
		_ring(origin+direction*1.3,direction,spec.tint)
		return
	if is_instance_valid(coop):coop.play_host_signal()
	var targets: Array[Dictionary] = []
	var cos_score := float(spec.aim)
	for e in live:
		if not is_instance_valid(e) or e.get_meta("dead",false): continue
		var toward: Vector3 = e.global_position + Vector3.UP * 0.85 - origin
		if toward.length() > float(spec.range): continue
		var a: float = direction.dot(toward.normalized())
		if a <= cos_score: continue
		var obs := PhysicsRayQueryParameters3D.create(origin,e.global_position+Vector3.UP*0.85,1,[player.get_rid()])
		if not get_world_3d().direct_space_state.intersect_ray(obs).is_empty(): continue
		targets.append({"enemy":e,"dot":a})
	targets.sort_custom(func(left,right): return left.dot > right.dot)
	for n in range(mini(targets.size(),int(spec.limit))):
		targets[n].enemy.hit(float(stats.get("damage",25.0))*float(spec.power))
	if not targets.is_empty(): sound.cue("shadow",-20)
	_ring(origin + direction*1.3, direction, spec.tint)

func _ring(at: Vector3, direction: Vector3, tone: Color) -> void:
	var fx := MeshInstance3D.new()
	var m := TorusMesh.new()
	m.inner_radius=0.23
	m.outer_radius=0.28
	m.ring_segments=6
	m.rings=18
	fx.mesh=m
	fx.material_override=_material(tone,true)
	add_child(fx)
	fx.position=at
	var normal := direction.normalized()
	var axis := Vector3.UP.cross(normal)
	if axis.length()>0.01: fx.rotation = Basis(axis.normalized(),acos(clampf(Vector3.UP.dot(normal),-1,1))).get_euler()
	var tween := create_tween().set_parallel(true)
	tween.tween_property(fx,"position",at+direction*5.5,0.24)
	tween.tween_property(fx,"scale",Vector3.ONE*4.1,0.24)
	tween.chain().tween_callback(fx.queue_free)

func _end(arg: String) -> void:
	if screen!="choice" or final_wave<3 or final_alive>0: return
	if arg=="last_reply":
		if not NS.can_last_reply(_narrative_state()): return
	elif not ST.allowed(arg,_side_count(),String(progress.get("stance",""))): return
	var route := arg
	if is_instance_valid(coop): coop.finish(route)
	_net_ending(route)

func _net_ending(route:String) -> void:
	if (not ST.VERDICT.has(route) and route!="last_reply") or not rpg.active: return
	progress.ending=route
	var paid: int = rpg.end_run(true)
	rpg.save_game()
	sound.cue("end",-8)
	if route=="last_reply":
		var reply:Dictionary=NT.ending(lang)
		_film("ending_reply","ending",{"title":reply.get("title","The Last Reply"),"body":reply.get("body",""),"seconds":int(time_played),"reward":paid,"shards":rpg.bank,"route":route})
		return
	var ending:Dictionary=ST.VERDICT[route]
	var aftermath:=ST.aftermath(route,progress,lang)
	_film(String(ending.get("camera","ending")),"ending",{"title":ending[lang],"body":String(ending["body_"+lang])+("\n\n"+aftermath if not aftermath.is_empty() else ""),"seconds":int(time_played),"reward":paid,"shards":rpg.bank,"route":route})

func _site(id: String) -> Dictionary:
	if is_instance_valid(areas):
		for s in areas.SITES:
			if String(s.id)==id: return s
	return {}

func _begin_area(id: String) -> void:
	var s := _site(id)
	if s.is_empty(): return
	var ledger: Dictionary=progress.get("districts",{})
	if ledger.get(id,{}).get("done",false): return
	if not ledger.has(id): ledger[id]=areas.fresh_progress(id)
	progress["districts"]=ledger
	active_area=id
	if not site_live.get(id,false):
		site_live[id]=true
		var list: Array=s.get("foes",[])
		var cleared_before := clampi(int(ledger[id].get("kills",0)),0,list.size())
		for k in range(cleared_before,list.size()):
			var enemy: Node3D=E.new()
			encounter_root.add_child(enemy)
			var angle:=TAU * float(k)/float(list.size())+0.35
			enemy.position=Vector3(s.position)+Vector3(cos(angle)*5.0,0.2,sin(angle)*5.0)
			enemy.set_meta("region",id)
			enemy.set_meta("area",id)
			enemy.set_meta("dead",false)
			enemy.set_meta("reward","area-"+id+"-"+str(k))
			enemy.defeated.connect(_defeated.bind(enemy))
			enemy.strike.connect(_enemy_hit.bind(enemy))
			enemy.setup(coop.target_for(enemy) if is_instance_valid(coop) else player,int(s.get("tier",1)),int(list[k]))
			live.append(enemy)
	ui.toast(String(s.get("goal_th" if lang=="th" else "goal",id)))
	_refresh_marks()

func _area_event(id: String, event: String, value: Variant) -> void:
	if not is_instance_valid(areas): return
	var ledger: Dictionary=progress.get("districts",{})
	var state: Dictionary=ledger.get(id,{})
	if state.is_empty() or state.get("done",false): return
	var next: Dictionary=areas.advance(id,state,event,value)
	if next.is_empty(): return
	if event=="interact" and int(next.get("bits",0))==int(state.get("bits",0)):
		sound.cue("deny")
		ui.toast(t("จุดนี้เปิดแล้ว หรือยังไม่ถึงลำดับ","This point is already active, or it is not next in sequence"))
		return
	ledger[id]=next
	progress["districts"]=ledger
	if event=="interact":
		sound.cue("switch")
		_refresh_marks()
	if not next.get("done",false):
		if event=="interact": ui.toast(String(_site(id).get("goal_th" if lang=="th" else "goal",id)))
		return
	if active_area==id: active_area=""
	site_live.erase(id)
	rpg.award_encounter("district-"+id, int(_site(id).get("tier",1)))
	_apply_stats()
	ui.toast(t("ผ่านจุดสำรวจ: ","Site cleared: ")+String(_site(id).get("title_th" if lang=="th" else "title",id)))
	sound.cue("reveal")
	_refresh_marks()
	_write()

func _film(kind: String, afterwards: String, data: Dictionary = {}) -> void:
	if not is_instance_valid(film) or not film.has_method("play"):
		if afterwards!="play": _screen(afterwards,data)
		return
	film_after=afterwards
	film_data=data
	if is_instance_valid(valley_light): valley_light.mood(kind in ["ending","ending_reply","last_tape"])
	sound.set_mood("ending" if kind in ["ending","ending_reply"] else "quiet")
	_screen("cinematic")
	ui.hide()
	film.play(player.camera,lang,kind,String(data.get("route","archive")))
	if is_instance_valid(coop) and coop.host() and not remote_film_active:
		coop.begin_cinematic(kind,film.total_duration)

func _request_film_skip() -> bool:
	return not is_instance_valid(coop) or coop.cinematic_skip()

func _remote_film(kind:String, elapsed_seconds:float) -> void:
	if not is_instance_valid(film) or not coop.guest() or kind not in ["tower","last_tape"]:return
	remote_film_active=true
	_film(kind,"play")
	film.elapsed=clampf(elapsed_seconds,0.0,maxf(0.0,film.total_duration-0.02))

func _remote_film_stop(kind:String) -> void:
	if is_instance_valid(film) and screen=="cinematic" and film._kind==kind:
		film._finish(true)

func _film_ended(_kind: String, _skipped: bool) -> void:
	if screen!="cinematic": return
	if is_instance_valid(coop) and coop.host(): coop.end_cinematic(_kind)
	remote_film_active=false
	player.camera.current=true
	_screen(film_after,film_data)

func _equip(id: String, quiet: bool = false) -> void:
	if not G.ITEMS.has(id) or not progress.get("gear",["recorder"]).has(id): return
	if screen not in ["play","gear"] and not quiet: return
	equipped=id
	recorder.change_tool(id,G.ITEMS[id].tint)
	if not quiet:
		sound.cue("switch")
		ui.toast(G.title(id,lang))
	_status()

func _show_gear() -> void:
	var stock: Array = []
	for id in G.ORDER:
		stock.append({"id":id,"title":G.title(id,lang),"description":G.ITEMS[id][lang+"_desc"],"owned":progress.get("gear",["recorder"]).has(id)})
	_screen("gear",{"items":stock,"active":equipped})

func _show_shop() -> void:
	if not is_instance_valid(merchant): return
	var catalog: Array=merchant.catalog(lang)
	for row in catalog:
		var id := String(row.id)
		var gear_id := id if id in ["bell","lantern","thread"] else ""
		row["disabled"] = rpg.fragments < int(row.price) or (not gear_id.is_empty() and progress.get("gear",[]).has(gear_id)) or (id=="heal" and hp>=float(game_stats.get("max_hp",100.0))-0.001) or (id=="charge" and energy>=99.999)
	_screen("shop",{"items":catalog,"balance":rpg.fragments,"line":merchant.dialogue(lang,_restored()),"talk":true})

func _buy(id: String) -> void:
	if screen!="shop" or not is_instance_valid(merchant): return
	for row in merchant.catalog(lang):
		if String(row.id)!=id: continue
		var price := int(row.price)
		if rpg.fragments<price: return
		if id=="heal" and hp>=float(game_stats.get("max_hp",100.0))-0.001: return
		if id=="charge" and energy>=99.999: return
		var gear: Array=progress.get("gear",["recorder"])
		if id in ["bell","lantern","thread"]:
			var loot := id
			if gear.has(loot): return
			gear.append(loot)
			progress["gear"]=gear
		elif id=="heal": hp=minf(float(game_stats.get("max_hp",100.0)),hp+60)
		elif id=="charge": energy=100.0
		else: return
		rpg.fragments-=price
		sound.cue("clue")
		_write()
		_show_shop()
		return

func _stats() -> Dictionary:
	return CL.apply_stats(selected_class,rpg.stats())

func _class_picker() -> void:
	_screen("classes",{"items":CL.options(lang),"active":selected_class,"title":t("เลือกบทบาท","Choose your role")})

func _side_count() -> int:
	var n:=0
	for d in progress.get("districts",{}).values():
		if d is Dictionary and d.get("done",false): n+=1
	return n

func _dialogue_choice() -> void:
	story_choice_open=true
	_screen("choice",{"title":t("จะเก็บเสียงคืนนี้อย่างไร?","How should we keep tonight’s recording?"),"body":t("ป้ามะลิขอให้ถามเจ้าของเสียงก่อน ชื่อคนไม่ใช่ของที่หยิบไปได้เหมือนเศษเทป","Mali asks you to speak to the people who were recorded. Their names do not belong to whoever found the tape."),"choices":[{"id":"listen","title":t("ตามฟังคนปลายคลองก่อน","Listen to the far bank first")},{"id":"preserve","title":t("จดเรื่องไว้โดยไม่เปิดชื่อ","Record the story without names")}]})

func _apply_stats() -> void:
	var stats: Dictionary = _stats()
	game_stats = stats
	player.speed = maxf(6.0,float(stats.get("speed",8.0)))
	player.dash_delay = clampf(float(stats.get("dash_cooldown",1.1)),0.3,2.5)

func _objective() -> String:
	if not active_area.is_empty():
		var area := _site(active_area)
		if not area.is_empty():
			var a: Dictionary=progress.get("districts",{}).get(active_area,{})
			var summary := " · "+str(int(a.get("kills",0)))+"/"+str(area.foes.size())
			if String(area.kind)=="defend": summary+="  |  "+str(floori(float(a.get("held",0.0))))+"/"+str(int(area.hold))+"s"
			elif String(area.kind) in ["sequence","collect"]:
				var n:=0
				for k in range(area.stations.size()):
					if (int(a.get("bits",0)) & (1 << k))!=0: n+=1
				summary+="  |  "+str(n)+"/"+str(area.stations.size())
			return String(area.get("goal_th" if lang=="th" else "goal",area.id))+summary
	if NS.can_listen_signal(_narrative_state()) and not NS.signal_matched(_narrative_state()) and _restored()>=2 and final_wave==0:
		return t("เลือกฟังเทปและทดสอบเครื่องรับที่ท่าน้ำได้","Optional: listen at the private landing receiver")
	if _restored()==4: return t("ไปที่ท่าน้ำปลายคลอง · ระลอก ","Reach the canal landing · Wave ")+str(final_wave)+"/3"
	return t("คืนสัญญาณหมู่บ้าน ","Restore village signals ")+str(_restored())+"/4"

func _status() -> void:
	if not is_instance_valid(ui): return
	_playtest_snapshot()
	var stat: Dictionary = _stats()
	var map_items: Array = []
	for rp in SPOTS:
		map_items.append({"id":rp,"title":loc(rp),"position":SPOTS[rp],"color":MINT if progress.get(rp,{}).get("done",false) else BRASS,"done":progress.get(rp,{}).get("done",false)})
	if is_instance_valid(areas):
		for site in areas.SITES:
			var id:=String(site.id)
			var done: bool=bool(progress.get("districts",{}).get(id,{}).get("done",false))
			map_items.append({"id":id,"title":String(site.get("title_th" if lang=="th" else "title",id)),"position":site.position,"color":MINT if done else VIOLET,"done":done,"minor":true})
	for id in NARRATIVE_REGIONS:
		if NS.seen(_narrative_state(),id):
			map_items.append({"id":id,"title":NT.clue(id,lang).title,"position":NP.POSITIONS[id],"done":true,"minor":true})
	var skills: Array = []
	for skill in (rpg.legacy_list() if screen=="legacy" else rpg.skill_list()):
		skills.append({"id":skill.id,"title":skill.get("name_"+lang,skill.id),"branch":skill.get("path","Legacy"),"description":skill.get("desc_"+lang,""),"cost":skill.cost,"level":skill.rank,"max_level":skill.max_rank,"available":skill.can_buy,"prerequisite":skill.get("prereq","")})
	var close_hint := ""
	if not closest.is_empty(): close_hint = (("Square" if pad_type=="ps" else "X") if pad_used else "E")+"  ·  "+String(closest.title)
	elif nearest_region in PROVINCES and not progress.get(nearest_region,{}).get("done",false): close_hint = _entry(nearest_region,"objective")
	ui.set_status({"hp":hp,"max_hp":stat.get("max_hp",100.0),"energy":energy,"max_energy":100.0,"equipped":G.title(equipped,lang),"level":rpg.level,"xp":rpg.xp,"xp_next":rpg.xp_needed(),"sp":rpg.skill_points,"shards":rpg.bank,"seed":rpg.run_seed,"position":player.position,"heading":player.yaw,"region":loc(nearest_region),"role":CL.get_role(selected_class).get(lang,""),"objective":_objective(),"hint":close_hint,"pad_active":pad_used,"pad_type":pad_type,"markers":map_items,"roads":world.roads,"canals":world.CANALS,"skills":skills,"scan_radius":stat.get("scan_radius",24.0),"relics":rpg.relics})

func _rain_zone(at:Vector3) -> String:
	if Rect2(-5.0,13.0,10.0,10.0).has_point(Vector2(at.x,at.z)): return "rain_eave"
	if Rect2(4.9,-7.9,5.6,3.1).has_point(Vector2(at.x,at.z)): return "rain_eave"
	for canal:Array in world.CANALS:
		if absf(at.x-float(canal[0]))<float(canal[1])*.5+3.7:return "canal"
	return "rain"

func _step_surface(at:Vector3) -> String:
	var p:=Vector2(at.x,at.z)
	if _rain_zone(at)=="rain_eave":return "wood"
	for canal:Array in world.CANALS:
		if absf(at.x-float(canal[0]))<float(canal[1])*.5+2.:return "wood"
	for road:Array in world.roads:
		if Geometry2D.get_closest_point_to_segment(p,road[0],road[1]).distance_to(p)<float(road[2])*.5:return "stone"
	return "mud"

func _process(dt: float) -> void:
	if screen!="play":
		if browser_playtest==null: return
		update_clock+=dt
		if update_clock>=0.18:
			update_clock=0.0
			_playtest_snapshot()
		return
	time_played+=dt
	if not active_area.is_empty() and is_instance_valid(areas) and (not is_instance_valid(coop) or not coop.guest()):
		var site := _site(active_area)
		if not site.is_empty() and String(site.kind)=="defend" and player.position.distance_to(Vector3(site.position)+Vector3.UP) <= 7.0:
			_area_event(active_area,"hold",dt)
	recorder.tick(dt,Vector2(player.velocity.x,player.velocity.z).length(),energy)
	energy=minf(100.0,energy+dt*float(game_stats.get("energy_rate",22.0)))
	cooldown=maxf(0,cooldown-dt)
	hp=minf(float(game_stats.get("max_hp",100.0)),hp+float(game_stats.get("regen",0.0))*dt)
	update_clock+=dt
	save_clock+=dt
	if update_clock>0.13:
		update_clock=0.0
		closest=_nearest()
		var best := 1000.0
		for rp in SPOTS:
			var d: float = player.position.distance_to(SPOTS[rp])
			if d<best:
				nearest_region=rp
				best=d
		sound.bed(_rain_zone(player.global_position))
		var threat:bool=_alive_at(nearest_region)>0 or (is_instance_valid(coop) and coop.nearby_replica(player.global_position))
		sound.set_mood("boss" if final_wave==3 and final_alive>0 else ("combat" if threat else A.field_mood(time_played,_restored())))
		if nearest_region in PROVINCES and (not is_instance_valid(coop) or not coop.guest()):
			var p: Dictionary = progress[nearest_region]
			if best<26.0 and not p.spawned and not p.done:
				p.spawned=true
				_spawn_pack(nearest_region,3 if nearest_region in ["pump","tower"] else 2)
		if is_instance_valid(coop) and coop.host():
			for e in live:
				if is_instance_valid(e) and not e.get_meta("dead",false) and int(e._mode) in [0,3]: e.target=coop.target_for(e)
		for o in nodes:
			if is_instance_valid(o.glyph) and o.decor.visible: o.glyph.rotation.y += 0.09
		_status()
	if save_clock>12.0:
		save_clock=0.0
		_write()
