extends Node3D

const P = preload("res://src/core/player.gd")
const W = preload("res://src/core/world.gd")
const R = preload("res://src/core/rpg.gd")
const H = preload("res://src/core/hud.gd")
const E = preload("res://src/core/echo.gd")
const A = preload("res://src/systems/atmosphere.gd")
const I = preload("res://src/systems/instrument.gd")
const G = preload("res://src/systems/gear.gd")
const CELL_ECONOMY = preload("res://src/systems/cell_economy.gd")
const D = preload("res://src/systems/difficulty.gd")
const C = preload("res://src/systems/captions.gd")
const V = preload("res://src/systems/weather.gd")
const CL = preload("res://src/systems/classes.gd")
const ST = preload("res://src/story/story_arc.gd")
const NT = preload("res://src/story/narrative_text.gd")
const NS = preload("res://src/story/narrative_progress.gd")
const NP = preload("res://src/story/narrative_props.gd")
const SAL = preload("res://src/systems/salvage.gd")
const CASE = preload("res://src/systems/salvage_case.gd")
const QR = preload("res://src/story/quest_routes.gd")
const CG = preload("res://src/systems/coop_game.gd")
const MARKET_LEDGER = preload("res://src/world/market_ledger.tscn")
const MARKET_DEDUCTION = preload("res://src/world/market_deduction.gd")
const CONTEXT_STOW_SCREENS:=["shop","dialogue","choice","ledger"]
const WHEEL = preload("res://src/systems/gear_wheel.gd")
const WHEEL_STATE = preload("res://src/systems/gear_wheel_state.gd")
const FOCUS = preload("res://src/systems/interaction_focus.gd")
const ROUTE_CARD = preload("res://src/systems/field_route.gd")
const FAR_SHORE_LOOP = preload("res://src/systems/field_ambush.gd")
const GRAPHICS = preload("res://src/systems/graphics_settings.gd")
const PARTY_BOTS = preload("res://src/systems/party_bots.gd")
const PARTY_AVATAR = preload("res://src/systems/coop_avatar.gd")
const REDESIGN_STORY = preload("res://src/story/redesign_story.gd")
const JUMPSCARE = preload("res://src/systems/jumpscare.gd")
const INTERIORS = preload("res://src/world/district_interiors.gd")
const ONBOARDING = preload("res://src/systems/onboarding.gd")
const PEOPLE = preload("res://src/world/village_npcs.gd")
const DISPLAY_PREFS := "user://monsoon_display.cfg"
const Q = preload("res://src/story/quest_data.gd")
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
var interiors: Node3D
var village_people: Node3D
var valley_light: Node3D
var player: CharacterBody3D
var ui: CanvasLayer
var coop:Node
var field_loop:Node3D
var normal_save_path := ""
var field_wheel:=WHEEL_STATE.new()
var wheel_face:CanvasLayer
var market_ledger:CanvasLayer
var ledger_marker:Dictionary={}
var ledger_key_ready:=false
var ledger_from_mali:=false
var context_fire_guard:=0.
var field_holstered:=false
var wheel_last_touch:=-1
var wheel_pad_axis:=Vector2.ZERO
var wheel_pad_trigger:=false
var wheel_input_guard:=0.
var wheel_hold_fire:=false
var wheel_restore_pointer:=Input.MOUSE_MODE_VISIBLE
var wheel_restore_process:=Vector2i.ONE
var atlas_survey:=preload("res://src/systems/atlas_survey.gd").new()
var graphics: RefCounted
var party_bots: RefCounted
var party_avatars: Dictionary = {}
var party_claim_key := ""
var party_failure_done := false
var party_replica_mode := false
var local_downed := false
var redesign_story_state: Dictionary = {}
var jumpscare_director: Node
var scare_actors: Dictionary = {}
var scare_net_serial := 0
var route_card:=ROUTE_CARD.new()
var route_trail:Node3D
var onboarding: CanvasLayer
var pad_used := false
var pad_type := "xbox"
var pad_detected := "xbox"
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
var cinematic_hidden_glyphs: Array = []
var equipped := "recorder"
var selected_class := "listener"
var story_choice_open := false
var conversation_camera:Camera3D
var narrative_active := ""
var cache_radii:Array[int]=[]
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
var cells:=preload("res://src/systems/field_cells.gd").new()
var cooldown := 0.0
var dry_notice := 0.0
var time_played := 0.0
var update_clock := 0.0
var graphics_sample_clock := 0.0
var graphics_frame_ms := 0.0
var graphics_frame_count := 0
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
var controls_from := "pause"
var browser_playtest = null
var playtest_last_action := ""
var boot_units: Array = []
var boot_cursor := 0
var boot_complete := false
var boot_pending := ""

func _ready() -> void:
	DisplayServer.window_set_title("MONSOON: Voices Across the Water")
	rpg.load_game()
	graphics=GRAPHICS.new(null,"web" if OS.has_feature("web") else "")
	graphics.load_from_file(DISPLAY_PREFS)
	_apply_graphics()
	# Fast essentials only: the title screen must be interactive within the
	# first second. Heavy construction runs in time-sliced units behind the
	# title (see _boot_collect/_boot_drive); headless tooling builds at once.
	player = P.new()
	add_child(player)
	player.position = Vector3(0, 1.1, 12)
	player.use_request.connect(_use_focused)
	player.pulse_request.connect(_pulse)
	player.cycle_request.connect(_cycle_field_gear)
	player.refit_request.connect(_refit_field_cell)
	add_child(interact_root)
	add_child(encounter_root)
	sound = A.new()
	add_child(sound)
	subtitles=C.new()
	add_child(subtitles)
	sound.heard.connect(subtitles.note)
	player.took_step.connect(func(): sound.footstep(_step_surface(player.global_position)))
	player.dashed.connect(func(): sound.cue("dash",-12.0))
	player.dashed.connect(func(): player.rumble(0.22,0.34,0.18))
	ui = H.new()
	add_child(ui)
	onboarding = ONBOARDING.new()
	add_child(onboarding)
	onboarding.install(player)
	onboarding.finished.connect(func(_reason: String): _write())
	wheel_face=WHEEL.new()
	add_child(wheel_face)
	market_ledger=MARKET_LEDGER.instantiate()
	add_child(market_ledger)
	market_ledger.completed.connect(_read_market_ledger)
	market_ledger.closed.connect(_leave_market_ledger)
	market_ledger.handling.connect(func():sound.cue("clue",-17.))
	ui.action.connect(_action,CONNECT_DEFERRED)
	if ui.has_signal("touch_axes"): ui.connect("touch_axes",_touch_axes)
	ui.ui_tone.connect(func(kind:String):
		if kind=="hover": sound.ui("ui_hover",-22.)
		elif kind=="back": sound.ui("ui_back",-17.)
		else: sound.ui("ui_confirm",-15.))
	ui.set_language(lang)
	world = W.new()
	add_child(world)
	valley_light=V.new()
	add_child(valley_light)
	_install_pad_menu()
	normal_save_path=rpg.save_path
	_setup_web_playtest()
	_boot_collect()
	if DisplayServer.get_name()=="headless":
		while boot_cursor < boot_units.size():
			boot_units[boot_cursor].call()
			boot_cursor += 1
		_boot_finalize()
	else:
		ui.set_boot_progress(0.0)
	_title()

func _boot_collect() -> void:
	# Ordered construction units. Dependencies: the weather install needs the
	# world's environment nodes (first steps), the route survey needs finished
	# roads, and recorder/coop/field wiring expects a complete village.
	boot_units.clear()
	var world_steps: Array = world.build_steps()
	var first_flush := 3
	for i in world_steps.size():
		boot_units.append(world_steps[i])
		if world_steps[i] == world._flush_meshes:
			first_flush = i
			break
	# Sky, water and rain frame the village while it materializes.
	boot_units.append(func(): valley_light.install(world,player))
	for i in range(first_flush+1, world_steps.size()):
		boot_units.append(world_steps[i])
	boot_units.append(func(): valley_light.register_dynamic_practicals(world))
	boot_units.append(_boot_interiors)
	boot_units.append(_boot_people)
	if ResourceLoader.exists("res://src/core/areas.gd"):
		var area_script: Script=load("res://src/core/areas.gd")
		if area_script!=null and area_script.can_instantiate():
			areas=area_script.new()
			add_child(areas)
			for unit in areas.site_steps():
				boot_units.append(unit)
	boot_units.append(_boot_props)
	# Field audio decodes one clip per frame instead of blocking the title;
	# warm_next no-ops once every clip is warm and in headless tooling.
	for i in 32: boot_units.append(func(): sound.warm_next())
	if ResourceLoader.exists("res://src/world/merchant.gd"):
		boot_units.append(_boot_merchant)
	if ResourceLoader.exists("res://src/story/cinematic.gd") and DisplayServer.get_name()!="headless":
		boot_units.append(_boot_film)
	boot_cursor = 0

func _boot_interiors() -> void:
	interiors=INTERIORS.new()
	add_child(interiors)
	interiors.build()

func _boot_people() -> void:
	village_people=PEOPLE.new()
	add_child(village_people)
	village_people.build()

func _boot_props() -> void:
	narrative_art=NP.new()
	add_child(narrative_art)
	narrative_art.build()

func _boot_merchant() -> void:
	merchant=load("res://src/world/merchant.gd").new()
	add_child(merchant)
	merchant.position=Vector3(-3.4,0,5.2)

func _boot_film() -> void:
	film=load("res://src/story/cinematic.gd").new()
	add_child(film)
	film.finished.connect(_film_ended)
	film.skip_guard=_request_film_skip
	if film.has_signal("cue_requested"): film.connect("cue_requested",func(id:String,db:float): sound.cue(id,db))

func _boot_drive() -> void:
	if boot_complete or boot_cursor >= boot_units.size(): return
	var started := Time.get_ticks_msec()
	while boot_cursor < boot_units.size():
		boot_units[boot_cursor].call()
		boot_cursor += 1
		if Time.get_ticks_msec() - started >= 9: break
	if is_instance_valid(ui): ui.set_boot_progress(float(boot_cursor)/float(maxi(1,boot_units.size())))
	if boot_cursor >= boot_units.size():
		_boot_finalize()

func _canonical_character_for_class(role_id:String=selected_class) -> String:
	match role_id:
		"keeper": return PARTY_BOTS.CHARACTER_KHIM
		"warden": return PARTY_BOTS.CHARACTER_EK
		"runner": return PARTY_BOTS.CHARACTER_AOM
		_: return PARTY_BOTS.CHARACTER_TON

func _party_visual_role(character:String) -> String:
	match character:
		PARTY_BOTS.CHARACTER_KHIM: return "keeper"
		PARTY_BOTS.CHARACTER_EK: return "warden"
		PARTY_BOTS.CHARACTER_AOM: return "runner"
		_: return "listener"

func _party_color(character:String) -> Color:
	match character:
		PARTY_BOTS.CHARACTER_KHIM: return Color("#e6aaca")
		PARTY_BOTS.CHARACTER_EK: return Color("#f2bd7c")
		PARTY_BOTS.CHARACTER_AOM: return Color("#c9dda4")
		_: return Color("#92e0cd")

func _party_clear() -> void:
	for avatar in party_avatars.values():
		if is_instance_valid(avatar): avatar.queue_free()
	party_avatars.clear()
	party_bots=null
	party_claim_key=""

func _party_spawn_avatar(character:String,at:Vector3) -> Node3D:
	if party_avatars.has(character) and is_instance_valid(party_avatars[character]): return party_avatars[character]
	var avatar:Node3D=PARTY_AVATAR.new()
	add_child(avatar)
	avatar.position=at
	avatar.set_meta("party_character",character)
	avatar.build(character,_party_color(character),{"ton":"ต้น","khim":"ขิม","aom":"อ้อม","ek":"เอก"}.get(character,character.capitalize()),_party_visual_role(character))
	party_avatars[character]=avatar
	return avatar

func _party_prune_avatars(wanted:Dictionary) -> void:
	for character in party_avatars.keys():
		if wanted.has(character): continue
		if is_instance_valid(party_avatars[character]): party_avatars[character].queue_free()
		party_avatars.erase(character)

func _party_sync_avatars() -> void:
	var wanted:Dictionary={}
	if party_bots!=null:
		for row in party_bots.roster():
			if bool(row.get("bot",false)): wanted[str(row.character)]=row
	_party_prune_avatars(wanted)
	for character in PARTY_BOTS.CHARACTER_IDS:
		if not wanted.has(character): continue
		var row:Dictionary=wanted[character]
		var at:=PARTY_BOTS.vec3(row.get("position"),player.position)
		_party_spawn_avatar(String(character),at)

func _party_claims_from_poses(pose_rows:Dictionary) -> Dictionary:
	var host_character:=_canonical_character_for_class()
	var claims:Dictionary={"host":{"character":host_character}}
	for seat in PARTY_BOTS.SEAT_ORDER:
		if seat==PARTY_BOTS.SEAT_HOST or not pose_rows.has(seat): continue
		var pose:Variant=pose_rows[seat]
		if not pose is Dictionary: continue
		var row:Dictionary=pose
		var role:Dictionary=CL.get_role(str(row.get("role","listener")))
		claims[seat]={"character":_canonical_character_for_class(String(role.id))}
	return claims

func _party_claims() -> Dictionary:
	var pose_rows:Dictionary={}
	if is_instance_valid(coop) and coop.host(): pose_rows=coop.poses
	return _party_claims_from_poses(pose_rows)

func _party_key_for_claims(claims:Dictionary) -> String:
	var parts:Array[String]=[]
	for seat in PARTY_BOTS.SEAT_ORDER:
		if not claims.has(seat): continue
		var item:Variant=claims[seat]
		var character:=""
		if item is Dictionary: character=PARTY_BOTS.normalize_character(Dictionary(item).get("character",""))
		elif item is String: character=PARTY_BOTS.normalize_character(item)
		parts.append(String(seat)+"="+character)
	return "|".join(parts)

func _party_transfer_runtime_state(previous:Dictionary) -> void:
	if party_bots==null or previous.is_empty(): return
	var shared_keys:Array[String]=["hp","max_hp","alive","downed","attack_clock","distract_clock","support_clock","investigate_clock","recovery_clock","recovered_clock","revive_progress","investigation_progress","heading"]
	var position_keys:Array[String]=["position","hold_position","investigation_position"]
	var bot_keys:Array[String]=["state","command","follow_target","command_target","action_state"]
	var snap:Dictionary=party_bots.snapshot()
	for member in snap.get("members",[]):
		if not member is Dictionary: continue
		var row:Dictionary=member
		var character:=str(row.get("character",""))
		if not previous.has(character): continue
		var before:Dictionary=previous[character]
		for key in shared_keys:
			if before.has(key): row[key]=before[key]
		for key in position_keys:
			if before.has(key): row[key]=PARTY_BOTS.pack_vec3(PARTY_BOTS.vec3(before[key],Vector3(row.position) if row.get("position") is Vector3 else Vector3.ZERO))
		if bool(before.get("bot",false)) and bool(row.get("bot",false)):
			for key in bot_keys:
				if before.has(key): row[key]=before[key]
		if bool(row.get("bot",false)) and (bool(row.get("downed",false)) or float(row.get("hp",0.0))<=0.0):
			row["state"]=PARTY_BOTS.STATE_DOWNED
			row["alive"]=false
			row["downed"]=true
	party_bots.restore_snapshot(snap)

