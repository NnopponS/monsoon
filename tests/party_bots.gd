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

func _initialize()->void:
	test_canonical_data()
	test_rosters()
	test_human_only_accounting()
	test_deterministic_assistance()
	test_bot_incapacitation_and_failure()
	test_snapshot_roundtrip()
	print("PARTY BOTS CHECKS ",checks," FAILURES ",errors)
	quit(errors)
