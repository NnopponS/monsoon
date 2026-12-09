extends SceneTree
## Runtime and static contracts for canonical party seats, host bot replication,
## human-only failure, reconnect handoff, targeting, and the compact party HUD.
const PARTY_BOTS = preload("res://src/systems/party_bots.gd")

var checks := 0
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, description: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL: "+description)

func read_text(path:String) -> String:
	var file:=FileAccess.open(path,FileAccess.READ)
	if file==null: return ""
	return file.get_as_text()

func static_contracts() -> void:
	var main_text:String=read_text("res://src/core/main.gd")
	var coop_text:String=read_text("res://src/systems/coop_game.gd")
	var hud_text:String=read_text("res://src/core/hud.gd")
	check(not main_text.is_empty(),"main.gd static source is readable")
	check(not coop_text.is_empty(),"coop_game.gd static source is readable")
	check(not hud_text.is_empty(),"hud.gd static source is readable")
	check(main_text.contains('"keeper": return PARTY_BOTS.CHARACTER_KHIM'),"keeper maps to Khim")
	check(main_text.contains('"warden": return PARTY_BOTS.CHARACTER_EK'),"warden maps to Ek")
	check(main_text.contains('"runner": return PARTY_BOTS.CHARACTER_AOM'),"runner maps to Aom")
	check(main_text.contains('_: return PARTY_BOTS.TON')==false,"listener fallback does not use a noncanonical constant")
	check(main_text.contains("func _party_claims_from_poses"),"main exposes deterministic party claim derivation")
	check(main_text.contains("PARTY_BOTS.SEAT_ORDER"),"main uses canonical host/p1/p2/p3 seat order")
	check(main_text.contains("func _party_reconfigure"),"main can reconfigure seat ownership")
	check(main_text.contains("func _party_network_rows"),"main exposes compact host bot rows")
	check(main_text.contains("func _party_network_position"),"replicated party positions are bounded before use")
	check(main_text.contains("func _party_apply_network_rows"),"main accepts replicated bot rows")
	check(main_text.contains("PARTY_BOTS.team_failed"),"main uses human-only team failure helper")
	check(main_text.contains("party_failure_done"),"main guards team failure so it fires once")
	check(main_text.contains("local_downed"),"main has a lightweight local down state")
	check(main_text.contains("_party_apply_vital_event"),"main applies bot support/revive events")
	var party_tick_at:int=main_text.find("func _party_tick")
	var party_tick_guest_return:int=main_text.find("coop.guest(): return",party_tick_at)
	check(party_tick_at>=0 and party_tick_guest_return>party_tick_at and party_tick_guest_return<party_tick_at+150,"guests return before party bot gameplay ticking")
	check(main_text.contains("_party_host_regen"),"host owns remote human vitals regeneration")
	check(main_text.contains('get_meta("coop_pid","")).is_empty(): return'),"disconnected peer targets do not redirect hits onto the host")
	check(coop_text.contains('"bots":bot_rows'),"host world snapshots include compact bot rows")
	check(coop_text.contains('"c":host_character'),"host player rows carry canonical character assignment")
	check(coop_text.contains('"c":peer_character'),"peer player rows carry canonical character assignment")
	check(coop_text.contains("_party_apply_network_rows(group_vals,data.get(\"bots\",[]))"),"guests consume replicated bot rows")
	check(coop_text.contains("_party_sync_local_vitals"),"guests synchronize authoritative human vitals")
	check(coop_text.contains('"hp":snappedf(pose_hp,.1)'),"guest poses report bounded hp vitals")
	check(coop_text.contains('"ws":last_world'),"guest poses acknowledge the world snapshot used for vitals")
	check(coop_text.contains("vital_sent_seq"),"host ignores stale vitals sent before authoritative snapshots")
	check(coop_text.contains("for character in g.party_avatars.keys()"),"host enemy targeting scans party bot avatars")
	check(coop_text.contains("_party_member_active"),"downed bots are omitted from host enemy targeting")
	check(coop_text.contains("remote_hurt"),"existing peer damage forwarding remains present")
	check(coop_text.contains("_party_check_team_failure"),"peer damage asks the host to evaluate human-only team failure")
	check(coop_text.contains("broadcast_party_failure"),"host can broadcast the single team-failure event")
	check(coop_text.contains('"party_fail"'),"guests consume the team-failure event")
	check(coop_text.contains("checkpoints[sender]=poses[sender].duplicate()"),"reserved reconnect checkpoints are retained")
	check(coop_text.contains("_party_refresh_claims"),"join/leave/role events refresh canonical seat claims")
	check(hud_text.contains("PARTY_BOTS.CHARACTER_IDS"),"HUD iterates exactly the four canonical character IDs")
	check(hud_text.contains("func _update_party_frames"),"HUD has a party frame update API")
	check(hud_text.contains('_t("BOT","บอต")'),"HUD distinguishes bot owners in both languages")
	check(hud_text.contains('owner_text=str(row.get("seat","")).to_upper()'),"HUD distinguishes remote human seats")
	check(hud_text.contains('_t("DOWN","ล้ม")'),"HUD exposes down state in both languages")
	check(hud_text.contains('_t("ACTIVE","พร้อม")'),"HUD exposes active state in both languages")
	check(hud_text.contains("mouse_filter=Control.MOUSE_FILTER_IGNORE"),"party HUD remains nonblocking")

