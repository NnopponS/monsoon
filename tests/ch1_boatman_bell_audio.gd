extends SceneTree
## Local M05 state/position fixture; not a second chapter traversal.
var total:=0
var failures:=0
func ck(v:bool,k:String):
	total+=1
	if not v:failures+=1;printerr("FAIL ",k)
func _initialize():call_deferred("run")
func run():
	var g=load("res://main.tscn").instantiate();root.add_child(g);await process_frame
	var source:=g.boatman_view.find_child("RecordedBellStrike",true,false) as AudioStreamPlayer3D
	ck(source!=null,"parented positional recorded strike")
	if not source:print("M05 recorded bell RED: missing source");quit(1);return
	ck(source.get_parent()==g.boatman_view.bell_pivot,"attached to actual visible swinging bell")
	ck(source.stream is AudioStreamOggVorbis and source.stream.resource_path=="res://assets/ch1_boatman/brass_bell_strike.ogg","actual sampled recording")
	ck(source.max_polyphony==1 and not source.autoplay and not source.playing,"one quiet source, no ambient")
	g.inv.stage="fight";g.boatman.begin();g.reopen_world()
	g.p.global_position=g.boatman_view.to_global(Vector3(1.15,.02,2.35))
	for i in 30:await physics_frame
	ck(g.can_reach_post(),"real rays and floor beside bell")
	g.combat_action("bell")
	ck(g.boatman.outcome=="early" and not source.playing,"physically close but an early input never sounds")
	for _i in 520:
		await physics_frame
		if g.boatman.phase=="recovery":break
	g.knock_audio=true;g.combat_action("bell")
	ck(g.boatman.interrupts==1 and source.playing,"an accepted strike starts the recorded sound")
	var played:int=g.boatman.interrupts
	g.combat_action("bell");ck(g.boatman.interrupts==played and source.max_polyphony==1,"spam cannot stack accepted bell events")
	if OS.get_environment("MONSOON_BELL_MIX")!="":
		await capture_mix()
	source.stop()
	g.knock_audio=false
	for _i in 520:
		await physics_frame
		if g.boatman.phase=="recovery":break
	g.combat_action("bell")
	ck(g.boatman.interrupts==2 and not source.playing,"muted acceptance still advances independent of audio")
	print("M05 recorded bell guard: ",total-failures,"/",total)
	quit(1 if failures else 0)

func capture_mix():
	var cap:=AudioEffectCapture.new();cap.buffer_length=3.0;AudioServer.add_bus_effect(0,cap)
	for i in 45:await process_frame
	var frames:=cap.get_frames_available()
	var data:=cap.get_buffer(frames)
	var peak:=0.;var energy:=0.
	var pcm:=PackedByteArray();pcm.resize(data.size()*4)
	for i in data.size():
		peak=maxf(peak,maxf(absf(data[i].x),absf(data[i].y)))
		energy+=data[i].length_squared()
		pcm.encode_s16(i*4,roundi(clampf(data[i].x,-1,1)*32767));pcm.encode_s16(i*4+2,roundi(clampf(data[i].y,-1,1)*32767))
	var wav:=AudioStreamWAV.new();wav.format=AudioStreamWAV.FORMAT_16_BITS;wav.stereo=true;wav.mix_rate=int(AudioServer.get_mix_rate());wav.data=pcm
	wav.save_to_wav(OS.get_environment("MONSOON_BELL_MIX"))
	AudioServer.remove_bus_effect(0,AudioServer.get_bus_effect_count(0)-1)
	print("Actual positional Master capture: ",frames," stereo frames, peak ",peak," RMS ",sqrt(energy/max(1,2*frames)))
	ck(frames>5000 and peak>.002 and peak<.94,"accepted strike is present in actual unclipped stereo output")
