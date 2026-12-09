extends SceneTree
const PB:=preload("res://src/systems/party_bots.gd")
var errors:=0
var checks:=0

func c(v:bool,why:String)->void:
	checks+=1
	if not v:
		printerr("FAIL "+why)
		errors+=1

func by_character(roster:Array)->Dictionary:
	var out:={}
	for row:Dictionary in roster: out[row.character]=row
	return out

func ids(roster:Array)->Array:
	var out:=[]
	for row:Dictionary in roster: out.append(row.character)
	return out

func events_of(events:Array,type:String)->Array:
	var out:=[]
	for event:Dictionary in events:
		if event.type==type: out.append(event)
	return out

func test_canonical_data()->void:
	c(PB.canonical_characters()==["ton","khim","aom","ek"],"canonical character order is exactly ton/khim/aom/ek")
	c(not PB.canonical_character("kla"),"Kla is not a canonical playable party character")
	c(PB.preferred_tool("ton")=="recorder","Ton prefers recorder")
	c(PB.preferred_tool("khim")=="lantern","Khim prefers lantern")
	c(PB.preferred_tool("aom")=="thread","Aom prefers thread")
	c(PB.preferred_tool("ek")=="bell","Ek prefers bell")
	c(PB.character_for_preferred_tool("thread")=="aom","preferred tool reverse lookup supports integration")
	var preferred_copy:=PB.preferred_tools()
	preferred_copy["ton"]="bell"
	c(PB.preferred_tool("ton")=="recorder","preferred tool helper returns an immutable-ish copy")
	c(PB.tool_for("ton","bell")=="bell","canonical characters can use nonpreferred tools")
	c(PB.tool_for("ek","recorder")=="recorder","Ek can use recorder despite bell affinity")
	c(PB.tool_for("khim","not-a-tool")=="lantern","bad tool input falls back to preferred tool")
	c(PB.tool_affinity("ton","recorder")>PB.tool_affinity("ton","bell"),"preferred tool affinity is stronger")
	c(PB.COMMAND_WHEEL_ORDER==[PB.COMMAND_FOLLOW,PB.COMMAND_HOLD,PB.COMMAND_AID,PB.COMMAND_INVESTIGATE],"command wheel order is FOLLOW/HOLD/AID/INVESTIGATE")
	c(PB.COMMAND_WHEEL_ORDER==[PB.FOLLOW,PB.HOLD,PB.AID,PB.INVESTIGATE],"short command constants mirror wheel labels")
	c(PB.WHEEL_INDEX_FOLLOW==0 and PB.WHEEL_INDEX_HOLD==1 and PB.WHEEL_INDEX_AID==2 and PB.WHEEL_INDEX_INVESTIGATE==3,"command wheel index constants")
	var details:={}
	for character in PB.CHARACTER_IDS:
		var tendencies:=PB.character_tendencies(character)
		c(not str(tendencies.get("detail","")).is_empty(),String(character)+" has a visible personality detail")
		details[str(tendencies.get("detail",""))]=true
	c(details.size()==4,"canonical characters have distinct tendency details")
	c(float(PB.character_tendencies("khim").aid_bias)>float(PB.character_tendencies("ek").aid_bias),"Khim is the strongest aid responder")
	c(float(PB.character_tendencies("ek").defend_bias)>float(PB.character_tendencies("aom").defend_bias),"Ek is the strongest defender")
	c(float(PB.character_tendencies("aom").investigate_bias)>float(PB.character_tendencies("khim").investigate_bias),"Aom is the strongest investigator")

