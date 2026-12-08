extends SceneTree
const D:=preload("res://src/systems/difficulty.gd")
const E:=preload("res://src/core/echo.gd")
const RPG:=preload("res://src/core/rpg.gd")
const TEST_SEED:=918273
const SCHEMA_KEYS:= [
	"enemy_hp_mult","enemy_damage_mult","enemy_speed_mult","telegraph_mult","recovery_mult",
	"initial_delay_mult","wake_distance_mult","attack_budget_total","attack_budget_melee","attack_budget_ranged",
	"min_attack_gap","flank_angle_deg","ranged_delay_mult","kill_heal","regen_mult","energy_rate_mult",
	"overlap_grace_seconds","overlap_damage_mult","counter_recovery_bonus","boss_hp_mult","boss_damage_mult",
	"boss_script_time_mult","boss_adds_cap","vulnerability_damage_mult","vulnerability_seconds",
	"environmental_stagger_seconds","environmental_damage_mult"
]
const SCHEMA_VALUES:={
	"story":[0.85,0.65,0.92,1.25,1.20,1.25,0.85,1,1,1,0.85,30.0,1.20,10.0,1.25,1.15,0.45,0.35,0.45,0.90,0.70,1.15,0,1.35,1.60,2.00,1.60],
	"standard":[1.00,1.00,1.00,1.00,1.00,1.00,1.00,2,1,1,0.45,45.0,1.00,0.0,1.00,1.00,0.30,0.50,0.35,1.00,1.00,1.00,1,1.25,1.35,1.50,1.50],
	"survival":[1.05,1.05,1.08,0.95,0.90,0.90,1.10,3,2,1,0.25,60.0,0.85,0.0,0.65,0.80,0.18,0.75,0.25,1.05,1.00,0.90,2,1.20,1.10,1.20,1.40]
}
var checks:=0
var fails:=0

func check(valid:bool, label:String) -> void:
	checks+=1
	if not valid:
		fails+=1
		printerr("FAIL: ",label)

func _initialize() -> void:
	call_deferred("run")

func pin_exact_schema() -> void:
	check(SCHEMA_VALUES.size()==3 and SCHEMA_VALUES.has("story") and SCHEMA_VALUES.has("standard") and SCHEMA_VALUES.has("survival"),"test schema covers the three stable IDs")
	for id in SCHEMA_VALUES.keys():
		var actual:=D.profile_for(id)
		var expected:Array=SCHEMA_VALUES[id]
		check(expected.size()==SCHEMA_KEYS.size(),id+" test schema row width")
		check(actual.size()==SCHEMA_KEYS.size(),id+" production schema has exactly the audit keys")
		for index in SCHEMA_KEYS.size():
			var key:String=SCHEMA_KEYS[index]
			check(is_equal_approx(float(actual.get(key,INF)),float(expected[index])),"%s %s expected %s got %s"%[id,key,str(expected[index]),str(actual.get(key,null))])

