extends Node
## A room's leader owns the investigation and combat clock. Clients keep independent
## first-person movement and render ONLY peers with a pose in this room's real roster.
const OpeningScene = preload("res://src/ch1_opening.gd")
const DEFAULT_BODY = preload("res://assets/models/characters/player.glb")
const SEAT_MODELS := [
	"res://assets/models/characters/player.glb",
	"res://assets/models/characters/party_khim.glb",
	"res://assets/models/characters/party_aom.glb",
	"res://assets/models/characters/party_ek.glb",
]
const SEAT_NAMES := ["Ton", "Khim", "Aom", "Ek"]
const PAGES = ["", "p00", "shutter", "talk", "ask", "ledger", "notice", "crate", "compare", "decide", "tune", "boatman_retry", "boatman_rope", "done"]
const STAGES = ["entry","meet","investigate","compare","decide","listen","rally","fight","rope","done"]
const BEATS = ["package","phone","fon","unsigned","doubt","departure"]
const ACTIONS = ["lift","ask","meet","last_truck","all_safe","no_boats","upper_only","lower_three","cargo_left","received_after"]
var g
var link
var active := false
var leader := false
var self_id := ""
var peers := {}
var targets := {}
var anims := {}
var moving := {}
var last_input := {}
var serial := 0
var seen := -1
var prev_pose := Vector4(INF,INF,INF,INF)
var pose_age := 1.
var since_pose := 0.
var since_state := 0.
var since_send := 1.
var last_sent := {}
var last_page := "p00"
var interact_owner := ""
var applying := false
var gate_opened := false
var latest := {}
var room_origin := Vector3.ZERO

func setup(game):
	g=game
	process_priority=10
	set_process(false)

func start_session(is_host:bool, id:String, client):
	if active and self_id==id and link==client:return
	stop_session()
	link=client;leader=is_host;self_id=id;active=true
	for callback in {"pose_received":_pose,"state_received":_state,"intent_received":_intent,"room_changed":_roster}:
		var c:Callable={"pose_received":_pose,"state_received":_state,"intent_received":_intent,"room_changed":_roster}[callback]
		if not link.is_connected(callback,c):link.connect(callback,c)
	room_origin=g.world.get_spawn()
	var seat:=_seat(id)
	# Preserve host's canonical spawn; separate followers across the covered entrance.
	g.p.global_position=room_origin+Vector3([0.,-.86,.86,0.][clampi(seat,0,3)],0,.65 if seat==3 else 0.)
	if not g.opening:
		g.opening=OpeningScene.new();g.add_child(g.opening);g.opening.setup(g)
	if not leader:_guest_buttons()
	set_process(true)
	_roster()

func stop_session():
	if is_instance_valid(link):
		for pair in [["pose_received",_pose],["state_received",_state],["intent_received",_intent],["room_changed",_roster]]:
			if link.is_connected(pair[0],pair[1]):link.disconnect(pair[0],pair[1])
	for id in peers.keys():_drop_peer(id)
	active=false;link=null;leader=false;self_id="";applying=false
	set_process(false)
	serial=0;seen=-1;prev_pose=Vector4(INF,INF,INF,INF);pose_age=1.;since_pose=.2;since_state=.2;since_send=1.;last_sent={};last_page="p00";latest={};last_input.clear();gate_opened=false;interact_owner=""

func _exit_tree():stop_session()

func _seat(id:String)->int:
	if not is_instance_valid(link):return -1
	var i:=0
	for row in link.players:
		if row is Dictionary and str(row.get("id",""))==id:return i
		i+=1
	return -1

func _roster():
	for id in peers.keys():
		if _seat(id)<0:_drop_peer(id)

func _drop_peer(id:String):
	if is_instance_valid(peers.get(id)):peers[id].queue_free()
	peers.erase(id);targets.erase(id);anims.erase(id);moving.erase(id);last_input.erase(id)

func _number(value)->bool:
	return (value is float or value is int) and is_finite(float(value))