func test_rosters()->void:
	var solo:=PB.derive_roster()
	c(PB.validate_roster(solo).is_empty(),"solo roster validates")
	c(PB.json_safe(solo),"derived roster is already save/network serializable")
	c(solo.size()==4,"solo roster has four characters")
	c(ids(solo)==["ton","khim","aom","ek"],"solo roster IDs are canonical and complete")
	c(PB.human_count(solo)==1,"solo roster has one human")
	c(PB.bot_count(solo)==3,"solo roster fills three vacancies with bots")
	var solo_by:=by_character(solo)
	c(solo_by.ton.owner=="human" and solo_by.ton.seat=="host","solo host claims Ton")
	c(solo_by.khim.bot and solo_by.aom.bot and solo_by.ek.bot,"Khim/Aom/Ek are solo filler bots")
	var bot_seats:=[]
	for row:Dictionary in PB.bot_rows(solo): bot_seats.append(row.seat)
	bot_seats.sort()
	c(bot_seats==["p1","p2","p3"],"solo bots occupy the three vacant network seats")
	var claims={"host":{"character":"ek","tool":"bell"},"p1":"ton"}
	var before:Dictionary=claims.duplicate(true)
	var claimed:=PB.derive_roster(claims)
	c(claims==before,"roster derivation does not mutate claims")
	var claimed_by:=by_character(claimed)
	c(claimed_by.ek.owner=="human" and claimed_by.ek.seat=="host","host can claim Ek")
	c(claimed_by.ek.tool=="bell","claimed tool override is preserved")
	c(claimed_by.ton.owner=="human" and claimed_by.ton.seat=="p1","guest seat can claim Ton")
	c(claimed_by.khim.bot and claimed_by.aom.bot,"only unclaimed characters become bots")
	for count in range(1,5):
		var seat_claims:={}
		for i in count: seat_claims[PB.SEAT_ORDER[i]]=PB.CHARACTER_IDS[i]
		var roster:=PB.derive_roster(seat_claims)
		c(PB.human_count(roster)==count,"roster supports exactly "+str(count)+" human seat(s)")
		c(PB.bot_count(roster)==4-count,"bot count is four minus "+str(count)+" human seat(s)")
		var seats:={}
		var characters:={}
		for row:Dictionary in roster:
			seats[row.seat]=true
			characters[row.character]=true
		c(seats.size()==4 and characters.size()==4,"seats and characters stay unique for "+str(count)+" human seat(s)")
	c(PB.human_count(PB.derive_roster(3))==3,"numeric human-seat count input derives three humans")
	c(PB.human_count(PB.derive_roster(["host","p1"]))==2,"seat array input derives two humans")
	c(PB.validate_roster(PB.solo_roster()).is_empty(),"solo roster convenience helper validates")
	c(PB.human_count(PB.host_roster({"host":"ton","p1":"khim","p2":"aom"}))==3,"host roster convenience helper preserves three humans")
	c(PB.make_runtime().bot_ids().size()==3,"runtime convenience constructor starts with three solo bots")
	var tainted:=PB.derive_roster({"host":"kla","p1":"kla","p2":"ton","p3":"aom"})
	c(PB.validate_roster(tainted).is_empty(),"invalid and duplicate claims are repaired deterministically")
	c(ids(tainted)==["ton","khim","aom","ek"],"claim repair never adds a fifth character")
	c(not ids(tainted).has("kla"),"claim repair never admits Kla")

func test_human_only_accounting()->void:
	var roster:=PB.derive_roster({"host":"ton","p1":"khim"})
	for row:Dictionary in roster:
		if row.bot:
			row.hp=0.0
			row.alive=false
			row.downed=true
	c(not PB.team_failed(roster),"downed bots do not wipe the team while humans stand")
	var bot_tokens:=["p2","p3","aom","ek"]
	c(PB.count_human_votes(roster,bot_tokens)==0,"bot votes count as zero")
	c(not PB.vote_passes(roster,bot_tokens),"bot votes cannot pass a vote")
	c(PB.count_gate_presence(roster,bot_tokens)==0,"bots at a gate count as zero")
	c(not PB.gate_open(roster,bot_tokens,1),"bots cannot open a human gate")
	c(PB.count_human_votes(roster,["host","p1","p2","p3"])==2,"only human seats count in a full-seat vote list")
	c(PB.votes_required(roster)==2,"two humans require a strict majority of two")
	c(not PB.vote_passes(roster,["host","p2","p3"]),"one human plus bots does not pass a two-human vote")
	c(PB.vote_passes(roster,["host","p1","p2","p3"]),"two humans pass even when bot ballots are present")
	var poisoned:=PB.derive_roster()
	for row:Dictionary in poisoned:
		if row.bot: row.human=true
	c(PB.human_count(poisoned)==1,"contradictory bot rows still never count as humans")
	c(PB.count_human_votes(poisoned,["host","p1","p2","p3"])==1,"contradictory bot rows cannot add votes")
	var failed:=PB.derive_roster({"host":"ton","p1":"khim"})
	for row:Dictionary in failed:
		if row.human:
			row.hp=0.0
			row.alive=false
			row.downed=true
	c(PB.team_failed(failed),"all humans incapacitated fails the team even with bots alive")