func _party_reconfigure(claims:Dictionary,origin:Vector3=Vector3.ZERO,mirror_host:bool=true) -> void:
	var previous:Dictionary={}
	if party_bots!=null:
		for row in party_bots.roster(): previous[str(row.character)]=row
	var at:=origin
	if at==Vector3.ZERO and is_instance_valid(player): at=player.position
	var roster:=PARTY_BOTS.derive_roster(claims,_canonical_character_for_class())
	party_bots=PARTY_BOTS.new()
	party_bots.configure(roster,at)
	_party_transfer_runtime_state(previous)
	party_claim_key=_party_key_for_claims(claims)
	if mirror_host: _party_update_host_mirror()

func _party_refresh_claims() -> void:
	if party_bots==null or (is_instance_valid(coop) and coop.guest()): return
	var claims:=_party_claims()
	if _party_key_for_claims(claims)==party_claim_key: return
	party_replica_mode=false
	_party_reconfigure(claims,player.position)
	_party_sync_avatars()

func _party_reset() -> void:
	_party_clear()
	party_failure_done=false
	party_replica_mode=false
	local_downed=false
	var claims:=_party_claims()
	party_bots=PARTY_BOTS.new()
	party_bots.configure(PARTY_BOTS.derive_roster(claims,_canonical_character_for_class()),player.position)
	party_claim_key=_party_key_for_claims(claims)
	_party_update_host_mirror()
	if not is_instance_valid(coop) or not coop.guest(): _party_sync_avatars()

func _party_drop_network_replicas() -> void:
	if not party_replica_mode: return
	_party_prune_avatars({})
	party_claim_key=""
	party_replica_mode=false

func _party_character_for_seat(seat:String) -> String:
	if party_bots==null: return ""
	var wanted:=PARTY_BOTS.normalize_seat(seat)
	for row in party_bots.roster():
		if str(row.get("seat",""))==wanted: return str(row.get("character",""))
	return ""

func _party_local_seat() -> String:
	if is_instance_valid(coop) and coop.guest() and coop.net!=null:
		var seat:=PARTY_BOTS.normalize_seat(coop.net.self_id())
		if not seat.is_empty(): return seat
	return PARTY_BOTS.SEAT_HOST

func _party_set_member_max_hp(character:String,max_hp:float) -> void:
	if party_bots==null or character.is_empty(): return
	var current:Dictionary=party_bots.member(character)
	if current.is_empty() or absf(float(current.get("max_hp",100.0))-max_hp)<.01: return
	var snap:Dictionary=party_bots.snapshot()
	for member in snap.get("members",[]):
		if not member is Dictionary: continue
		var row:Dictionary=member
		if str(row.get("character",""))!=character: continue
		row["max_hp"]=PARTY_BOTS.qfloat(max_hp)
		row["hp"]=minf(float(row.get("hp",max_hp)),max_hp)
	party_bots.restore_snapshot(snap)

func _party_update_host_mirror() -> void:
	if party_bots==null: return
	var character:=_party_character_for_seat(PARTY_BOTS.SEAT_HOST)
	if character.is_empty(): return
	var max_hp:=float(_stats().get("max_hp",100.0))
	_party_set_member_max_hp(character,max_hp)
	var downed:=local_downed or hp<=0.0
	party_bots.update_human(character,{"position":player.position,"heading":player.yaw,"hp":hp,"max_hp":max_hp,"downed":downed,"alive":not downed and hp>0.0})

func _party_member_active(character:String) -> bool:
	if party_bots==null: return false
	var row:Dictionary=party_bots.member(character)
	return not row.is_empty() and bool(row.get("alive",false)) and not bool(row.get("downed",false)) and float(row.get("hp",0.0))>0.0

func _party_target_for(e:Node3D) -> Node3D:
	var best:Node3D=player
	var best_distance:=e.position.distance_squared_to(player.position) if player.active and hp>0.0 and not local_downed else INF
	for character in party_avatars.keys():
		var avatar:Node3D=party_avatars[character]
		if not is_instance_valid(avatar) or not _party_member_active(str(character)): continue
		var distance:=e.position.distance_squared_to(avatar.position)
		if distance<best_distance:
			best=avatar
			best_distance=distance
	return best

func _party_peer_max_hp(pose:Dictionary) -> float:
	var reported:=float(pose.get("mh",0.0))
	if reported>=1.0 and reported<=260.0: return reported
	return maxf(1.0,100.0+float(CL.get_role(str(pose.get("role","listener"))).hp))

func _party_host_regen(dt:float) -> void:
	if not is_instance_valid(coop) or not coop.host(): return
	var mult:=float(D.profile_for(_difficulty_id()).get("regen_mult",1.0))
	for seat in ["p1","p2","p3"]:
		if not coop.poses.has(seat): continue
		var pose:Dictionary=coop.poses[seat]
		var current:=float(pose.get("hp",100.0))
		if current<=0.0 or not bool(pose.get("alive",true)): continue
		var role:Dictionary=CL.get_role(str(pose.get("role","listener")))
		pose["hp"]=minf(_party_peer_max_hp(pose),current+float(role.regen)*mult*dt)
		pose["alive"]=true
		pose["dn"]=false

func _party_human_context() -> Array:
	var rows:Array=[]
	if party_bots==null: return rows
	for row in party_bots.roster():
		if not bool(row.get("human",false)): continue
		var seat:=str(row.get("seat",""))
		var character:=str(row.get("character",""))
		if seat==PARTY_BOTS.SEAT_HOST:
			var downed:=local_downed or hp<=0.0
			rows.append({"character":character,"position":player.position,"heading":player.yaw,"hp":hp,"downed":downed,"alive":not downed and hp>0.0})
		elif is_instance_valid(coop) and coop.host() and coop.poses.has(seat):
			var pose:Dictionary=coop.poses[seat]
			var peer_hp:=clampf(float(pose.get("hp",100.0)),0.0,1000.0)
			var peer_down:=peer_hp<=0.0 or not bool(pose.get("alive",true))
			rows.append({"character":character,"position":PARTY_BOTS.vec3(pose.get("pos"),player.position),"heading":float(pose.get("a",pose.get("yaw",0.0))),"hp":peer_hp,"downed":peer_down,"alive":not peer_down})
	return rows

func _party_enter_downed() -> void:
	if party_failure_done or screen=="death": return
	var announce:=not local_downed
	local_downed=true
	player.velocity=Vector3.ZERO
	player.touch_move=Vector2.ZERO
	player.touch_look=Vector2.ZERO
	player.active=false
	player.release()
	if announce and is_instance_valid(ui):
		ui.toast(t("คุณล้มลง · รอเพื่อนหรือบอตช่วย","You are down · wait for a teammate or bot"))
	_status()

func _party_revive_local(value:float) -> void:
	var was_downed:=local_downed
	hp=clampf(value,0.0,float(_stats().get("max_hp",100.0)))
	if hp<=0.0: return
	local_downed=false
	if screen=="play" and was_downed:
		player.active=true
		player.capture()
	if was_downed and is_instance_valid(ui): ui.toast(t("ได้รับการช่วยขึ้นมาแล้ว","Revived by the party"))
	_status()

func _party_sync_local_vitals(value:float,downed:bool=false) -> void:
	if party_failure_done or screen=="death": return
	hp=clampf(value,0.0,float(_stats().get("max_hp",100.0)))
	if hp<=0.0 or downed:
		_party_enter_downed()
	elif local_downed:
		_party_revive_local(hp)

func _party_apply_vital_event(event:Dictionary) -> void:
	if party_bots==null: return
	var target:=str(event.get("target",""))
	var member:Dictionary=party_bots.member(target)
	if member.is_empty() or not bool(member.get("human",false)): return
	var kind:=str(event.get("type",""))
	var completed:=bool(event.get("completed",false))
	if kind=="revive" and not completed: return
	var seat:=str(member.get("seat",""))
	if seat==PARTY_BOTS.SEAT_HOST:
		var next_hp:=float(event.get("target_hp",hp+float(event.get("amount",0.0))))
		if kind=="support" or completed: _party_revive_local(next_hp)
	elif is_instance_valid(coop) and coop.host() and coop.poses.has(seat):
		var pose:Dictionary=coop.poses[seat]
		var next_peer_hp:=clampf(float(event.get("target_hp",float(pose.get("hp",100.0))+float(event.get("amount",0.0)))),0.0,_party_peer_max_hp(pose))
		if kind=="support" or completed:
			pose["hp"]=next_peer_hp
			pose["alive"]=next_peer_hp>0.0
			pose["dn"]=next_peer_hp<=0.0

func _party_authoritative_rows() -> Array[Dictionary]:
	var rows:Array[Dictionary]=[]
	if party_bots==null: return rows
	var network_replica:bool=party_replica_mode or (is_instance_valid(coop) and coop.guest())
	for source in party_bots.roster():
		var row:Dictionary=source
		if bool(row.get("human",false)) and not network_replica:
			var seat:=str(row.get("seat",""))
			if seat==PARTY_BOTS.SEAT_HOST:
				var downed:=local_downed or hp<=0.0
				row["hp"]=hp
				row["max_hp"]=float(_stats().get("max_hp",100.0))
				row["downed"]=downed
				row["alive"]=not downed and hp>0.0
			elif is_instance_valid(coop) and coop.host() and coop.poses.has(seat):
				var pose:Dictionary=coop.poses[seat]
				var peer_hp:=clampf(float(pose.get("hp",100.0)),0.0,1000.0)
				var peer_down:=peer_hp<=0.0 or not bool(pose.get("alive",true))
				row["hp"]=peer_hp
				row["max_hp"]=_party_peer_max_hp(pose)
				row["downed"]=peer_down
				row["alive"]=not peer_down
		row["active"]=bool(row.get("alive",false)) and not bool(row.get("downed",false)) and float(row.get("hp",0.0))>0.0
		row["local"]=str(row.get("seat",""))==_party_local_seat()
		rows.append(row)
	return rows

func _party_team_failed() -> bool:
	return PARTY_BOTS.team_failed(_party_authoritative_rows())

func _party_fail_run(broadcast:bool=true) -> void:
	if party_failure_done: return
	party_failure_done=true
	local_downed=false
	var paid: int = rpg.end_run(false)
	rpg.save_game()
	if broadcast and is_instance_valid(coop) and coop.host() and coop.has_method("broadcast_party_failure"):
		coop.broadcast_party_failure({"seconds":int(time_played)})
	_screen("death",{"title":t("คลื่นดับ","Signal lost"),"body":t("เศษเทปที่เก็บไว้ใช้ข้ามคืนได้","Banked fragments carry over to the next night"),"reward":paid,"shards":rpg.bank,"seconds":int(time_played)})

func _party_check_team_failure() -> bool:
	if party_failure_done or party_bots==null: return false
	if is_instance_valid(coop) and coop.guest(): return false
	if not _party_team_failed(): return false
	_party_fail_run(true)
	return true

func _party_network_position(value:Variant,fallback:Vector3) -> Vector3:
	var at:=PARTY_BOTS.vec3(value,Vector3.INF)
	if not at.is_finite(): return fallback
	at.x=clampf(at.x,-202.0,202.0)
	at.y=clampf(at.y,-1.0,18.0)
	at.z=clampf(at.z,-202.0,202.0)
	return at

func _party_network_rows() -> Array:
	var rows:Array=[]
	if party_bots==null or (is_instance_valid(coop) and coop.guest()): return rows
	for row in party_bots.roster():
		if not bool(row.get("bot",false)): continue
		rows.append({
			"c":str(row.character),
			"s":str(row.seat),
			"p":PARTY_BOTS.pack_vec3(Vector3(row.position)),
			"hp":PARTY_BOTS.qfloat(float(row.hp)),
			"mh":PARTY_BOTS.qfloat(float(row.max_hp)),
			"dn":bool(row.downed),
			"st":str(row.state),
			"a":PARTY_BOTS.pack_action_state(row.get("action_state",{}),row.get("character",""),row.get("state",PARTY_BOTS.STATE_FOLLOW),row.get("tool",""))
		})
	return rows

func _party_hud_rows() -> Array:
	var rows:Array=[]
	for row in _party_authoritative_rows():
		rows.append({
			"character":str(row.get("character","")),
			"seat":str(row.get("seat","")),
			"owner":str(row.get("owner","")),
			"human":bool(row.get("human",false)),
			"bot":bool(row.get("bot",false)),
			"hp":PARTY_BOTS.qfloat(float(row.get("hp",0.0))),
			"max_hp":PARTY_BOTS.qfloat(float(row.get("max_hp",100.0))),
			"alive":bool(row.get("alive",false)),
			"downed":bool(row.get("downed",false)),
			"active":bool(row.get("active",false)),
			"state":str(row.get("state","")),
			"local":bool(row.get("local",false))
		})
	return rows

func _party_apply_network_rows(player_rows:Variant,bot_rows:Variant,force:bool=false) -> void:
	if not force and (not is_instance_valid(coop) or not coop.guest()): return
	if party_bots==null: _party_reset()
	var claims:Dictionary={}
	var human_vitals:Dictionary={}
	var used_characters:Dictionary={}
	if player_rows is Array:
		for raw in Array(player_rows).slice(0,4):
			if not raw is Dictionary: continue
			var row:Dictionary=raw
			var seat:=PARTY_BOTS.normalize_seat(row.get("id",""))
			var character:=PARTY_BOTS.normalize_character(row.get("c",row.get("character","")))
			if seat.is_empty() or character.is_empty() or used_characters.has(character): continue
			used_characters[character]=true
			claims[seat]={"character":character}
			var at:=_party_network_position(row.get("p",row.get("position",[])),player.position)
			var hpv:=clampf(float(row.get("hp",100.0)),0.0,1000.0)
			var maxv:=clampf(float(row.get("mh",100.0)),1.0,1000.0)
			var down:=bool(row.get("dn",hpv<=0.0)) or hpv<=0.0
			human_vitals[character]={"position":at,"hp":hpv,"max_hp":maxv,"downed":down,"alive":not down and hpv>0.0}
	if not claims.has(PARTY_BOTS.SEAT_HOST): claims[PARTY_BOTS.SEAT_HOST]={"character":_canonical_character_for_class()}
	var key:=_party_key_for_claims(claims)
	if key!=party_claim_key: _party_reconfigure(claims,player.position,false)
	party_replica_mode=true
	for character in human_vitals.keys():
		party_bots.update_human(character,human_vitals[character])
	var wanted:Dictionary={}
	if bot_rows is Array:
		for raw in Array(bot_rows).slice(0,4):
			if not raw is Dictionary: continue
			var row:Dictionary=raw
			var character:=PARTY_BOTS.normalize_character(row.get("c",row.get("character","")))
			var seat:=PARTY_BOTS.normalize_seat(row.get("s",row.get("seat","")))
			var at:=_party_network_position(row.get("p",row.get("position",[])),Vector3.INF)
			if character.is_empty() or seat.is_empty() or not at.is_finite() or wanted.has(character): continue
			var hpv:=clampf(float(row.get("hp",100.0)),0.0,1000.0)
			var maxv:=clampf(float(row.get("mh",100.0)),1.0,1000.0)
			var down:=bool(row.get("dn",hpv<=0.0)) or hpv<=0.0
			var state:=PARTY_BOTS.normalize_state(row.get("st",row.get("state","")))
			if state.is_empty(): state=PARTY_BOTS.STATE_DOWNED if down else PARTY_BOTS.STATE_FOLLOW
			var action_state:Dictionary=row.get("a",{}) if row.get("a",{}) is Dictionary else {}
			wanted[character]={"seat":seat,"position":at,"hp":hpv,"max_hp":maxv,"downed":down,"alive":not down and hpv>0.0,"state":state,"action_state":action_state}
	var snap:Dictionary=party_bots.snapshot()
	var changed:=false
	for member in snap.members:
		var character:=str(member.character)
		if bool(member.human) and human_vitals.has(character):
			var hv:Dictionary=human_vitals[character]
			member["position"]=PARTY_BOTS.pack_vec3(Vector3(hv.position))
			member["hp"]=PARTY_BOTS.qfloat(float(hv.hp))
			member["max_hp"]=PARTY_BOTS.qfloat(float(hv.max_hp))
			member["downed"]=bool(hv.downed)
			member["alive"]=bool(hv.alive)
			changed=true
		elif bool(member.bot):
			if wanted.has(character):
				var bv:Dictionary=wanted[character]
				member["position"]=PARTY_BOTS.pack_vec3(Vector3(bv.position))
				member["hp"]=PARTY_BOTS.qfloat(float(bv.hp))
				member["max_hp"]=PARTY_BOTS.qfloat(float(bv.max_hp))
				member["downed"]=bool(bv.downed)
				member["alive"]=bool(bv.alive)
				member["state"]=str(bv.state)
				if bv.get("action_state") is Dictionary: member["action_state"]=Dictionary(bv.action_state).duplicate(true)
			else:
				member["hp"]=0.0
				member["downed"]=true
				member["alive"]=false
				member["state"]=PARTY_BOTS.STATE_DOWNED
			changed=true
	if changed: party_bots.restore_snapshot(snap)

	for character in party_avatars.keys():
		if wanted.has(character) and bool(party_bots.member(character).get("bot",false)): continue
		if is_instance_valid(party_avatars[character]): party_avatars[character].queue_free()
		party_avatars.erase(character)
	for character in PARTY_BOTS.CHARACTER_IDS:
		if not wanted.has(character): continue
		if not bool(party_bots.member(character).get("bot",false)): continue
		var data:Dictionary=wanted[character]
		var avatar:=_party_spawn_avatar(String(character),Vector3(data.position))
		var face:=player.position-Vector3(data.position)
		var heading:=atan2(face.x,face.z) if face.length_squared()>.04 else avatar.rotation.y
		avatar.move_to(Vector3(data.position),heading,data.get("action_state",{}))
		avatar.visible=true

