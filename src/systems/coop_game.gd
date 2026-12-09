extends Node
## Low-stakes, invite-only expedition. Transport ID and seat are authoritative;
## a guest cannot transition story, manufacture loot or address another guest.
const CL=preload("res://src/systems/classes.gd")
const AV=preload("res://src/systems/coop_avatar.gd")
const GE=preload("res://src/systems/gear.gd")
const CELL_ECONOMY=preload("res://src/systems/cell_economy.gd")
const DIFFICULTY=preload("res://src/systems/difficulty.gd")
const EE=preload("res://src/core/echo.gd")
var g
var net:Node
var peers:Dictionary={}
var poses:Dictionary={}
var replicas:Dictionary={}
var state := "idle"
var code := ""
var note := ""
var send_timer:=0.0
var world_timer:=0.0
var ground_clock:=0.0
var stamp:=0
var host_signal_serial:=0
var last_world:=-1
var reconciled:=false
var shot_at:Dictionary={}
var remote_charge:Dictionary={}
var next_enemy:=1
const PARTY_FILMS := ["market","school","pump","tower","last_tape"]
var cinematic_state:Dictionary={}
var cinema_votes:Dictionary={}
var cinema_serial:=0
var cinema_seen:=0
var checkpoints:Dictionary={}
const SAL=preload("res://src/systems/salvage.gd")
const CASE_ACTIONS=["left","right","dial-0","dial-1","dial-2","dial-3","check","open","cut","return","send","lift","slide","pull","leave"]
var open_cases:Dictionary={}
var case_serial:=0
var guest_case_token:=0
var guest_case_rev:=-1
var running_guest:=false
var awaiting_checkpoint:=false

func install(game:Node) -> void:
	g=game
	if not ResourceLoader.exists("res://src/systems/network.gd"):return
	var script:Script=load("res://src/systems/network.gd")
	if script==null or not script.can_instantiate():return
	net=script.new()
	add_child(net)
	net.status.connect(_transport_status)
	net.net_event.connect(_event)
	code=String(net.invite_code())

func available() -> bool: return net!=null and OS.has_feature("web") and net.supported()
func host() -> bool: return available() and net.online() and net.is_host()
func guest() -> bool: return available() and net.online() and not net.is_host()

func menu() -> Dictionary:
	return {"invite_code":code if not code.is_empty() else (String(net.invite_code()) if net!=null else ""), "note":note}

func start_host() -> void:
	if not available():
		_set_status("error",g.t("ห้องออนไลน์เปิดได้ในเบราว์เซอร์เท่านั้น","Online rooms run in the Web build"));return
	_set_status("starting",g.t("กำลังสร้างห้อง","Creating room"))
	net.host_room()

func join_by(raw:String) -> void:
	if not available():
		_set_status("error",g.t("ห้องออนไลน์เปิดได้ในเบราว์เซอร์เท่านั้น","Online rooms run in the Web build"));return
	var invite:=raw.strip_edges().to_upper()
	if invite.length()!=6:
		_set_status("error",g.t("ใช้รหัสห้อง 6 ตัว","Enter a 6-character room code"));return
	code=invite
	_set_status("joining",g.t("กำลังเข้าห้อง","Joining room"))
	net.join_room(invite)

func copy() -> void:
	if available() and net.online(): net.copy_link()

func leave() -> void:
	if net!=null: net.leave()
	running_guest=false;awaiting_checkpoint=false;checkpoints.clear()
	_reset_scene()
	_set_status("idle","")

func _reset_scene() -> void:
	for a in peers.values():
		if is_instance_valid(a): a.queue_free()
	for a in replicas.values():
		if is_instance_valid(a): a.queue_free()
	open_cases.clear();guest_case_token=0;guest_case_rev=-1
	if g!=null:
		g.salvage_id="";g.salvage_state={}
	peers.clear();poses.clear();replicas.clear();shot_at.clear();remote_charge.clear()
	last_world=-1
	reconciled=false
	cinematic_state.clear();cinema_votes.clear();cinema_seen=0
	if g!=null and g.has_method("_party_drop_network_replicas"): g._party_drop_network_replicas()

func _set_status(next:String, detail:String)->void:
	state=next
	note=detail
	_refresh_ui()

func _refresh_ui() -> void:
	if not is_instance_valid(g.ui) or not g.ui.has_method("set_coop_status"):return
	var n : int = int(net.count()) if available() and net.online() else 0
	g.ui.set_coop_status({"state":state,"code":code,"message":note,"count":n,"capacity":4})
	if g.screen=="play" and not note.is_empty(): g.ui.toast(note)

func _transport_status(info:String) -> void:
	var actual:=String(net.state_name())
	if net.online() and net.is_host() and state=="starting":
		code=String(net.invite_code())
		_set_status("hosting",g.t("ห้องพร้อม · กดพักเพื่อคัดลอกลิงก์","Room ready · Pause to copy the invite"))
		if g.screen in ["coop","title"]: g._new(false)
		return
	if not net.online() and actual in ["reconnecting","rejoining","failed","closed"]:
		var recoverable:=actual in ["reconnecting","rejoining"]
		if running_guest and g.screen!="coop":g._screen("coop",menu())
		_reset_scene()
		_set_status("joining" if recoverable else "error",info)
	elif state in ["joining","starting","hosting","connected"]:
		note=info
		_refresh_ui()