func module_checks() -> void:
	pin_exact_schema()
	var builtin_errors:=D.validate_builtin()
	check(builtin_errors.is_empty(),"all three built-in profiles validate: "+str(builtin_errors))
	var story:=D.profile_for("story")
	var standard:=D.profile_for("standard")
	var survival:=D.profile_for("survival")
	check(is_equal_approx(float(story.kill_heal),10.0),"Story kill heal is 10")
	check(is_zero_approx(float(standard.kill_heal)),"Standard kill heal is 0")
	check(is_zero_approx(float(survival.kill_heal)),"Survival kill heal is 0")
	check(is_equal_approx(float(story.enemy_hp_mult),0.85) and is_equal_approx(float(survival.enemy_hp_mult),1.05),"named enemy HP multipliers")
	check(D.normalize_id(" story ")=="story" and D.normalize_id("SURVIVAL")=="survival","profile IDs normalize defensively")
	check(D.normalize_id("mythic")=="standard" and D.normalize_id(17)=="standard" and D.normalize_id(null)=="standard","unknown or typed badly falls back to Standard")
	check(is_zero_approx(float(D.profile_for("mythic").kill_heal)) and is_equal_approx(float(D.profile_for({}).enemy_hp_mult),1.0),"unknown profile lookup returns Standard data")
	check(is_equal_approx(float(D.sanitize(D.profile_for("story")).enemy_hp_mult),0.85),"neutral sanitize preserves a complete valid rules dictionary")

	var corrupt:=D.profile_for("story")
	corrupt.erase("enemy_speed_mult")
	corrupt["enemy_hp_mult"]=-2.0
	corrupt["telegraph_mult"]=INF
	corrupt["kill_heal"]=-1.0
	corrupt["attack_budget_total"]=1.5
	corrupt["unexpected_key"]=true
	var errors:=D.validate(corrupt)
	var joined:=",".join(errors)
	check(errors.size()>=6,"corrupted profile produces validation errors")
	check(joined.contains("missing:enemy_speed_mult"),"validation names a missing multiplier")
	check(joined.contains("not-positive-finite:enemy_hp_mult") and joined.contains("not-positive-finite:telegraph_mult"),"validation rejects negative and non-finite multipliers")
	check(joined.contains("not-nonnegative-finite:kill_heal"),"validation rejects a negative heal")
	check(joined.contains("not-nonnegative-integer:attack_budget_total"),"validation rejects fractional token budgets")
	check(joined.contains("unknown:unexpected_key"),"validation rejects unknown schema keys")
	var impossible:=D.profile_for("standard")
	impossible["attack_budget_total"]=1
	impossible["attack_budget_melee"]=2
	impossible["attack_budget_ranged"]=0
	check(",".join(D.validate(impossible)).contains("attack token budgets"),"validation enforces melee/ranged token relationships")

	var dirty:=D.profile_for("story")
	dirty["enemy_hp_mult"]=NAN
	dirty["kill_heal"]=-4.0
	dirty["attack_budget_total"]=1
	dirty["attack_budget_melee"]=2
	dirty["attack_budget_ranged"]=0
	var cleaned:=D.sanitize(dirty,"story")
	check(is_equal_approx(float(cleaned.enemy_hp_mult),0.85),"sanitize replaces a corrupted Story multiplier with the Story fallback")
	check(is_equal_approx(float(cleaned.kill_heal),10.0),"sanitize replaces a corrupted Story heal with the Story fallback")
	check(int(cleaned.attack_budget_total)==1 and int(cleaned.attack_budget_melee)==1 and int(cleaned.attack_budget_ranged)==1,"sanitize repairs impossible Story token budgets")
	var survival_clean:=D.sanitize("not a profile","survival")
	check(is_equal_approx(float(survival_clean.enemy_speed_mult),1.08) and is_zero_approx(float(survival_clean.kill_heal)),"non-dictionary input sanitizes to the requested built-in profile")
	var standard_dirty:=D.profile_for("standard")
	standard_dirty["enemy_hp_mult"]=2.0
	standard_dirty["kill_heal"]=7.0
	var standard_clean:=D.sanitize(standard_dirty,"standard")
	check(is_equal_approx(float(standard_clean.enemy_hp_mult),1.0) and is_zero_approx(float(standard_clean.kill_heal)),"Standard cannot be mutated away from compatibility baseline")

func xp_gained(rpg:RefCounted,before_level:int,before_xp:int) -> int:
	var spent:=0
	for level in range(before_level,rpg.level):
		spent+=24+(level-1)*12
	return spent+rpg.xp-before_xp

func clean_award(seed:int,tag:String) -> Dictionary:
	for attempt in range(200):
		var reward:="difficulty-test-%s-%d-%d"%[tag,OS.get_process_id(),attempt]
		var oracle:=RPG.new()
		oracle.new_run(seed)
		var expected:Dictionary=oracle.award_encounter(reward,1)
		if String(expected.get("relic",""))=="":
			return {"reward":reward,"expected":expected}
	return {}

func reset_expedition(g:Node) -> void:
	g._new(true)
	# Keep reward math deterministic while still using the production award path.
	g.rpg.new_run(TEST_SEED)
	g._apply_stats()