func _pose(id:String,d:Dictionary):
	if not active or id==self_id or _seat(id)<0:return
	for k in ["x","y","z","yaw"]:
		if not _number(d.get(k)):return
	var pos:=Vector3(float(d.x),float(d.y),float(d.z))
	if absf(pos.x)>100 or absf(pos.z)>100 or pos.y< -6 or pos.y>18:return
	var yaw:=wrapf(float(d.yaw),-PI,PI)
	if not peers.has(id):
		var seat_i := clampi(_seat(id), 0, SEAT_MODELS.size() - 1)
		var carrier:=Node3D.new()
		carrier.name="RoomCompanion"+str(seat_i)
		g.world.add_child(carrier)
		var model_path: String = str(SEAT_MODELS[seat_i])
		var model: Node3D = (load(model_path) as PackedScene).instantiate() if ResourceLoader.exists(model_path) else DEFAULT_BODY.instantiate()
		carrier.add_child(model)
		var lbl := Label3D.new()
		lbl.name = "PeerLabel"
		var p_name: String = str(SEAT_NAMES[seat_i])
		if is_instance_valid(link) and seat_i < link.players.size() and link.players[seat_i] is Dictionary:
			var rn := str(link.players[seat_i].get("name", ""))
			if rn != "": p_name = rn
		lbl.text = p_name
		lbl.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
		lbl.position = Vector3(0.0, 2.02, 0.0)
		lbl.font_size = 34
		lbl.pixel_size = 0.0045
		lbl.modulate = Color("#f5ecd4")
		lbl.outline_modulate = Color("#0e1819")
		lbl.outline_size = 8
		carrier.add_child(lbl)
		var torch := SpotLight3D.new()
		torch.name = "PeerFlashlight"
		torch.position = Vector3(0.0, 1.46, -0.22)
		torch.light_color = Color("#ffe8bf")
		torch.light_energy = 1.1
		torch.spot_range = 9.0
		torch.spot_angle = 42.0
		torch.shadow_enabled = false
		carrier.add_child(torch)
		peers[id]=carrier
		carrier.global_position=pos;carrier.rotation.y=yaw
		var tracks:=model.find_children("*","AnimationPlayer",true,false)
		if not tracks.is_empty():
			anims[id]=tracks[0];_animate(id,false)
	targets[id]={"pos":pos,"yaw":yaw}

func _animate(id:String,walk:bool):
	if moving.has(id) and moving[id]==walk:return
	moving[id]=walk
	var ap:AnimationPlayer=anims.get(id)
	if not ap:return
	var name_token:="walk" if walk else "idle"
	for track in ap.get_animation_list():
		if name_token in str(track).to_lower():
			var clip=ap.get_animation(track)
			if clip.loop_mode!=Animation.LOOP_LINEAR:clip.loop_mode=Animation.LOOP_LINEAR
			ap.play(track,.14);break

func block_local_action()->bool:
	return active and not leader and not applying

func intercept_interact()->bool:
	if not block_local_action():
		if active and not applying:interact_owner=""
		return false
	if not g.ui.modal:
		var target:String=g.nearest_to_player()
		if target!="":link.send_intent("inspect",{"target":target})
	return true

func intercept_act(code:String)->bool:
	if not block_local_action():return false
	# Story decisions (including P00, trust, rope and ending) belong to the host.
	# A guest who physically opened an exhibit CAN complete its own interaction.
	if code in ACTIONS and g.allowed_choices.has(code):link.send_intent("use",{"choice":code,"page":g.page})
	return true

func intercept_combat(action:String)->bool:
	if not block_local_action():return false
	if action=="bell" and g.inv.stage=="fight" and g.can_reach_post():link.send_intent("bell",{})
	return true

func _within_reach(id:String,k:String)->bool:
	if not targets.has(id) or not g.marks.has(k) or not k in g.targets():return false
	var pos:Vector3=targets[id].pos
	var special:bool=k in ["ledger","mali"]
	var focus:Node3D=g.shop_marks.get(k+"_sight",g.marks[k])
	var anchor:Node3D=g.shop_marks.get(k+"_approach",g.marks[k])
	var delta:=anchor.global_position-pos
	if Vector2(delta.x,delta.z).length()>(1.65 if special else 3.65) or absf(delta.y)>(.58 if special else 3.4):return false
	if special and not g.world.can_use_shop_counter(pos):return false
	var eye:=pos+Vector3.UP*1.56
	var aim:Vector3=g.latch_focus() if k=="barrier" else focus.global_position
	var ray:=PhysicsRayQueryParameters3D.create(eye,aim,1,[g.p.get_rid()])
	return g.get_world_3d().direct_space_state.intersect_ray(ray).is_empty()

