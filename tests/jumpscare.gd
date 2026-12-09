extends SceneTree
## Standalone contract tests for the authored jumpscare scheduler/presenter.
const JUMPSCARE := preload("res://src/systems/jumpscare.gd")

var checks := 0
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func ck(condition: bool, label: String) -> void:
	checks+=1
	if not condition:
		failures+=1
		printerr("FAIL: "+label)

func list_has(items: Array, token: String) -> bool:
	for item: Variant in items:
		if str(item).contains(token): return true
	return false

func verdict_has(verdict: Dictionary, token: String) -> bool:
	return list_has(verdict.get("errors",[]),token)

func beat(scare_id: String) -> Dictionary:
	for row: Dictionary in JUMPSCARE.authored_scares():
		if String(row.get("id",""))==scare_id: return row
	return {}

func forward_to(from_position: Vector3, target: Vector3) -> Vector3:
	return (target-(from_position+Vector3.UP*1.55)).normalized()

func context_for(scare_id: String, overrides: Dictionary={}) -> Dictionary:
	var row := beat(scare_id)
	var position: Vector3 = row.get("location",Vector3.ZERO)
	var focus: Vector3 = row.get("focus",Vector3.ZERO)
	var flags: Dictionary = {}
	var required: Dictionary = row.get("required_flags",{})
	for key: Variant in required.keys():
		flags[String(key)]=required[key]
	var context := {
		"player_position":position,
		"player_forward":forward_to(position,focus),
		"region":String(Array(row.get("regions",[]))[0]),
		"story_flags":flags,
		"line_of_sight":true,
		"reduced_motion":false,
		"role":"solo"
	}
	context.merge(overrides,true)
	return context

func assetish(key: String) -> bool:
	var lower := key.to_lower()
	return lower.begins_with("res://") or lower.begins_with("user://") or lower.ends_with(".ogg") or lower.ends_with(".wav") or lower.ends_with(".mp3")

func event_footprint(events: Array) -> Array:
	var out: Array = []
	for event: Dictionary in events:
		var label := str(event.get("key",event.get("actor","")))
		out.append([
			snappedf(float(event.get("t",-1.0)),0.0001),
			str(event.get("type","")),
			label,
			str(event.get("pose","")),
			bool(event.get("visible",false)),
			int(event.get("scare_intensity",0)),
			bool(event.get("reduced_motion",false))
		])
	return out

func capture_run(scare_id: String, reduced: bool, steps: Array, intensity_limit: int=3) -> Dictionary:
	var director: Node = JUMPSCARE.new()
	director.set_intensity_limit(intensity_limit)
	var events: Array = []
	var phases: Array = []
	var finishes: Array = []
	var cues: Array = []
	var actors: Array = []
	var cameras: Array = []
	director.scare_event.connect(func(event: Dictionary): events.append(event.duplicate(true)))
	director.scare_phase_changed.connect(func(_id: String, phase: String): phases.append(phase))
	director.scare_finished.connect(func(_id: String, reason: String): finishes.append([_id,reason]))
	director.cue_requested.connect(func(_id: String, key: String, position: Vector3, intensity: int): cues.append([key,position,intensity]))
	director.actor_visibility_requested.connect(func(actor: String, visible: bool, _id: String, pose: String): actors.append([actor,visible,pose]))
	director.camera_impulse_requested.connect(func(strength: float, duration: float, _id: String): cameras.append([strength,duration,_id]))
	var verdict: Dictionary = director.try_trigger(scare_id,context_for(scare_id,{"reduced_motion":reduced}))
	for step_value: Variant in steps:
		director.step(float(step_value),{})
	var result := {
		"started":verdict,
		"events":events,
		"phases":phases,
		"finishes":finishes,
		"cues":cues,
		"actors":actors,
		"cameras":cameras,
		"active_empty":director.active.is_empty()
	}
	director.free()
	return result

