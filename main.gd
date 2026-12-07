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
var player: CharacterBody3D
var ui: CanvasLayer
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
		if film.has_signal("cue_requested"): film.connect("cue_requested",func(id:String,db:float): sound.cue(id,db))
	player = P.new()
	add_child(player)
	player.position = Vector3(0, 1.1, 12)
	recorder = I.new()
	player.camera.add_child(recorder)
	recorder.hide()
	player.use_request.connect(_interact)
	player.pulse_request.connect(_pulse)
	player.took_step.connect(func(): sound.cue("step-gravel0",-24.0,0.92+randf()*0.15))
	player.dashed.connect(func(): sound.cue("dash",-12.0))
	ui = H.new()
	add_child(ui)
	ui.action.connect(_action,CONNECT_DEFERRED)
	if ui.has_signal("touch_axes"): ui.connect("touch_axes",_touch_axes)
	ui.set_language(lang)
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
	_screen("title",{"continue":rpg.has_save() and rpg.active,"can_continue":rpg.has_save() and rpg.active,"shards":rpg.bank,"seed":rpg.run_seed,"subtitle":t("บ้านท่าขีด · พ.ศ. ๒๕๔๗","Ban Tha Khit · 2004")})

func _screen(name: String, data: Dictionary = {}) -> void:
	if name=="help": help_from=screen
	screen = name
	ui.visible=name!="cinematic"
	if is_instance_valid(subtitles): subtitles.visible = name=="play"
	player.active = name == "play"
	if is_instance_valid(recorder): recorder.visible=player.active
	if player.active:
		if opened:
			player.capture()
	else:
		player.release()
	encounter_root.process_mode = Node.PROCESS_MODE_INHERIT if player.active else Node.PROCESS_MODE_DISABLED
	ui.show_screen(name,data)
	_status()

func _action(id: String, arg: String) -> void:
	match id:
		"new","retry": _new()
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
		"equip": _equip(arg); _screen("play")
		"buy": _buy(arg)
		"skip": _screen("play")
		"quit_to_title","title","menu":
			if rpg.active: _write()
			_title()
		"language":
			if arg in ["th","en"]:
				lang = arg
				subtitles.language=lang
				ui.set_language(lang)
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
				var stats: Dictionary = rpg.stats()
				hp = minf(float(stats.get("max_hp",100.0)),hp + 8.0)
				_apply_stats()
				_write()
			_status()
		"buy_legacy":
			if rpg.buy_legacy(arg): sound.cue("switch")
			_status()
		"choice": _end(arg)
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

func _new() -> void:
	var durable: Dictionary = rpg.load_game()
	if not durable.get("ok",false) and rpg.has_save():
		ui.toast(t("โหลดของเดิมไม่ได้ เริ่มคืนใหม่","Previous save unreadable; starting a new night"))
	rpg.new_run(0)
	time_played = 0.0
	hp = float(rpg.stats().get("max_hp",100.0))
	energy = 100.0
	final_wave = 0
	final_alive = 0
	progress = {}
	for rp in PROVINCES:
		progress[rp] = {"read":[],"solved":false,"challenge":0,"done":false,"spawned":false}
	progress["records"] = []
	progress["ending"] = ""
	progress["gear"] = ["recorder"]
	progress["districts"]={}
	active_area=""
	site_live.clear()
	equipped="recorder"
	recorder.change_tool(equipped,G.ITEMS.recorder.tint)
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
	_film("intro","play")