func _role(id:String) -> Dictionary:
	return CL.get_role(id)

func _finite(v:Variant, a:float=-202.0,b:float=202.0) -> bool:
	return (v is int or v is float) and is_finite(float(v)) and float(v)>=a and float(v)<=b

func _read_pos(row:Variant) -> Vector3:
	if not row is Array or row.size()<3:return Vector3.INF
	if not _finite(row[0]) or not _finite(row[1],-1.0,18.) or not _finite(row[2]):return Vector3.INF
	return Vector3(float(row[0]),float(row[1]),float(row[2]))

func _seat(pid:String,role:String,at:Vector3,yaw:float) -> void:
	if pid not in ["host","p1","p2","p3"] or pid==net.self_id():return
	var canonical:=_role(role)
	if not peers.has(pid) or not is_instance_valid(peers[pid]):
		var p:Node3D=AV.new()
		g.add_child(p)
		p.position=at
		p.set_meta("coop_pid",pid)
		p.build(pid,Color(canonical.color),String(canonical.get(g.lang,canonical.en)),String(canonical.id))
		peers[pid]=p
	else:
		peers[pid].set_role(String(canonical.id),Color(canonical.color),String(canonical.get(g.lang,canonical.en)))
	peers[pid].move_to(at,yaw)

func _drop(pid:String) -> void:
	if peers.has(pid) and is_instance_valid(peers[pid]):peers[pid].queue_free()
	peers.erase(pid)
	poses.erase(pid)
	open_cases.erase(pid)
	shot_at.erase(pid)
	remote_charge.erase(pid)
	_refresh_ui()

func begin_cinematic(kind:String, seconds:float)->void:
	if not host() or not kind in PARTY_FILMS:return
	cinema_serial+=1
	cinematic_state={"id":kind,"seq":cinema_serial,"start":Time.get_ticks_msec(),"duration":clampf(seconds,1.,40.)}
	cinema_votes.clear()
	_send_cinematic()

func end_cinematic(kind:String)->void:
	if not host() or str(cinematic_state.get("id",""))!=kind:return
	if not cinematic_state.is_empty():net.send("cinema",{"id":kind,"seq":cinema_serial,"done":true})
	cinematic_state.clear();cinema_votes.clear()

func _send_cinematic(to:String="")->void:
	if not host() or cinematic_state.is_empty():return
	var age:=clampf(float(Time.get_ticks_msec()-int(cinematic_state.start))/1000.,0.,float(cinematic_state.duration))
	var vote_need:=floori(float(net.count())/2.)+1
	net.send("cinema",{"id":cinematic_state.id,"seq":cinema_serial,"elapsed":age,"votes":cinema_votes.size(),"needed":vote_need},to)

func cinematic_skip()->bool:
	if cinematic_state.is_empty() or not (host() or guest()):return true
	if host():
		cinema_votes["host"]=true
		if _vote_passes():return true
		_send_cinematic()
	elif guest() and not bool(cinematic_state.get("voted",false)):
		if net.send("cinema_vote",{"seq":cinema_seen}):cinematic_state["voted"]=true
	return false

func _vote_passes()->bool:
	return host() and not cinematic_state.is_empty() and cinema_votes.size()>=floori(float(net.count())/2.)+1

func _accept_vote(sender:String,data:Dictionary)->void:
	if not host() or not poses.has(sender) or cinematic_state.is_empty():return
	if not _finite(data.get("seq"),1,20000) or int(data.seq)!=cinema_serial:return
	cinema_votes[sender]=true
	_send_cinematic()
	if _vote_passes() and is_instance_valid(g.film):g.film.skip()

func _read_cinematic(data:Dictionary)->void:
	var kind:=str(data.get("id",""))
	if not kind in PARTY_FILMS or not _finite(data.get("seq"),1,20000):return
	var revision:=int(data.seq)
	if revision<cinema_seen:return
	if bool(data.get("done",false)):
		cinema_seen=revision
		if str(cinematic_state.get("id",""))==kind and g.has_method("_remote_film_stop"):
			g._remote_film_stop(kind)
		cinematic_state.clear()
		return
	if not _finite(data.get("elapsed"),0,40):return
	if revision>cinema_seen and g.has_method("_remote_film"):
		cinema_seen=revision
		cinematic_state={"id":kind,"seq":revision,"voted":false}
		g._remote_film(kind,float(data.elapsed))
	if not cinematic_state.is_empty():
		cinematic_state["votes"]=clampi(int(data.get("votes",0)),0,4)
		cinematic_state["needed"]=clampi(int(data.get("needed",1)),1,4)