func check_authored_schema() -> void:
	var validation := JUMPSCARE.validate_authored()
	ck(validation.is_empty(),"all authored scare definitions validate: "+str(validation))
	var ids := JUMPSCARE.authored_ids()
	ck(ids.size()>=5,"at least five authored scare beats exist")
	for required_id: String in ["water_hand_bridge","market_rice_storehouse","hidden_room_bound_victim","radio_mimic_tower","finale_water_entity"]:
		ck(ids.has(required_id),"authored beat exists: "+required_id)
	var intensities: Dictionary = {}
	for row: Dictionary in JUMPSCARE.authored_scares():
		var scare_id := String(row.get("id",""))
		intensities[int(row.get("intensity",0))]=true
		ck(float(row.get("reveal_time",0.0))-float(row.get("telegraph_time",0.0))>=JUMPSCARE.MIN_TELEGRAPH_LEAD,scare_id+" has a readable telegraph lead")
		ck(float(row.get("duration",0.0))-float(row.get("recover_time",0.0))>=JUMPSCARE.MIN_RECOVERY,scare_id+" has a recovery tail")
		ck(not Array(row.get("reduced_timeline",[])).is_empty(),scare_id+" authors a reduced-motion/photosensitivity-safe timeline")
		ck(float(row.get("trigger_radius",0.0))>0.0 and float(row.get("max_target_distance",0.0))>0.0,scare_id+" has explicit range gates")
		ck(bool(row.get("requires_los",false)) and bool(row.get("requires_facing",false)),scare_id+" requires LOS and facing validation")
		var saw_soft := false
		var saw_caption := false
		for timeline_name: String in ["timeline","reduced_timeline"]:
			for event: Dictionary in row.get(timeline_name,[]):
				var type := str(event.get("type",""))
				ck(not ["damage","gore","flash","strobe"].has(type),scare_id+" contains no harm/gore/flash event type")
				if type=="cue":
					var key := str(event.get("key",""))
					ck(not assetish(key),scare_id+" uses cue key not embedded asset: "+key)
					if key.ends_with("_soft"): saw_soft=true
				if type=="caption": saw_caption=true
		ck(saw_soft,scare_id+" reduced variant uses softened cue keys")
		ck(saw_caption,scare_id+" gives a recovery/readability caption hook")
	ck(intensities.has(1) and intensities.has(2) and intensities.has(3),"authored beats cover low, medium and high intensity levels")
	var water_row := beat("water_hand_bridge")
	var water_laps := 0
	var cloth_before_hand := false
	for event: Dictionary in water_row.get("timeline",[]):
		if str(event.get("key",""))=="scare_water_hand_waterlap" and float(event.get("t",99.0))<0.55: water_laps+=1
		if str(event.get("key",""))=="scare_water_hand_cloth_drip" and float(event.get("t",99.0))<0.55: cloth_before_hand=true
	ck(water_laps==3 and cloth_before_hand,"water bridge beat follows the canon three-slap cloth-drip telegraph")
	var radio_keys := ""
	for event: Dictionary in beat("radio_mimic_tower").get("timeline",[]):
		radio_keys+=str(event.get("key",""))+" "
	ck(radio_keys.contains("kla"),"radio mimic beat uses the canon Kla-voice cue")

	var short := beat("water_hand_bridge").duplicate(true)
	short["reveal_time"]=float(short.get("telegraph_time",0.0))+0.10
	ck(list_has(JUMPSCARE.validate_definition(short),"unfair:short-telegraph"),"validator rejects an un telegraphed pop-in")

	var embedded := beat("water_hand_bridge").duplicate(true)
	var embedded_timeline: Array = embedded.get("timeline",[])
	Dictionary(embedded_timeline[0])["key"]="res://audio/embedded_scare.ogg"
	ck(list_has(JUMPSCARE.validate_definition(embedded),"bad-audio-key"),"validator rejects embedded audio asset paths as cue keys")

	var harmful := beat("water_hand_bridge").duplicate(true)
	var harmful_timeline: Array = harmful.get("timeline",[])
	harmful_timeline.append({"t":1.0,"type":"damage","amount":10})
	ck(list_has(JUMPSCARE.validate_definition(harmful),"bad-type"),"validator rejects damage events")
	var flashing := beat("water_hand_bridge").duplicate(true)
	var flashing_timeline: Array = flashing.get("timeline",[])
	flashing_timeline.append({"t":1.0,"type":"flash","intensity":1.0})
	ck(list_has(JUMPSCARE.validate_definition(flashing),"bad-type"),"validator rejects full-screen flash/strobe event types")
	var strobing := beat("water_hand_bridge").duplicate(true)
	var strobing_timeline: Array = strobing.get("timeline",[])
	for event_value: Variant in strobing_timeline:
		var event: Dictionary = event_value
		if str(event.get("type",""))=="light":
			event["pulses"]=5
			event["hz"]=8.0
			break
	var strobe_errors := JUMPSCARE.validate_definition(strobing)
	ck(list_has(strobe_errors,"unsafe-light-pulses") and list_has(strobe_errors,"unsafe-light-frequency"),"validator rejects rapid light pulsing as a photosensitivity hazard")

	var inaccessible := beat("water_hand_bridge").duplicate(true)
	inaccessible["reduced_timeline"]=[]
	ck(list_has(JUMPSCARE.validate_definition(inaccessible),"missing:reduced-motion-alternative"),"validator requires a reduced-motion alternative when camera motion exists")

	var bad_level := beat("water_hand_bridge").duplicate(true)
	bad_level["intensity"]=7
	ck(list_has(JUMPSCARE.validate_definition(bad_level),"bad:intensity"),"validator rejects out-of-range intensity")

