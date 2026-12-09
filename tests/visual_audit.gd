extends SceneTree

const CA:=preload("res://src/story/cinematic_actors.gd")
const AV:=preload("res://src/systems/coop_avatar.gd")
const ROLE:=preload("res://src/systems/classes.gd")
const ECHO:=preload("res://src/core/echo.gd")
const NPCS:=preload("res://src/world/village_npcs.gd")
const MERCHANT:=preload("res://src/world/merchant.gd")
const INSTRUMENT:=preload("res://src/systems/instrument.gd")

var out_dir:="build/evidence/visual-audit"
var report:Dictionary={"version":1,"samples":[],"comparisons":[],"captures":[],"warnings":[]}
var failures:=0
var checks:=0

func _initialize()->void:
	run.call_deferred()

func check(ok:bool,label:String)->void:
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL: ",label)

func warn(label:String)->void:
	report.warnings.append(label)
	printerr("VISUAL AUDIT WARNING: ",label)

func a3(v:Vector3)->Array:
	return [snappedf(v.x,.0001),snappedf(v.y,.0001),snappedf(v.z,.0001)]

func q4(q:Quaternion)->Array:
	return [snappedf(q.x,.00001),snappedf(q.y,.00001),snappedf(q.z,.00001),snappedf(q.w,.00001)]

func quat(a:Array)->Quaternion:
	return Quaternion(float(a[0]),float(a[1]),float(a[2]),float(a[3]))

func vec(a:Array)->Vector3:
	return Vector3(float(a[0]),float(a[1]),float(a[2]))

func skeleton_of(node:Node)->Skeleton3D:
	if node is Skeleton3D:return node
	if node!=null:
		var direct:Variant=node.get("body")
		if direct is Skeleton3D:return direct
		var queue:Array=[node]
		while not queue.is_empty():
			var cur:Node=queue.pop_front()
			for child:Node in cur.get_children():
				if child is Skeleton3D:return child
				if child is Node3D:queue.append(child)
	return null

func sample_actor(id:String,node:Node3D)->Dictionary:
	var skeleton:=skeleton_of(node)
	var bones:Dictionary={}
	if is_instance_valid(skeleton):
		for i in skeleton.get_bone_count():
			var name:=skeleton.get_bone_name(i)
			bones[name]={"rotation":q4(skeleton.get_bone_pose_rotation(i)),"position":a3(skeleton.get_bone_pose_position(i))}
	return {
		"id":id,
		"position":a3(node.position),
		"rotation":a3(node.rotation),
		"scale":a3(node.scale),
		"visible":node.visible,
		"bone_count":skeleton.get_bone_count() if is_instance_valid(skeleton) else 0,
		"bones":bones
	}

func actor_motion(before:Dictionary,after:Dictionary)->Dictionary:
	var total:=0.0
	var maximum:=0.0
	var count:=0
	var positional:=0.0
	var before_bones:Dictionary=before.get("bones",{})
	var after_bones:Dictionary=after.get("bones",{})
	for name:String in before_bones.keys():
		if not after_bones.has(name):continue
		var qa:=quat(before_bones[name].rotation)
		var qb:=quat(after_bones[name].rotation)
		var angle:=absf(qa.angle_to(qb))
		var shift:=vec(before_bones[name].position).distance_to(vec(after_bones[name].position))
		total+=angle
		maximum=maxf(maximum,angle)
		positional=maxf(positional,shift)
		count+=1
	return {
		"actor":str(after.get("id","")),
		"bone_delta_total":snappedf(total,.0001),
		"bone_delta_max":snappedf(maximum,.0001),
		"bone_position_delta_max":snappedf(positional,.0001),
		"bones_compared":count,
		"root_delta":snappedf(vec(before.position).distance_to(vec(after.position)),.0001),
		"yaw_delta":snappedf(absf(wrapf(float(after.rotation[1])-float(before.rotation[1]),-PI,PI)),.0001)
	}