func _event(kind:String,sender:String,data:Dictionary)->void:
	match kind:
		"joined":
			code=String(net.invite_code())
			_set_status("connected",g.t("เข้าร่วมการสำรวจแล้ว","Joined expedition"))
			var resumed:=bool(data.get("resumed",false))
			awaiting_checkpoint=resumed
			if resumed and running_guest:
				g._screen("play")
			else:
				g._new(true)
			running_guest=true
			if not resumed:net.send("hello_role",{"role":g.selected_class})
			return
		"peer_joined":
			if host() and sender in ["p1","p2","p3"]:
				var prior:Dictionary=checkpoints.get(sender,poses.get(sender,{}))
				poses[sender]=prior if bool(data.get("resumed",false)) and not prior.is_empty() else {"pos":g.player.position+Vector3(1.05,0,1.4),"yaw":g.player.yaw,"role":"listener","stamp":Time.get_ticks_msec(),"alive":true,"hp":100.}
				checkpoints.erase(sender)
				_set_status("hosting",g.t("เพื่อนเข้าห้องแล้ว","A friend joined"))
				if g.has_method("_party_refresh_claims"): g._party_refresh_claims()
				_send_cinematic(sender)
			return
		"peer_left":
			cinema_votes.erase(sender)
			if bool(data.get("reserved",false)) and poses.has(sender):
				checkpoints[sender]=poses[sender].duplicate()
			_drop(sender)
			if g.has_method("_party_refresh_claims"): g._party_refresh_claims()
			if _vote_passes() and is_instance_valid(g.film):g.film.skip()
			return
		"seat_expired":
			checkpoints.erase(sender);return
	if host():
		if not poses.has(sender):return
		match kind:
			"hello_role":
				var row:Dictionary=poses[sender]
				if not bool(row.get("started",false)):
					var profile:=_role(String(data.get("role","")))
					row["role"]=String(profile.id)
					row["hp"]=100.+float(profile.hp)
					if g.has_method("_party_refresh_claims"): g._party_refresh_claims()
			"case_step":_host_case_step(sender,data)
			"cinema_vote": _accept_vote(sender,data)
			"pose": _host_pose(sender,data)
			"use": _host_use(sender,String(data.get("id","")),str(data.get("lang","en")))
			"fire": _host_fire(sender,data)
			"kit": _host_field_op(sender,data)
			"respawn":
				var row:Dictionary=poses[sender]
				if float(row.get("hp",100.)) > 0.:return
				row["pos"]=Vector3(0,1.1,12)
				row["alive"]=true;row["hp"]=100.+float(_role(str(row.role)).hp)
	elif guest() and sender=="host":
		match kind:
			"world":_guest_world(data)
			"case_state":_guest_case_state(data)
			"cinema":_read_cinematic(data)
			"hurt":
				if _finite(data.get("damage"),0,50):
					if guest_case_token>0 and not g.salvage_id.is_empty():guest_case_step("leave")
					g._damage(float(data.damage))
			"party_fail":
				if g.has_method("_party_fail_run"): g._party_fail_run(false)
			"scare":
				if g.has_method("_receive_scare"): g._receive_scare(data)
			"notice":
				if _finite(data.get("xp"),1,100):g.rpg.grant_xp(int(data.xp))
				if data.has("label"):g.ui.toast(String(data.label).left(160))
				if data.get("interior_cue") in ["open","clue"]:g.sound.cue(str(data.interior_cue))
			"finish":
				var key:=String(data.get("ending","archive"))
				g._net_ending(key)

func _host_pose(pid:String,data:Dictionary) -> void:
	var at:=_read_pos(data.get("p"))
	var angle:Variant=data.get("a")
	if not at.is_finite() or not _finite(angle,-200000.,200000.):return
	var row:Dictionary=poses[pid]
	var now:=Time.get_ticks_msec()
	var elapsed:=clampf(float(now-int(row.stamp))/1000.0,.022,2.4)
	var prev:Vector3=row.pos
	if at.distance_to(prev)>elapsed*26.0+3.0 and bool(row.get("started",false)):return
	row["pos"]=at
	row["yaw"]=float(angle)
	row["stamp"]=now
	var vitals_fresh:=true
	if data.has("ws") and _finite(data.get("ws"),0.,20000000.):
		row["seen_world"]=int(data.ws)
		vitals_fresh=int(row.seen_world)>=int(row.get("vital_sent_seq",0))
	if data.has("mh") and _finite(data.get("mh"),1.,260.):
		row["mh"]=clampf(float(data.mh),1.,260.)
	if vitals_fresh and data.has("hp") and _finite(data.get("hp"),0.,260.):
		var reported_max:=clampf(float(row.get("mh",100.+float(_role(str(row.role)).hp))),1.,260.)
		row["hp"]=clampf(float(data.hp),0.,reported_max)
		row["dn"]=bool(data.get("dn",float(row.hp)<=0.)) or float(row.hp)<=0.
		row["alive"]=not bool(row.dn) and float(row.hp)>0.
	elif not data.has("hp"):
		row["alive"]=float(row.get("hp",100.))>0.
	row["started"]=true
	_seat(pid,String(row.role),at,float(angle))