func _continue() -> void:
	var restored: Dictionary = rpg.load_game()
	if not restored.get("ok",false) or not rpg.active:
		ui.toast(t("ไม่มีคืนที่ค้างอยู่","No active night saved"))
		return
	var s: Dictionary = restored.get("extra",{})
	progress = s.get("progress",{})
	if not progress.has("market") or not progress.has("records"): _new(); return
	for rp in PROVINCES: progress[rp]["spawned"] = false
	active_area=""
	site_live.clear()
	if not progress.has("districts"): progress["districts"]={}
	final_wave = 0
	final_alive = 0
	var coords: Array = s.get("position", [0,1.1,12])
	if coords.size()<3: coords = [0,1.1,12]
	player.position = Vector3(clampf(float(coords[0]),-185,185), 1.1, clampf(float(coords[2]),-185,185))
	player.yaw = float(s.get("yaw",0.0))
	player.pitch = 0.0
	hp = clampf(float(s.get("hp",100.0)),1.0,float(rpg.stats().get("max_hp",100.0)))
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
	if not rpg.active: return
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
	if kind in ["survey","station"]:
		sign.visibility_range_end=23.0
		sign.visibility_range_end_margin=3.0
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
			"stash": off = progress.get("records",[]).has(o.id)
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
	var rp: String = o.region
	match String(o.kind):
		"camp":
			hp = float(rpg.stats().get("max_hp",100.0))
			energy = 100.0
			sound.cue("open")
			ui.toast(t("พักและบันทึกแล้ว · กด K เพื่ออัปสกิล","Rested and saved · Press K for skills"))
			_write()
		"merchant":
			if merchant.has_method("greet"): merchant.greet()
			_show_shop()
		"stash":
			var rec: Array = progress.records
			if not rec.has(o.id):
				rec.append(o.id)
				rpg.award_encounter(o.id,1)
				_apply_stats()
				sound.cue("clue")
				ui.toast(t("ได้เศษเทปและ XP","Tape fragment found · XP earned"))
				_refresh_marks()
		"note":
			var info: Dictionary = progress[rp]
			var pulled: Array = info.read
			if not pulled.has(o.id):
				pulled.append(o.id)
				rpg.grant_xp(24)
				sound.cue("clue")
			ui.toast(_entry(rp,"line") if pulled.size()==1 else _entry(rp,"reveal"))
			_refresh_marks()
			_write()
		"altar":
			_altar(rp)
		"survey":
			_begin_area(rp)
		"station":
			_area_event(rp,"interact",int(o.get("station",0)))
		"finale":
			_finale()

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
	hp = minf(hp+42.0,float(rpg.stats().get("max_hp",100.0)))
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
	_screen("choice",{"title":t("ให้ใครเล่าเรื่องคืนนี้?","Who gets to tell this night?"),"body":t("เทปส่วนตัวอยู่กับฝน ส่วนเสียงที่หมู่บ้านยินยอมให้เล่า คุณจะส่งต่ออย่างไร","Fon keeps the private tape. How will you share the stories the village consented to tell?"),"choices":[{"id":"broadcast","title":t("เปิดไมค์ให้ฝน","Give Fon the microphone")},{"id":"archive","title":t("จัดวงดูรูปที่ตลาด","Hold a photo gathering")}]})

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
		e.strike.connect(_damage)
		var boss := rp=="finale" and final_wave==3 and i==0
		var shape := 3 if boss else (4 if rp=="tower" and i==0 else (5 if rp=="pump" and i==0 else posmod(i+rpg.roll_int(0,2),3)))
		e.setup(player, 3 if boss else (2 if rp in ["tower","finale"] else 1),shape)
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
	_apply_stats()
	hp = minf(hp+10,float(rpg.stats().get("max_hp",100.0)))
	if rp=="finale": final_alive = maxi(0,final_alive-1)
	sound.cue("clue",-14)
	_status()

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
	var spec: Dictionary=G.ITEMS.get(equipped,G.ITEMS.recorder)
	if cooldown > 0.0 or energy < float(spec.cost) or screen != "play": return
	var stats: Dictionary = rpg.stats()
	var cur := _nearest()
	if not cur.is_empty() and cur.region=="school" and cur.kind=="altar" and int(progress["school"].challenge)==1 and not progress["school"].solved:
		_altar("school",true)
		return
	energy -= float(spec.cost)
	cooldown = clampf(float(stats.get("pulse_cooldown",0.42))*float(spec.factor),0.15,2.5)
	sound.cue("pulse",-6,0.80 if equipped=="bell" else (1.23 if equipped=="thread" else 1.0))
	recorder.flash()
	var origin: Vector3 = player.camera.global_position
	var direction: Vector3 = -player.camera.global_transform.basis.z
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
	var route := "archive" if arg=="archive" else "broadcast"
	progress.ending=route
	var paid: int = rpg.end_run(true)
	rpg.save_game()
	sound.cue("end",-8)
	var head := t("ภาพที่เผื่อขอบไว้","Room at the Edges") if route=="archive" else t("เสียงที่ไปถึง","A Voice That Carried")
	var body := t("ฝนหนีบรูปเต็มกรอบไว้เหนือโต๊ะข้าวแกง คราวนี้คนท้ายคลองได้ชี้บ้านของตัวเองบนรูป","Fon hangs the uncropped print above the food counter. This time the last house gets to point to itself.") if route=="archive" else t("เช้าอาทิตย์ ฝนเปิดไมค์เล่าด้วยเสียงของตัวเอง แล้วรอจนบ้านท้ายคลองตอบกลับมา","On Sunday, Fon speaks in her own voice and waits until the last house answers back.")
	_film("ending","ending",{"title":head,"body":body,"seconds":int(time_played),"reward":paid,"shards":rpg.bank})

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
			enemy.strike.connect(_damage)
			enemy.setup(player,int(s.get("tier",1)),int(list[k]))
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
	_screen("cinematic")
	ui.hide()
	film.play(player.camera,lang,kind)