func compare_sample_rows(suite:String,id:String,rows:Array)->void:
	for i in range(1,rows.size()):
		var before_actors:Array=rows[i-1].actors
		var after_actors:Array=rows[i].actors
		var by_id:Dictionary={}
		for actor:Dictionary in before_actors:by_id[str(actor.id)]=actor
		for actor:Dictionary in after_actors:
			if not by_id.has(str(actor.id)):continue
			var motion:=actor_motion(by_id[str(actor.id)],actor)
			motion["suite"]=suite
			motion["target"]=id
			motion["from_time"]=rows[i-1].time
			motion["to_time"]=rows[i].time
			report.comparisons.append(motion)

func capture(name:String)->String:
	if DisplayServer.get_name()=="headless":return ""
	for i in 2:await process_frame
	await RenderingServer.frame_post_draw
	var im:=root.get_texture().get_image()
	if im.is_empty():return ""
	var path:=out_dir.path_join(name+".png")
	if im.save_png(path)==OK:
		report.captures.append(path)
		return path
	warn("could not save capture "+name)
	return ""

func stage_light(stage:Node3D,camera_at:Vector3,look_at:Vector3)->void:
	var world_environment:=WorldEnvironment.new()
	var environment:=Environment.new()
	environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color=Color("#8fa4ad")
	environment.ambient_light_energy=.58
	world_environment.environment=environment
	stage.add_child(world_environment)
	var cam:=Camera3D.new()
	stage.add_child(cam)
	cam.position=camera_at
	cam.look_at(look_at,Vector3.UP)
	cam.fov=43.0
	cam.current=true
	var key:=DirectionalLight3D.new()
	stage.add_child(key)
	key.rotation_degrees=Vector3(-42,138,0)
	key.light_energy=1.45
	var fill:=OmniLight3D.new()
	stage.add_child(fill)
	fill.position=Vector3(-3,2.5,-2.5)
	fill.light_energy=2.2
	fill.omni_range=12.0
	var floor:=MeshInstance3D.new()
	var plane:=PlaneMesh.new()
	plane.size=Vector2(30,30)
	floor.mesh=plane
	floor.position.y=-.04
	var surface:=StandardMaterial3D.new()
	surface.albedo_color=Color("#263235")
	surface.roughness=.9
	floor.material_override=surface
	stage.add_child(floor)

func audit_party()->void:
	var stage:=Node3D.new()
	root.add_child(stage)
	stage_light(stage,Vector3(1.2,2.35,-6.8),Vector3(0,.95,0))
	var roles:Array=["listener","keeper","warden","runner"]
	for i in roles.size():
		var id:String=roles[i]
		var spec:Dictionary=ROLE.get_role(id)
		var avatar:Node3D=AV.new()
		stage.add_child(avatar)
		avatar.position=Vector3(float(i)*1.25-1.9,0,0)
		avatar.build("audit_"+id,Color(str(spec.color)),"cast",id)
		avatar.set_process(false)
		if is_instance_valid(avatar.get("title")):avatar.title.visible=false
		var before:=sample_actor(id,avatar)
		for tick in 24:avatar.body.animate_gait(.016,5.8+float(i)*.35)
		avatar.body.force_update_all_bone_transforms()
		var after:=sample_actor(id,avatar)
		var motion:=actor_motion(before,after)
		motion.suite="party_rig"
		motion.target=id
		motion.from_time=0.0
		motion.to_time=.384
		report.comparisons.append(motion)
		check(motion.bone_delta_max>.05,"party gait moves bones for "+id)
	report.samples.append({"suite":"party_rig","id":"lineup","time":0.0,"actors":[]})
	await capture("party-lineup")
	stage.queue_free()
	await process_frame

func audit_echoes()->void:
	var stage:=Node3D.new()
	root.add_child(stage)
	stage_light(stage,Vector3(0,3.1,-9.5),Vector3(0,.8,0))
	for kind in 6:
		var enemy:Node3D=ECHO.new()
		stage.add_child(enemy)
		enemy.position=Vector3(float(kind)*1.7-4.25,0,0)
		enemy.setup(null,1,kind)
		enemy.set_physics_process(false)
		enemy._phase=.23
		enemy._animate(.016)
		var before:=sample_actor(ECHO.TITLES[kind],enemy)
		enemy._phase=1.71
		enemy._animate(.26)
		var after:=sample_actor(ECHO.TITLES[kind],enemy)
		var motion:=actor_motion(before,after)
		motion.suite="echo_model"
		motion.target=str(kind)
		motion.from_time=.23
		motion.to_time=1.97
		report.comparisons.append(motion)
		check(motion.bone_delta_max>.02,"echo procedural pose moves bones kind "+str(kind))
	await capture("echo-lineup")
	stage.queue_free()
	await process_frame