func _host_use(pid:String,key:String,locale:String="en") -> void:
	if key.length()>70:return
	var row:Dictionary=poses[pid]
	if not row.alive or float(row.get("hp",100.))<=0.:return
	if is_instance_valid(g.interiors) and g.interiors.props.has(key):
		# The interaction is checked at this seat’s last host-accepted position,
		# not at the host camera and not at a position supplied by the command.
		var at:Vector3=row.pos
		var lang:="th" if locale=="th" else "en"
		if str(g.interiors.hint_at(at,lang).get("id",""))!=key:return
		var used:Dictionary=g.interiors.use_at(at,lang)
		if not str(used.get("evidence","")).is_empty():
			g.progress["indoor_evidence"]=g.interiors.collected.duplicate()
			g._write()
		net.send("notice",{"label":str(used.get("message","")),"interior_cue":str(used.get("cue",""))},pid)
		return
	if key=="school-pulse" and Vector3(row.pos).distance_to(Vector3(g.SPOTS.school)+Vector3.UP)<4.1:
		if int(g.progress.get("school",{}).get("challenge",0))==1: g._altar("school",true)
		return
	for o in g.nodes:
		if String(o.id)!=key or not is_instance_valid(o.decor) or not o.decor.visible:continue
		if Vector3(row.pos).distance_to(Vector3(o.position)+Vector3.UP)>4.1:return
		if o.kind=="stash":
			if g.progress.get("records",[]).has(key):return
			if not o.has("case"):
				_award_guest_cache(pid,key);return
			if open_cases.has(pid) and open_cases[pid].id==key:
				_send_case(pid);return
			if g.salvage_id==key or case_busy(key):
				net.send("notice",{"label":"เพื่อนกำลังเปิดกล่องนี้" if locale=="th" else "A teammate is inspecting this case"},pid);return
			case_serial+=1
			open_cases[pid]={"id":key,"token":case_serial,"rev":0,"state":SAL.make(key,g.rpg.run_seed),"at":o.position,"t":Time.get_ticks_msec()}
			_send_case(pid)
			return
		if String(o.kind) in ["merchant","camp","finale"]:return
		g._perform(o)
		return

func case_busy(id:String)->bool:
	for session:Dictionary in open_cases.values():
		if session.id==id:return true
	return false

func _send_case(pid:String)->void:
	var s:Dictionary=open_cases[pid]
	net.send("case_state",{"id":s.id,"token":s.token,"rev":s.rev,"state":s.state},pid)

func _close_case(pid:String)->void:
	var s:Dictionary=open_cases.get(pid,{})
	if s.is_empty():return
	open_cases.erase(pid)
	net.send("case_state",{"id":s.id,"token":s.token,"closed":true},pid)

func _award_guest_cache(pid:String,id:String)->void:
	var records:Array=g.progress.get("records",[])
	if records.has(id):return
	var row:Dictionary=poses[pid]
	var awards:Array=row.get("awards",[])
	if not awards.has(id):awards.append(id)
	row["awards"]=awards
	records.append(id);g.progress["records"]=records
	# Mirror the deterministic finite-cell pickup in the host-authoritative copy
	# of this guest's kit. The guest applies the same public payload locally when
	# the award list returns in the next world snapshot.
	var gear_id:=str(remote_charge.get(pid,{}).get("id",_role(_pose_role(pid)).gear))
	_remote_cell(pid,gear_id,Time.get_ticks_msec()).cells.grant_cache(id)
	g._refresh_marks();g._write()

func _host_case_step(pid:String,data:Dictionary)->void:
	if not open_cases.has(pid) or not poses.has(pid):return
	var s:Dictionary=open_cases[pid]
	var seat:Dictionary=poses[pid]
	if not _finite(data.get("token"),1,2147483647) or data.token!=s.token or data.get("id")!=s.id:return
	if not bool(seat.get("alive",false)) or float(seat.get("hp",100.))<=0. or Vector3(seat.pos).distance_to(Vector3(s.at)+Vector3.UP)>4.1 or g.progress.get("records",[]).has(s.id):
		_close_case(pid);return
	var action:Variant=data.get("action")
	if not action is String or not action in CASE_ACTIONS:return
	if action=="leave":_close_case(pid);return
	var controls:Dictionary={"tuner":["left","right","dial-0","dial-1","dial-2","dial-3","check","open"],"jumper":["cut","return","send"],"latch":["lift","slide","pull"]}
	if not action in controls.get(s.state.kind,[]):return
	if not _finite(data.get("rev"),0,2147483647) or data.rev!=s.rev:
		_send_case(pid);return
	s.state=SAL.step(s.state,action);s.rev+=1;s.t=Time.get_ticks_msec()
	if bool(s.state.done):
		_award_guest_cache(pid,str(s.id));_close_case(pid);return
	_send_case(pid)

func _guest_case_state(data:Dictionary)->void:
	if not _finite(data.get("token"),1,2147483647):return
	var token:=int(data.token)
	var key:=str(data.get("id",""))
	if token<guest_case_token or not SAL.sealed(key):return
	if data.get("closed",false)==true:
		if token==guest_case_token and g.salvage_id==key:_leave_guest_case()
		return
	var s:Variant=data.get("state")
	if not s is Dictionary or not _finite(data.get("rev"),0,2147483647) or not s.get("kind") in SAL.NAMES or not _finite(s.get("target"),0,3) or not _finite(s.get("needle"),0,3) or not _finite(s.get("stage"),0,2):return
	var fresh:=token>guest_case_token
	if not fresh and (g.salvage_id!=key or data.rev<guest_case_rev):return
	if fresh and g.screen!="play":
		net.send("case_step",{"id":key,"token":token,"rev":data.rev,"action":"leave"});return
	if not fresh and g.screen!="choice":return
	if fresh:g.sound.cue("switch")
	elif data.rev>guest_case_rev:g.sound.cue("switch" if str(s.get("feedback","")).is_empty() else "deny",-14.)
	guest_case_token=token;guest_case_rev=int(data.rev)
	g.salvage_id=key;g.salvage_state=s;g._salvage_panel()