func check_trigger_gates() -> void:
	var director: Node = JUMPSCARE.new()
	for scare_id: String in JUMPSCARE.authored_ids():
		var verdict: Dictionary = director.validate_trigger(scare_id,context_for(scare_id))
		ck(bool(verdict.get("ok",false)),"valid authored context passes for "+scare_id+": "+str(verdict))

	var water := "water_hand_bridge"
	var row := beat(water)
	var location: Vector3 = row.get("location")
	var far := context_for(water,{"player_position":location+Vector3(float(row.get("trigger_radius",1.0))+0.5,0.0,0.0)})
	ck(verdict_has(director.validate_trigger(water,far),"out-of-range"),"horizontal range gate rejects a player outside the trigger")
	var high := context_for(water,{"player_position":location+Vector3(0.0,float(row.get("vertical_range",1.0))+0.5,0.0)})
	ck(verdict_has(director.validate_trigger(water,high),"out-of-vertical-range"),"vertical range gate rejects a player outside the scare volume")
	var forward: Vector3 = context_for(water).get("player_forward")
	var away := context_for(water,{"player_forward":-forward})
	ck(verdict_has(director.validate_trigger(water,away),"not-facing"),"facing gate rejects looking away from the authored focus")
	var blocked := context_for(water,{"line_of_sight":false})
	ck(verdict_has(director.validate_trigger(water,blocked),"los-blocked"),"line-of-sight gate rejects occlusion")
	var wrong_region := context_for(water,{"region":"tower"})
	ck(verdict_has(director.validate_trigger(water,wrong_region),"wrong-region"),"region gate rejects the wrong district")
	var dead := context_for(water,{"dead":true})
	ck(verdict_has(director.validate_trigger(water,dead),"player-unavailable"),"dead/down players cannot be jump scared")
	var guest_context := context_for(water,{"role":"guest"})
	ck(verdict_has(director.validate_trigger(water,guest_context),"guest-not-authoritative"),"guests cannot locally authorize a scare")

	var missing_story := context_for("market_rice_storehouse",{"story_flags":{}})
	ck(verdict_has(director.validate_trigger("market_rice_storehouse",missing_story),"missing-story-flag:rice_storehouse_open"),"required story flag gate is enforced")
	var forbidden_flags := {"finale_ready":true,"ending_started":true}
	var forbidden := context_for("finale_water_entity",{"story_flags":forbidden_flags})
	ck(verdict_has(director.validate_trigger("finale_water_entity",forbidden),"forbidden-story-flag:ending_started"),"forbidden story flag gate is enforced")

	var unverified := context_for(water)
	unverified.erase("line_of_sight")
	ck(verdict_has(director.validate_trigger(water,unverified),"los-blocked"),"missing LOS evidence is conservative and blocked")
	unverified["los"]={water:true}
	ck(bool(director.validate_trigger(water,unverified).get("ok",false)),"per-scare LOS evidence map can clear the gate")
	unverified.erase("los")
	director.line_of_sight_solver=func(_definition: Dictionary,_context: Dictionary): return false
	ck(verdict_has(director.validate_trigger(water,unverified),"los-blocked"),"LOS solver can reject occlusion")
	director.line_of_sight_solver=func(_definition: Dictionary,_context: Dictionary): return true
	ck(bool(director.validate_trigger(water,unverified).get("ok",false)),"LOS solver hook can approve a clear physical sightline")

	ck(director.disarm(water),"disarm accepts a known scare")
	ck(verdict_has(director.validate_trigger(water,unverified),"disarmed"),"disarmed scare cannot trigger")
	ck(director.arm(water),"arm accepts a known scare")
	ck(bool(director.validate_trigger(water,unverified).get("ok",false)),"armed lifecycle state allows validation again")
	director.free()

	# Custom definitions use the same validator and may reserve a setup/misdirection
	# beat before the explicit telegraph window opens.
	var custom := beat(water).duplicate(true)
	custom["id"]="test_setup_scare"
	custom["location"]=Vector3.ZERO
	custom["focus"]=Vector3(0.0,1.0,-2.0)
	custom["regions"]=["test_region"]
	custom["telegraph_time"]=0.50
	custom["reveal_time"]=0.95
	custom["recover_time"]=1.65
	custom["duration"]=2.35
	var custom_timeline: Array = custom.get("timeline",[])
	custom_timeline.insert(5,{"t":0.55,"type":"cue","key":"test_setup_telegraph","at":"focus","db":-18.0})
	custom_timeline.append({"t":1.30,"type":"cue","key":"test_player_anchor","at":"player","db":-18.0})
	custom_timeline.sort_custom(func(a: Dictionary,b: Dictionary): return float(a.get("t",0.0))<float(b.get("t",0.0)))
	var custom_reduced: Array = custom.get("reduced_timeline",[])
	custom_reduced.insert(5,{"t":0.55,"type":"cue","key":"test_setup_telegraph_soft","at":"focus","db":-22.0})
	custom_reduced.append({"t":1.30,"type":"cue","key":"test_player_anchor_soft","at":"player","db":-22.0})
	custom_reduced.sort_custom(func(a: Dictionary,b: Dictionary): return float(a.get("t",0.0))<float(b.get("t",0.0)))
	var custom_director: Node = JUMPSCARE.new()
	var custom_events: Array = []
	custom_director.scare_event.connect(func(event: Dictionary): custom_events.append(event.duplicate(true)))
	var custom_errors: Array[String] = custom_director.add_definition(custom)
	ck(custom_errors.is_empty(),"validator accepts a custom setup/telegraph definition")
	var custom_context := context_for(water,{"player_position":Vector3.ZERO,"player_forward":forward_to(Vector3.ZERO,Vector3(0.0,1.0,-2.0)),"region":"test_region"})
	ck(bool(custom_director.try_trigger("test_setup_scare",custom_context).get("started",false)),"custom setup scare starts")
	ck(str(custom_director.active.get("phase",""))=="setup","nonzero telegraph_time creates an initial setup state")
	custom_director.step(0.50,{})
	ck(str(custom_director.active.get("phase",""))=="telegraph","setup transitions into telegraph at the authored time")
	custom_director.step(0.44,{})
	ck(str(custom_director.active.get("phase",""))=="telegraph","telegraph holds before the reveal threshold")
	custom_director.step(0.01,{})
	ck(str(custom_director.active.get("phase",""))=="reveal","telegraph transitions into reveal deterministically")
	custom_director.step(0.35,{"player_position":Vector3(2.0,0.0,0.0)})
	var player_anchor_ok := false
	for event: Dictionary in custom_events:
		if str(event.get("key",""))=="test_player_anchor":
			var event_position: Vector3 = event.get("position",Vector3.ZERO)
			player_anchor_ok=event_position.distance_to(Vector3(2.0,0.0,0.0))<0.001
	ck(player_anchor_ok,"player-anchored events follow the latest authoritative step context")
	custom_director.cancel_active("custom-test")
	custom_director.free()

	var scan_director: Node = JUMPSCARE.new()
	var scan_result: Dictionary = scan_director.step(1.0/60.0,context_for(water))
	ck(String(scan_result.get("started",""))==water,"step scans authored definitions and starts the first eligible scare")
	ck(String(scan_director.active.get("id",""))==water,"step scanner leaves the started scare active for deterministic advancement")
	scan_director.cancel_active("scan-test")
	scan_director.free()