func frames(count:int=4) -> void:
	for i in count: await process_frame

func row_by_character(rows:Array) -> Dictionary:
	var out:Dictionary={}
	for row:Dictionary in rows: out[str(row.character)]=row
	return out

func compact_bot_row(character:String,seat:String,x:float,hp:float=100.0,downed:bool=false) -> Dictionary:
	return {"c":character,"s":seat,"p":[x,1.1,12.0],"hp":hp,"mh":100.0,"dn":downed,"st":PARTY_BOTS.STATE_DOWNED if downed else PARTY_BOTS.STATE_FOLLOW}

func player_row(seat:String,character:String,x:float,hp:float=100.0,downed:bool=false) -> Dictionary:
	return {"id":seat,"c":character,"p":[x,1.1,12.0],"a":0.0,"hp":hp,"mh":100.0,"dn":downed}

func run() -> void:
	static_contracts()
	var app = load("res://main.tscn").instantiate()
	root.add_child(app)
	await frames()
	app.rpg.save_path="user://party-integration-%d.json"%OS.get_process_id()
	app._new(true)
	await frames(8)

	check(app.party_bots!=null,"new expedition creates party runtime")
	check(app.party_avatars.size()==3,"solo expedition fills three bot seats")
	check(app._canonical_character_for_class("listener")=="ton","listener canonical character is Ton")
	check(app._canonical_character_for_class("keeper")=="khim","keeper canonical character is Khim")
	check(app._canonical_character_for_class("runner")=="aom","runner canonical character is Aom")
	check(app._canonical_character_for_class("warden")=="ek","warden canonical character is Ek")
	var roster:Array=app.party_bots.roster()
	check(PARTY_BOTS.validate_roster(roster).is_empty(),"runtime roster validates exactly")
	check(roster.size()==4,"runtime roster has exactly four canonical characters")
	check(PARTY_BOTS.human_count(roster)==1 and PARTY_BOTS.bot_count(roster)==3,"solo roster has one human and three bots")
	var by:=row_by_character(roster)
	check(by.size()==4,"roster dictionary indexes four unique canonical characters")
	check(by.has("ton") and by.has("khim") and by.has("aom") and by.has("ek"),"all four canonical characters are present")
	check(not by.has("kla"),"no fifth Kla party member exists")
	check(str(by.ton.seat)=="host" and bool(by.ton.human),"host human occupies host seat")
	check(str(by.khim.seat)=="p1" and str(by.aom.seat)=="p2" and str(by.ek.seat)=="p3","solo bots fill p1/p2/p3 in canonical order")
	for character in PARTY_BOTS.CHARACTER_IDS:
		if bool(by[character].bot):
			check(by[character].get("action_state") is Dictionary,"integrated bot row exposes action metadata for "+String(character))
			if by[character].get("action_state") is Dictionary:
				var action_keys:Dictionary=by[character].action_state
				for key in ["kind","posture","target","tool","heading","facing","scan","scan_phase","moving","speed","detail"]:
					if not action_keys.has(key): check(false,"integrated action metadata has "+key+" for "+String(character))
			check(app.party_avatars.has(character),"bot avatar exists for "+String(character))
			if app.party_avatars.has(character):
				var avatar:Node3D=app.party_avatars[character]
				check(avatar.is_inside_tree() and avatar.visible,String(character)+" avatar is visible in the world")

	var claims:Dictionary=app._party_claims_from_poses({"p1":{"role":"keeper"},"p2":{"role":"runner"},"p3":{"role":"warden"}})
	var full_roster:=PARTY_BOTS.derive_roster(claims,"ton")
	var full_by:=row_by_character(full_roster)
	check(PARTY_BOTS.validate_roster(full_roster).is_empty(),"four-human claim roster validates")
	check(PARTY_BOTS.human_count(full_roster)==4 and PARTY_BOTS.bot_count(full_roster)==0,"four human claims leave no bots")
	check(str(full_by.ton.seat)=="host" and str(full_by.khim.seat)=="p1" and str(full_by.aom.seat)=="p2" and str(full_by.ek.seat)=="p3","role loadouts claim canonical seats in order")
	var duplicate_claims:Dictionary=app._party_claims_from_poses({"p1":{"role":"listener"}})
	var duplicate_roster:=PARTY_BOTS.derive_roster(duplicate_claims,"ton")
	var duplicate_by:=row_by_character(duplicate_roster)
	check(str(duplicate_by.ton.seat)=="host" and bool(duplicate_by.ton.human),"duplicate role claim keeps host canonical claim")
	check(bool(duplicate_by.khim.human) and str(duplicate_by.khim.seat)=="p1","duplicate human claim is repaired deterministically to the first free canonical character")
	check(PARTY_BOTS.validate_roster(duplicate_roster).is_empty(),"duplicate claim repair still validates exactly four canonical members")

	var network_rows:Array=app._party_network_rows()
	check(network_rows.size()==3,"host authority emits three compact solo bot rows")
	var compact_keys_ok:=not network_rows.is_empty()
	var compact_json_ok:=not network_rows.is_empty()
	for row:Dictionary in network_rows:
		var keys:=row.keys()
		keys.sort()
		if keys!=["a","c","dn","hp","mh","p","s","st"]: compact_keys_ok=false
		if not PARTY_BOTS.json_safe(row): compact_json_ok=false
	check(compact_keys_ok,"compact bot rows use the stable action/c/s/p/hp/mh/dn/st keys")
	var compact_action_ok:=not network_rows.is_empty()
	for row:Dictionary in network_rows:
		var action:Dictionary=row.get("a",{})
		for key in ["kind","posture","tool","heading","facing","scan","moving","speed"]:
			if not action.has(key): compact_action_ok=false
	check(compact_action_ok,"compact bot rows replicate companion action posture metadata")
	check(compact_json_ok,"compact bot rows are JSON safe")
	var bounded_position:Vector3=Vector3(app._party_network_position([999.0,99.0,-999.0],Vector3.ZERO))
	check(bounded_position==Vector3(202.0,18.0,-202.0),"replicated party positions are clamped to world bounds")
	var fallback_position:Vector3=Vector3(app._party_network_position(["bad"],Vector3(4.0,1.0,5.0)))
	check(fallback_position==Vector3(4.0,1.0,5.0),"invalid replicated party positions fall back safely")
	var network_characters:Array=[]
	for row:Dictionary in network_rows: network_characters.append(str(row.c))
	network_characters.sort()
	check(network_characters==["aom","ek","khim"],"compact bot rows cover exactly the solo bot characters")

	var hud_rows:Array=app._party_hud_rows()
	check(hud_rows.size()==4,"party HUD data has exactly four canonical frames")
	var hud_ok:=hud_rows.size()==4
	var local_count:=0
	for row:Dictionary in hud_rows:
		for key in ["character","seat","owner","human","bot","hp","max_hp","alive","downed","active","state","local"]:
			if not row.has(key): hud_ok=false
		if bool(row.get("local",false)): local_count+=1
	check(hud_ok,"party HUD rows expose owner, hp, down, active, state, seat, and local flags")
	check(local_count==1,"exactly one party HUD frame is marked local")
	check(is_instance_valid(app.ui.party_strip),"HUD party strip exists")
	check(app.ui.party_frames.size()==4,"HUD builds four canonical frame widgets")
	check(app.ui.party_strip.visible,"party strip is visible during expedition play")
	for character in PARTY_BOTS.CHARACTER_IDS:
		check(app.ui.party_frames.has(character),"HUD frame exists for "+String(character))

	var target_character:String=""
	for character in PARTY_BOTS.CHARACTER_IDS:
		if app.party_avatars.has(character):
			target_character=String(character)
			break
	check(not target_character.is_empty(),"at least one bot can be used for targeting checks")
	if not target_character.is_empty():
		var bot_avatar:Node3D=app.party_avatars[target_character]
		var probe:=Node3D.new()
		probe.position=bot_avatar.position
		check(app._party_target_for(probe)==bot_avatar,"active bot may be selected as an enemy target")
		var cosmetic_action:Dictionary={"kind":"defend","posture":"defend","target":"echo-integration","tool":"bell","heading":0.6,"facing":0.4,"scan":0.2,"scan_phase":1.0,"moving":false,"speed":0.0,"detail":"bell_point"}
		bot_avatar.move_to(bot_avatar.target_pos,0.4,cosmetic_action)
		check(bot_avatar.current_action_state()==cosmetic_action,"avatar accepts serializable companion action metadata")
		check(str(bot_avatar.get_meta("action_posture",""))=="defend" and str(bot_avatar.get_meta("action_detail",""))=="bell_point","avatar exposes posture and personality metadata for cosmetic replication")
		app.party_bots.apply_damage(target_character,999.0)
		check(not app._party_member_active(target_character),"damaged downed bot is not active")
		check(app._party_target_for(probe)!=bot_avatar,"downed bot may not be selected as an enemy target")
		probe.free()

	app.hp=40.0
	app._party_apply_vital_event({"type":"support","target":"ton","target_hp":55.0,"amount":15.0,"completed":true})
	check(app.hp==55.0,"bot support event heals the local human to the authoritative target hp")
	app.hp=10.0
	app._party_enter_downed()
	app._party_apply_vital_event({"type":"revive","target":"ton","target_hp":30.0,"completed":false})
	check(app.local_downed and app.hp==10.0,"incomplete revive progress does not revive the local human")
	app._party_apply_vital_event({"type":"revive","target":"ton","target_hp":30.0,"completed":true})
	check(not app.local_downed and app.hp==30.0,"completed bot revive restores the local human")

	var replicated_players:Array=[player_row("host","ton",0.0),player_row("p1","khim",1.0,0.0,true)]
	var replicated_bots:Array=[compact_bot_row("aom","p2",2.0),compact_bot_row("ek","p3",3.0,35.0,true)]
	var tick_before:int=app.party_bots.tick_count
	app._party_apply_network_rows(replicated_players,replicated_bots,true)
	check(app.party_replica_mode,"forced network apply enters replica mode without real networking")
	check(app.party_bots.tick_count==tick_before or app.party_bots.tick_count==0,"network apply does not tick bot gameplay logic")
	check(app.party_avatars.size()==2,"guest replica renders only bot rows, not human seats")
	check(not app.party_avatars.has("khim"),"human-claimed Khim avatar is removed on seat claim")
	check(app.party_avatars.has("aom") and app.party_avatars.has("ek"),"guest replica creates Aom/Ek bot avatars")
	check(bool(app.party_bots.member("khim").get("human",false)) and str(app.party_bots.member("khim").get("seat",""))=="p1","replicated p1 human claim occupies Khim canonical seat")
	check(bool(app.party_bots.member("khim").get("downed",false)),"replicated human down state is mirrored")
	check(bool(app.party_bots.member("ek").get("downed",false)),"replicated bot down state is mirrored")
	check(not app._party_member_active("ek"),"down replicated bot is not active")

	var leave_players:Array=[player_row("host","ton",0.0)]
	var leave_bots:Array=[compact_bot_row("khim","p1",1.0),compact_bot_row("aom","p2",2.0),compact_bot_row("ek","p3",3.0)]
	app._party_apply_network_rows(leave_players,leave_bots,true)
	check(bool(app.party_bots.member("khim").get("bot",false)) and str(app.party_bots.member("khim").get("seat",""))=="p1","leaving human seat returns deterministically to the Khim bot")
	check(app.party_avatars.size()==3 and app.party_avatars.has("khim"),"leaving human seat restores the bot avatar")
	app._party_apply_network_rows(replicated_players,replicated_bots,true)
	check(bool(app.party_bots.member("khim").get("human",false)) and not app.party_avatars.has("khim"),"rejoining human reclaims the canonical seat from the bot")

	app._party_reset()
	await frames(2)
	check(not app.party_replica_mode,"authority reset leaves replica mode")
	check(app.party_avatars.size()==3,"authority reset restores solo bot fillers")
	app._party_enter_downed()
	check(app.local_downed and not app.player.active,"local down state stops player control without immediate death screen")
	app._party_revive_local(25.0)
	check(not app.local_downed and app.player.active and app.hp==25.0,"local revive restores control and positive hp")

	check(not PARTY_BOTS.team_failed(app.party_bots.roster()),"full healthy roster is not failed")
	var mixed_human_rows:Array=[
		{"character":"ton","human":true,"bot":false,"hp":0.0,"alive":false,"downed":true},
		{"character":"khim","human":true,"bot":false,"hp":40.0,"alive":true,"downed":false},
		{"character":"aom","human":false,"bot":true,"hp":0.0,"alive":false,"downed":true}
	]
	check(not PARTY_BOTS.team_failed(mixed_human_rows),"one active human prevents team failure even when bots are down")
	mixed_human_rows[1]["hp"]=0.0
	mixed_human_rows[1]["alive"]=false
	mixed_human_rows[1]["downed"]=true
	check(PARTY_BOTS.team_failed(mixed_human_rows),"all humans down causes team failure regardless of bot state")
	app.hp=0.0
	app._damage(1.0)
	check(app.screen=="death","solo human death still fails even though bots exist")
	check(app.party_failure_done,"solo failure sets the one-shot team failure guard")
	app._damage(50.0)
	check(app.screen=="death","repeated damage after failure cannot open a second death flow")

	app.queue_free()
	await frames()
	print("PARTY INTEGRATION CHECKS done, checks: ",checks,", failures: ",failures)
	quit(1 if failures>0 else 0)