func guest_case_step(action:String)->void:
	if guest_case_token<=0 or g.salvage_id.is_empty() or not action in CASE_ACTIONS:return
	net.send("case_step",{"id":g.salvage_id,"token":guest_case_token,"rev":guest_case_rev,"action":action})
	if action=="leave":_leave_guest_case()

func _leave_guest_case()->void:
	g.salvage_id="";g.salvage_state={};guest_case_rev=-1
	if g.screen=="choice":g._screen("play")

func _apply_guest_awards(raw:Variant)->void:
	if not raw is Array or raw.size()>12:return
	for item:Variant in raw:
		if not item is String or not CELL_ECONOMY.valid_cache_id(item):continue
		var award:Dictionary=g.rpg.award_encounter(item,2 if SAL.sealed(item) else 1)
		if not award.is_empty():
			var spare_cells:int=g.cells.grant_cache(item)
			g._apply_stats();g.sound.cue("reveal" if SAL.sealed(item) else "clue")
			var message:String=g.t("ได้เศษเทปและ XP","Tape recovered · XP earned")
			if spare_cells>0:message+=" · "+g.t("ถ่านสำรอง +","Spare cells +")+str(spare_cells)
			g.ui.toast(message)

func _kit_allowed(role_id:String,id:String) -> bool:
	var kit:Variant=g.progress.get("gear",[])
	return GE.ITEMS.has(id) and (id in GE.starter_kit(str(_role(role_id).gear)) or (kit is Array and id in kit))

func _pose_role(pid:String) -> String:
	var pose:Variant=poses.get(pid,{})
	return str(pose.get("role","listener")) if pose is Dictionary else "listener"

func _remote_cell(pid:String,id:String,now:int) -> Dictionary:
	var row:Dictionary=remote_charge.get(pid,{})
	if row.is_empty():
		row={"cells":preload("res://src/systems/field_cells.gd").new(),"at":now,"id":id,"energy":100.}
		remote_charge[pid]=row
	var rate:=float(_role(_pose_role(pid)).energy)
	row.energy=row.cells.advance(maxf(0.,(now-int(row.at))/1000.),row.id,row.energy,rate)
	row.at=now
	if str(row.id)!=id:
		row.energy=row.cells.select(row.id,id,row.energy)
		row.id=id
	return row

func _host_field_op(pid:String,data:Dictionary) -> void:
	if not poses.has(pid) or not poses[pid].alive or not cinematic_state.is_empty():return
	var id:=str(data.get("g",""))
	var op:=str(data.get("op",""))
	if op not in ["select","refit"] or not _kit_allowed(_pose_role(pid),id):return
	var row:=_remote_cell(pid,id,Time.get_ticks_msec())
	if op=="refit":row.cells.begin(id,row.energy)

func request_field_op(id:String,op:String) -> void:
	if guest():net.send("kit",{"g":id,"op":op})

func _host_fire(pid:String,data:Dictionary) -> void:
	var row:Dictionary=poses[pid]
	if not bool(row.get("alive",false)):return
	var vector:=_read_pos(data.get("d"))
	if not vector.is_finite() or vector.length()<.65 or vector.length()>1.38:return
	var d:=vector.normalized()
	var id:=String(data.get("g","recorder"))
	if not GE.ITEMS.has(id):return
	var role_id:=str(row.get("role","listener"))
	var role_spec:=_role(role_id)
	if not _kit_allowed(role_id,id):
		net.send("notice",{"label":g.t("ใช้เครื่องมือประจำบทบาทหรือของที่ห้องปลดล็อก","Use your role kit or a tool unlocked by this expedition")},pid)
		return
	if not cinematic_state.is_empty():return
	var spec:=CL.tool_spec(role_id,id)
	var now:=Time.get_ticks_msec()
	var cell:=_remote_cell(pid,id,now)
	if not cell.cells.refit_id.is_empty():return
	var fallback:bool=cell.energy<float(spec.cost)
	if fallback:spec=GE.fallback_spec(spec)
	var interval:=CELL_ECONOMY.fallback_cooldown(role_spec.energy,DIFFICULTY.profile_for(g._difficulty_id()).get("energy_rate_mult",1.0)) if fallback else clampf(.42*float(spec.factor),.15,2.5)
	var prior:=int(shot_at.get(pid,-2000))
	if now-prior<int(interval*1000.):return
	shot_at[pid]=now
	row["signal_serial"]=int(row.get("signal_serial",0))+1
	if peers.has(pid) and is_instance_valid(peers[pid]):peers[pid].play_signal()
	if not fallback:cell.energy-=float(spec.cost)
	var origin:=Vector3(row.pos)+Vector3.UP*1.61
	var targets:Array[Dictionary]=[]
	for e in g.live:
		if not is_instance_valid(e) or e.get_meta("dead",false):continue
		var toward:Vector3=e.global_position+Vector3.UP*.85-origin
		if toward.length()>float(spec.range):continue
		var dot_value:=d.dot(toward.normalized())
		if dot_value<float(spec.aim):continue
		var q:=PhysicsRayQueryParameters3D.create(origin,e.global_position+Vector3.UP*.85,1,[g.player.get_rid()])
		if not g.get_world_3d().direct_space_state.intersect_ray(q).is_empty():continue
		targets.append({"e":e,"dot":dot_value})
	targets.sort_custom(func(x,y): return x.dot>y.dot)
	for j in range(mini(targets.size(),int(spec.limit))):
		targets[j].e.hit(20.*float(role_spec.impact)*float(spec.power),"generic" if fallback else id)
	g._ring(origin+d*1.3,d,spec.tint)