func _intent(id:String,action:String,data:Dictionary):
	if not active or not leader or id==self_id or _seat(id)<0:return
	var now:=Time.get_ticks_msec()
	# A fast click on the freshly opened guest panel is a NEW action, not an
	# accidental repeat of the immediately preceding inspect request.
	var signature:String=action+":"+g.page+":"+str(data.get("choice",data.get("target","")))
	var prior:Dictionary=last_input.get(id,{})
	if prior.get("key","")==signature and now-int(prior.get("at",-1000))<110:return
	last_input[id]={"key":signature,"at":now}
	if action=="inspect" and g.page=="":
		var k:=str(data.get("target",""))
		if not _within_reach(id,k):return
		var panel:String={"barrier":"shutter","ledger":"ledger","notice":"notice","crate":"crate","ghost":"tune"}.get(k,"")
		if k=="mali":panel={"meet":"talk","compare":"compare","decide":"decide"}.get(g.inv.stage,"")
		if panel!="":
			interact_owner=id;g.sheet(panel)
	elif action=="use" and id==interact_owner and g.page==str(data.get("page","")):
		var choice:=str(data.get("choice",""))
		if choice in ACTIONS and g.allowed_choices.has(choice):
			g.act(choice)
			if g.page=="":interact_owner=""
	elif action=="bell" and g.inv.stage=="fight" and not g.ui.modal and targets.has(id):
		var feet:Vector3=targets[id].pos
		var at:Vector3=g.boatman_view.to_local(feet)
		if not g.boatman.near_bell(at):return
		var post:Vector3=g.boatman_view.to_global(g.boatman.POST+Vector3(-.32,1.50,.02))
		var ray:=PhysicsRayQueryParameters3D.create(feet+Vector3.UP*1.56,post,1,[g.p.get_rid()])
		if g.get_world_3d().direct_space_state.intersect_ray(ray).is_empty() and g.boatman.ring(at):
			if g.knock_audio:g.boatman_view.bell_strike.play()
			g.combat_hud()
	elif action=="dazzle" and not g.ui.modal and g.has_method("try_flashlight_dazzle"):
		g.try_flashlight_dazzle()
	elif action=="flare" and not g.ui.modal and g.has_method("try_fire_flare"):
		g.try_fire_flare()
	elif action=="melee" and not g.ui.modal and g.has_method("try_melee_swing"):
		g.try_melee_swing(bool(data.get("heavy", false)))
	elif action=="open_world" and not g.ui.modal and g.get("open_world")!=null:
		var ow_t:=str(data.get("target",""))
		if ow_t.begins_with("stash_") or ow_t.begins_with("lore_") or ow_t.begins_with("supply_") or ow_t.begins_with("lamp_gen_") or ow_t.begins_with("totem_") or ow_t=="watchtower_lamp":
			g.open_world.try_interact(ow_t)

func _process(dt:float):
	if not active or not is_instance_valid(link):return
	for id in peers:
		var body:Node3D=peers[id]
		var pose:Dictionary=targets[id]
		var dist:=body.global_position.distance_to(pose.pos)
		if dist>4.:body.global_position=pose.pos
		else:body.global_position=body.global_position.lerp(pose.pos,1.-exp(-17.*dt))
		body.rotation.y=lerp_angle(body.rotation.y,pose.yaw,1.-exp(-18.*dt))
		body.visible=g.page!="p00" and body.global_position.distance_squared_to(g.p.global_position)>.16
		_animate(id,dist>.075)
	since_pose+=dt;pose_age+=dt;since_state+=dt;since_send+=dt
	if since_pose>=.10:
		since_pose=0.
		var pos:Vector3=g.p.global_position
		var fresh:=Vector4(snappedf(pos.x,.002),snappedf(pos.y,.002),snappedf(pos.z,.002),snappedf(g.p.yaw,.003))
		if fresh!=prev_pose or pose_age>=.8:
			prev_pose=fresh;pose_age=0.;link.send_pose(fresh.x,fresh.y,fresh.z,fresh.w)
	if leader and since_state>=.12:
		since_state=0.
		var snap:=_snapshot()
		if snap!=last_sent or since_send>=.8:
			last_sent=snap.duplicate(true);serial+=1;since_send=0.
			snap["seq"]=serial;link.send_state(snap)
	if not leader and g.opening and g.page=="p00":_guest_buttons()
	if not leader and g.inv.stage=="fight" and not g.ui.modal:
		var ready:bool=g.boatman.phase=="recovery" and g.boatman.near_bell(g.boatman_view.to_local(g.p.global_position))
		g.ui.quest.text=g.t("ช่วยขิมที่เสาระฆัง","Support Khim at the bell post")+"    %d / 2"%g.boatman.interrupts
		g.ui.prompt.visible=ready
		if ready:g.ui.prompt.text=g.t("ให้ขิมตีระฆัง","Call Khim’s bell")+("" if DisplayServer.is_touchscreen_available() else "   [F]")


