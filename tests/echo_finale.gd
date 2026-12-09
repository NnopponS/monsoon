extends SceneTree
const E:=preload("res://src/core/echo.gd")
const PLAYER:=preload("res://src/core/player.gd")
const GE:=preload("res://src/systems/gear.gd")
const CONTROLS:=preload("res://src/systems/controls.gd")
const RPG:=preload("res://src/core/rpg.gd")
const FRAME:=1.0/60.0
var checks:=0
var fails:=0
var victim:Node3D
var stage:StaticBody3D

func check(valid:bool, label:String) -> void:
	checks+=1
	if not valid:
		fails+=1
		printerr("FAIL: ",label)

func spawn(kind:int,party:int,at:=Vector3.ZERO) -> Node3D:
	var e:=E.new()
	root.add_child(e)
	e.position=at
	e.setup(victim,3,kind,party)
	e.set_physics_process(false)
	return e

func _initialize() -> void:
	call_deferred("run")

func step(e:Node3D, ticks:int) -> void:
	for i in ticks:
		await physics_frame
		e._physics_process(FRAME)

func press_key(code:Key,down:bool)->void:
	var event:=InputEventKey.new()
	event.physical_keycode=code
	event.keycode=code
	event.pressed=down
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func dodge_inputs()->void:
	# Use the player input path inside a real marked lane. Keeping the enemy
	# still during the tell isolates direction from pursuit or damage balance.
	var p:=PLAYER.new()
	root.add_child(p)
	p.active=true
	# Persisted rebinding state may strip or remap keyboard input. Tests that
	# drive keys must reset every action to the full default event set AFTER
	# the player boot has run ensure_actions/restore_saved.
	for action: String in CONTROLS.ACTIONS:
		if not InputMap.has_action(action): continue
		InputMap.action_erase_events(action)
		for ev: InputEvent in CONTROLS.default_events(action):
			InputMap.action_add_event(action,ev)
	p.position=Vector3(16,.02,3)
	p.set_physics_process(false)
	var sentinel:=E.new()
	root.add_child(sentinel)
	sentinel.position=Vector3(16,0,0)
	sentinel.setup(p,1,4)
	sentinel.set_physics_process(false)
	await physics_frame
	sentinel._begin_warn(E.Pattern.DIAL_BEAM,Vector3.BACK)
	check(sentinel._inside_telegraph(p.position),"strafe starts inside the live marked beam")
	press_key(KEY_D,true)
	press_key(KEY_SHIFT,true)
	press_key(KEY_SHIFT,false)
	var start_at:=p.position
	for i in 10:
		await physics_frame
		p._physics_process(FRAME)
	press_key(KEY_D,false)
	check(p.position.x-start_at.x>1.0 and absf(p.position.z-start_at.z)<.05 and not sentinel._inside_telegraph(p.position),"holding D + Shift actually escapes sideways instead of dashing along the beam")
	var before:=p.dash_vec
	press_key(KEY_S,true)
	press_key(KEY_SHIFT,true);press_key(KEY_SHIFT,false)
	check(p.dash_vec.is_equal_approx(before),"a cooldown press cannot redirect an ongoing dash")
	p.last_dash=0.
	p.yaw=PI/2.
	press_key(KEY_SHIFT,true);press_key(KEY_SHIFT,false)
	press_key(KEY_S,false)
	check(p.dash_vec.is_equal_approx(Vector3.RIGHT),"backward keyboard dodge follows camera yaw")
	p.last_dash=0.
	p.yaw=0.
	p.touch_move=Vector2(-.6,.6)
	p.sprint() # same command as the HUD dash button
	check(p.dash_vec.is_equal_approx(Vector3(-1,0,1).normalized()),"touch diagonal dodge follows the held virtual stick without a speed bonus")
	p.touch_move=Vector2.ZERO
	p.last_dash=0.
	p.sprint()
	check(p.dash_vec.is_equal_approx(Vector3.FORWARD),"idle dodge keeps the forward fallback")
	p.last_dash=0.
	p.sprint(Vector2.RIGHT)
	check(p.dash_vec.is_equal_approx(Vector3.RIGHT),"controller stick still selects its own dash direction")
	sentinel.free()
	p.free()