func play_host_signal()->void:
	if host():host_signal_serial+=1

func _pack_pos(p:Vector3) -> Array: return [snappedf(p.x,.04),snappedf(p.y,.04),snappedf(p.z,.04)]

func _broadcast_world() -> void:
	stamp+=1
	var host_character:String=g._party_character_for_seat("host") if g.has_method("_party_character_for_seat") else ""
	var host_max_hp:=float(g._stats().get("max_hp",100.0))
	var squad:Array=[{"id":"host","role":g.selected_class,"c":host_character,"p":_pack_pos(g.player.position),"a":snappedf(g.player.yaw,.01),"hp":clampf(float(g.hp),0.,host_max_hp),"mh":host_max_hp,"dn":bool(g.local_downed) or float(g.hp)<=0.,"sg":host_signal_serial}]
	for pid in open_cases.keys():
		if Time.get_ticks_msec()-int(open_cases[pid].t)>180000 or not poses.has(pid) or not bool(poses[pid].get("alive",false)):_close_case(pid)
	for pid in poses:
		var r:Dictionary=poses[pid]
		var gear_id:=str(remote_charge.get(pid,{}).get("id",_role(str(r.get("role","listener"))).gear))
		var mirror:=_remote_cell(pid,gear_id,Time.get_ticks_msec())
		var peer_max_hp:float=maxf(1.,100.+float(_role(str(r.get("role","listener"))).hp))
		if g.has_method("_party_peer_max_hp"): peer_max_hp=float(g._party_peer_max_hp(r))
		var peer_hp:=clampf(float(r.get("hp",100.)),0.,peer_max_hp)
		var peer_character:String=g._party_character_for_seat(pid) if g.has_method("_party_character_for_seat") else ""
		var peer_down:=peer_hp<=0. or not bool(r.get("alive",true))
		r["vital_sent_seq"]=stamp
		squad.append({"id":pid,"role":r.role,"c":peer_character,"p":_pack_pos(r.pos),"a":snappedf(float(r.yaw),.01),"hp":peer_hp,"mh":peer_max_hp,"dn":peer_down,"awards":r.get("awards",[]),"sg":int(r.get("signal_serial",0)),"rc":int(mirror.cells.reserve)})
	var mobs:Array=[]
	for e in g.live:
		if not is_instance_valid(e) or e.get_meta("dead",false):continue
		if not e.has_meta("coop_e"):
			e.set_meta("coop_e",next_enemy);next_enemy+=1
		var warn:Variant=null
		var wh:Variant=null
		if is_instance_valid(e._marker) and e._marker.visible:
			warn=_pack_pos(e._marker.global_position)
			var warning_shape:=int(e.get("_warning_shape")) if e.has_method("apply_warning") else 0
			wh=[warning_shape,e._marker.rotation.y,_pack_pos(e._marker.scale)]
		mobs.append({"id":int(e.get_meta("coop_e")),"k":e.kind,"p":_pack_pos(e.position),"a":snappedf(e.rotation.y,.01),"w":int(e._mode),"warn":warn,"wh":wh,"bp":e.boss_phase() if e.kind==3 else 1,"bs":e.boss_shift_active() if e.kind==3 else false,"sb":e.sentinel_beat() if e.kind==4 else 0,"tc":e.tactical_snapshot() if e.has_method("tactical_snapshot") else {}})
		if mobs.size()>=38:break
	# The room only gets public expedition facts. The host retains timers, XP, and inventory.
	var progress:Dictionary={}
	for rp in ["market","school","pump","tower"]:
		var v:Dictionary=g.progress.get(rp,{})
		progress[rp]={"read":v.get("read",[]),"done":v.get("done",false),"solved":v.get("solved",false),"challenge":v.get("challenge",0)}
	if is_instance_valid(g.interiors):progress["interiors"]=g.interiors.party_snapshot()
	progress["records"]=g.progress.get("records",[])
	progress["cache_radii"]=g.cache_radii
	progress["districts"]=g.progress.get("districts",{})
	progress["redesign_story"]=g.progress.get("redesign_story",{})
	var bot_rows:Array=g._party_network_rows() if g.has_method("_party_network_rows") else []
	net.send("world",{"seq":stamp,"players":squad,"bots":bot_rows,"mobs":mobs,"progress":progress,"active":g.active_area,"wave":g.final_wave,"interference":g.final_alive})