func check_once_only_save_roundtrip() -> void:
	var scare_id := "water_hand_bridge"
	var first: Node = JUMPSCARE.new()
	var verdict: Dictionary = first.try_trigger(scare_id,context_for(scare_id))
	ck(bool(verdict.get("started",false)),"once-only scare starts when valid")
	ck(first.fired_ids().has(scare_id),"fired ID is recorded at trigger time")
	ck(first.disarm("market_rice_storehouse"),"armed lifecycle state can be changed before saving")
	var encoded := JSON.stringify(first.serialize_state())
	var decoded: Variant = JSON.parse_string(encoded)
	var restored: Node = JUMPSCARE.new()
	ck(restored.restore_state(decoded),"fired ID state survives a JSON save roundtrip")
	ck(restored.fired_ids().has(scare_id),"restored state exposes the fired ID")
	ck(not restored.is_armed("market_rice_storehouse"),"restored state preserves explicit disarm lifecycle")
	ck(verdict_has(restored.validate_trigger(scare_id,context_for(scare_id)),"already-fired"),"restored once-only scare cannot trigger again")
	ck(restored.active.is_empty(),"save/restore never resurrects an in-progress presentation")
	first.free()
	restored.free()

func check_cooldowns() -> void:
	var scare_id := "radio_mimic_tower"
	var director: Node = JUMPSCARE.new()
	var verdict: Dictionary = director.try_trigger(scare_id,context_for(scare_id))
	ck(bool(verdict.get("started",false)),"repeatable radio mimic scare starts once valid")
	ck(director.cancel_active("cooldown-test"),"test can end presentation without clearing cooldown")
	ck(verdict_has(director.validate_trigger(scare_id,context_for(scare_id)),"cooling-down"),"repeatable scare is gated by its cooldown")
	director.advance_time(10.0)
	var saved: Dictionary = JSON.parse_string(JSON.stringify(director.serialize_state()))
	ck(absf(float(saved.get("cooldowns",{}).get(scare_id,0.0))-28.0)<0.02,"serialized cooldown stores remaining seconds")
	var restored: Node = JUMPSCARE.new()
	ck(restored.restore_state(saved),"cooldown state restores")
	ck(verdict_has(restored.validate_trigger(scare_id,context_for(scare_id)),"cooling-down"),"restored cooldown still gates the scare")
	restored.advance_time(27.8)
	ck(verdict_has(restored.validate_trigger(scare_id,context_for(scare_id)),"cooling-down"),"cooldown remains active just before expiry")
	restored.advance_time(0.3)
	ck(bool(restored.validate_trigger(scare_id,context_for(scare_id)).get("ok",false)),"cooldown expires deterministically on the director clock")
	ck(bool(restored.try_trigger(scare_id,context_for(scare_id)).get("started",false)),"repeatable scare can intentionally fire again after cooldown")
	director.free()
	restored.free()

