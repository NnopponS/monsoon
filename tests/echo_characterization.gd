extends SceneTree
# CHARACTERIZATION baseline: this intentionally pins the pre-difficulty combat numbers.
# It is not immutable design policy; update it only when an intentional design change
# alters these values, and record that reason in the accompanying change.
const E:=preload("res://src/core/echo.gd")
const D:=preload("res://src/systems/difficulty.gd")
const FRAME:=1.0/60.0
const EPS:=0.001
const STRENGTHS:Array[int]=[1,2,5]
const PARITY_KEYS:=["hp","current_hp","initial_delay","opener","reach","speed","warning","rest","gate","damage","wake_asleep","wake_awake"]
var checks:=0
var fails:=0
var victim:Node3D

func check(valid:bool, label:String) -> void:
	checks+=1
	if not valid:
		fails+=1
		printerr("FAIL: ",label)

func close(actual:float, expected:float, label:String) -> void:
	check(absf(actual-expected)<=EPS,"%s expected %.4f got %.4f"%[label,expected,actual])

func baseline() -> Dictionary:
	return {
		0:{"hp":[27.0,35.0,59.0],"opener":E.Pattern.MOTH_DART,"warning":0.76,"reach":5.45,"rest":0.78,"gate":2.12,"speed":[3.45,3.56,3.89],"damage":[6.0,7.2,10.8]},
		1:{"hp":[33.0,41.0,65.0],"opener":E.Pattern.REEL_MARK,"warning":1.16,"reach":9.65,"rest":0.71,"gate":2.35,"speed":[2.45,2.56,2.89],"damage":[8.0,9.2,12.8]},
		2:{"hp":[53.0,61.0,85.0],"opener":E.Pattern.SHELL_WAVE,"warning":1.27,"reach":3.80,"rest":1.03,"gate":2.66,"speed":[2.15,2.26,2.59],"damage":[11.0,12.2,15.8]},
		3:{"hp":[112.0,124.0,160.0],"opener":E.Pattern.CHANNEL_RING,"warning":1.24,"reach":4.80,"rest":1.25,"gate":1.91,"speed":[3.15,3.26,3.59],"damage":[14.0,15.2,18.8]},
		4:{"hp":[44.0,52.0,76.0],"opener":E.Pattern.DIAL_BEAM,"warning":1.48,"reach":8.90,"rest":0.89,"gate":2.47,"speed":[2.65,2.76,3.09],"damage":[10.0,11.2,14.8]},
		5:{"hp":[39.0,47.0,71.0],"opener":E.Pattern.FLOOD_DART,"warning":0.77,"reach":4.40,"rest":0.68,"gate":2.27,"speed":[4.15,4.26,4.59],"damage":[8.0,9.2,12.8]}
	}

func row_key(kind:int,power:int) -> String:
	return "%d:%d"%[kind,power]

func spawn(kind:int,power:int,profile:Variant=null) -> Node3D:
	var e:Node3D=E.new()
	root.add_child(e)
	e.position=Vector3.ZERO
	e.setup(victim,power,kind,1,profile)
	e.set_physics_process(false)
	return e

func measure_speed(e:Node3D) -> float:
	await physics_frame
	var before:=e.global_position
	e._physics_process(FRAME)
	return Vector2(e.global_position.x-before.x,e.global_position.z-before.z).length()/FRAME

func measure(kind:int,power:int,profile:Variant=null) -> Dictionary:
	var e:=spawn(kind,power,profile)
	var initial_delay:float=e._delay
	var wake_asleep:float=e._wake_distance(false)
	var wake_awake:float=e._wake_distance(true)
	var opener:int=e._choose_attack(3.0)
	var reach:float=e._attack_reach(opener)
	var speed:float=await measure_speed(e)
	e._begin_warn(opener,Vector3.BACK)
	var warning:float=e._clock
	e._finish_attack()
	var rest:float=e._clock
	var gate:float=e._delay
	var dealt:Array[float]=[]
	e.strike.connect(func(d:float):dealt.append(d))
	e._strike_once()
	var damage:=dealt[0] if dealt.size()==1 else -1.0
	var row:={
		"hp":e.max_health,
		"current_hp":e.health,
		"initial_delay":initial_delay,
		"opener":opener,
		"reach":reach,
		"speed":speed,
		"warning":warning,
		"rest":rest,
		"gate":gate,
		"damage":damage,
		"wake_asleep":wake_asleep,
		"wake_awake":wake_awake,
		"strike_count":dealt.size()
	}
	e.free()
	return row