func presence_snapshot() -> Dictionary:
	var runtime:Variant=PB.make_runtime()
	for i in 6:
		runtime.tick(0.5,{
			"humans":[{"character":"ton","position":[0,0,0],"hp":100.0,"heading":0.0}]
		})
	return runtime.snapshot()

func action_shape_ok(row:Dictionary) -> bool:
	if not row.get("action_state") is Dictionary: return false
	var action:Dictionary=row.action_state
	for key in ["kind","posture","target","tool","heading","facing","scan","scan_phase","moving","speed","detail"]:
		if not action.has(key): return false
	return PB.json_safe(action)

func test_natural_presence()->void:
	var runtime:Variant=PB.make_runtime()
	var khim:Vector3=runtime.position_of("khim")
	var aom:Vector3=runtime.position_of("aom")
	var ek:Vector3=runtime.position_of("ek")
	c(ek.z<khim.z and ek.z<aom.z,"Ek takes a forward point position instead of standing in a fixed line")
	c(aom.z>khim.z,"Aom trails as the investigation-minded rear scout")
	var closest:=INF
	var positions:Array=[khim,aom,ek]
	for i in range(positions.size()):
		for j in range(i+1,positions.size()):
			closest=minf(closest,Vector3(positions[i]).distance_to(positions[j]))
	c(closest>0.75,"solo bots begin with natural personal spacing")
	var before:={}
	for bot_id:String in runtime.bot_ids(): before[bot_id]=runtime.member(bot_id).action_state.duplicate(true)
	for i in 3:
		runtime.tick(0.5,{"humans":[{"character":"ton","position":[0,0,0],"hp":100.0,"heading":0.0}]})
	var scan_values:=[]
	for bot_id:String in runtime.bot_ids():
		var row:Dictionary=runtime.member(bot_id)
		c(action_shape_ok(row),String(bot_id)+" exposes a complete serializable action state")
		var action:Dictionary=row.action_state
		c(str(action.kind)=="follow" and str(action.posture)=="scan",String(bot_id)+" idles in a scan posture while following")
		c(str(action.tool)==PB.preferred_tool(bot_id),String(bot_id)+" action state exposes its carried tool")
		c(not bool(action.moving) and float(action.speed)==0.0,String(bot_id)+" settled bots report that they are not moving")
		c(absf(float(action.scan)-float(Dictionary(before[bot_id]).get("scan",0.0)))>0.001,String(bot_id)+" scan angle advances deterministically while idle")
		c(absf(float(action.heading)-float(action.facing))>0.001,String(bot_id)+" scan offsets attention away from the body facing")
		scan_values.append(float(action.scan))
	var desynchronized:=false
	for value:float in scan_values:
		if absf(value-float(scan_values[0]))>0.001: desynchronized=true
	c(desynchronized,"character scan timing is desynchronized")
	c(presence_snapshot()==presence_snapshot(),"positions, scan, and action metadata are deterministic across equal fixed-step runs")
	c(PB.json_safe(presence_snapshot()),"presence snapshot metadata remains network serializable")

	var moving:Variant=PB.make_runtime()
	var start_positions:={}
	for bot_id:String in moving.bot_ids(): start_positions[bot_id]=moving.position_of(bot_id)
	for step in 8:
		moving.tick(0.25,{"humans":[{"character":"ton","position":[float(step+1)*0.35,0,0],"hp":100.0,"heading":-PI/2.0}]})
	var moved:=0
	var moved_positions:=[]
	for bot_id:String in moving.bot_ids():
		var at:Vector3=moving.position_of(bot_id)
		moved_positions.append(at)
		if Vector3(start_positions[bot_id]).distance_to(at)>0.5: moved+=1
	c(moved==3,"all three solo bots follow a moving human instead of standing frozen")
	closest=INF
	for i in range(moved_positions.size()):
		for j in range(i+1,moved_positions.size()):
			closest=minf(closest,Vector3(moved_positions[i]).distance_to(moved_positions[j]))
	c(closest>0.65,"moving followers keep personal spacing")