func check_deterministic_timeline() -> void:
	var scare_id := "water_hand_bridge"
	var burst := capture_run(scare_id,false,[2.40])
	var steps: Array = []
	for i: int in 24: steps.append(0.10)
	var stepped := capture_run(scare_id,false,steps)
	ck(bool(burst.get("started",{}).get("started",false)) and bool(stepped.get("started",{}).get("started",false)),"both deterministic timeline fixtures start")
	ck(event_footprint(burst.get("events",[]))==event_footprint(stepped.get("events",[])),"one catch-up step and 24 fixed steps emit identical event sequences")
	ck(burst.get("phases",[])==stepped.get("phases",[]),"catch-up and fixed steps emit identical phase sequences")
	ck(burst.get("phases",[])==["telegraph","reveal","recovery","finished"],"presentation states progress telegraph -> reveal -> recovery -> finished")
	ck(burst.get("finishes",[])==[[scare_id,"completed"]],"timeline completes exactly once")
	ck(bool(burst.get("active_empty",false)) and bool(stepped.get("active_empty",false)),"completed timeline leaves no active scare")
	var last_time := -0.001
	var ordered := true
	for event: Dictionary in burst.get("events",[]):
		var event_time := float(event.get("t",-1.0))
		if event_time<last_time: ordered=false
		last_time=maxf(last_time,event_time)
	ck(ordered,"timeline event times are emitted in nondecreasing deterministic order")
	var cue_count := 0
	var camera_count := 0
	var actor_show_count := 0
	for event: Dictionary in burst.get("events",[]):
		if str(event.get("type",""))=="cue": cue_count+=1
		if str(event.get("type",""))=="camera": camera_count+=1
		if str(event.get("type",""))=="actor" and bool(event.get("visible",false)): actor_show_count+=1
	ck(cue_count>=2 and camera_count==1 and actor_show_count>=2,"normal timeline includes telegraph/reveal cues, one bounded impulse, and actor hooks")