func _guest_world(data:Dictionary) -> void:
	if not _finite(data.get("seq"),0,20000000) or int(data.seq)<=last_world:return
	last_world=int(data.seq)
	var seen:Dictionary={}
	var group_vals:Variant=data.get("players",[])
	if not group_vals is Array:return
	for row in group_vals.slice(0,4):
		if not row is Dictionary:continue
		var pid:=String(row.get("id",""))
		if pid not in ["host","p1","p2","p3"]:continue
		var p:=_read_pos(row.get("p"))
		if not p.is_finite() or not _finite(row.get("a"),-200000,200000):continue
		seen[pid]=true
		if pid==net.self_id():
			_apply_guest_awards(row.get("awards",[]))
			if _finite(row.get("rc"),0,CELL_ECONOMY.MAX_RESERVE):g.cells.reserve=int(row.rc)
			if _finite(row.get("hp"),0.,260.) and g.has_method("_party_sync_local_vitals"):g._party_sync_local_vitals(float(row.hp),bool(row.get("dn",false)))
		if pid==net.self_id() and awaiting_checkpoint:
			awaiting_checkpoint=false;reconciled=true
			var profile:=_role(str(row.get("role","listener")))
			var restored_class:=String(profile.id)
			if restored_class!=g.selected_class:
				g.selected_class=restored_class
				var restored_gear:=String(profile.gear)
				g.progress["gear"]=GE.starter_kit(restored_gear)
				g._equip(restored_gear,true)
				g._apply_stats()
			g.progress["class"]=restored_class
			g.player.position=p;g.player.yaw=float(row.a)
			g.player.velocity=Vector3.ZERO
			g.player.fast=0.0
			g.player.rotation.y=g.player.yaw
			if _finite(row.get("hp"),0.,260.):
				g.hp=clampf(float(row.hp),0.,float(g._stats().get("max_hp",100.)))
				if g.has_method("_party_sync_local_vitals"):g._party_sync_local_vitals(g.hp,bool(row.get("dn",false)))
		_seat(pid,String(row.get("role","listener")),p,float(row.a))
		if peers.has(pid) and _finite(row.get("sg",0),0.,20000000.):
			var avatar:Node3D=peers[pid]
			var serial:=int(row.get("sg",0))
			var prior:=int(avatar.get_meta("signal_serial",serial))
			if serial>prior:avatar.play_signal()
			avatar.set_meta("signal_serial",serial)
	for id in peers.keys():
		if not seen.has(id):_drop(id)
	if g.has_method("_party_apply_network_rows"):g._party_apply_network_rows(group_vals,data.get("bots",[]))
	if not reconciled and not awaiting_checkpoint and peers.has("host"):
		reconciled=true
		var start:Vector3=peers["host"].target_pos
		g.player.position=Vector3(start.x+1.02,start.y+.1,start.z+1.3)
	var incoming:Variant=data.get("progress")
	if incoming is Dictionary:
		g._apply_cache_radii(incoming.get("cache_radii"))
		if is_instance_valid(g.interiors) and incoming.get("interiors") is Dictionary:
			g.interiors.apply_party_snapshot(incoming.interiors)
			g.progress["indoor_evidence"]=g.interiors.collected.duplicate()
		for rp in ["market","school","pump","tower","records","districts","redesign_story"]:
			if incoming.has(rp):g.progress[rp]=incoming[rp]
		g.active_area=String(data.get("active","")).left(42)
		g.final_wave=clampi(int(data.get("wave",0)),0,3)
		g.final_alive=clampi(int(data.get("interference",0)),0,6)
		g._refresh_marks()
	var visible_mobs:Dictionary={}
	var rows:Variant=data.get("mobs",[])
	if rows is Array:
		for row in rows.slice(0,38):
			if not row is Dictionary or not _finite(row.get("id"),1.,2000000.) or not _finite(row.get("k"),0.,5.):continue
			var p:=_read_pos(row.get("p"))
			if not p.is_finite():continue
			var key:=int(row.id)
			visible_mobs[key]=true
			if not replicas.has(key) or not is_instance_valid(replicas[key]):
				var dummy:Node3D=EE.new()
				g.encounter_root.add_child(dummy)
				dummy.position=p
				dummy.setup(g.player,1,int(row.k))
				dummy.set_physics_process(false)
				dummy.collision_layer=0
				dummy.collision_mask=0
				replicas[key]=dummy
			var e:Node3D=replicas[key]
			e.set_meta("p",p)
			e.set_meta("a",float(row.get("a",0.)))
			e.set_meta("w",clampi(int(row.get("w",0)),0,3))
			if row.get("tc") is Dictionary and e.has_method("apply_tactical_snapshot"):e.apply_tactical_snapshot(row.tc)
			var mark:=_read_pos(row.get("warn"))
			if e.kind==4:
				var beat:=clampi(int(row.get("sb",0)),0,2)
				if beat!=e.sentinel_beat() and beat>0:g.sound.directional("switch" if beat==1 else "cassette",p+Vector3.UP,-13.)
				e.apply_sentinel_beat(beat)
			if e.kind==3:
				var phase:=clampi(int(row.get("bp",1)),1,2)
				var shift:=bool(row.get("bs",false))
				if shift and not e.boss_shift_active():g.sound.directional("boss_breath",p+Vector3.UP,-9.)
				e.apply_boss_phase(phase,shift)
				if mark.is_finite() and not e._marker.visible:
					var sample:Variant=row.get("wh")
					if sample is Array and sample.size()==3:
						g.sound.directional("boss_ring" if int(sample[0])==3 else "boss_rush",p+Vector3.UP,-8.)
			e._marker.visible=mark.is_finite()
			if mark.is_finite():
				var h:Variant=row.get("wh")
				if e.has_method("apply_warning") and h is Array and h.size()==3:
					var extent:=_read_pos(h[2])
					if extent.is_finite():e.apply_warning(clampi(int(h[0]),0,3),mark,float(h[1]),extent)
				else:
					e._marker.global_position=mark
					e._marker.scale=Vector3(1.60,1,1.60)
	for key in replicas.keys():
		if not visible_mobs.has(key):
			if is_instance_valid(replicas[key]):replicas[key].queue_free()
			replicas.erase(key)

