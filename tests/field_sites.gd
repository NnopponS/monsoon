extends SceneTree

var count := 0
var failures := 0

func _initialize() -> void:
	call_deferred("run")

func check(result: bool, description: String) -> void:
	count+=1
	if not result:
		failures+=1
		printerr("FAIL: "+description)

func run() -> void:
	var g=load("res://main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	g.rpg.save_path="user://field-sites-test-"+str(OS.get_process_id())+".json"
	g._new()
	check(is_instance_valid(g.areas),"stage scene exists")
	if not is_instance_valid(g.areas):
		g.queue_free()
		quit(1)
		return
	check(g.areas.SITES.size()==20,"exactly 20 independent authored sites")
	var ids: Dictionary={}
	for s in g.areas.SITES:
		var id:=String(s.id)
		check(not ids.has(id),id+" has an independent id")
		ids[id]=true
		var o: Array=g.nodes.filter(func(n): return n.id==id and n.kind=="survey")
		check(o.size()==1,id+" has an in-world entrance")
		g.player.position=Vector3(s.position)+Vector3.UP
		g._interact()
		check(g.active_area==id,id+" launches from its real interaction")
		check(g._alive_at(id)==s.foes.size(),id+" gets its authored encounters")
		for e in g.live.duplicate():
			if is_instance_valid(e) and e.get_meta("area","")==id and not e.get_meta("dead",false):
				for attempt in 8:
					if not is_instance_valid(e) or e.get_meta("dead",false) or e.hit(1000.0):break
		if s.kind in ["sequence","collect"]:
			for i in range(s.stations.size()):
				g.player.position=g.areas.station_position(id,i)+Vector3.UP
				g._interact()
		elif s.kind=="defend":
			g.player.position=Vector3(s.position)+Vector3.UP
			for step in range(ceil(float(s.hold)*5)+2):
				g._process(0.2)
		var progress: Dictionary=g.progress.districts[id]
		check(progress.get("done",false),id+" can reach completed status")
		check(g.active_area.is_empty(),id+" releases control after completion")
		await process_frame
	g._write()
	var before: Dictionary=g.progress.districts.duplicate(true)
	g._title()
	g._continue()
	var stable: bool=g.progress.districts.size()==before.size()
	for id in before:
		var a: Dictionary=before[id]
		var b: Dictionary=g.progress.districts.get(id,{})
		stable=stable and bool(b.get("done",false))==bool(a.done) and int(b.get("kills",-1))==int(a.kills) and int(b.get("bits",-1))==int(a.bits) and is_equal_approx(float(b.get("held",-1)),float(a.held))
	check(stable,"site progression survives load and world rebuild")
	g.queue_free()
	await process_frame
	print("Godot sites: ", count," checks, ",failures," failures")
	quit(1 if failures else 0)