func check_reduced_motion_and_intensity() -> void:
	var scare_id := "water_hand_bridge"
	var normal := capture_run(scare_id,false,[2.40])
	var reduced := capture_run(scare_id,true,[2.40])
	ck(Array(normal.get("cameras",[])).size()==1,"normal presentation emits one camera impulse hook")
	ck(Array(reduced.get("cameras",[])).is_empty(),"reduced-motion presentation emits no camera impulse")
	var saw_camera_event := false
	var saw_static_actor := false
	var max_light := 0.0
	for event: Dictionary in reduced.get("events",[]):
		if str(event.get("type",""))=="camera": saw_camera_event=true
		if str(event.get("type",""))=="actor" and str(event.get("pose","")).ends_with("_static"): saw_static_actor=true
		if str(event.get("type",""))=="light": max_light=maxf(max_light,float(event.get("intensity",0.0)))
		ck(bool(event.get("reduced_motion",false)),"reduced timeline event carries reduced-motion metadata")
	ck(not saw_camera_event,"reduced timeline contains no camera event")
	ck(saw_static_actor,"reduced timeline uses static actor poses")
	ck(max_light<=0.24,"reduced timeline keeps light intensity photosensitivity-safe")
	ck(Array(reduced.get("actors",[])).size()>=3,"reduced presentation still uses actor show/hide hooks")
	ck(Array(reduced.get("cues",[])).size()>=2,"reduced presentation still emits readable audio cue keys")

	var finale_high := capture_run("finale_water_entity",false,[3.30],3)
	var finale_low := capture_run("finale_water_entity",false,[3.30],1)
	var high_cameras: Array = finale_high.get("cameras",[])
	var low_cameras: Array = finale_low.get("cameras",[])
	ck(high_cameras.size()==1 and low_cameras.size()==1,"intensity fixtures both emit their camera hook")
	if high_cameras.size()==1 and low_cameras.size()==1:
		ck(float(high_cameras[0][0])>float(low_cameras[0][0]),"intensity limit scales camera impulse down without changing timing")
		ck(is_equal_approx(float(high_cameras[0][1]),float(low_cameras[0][1])),"intensity scaling does not alter deterministic impulse duration")