func kill_with_profile(g:Node,raw_difficulty:Variant,start_hp:float,tag:String,write_key:bool=true) -> Dictionary:
	if write_key: g.progress["difficulty"]=raw_difficulty
	else: g.progress.erase("difficulty")
	g.hp=start_hp
	g.final_wave=2
	g.final_alive=1
	var bundle:=clean_award(g.rpg.run_seed,tag)
	var reward:=String(bundle.reward)
	var enemy:Node3D=E.new()
	g.encounter_root.add_child(enemy)
	enemy.position=Vector3(4.0,0.0,4.0)
	enemy.set_meta("region","finale")
	enemy.set_meta("dead",false)
	enemy.set_meta("reward",reward)
	enemy.defeated.connect(g._defeated.bind(enemy))
	enemy.setup(g.player,1,0)
	enemy.set_physics_process(false)
	g.live.append(enemy)
	var before_level:int=g.rpg.level
	var before_xp:int=g.rpg.xp
	var before_fragments:int=g.rpg.fragments
	var defeated:bool=enemy.hit(enemy.max_health)
	return {
		"defeated":defeated,
		"reward":reward,
		"expected":bundle.expected,
		"before_level":before_level,
		"before_xp":before_xp,
		"before_fragments":before_fragments,
		"xp_gained":xp_gained(g.rpg,before_level,before_xp)
	}

func check_reward_path(g:Node,outcome:Dictionary,label:String) -> void:
	var expected:Dictionary=outcome.expected
	check(bool(outcome.defeated),label+" real echo hit reaches the defeat path")
	check(g.rpg.encounters.has(String(outcome.reward)),label+" encounter award is recorded exactly once")
	check(int(outcome.xp_gained)==int(expected.xp),label+" XP award is unchanged")
	check(g.rpg.fragments-int(outcome.before_fragments)==int(expected.fragments),label+" fragment award is unchanged")
	check(g.final_alive==0,label+" finale countdown still reaches zero")
	check(int(g.progress.get("final_waves_cleared",-1))==2,label+" finale clear checkpoint is still written")

func run() -> void:
	module_checks()
	var g=load("res://main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	g.rpg.save_path="user://difficulty-test-%d.json"%OS.get_process_id()

	reset_expedition(g)
	var outcome:=kill_with_profile(g,"story",50.0,"story-normal")
	check_reward_path(g,outcome,"Story")
	check(is_equal_approx(g.hp,60.0),"Story kill heals exactly 10")

	reset_expedition(g)
	var max_hp:=float(g._stats().get("max_hp",100.0))
	outcome=kill_with_profile(g,"story",max_hp-2.0,"story-clamp")
	check_reward_path(g,outcome,"Story clamp")
	check(is_equal_approx(g.hp,max_hp),"Story kill heal clamps at maximum HP")

	reset_expedition(g)
	outcome=kill_with_profile(g,"standard",50.0,"standard")
	check_reward_path(g,outcome,"Standard")
	check(is_equal_approx(g.hp,50.0),"Standard kill heals 0")

	reset_expedition(g)
	outcome=kill_with_profile(g,"survival",50.0,"survival")
	check_reward_path(g,outcome,"Survival")
	check(is_equal_approx(g.hp,50.0),"Survival kill heals 0")

	reset_expedition(g)
	outcome=kill_with_profile(g,"",50.0,"missing",false)
	check_reward_path(g,outcome,"missing difficulty")
	check(is_equal_approx(g.hp,50.0),"missing difficulty falls back to Standard heal behavior")

	reset_expedition(g)
	outcome=kill_with_profile(g,"mythic",50.0,"invalid")
	check_reward_path(g,outcome,"invalid difficulty")
	check(is_equal_approx(g.hp,50.0),"invalid difficulty falls back to Standard heal behavior")

	reset_expedition(g)
	g.progress["difficulty"]="story"
	g._write()
	g._title()
	g._continue()
	check(String(g.progress.get("difficulty",""))=="story","difficulty choice persists inside expedition progress")

	g.queue_free()
	await process_frame
	await process_frame
	print("Difficulty profiles: ",checks," checks, ",fails," failures")
	quit(fails)