func _snapshot()->Dictionary:
	var page:String=g.page
	if page in PAGES:last_page=page
	var a=g.inv;var b=g.boatman
	return {"v":1,"stage":a.stage,"page":last_page,"beat":str(g.opening.beat) if g.opening else "", "facts":a.facts.duplicate(),"trust":a.trust,"choice":a.choice,"pulse":a.pulse_index,"attempts":a.attempts,"result":a.result,"rope":a.rope_choice,"damage":a.anchor_damage,"phase":b.phase,"clock":snappedf(b.clock,.08) if a.stage=="fight" else 0.,"rings":b.interrupts,"braced":b.braced,"owner":interact_owner}

func _guest_buttons():
	var ours:bool=str(latest.get("owner",""))==self_id
	var can_choose:=false
	for btn in g.ui.buttons.get_children():
		if btn is Button:
			var code:=str(btn.get_meta("choice",""))
			btn.disabled=not (ours and code in ACTIONS)
			if btn.disabled:btn.tooltip_text=g.t("หัวหน้าห้องเป็นผู้เลือก","The room leader chooses")
			else:can_choose=true
	if not can_choose:
		g.ui.decision_label.text=g.t("รอหัวหน้าห้องเลือก","Waiting for the room leader")
		g.ui.decision_label.show()


func _state(s:Dictionary):
	if not active or leader or not _number(s.get("seq")) or int(s.seq)<=seen or s.get("v")!=1:return
	var stage:=str(s.get("stage","")); var panel:=str(s.get("page",""))
	if stage not in STAGES or panel not in PAGES:return
	var beat:=str(s.get("beat",""))
	if panel=="p00" and beat not in BEATS:return
	for k in ["trust","pulse","attempts","damage","rings","clock"]:
		if not _number(s.get(k)):return
	if not s.get("facts") is Dictionary:return
	var a=g.inv;var b=g.boatman
	var old_pulse:int=a.pulse_index;var old_attempts:int=a.attempts
	var old_stage:String=a.stage;var old_rings:int=b.interrupts
	seen=int(s.seq);latest=s.duplicate(true);applying=true
	a.stage=stage;a.facts.clear()
	for k in a.CORRECT:
		if s.facts.get(k)==a.CORRECT[k]:a.facts[k]=a.CORRECT[k]
	a.trust=clampi(int(s.trust),0,1);a.pulse_index=clampi(int(s.pulse),0,3);a.anchor_damage=clampi(int(s.damage),0,1);a.attempts=clampi(int(s.attempts),0,99999)
	var chosen:=str(s.get("choice",""));a.choice=chosen if chosen in ["copy","publish"] else ""
	var rope:=str(s.get("rope",""));a.rope_choice=rope if rope in ["copy_rope","take_rope"] else ""
	var outcome:=str(s.get("result",""));a.result=outcome if outcome in ["witness","broadcast"] else ""
	var phase:=str(s.get("phase","idle"));b.phase=phase if phase in ["idle","approach","warning","sweep","recovery","stagger","failed","cleared"] else "idle"
	b.clock=clampf(float(s.clock),0.,4.);b.interrupts=clampi(int(s.rings),0,2);b.braced=s.get("braced",false)==true
	if b.interrupts>old_rings and g.knock_audio:g.boatman_view.bell_strike.play()
	if panel=="p00":
		if not g.opening:g.opening=OpeningScene.new();g.add_child(g.opening);g.opening.setup(g)
		if g.opening.beat!=beat or g.page!="p00":
			g.opening.beat=beat
			if beat=="unsigned":g.opening.reset_clue()
			g.opening.show_beat()
			if beat=="departure":g.opening.room.get_node("Recorder").hide()
	else:
		if g.opening:g.opening.finish();g.opening=null
		if stage!="entry" and not gate_opened:
			gate_opened=true;g.world.open_shutter()
		if panel!=g.page or (panel=="tune" and old_pulse!=a.pulse_index) or (panel!="" and old_attempts!=a.attempts):
			if panel=="":g.reopen_world()
			else:g.sheet(panel)
		if stage=="fight":
			g.boatman_view.show();g.boatman_view.present(b.phase,b.progress())
		elif old_stage in ["fight","rope"] or stage=="rope":g.boatman_view.present_fixture(a.rope_choice!="take_rope")
		if old_stage=="listen" and stage=="rally" and g.actors.has("party_khim"):
			var khim:Node3D=g.actors.party_khim
			khim.global_position=g.boatman_view.to_global(Vector3(1.49,.03,2.40))
			var bell:Vector3=g.boatman_view.to_global(b.POST+Vector3(-.32,0,.02))
			khim.look_at(Vector3(bell.x,khim.global_position.y,bell.z),Vector3.UP)
		if not g.ui.modal and stage!="fight":g.update_objective()
	if panel!="":_guest_buttons()
	applying=false