func audit_npcs()->void:
	var stage:=Node3D.new()
	root.add_child(stage)
	stage_light(stage,Vector3(0,2.35,-9.8),Vector3(0,.92,.35))
	for child:Node in stage.get_children():
		if child is Camera3D:child.fov=58.0
	var key_light:=OmniLight3D.new()
	stage.add_child(key_light)
	key_light.position=Vector3(0,2.4,-3.8)
	key_light.light_energy=2.4
	key_light.omni_range=12.0
	var factory:Node3D=NPCS.new()
	stage.add_child(factory)
	factory.build()
	var ids:Array=factory.ORDER.duplicate()
	for extra:String in NPCS.EXTRA_TITLES.keys():
		if not ids.has(extra):ids.append(extra)
	ids.sort()
	for i in ids.size():
		var id:String=ids[i]
		var person:Node3D=factory.ensure_actor(id)
		if not is_instance_valid(person):continue
		person.visible=true
		var row:=int(i/10)
		var col:=i%10
		person.position=Vector3(float(col)*1.05-4.75,0,float(row)*1.25)
		person.rotation.y=0.0
		factory._phase=1.0+float(i)*.13
		factory._animate(id,.016,true)
		var before:=sample_actor(id,person)
		factory._phase=2.2+float(i)*.13
		factory._animate(id,.35,true)
		var after:=sample_actor(id,person)
		var motion:=actor_motion(before,after)
		motion.suite="village_npc"
		motion.target=id
		motion.from_time=1.0
		motion.to_time=2.2
		report.comparisons.append(motion)
		check(motion.bone_delta_max>.01,"NPC ambient pose moves bones for "+id)
	await capture("village-npc-lineup")
	stage.queue_free()
	await process_frame

func audit_merchant()->void:
	var stage:=Node3D.new()
	root.add_child(stage)
	stage_light(stage,Vector3(1.4,2.1,-3.8),Vector3(0,1.05,0))
	var mali:Node3D=MERCHANT.new()
	stage.add_child(mali)
	mali.rotation.y=PI
	mali.set_process(false)
	mali._t=.1
	mali._process(0.0)
	var before:=sample_actor("mali",mali)
	mali._t=2.6
	mali._process(0.0)
	var after:=sample_actor("mali",mali)
	var motion:=actor_motion(before,after)
	motion.suite="merchant"
	motion.target="mali"
	motion.from_time=.1
	motion.to_time=2.6
	report.comparisons.append(motion)
	check(motion.bone_delta_max>.03,"merchant activity moves bones")
	await capture("merchant-mali")
	stage.queue_free()
	await process_frame

func audit_tools()->void:
	var stage:=Node3D.new()
	root.add_child(stage)
	stage_light(stage,Vector3(0,1.15,-3.4),Vector3(0,.55,0))
	var tool_ids:Array=["recorder","bell","lantern","thread"]
	for i in tool_ids.size():
		var id:String=tool_ids[i]
		var tool:Node3D=INSTRUMENT.new()
		stage.add_child(tool)
		tool.offset=Vector3(float(i)*.76-1.14,.58,0)
		tool.position=tool.offset
		tool.rotation=Vector3(-.12,.22,0)
		tool.scale=Vector3.ONE*2.25
		if id!="recorder":tool.change_tool(id,Color("#92e0cd"))
		tool.flash()
		tool.tick(.016,5.0,82.0)
		var before:=sample_actor(id,tool)
		tool.tick(.20,5.0,82.0)
		var after:=sample_actor(id,tool)
		var motion:=actor_motion(before,after)
		motion.suite="first_person_tool"
		motion.target=id
		motion.from_time=.016
		motion.to_time=.216
		report.comparisons.append(motion)
		check(motion.root_delta>.001 or motion.bone_delta_max>.005 or tool.pulse_t<1.0,"tool viewmodel animates for "+id)
	await capture("tool-viewmodels")
	stage.queue_free()
	await process_frame