func _film_ended(_kind: String, _skipped: bool) -> void:
	if screen!="cinematic": return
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
	_screen("shop",{"items":catalog,"balance":rpg.fragments,"line":merchant.dialogue(lang,_restored())})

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

func _apply_stats() -> void:
	var stats: Dictionary = rpg.stats()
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
	if _restored()==4: return t("ไปที่ท่าน้ำปลายคลอง · ระลอก ","Reach the canal landing · Wave ")+str(final_wave)+"/3"
	return t("คืนสัญญาณหมู่บ้าน ","Restore village signals ")+str(_restored())+"/4"

func _status() -> void:
	if not is_instance_valid(ui): return
	_playtest_snapshot()
	var stat: Dictionary = rpg.stats()
	var map_items: Array = []
	for rp in SPOTS:
		map_items.append({"id":rp,"title":loc(rp),"position":SPOTS[rp],"color":MINT if progress.get(rp,{}).get("done",false) else BRASS,"done":progress.get(rp,{}).get("done",false)})
	if is_instance_valid(areas):
		for site in areas.SITES:
			var id:=String(site.id)
			var done: bool=bool(progress.get("districts",{}).get(id,{}).get("done",false))
			map_items.append({"id":id,"title":String(site.get("title_th" if lang=="th" else "title",id)),"position":site.position,"color":MINT if done else VIOLET,"done":done,"minor":true})
	var skills: Array = []
	for skill in (rpg.legacy_list() if screen=="legacy" else rpg.skill_list()):
		skills.append({"id":skill.id,"title":skill.get("name_"+lang,skill.id),"branch":skill.get("path","Legacy"),"description":skill.get("desc_"+lang,""),"cost":skill.cost,"level":skill.rank,"max_level":skill.max_rank,"available":skill.can_buy,"prerequisite":skill.get("prereq","")})
	var close_hint := ""
	if not closest.is_empty(): close_hint = "E  ·  "+String(closest.title)
	elif nearest_region in PROVINCES and not progress.get(nearest_region,{}).get("done",false): close_hint = _entry(nearest_region,"objective")
	ui.set_status({"hp":hp,"max_hp":stat.get("max_hp",100.0),"energy":energy,"max_energy":100.0,"equipped":G.title(equipped,lang),"level":rpg.level,"xp":rpg.xp,"xp_next":rpg.xp_needed(),"sp":rpg.skill_points,"shards":rpg.bank,"seed":rpg.run_seed,"position":player.position,"heading":player.yaw,"region":loc(nearest_region),"objective":_objective(),"hint":close_hint,"markers":map_items,"roads":world.roads,"skills":skills,"scan_radius":stat.get("scan_radius",24.0),"relics":rpg.relics})

func _process(dt: float) -> void:
	if screen!="play":
		if browser_playtest==null: return
		update_clock+=dt
		if update_clock>=0.18:
			update_clock=0.0
			_playtest_snapshot()
		return
	time_played+=dt
	if not active_area.is_empty() and is_instance_valid(areas):
		var site := _site(active_area)
		if not site.is_empty() and String(site.kind)=="defend" and player.position.distance_to(Vector3(site.position)+Vector3.UP) <= 7.0:
			_area_event(active_area,"hold",dt)
	recorder.tick(dt,Vector2(player.velocity.x,player.velocity.z).length(),energy)
	energy=minf(100.0,energy+dt*22.0)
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
		if nearest_region in ["pump","finale"]: sound.bed("frog")
		else: sound.bed("rain")
		if nearest_region in PROVINCES:
			var p: Dictionary = progress[nearest_region]
			if best<26.0 and not p.spawned and not p.done:
				p.spawned=true
				_spawn_pack(nearest_region,3 if nearest_region in ["pump","tower"] else 2)
		for o in nodes:
			if is_instance_valid(o.glyph) and o.decor.visible: o.glyph.rotation.y += 0.09
		_status()
	if save_clock>12.0:
		save_clock=0.0
		_write()