func _party_tick(dt:float) -> void:
	if party_bots==null: return
	if is_instance_valid(coop) and coop.guest(): return
	_party_refresh_claims()
	_party_host_regen(dt)
	var enemies:Array=[]
	for e in live:
		if is_instance_valid(e) and not e.get_meta("dead",false):
			enemies.append({"id":str(e.get_instance_id()),"position":e.global_position,"hp":float(e.health)})
	var events:Array=party_bots.tick(dt,{
		"humans":_party_human_context(),
		"enemies":enemies,
	})
	for event in events:
		match str(event.get("type","")):
			"support","revive":
				_party_apply_vital_event(event)
			"damage":
				for e in live:
					if is_instance_valid(e) and str(e.get_instance_id())==str(event.get("target","")) and not e.get_meta("dead",false):
						e.hit(float(event.get("amount",0.0)),str(event.get("tool","generic")))
						break
			"distract":
				var character:=str(event.get("character",""))
				if party_avatars.has(character) and is_instance_valid(party_avatars[character]):
					for e in live:
						if is_instance_valid(e) and str(e.get_instance_id())==str(event.get("target","")) and not e.get_meta("dead",false):
							e.target=party_avatars[character]
							break
	for row in party_bots.roster():
		if not bool(row.get("bot",false)): continue
		var character:=str(row.get("character",""))
		if not party_avatars.has(character) or not is_instance_valid(party_avatars[character]): continue
		var avatar:Node3D=party_avatars[character]
		var at:Vector3=row.get("position",avatar.position)
		var action_state:Dictionary=row.get("action_state",{}) if row.get("action_state",{}) is Dictionary else {}
		var heading:=float(action_state.get("facing",row.get("heading",avatar.rotation.y)))
		avatar.move_to(at,heading,action_state)
		avatar.visible=true
	_party_check_team_failure()



func _redesign_state() -> Dictionary:
	if redesign_story_state.is_empty():
		redesign_story_state=REDESIGN_STORY.restore_campaign_state(progress.get("redesign_story",{}))
		progress["redesign_story"]=redesign_story_state
	return redesign_story_state

func _redesign_complete_scene(scene_id:String, grant_care:bool=true) -> bool:
	var result:Dictionary=REDESIGN_STORY.apply_scene_completion(_redesign_state(),scene_id)
	if not bool(result.get("accepted",false)): return false
	redesign_story_state=result.get("state",redesign_story_state)
	if grant_care:
		for mark in result.get("scene",{}).get("care_opportunities",[]):
			redesign_story_state=REDESIGN_STORY.grant_care_mark(redesign_story_state,str(mark))
	progress["redesign_story"]=redesign_story_state
	return true

func _redesign_complete_scenes(ids:Array, grant_care:bool=true) -> int:
	var count:=0
	for id in ids:
		if _redesign_complete_scene(str(id),grant_care): count+=1
	return count

func _redesign_prepare_new_run() -> void:
	redesign_story_state=REDESIGN_STORY.new_campaign_state()
	redesign_story_state["hero"]=_canonical_character_for_class()
	progress["redesign_story"]=redesign_story_state
	_redesign_complete_scenes(["SCN-P00","SCN-P01","SCN-P02","SCN-P03","SCN-P04","SCN-P05","SCN-P06"])

func _redesign_restore() -> void:
	if progress.get("redesign_story",{}) is Dictionary and not Dictionary(progress.get("redesign_story",{})).is_empty():
		redesign_story_state=REDESIGN_STORY.restore_campaign_state(progress.get("redesign_story",{}))
	else:
		redesign_story_state=REDESIGN_STORY.migrate_legacy_progress(progress)
		redesign_story_state["hero"]=_canonical_character_for_class()
		progress["redesign_story"]=redesign_story_state
		_redesign_complete_scenes(["SCN-P00","SCN-P01","SCN-P02","SCN-P03","SCN-P04","SCN-P05","SCN-P06"])

func _redesign_district_id(rp:String) -> String:
	return {"market":"market","school":"school_temple","pump":"pump","tower":"river_tower"}.get(rp,"")

func _redesign_complete_district(rp:String) -> void:
	var district:=_redesign_district_id(rp)
	if district.is_empty(): return
	var meta:Dictionary=REDESIGN_STORY.district_metadata().get(district,{})
	_redesign_complete_scenes(meta.get("ordered_scene_ids",[]))
	var completed:int=_redesign_state().get("districts_completed",[]).size()
	if completed>=2:
		_redesign_complete_scenes(["SCN-MID01","SCN-MID02","SCN-MID03"])
	if completed>=4:
		_redesign_complete_scenes(["SCN-FB01","SCN-FB02","SCN-A301","SCN-A302","SCN-A303","SCN-A304","SCN-CAMP04","SCN-A305","SCN-A306","SCN-A307","SCN-A308","SCN-A309","SCN-A310","SCN-A311"])
		ui.toast(t("ห้องลับเปิดแล้ว ความจริงของคืนน้ำท่วมเริ่มประกบกัน","The hidden room is open; the flood truth is coming together"))

func _redesign_final_wave_started() -> void:
	if _redesign_state().get("districts_completed",[]).size()>=4:
		_redesign_complete_scenes(["SCN-A401","SCN-A402"])

func _redesign_final_truth_ready() -> void:
	var before:int=_redesign_state().get("facts",[]).size()
	_redesign_complete_scenes(["SCN-A403","SCN-A404","SCN-A405","SCN-A406"])
	var after:int=_redesign_state().get("facts",[]).size()
	if after>before:
		ui.toast(t("หลักฐานครบแล้ว ทุกคนสามารถตัดสินใจตอนจบได้ในคืนเดียว","The proof is complete; every ending can be decided in this run"))

func _redesign_journal_entries(limit:int=4) -> Array:
	var entries:Array=[]
	var state:Dictionary=_redesign_state()
	var records:Dictionary=REDESIGN_STORY.scene_records()
	var completed:Array=state.get("completed_scenes",[])
	for scene_id in completed:
		var row:Dictionary=records.get(str(scene_id),{})
		if row.is_empty(): continue
		entries.append({"id":str(scene_id),"district":str(row.get("district","")),"title":str(row.get("title_th","")),"objective":str(row.get("objective_th",""))})
	if entries.size()>limit: entries=entries.slice(entries.size()-limit)
	return entries

func _redesign_journal_summary() -> String:
	var state:Dictionary=_redesign_state()
	var facts:int=state.get("facts",[]).size()
	var districts:int=state.get("districts_completed",[]).size()
	var endings:int=REDESIGN_STORY.available_endings(state).size()
	var latest:=t("รอฟังเสียงแรก","Waiting for the first voice")
	var entries:Array=_redesign_journal_entries(1)
	if not entries.is_empty():
		var row:Dictionary=entries[entries.size()-1]
		latest=str(row.get("title",""))
	if lang=="th":
		return "สมุดเรื่อง · พื้นที่หลัก "+str(districts)+"/4 · ข้อเท็จจริง "+str(facts)+"/15 · ทางจบ "+str(endings)+"/5 · ล่าสุด: "+latest
	return "Story journal · core districts "+str(districts)+"/4 · facts "+str(facts)+"/15 · endings "+str(endings)+"/5 · latest: "+latest

func _redesign_district_detail(rp:String) -> String:
	var district:=_redesign_district_id(rp)
	if district.is_empty(): return ""
	var meta:Dictionary=REDESIGN_STORY.district_metadata().get(district,{})
	var records:Dictionary=REDESIGN_STORY.scene_records()
	var completed:Array=_redesign_state().get("completed_scenes",[])
	var lines:Array=[]
	for scene_id in meta.get("ordered_scene_ids",[]):
		if completed.has(str(scene_id)) and records.has(str(scene_id)):
			lines.append("• "+str(records[str(scene_id)].get("title_th","")))
	if lines.is_empty():
		return t("ยังไม่ได้รวบรวมหลักฐานของเขตนี้","This district’s evidence is not assembled yet")
	return "
".join(lines.slice(0,4))

func _redesign_ending_rows() -> Array:
	var rows:Array=[]
	for id in REDESIGN_STORY.available_endings(_redesign_state()):
		var row:Dictionary=REDESIGN_STORY.ending_definition(str(id))
		rows.append({"id":id,"title":str(row.get("title_th","")),"description":str(row.get("choice_text_th",""))})
	return rows

func _scare_key(key:String) -> String:
	if key.contains("water") or key.contains("ripple"): return "canal"
	if key.contains("radio") or key.contains("mimic"): return "cassette"
	if key.contains("recognition") or key.contains("reveal"): return "shadow"
	if key.contains("rope") or key.contains("creak"): return "telegraph_circle"
	return "switch"

func _scare_line_of_sight(definition:Dictionary,_context:Dictionary) -> bool:
	if not is_instance_valid(player) or not is_instance_valid(player.camera): return false
	var from:Vector3=player.camera.global_position
	var to:Vector3=definition.get("focus",definition.get("location",from))+Vector3.UP*.55
	var query:=PhysicsRayQueryParameters3D.create(from,to,1,[player.get_rid()])
	return get_world_3d().direct_space_state.intersect_ray(query).is_empty()

func _boot_jumpscare() -> void:
	if is_instance_valid(jumpscare_director): return
	jumpscare_director=JUMPSCARE.new()
	add_child(jumpscare_director)
	jumpscare_director.line_of_sight_solver=func(definition:Dictionary,context:Dictionary): return _scare_line_of_sight(definition,context)
	jumpscare_director.cue_requested.connect(func(_id:String,key:String,at:Vector3,intensity:int):
		var resolved:=_scare_key(key)
		sound.directional(resolved,at,-14.0+float(intensity-1)*2.0)
	)
	jumpscare_director.camera_impulse_requested.connect(func(strength:float,duration:float,scare_id:String):
		player.rumble(duration,strength*1.5,strength)
		if is_instance_valid(player.camera):
			var side:=-1.0 if absi(hash(scare_id))%2==0 else 1.0
			player.camera.h_offset+=side*strength*0.05
			player.camera.v_offset-=strength*0.035
	)
	jumpscare_director.actor_visibility_requested.connect(func(actor_key:String,visible:bool,_id:String,pose:String):
		if not scare_actors.has(actor_key): return
		var actor:Node3D=scare_actors[actor_key]
		if is_instance_valid(actor):
			actor.visible=visible
			actor.scale=Vector3.ONE*(1.12 if pose.contains("attack") or pose.contains("burst") else 1.0)
	)
	jumpscare_director.scare_event.connect(func(event:Dictionary):
		match str(event.get("type","")):
			"caption": ui.toast(t("เสียงใต้ฝนเงียบลงแล้ว แต่มันไม่ได้หายไป","The sound under the rain has gone quiet, but it is not gone"))
			"light": _scare_light(event.get("position",player.global_position),float(event.get("intensity",0.3)))
	)
	for scare_id in jumpscare_director.ids():
		var definition:Dictionary=jumpscare_director.definition(scare_id)
		var actor_key:=str(definition.get("actor_key",""))
		if actor_key.is_empty() or scare_actors.has(actor_key): continue
		var actor:Node3D=E.new()
		encounter_root.add_child(actor)
		actor.setup(player,1,0)
		actor.set_physics_process(false)
		actor.collision_layer=0
		actor.collision_mask=0
		actor.position=definition.get("focus",definition.get("location",Vector3.ZERO))
		actor.visible=false
		scare_actors[actor_key]=actor

func _scare_light(at:Vector3,intensity:float) -> void:
	var lamp:=OmniLight3D.new()
	lamp.light_color=Color("#91f0d1")
	lamp.light_energy=maxf(0.15,intensity)*2.4
	lamp.omni_range=4.0
	add_child(lamp)
	lamp.global_position=at+Vector3.UP*.8
	var tween:=create_tween()
	tween.tween_property(lamp,"light_energy",0.0,0.75)
	tween.tween_callback(lamp.queue_free)

func _jumpscare_context() -> Dictionary:
	var role:="solo"
	if is_instance_valid(coop) and coop.guest(): role="guest"
	elif is_instance_valid(coop) and coop.host(): role="host"
	var region:=nearest_region
	if nearest_region=="tower": region="tower"
	elif nearest_region=="finale": region="finale"
	var forward:Vector3=-player.camera.global_transform.basis.z if is_instance_valid(player.camera) else Vector3.FORWARD
	return {
		"player_position":player.global_position,
		"player_forward":forward,
		"region":region,
		"role":role,
		"participant":"host" if role!="guest" else str(coop.net.self_id()) if is_instance_valid(coop) and coop.guest() else "solo",
		"dead":local_downed or hp<=0.0 or screen=="death",
		"reduced_motion":player.reduced_motion,
		"story_flags":{
			"rice_storehouse_open":bool(progress.get("market",{}).get("done",false)) or not progress.get("market_deduction",{}).is_empty(),
			"hidden_room_opened":_restored()>=4,
			"tower_receiver_armed":bool(progress.get("tower",{}).get("solved",false)) or bool(progress.get("tower",{}).get("done",false)),
			"finale_ready":_restored()>=4,
			"ending_started":final_tape_played or screen in ["choice","ending"]
		}
	}

func _broadcast_scare(scare_id:String) -> void:
	if not is_instance_valid(coop) or not coop.host() or not is_instance_valid(jumpscare_director): return
	if not jumpscare_director.definitions.has(scare_id): return
	scare_net_serial+=1
	var definition:Dictionary=jumpscare_director.definition(scare_id)
	var focus:Vector3=definition.get("focus",Vector3.ZERO)
	var active:Dictionary=jumpscare_director.active
	coop.net.send("scare",{
		"version":jumpscare_director.VERSION,
		"id":scare_id,
		"seq":scare_net_serial,
		"participant":"host",
		"intensity":int(active.get("intensity",1)),
		"reduced":bool(active.get("reduced_motion",false)),
		"host_clock":snappedf(float(jumpscare_director.clock),0.001),
		"focus":[focus.x,focus.y,focus.z]
	})