func defense_events()->Array:
	var runtime:=PB.new()
	runtime.configure(PB.derive_roster())
	var out:=[]
	for i in 5:
		out.append_array(runtime.tick(0.5,{
			"humans":[{"character":"ton","position":Vector3.ZERO,"hp":100.0}],
			"enemies":[{"id":"echo-a","position":Vector3(3,0,0),"hp":50.0}]
		}))
	return out

func test_deterministic_assistance()->void:
	var first:=defense_events()
	var second:=defense_events()
	c(first==second,"fixed-step bot defense events are deterministic")
	c(PB.json_safe(first),"bot event streams remain JSON-safe")
	var damage:=events_of(first,"damage")
	var distract:=events_of(first,"distract")
	c(damage.size()==3,"three solo bots each deal one periodic damage pulse in 2.5 seconds")
	var low_damage:=not damage.is_empty()
	for event:Dictionary in damage:
		if event.target!="echo-a" or event.amount<=0.0 or event.amount>3.0: low_damage=false
	c(low_damage,"bot damage is positive, targeted, and low")
	c(distract.size()==3,"three solo bots periodically distract the enemy")
	var runtime:=PB.new()
	runtime.configure(PB.derive_roster())
	var support_events:=[]
	for i in 4:
		var context:={"enemies":[]}
		if i==0: context["humans"]={"ton":{"position":[0,0,0],"hp":45.0}}
		support_events.append_array(runtime.tick(0.5,context))
	var support:=events_of(support_events,"support")
	c(support.size()==1,"the nearest bot gives deterministic low periodic support without swarm healing")
	var low_support:=not support.is_empty()
	for event:Dictionary in support:
		if event.amount<=0.0 or event.amount>2.0 or event.target!="ton": low_support=false
	c(low_support,"bot support healing is positive, targeted, and low")
	var mixed:=PB.new()
	mixed.configure(PB.derive_roster())
	var mixed_events:=[]
	for i in 6:
		var context:={"enemies":[{"id":"echo-mixed","position":[3,0,0],"hp":50.0}]}
		if i==0: context["humans"]=[{"character":"ton","position":[0,0,0],"hp":45.0}]
		mixed_events.append_array(mixed.tick(0.5,context))
	c(not events_of(mixed_events,"support").is_empty(),"one bot aids while humans are hurt")
	c(not events_of(mixed_events,"damage").is_empty(),"other bots can still deal damage during aid")
	c(not events_of(mixed_events,"distract").is_empty(),"other bots can still distract during aid")
	var inv_runtime:=PB.new()
	inv_runtime.configure(PB.derive_roster())
	c(inv_runtime.set_command("aom",PB.COMMAND_INVESTIGATE,{"target":"cache-0","position":[1,0,0]}),"bot accepts INVESTIGATE command")
	c(inv_runtime.member("aom").command==PB.COMMAND_INVESTIGATE,"bot stores wheel command")
	c(not inv_runtime.set_command("ton",PB.COMMAND_HOLD),"human characters cannot be bot-commanded")
	var hold_runtime:Variant=PB.make_runtime()
	c(hold_runtime.command_all(PB.COMMAND_HOLD,{"position":[2,0,2]})==3,"command_all reaches every solo bot")
	var all_hold:=true
	for bot_id:String in hold_runtime.bot_ids():
		if hold_runtime.member(bot_id).command!=PB.COMMAND_HOLD: all_hold=false
	c(all_hold,"command_all stores HOLD on bots only")
	var investigate_events:=[]
	for i in 6:
		investigate_events.append_array(inv_runtime.tick(0.5,{
			"humans":[{"character":"ton","position":[0,0,0],"hp":100.0}],
			"investigations":[{"id":"cache-0","position":[1,0,0],"radius":2.2}]
		}))
	c(not events_of(investigate_events,"investigate").is_empty(),"INVESTIGATE bots produce investigation progress")
	var revive_runtime:=PB.new()
	revive_runtime.configure(PB.derive_roster({"host":"ton","p1":"khim"}))
	var revive_events:=[]
	for i in 14:
		var context:={}
		if i==0:
			context["humans"]=[
				{"character":"ton","position":[0,0,0],"hp":100.0},
				{"character":"khim","position":[1,0,0],"hp":0.0,"downed":true,"alive":false}
			]
		revive_events.append_array(revive_runtime.tick(0.5,context))
	c(not events_of(revive_events,"revive").is_empty(),"bots emit revive assistance for a downed human")
	c(revive_runtime.member("khim").hp>0.0 and not revive_runtime.member("khim").downed,"bot revive assistance can restore a human in the model")