func compare_standard_baseline(row:Dictionary,spec:Dictionary,power_index:int,label:String) -> void:
	close(float(row.hp),float(spec.hp[power_index]),label+" max HP")
	close(float(row.current_hp),float(spec.hp[power_index]),label+" current HP")
	close(float(row.initial_delay),0.45,label+" initial delay")
	check(int(row.opener)==int(spec.opener),label+" opener expected %d got %d"%[int(spec.opener),int(row.opener)])
	close(float(row.reach),float(spec.reach),label+" opener reach")
	close(float(row.speed),float(spec.speed[power_index]),label+" pursuit speed")
	close(float(row.warning),float(spec.warning),label+" opener warning")
	close(float(row.rest),float(spec.rest),label+" recovery rest")
	close(float(row.gate),float(spec.gate),label+" next-attack delay")
	check(int(row.strike_count)==1,label+" strike emitted exactly once")
	close(float(row.damage),float(spec.damage[power_index]),label+" strike damage")
	close(float(row.wake_asleep),52.0,label+" sleeping wake radius")
	close(float(row.wake_awake),66.0,label+" hysteresis wake radius")

func compare_exact_parity(actual:Dictionary,expected:Dictionary,label:String) -> void:
	for key in PARITY_KEYS:
		check(actual[key]==expected[key],label+" exact Standard parity for %s: default=%s explicit=%s"%[key,str(actual[key]),str(expected[key])])

func scaled_expectation(spec:Dictionary,kind:int,power_index:int,profile_id:String) -> Dictionary:
	var rules:=D.profile_for(profile_id)
	var hp_scale:=float(rules.get("boss_hp_mult" if kind==3 else "enemy_hp_mult",1.0))
	var damage_scale:=float(rules.get("boss_damage_mult" if kind==3 else "enemy_damage_mult",1.0))
	var speed_scale:=1.0 if kind==3 else float(rules.get("enemy_speed_mult",1.0))
	var gate_scale:=float(rules.get("recovery_mult",1.0))
	if kind in [1,4]: gate_scale*=float(rules.get("ranged_delay_mult",1.0))
	return {
		"hp":float(spec.hp[power_index])*hp_scale,
		"current_hp":float(spec.hp[power_index])*hp_scale,
		"initial_delay":0.45*float(rules.get("initial_delay_mult",1.0)),
		"opener":int(spec.opener),
		"reach":float(spec.reach),
		"speed":float(spec.speed[power_index])*speed_scale,
		"warning":float(spec.warning)*float(rules.get("telegraph_mult",1.0)),
		"rest":float(spec.rest)*float(rules.get("recovery_mult",1.0)),
		"gate":float(spec.gate)*gate_scale,
		"damage":float(spec.damage[power_index])*damage_scale,
		"wake_asleep":52.0*float(rules.get("wake_distance_mult",1.0)),
		"wake_awake":66.0*float(rules.get("wake_distance_mult",1.0)),
		"strike_count":1
	}

func compare_scaled(row:Dictionary,expected:Dictionary,label:String) -> void:
	close(float(row.hp),float(expected.hp),label+" scaled max HP")
	close(float(row.current_hp),float(expected.current_hp),label+" scaled current HP")
	close(float(row.initial_delay),float(expected.initial_delay),label+" scaled initial delay")
	check(int(row.opener)==int(expected.opener),label+" scaled opener remains unchanged")
	close(float(row.reach),float(expected.reach),label+" scaled reach remains unchanged")
	close(float(row.speed),float(expected.speed),label+" scaled pursuit speed")
	close(float(row.warning),float(expected.warning),label+" scaled warning")
	close(float(row.rest),float(expected.rest),label+" scaled recovery rest")
	close(float(row.gate),float(expected.gate),label+" scaled next-attack delay")
	check(int(row.strike_count)==1,label+" scaled strike emitted exactly once")
	close(float(row.damage),float(expected.damage),label+" scaled strike damage")
	close(float(row.wake_asleep),float(expected.wake_asleep),label+" scaled sleeping wake radius")
	close(float(row.wake_awake),float(expected.wake_awake),label+" scaled hysteresis wake radius")