func _receive_scare(packet:Dictionary) -> void:
	if not is_instance_valid(jumpscare_director): return
	jumpscare_director.set_authority_role("guest")
	var result:Dictionary=jumpscare_director.guest_receive_scare_event(packet,_jumpscare_context())
	if not bool(result.get("ok",false)) and OS.is_debug_build():
		print_verbose("Rejected scare packet: ",result.get("errors",[]))

func _graphics_preset_label() -> String:
	if graphics==null: return t("สมดุล","Balanced")
	match str(graphics.get_setting("preset")):
		"low": return t("ประหยัด","Performance")
		"high": return t("ละเอียด","High")
		"adaptive": return t("ปรับอัตโนมัติ","Adaptive")
		_: return t("สมดุล","Balanced")

func _apply_graphics() -> void:
	if graphics==null: return
	var context:Dictionary={"viewport":get_window()}
	if is_instance_valid(player) and is_instance_valid(player.camera): context["camera"]=player.camera
	if is_instance_valid(valley_light): context["weather"]=valley_light
	if is_instance_valid(world): context["detail_targets"]=[world]
	graphics.apply(context)

func _cycle_graphics() -> void:
	if graphics==null: return
	var order:Array[String]=["low","balanced","high","adaptive"]
	var current:=str(graphics.get_setting("preset"))
	var next:=order[(maxi(0,order.find(current))+1)%order.size()]
	graphics.select_preset(next)
	graphics.reset_adaptive_state()
	_apply_graphics()
	graphics.save_to_file(DISPLAY_PREFS)

func _boot_finalize() -> void:
	if boot_complete: return
	boot_complete = true
	if not valley_light.built: valley_light.install(world,player)
	_apply_graphics()
	recorder = I.new()
	player.camera.add_child(recorder)
	recorder.hide()
	coop=CG.new()
	add_child(coop)
	coop.install(self)
	_boot_jumpscare()
	field_loop=FAR_SHORE_LOOP.new()
	add_child(field_loop)
	field_loop.install(self)
	var surveyed_roads:Array=world.roads.duplicate()
	for depth:float in [-122.,104.]:
		var east_bridge:=ROUTE_CARD.EastCrossing.new()
		east_bridge.depth=depth
		add_child(east_bridge)
		surveyed_roads.append(east_bridge.lane())
	route_card.install(player,surveyed_roads,world.CANALS)
	route_trail=ROUTE_CARD.Trail.new()
	add_child(route_trail)
	if is_instance_valid(ui): ui.set_boot_progress(1.0)
	if screen in ["title","coop"] and is_instance_valid(film) and film.has_method("title_loop"):
		film.title_loop(player.camera)
	var pending := boot_pending
	boot_pending = ""
	if pending == "new":
		_new()
	elif pending == "continue":
		_continue()

func boot_fraction() -> float:
	return 1.0 if boot_complete else float(boot_cursor)/float(maxi(1,boot_units.size()))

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
	var state:Dictionary={"screen":screen,"x":p.x,"y":p.y,"z":p.z,"heading":player.yaw,"hp":hp,"energy":energy,"level":rpg.level,"skill_points":rpg.skill_points,"restored":_restored(),"final_wave":final_wave,"active_echoes":_alive_at(nearest_region),"story_journal":_redesign_journal_summary(),"story_entries":_redesign_journal_entries(),"objective":_objective(),"targets":visible_targets,"area_count":areas.SITES.size() if is_instance_valid(areas) else 0,"caption":subtitles.phrase.text if is_instance_valid(subtitles.plate) and subtitles.plate.visible else "","intro_elapsed":film.elapsed if is_instance_valid(film) and screen=="cinematic" else 0,"gear":equipped,"balance":rpg.fragments,"music_track":"monsoon" if sound.music.stream!=null and sound.music.stream==sound.clips.get("monsoon") else "fallback","music_playing":sound.music.playing}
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
	state["boot_fraction"]=boot_fraction()
	state["last_ui_action"]=playtest_last_action
	var remote:Array=[]
	if is_instance_valid(coop):
		for id in coop.peers:
			var p0:Node3D=coop.peers[id]
			if is_instance_valid(p0): remote.append([id,p0.position.x,p0.position.z])
	state["remote_poses"]=remote
	browser_playtest.__LAST_NIGHT_TEST_STATE__=JSON.stringify(state)

func _touch_axes(move: Vector2, look: Vector2) -> void:
	if field_wheel.opened:return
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

var surface_view:=preload("res://src/systems/presentation_view.gd").new()

func _exit_tree()->void:
	surface_view.release()

func _screen(name: String, data: Dictionary = {}) -> void:
	surface_view.present(get_window(),name in ["map","ledger"] or data.get("speaker_id","")=="mali")
	if name!="play" and not field_wheel.source.is_empty():_wheel_cancel(false)
	if screen=="ledger" and name!="ledger" and is_instance_valid(market_ledger):
		market_ledger.dismiss();ledger_marker.clear();ledger_from_mali=false
	if not data.has("speaker") and is_instance_valid(conversation_camera):
		if is_instance_valid(merchant):merchant.converse(false)
		conversation_camera.queue_free();conversation_camera=null;player.camera.make_current()
	if name=="play" and screen=="shop" and is_instance_valid(merchant):merchant.leave_counter()
	if name=="play":story_choice_open=false
	if is_instance_valid(sound) and sound.has_method("set_listening_focus"):sound.set_listening_focus(name in ["shop","dialogue","choice","ledger","skills","legacy","cinematic","ending"])
	if name=="help": help_from=screen
	if name=="pause" and is_instance_valid(valley_light):data["enhanced"]=bool(valley_light.high_detail)
	if graphics!=null and name in ["title","pause"]:
		data["graphics_label"]=_graphics_preset_label()
		data["graphics_scale"]=str(int(round(float(graphics.get_setting("render_scale"))*100.0)))+"%"
	var resume_context:=screen in CONTEXT_STOW_SCREENS and name=="play"
	screen = name
	ui.visible=name not in ["cinematic","ledger"]
	if is_instance_valid(subtitles): subtitles.visible = name=="play"
	if is_instance_valid(valley_light) and name in ["title","ending","death"]: valley_light.mood(name=="ending")
	player.active = name == "play" and not local_downed
	if is_instance_valid(route_trail):route_trail.visible=player.active and route_card.enabled
	if is_instance_valid(recorder):
		# A staged conversation or evidence inspection never changes the saved
		# loadout. The hidden device can settle before the separate shot is cut.
		recorder.visible=player.active
		var context_stowed:=name in CONTEXT_STOW_SCREENS
		recorder.set_holster(field_holstered or context_stowed,context_stowed or not player.active)
	if resume_context:
		# Mouse / touch UI activation and a trigger held across the shot are
		# never interpreted as a second world action.
		context_fire_guard=.18
		wheel_hold_fire=true
		player.touch_move=Vector2.ZERO
		player.touch_look=Vector2.ZERO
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
	playtest_last_action=id+(":"+arg if not arg.is_empty() else "")
	if screen=="ledger":return
	if field_wheel.opened and id=="pause":_wheel_cancel();return
	if field_wheel.opened and id not in ["gear_hold_end","gear_wheel_toggle"]:return
	match id:
		"gear_hold_start":
			if screen=="play":_wheel_begin("touch",wheel_last_touch)
		"gear_hold_end": _wheel_release("touch",wheel_last_touch)
		"gear_wheel_toggle": _wheel_accessible()
		"holster":
			if screen=="play":_set_holstered(not field_holstered)
		"new","retry":
			if not boot_complete:
				boot_pending = "new"
				if is_instance_valid(ui): ui.set_boot_progress(boot_fraction(), true)
				return
			if is_instance_valid(coop) and coop.guest():
				coop.net.send("respawn",{})
				_new(true)
			else: _new()
		"continue":
			if not boot_complete:
				boot_pending = "continue"
				if is_instance_valid(ui): ui.set_boot_progress(boot_fraction(), true)
				return
			_continue()
		"resume","close","play":
			if screen == "help" and help_from == "title":
				_title()
				return
			if screen == "legacy":
				if legacy_back == "title": _title()
				else: _screen(legacy_back,{"title":t("พักก่อนเริ่มคืนใหม่","Rest before the next night"),"shards":rpg.bank})
			elif screen not in ["title","death","ending"]: _screen("play")
		"map": _toggle("map")
		"guide_toggle": _route_toggle()
		"guide_pin": _route_pin(arg)
		"skills": _toggle("skills")
		"pause": _toggle("pause")
		"help": _screen("help",{"back":screen})
		"controls":
			controls_from=screen if screen in ["title","pause","help"] else "pause"
			_screen("controls",{"back":screen})
		"controls_done":
			player.controls=load("res://src/systems/controls.gd").load_settings()
			var restyle:=_prompt_style_resolved()
			if restyle!=pad_type:
				pad_type=restyle
				_status()
			if controls_from=="title": _title()
			elif controls_from=="help": _screen("help",{"back":"pause"})
			else: _screen("pause")
		"quality":
			_cycle_graphics()
			if screen=="title": _title()
			else: _screen("pause",{"captions":subtitles.enabled})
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
		"inspect_market_ledger":
			if screen=="shop" and is_instance_valid(conversation_camera) and market_ledger_available():
				for note:Dictionary in nodes:
					if note.id=="market-note-0":
						_open_market_ledger(note,true)
						return
		"trade":
			if screen=="shop":_show_shop()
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
					if is_instance_valid(merchant):merchant.remember_reply(arg)
					_write()
				_show_shop()
			else: _end(arg)
		"interact": _use_focused()
		"pulse": _pulse()
		"cycle_gear": _cycle_field_gear(1)
		"refit_cell": _refit_field_cell()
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
	if not connected and Input.get_connected_joypads().is_empty():wheel_pad_trigger=false
	if not connected and device==field_wheel.owner:
		wheel_pad_trigger=false
		_wheel_cancel()
	if connected:
		_pad_seen(device)
	elif Input.get_connected_joypads().is_empty():
		pad_used=false
		_status()

func _pad_seen(device:int) -> void:
	if device<0: return
	var n:=Input.get_joy_name(device).to_lower()
	# Name-based detection is a hint, never a certainty: browsers often expose
	# PlayStation pads as generic or Xbox-compatible devices. The player's
	# manual prompt-style choice always wins over whatever we guess.
	pad_detected="ps" if n.contains("dualsense") or n.contains("dualshock") or n.contains("playstation") or n.strip_edges()=="wireless controller" else "xbox"
	var next:=_prompt_style_resolved()
	var changed:=not pad_used or next!=pad_type
	pad_type=next
	pad_used=true
	if changed:
		_status()
		_focus_pad.call_deferred()

func _difficulty_id() -> String:
	return str(progress.get("difficulty","standard"))

func _prompt_style_resolved() -> String:
	var cfg:Dictionary=load("res://src/systems/controls.gd").load_settings()
	var style:=str(cfg.get("prompt_style","auto"))
	if style in ["xbox","ps","generic"]: return style
	return pad_detected

func _focus_pad() -> void:
	if is_instance_valid(ui) and ui.has_method("focus_pad_menu") and screen not in ["play","cinematic"]:
		ui.focus_pad_menu()

func _input(event:InputEvent) -> void:
	if _ledger_key(event) or _wheel_input(event):
		get_viewport().set_input_as_handled();return
	if event is InputEventJoypadButton and event.pressed:
		_pad_seen(event.device)
		var consume:=true
		if screen=="cinematic" and event.button_index==JOY_BUTTON_START and is_instance_valid(film) and film.allow_local_pause:
			film.toggle_pause()
		elif screen=="cinematic" and event.button_index in [JOY_BUTTON_A,JOY_BUTTON_B,JOY_BUTTON_START]:
			if is_instance_valid(film): film.skip()
		elif event.button_index==JOY_BUTTON_START and screen in ["play","pause"]:
			_toggle("pause")
		elif event.button_index==JOY_BUTTON_BACK and screen in ["play","map"]:
			_toggle("map")
		elif event.button_index==JOY_BUTTON_Y and screen in ["play","skills"]:
			_toggle("skills")
		elif event.button_index==JOY_BUTTON_B and screen=="play":
			# B is the pad dodge now (mission mapping); holstering stays in the
			# equipment wheel (pad X / keyboard H) so the two never fight.
			consume=false
		elif event.button_index==JOY_BUTTON_DPAD_UP and screen=="play":
			_route_toggle()
		elif event.button_index==JOY_BUTTON_RIGHT_STICK and screen=="gear":
			_screen("play")
		elif event.button_index==JOY_BUTTON_B and screen=="controls":
			_action("controls_done","")
		elif event.button_index==JOY_BUTTON_B and screen in ["coop","classes","legacy","help","pause","map","skills","gear","shop","dialogue"]:
			if screen in ["coop","classes"]:_title()
			elif screen=="help":_action(help_from if help_from in ["title","pause"] else "resume","")
			else:_action("resume","")
		else:consume=false
		if consume:get_viewport().set_input_as_handled()
	elif (event is InputEventKey and event.pressed and not event.echo) or (event is InputEventMouseButton and event.pressed) or (event is InputEventScreenTouch and event.pressed):
		if pad_used:
			pad_used=false
			_status()

func _unhandled_input(event: InputEvent) -> void:
	if screen=="ledger":return
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	if event.is_action_pressed("skills"):
		_toggle("skills")
		return
	if event.is_action_pressed("map"):
		_toggle("map")
		return
	if event.is_action_pressed("wheel_hold") and screen=="gear":
		_screen("play")
		return
	match event.physical_keycode:
		KEY_G: _route_toggle()
		KEY_H:
			if screen=="play":_set_holstered(not field_holstered)
		KEY_1: _equip("recorder")
		KEY_2: _equip("bell")
		KEY_3: _equip("lantern")
		KEY_4: _equip("thread")
		KEY_ESCAPE:
			if screen == "play": _toggle("pause")
			elif screen=="help":_action(help_from if help_from in ["title","pause"] else "resume","")
			elif screen=="controls":_action("controls_done","")
			elif screen in ["map","skills","pause","shop","dialogue","gear"]:
				sound.ui("ui_back",-17.)
				_screen("play")