func audit_cinematics(game:Node3D)->void:
	if not is_instance_valid(game.film):
		game.film=load("res://src/story/cinematic.gd").new()
		game.add_child(game.film)
		game.film.finished.connect(game._film_ended)
		game.film.skip_guard=game._request_film_skip
	var kinds:Array=["intro","market","school","pump","tower","last_tape","ending","ending_reply"]
	for kind:String in kinds:
		game._film(kind,"play")
		await process_frame
		await process_frame
		if not is_instance_valid(game.film) or not game.film.running:
			warn("film did not start: "+kind)
			continue
		game.film.set_process(false)
		var rows:Array=[]
		for fraction in [.025,.08,.12,.30,.55,.82]:
			var at:float=float(game.film.total_duration)*fraction
			game.film.elapsed=at
			game.film._stage()
			await process_frame
			var actors:Array=[]
			if is_instance_valid(game.film._actors):
				for actor_id:String in game.film._actors._actors.keys():
					var actor:Dictionary=game.film._actors._actors[actor_id]
					if is_instance_valid(actor.node):
						var row:=sample_actor(actor_id,actor.node)
						var active:Array=[]
						for track:Dictionary in game.film._actors._active_tracks(actor_id,at):active.append(str(track.get("animation","")))
						row["active_animations"]=active
						actors.append(row)
			var capture_path:=await capture("cinematic-%s-%02d"%[kind,int(fraction*100.0)])
			var line_ids:Array=[]
			if is_instance_valid(game.film._actors):
				for line:Dictionary in game.film._actors.active_lines:line_ids.append(str(line.get("actor",""))+"->"+str(line.get("listener","")))
			rows.append({"suite":"cinematic","id":kind,"time":snappedf(at,.001),"capture":capture_path,"active_lines":line_ids,"actors":actors})
		report.samples.append_array(rows)
		compare_sample_rows("cinematic",kind,rows)
		check(rows.size()==6 and not rows[0].actors.is_empty(),"cinematic cast sampled for "+kind)
		var max_motion:=0.0
		for row in report.comparisons.slice(report.comparisons.size()-max(1,(rows.size()-1)*rows[0].actors.size()),report.comparisons.size()):
			max_motion=maxf(max_motion,float(row.get("bone_delta_max",0.0))+float(row.get("root_delta",0.0)))
		check(max_motion>.01,"cinematic has measurable motion for "+kind)
		var opening_root_motion:=0.0
		for actor_row:Dictionary in rows[0].actors:
			for next_row:Dictionary in rows[1].actors:
				if str(next_row.id)==str(actor_row.id):
					opening_root_motion=maxf(opening_root_motion,float(actor_motion(actor_row,next_row).root_delta))
		check(opening_root_motion>.12,"cast visibly walks into opening blocking for "+kind)
		game.film.skip()
		await process_frame
		await process_frame

func write_report()->void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out_dir))
	var f:=FileAccess.open(out_dir.path_join("visual-audit.json"),FileAccess.WRITE)
	if f!=null:
		f.store_string(JSON.stringify(report,"  "))
		f.close()
	else:
		warn("could not write visual audit JSON")

func run()->void:
	if OS.get_environment("MONSOON_VISUAL_AUDIT")!="":out_dir=OS.get_environment("MONSOON_VISUAL_AUDIT")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out_dir))
	root.size=Vector2i(1280,720)
	await process_frame
	await audit_party()
	await audit_echoes()
	await audit_npcs()
	await audit_merchant()
	await audit_tools()
	var game:Node3D=load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	await process_frame
	game.rpg.save_path="user://visual-audit-%d.json"%OS.get_process_id()
	var boot_deadline:=Time.get_ticks_msec()+30000
	while not game.boot_complete and Time.get_ticks_msec()<boot_deadline:await process_frame
	check(game.boot_complete,"main scene completes graphical boot")
	game._new(true)
	game.player.set_physics_process(false)
	await audit_cinematics(game)
	game.queue_free()
	for i in 6:await process_frame
	write_report()
	print("VISUAL AUDIT checks=",checks," failures=",failures," comparisons=",report.comparisons.size()," captures=",report.captures.size()," warnings=",report.warnings.size())
	quit(1 if failures else 0)