func print_standard_row(label:String,row:Dictionary) -> void:
	print("%s: hp=%.2f opener=%d warn=%.2f reach=%.2f rest=%.2f gate=%.2f speed=%.2f damage=%.2f wake=%.1f/%.1f"%[label,float(row.hp),int(row.opener),float(row.warning),float(row.reach),float(row.rest),float(row.gate),float(row.speed),float(row.damage),float(row.wake_asleep),float(row.wake_awake)])

func charged_boss_damage(profile:Variant) -> float:
	var e:=spawn(3,3,profile)
	e._boss_phase_number=2
	e._begin_warn(E.Pattern.CHANNEL_RING,Vector3.BACK)
	var dealt:Array[float]=[]
	e.strike.connect(func(d:float):dealt.append(d))
	e._strike_once()
	var damage:=dealt[0] if dealt.size()==1 else -1.0
	e.free()
	return damage

func party_boss_health(profile:Variant,party_size:int) -> float:
	var e:=spawn(3,3,profile)
	# Re-setup with the same actor is deliberate: setup snapshots party size.
	e.setup(victim,3,3,party_size,profile)
	var hp:float=e.max_health
	e.free()
	return hp

func check_boss_edge_scaling() -> void:
	for profile_id in ["story","standard","survival"]:
		var rules:=D.profile_for(profile_id)
		var damage_scale:=float(rules.get("boss_damage_mult",1.0))
		close(charged_boss_damage(profile_id),18.4*damage_scale,profile_id+" charged boss damage scales the complete strike")
		close(party_boss_health(profile_id,2),188.0*float(rules.get("boss_hp_mult",1.0)),profile_id+" boss party HP keeps the baseline party rounding before scaling")

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	victim=Node3D.new()
	root.add_child(victim)
	victim.position=Vector3(30.0,0.0,0.0)
	await physics_frame
	var expected:=baseline()
	var standard_rows:Dictionary={}
	for kind in range(6):
		for power_index in STRENGTHS.size():
			var power:=STRENGTHS[power_index]
			var label:="%s s%d"%[E.TITLES[kind],power]
			# Dictionary input is the form future encounter wiring can pass down.
			var row:=await measure(kind,power,D.profile_for("standard"))
			standard_rows[row_key(kind,power)]=row
			compare_standard_baseline(row,expected[kind],power_index,label+" Standard")
			print_standard_row("Standard "+label,row)

	# The no-argument production and co-op replica path must remain exactly the
	# compatibility baseline; even movement-derived speed is compared with ==.
	for kind in range(6):
		for power in STRENGTHS:
			var default_row:=await measure(kind,power,null)
			var label:="%s s%d"%[E.TITLES[kind],power]
			compare_exact_parity(default_row,standard_rows[row_key(kind,power)],label)

	for profile_id in ["story","survival"]:
		var samples:Dictionary={}
		for kind in range(6):
			for power_index in STRENGTHS.size():
				var power:=STRENGTHS[power_index]
				var label:="%s %s s%d"%[profile_id.capitalize(),E.TITLES[kind],power]
				# String input is the compact form encounter wiring can broadcast.
				var row:=await measure(kind,power,profile_id)
				var scaled:=scaled_expectation(expected[kind],kind,power_index,profile_id)
				compare_scaled(row,scaled,label)
				if kind in [0,3] and power in [1,5]: samples[row_key(kind,power)]=row
		for power in [1,5]:
			print_standard_row(profile_id.capitalize()+" "+E.TITLES[0]+" s"+str(power),samples[row_key(0,power)])
			print_standard_row(profile_id.capitalize()+" "+E.TITLES[3]+" s"+str(power),samples[row_key(3,power)])
	var story_dictionary_row:=await measure(0,1,D.profile_for("story"))
	compare_scaled(story_dictionary_row,scaled_expectation(expected[0],0,0,"story"),"Story dictionary input Splice moth s1")
	var invalid_row:=await measure(0,1,"mythic")
	compare_exact_parity(invalid_row,standard_rows[row_key(0,1)],"unknown profile fallback Splice moth s1")
	check_boss_edge_scaling()
	victim.free()
	print("Echo characterization: ",checks," checks, ",fails," failures")
	quit(fails)