func _wheel_input(event:InputEvent)->bool:
	if event is InputEventScreenTouch and event.pressed:
		wheel_last_touch=event.index
	if event is InputEventJoypadMotion and event.axis==JOY_AXIS_TRIGGER_RIGHT and is_finite(event.axis_value):
		if event.axis_value>.56:wheel_pad_trigger=true
		elif event.axis_value<.4:wheel_pad_trigger=false
	if screen!="play":return false
	# Hold-to-open equipment wheel driven by the rebindable wheel_hold action,
	# so custom keyboard and pad bindings both govern it (mission mapping).
	if (event is InputEventKey or event is InputEventJoypadButton) and event.is_action("wheel_hold"):
		var wheel_pad:=event is InputEventJoypadButton
		if wheel_pad:_pad_seen(event.device)
		if event is InputEventKey and event.echo:return true
		if event.pressed:_wheel_begin("pad" if wheel_pad else "keyboard",event.device if wheel_pad else -1)
		else:_wheel_release("pad" if wheel_pad else "keyboard",event.device if wheel_pad else -1)
		return true
	if event is InputEventScreenTouch and not event.pressed and field_wheel.source=="touch" and (field_wheel.owner<0 or field_wheel.owner==event.index):
		var was_open:=field_wheel.opened
		_wheel_release("touch",event.index)
		return was_open
	if not field_wheel.opened:return false
	if event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_ESCAPE: _wheel_cancel()
			KEY_R: _wheel_refit()
			KEY_H: _wheel_holster()
			KEY_ENTER,KEY_KP_ENTER: _wheel_commit()
			KEY_UP,KEY_1: field_wheel.hovered=0
			KEY_RIGHT,KEY_2: field_wheel.hovered=1
			KEY_DOWN,KEY_3: field_wheel.hovered=2
			KEY_LEFT,KEY_4: field_wheel.hovered=3
			KEY_Q: field_wheel.hop(1)
	elif event is InputEventJoypadButton and event.pressed:
		if field_wheel.owner>=0 and field_wheel.owner!=event.device:return true
		match event.button_index:
			JOY_BUTTON_B,JOY_BUTTON_START,JOY_BUTTON_BACK: _wheel_cancel()
			JOY_BUTTON_A: _wheel_commit()
			JOY_BUTTON_Y: _wheel_refit()
			JOY_BUTTON_X: _wheel_holster()
			JOY_BUTTON_DPAD_UP: field_wheel.hovered=0
			JOY_BUTTON_DPAD_RIGHT: field_wheel.hovered=1
			JOY_BUTTON_DPAD_DOWN: field_wheel.hovered=2
			JOY_BUTTON_DPAD_LEFT: field_wheel.hovered=3
	elif event is InputEventJoypadMotion and is_finite(event.axis_value) and (field_wheel.owner<0 or field_wheel.owner==event.device):
		if event.axis==JOY_AXIS_RIGHT_X:wheel_pad_axis.x=event.axis_value
		elif event.axis==JOY_AXIS_RIGHT_Y:wheel_pad_axis.y=event.axis_value
		field_wheel.aim(wheel_pad_axis,.46)
	elif event is InputEventMouseMotion:
		if field_wheel.source=="keyboard":field_wheel.nudge(event.relative)
		elif field_wheel.latched:field_wheel.aim(event.position-wheel_face.face.pivot(),48.)
	elif event is InputEventScreenDrag:
		if not field_wheel.latched and (field_wheel.owner<0 or field_wheel.owner==event.index):field_wheel.nudge(event.relative)
	elif event is InputEventScreenTouch and not event.pressed and field_wheel.latched:
		_wheel_touch_pick(event.position)
	elif event is InputEventMouseButton:
		if event.pressed and event.button_index==MOUSE_BUTTON_WHEEL_UP:field_wheel.hop(-1)
		elif event.pressed and event.button_index==MOUSE_BUTTON_WHEEL_DOWN:field_wheel.hop(1)
		elif event.pressed and event.button_index==MOUSE_BUTTON_RIGHT:_wheel_cancel()
		elif not event.pressed and event.button_index==MOUSE_BUTTON_LEFT and field_wheel.latched:_wheel_touch_pick(event.position)
	if field_wheel.opened:_wheel_paint()
	return true

func _notification(what:int)->void:
	if what!=NOTIFICATION_APPLICATION_FOCUS_OUT:return
	wheel_pad_trigger=false
	if is_instance_valid(wheel_face) and not field_wheel.source.is_empty():
		wheel_restore_pointer=Input.MOUSE_MODE_VISIBLE
		_wheel_cancel()

func _wheel_begin(source:String,device:int)->void:
	if screen=="play":field_wheel.begin(source,device,equipped,progress.get("gear",["recorder"]))

func _wheel_accessible()->void:
	if screen!="play":return
	if field_wheel.opened:_wheel_cancel();return
	field_wheel.open_accessible(equipped,progress.get("gear",["recorder"]))
	_wheel_open()

func _wheel_open()->void:
	wheel_restore_pointer=Input.mouse_mode
	wheel_restore_process=Vector2i(int(player.is_processing_input()),int(player.is_physics_processing()))
	player.set_process_input(false)
	player.set_physics_process(false)
	player.touch_move=Vector2.ZERO;player.touch_look=Vector2.ZERO
	wheel_pad_axis=Vector2.ZERO
	if field_wheel.latched:Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	wheel_face.show()
	_wheel_paint()
	_status()

func _wheel_restored()->void:
	if not wheel_face.visible:return
	wheel_face.hide()
	wheel_input_guard=.13
	wheel_hold_fire=wheel_pad_trigger or Input.is_physical_key_pressed(KEY_F) or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	player._pad_axes.clear()
	player._pad_trigger.clear()
	player.set_process_input(bool(wheel_restore_process.x))
	player.set_physics_process(bool(wheel_restore_process.y))
	if screen=="play":Input.mouse_mode=wheel_restore_pointer

func _wheel_cancel(with_ui:bool=true)->void:
	field_wheel.reset()
	_wheel_restored()
	if with_ui and is_instance_valid(ui):_status()

func _wheel_release(source:String,device:int)->void:
	var result:=field_wheel.release(source,device)
	if result.is_empty():return
	_wheel_restored()
	if screen!="play":return
	if result.event=="tap":
		if source=="touch":_wheel_accessible()
		else:_show_gear()
	else:
		if not String(result.id).is_empty():_equip(result.id)
		_status()

func _wheel_commit()->void:
	var id:=field_wheel.selection()
	if id.is_empty():return
	_wheel_cancel(false)
	_equip(id)
	_status()

func _wheel_refit()->void:
	_wheel_cancel(false)
	_refit_field_cell()
	_status()

func _wheel_touch_pick(at:Vector2)->void:
	var face:Control=wheel_face.face
	var relative:Vector2=at-face.pivot()
	var r:float=face.radius()
	if face.holster_control().has_point(at):
		_wheel_holster()
	elif face.centre_controls().has_point(at):
		_wheel_refit()
	elif relative.length()>=r*.29 and relative.length()<r+22.:
		field_wheel.aim(relative,3.)
		_wheel_commit()
	elif relative.length()>r+36.:_wheel_cancel()

func _wheel_paint()->void:
	var rows:Array=[]
	for id:String in G.ORDER:
		rows.append({"title":G.title(id,lang),"owned":id in field_wheel.owned,"charge":energy if id==equipped else cells.read(id),"reserve":cells.reserve})
	wheel_face.paint(rows,field_wheel,lang,pad_type,field_holstered)

func _set_holstered(value:bool)->void:
	if field_holstered==value:return
	field_holstered=value
	recorder.set_holster(value)
	_status()

func _wheel_holster()->void:
	_wheel_cancel(false)
	_set_holstered(not field_holstered)

func _market_deduction_state()->Dictionary:
	return MARKET_DEDUCTION.restore(progress.get(MARKET_DEDUCTION.STATE_KEY),progress.get("market",{}).get("read",[]))

func market_ledger_available()->bool:
	return rpg.active and is_instance_valid(coop) and not (coop.host() or coop.guest()) and not MARKET_DEDUCTION.view(_market_deduction_state(),lang).filed

func _open_market_ledger(note:Dictionary,at_mali:bool)->void:
	if not market_ledger_available() or note.get("id","")!="market-note-0":return
	ledger_marker=note.duplicate()
	ledger_from_mali=at_mali
	ledger_key_ready=false
	_screen("ledger")
	market_ledger.open_book(lang,player.reduced_motion,_market_deduction_state())
	_ledger_enable_keys.call_deferred()

func _ledger_enable_keys()->void:
	ledger_key_ready=screen=="ledger"

func _ledger_key(event:InputEvent)->bool:
	if screen!="ledger" or not is_instance_valid(market_ledger):return false
	if not ledger_key_ready:return event is InputEventKey or event is InputEventJoypadButton
	if event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_ESCAPE: market_ledger.turn("close");return true
			KEY_E:
				if market_ledger.stage in [0,1]:market_ledger.turn("shift" if market_ledger.stage==0 else "fold")
				elif market_ledger.stage==2:market_ledger.turn("turn" if market_ledger.document_id.is_empty() else "mark")
				return true
			KEY_BRACKETLEFT: market_ledger.turn("back_page");return true
			KEY_BRACKETRIGHT: market_ledger.turn("turn");return true
			KEY_EQUAL,KEY_KP_ADD: market_ledger.adjust_zoom(1.25);return true
			KEY_MINUS,KEY_KP_SUBTRACT: market_ledger.adjust_zoom(.8);return true
	elif event is InputEventJoypadButton and event.pressed:
		match event.button_index:
			JOY_BUTTON_B: market_ledger.turn("close");return true
			JOY_BUTTON_X:
				if market_ledger.stage in [0,1]:market_ledger.turn("shift" if market_ledger.stage==0 else "fold")
				elif market_ledger.stage==2:market_ledger.turn("turn" if market_ledger.document_id.is_empty() else "mark")
				return true
			JOY_BUTTON_LEFT_SHOULDER: market_ledger.turn("back_page");return true
			JOY_BUTTON_RIGHT_SHOULDER: market_ledger.turn("turn");return true
			JOY_BUTTON_Y:
				market_ledger.turn("compare")
				return true
	return false

func _leave_market_ledger()->void:
	if screen!="ledger":return
	if ledger_from_mali:_greet_mali()
	else:_screen("play")

func _read_market_ledger()->void:
	if screen!="ledger":return
	if ledger_marker.get("id","")!="market-note-0" or not market_ledger_available():
		_leave_market_ledger()
		return
	var result:Dictionary=market_ledger.deduction_snapshot()
	if not MARKET_DEDUCTION.view(result,lang).filed:return
	var at_mali:=ledger_from_mali
	var note:=ledger_marker.duplicate()
	progress[MARKET_DEDUCTION.STATE_KEY]=result
	# Preserve this exact note and collectible ownership for older checkpoints;
	# no rewards/trust state are minted before a real deduction is filed.
	_perform(note,true)
	if at_mali:
		if merchant.has_method("notice_evidence"):
			if merchant.get_method_argument_count("notice_evidence")>=2:
				merchant.notice_evidence(MARKET_DEDUCTION.view(result,lang).testimony,"acknowledge")
			else:merchant.notice_evidence()
		_greet_mali()
	else:_screen("play")

func _leave_coop() -> void:
	coop.leave()
	if not normal_save_path.is_empty():
		rpg.save_path=normal_save_path
		rpg.load_game()

func _new(skip_opening:bool=false) -> void:
	if is_instance_valid(merchant):merchant.reset_performance()
	if is_instance_valid(coop) and (coop.host() or coop.guest()):
		rpg.save_path="user://monsoon_room_progress.json"
	var durable: Dictionary = rpg.load_game()
	if not durable.get("ok",false) and rpg.has_save():
		ui.toast(t("โหลดของเดิมไม่ได้ เริ่มคืนใหม่","Previous save unreadable; starting a new night"))
	rpg.new_run(0)
	time_played = 0.0
	hp = float(_stats().get("max_hp",100.0))
	energy = 100.0
	cells.reset()
	final_wave = 0
	final_alive = 0
	route_card.load_choice()
	field_holstered=false
	progress = {}
	recon_active=""
	_reset_narrative_view()
	progress["narrative"]=NS.fresh()
	for rp in PROVINCES:
		progress[rp] = {"read":[],"solved":false,"challenge":0,"done":false,"spawned":false}
	progress["records"] = []
	progress["ending"] = ""
	var starting:=String(CL.get_role(selected_class).gear)
	progress["gear"] = G.starter_kit(starting)
	progress["stance"]=""
	if not progress.has("difficulty"): progress["difficulty"]="standard"
	progress["class"]=selected_class
	progress["districts"]={}
	active_area=""
	site_live.clear()
	equipped=starting
	recorder.change_tool(equipped,G.ITEMS[equipped].tint)
	_redesign_prepare_new_run()
	_build_markers()
	player.position = Vector3(0,1.1,12)
	player.yaw = 0.0
	player.pitch = 0.0
	_party_reset()
	_apply_stats()
	opened = true
	sound.start()
	_screen("play")
	onboarding.begin()
	ui.toast(t("เทปของฝนชี้ไปสี่จุด เปิดแผนที่ด้วย M","Fon’s tape points to four sites. Open the map with M."))
	_write()
	if not skip_opening: _film("intro","play")

func _continue() -> void:
	var restored: Dictionary = rpg.load_game()
	if not restored.get("ok",false) or not rpg.active:
		ui.toast(t("ไม่มีคืนที่ค้างอยู่","No active night saved"))
		return
	var s: Dictionary = restored.get("extra",{})
	route_card.load_choice(s.get("route_card",{}))
	field_holstered=bool(s.get("field_holstered",false))
	progress = s.get("progress",{})
	if not progress.has("market") or not progress.has("records"): _new(); return
	_reset_narrative_view()
	progress["narrative"]=NS.restore(progress.get("narrative",{}),progress)
	_redesign_restore()
	for rp in PROVINCES: progress[rp]["spawned"] = false
	active_area=""
	site_live.clear()
	if not progress.has("districts"): progress["districts"]={}
	selected_class=String(CL.get_role(String(progress.get("class","listener"))).id)
	for id in G.starter_kit(str(CL.get_role(selected_class).gear)):
		if not progress.has("gear"):progress["gear"]=[]
		if id not in progress.gear:progress.gear.append(id)
	# Only fully cleared waves are checkpoints. Loading during a fight re-arms that
	# wave at the receiver rather than skipping opponents or undoing earlier waves.
	final_wave = clampi(int(progress.get("final_waves_cleared",0)),0,3) if _restored()==4 else 0
	final_alive = 0
	var coords: Array = s.get("position", [0,1.1,12])
	if coords.size()<3: coords = [0,1.1,12]
	player.position = Vector3(clampf(float(coords[0]),-185,185), 1.1, clampf(float(coords[2]),-185,185))
	player.yaw = float(s.get("yaw",0.0))
	player.pitch = 0.0
	hp = clampf(float(s.get("hp",100.0)),1.0,float(_stats().get("max_hp",100.0)))
	_party_reset()
	cells.reset(s.get("cells",{}))
	equipped="recorder"
	energy=cells.read(equipped)
	_equip(String(s.get("equipped","recorder")),true)
	time_played = float(s.get("time",0.0))
	_build_markers()
	_apply_stats()
	opened = true
	sound.start()
	_screen("play")
	onboarding.restore(s.get("onboarding",null))

func _write() -> void:
	if not rpg.active or (is_instance_valid(coop) and coop.guest()): return
	rpg.save_game({"progress":progress,"position":[player.position.x,player.position.y,player.position.z],"yaw":player.yaw,"hp":hp,"equipped":equipped,"cells":cells.snapshot(equipped,energy),"route_card":route_card.choice(),"onboarding":onboarding.serialize(),"field_holstered":field_holstered,"time":time_played})

func _clear() -> void:
	if is_instance_valid(field_loop):field_loop.reset()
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
		"survey":
			_marker_box(decor,Vector3(0,.55,.04),Vector3(.13,1.08,.14),timber)
			_marker_box(decor,Vector3(0,.88,.118),Vector3(.68,.29,.088),brass)
			_marker_box(decor,Vector3(0,.886,.175),Vector3(.61,.23,.037),dark)
			for i in range(3): _marker_box(decor,Vector3(0,.824+float(i)*.058,.196),Vector3(.32-float(i%2)*.09,.008,.011),paper)
		"test_loop":
			_marker_box(decor,Vector3(0,.37,0),Vector3(.14,.74,.16),Color("#466054"))
			_marker_box(decor,Vector3(0,.65,0),Vector3(.66,.42,.22),Color("#435751"))
			_marker_box(decor,Vector3(0,.66,.12),Vector3(.60,.34,.026),brass)
			_marker_box(decor,Vector3(0,.72,.14),Vector3(.35,.075,.028),dark)
			for i in range(4):
				_marker_box(decor,Vector3(-.095+.064*i,.715,.162),Vector3(.036,.021,.015),MINT,true)
			var lever:=_marker_box(decor,Vector3(.12,.58,.24),Vector3(.29,.05,.087),dark)
			lever.rotation.z=-.32
		"merchant","camp":
			pass # The counter and shelter bench already exist as world geometry.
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
	glyph.visibility_range_end=5.0
	glyph.visibility_range_end_margin=1.0
	glyph.visible=not kind in ["merchant","camp","station","stash"]
	decor.add_child(glyph)
	nodes.append({"region":region,"id":id,"position":at,"kind":kind,"title":title,"decor":decor,"glyph":glyph})