func check_network_authority() -> void:
	var scare_id := "radio_mimic_tower"
	var host: Node = JUMPSCARE.new()
	host.set_authority_role("host")
	host.set_intensity_limit(1)
	var guest: Node = JUMPSCARE.new()
	guest.set_authority_role("guest")
	var host_context := context_for(scare_id)
	var invalid_sender: Dictionary = host.host_validate_scare_request(scare_id,"p9",{"id":scare_id,"nonce":1},host_context)
	ck(not bool(invalid_sender.get("ok",true)) and list_has(invalid_sender.get("errors",[]),"invalid-sender"),"host rejects a scare request from an unknown network seat")
	var mismatch: Dictionary = host.host_validate_scare_request(scare_id,"p1",{"id":"water_hand_bridge","nonce":1},host_context)
	ck(not bool(mismatch.get("ok",true)) and list_has(mismatch.get("errors",[]),"id-mismatch"),"host rejects a packet whose requested ID does not match the validation target")
	var missing_flags := host_context.duplicate(true)
	missing_flags["story_flags"]={}
	var no_story: Dictionary = host.host_validate_scare_request(scare_id,"p1",{"id":scare_id,"nonce":1},missing_flags)
	ck(not bool(no_story.get("ok",true)) and list_has(no_story.get("errors",[]),"missing-story-flag"),"host validation still requires story state for guest requests")
	var valid: Dictionary = host.host_validate_scare_request(scare_id,"p1",{"id":scare_id,"nonce":7,"player_position":[999.0,0.0,999.0]},host_context)
	ck(bool(valid.get("ok",false)),"host accepts a valid guest scare request while ignoring claimed client position")
	ck(host.fired_ids().has(scare_id) and not host.active.is_empty(),"host starts and records the authoritative scare")
	var replay: Dictionary = host.host_validate_scare_request(scare_id,"p1",{"id":scare_id,"nonce":7},host_context)
	ck(not bool(replay.get("ok",true)) and list_has(replay.get("errors",[]),"stale-nonce"),"host rejects replayed request nonce")
	var packet: Dictionary = valid.get("packet",{})
	ck(not packet.is_empty() and int(packet.get("seq",0))==1 and String(packet.get("id",""))==scare_id,"host emits a versioned scare event packet")
	ck(int(packet.get("intensity",0))==1,"host packet carries the host-authoritative intensity cap")
	var packet_json := JSON.stringify(packet)
	ck(not packet_json.is_empty() and JSON.parse_string(packet_json) is Dictionary,"host scare packet is JSON-safe for the browser transport")

	var far_host: Node = JUMPSCARE.new()
	far_host.set_authority_role("host")
	var far_context := context_for(scare_id)
	far_context["player_position"]=Vector3(999.0,0.0,999.0)
	var spoof: Dictionary = far_host.host_validate_scare_request(scare_id,"p1",{"id":scare_id,"nonce":1,"player_position":[95.0,0.0,95.0]},far_context)
	ck(not bool(spoof.get("ok",true)) and list_has(spoof.get("errors",[]),"out-of-range"),"host trusts its own authoritative range context, not a spoofed client position")
	far_host.free()

	var receive: Dictionary = guest.guest_receive_scare_event(packet,{"reduced_motion":true})
	ck(bool(receive.get("ok",false)),"guest receives and starts the host-authoritative scare event")
	ck(bool(guest.active.get("remote",false)) and bool(guest.active.get("reduced_motion",false)),"guest presentation is remote and uses local reduced-motion accessibility")
	ck(int(guest.active.get("intensity",0))==1,"guest honors the host-authoritative intensity cap while preserving local accessibility")
	guest.cancel_active("test-replay")
	var stale: Dictionary = guest.guest_receive_scare_event(packet,{})
	ck(not bool(stale.get("ok",true)) and list_has(stale.get("errors",[]),"stale-seq"),"guest rejects replayed host scare sequence")
	var tampered := packet.duplicate(true)
	tampered["id"]="not_a_real_scare"
	tampered["seq"]=2
	var bad: Dictionary = guest.guest_receive_scare_event(tampered,{})
	ck(not bool(bad.get("ok",true)) and list_has(bad.get("errors",[]),"unknown-id"),"guest rejects tampered scare IDs")
	var malformed_focus := packet.duplicate(true)
	malformed_focus["seq"]=2
	malformed_focus["focus"]="inside the radio"
	var bad_focus: Dictionary = guest.guest_receive_scare_event(malformed_focus,{})
	ck(not bool(bad_focus.get("ok",true)) and list_has(bad_focus.get("errors",[]),"bad-focus"),"guest rejects malformed positional packet data")
	var mismatched_focus := packet.duplicate(true)
	mismatched_focus["seq"]=2
	mismatched_focus["focus"]=[0.0,0.0,0.0]
	var wrong_focus: Dictionary = guest.guest_receive_scare_event(mismatched_focus,{})
	ck(not bool(wrong_focus.get("ok",true)) and list_has(wrong_focus.get("errors",[]),"focus-mismatch"),"guest rejects positional packet data that does not match the authored scare")
	var wrong_role: Dictionary = host.guest_receive_scare_event(packet,{})
	ck(not bool(wrong_role.get("ok",true)) and list_has(wrong_role.get("errors",[]),"not-guest-authority"),"host cannot use the guest receive path")
	var wrong_host_role: Dictionary = guest.host_validate_scare_request(scare_id,"p1",{"id":scare_id,"nonce":99},host_context)
	ck(not bool(wrong_host_role.get("ok",true)) and list_has(wrong_host_role.get("errors",[]),"not-host-authority"),"guest cannot use the host validation path")
	host.free()
	guest.free()