func lost_patrol()->void:
	# The player runs the loop around a city block without editing the actor.
	# It must be possible to find the undefeated patrol at its original site.
	var walker:=Node3D.new()
	root.add_child(walker)
	var home:=Vector3(-53,.02,-20)
	var patrol:=E.new()
	root.add_child(patrol)
	patrol.position=home
	patrol.set_meta("region","market")
	patrol.set_meta("reward","market-test-row")
	patrol.setup(walker,1,0)
	patrol.set_physics_process(false)
	var payouts:Array[int]=[]
	patrol.defeated.connect(func(_at:Vector3,power:int):payouts.append(power))
	patrol.hit(7.)
	var wound:=patrol.health
	for tick in 1700:
		walker.position=patrol.position+Vector3.RIGHT*10.
		walker.position.y=.03
		await step(patrol,1)
		if patrol.position.x-home.x>69.:break
	check(patrol.position.x-home.x>69., "real pursuer can be led more than its entire wake radius away from its quest site")
	# Leave at normal walking speed, then circle back 140m north of the chase.
	for waypoint in [Vector3(31,.03,126),Vector3(-53,.03,126),home]:
		for tick in 1250:
			walker.position=walker.position.move_toward(waypoint,8.*FRAME)
			await step(patrol,1)
			if walker.position.distance_squared_to(waypoint)<.001:break
		if waypoint.z>120.:
			check(not patrol._wake and patrol.position.distance_to(home)<1., "while the player is far away the unclaimed actor waits at its own receiver")
	check(patrol.position.distance_to(home)<30. and patrol._wake, "abandoned patrol is recoverable at the original receiver, not frozen on a distant street")
	check(payouts.is_empty() and is_equal_approx(patrol.health,wound) and patrol.get_meta("reward")=="market-test-row", "return pays out nothing and preserves the original wounded echo")
	patrol.free()
	walker.free()

# The host may be the current target while another peer stands at the home
# receiver. Recall is deliberately solo-only until verified in a real room.
class RoomDouble extends RefCounted:
	var online:=false
	func host()->bool:return online
	func guest()->bool:return false
class RoomScene extends Node3D:
	var coop:=RoomDouble.new()

func recall_guards()->void:
	var room:=RoomScene.new()
	root.add_child(room)
	var traveller:=Node3D.new()
	room.add_child(traveller)
	var home:=Vector3(1,.03,-8)
	var parked:=home+Vector3.RIGHT*78.
	var awards:Array[int]=[]
	var strikes:Array[float]=[]
	var e:=E.new()
	room.add_child(e);e.position=home;e.set_meta("region","pump")
	e.setup(traveller,1,4);e.set_physics_process(false)
	e.defeated.connect(func(_p:Vector3,n:int):awards.append(n))
	e.strike.connect(func(d:float):strikes.append(d))
	e.position=parked
	e.hit(4.)
	traveller.position=home
	await step(e,1)
	check(e.position.distance_to(parked)<.5 and strikes.is_empty(),"never snap into a player who is already at the home receiver")
	await step(e,120)
	check(e.position.distance_to(home)<parked.distance_to(home)-2. and e.position.distance_to(home)>60.,"walk home in physical pursuit when the receiver is occupied")
	room.coop.online=true
	e.position=parked;e.hit(1.)
	traveller.position=home+Vector3.BACK*90.
	await step(e,1)
	check(e.position.distance_to(parked)<.5 and not e._wake,"host-targeted patrol never teleports onto another party member")
	room.coop.online=false
	e.hit(1.)
	var wounded:float=e.health
	await step(e,1)
	check(e.position.distance_to(home)<.5 and e._delay>=1.5 and awards.is_empty() and is_equal_approx(e.health,wounded),"unseen solo recall has a grace window, no healing and no rewards")
	var defeat_attempts:=0
	while awards.is_empty() and defeat_attempts<8:
		e.hit(e.max_health)
		defeat_attempts+=1
	check(awards.size()==1,"existing actor still pays its ordinary defeat reward exactly once")
	var boss:=E.new()
	room.add_child(boss);boss.position=home;boss.set_meta("region","finale")
	boss.setup(traveller,3,3);boss.set_physics_process(false)
	boss.hit(boss.max_health*.5);boss._enter_boss_second_phase()
	var hp_before:=boss.health
	boss.position=parked
	await step(boss,1)
	check(boss.position.distance_to(parked)<.5 and boss.boss_phase()==2 and is_equal_approx(boss.health,hp_before),"legacy boss position, wounded health, and phase are untouched by recall")
	for area_id:String in ["finale","far-shore-overload","unregistered"]:
		var wave_actor:=E.new()
		room.add_child(wave_actor);wave_actor.position=home
		wave_actor.set_meta("region",area_id)
		wave_actor.setup(traveller,1,0);wave_actor.set_physics_process(false)
		wave_actor.position=parked;wave_actor.hit(1.)
		await step(wave_actor,1)
		check(wave_actor.position.distance_to(parked)<.5 and not wave_actor._wake,"special or unregistered wave stays put: "+area_id)
	room.free()