func _build_markers() -> void:
	_clear()
	interiors.restore_evidence(progress.get("indoor_evidence",[]))
	for id:String in PEOPLE.POSITIONS:
		var at:Vector3=PEOPLE.POSITIONS[id]
		var anchor:=Node3D.new()
		interact_root.add_child(anchor)
		anchor.position=at
		nodes.append({"region":"hub","kind":"person","id":"person-"+id,"person":id,"position":at,"decor":anchor,"glyph":null,"title":village_people.display_name(id,lang)})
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
	cache_radii.clear()
	var stash_rng := RandomNumberGenerator.new()
	stash_rng.seed = rpg.run_seed + 218243
	for i in range(12):
		var a0 := TAU * float(i) / 12.0 + 0.17
		var radius := 61.0 + float(stash_rng.randi_range(0,18))
		cache_radii.append(int(radius))
		var v := Vector3(cos(a0)*radius,0,sin(a0)*radius)
		_marker("hub","stash-"+str(i),v,"stash",VIOLET,t("เสียงแว่ว","Tape fragment"))
	_marker("pump",FAR_SHORE_LOOP.REG,FAR_SHORE_LOOP.POINT,"test_loop",MINT,t("วงจรทดสอบฟาร์ชอร์","Far Shore test loop"))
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
	_sync_market_water()
	var tower_restored:=bool(progress.get("tower",{}).get("done",false))
	if is_instance_valid(village_people):village_people.set_fon_visible(tower_restored)
	for o in nodes:
		var off := false
		match String(o.kind):
			"person": off = String(o.person)=="fon" and not tower_restored
			"note": off = progress.get(o.region,{}).get("read",[]).has(o.id)
			"stash":
				var taken:bool=progress.get("records",[]).has(o.id)
				if o.has("case"):o.get("case").show_state(taken)
				else:off=taken
			"test_loop": off = field_loop.running() or not bool(progress.get("pump",{}).get("done",false)) or bool(progress.get(FAR_SHORE_LOOP.REG,false)) or coop.host() or coop.guest()
			"altar": off = progress.get(o.region,{}).get("done",false)
			"survey": off = active_area==o.region or progress.get("districts",{}).get(o.region,{}).get("done",false)
			"station":
				var state: Dictionary=progress.get("districts",{}).get(o.region,{})
				off = active_area!=o.region or state.get("done",false) or (int(state.get("bits",0)) & (1 << int(o.get("station",0))))!=0
		o.decor.visible = not off

func _pressure_marker() -> Dictionary:
	# Solo-only side switch. Restore its physical gauge from the same run that
	# owns the reward; never issue guest intents or mint a cell on reloading.
	if is_instance_valid(world) and is_instance_valid(player) and absf(player.position.x+114.)<6.0 and absf(player.position.z-79.)<9.4:
		var gallery=world.get_node_or_null("StormPumpGallery")
		if gallery:
			var online:=is_instance_valid(coop) and (bool(coop.host()) or bool(coop.guest()))
			gallery.restore_bypass(not online and bool(progress.get("gallery_bypass",false)))
			if not online and not gallery.engaged and gallery.can_use(player.camera.global_position,-player.camera.global_transform.basis.z):
				return {"region":"pump","kind":"pressure_bypass","id":"gallery-bypass","title":t("โยกคันบายพาส","Prime the bypass"),"position":gallery.to_global(gallery.CTRL)}
	return {}

func _nearest() -> Dictionary:
	var bypass:=_pressure_marker()
	if not bypass.is_empty():return bypass
	if is_instance_valid(interiors):
		var indoor:Dictionary=interiors.hint_at(player.global_position,lang)
		if not indoor.is_empty():return {"region":"hub","kind":"interior","id":indoor.id,"title":indoor.title,"position":player.global_position}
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

func _use_focused()->void:
	if screen!="play" or local_downed or field_wheel.opened or wheel_input_guard>0.:return
	var o:=_interaction_focus()
	if o.get("id","")=="market-note-0" and market_ledger_available():
		_open_market_ledger(o,false)
		return
	if not o.is_empty() and o.get("action","use")=="use":_interact(o)

func _focus_candidate(o:Dictionary)->Dictionary:
	var id:=String(o.id)
	var kind:=String(o.kind)
	var result:=o.duplicate()
	result["aim"]=Vector3(o.position)+Vector3.UP*.65
	result["verb"]=""
	match kind:
		"merchant":
			result["aim"]=merchant.to_global(Vector3(.1,1.57,.72))
			result["name"]=t("ป้ามะลิ","Aunt Mali")
			result["verb"]=t("คุยกับ","Talk to")
			result["range"]=3.5
		"camp":
			result["aim"]=Vector3(3.96,1.07,1.80)
			result["name"]=t("ศาลาพัก","shelter")
			result["verb"]=t("พักที่","Rest at")
		"person":
			result["aim"]=Vector3(o.position)+Vector3.UP*1.39
			result["name"]=village_people.display_name(String(o.person),lang)
			result["verb"]=t("คุยกับ","Talk to")
		"stash":
			if progress.get("records",[]).has(id) or coop.case_busy(id):return {}
			result["aim"]=Vector3(o.position)+Vector3.UP*(.45 if o.has("case") else .37)
			result["name"]=t("กล่องเก็บเทป","tape case") if o.has("case") else t("เศษเทป","tape fragment")
			result["verb"]=t("เปิด","Open") if o.has("case") else t("เก็บ","Pick up")
		"note":
			if progress.get(o.region,{}).get("read",[]).has(id):return {}
			result["aim"]=Vector3(o.position)+Vector3.UP*.31
			result["name"]=t("บัญชีข้าว","rice ledger") if id=="market-note-0" else t("หลักฐาน ","evidence ")+("1" if id.ends_with("-0") else "2")
			result["verb"]=t("อ่าน","Read")
		"narrative":
			result["aim"]=Vector3(o.position)+Vector3.UP*.88
			result["name"]=NT.clue(id,lang).title
			result["verb"]=t("ตรวจดู","Inspect")
		"altar":
			var data:Dictionary=progress.get(o.region,{})
			if bool(data.get("done",false)) or data.get("read",[]).size()<2 or _alive_at(o.region)>0:return {}
			var school:bool=o.region=="school" and int(data.get("challenge",0))==1 and not bool(data.get("solved",false))
			if o.region=="pump" and energy<60. and not bool(data.get("solved",false)) and bool(progress.get("recon_pump",{}).get("complete",false)):return {}
			result["name"]=t("เครื่องรับ","receiver")
			result["verb"]=t("ส่งคลื่นใส่","Pulse") if school else t("เปิด","Activate")
			result["action"]="pulse" if school else "use"
		"station":
			var state:Dictionary=progress.get("districts",{}).get(o.region,{})
			var next:Dictionary=areas.advance(o.region,state,"interact",int(o.get("station",0)))
			if active_area!=o.region or int(next.get("bits",0))==int(state.get("bits",0)):return {}
			result["name"]=o.title
			result["verb"]=t("ใช้งาน","Use")
		"survey":
			result["name"]=o.title
			result["verb"]=t("สำรวจ","Survey")
		"finale":
			if _restored()<4 or final_alive>0 or coop.guest():return {}
			result["name"]=t("เครื่องรับท่าน้ำ","landing receiver")
			result["verb"]=t("ฟังเทปที่","Play the tape at") if final_wave>=3 else t("เปิด","Activate")
		"test_loop":
			if not field_loop.can_start():return {}
			result["name"]=t("วงจรทดสอบฟาร์ชอร์","Far Shore test loop")
			result["verb"]=t("เริ่ม","Start")
		_:return {}
	return result

func _interaction_focus()->Dictionary:
	if screen!="play" or not is_instance_valid(player.camera):return {}
	var forward:Vector3=-player.camera.global_transform.basis.z
	var eye:Vector3=player.camera.global_position
	var feet:Vector3=player.global_position
	var options:Array=[]
	var existing_aim:=_pressure_marker()
	if not existing_aim.is_empty():
		var pressure:Vector3=existing_aim.position
		existing_aim.merge({"aim":pressure,"verb":t("โยก","Prime"),"name":t("คันบายพาส","bypass lever"),"min_facing":.82,"front":.12})
		options.append(existing_aim)
	var admitted:=""
	if coop.guest():admitted=String(interiors.hint_at(feet,lang).get("id",""))
	for prop:Dictionary in interiors.focus_options(feet,lang):
		# Guests cannot propose a different indoor fixture to override the
		# host's existing closest-at-authoritative-position admission check.
		if coop.guest() and admitted!=prop.id:continue
		prop.merge({"region":"hub","kind":"interior","position":feet,"min_facing":.87,"front":.16})
		options.append(prop)
	for o:Dictionary in nodes:
		if not is_instance_valid(o.decor) or not o.decor.visible or Vector3(o.position).distance_squared_to(feet)>31.:continue
		var row:=_focus_candidate(o)
		if not row.is_empty():options.append(row)
	return FOCUS.pick(eye,forward,feet,get_world_3d().direct_space_state,player.get_rid(),options)

func _focus_prompt(row:Dictionary)->String:
	if row.is_empty():return ""
	var button: String
	var touchscreen:=bool(ui.touch_enabled)
	if row.get("action","use")=="pulse":
		button=t("คลื่น","Pulse") if touchscreen else (("R2" if pad_type=="ps" else "RT") if pad_used else "F")
	else:
		button=t("ใช้","Use") if touchscreen else (("□" if pad_type=="ps" else "X") if pad_used else "E")
	var label:=str(row.verb)+(" " if lang=="en" else "")+str(row.name)
	return button+"  ·  "+label

func _interact(target:Dictionary={}) -> void:
	if screen != "play": return
	var o := _nearest() if target.is_empty() else target
	if o.get("kind","")=="pressure_bypass":
		var gallery=world.get_node_or_null("StormPumpGallery")
		if gallery and not progress.get("gallery_bypass",false) and not (is_instance_valid(coop) and (coop.host() or coop.guest())) and gallery.use_bypass(player.camera.global_position,-player.camera.global_transform.basis.z):
			progress["gallery_bypass"]=true
			rpg.fragments+=1
			sound.cue("switch",-15.0)
			ui.toast(t("เปิดบายพาสแล้ว · ได้เศษสัญญาณ 1 ชิ้น","Bypass primed · recovered 1 signal fragment"))
			_write()
		return
	if o.is_empty():
		ui.toast(t("เข้าใกล้สัญลักษณ์หรือหลักฐานก่อน","Move closer to a marker or clue"))
		return
	if is_instance_valid(coop) and coop.guest() and String(o.kind) not in ["merchant","camp","person"]:
		if o.kind=="finale":
			ui.toast(t("ให้หัวหน้าห้องเปิดเครื่องท่าน้ำ","The room host starts the canal finale"))
			return
		coop.request_use(String(o.id))
		return
	_perform(o)
	onboarding.notify_interacted()

func _perform(o:Dictionary,quiet_evidence:=false) -> void:
	var rp: String = o.region
	match String(o.kind):
		"test_loop": field_loop.start()
		"person":
			_talk_in_village(String(o.person))
		"interior":
			var used:Dictionary=interiors.use_at(player.global_position,lang,String(o.id))
			if used.is_empty():return
			var message:=String(used.get("message",""))
			var cue:=String(used.get("cue",""))
			if not message.is_empty():ui.toast(message)
			if not cue.is_empty():sound.cue(cue)
			var evidence:=String(used.get("evidence",""))
			if not evidence.is_empty():
				var records:Array=progress.get("indoor_evidence",[])
				if not records.has(evidence):records.append(evidence)
				progress["indoor_evidence"]=records
				_write()
		"camp":
			hp = float(_stats().get("max_hp",100.0))
			# Rest is shelter, not a generator. Dry cells stay exactly as scarce as
			# they were before sleeping, so the player chooses when to spend one.
			sound.cue("open")
			ui.toast(t("พักและบันทึกแล้ว · ถ่านไม่ถูกเติม · กด K เพื่ออัปสกิล","Rested and saved · Cells not refilled · Press K for skills"))
			_write()
		"merchant":
			if merchant.has_method("greet"): merchant.greet()
			_greet_mali()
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
			if not quiet_evidence:ui.toast(_entry(rp,"line") if pulled.size()==1 else _entry(rp,"reveal"))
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

func _talk_in_village(id:String) -> void:
	village_people.greet(id, player.global_position)
	var line:=""
	match id:
		"yaem":line=t("รูปติดบอร์ดถูกตัดตรงขอบ ลองเปิดตู้แผนที่ในห้องเก็บเอกสารดูนะ","The photo on the board was cropped. Try the map drawer in the old records annex.")
		"rit":line=t("ไฟขึ้นว่ารับแล้ว ไม่ได้แปลว่าปลายทางตอบ ฟังให้ถึงจังหวะสุดท้าย","That light says ‘received’, not ‘replied’. Listen through the last beat.")
		"fon":line=t("ถ้าจะเปิดเทปนั้น ฟังคนเดียวก่อนนะ แล้วค่อยเลือกว่าจะให้ใครได้ฟัง","If you play that tape, listen alone first. Then decide who else should hear it.")
	if not line.is_empty():
		_frame_speaker(village_people.actor(id))
		_screen("dialogue",{"speaker":village_people.display_name(id,lang),"body":line,"replies":[{"id":"resume","text":t("ไว้คุยกันใหม่","Take care.")}]})

func _frame_speaker(actor:Node3D, close_up:=false)->void:
	if not is_instance_valid(actor):return
	# A temporary shot in the live world; do not rotate or teleport the player.
	if not is_instance_valid(conversation_camera):
		conversation_camera=Camera3D.new();conversation_camera.name="ConversationLens";add_child(conversation_camera)
	if actor==merchant:
		merchant.converse(true)
		merchant.stage_counter_shot(conversation_camera,close_up,player.reduced_motion)
		return
	var face:=actor.global_position+Vector3.UP*1.50
	var approach:=player.global_position-actor.global_position;approach.y=0.
	if approach.length_squared()<.03:approach=actor.global_transform.basis.z
	approach=approach.normalized()
	var right:=Vector3.UP.cross(approach).normalized()
	conversation_camera.global_position=face+approach*2.24+right*.29+Vector3.UP*.11
	conversation_camera.look_at(face+right*.38-Vector3.UP*.36,Vector3.UP)
	conversation_camera.fov=49.0;conversation_camera.make_current()

func _greet_mali()->void:
	_frame_speaker(merchant)
	var replies:Array=[{"id":"talk","text":t("ถามเรื่องเทป","Ask about the tape")},{"id":"trade","text":t("ดูของที่ขาย","Browse supplies")},{"id":"resume","text":t("ไว้คุยกันใหม่","Take care.")}]
	if has_method("market_ledger_available") and bool(call("market_ledger_available")):
		replies.push_front({"id":"inspect_market_ledger","text":t("ขอดูใบรับข้าวหน่อยได้ไหม","May I see the rice receipt?")})
	_screen("shop",{"speaker_id":"mali","speaker":t("ป้ามะลิ","Aunt Mali"),"body":merchant.welcome(lang,_restored()),"replies":replies})