func test_action_postures_and_tool_use()->void:
	var defense:Variant=PB.make_runtime()
	var defense_events_out:=[]
	for i in 5:
		defense_events_out.append_array(defense.tick(0.5,{
			"humans":[{"character":"ton","position":[0,0,0],"hp":100.0,"heading":0.0}],
			"enemies":[{"id":"echo-posture","position":[3,0,0],"hp":50.0}]
		}))
	var defending:Dictionary=defense.member("khim")
	c(action_shape_ok(defending),"defending bot exposes serializable action metadata")
	c(str(defending.action_state.kind)=="defend","nearby threat switches a follower to defend")
	c(str(defending.action_state.posture)==PB.POSTURE_DEFEND,"defend state has a visible defend posture")
	c(str(defending.action_state.target)=="echo-posture","defend metadata names the threat")
	c(str(defending.action_state.tool)=="lantern","defend metadata names Khim's visible lantern")
	var combat_metadata:=true
	for event:Dictionary in events_of(defense_events_out,"damage")+events_of(defense_events_out,"distract"):
		if str(event.get("tool","")).is_empty() or str(event.get("posture",""))!=PB.POSTURE_DEFEND: combat_metadata=false
	c(combat_metadata,"damage and distraction events carry visible tool and posture metadata")

	var aid:Variant=PB.make_runtime()
	aid.tick(0.5,{"humans":[{"character":"ton","position":[0,0,0],"hp":45.0,"heading":0.0}]})
	var aid_chars:=[]
	for bot_id:String in aid.bot_ids():
		if str(aid.member(bot_id).action_state.kind)=="aid": aid_chars.append(bot_id)
	c(aid_chars==["khim"],"Khim's medic tendency wins autonomous aid without a bot swarm")
	c(str(aid.member("khim").action_state.posture)==PB.POSTURE_AID and str(aid.member("khim").action_state.target)=="ton","aid metadata exposes the aided human and posture")

	var investigate:Variant=PB.make_runtime()
	investigate.set_command("aom",PB.COMMAND_INVESTIGATE,{"target":"cache-posture","position":[1,0,0]})
	investigate.tick(0.5,{
		"humans":[{"character":"ton","position":[0,0,0],"hp":100.0,"heading":0.0}],
		"investigations":[{"id":"cache-posture","position":[1,0,0],"radius":2.2}]
	})
	var inspecting:Dictionary=investigate.member("aom")
	c(str(inspecting.action_state.kind)=="investigate" and str(inspecting.action_state.posture)==PB.POSTURE_INVESTIGATE,"investigate command produces an inspect posture")
	c(str(inspecting.action_state.target)=="cache-posture" and str(inspecting.action_state.tool)=="thread","investigate metadata names the site and thread tool")
	c(str(inspecting.action_state.detail)=="thread_scout","investigate metadata exposes Aom's character tendency")

	var hold:Variant=PB.make_runtime()
	hold.command_all(PB.COMMAND_HOLD)
	hold.tick(0.5,{"humans":[{"character":"ton","position":[0,0,0],"hp":100.0,"heading":0.0}]})
	var holding:=true
	for bot_id:String in hold.bot_ids():
		var action:Dictionary=hold.member(bot_id).action_state
		if str(action.kind)!="hold" or str(action.posture)!=PB.POSTURE_SCAN: holding=false
	c(holding,"settled HOLD commands keep scanning instead of freezing")