func check_death_checkpoint_rearm() -> void:
	var scare_id := "water_hand_bridge"
	var cleanup_director: Node = JUMPSCARE.new()
	var cleanup_actor_events: Array = []
	cleanup_director.actor_visibility_requested.connect(func(actor: String, visible: bool, _id: String, pose: String): cleanup_actor_events.append([actor,visible,pose]))
	ck(bool(cleanup_director.try_trigger(scare_id,context_for(scare_id)).get("started",false)),"cleanup fixture starts its once-only scare")
	cleanup_director.step(0.60,{})
	ck(cleanup_actor_events.has(["water_hand_bridge_actor",true,"submerged_shadow"]),"actor show hook fires during the telegraph")
	ck(cleanup_director.reset_ephemeral("death"),"death cleanup cancels a mid-telegraph presentation")
	ck(cleanup_actor_events.has(["water_hand_bridge_actor",false,"cleanup"]),"death/checkpoint cleanup emits actor hide hooks so meshes cannot remain stuck")
	cleanup_director.free()

	var director: Node = JUMPSCARE.new()
	ck(bool(director.try_trigger(scare_id,context_for(scare_id)).get("started",false)),"checkpoint fixture fires once-only scare")
	ck(director.reset_ephemeral("death"),"death/checkpoint cleanup cancels only the ephemeral presentation")
	var checkpoint: Dictionary = JSON.parse_string(JSON.stringify(director.serialize_state()))
	director.free()
	var revived: Node = JUMPSCARE.new()
	ck(revived.restore_state(checkpoint),"checkpoint state restores after death/reload")
	var dead_context := context_for(scare_id,{"dead":true})
	var dead_verdict: Dictionary = revived.validate_trigger(scare_id,dead_context)
	ck(verdict_has(dead_verdict,"player-unavailable") and verdict_has(dead_verdict,"already-fired"),"death context and restored fired state both block an unfair repeat")
	ck(verdict_has(revived.validate_trigger(scare_id,context_for(scare_id)),"already-fired"),"checkpoint reload does not repeat the once-only scare")
	ck(revived.rearm(scare_id,false),"ordinary rearm lifecycle call succeeds")
	ck(verdict_has(revived.validate_trigger(scare_id,context_for(scare_id)),"already-fired"),"ordinary rearm does not erase once-only history")
	ck(revived.rearm(scare_id,true),"explicit clear-fired rearm succeeds")
	ck(bool(revived.validate_trigger(scare_id,context_for(scare_id)).get("ok",false)),"intentional clear-fired rearm makes the scare eligible again")
	revived.free()

func run() -> void:
	check_authored_schema()
	check_trigger_gates()
	check_once_only_save_roundtrip()
	check_cooldowns()
	check_deterministic_timeline()
	check_reduced_motion_and_intensity()
	check_network_authority()
	check_death_checkpoint_rearm()
	print("JUMPSCARE CHECKS ",checks," FAILURES ",failures)
	quit(1 if failures else 0)