# Cache placement is public. Replicate just twelve radii, not the host’s run
# seed (which drives future loot) and do not rebuild the world on reconnect.
func _apply_cache_radii(raw:Variant)->void:
	if not raw is Array or raw.size()!=12:return
	var rows:Array[int]=[]
	for v:Variant in raw:
		if not (v is int or v is float) or not is_finite(float(v)) or v!=int(v) or int(v)<61 or int(v)>79:return
		rows.append(int(v))
	if rows==cache_radii:return
	cache_radii=rows
	for o in nodes:
		if o.kind!="stash":continue
		var i:=int(String(o.id).trim_prefix("stash-"))
		var a:=TAU*float(i)/12.+.17
		var at:=Vector3(cos(a),0,sin(a))*float(rows[i])
		o.position=at;o.decor.position=at

func _take_salvage(id:String,reward:int) -> void:
	var record:Array=progress.get("records",[])
	if record.has(id):return
	record.append(id)
	progress["records"]=record
	rpg.award_encounter(id,reward)
	_apply_stats()
	# Cache power is a physical finite pickup, not a slow trickle. The payload is
	# fixed by public cache ID so co-op guests can apply the same award locally.
	var spare_cells:=cells.grant_cache(id)
	sound.cue("reveal" if reward>1 else "clue")
	var message:=t("ได้เศษเทปและ XP","Tape recovered · XP earned")
	if spare_cells>0:message+=" · "+t("ถ่านสำรอง +","Spare cells +")+str(spare_cells)
	ui.toast(message)
	_refresh_marks()
	_write()

func _salvage_open(id:String)->void:
	if not SAL.sealed(id) or progress.get("records",[]).has(id):return
	if is_instance_valid(coop) and coop.host() and coop.case_busy(id):
		ui.toast(t("เพื่อนกำลังเปิดกล่องนี้","A teammate is inspecting this case"));return
	salvage_id=id
	salvage_state=SAL.make(id,rpg.run_seed)
	sound.cue("switch")
	_salvage_panel()

func _salvage_panel()->void:
	_screen("choice",{"mechanism":salvage_state,"mechanism_id":salvage_id})

func _salvage_choice(arg:String)->void:
	if screen!="choice" or not arg.begins_with("sal:"):return
	var key:=arg.trim_prefix("sal:")
	if is_instance_valid(coop) and coop.guest():
		coop.guest_case_step(key)
		return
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
				# The pump's mechanical sync must never hard-lock an expedition.
				# Under finite ammunition its cost is paid while defending the
				# receiver, not by an arbitrary plot-mine of fifty charge.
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
	_redesign_complete_district(rp)
	rpg.award_encounter("site-"+rp,3)
	_apply_stats()
	hp = minf(hp+42.0,float(_stats().get("max_hp",100.0)))
	# Restoration is progress and first aid, not an ammunition fountain.
	sound.cue("open")
	ui.toast(t("คืนสัญญาณแล้ว: ","Signal restored: ")+loc(rp))
	_refresh_marks()
	if _restored()==3 and not progress.get("gear",[]).has("thread"):
		var gear: Array = progress.get("gear",["recorder"])
		gear.append("thread")
		progress.gear=gear
		ui.toast(t("ปลดล็อกกระสวยหยก กด 4","Jade Spool unlocked · Press 4"))
	_write()
	if rp in ["market","school","pump","tower"]: _film(rp,"play")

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
		# The third instrument action is the player's confirmation. Hand straight
		# into the site's physical response (including the school's manual pulse).
		_altar(rp)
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
	var choices:Array=_redesign_ending_rows()
	if choices.is_empty(): choices=ST.choices(lang,_side_count(),String(progress.get("stance","")))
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
		_redesign_final_wave_started()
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
		if shape==4:
			e.sentinel_cue.connect(func(key:String): sound.directional(key,e.global_position+Vector3.UP,-13.0))
		if boss:
			e.boss_phase_changed.connect(func(_phase:int,_safe:float): sound.directional("boss_breath",e.global_position+Vector3.UP,-9.0))
			e.boss_attack_telegraphed.connect(func(key:String): sound.directional(key,e.global_position+Vector3.UP,-8.0))
		e.setup(coop.target_for(e) if is_instance_valid(coop) and coop.host() else _party_target_for(e), 3 if boss else (2 if rp in ["tower","finale"] else 1),shape,squad,_difficulty_id())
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
	hp = minf(hp+float(preload("res://src/systems/difficulty.gd").profile_for(_difficulty_id()).get("kill_heal",0.0)),float(_stats().get("max_hp",100.0)))
	if rp=="finale" and final_alive>0:
		final_alive-=1
		if final_alive==0:
			progress["final_waves_cleared"]=final_wave
			if final_wave>=3: _redesign_final_truth_ready()
			_write()
	sound.cue("clue",-14)
	_status()

func _enemy_hit(d:float,e:Node3D) -> void:
	if is_instance_valid(coop) and coop.remote_hurt(e,d):return
	if is_instance_valid(e.target) and not str(e.target.get_meta("coop_pid","")).is_empty(): return
	if is_instance_valid(e.target):
		var bot_character:=str(e.target.get_meta("party_character",""))
		if not bot_character.is_empty() and party_bots!=null:
			party_bots.apply_damage(bot_character,d)
			sound.directional("player_hurt",e.target.global_position+Vector3.UP,-13.0)
			return
	_damage(d)

func _damage(d: float) -> void:
	if screen!="play" or party_failure_done or local_downed: return
	var armor := float(game_stats.get("ward",0.0))
	hp -= maxf(d*(1.0-armor), 1.0)
	sound.cue("shadow",-9)
	if hp<=0.0:
		hp=0.0
		if _party_check_team_failure(): return
		_party_enter_downed()

func _pulse() -> void:
	if local_downed or field_wheel.opened or wheel_input_guard>0. or context_fire_guard>0. or wheel_hold_fire:return
	if screen=="play" and field_holstered:
		_set_holstered(false)
		wheel_hold_fire=true
		return
	var spec: Dictionary=CL.tool_spec(selected_class,equipped)
	if screen != "play" or cooldown>0.: return
	var stats: Dictionary = _stats()
	var cur := _nearest()
	if not cur.is_empty() and cur.region=="school" and cur.kind=="altar" and int(progress["school"].challenge)==1 and not progress["school"].solved:
		if is_instance_valid(coop) and coop.guest(): coop.request_use("school-pulse")
		else: _altar("school",true)
		return
	if not cells.refit_id.is_empty():return
	var fallback:=energy<float(spec.cost)
	if fallback:
		spec=G.fallback_spec(spec)
		if dry_notice<=0.:
			ui.toast(t("ถ่านแห้ง · ใช้คลื่นสถิตฉุกเฉินที่อ่อนกว่า","Cell dry · using a weaker emergency static pulse"))
			dry_notice=4.0
	else:
		energy -= float(spec.cost)
	onboarding.notify_pulse()
	if fallback:
		# Reuse the inherited class energy-rate values as hand-crank recovery
		# speed, and make the already-defined difficulty multiplier observable.
		cooldown=CELL_ECONOMY.fallback_cooldown(stats.get("energy_rate",22.0),D.profile_for(_difficulty_id()).get("energy_rate_mult",1.0))
	else:
		cooldown = clampf(float(stats.get("pulse_cooldown",0.42))*float(spec.factor)*(0.66 if field_loop.running() else 1.0),0.15,2.5)
	var overload:bool=field_loop.running()
	player.rumble(0.1,(0.18 if fallback else (0.55 if overload else 0.3)),0.22)
	var pulse_pitch:=0.80 if equipped=="bell" else (1.23 if equipped=="thread" else 1.0)
	if fallback:pulse_pitch*=0.72
	sound.cue("signal_cast" if overload and "signal_cast" in sound.clips else "pulse",-12. if fallback else (-9. if overload else -6.),pulse_pitch)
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
		targets[n].enemy.hit(float(stats.get("damage",25.0))*float(spec.power),"generic" if fallback else equipped)
	if overload:
		var focused:Node3D=null if targets.is_empty() else targets[0].enemy
		field_loop.feedback(origin,direction,spec.tint,focused)
	else:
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
	if arg in ["E1","E2","E3","E4","E5"]:
		if not REDESIGN_STORY.available_endings(_redesign_state()).has(arg): return
	elif arg=="last_reply":
		if not NS.can_last_reply(_narrative_state()): return
	elif not ST.allowed(arg,_side_count(),String(progress.get("stance",""))): return
	var route := arg
	if is_instance_valid(coop): coop.finish(route)
	_net_ending(route)

func _net_ending(route:String) -> void:
	if route in ["E1","E2","E3","E4","E5"]:
		if not rpg.active: return
		redesign_story_state=REDESIGN_STORY.choose_ending(_redesign_state(),route)
		progress["redesign_story"]=redesign_story_state
		progress.ending=route
		var paid_redesign: int = rpg.end_run(true)
		rpg.save_game()
		sound.cue("end",-8)
		var definition:Dictionary=REDESIGN_STORY.ending_definition(route)
		var epilogue:Dictionary=definition.get("epilogue",{})
		var body:=str(definition.get("choice_text_th",""))+"

"+str(epilogue.get("summary_th",""))+"

"+str(epilogue.get("card_th",""))
		_film("ending","ending",{"title":str(definition.get("title_th",route)),"body":body,"seconds":int(time_played),"reward":paid_redesign,"shards":rpg.bank,"route":route})
		return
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
			if int(list[k])==4:
				enemy.sentinel_cue.connect(func(key:String): sound.directional(key,enemy.global_position+Vector3.UP,-13.0))
			enemy.setup(coop.target_for(enemy) if is_instance_valid(coop) and coop.host() else _party_target_for(enemy),int(s.get("tier",1)),int(list[k]),1,_difficulty_id())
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
	film.allow_local_pause=not is_instance_valid(coop) or not (coop.host() or coop.guest())
	cinematic_hidden_glyphs.clear()
	for node:Dictionary in nodes:
		var glyph:Variant=node.get("glyph",null)
		if is_instance_valid(glyph) and glyph.visible:
			cinematic_hidden_glyphs.append(glyph)
			glyph.visible=false
	film.play(player.camera,lang,kind,String(data.get("route","archive")))
	if is_instance_valid(coop) and coop.host() and not remote_film_active:
		coop.begin_cinematic(kind,film.total_duration)

func _request_film_skip() -> bool:
	return not is_instance_valid(coop) or coop.cinematic_skip()

func _remote_film(kind:String, elapsed_seconds:float) -> void:
	if not is_instance_valid(film) or not coop.guest() or kind not in ["market","school","pump","tower","last_tape"]:return
	remote_film_active=true
	_film(kind,"play")
	film.elapsed=clampf(elapsed_seconds,0.0,maxf(0.0,film.total_duration-0.02))

func _remote_film_stop(kind:String) -> void:
	if is_instance_valid(film) and screen=="cinematic" and film._kind==kind:
		film._finish(true)

func _film_ended(_kind: String, _skipped: bool) -> void:
	for glyph:Variant in cinematic_hidden_glyphs:
		if is_instance_valid(glyph):glyph.visible=true
	cinematic_hidden_glyphs.clear()
	if screen!="cinematic": return
	if is_instance_valid(coop) and coop.host(): coop.end_cinematic(_kind)
	remote_film_active=false
	player.camera.current=true
	_screen(film_after,film_data)
	if _kind=="market" and bool(progress.get("market",{}).get("done",false)):
		var target:=""
		for district:String in ["school","pump","tower"]:
			if not bool(progress.get(district,{}).get("done",false)):
				target=district;break
		if not target.is_empty():
			ui.toast(t("จุดรับคลื่นถัดไป: ","Next signal site: ")+loc(target))
		else:
			ui.toast(t("ไปที่เครื่องรับปลายคลอง","Go to the receiver at the canal landing"))

func _refit_field_cell() -> void:
	if field_wheel.opened or screen!="play":return
	if not cells.begin(equipped,energy):
		if cells.reserve<=0 and cells.refit_id.is_empty():
			ui.toast(t("ไม่มีถ่านสำรอง · ใช้คลื่นฉุกเฉินหรือรื้อของจากแคช","No spare cells · use emergency static or scavenge caches"))
			sound.cue("deny",-16.)
		return
	if field_holstered:_set_holstered(false)
	if is_instance_valid(coop) and coop.guest():coop.request_field_op(equipped,"refit")
	sound.cue("switch",-12.)
	_status()

func _cycle_field_gear(direction:int) -> void:
	if field_wheel.opened or screen!="play":return
	var kit:Array=[]
	for id:String in G.ORDER:
		if id in progress.get("gear",[]):kit.append(id)
	if kit.size()>1:_equip(kit[posmod(kit.find(equipped)+signi(direction),kit.size())])

func _equip(id: String, quiet: bool = false) -> void:
	if not G.ITEMS.has(id) or not progress.get("gear",["recorder"]).has(id): return
	if screen not in ["play","gear"] and not quiet: return
	if not quiet and field_holstered:_set_holstered(false)
	if id==equipped and not quiet:return
	energy=cells.select(equipped,id,energy)
	equipped=id
	recorder.change_tool(id,G.ITEMS[id].tint)
	if not quiet:
		if is_instance_valid(coop) and coop.guest():coop.request_field_op(id,"select")
		sound.cue("gear_select",-9.)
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
		var charge_useless:=energy>=99.999 and not cells.can_add_reserve()
		row["disabled"] = rpg.fragments < int(row.price) or (not gear_id.is_empty() and progress.get("gear",[]).has(gear_id)) or (id=="heal" and hp>=float(game_stats.get("max_hp",100.0))-0.001) or (id=="charge" and (cells.merchant_stock<=0 or charge_useless))
		if id=="charge":
			row["description"]=t("ชุดถ่านแห้ง 1 ชุด · เปลี่ยนให้ทันทีถ้าช่องใส่ไม่เต็ม มิฉะนั้นเก็บเป็นถ่านสำรอง","One dry-cell kit · fitted at once unless the fitted cell is full, then carried as a spare")+" · "+t("สต็อก","Stock")+" "+str(cells.merchant_stock)
	_screen("shop",{"items":catalog,"balance":rpg.fragments,"line":merchant.dialogue(lang,_restored()),"talk":true})

func _buy(id: String) -> void:
	if screen!="shop" or not is_instance_valid(merchant): return
	for row in merchant.catalog(lang):
		if String(row.id)!=id: continue
		var price := int(row.price)
		if rpg.fragments<price: return
		if id=="heal" and hp>=float(game_stats.get("max_hp",100.0))-0.001: return
		var charge_full:=energy>=99.999
		if id=="charge" and (cells.merchant_stock<=0 or (charge_full and not cells.can_add_reserve())): return
		var gear: Array=progress.get("gear",["recorder"])
		if id in ["bell","lantern","thread"]:
			var loot := id
			if gear.has(loot): return
			gear.append(loot)
			progress["gear"]=gear
		elif id=="heal": hp=minf(float(game_stats.get("max_hp",100.0)),hp+60)
		elif id=="charge":
			if not cells.buy_merchant_cell(): return
			if charge_full: cells.add_reserve(1)
			else: energy=100.0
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
	_frame_speaker(merchant,true)
	_screen("choice",{"speaker_id":"mali","speaker":t("ป้ามะลิ","Aunt Mali"),"body":t("คนที่อยู่ในเทปยังอยู่แถวนี้นะขิม ถ้าจะให้ใครฟัง ลองถามเขาก่อนดีไหมลูก","The people on that tape still live here, Khim. Before you play it for anyone… could you ask them?"),"replies":[{"id":"choice","arg":"listen","text":t("ผมจะไปฟังคนปลายคลองก่อน","I’ll listen to the far bank first.")},{"id":"choice","arg":"preserve","text":t("ผมจะจดไว้โดยไม่เอ่ยชื่อ","I’ll write it down without names.")}]})

func _apply_stats() -> void:
	var stats: Dictionary = _stats()
	game_stats = stats
	player.speed = maxf(6.0,float(stats.get("speed",8.0)))
	player.dash_delay = clampf(float(stats.get("dash_cooldown",1.1)),0.3,2.5)