func test_investigation_assistance_limits()->void:
	var passive:Variant=PB.make_runtime()
	var passive_events:=[]
	for i in 8:
		passive_events.append_array(passive.tick(0.5,{
			"humans":[{"character":"ton","position":[0,0,0],"hp":100.0,"heading":0.0}],
			"investigations":[{"id":"cache-free","position":[1,0,0],"radius":2.2}]
		}))
	c(events_of(passive_events,"investigate").is_empty(),"uncommanded bots do not investigate or advance player progress by themselves")

	var runtime:Variant=PB.make_runtime()
	runtime.set_command("aom",PB.COMMAND_INVESTIGATE,{"target":"cache-cap","position":[1,0,0]})
	var out:=[]
	for i in 30:
		out.append_array(runtime.tick(0.5,{
			"humans":[{"character":"ton","position":[0,0,0],"hp":100.0,"heading":0.0}],
			"investigations":[{"id":"cache-cap","position":[1,0,0],"radius":2.2}]
		}))
	var hints:=events_of(out,"investigate")
	c(not hints.is_empty() and hints.size()<=4,"commanded investigation produces a few bounded hints")
	var valid:=not hints.is_empty()
	var highest:=0.0
	for event:Dictionary in hints:
		highest=maxf(highest,float(event.get("progress",0.0)))
		if bool(event.get("completed",true)) or bool(event.get("player_progress",true)) or not bool(event.get("assistance_only",false)): valid=false
		if str(event.get("tool","")).is_empty() or str(event.get("posture",""))!=PB.POSTURE_INVESTIGATE: valid=false
	c(valid,"investigation events are assistance-only, never completion, and carry tool posture metadata")
	c(highest<=PB.BOT_INVESTIGATION_CAP+0.001,"bot investigation progress is capped below player completion authority")
	c(float(runtime.member("aom").investigation_progress.get("cache-cap",0.0))<=PB.BOT_INVESTIGATION_CAP+0.001,"stored investigation assistance respects the same cap")

func test_bot_incapacitation_and_failure()->void:
	var flags:=PB.new()
	flags.configure(PB.derive_roster())
	c(flags.update_human("ton",{"hp":60.0,"downed":true}),"positive-hp human downed update is accepted")
	c(flags.member("ton").downed and not flags.member("ton").alive,"positive-hp human can be explicitly downed")
	c(flags.update_human("ton",{"hp":60.0,"downed":false}),"positive-hp human recovery update is accepted")
	c(not flags.member("ton").downed and flags.member("ton").alive,"positive-hp human can explicitly recover")
	flags.update_human("ton",{"hp":0.0})
	c(flags.member("ton").downed,"hp zero alone downs a human")
	flags.update_human("ton",{"hp":60.0})
	c(not flags.member("ton").downed and flags.member("ton").alive,"positive hp alone clears downed when no explicit flags are sent")
	var runtime:=PB.new()
	runtime.configure(PB.derive_roster())
	c(runtime.apply_damage("khim",999.0),"bot damage is accepted")
	var bot:=runtime.member("khim")
	c(bot.downed and bot.state==PB.STATE_DOWNED,"massive damage puts a bot into DOWNED, not death")
	c(str(bot.action_state.get("posture",""))==PB.POSTURE_DOWNED,"downed bots expose a visible downed posture")
	c(not runtime.active_bot_ids().has("khim"),"downed bots are not active distraction targets")
	c(not runtime.is_team_failed(),"incapacitating a bot does not fail the team")
	runtime.tick(0.5,{})
	var recovery_before:=float(runtime.member("khim").recovery_clock)
	runtime.apply_damage("khim",999.0)
	c(float(runtime.member("khim").recovery_clock)==recovery_before,"repeated damage cannot stunlock a downed bot")
	var recovered:=false
	for i in 16:
		for event:Dictionary in runtime.tick(0.5,{}):
			if event.type=="recovered" and event.character=="khim": recovered=true
	c(recovered,"downed bot emits a deterministic recovery")
	c(runtime.member("khim").hp>0.0 and not runtime.member("khim").downed,"downed bot becomes active again")
	c(runtime.apply_damage("ton",999.0),"human damage is accepted")
	c(runtime.is_team_failed(),"incapacitating every human fails the team even though bots remain")

