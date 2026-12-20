extends SceneTree
## Isolated native integration test: the main chapter tests separately walk to the pier.
## Sample two full tape loops and exercise the same modal/input handlers as the player.
var g
var checks:=0
var errors:=0
func _initialize():call_deferred("run")
func ck(v:bool,label:String):
	checks+=1
	if not v:errors+=1;push_error(label)
func key(code:Key):
	var e:=InputEventKey.new();e.keycode=code;e.pressed=true
	g._input(e)
func pad(code:JoyButton):
	var e:=InputEventJoypadButton.new();e.button_index=code;e.pressed=true
	g._input(e)
func run():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	await physics_frame
	ck(not g.recorder_view.drawn,"cover has no tape rig")
	g.act("ask");ck(g.page=="cover","hidden dialogue blocked")
	g.act("begin");await preload("res://tests/support/ch1_enter_market.gd").proceed(g)
	pad(JOY_BUTTON_START);ck(g.page=="pause","controller pause")
	g.act("settings");g.act("sound");ck(g.page=="settings" and not g.knock_audio,"local knock audio silenced")
	pad(JOY_BUTTON_B);pad(JOY_BUTTON_B);ck(not g.ui.modal,"controller resume")
	# Set up just the timeline; no input shortcuts in the game change this stage.
	g.inv.stage="listen"
	g.sheet("tune")
	ck(g.recorder_view.drawn,"tuning draws original device")
	var elapsed:=0.0
	for loop in 2:
		for row in [[0.01,1,0],[0.36,1,1],[0.68,1,2],[1.45,2,0],[1.72,2,1],[2.50,3,0],[2.77,3,1],[3.08,3,2],[3.41,3,3]]:
			var end:float=5.0*loop+row[0]
			g.update_knocks(end-elapsed);elapsed=end
			ck(g.knock_group()==row[1] and g.knocks_in_group()==row[2],"knock at "+str(end))
			ck(str(row[2]) in g.ui.eyebrow.text,"live numeric feedback at "+str(end))
	ck(not g.synth.playing,"silent play shows all cues without audio")
	key(KEY_KP_2);ck(g.inv.pulse_index==1,"numpad entry accepted")
	g.act("band01");g.act("band12");g.act("band0");g.act("meet");g.act("restart")
	ck(g.page=="tune" and g.inv.pulse_index==1 and g.inv.attempts==0,"malformed events ignored")
	key(KEY_ESCAPE);ck(not g.recorder_view.drawn and not g.ui.modal,"Esc stows recorder")
	g.act("band2");ck(g.inv.pulse_index==1,"stowed recorder rejects inputs")
	g.p.global_position=g.marks.ghost.global_position+Vector3(0,0.01,1.2)
	g.p.face(g.marks.ghost.global_position)
	g.interact()
	# the ghost encounter plays its canon beat before the tuner opens — a player
	# presses through the dialogue; the fixture must do the same instead of
	# expecting the sheet in zero frames (audit: fixture-vs-play investigation)
	for i in 30:
		if g.page!="canon":break
		var c:Button=g.ui.buttons.get_child(0) if g.ui.buttons.get_child_count()>0 else null
		if c==null:break
		c.pressed.emit()
		await process_frame
	ck(g.page=="tune" and g.recorder_view.drawn and g.inv.pulse_index==1,"re-enter resumes")
	key(KEY_3);ck(g.inv.pulse_index==0 and g.inv.attempts==1 and g.knocks_in_group()==0,"wrong input resets playback and progress")
	key(KEY_2);key(KEY_1);key(KEY_KP_3)
	ck(g.inv.stage=="rally" and not g.recorder_view.drawn,"2-1-3 stows recorder and releases spirit")
	print("Chapter recorder controls & waveform: ",checks," checks, ",errors," failed")
	quit(1 if errors else 0)