func _objective() -> String:
	if is_instance_valid(field_loop) and field_loop.running():return field_loop.objective()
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
	if _restored()==4:
		if final_alive>0: return t("คุ้มกันเครื่องรับ · ระลอก ","Defend the receiver · Wave ")+str(final_wave)+"/3"
		if final_wave==3: return t("ฟังเทปสุดท้ายที่เครื่องรับท่าน้ำ","Play the last tape at the landing receiver")
		if final_wave>0: return t("เปิดระลอกถัดไปที่เครื่องรับท่าน้ำ","Start the next wave at the landing receiver")
		return t("เปิดเครื่องรับที่ท่าน้ำปลายคลอง","Switch on the receiver at the canal landing")
	if screen in ["play","map"] and nearest_region in PROVINCES and player.position.distance_to(SPOTS[nearest_region])<29.0:
		var run:Dictionary=progress.get(nearest_region,{})
		if not run.is_empty() and not bool(run.get("done",false)):
			var region_name:=loc(nearest_region)
			if _alive_at(nearest_region)>0:
				return region_name+" · "+t("สลายเงาที่รบกวนสัญญาณ","Clear the interference")
			var clues:int=run.get("read",[]).size()
			if clues<2:
				return region_name+" · "+t("สำรวจหลักฐาน ","Inspect clues ")+str(clues)+"/2"
			if bool(run.get("solved",false)):
				return region_name+" · "+t("กลับไปเปิดเครื่องรับ","Return to the receiver")
			if nearest_region=="school" and int(run.get("challenge",0))==1:
				return region_name+" · "+t("ส่งคลื่นใส่เครื่องรับเพื่อฟังด้านบี","Pulse the receiver to play Side B")
			return region_name+" · "+t("ตรวจหลักฐานที่เครื่องรับ","Test the clues at the receiver")
	return t("คืนสัญญาณหมู่บ้าน ","Restore village signals ")+str(_restored())+"/4"

# Service pins point at a place to stand and use E, never the NPC's model
# origin beyond the counter. This is the same anchor as the interaction.
func _mali_route()->Dictionary:
	for node:Dictionary in nodes:
		if node.kind=="merchant" and node.id=="mali":
			return {"id":"mali","title":t("ร้านป้ามะลิ","Mali’s shop"),"position":node.position,"minor":true,"service":true}
	return {}

func _route_targets() -> Array[Dictionary]:
	var pins:Array[Dictionary]=[{"id":"","title":t("ภารกิจหลัก","Main story")}]
	if not rpg.active:return []
	for id:String in PROVINCES:
		if not bool(progress.get(id,{}).get("done",false)):
			pins.append({"id":id,"title":loc(id),"position":SPOTS[id]})
	if _restored()==4:pins.append({"id":"finale","title":loc("finale"),"position":SPOTS.finale})
	var counter:=_mali_route()
	if not counter.is_empty():pins.append(counter)
	if is_instance_valid(areas):
		for site:Dictionary in areas.SITES:
			var id:=String(site.id)
			if not bool(progress.get("districts",{}).get(id,{}).get("done",false)):
				pins.append({"id":id,"title":String(site.get("title_th" if lang=="th" else "title",id)),"position":site.position})
	if is_instance_valid(interiors):
		for entrance:Dictionary in interiors.map_entries(lang):
			# Filed room records retain their existing Inspect action on the atlas.
			if not bool(entrance.done):pins.append(entrance)
	return pins

func _route_toggle()->void:
	if not rpg.active or screen not in ["play","map"]:return
	route_card.enabled=not route_card.enabled
	if not route_card.enabled:route_card.clear_route()
	if is_instance_valid(route_trail):route_trail.visible=player.active and route_card.enabled
	_write()
	_status()

func _route_pin(id:String)->void:
	if not rpg.active or screen!="map":return
	for row:Dictionary in _route_targets():
		if row.id!=id:continue
		route_card.pin(id)
		_write()
		_status()
		return

func _route_destination(pins:Array[Dictionary])->Dictionary:
	for row:Dictionary in pins:
		if row.id!="" and row.id==route_card.target_id:return row
	# Main objective uses existing discovery order; explicit pins can override it.
	if not route_card.target_id.is_empty():
		route_card.target_id=""
		route_card.clear_route()
	for row:Dictionary in pins:
		if row.id in PROVINCES or row.id=="finale":return row
	return {}

func _route_status(pins:Array[Dictionary])->Dictionary:
	if not route_card.enabled or pins.is_empty():
		if is_instance_valid(route_trail):route_trail.hide()
		return {"enabled":false,"pin":route_card.target_id}
	var row:=_route_destination(pins)
	if row.is_empty():return {"enabled":true,"pin":"","text":t("ไม่มีเป้าหมาย","No active destination"),"target":""}
	if screen not in ["play","map"] or get_world_3d().direct_space_state==null:
		return {"enabled":true,"pin":route_card.target_id,"target":row.title}
	var pos:=Vector2(player.position.x,player.position.z)
	var goal:Vector3=row.position
	var destination_name:String=row.title
	if row.id in PROVINCES:
		var chapter:Dictionary=progress.get(row.id,{})
		if not bool(chapter.get("solved",false)) and pos.distance_to(Vector2(goal.x,goal.z))<30.:
			for note:Dictionary in nodes:
				if note.kind=="note" and note.region==row.id and note.id not in chapter.get("read",[]):
					goal=note.position
					destination_name=destination_name+" · "+note.title
					break
	var state:=route_card.describe(pos,player.yaw,goal,destination_name,player.reduced_motion,lang)
	if is_instance_valid(route_trail):
		route_trail.visible=screen=="play"
		if route_trail.visible:route_trail.show_route(state,route_card,get_world_3d().direct_space_state,player.get_rid())
	return state

func _sync_market_water() -> void:
	if not is_instance_valid(world) or not is_instance_valid(player):return
	var reduce_water:=bool(player.reduced_motion)
	# The explicit motion preference also applies to world surfaces on resuming.
	if is_instance_valid(ui):reduce_water=reduce_water or ui._motion_soft()
	world.set_market_restored(bool(progress.get("market",{}).get("done",false)),reduce_water)

func _status() -> void:
	_sync_market_water()
	if not is_instance_valid(ui) or not boot_complete: return
	_playtest_snapshot()
	var stat: Dictionary = _stats()
	var map_items: Array = []
	for rp in SPOTS:
		var row:Dictionary={"id":rp,"title":loc(rp),"position":SPOTS[rp],"surveyed":rp=="hub" or bool(progress.get(rp,{}).get("spawned",false)) or bool(progress.get(rp,{}).get("done",false)) or (rp=="finale" and final_wave>0),"color":MINT if progress.get(rp,{}).get("done",false) else BRASS,"done":progress.get(rp,{}).get("done",false)}
		var journal_detail:=_redesign_district_detail(str(rp))
		if not journal_detail.is_empty():row["detail"]=journal_detail
		map_items.append(row)
	if is_instance_valid(areas):
		for site in areas.SITES:
			var id:=String(site.id)
			var done: bool=bool(progress.get("districts",{}).get(id,{}).get("done",false))
			map_items.append({"id":id,"title":String(site.get("title_th" if lang=="th" else "title",id)),"position":site.position,"color":MINT if done else VIOLET,"done":done,"minor":true})
	if is_instance_valid(interiors):
		for row:Dictionary in interiors.map_entries(lang):
			row["color"]=MINT if row.get("done",false) else BRASS
			map_items.append(row)
	var counter:=_mali_route()
	if not counter.is_empty():map_items.append(counter)
	# This annotation locates the original far-market copy; it appears
	# only once either authentic inspection route has recorded the clue.
	if progress.get("market",{}).get("read",[]).has("market-note-0"):
		for node:Dictionary in nodes:
			if node.kind=="note" and node.id=="market-note-0":
				var record:Dictionary=preload("res://src/world/market_deduction.gd").map_record(progress.get("market_deduction",{}),lang)
				map_items.append({"id":node.id,"title":str(record.get("title",t("สมุดเรือขนข้าว","Rice-boat ledger"))),"detail":str(record.get("detail","")),"position":node.position,"done":true,"minor":true,"clue":true})
				break
	for id in NARRATIVE_REGIONS:
		if NS.seen(_narrative_state(),id):
			map_items.append({"id":id,"title":NT.clue(id,lang).title,"position":NP.POSITIONS[id],"done":true,"minor":true,"clue":true})
	var skills: Array = []
	for skill in (rpg.legacy_list() if screen=="legacy" else rpg.skill_list()):
		skills.append({"id":skill.id,"title":skill.get("name_"+lang,skill.id),"branch":skill.get("path","Legacy"),"description":skill.get("desc_"+lang,""),"cost":skill.cost,"level":skill.rank,"max_level":skill.max_rank,"available":skill.can_buy,"prerequisite":skill.get("prereq","")})
	var close_hint := _focus_prompt(closest) if screen=="play" and not field_wheel.opened else ""
	var field_threat:bool=_alive_at(nearest_region)>0 or field_loop.running() or (final_wave>0 and final_alive>0) or (is_instance_valid(coop) and coop.nearby_replica(player.global_position))
	var shot_cost:=float(CL.tool_spec(selected_class,equipped).cost)
	var route_pins:=_route_targets()
	onboarding.set_language(lang)
	onboarding.set_prompt_style(pad_type if pad_used else ("touch" if ui.touch_enabled else "keyboard"))
	ui.set_status({"water_state":player.water_state,"stamina":player.stamina,"oxygen":player.oxygen,"water_depth":player.water_depth,"underwater":player.head_submerged,"water_volume":player.water_volume_id,"water_exit":player.water_exit_text,"field_holstered":field_holstered,"field_threat":field_threat,"field_objective_live":(field_loop.running() or not active_area.is_empty() or final_alive>0),"hint_kind":str(closest.get("action","use")),"wheel_open":field_wheel.opened,"route_guidance":_route_status(route_pins),"route_targets":route_pins,"footprints":atlas_survey.footprints(world.blockers) if screen=="map" else [],"cell_shots":floori(energy/shot_cost),"cell_capacity":floori(100./shot_cost),"cell_refitting":not cells.refit_id.is_empty(),"reserve_cells":cells.reserve,"reserve_cap":CELL_ECONOMY.MAX_RESERVE,"merchant_cell_stock":cells.merchant_stock,"hp":hp,"max_hp":stat.get("max_hp",100.0),"energy":energy,"max_energy":100.0,"equipped":G.title(equipped,lang),"level":rpg.level,"xp":rpg.xp,"xp_next":rpg.xp_needed(),"sp":rpg.skill_points,"shards":rpg.bank,"seed":rpg.run_seed,"position":player.position,"heading":player.yaw,"region":loc(nearest_region),"role":CL.get_role(selected_class).get(lang,""),"objective":_objective(),"hint":close_hint,"pad_active":pad_used,"pad_type":pad_type,"markers":map_items,"roads":route_card.roads,"canals":world.CANALS,"skills":skills,"scan_radius":stat.get("scan_radius",24.0),"relics":rpg.relics,"party":_party_hud_rows(),"local_downed":local_downed})

func _rain_zone(at:Vector3) -> String:
	if is_instance_valid(interiors) and not String(interiors.room_at(at)).is_empty():return "rain_eave"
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
	_boot_drive()
	if screen!="play":
		if browser_playtest==null: return
		update_clock+=dt
		if update_clock>=0.18:
			update_clock=0.0
			_playtest_snapshot()
		return
	if graphics!=null:
		graphics_sample_clock+=dt
		graphics_frame_ms+=dt*1000.0
		graphics_frame_count+=1
		if graphics_sample_clock>=1.0:
			var measured_ms:=graphics_frame_ms/float(maxi(1,graphics_frame_count))
			var feedback:Dictionary=graphics.adaptive_feedback(measured_ms,graphics_sample_clock)
			graphics_sample_clock=0.0
			graphics_frame_ms=0.0
			graphics_frame_count=0
			if bool(feedback.get("changed",false)): _apply_graphics()
	var _drown: float = player.take_drowning_damage(dt)
	if _drown > 0.0:
		_damage(_drown)
	context_fire_guard=maxf(0.,context_fire_guard-dt)
	wheel_input_guard=maxf(0.,wheel_input_guard-dt)
	if wheel_hold_fire and not wheel_pad_trigger and not Input.is_physical_key_pressed(KEY_F) and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):wheel_hold_fire=false
	if field_wheel.advance(dt):_wheel_open()
	time_played+=dt
	field_loop.step(dt)
	_party_tick(dt)
	if is_instance_valid(jumpscare_director):
		var scare_context:=_jumpscare_context()
		jumpscare_director.set_authority_role(str(scare_context.get("role","solo")))
		var scare_step:Dictionary=jumpscare_director.step(dt,scare_context)
		if not str(scare_step.get("started","")).is_empty(): _broadcast_scare(str(scare_step.get("started","")))
	if not active_area.is_empty() and is_instance_valid(areas) and (not is_instance_valid(coop) or not coop.guest()):
		var site := _site(active_area)
		if not site.is_empty() and String(site.kind)=="defend" and player.position.distance_to(Vector3(site.position)+Vector3.UP) <= 7.0:
			_area_event(active_area,"hold",dt)
	var was_refitting:=not cells.refit_id.is_empty()
	energy=cells.advance(dt,equipped,energy,float(game_stats.get("energy_rate",22.0)))
	if was_refitting and cells.refit_id.is_empty():sound.cue("cell_seated",-8.)
	recorder.tick(dt,Vector2(player.velocity.x,player.velocity.z).length(),energy,cells.motion())
	cooldown=maxf(0,cooldown-dt)
	dry_notice=maxf(0,dry_notice-dt)
	if cooldown<=0. and field_loop.repeat_held():_pulse()
	hp=minf(float(game_stats.get("max_hp",100.0)),hp+float(game_stats.get("regen",0.0))*float(D.profile_for(_difficulty_id()).get("regen_mult",1.0))*dt)
	update_clock+=dt
	save_clock+=dt
	if update_clock>0.13:
		update_clock=0.0
		closest={} if field_wheel.opened else _interaction_focus()
		if field_wheel.opened:_wheel_paint()
		var best := 1000.0
		for rp in SPOTS:
			var d: float = player.position.distance_to(SPOTS[rp])
			if d<best:
				nearest_region=rp
				best=d
		if nearest_region in PROVINCES and best<29.0:
			onboarding.notify_objective_reached()
		sound.bed(_rain_zone(player.global_position))
		var threat:bool=(_alive_at(nearest_region)>0 or field_loop.running()) or (is_instance_valid(coop) and coop.nearby_replica(player.global_position))
		sound.set_mood("boss" if final_wave==3 and final_alive>0 else ("combat" if threat else A.field_mood(time_played,_restored())))
		if nearest_region in PROVINCES and (not is_instance_valid(coop) or not coop.guest()):
			var p: Dictionary = progress[nearest_region]
			if best<26.0 and not p.spawned and not p.done:
				p.spawned=true
				_spawn_pack(nearest_region,3 if nearest_region in ["pump","tower"] else 2)
		if is_instance_valid(coop) and coop.host():
			for e in live:
				if is_instance_valid(e) and not e.get_meta("dead",false) and int(e._mode) in [0,3]: e.target=coop.target_for(e)
		else:
			for e in live:
				if is_instance_valid(e) and not e.get_meta("dead",false) and int(e._mode) in [0,3]: e.target=_party_target_for(e)
		for o in nodes:
			if is_instance_valid(o.glyph) and o.decor.visible: o.glyph.rotation.y += 0.09
		_status()
	if save_clock>12.0:
		save_clock=0.0
		_write()