func request_use(id:String) -> void:
	if guest():net.send("use",{"id":id,"lang":g.lang})

func nearby_replica(at:Vector3)->bool:
	if not guest():return false
	for enemy in replicas.values():
		if is_instance_valid(enemy) and enemy.global_position.distance_squared_to(at)<676.:
			return true
	return false

func request_pulse(direction:Vector3,id:String) -> void:
	if guest():net.send("fire",{"d":[direction.x,direction.y,direction.z],"g":id})

func target_for(e:Node3D) -> Node3D:
	if not host():return g.player
	var closest:Node3D=null
	var dist:=INF
	if is_instance_valid(g.player) and g.player.active and float(g.hp)>0. and not bool(g.local_downed):
		closest=g.player
		dist=e.position.distance_squared_to(g.player.position)
	for pid in peers:
		var a:Node3D=peers[pid]
		var pose:Dictionary=poses.get(pid,{})
		if is_instance_valid(a) and bool(pose.get("alive",false)) and float(pose.get("hp",100.))>0.:
			var d:=a.position.distance_squared_to(e.position)
			if d<dist:closest=a;dist=d
	for character in g.party_avatars.keys():
		var bot:Node3D=g.party_avatars[character]
		if not is_instance_valid(bot) or not g._party_member_active(str(character)):continue
		var bot_distance:=bot.position.distance_squared_to(e.position)
		if bot_distance<dist:closest=bot;dist=bot_distance
	return closest if is_instance_valid(closest) else g.player

func remote_hurt(e:Node3D, amount:float) -> bool:
	if not host() or not is_instance_valid(e.target):return false
	var id:=String(e.target.get_meta("coop_pid",""))
	if not poses.has(id):return false
	var row:Dictionary=poses[id]
	var cut:=clampf(amount,0.0,50.0)
	row["hp"]=maxf(0.,float(row.get("hp",100.))-cut*(1.-float(_role(str(row.role)).armor)))
	row["alive"]=row.hp>0.
	row["dn"]=row.hp<=0.
	if row.hp<=0.:
		row["alive"]=false
		_close_case(id)
	net.send("hurt",{"damage":cut},id)
	if g.has_method("_party_check_team_failure"): g._party_check_team_failure()
	return true

func reward(at:Vector3, strength:int) -> void:
	if not host():return
	for pid in poses:
		if Vector3(poses[pid].pos).distance_to(at)<32.:
			net.send("notice",{"xp":mini(60,16+strength*4)},pid)

func finish(id:String) -> void:
	if host():net.send("finish",{"ending":id})

func broadcast_party_failure(data:Dictionary={}) -> void:
	if host():net.send("party_fail",data)

func _process(dt:float)->void:
	if not available() or not is_instance_valid(g.player):return
	if state=="starting" and host():
		_transport_status("Room ready")
	if guest():
		send_timer+=dt
		if send_timer>.121 and reconciled:
			var pose_max_hp:float=float(g._stats().get("max_hp",100.0))
			var pose_hp:float=clampf(float(g.hp),0.0,pose_max_hp)
			var pose_down:bool=bool(g.local_downed) or pose_hp<=0.0
			net.send("pose",{"p":_pack_pos(g.player.position),"a":g.player.yaw,"hp":snappedf(pose_hp,.1),"mh":snappedf(pose_max_hp,.1),"dn":pose_down,"ws":last_world,"alive":not pose_down and g.screen!="death"})
			send_timer=0.0
		for e in replicas.values():
			if not is_instance_valid(e):continue
			e.position=e.position.lerp(Vector3(e.get_meta("p",e.position)),minf(1.,dt*15.))
			e.rotation.y=lerp_angle(e.rotation.y,float(e.get_meta("a",0.)),minf(1.,dt*12.))
			e._phase+=dt
			e._mode=int(e.get_meta("w",0))
			e._animate(dt)
	if host():
		world_timer+=dt
		if world_timer>.169 and g.progress.has("market"):
			world_timer=0.0
			_broadcast_world()
