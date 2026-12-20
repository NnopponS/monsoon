extends SceneTree
## Milestone B benchmark harness: frame-time traces per quality preset at key locations.
## Run with rendering (NOT headless dummy). Device traces belong on real hardware.
var g
var current_key=""
var frame_times=[]
var last_ticks=0

func _initialize():
	call_deferred("run")

func _process(_dt):
	if current_key!="":
		var now=Time.get_ticks_usec()
		if last_ticks>0:
			frame_times.append((now-last_ticks)/1000.0)
		last_ticks=now
	return false

func measure(key,duration_sec=4.0):
	current_key=key
	frame_times=[]
	last_ticks=0
	var end=Time.get_ticks_msec()+int(duration_sec*1000.0)
	while Time.get_ticks_msec()<end:
		await process_frame
	current_key=""
	var result={"avg":0.0,"p95":0.0,"n":frame_times.size()}
	if frame_times.size()>0:
		frame_times.sort()
		var avg=0.0
		for f in frame_times:
			avg+=f
		result["avg"]=avg/frame_times.size()
		result["p95"]=frame_times[int(frame_times.size()*0.95)]
	return result

func run():
	preload("res://tests/profile_guard.gd").enforce(self)
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	await physics_frame
	g.act("begin")
	await preload("res://tests/support/ch1_enter_market.gd").proceed(g)
	var spots={
		"market_lane":Vector3(0.0,0.1,5.0),
		"village_row":Vector3(-8.0,0.1,20.0),
		"outskirts_temple":Vector3(11.8,0.1,49.5),
		"pier":Vector3(-7.5,0.1,-14.0),
		"chamber":Vector3(-7.0,-2.0,-2.0),
	}
	var rows=["preset,location,avg_ms,p95_ms,frames"]
	for q in [0,1,2]:
		g.quality_step=q
		g.apply_quality()
		for spot_name in spots:
			g.p.global_position=spots[spot_name]
			for i in 10:
				await process_frame
			var r=await measure("%s_q%d"%[spot_name,q])
			rows.append("%d,%s,%.2f,%.2f,%d"%[q,spot_name,r["avg"],r["p95"],r["n"]])
			print(rows[-1])
	g.quality_step=1
	g.apply_quality()
	var f=FileAccess.open("user://benchmark_trace.csv",FileAccess.WRITE)
	f.store_string("\n".join(rows)+"\n")
	f.close()
	print("BENCH: trace written")
	quit(0)