func run() -> void:
	stage=StaticBody3D.new()
	root.add_child(stage)
	var col:=CollisionShape3D.new()
	var full:=BoxShape3D.new()
	full.size=Vector3(360,.2,360)
	col.position.y=-.1
	col.shape=full
	stage.add_child(col)
	victim=Node3D.new()
	root.add_child(victim)
	victim.position=Vector3(0,0,3)
	await physics_frame
	await physics_frame
	var hp:Array[float]=[]
	for size in [1,2,3,4,19]:
		var seeded:=spawn(3,size)
		hp.append(seeded.max_health)
		check(seeded.boss_phase()==1 and seeded.health==seeded.max_health,"boss starts in phase one at full health")
		seeded.free()
	check(hp==[136.0,188.0,234.0,272.0,272.0],"bounded per-party HP, solo unchanged")
	var kinds:=[0,1,2,4,5]
	var openers:=[E.Pattern.MOTH_DART,E.Pattern.REEL_MARK,E.Pattern.SHELL_WAVE,E.Pattern.DIAL_BEAM,E.Pattern.FLOOD_DART]
	for j in kinds.size():
		var solo:=spawn(kinds[j],1)
		var team:=spawn(kinds[j],4)
		check(solo.max_health==team.max_health and solo._choose_attack(3.0)==openers[j],"regular monster balance and unique opener unchanged")
		if kinds[j]==5:
			solo._cycle=1
			check(solo._choose_attack(3.0)==E.Pattern.FLOOD_FAN,"Ribbon still alternates its dart with a fan")
		solo.free()
		team.free()
	for size in [1,4]:
		var scaled:=spawn(3,size)
		var dealt:Array[float]=[]
		scaled.strike.connect(func(d:float):dealt.append(d))
		scaled._strike_once()
		check(dealt.size()==1 and is_equal_approx(dealt[0],16.4),"party size never increases damage")
		scaled.free()
	var boss:=spawn(3,2)
	await step(boss,4)
	var strikes:Array[float]=[]
	var phases:Array[Vector2]=[]
	boss.strike.connect(func(d:float):strikes.append(d))
	boss.boss_phase_changed.connect(func(p:int,safe:float):phases.append(Vector2(p,safe)))

	victim.position=boss.global_position+Vector3.BACK*3.0
	boss._begin_warn(E.Pattern.CHANNEL_RING,Vector3.BACK)
	check(boss._marker.visible and boss._attack_extent.x==5.0 and boss.boss_phase()==1,"phase-one opening ring")
	boss.hit(boss.max_health*.50)
	check(boss._attack_extent.x==5.0 and boss.boss_phase()==1 and phases.is_empty(),"mid-windup never expands or flips the displayed attack")
	victim.position=boss.global_position+Vector3.BACK*1.0
	await step(boss,3)
	check(strikes.is_empty(),"no wind-up damage")
	boss._clock=.004
	await step(boss,1)
	check(strikes.is_empty(),"phase-one ring really leaves its center safe")
	check(phases.size()==1 and int(phases[0].x)==2 and phases[0].y>=1.8,"one phase callout and guaranteed reset")
	check(boss.boss_phase()==2 and boss.boss_shift_active() and boss._mode==E.Move.REST,"phase II safely starts in rest")
	check(not boss._marker.visible and not boss._charge_band.visible and boss._lens.material_override==boss._boss_rest_bead,"shift pose indicates an opening, not danger")
	var quiet_at:Vector3=boss.global_position
	var before:float=boss.health
	boss.hit(4)
	check(is_equal_approx(before-boss.health,4.0),"no artificial invulnerability during phase breath")
	victim.position=boss.global_position+Vector3.BACK*4.2
	await step(boss,100)
	check(boss._mode==E.Move.REST and boss.boss_shift_active() and strikes.is_empty(),"phase breath persists for 100 actual physics ticks")
	check(Vector2(quiet_at.x,quiet_at.z).distance_to(Vector2(boss.global_position.x,boss.global_position.z))<.06,"boss cannot rush/track during safe reset")
	var guard:=0
	while boss._mode!=E.Move.WARN and guard<55:
		await step(boss,1)
		guard+=1
	check(guard<55 and boss._attack==E.Pattern.CHANNEL_RING and is_equal_approx(boss._attack_extent.x,6.20),"enraged pattern resumes with a visibly larger ring")
	check(not boss.boss_shift_active() and boss._charge_band.visible and phases.size()==1,"charge state resumes without repeating transition")
	check(boss._inside_telegraph(boss.global_position+Vector3.BACK*4.2) and not boss._inside_telegraph(boss.global_position+Vector3.BACK*2.7),"enraged inner safe edge remains honest")
	boss._clock=.004
	await step(boss,1)
	check(strikes.size()==1 and is_equal_approx(strikes[0],18.4),"standing in lit ring strikes once")
	var cooldown:=float(RPG.new().stats().pulse_cooldown)*float(GE.ITEMS.lantern.factor)
	check(boss._mode==E.Move.REST and boss._clock>cooldown and not boss._marker.visible,"phase-two recovery fits slowest base tool cooldown")
	await step(boss,5)
	check(strikes.size()==1,"no repeat damage during cooldown")

	victim.position=boss.global_position+Vector3.BACK*3.8
	var cadence:Array[int]=[]
	for _n in 3:
		var next:int=boss._choose_attack(3.8)
		cadence.append(next)
		boss._begin_warn(next,Vector3.BACK)
		check(boss._marker.visible and boss._clock>=1.10,"every repeat has a separate full tell")
		boss._finish_attack()
	check(cadence==[E.Pattern.CHANNEL_RUSH,E.Pattern.CHANNEL_RUSH,E.Pattern.CHANNEL_RING],"phase two ring→rush→rush")
	var launch:Vector3=boss.global_position
	boss._begin_warn(E.Pattern.CHANNEL_RUSH,Vector3.BACK)
	victim.position=launch+Vector3(1.65,0,3.4)
	boss._clock=.004
	await step(boss,30)
	check(strikes.size()==1 and boss.global_position.distance_to(launch)>.80,"sidestep avoids a rushing boss in live physics")

	var replica:=spawn(3,1,Vector3(4,0,-4))
	replica._mode=E.Move.REST
	replica.apply_boss_phase(2,true)
	replica._animate(FRAME)
	check(replica.boss_phase()==2 and replica.boss_shift_active() and replica._lens.material_override==replica._boss_rest_bead,"replica reads shared recovery pose")
	check(replica.health==replica.max_health and replica._boss_phase_number==1,"replica metadata never changes authority or HP")
	replica.free()

	await recall_guards()
	await lost_patrol()
	await dodge_inputs()
	victim.free()
	boss._physics_process(FRAME)
	boss.free()
	stage.free()
	print("Echo finale: ",checks," checks, ",fails," failures")
	quit(fails)