func test_snapshot_roundtrip()->void:
	var runtime:=PB.new()
	runtime.configure(PB.derive_roster({"host":"ton","p1":"khim"}))
	c(runtime.set_member_tool("ek","recorder"),"runtime accepts any valid tool for Ek")
	c(runtime.member("ek").tool=="recorder","runtime tool override is stored")
	runtime.set_command("aom",PB.COMMAND_INVESTIGATE,{"target":"cache-0","position":[1,0,0]})
	for i in 3:
		runtime.tick(0.5,{
			"humans":[
				{"character":"ton","position":[0,0,0],"hp":100.0},
				{"character":"khim","position":[1,0,0],"hp":90.0}
			],
			"investigations":[{"id":"cache-0","position":[1,0,0],"radius":2.2}]
		})
	var snap:=runtime.snapshot()
	c(str(snap.kind)==PB.SNAPSHOT_KIND and int(snap.version)==PB.SNAPSHOT_VERSION,"snapshot has a versioned stable kind")
	c(PB.json_safe(snap),"snapshot contains only JSON-safe primitives")
	var serialized_actions:=0
	for member_row:Dictionary in snap.members:
		if bool(member_row.get("bot",false)) and action_shape_ok(member_row): serialized_actions+=1
	c(serialized_actions==2,"snapshot serializes complete action metadata for every bot")
	c(not PB.team_failed(snap),"human-only helpers accept snapshot-shaped input")
	c(runtime.save_snapshot()==snap,"save snapshot helper matches snapshot")
	c(runtime.network_snapshot()==snap,"network snapshot helper matches snapshot")
	var encoded:=JSON.stringify(snap)
	var decoded:Variant=JSON.parse_string(encoded)
	c(decoded is Dictionary,"snapshot encodes and decodes as JSON")
	var clone:=PB.new()
	c(clone.restore_snapshot(decoded),"snapshot restores into a fresh runtime")
	c(clone.snapshot()==snap,"snapshot JSON roundtrip is exact")
	var made:Variant=PB.make_from_snapshot(decoded)
	c(made!=null and made.snapshot()==snap,"static snapshot restoration helper roundtrips")
	var bad:Dictionary=snap.duplicate(true)
	bad.members.append({"character":"kla","seat":"p4","owner":"bot","human":false,"bot":true})
	c(not PB.new().restore_snapshot(bad),"snapshot restoration rejects a fifth/Kla member")
	var before_bad:=clone.snapshot()
	c(not clone.restore_snapshot(bad),"existing runtime rejects the malformed fifth-member snapshot")
	c(clone.snapshot()==before_bad,"rejected restoration leaves the existing runtime unchanged")
	var wrong_kind:Dictionary=snap.duplicate(true)
	wrong_kind.kind="other_system"
	c(not PB.new().restore_snapshot(wrong_kind),"snapshot restoration rejects the wrong kind")
	var inconsistent:Dictionary=snap.duplicate(true)
	for member_row:Dictionary in inconsistent.members:
		if str(member_row.get("character",""))=="ek":
			Dictionary(member_row.action_state)["kind"]="defend"
			Dictionary(member_row.action_state)["posture"]="aid"
	var repaired:=PB.new()
	c(repaired.restore_snapshot(inconsistent),"snapshot restoration accepts repairable action metadata")
	var repaired_action:Dictionary=repaired.member("ek").action_state
	c(str(repaired_action.kind)=="follow" and [PB.POSTURE_SCAN,PB.POSTURE_MOVE].has(str(repaired_action.posture)),"snapshot repair derives action kind and posture from the authoritative bot state")

func _initialize()->void:
	test_canonical_data()
	test_rosters()
	test_human_only_accounting()
	test_natural_presence()
	test_deterministic_assistance()
	test_action_postures_and_tool_use()
	test_investigation_assistance_limits()
	test_bot_incapacitation_and_failure()
	test_snapshot_roundtrip()
	print("PARTY BOTS CHECKS ",checks," FAILURES ",errors)
	quit(errors)
