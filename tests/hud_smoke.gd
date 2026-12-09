extends SceneTree
## Exercises visible Godot Controls through the HUD's normal screen/status API.
const HUD=preload("res://src/core/hud.gd")
var failures:=0
var checks:=0
func _initialize() -> void:
	verify.call_deferred()
func expect(value: bool, description: String) -> void:
	checks+=1
	if not value:
		failures+=1
		printerr("FAIL: ",description)
func visible_label_text(branch: Node) -> String:
	var output:=""
	for n in branch.find_children("*","Label",true,false):
		if n.is_visible_in_tree(): output+=n.text+"\n"
	return output
func verify() -> void:
	var hud:=HUD.new()
	root.add_child(hud)
	hud.show_screen("play")
	hud.set_status({"hp":51.0,"max_hp":120.0,"energy":67.0,"max_energy":100.0,"level":2,"sp":3,"equipped":"Recorder","role":"Archivist","region":"Lower landing","objective":"Find Fon's tape","hint":"E to investigate","heading":0.0,"position":Vector3(0.,0.,12.),"markers":[{"id":"landing","position":Vector3(0.,0.,5.)}],"roads":[[Vector3.ZERO,Vector3(0.,0.,12.),5.0,true]],"canals":[]})
	await process_frame
	await process_frame
	var field:=visible_label_text(hud.field)
	expect("Find Fon's tape" in field and "E to investigate" in field,"live mission and contextual interaction remain")
	expect("Health  51" in field and "Signal  67" in field,"live short labels show current values")
	expect(is_equal_approx(hud.health.value,42.5) and is_equal_approx(hud.focus.value,67.),"meters use current maxima")
	var boxed_outside_party:=0
	for panel in hud.field.find_children("*","PanelContainer",true,false):
		if not hud.party_strip.is_ancestor_of(panel):boxed_outside_party+=1
	expect(boxed_outside_party==0,"gameplay labels have no backing boxes outside party vitals")
	expect(hud.reticle.targeted,"sight responds to the exact focused interaction label")
	hud.set_status({"hint":""})
	expect(not hud.prompt_text.is_visible_in_tree() and not hud.reticle.targeted,"looking away clears the actionable prompt")
	hud._process(8.)
	expect(hud.objective_text.is_visible_in_tree() and hud.field_request.modulate.a<0.6 and not hud.field_vitals.is_visible_in_tree(),"safe exploration keeps a dim objective while resource clutter clears")
	hud.set_status({"field_threat":true,"field_objective_live":true})
	expect(hud.objective_text.is_visible_in_tree() and hud.field_vitals.is_visible_in_tree(),"combat keeps instruction and resource strips visible")
	hud.set_status({"field_threat":false,"field_objective_live":false,"hp":26.0,"energy":10.0,"cell_capacity":5,"cell_shots":0})
	hud._process(8.)
	expect(hud.vital_text.is_visible_in_tree() and hud.cell_meter_text.is_visible_in_tree(),"critical health and an empty cell stay legible without combat")
	hud.set_status({"hp":51.0,"energy":67.0,"cell_shots":3})
	expect("Lower landing" not in field and "Recorder" not in field and "talent points" not in field,"optional info is off the field")
	expect(hud.field.find_children("*","Button",true,false).size()==4,"desktop field uses four compact actions including optional compass")
	for id: String in ["guide_toggle","map","skills","pause"]:
		expect(hud.playtest_button_center(id).size()==2,"visible field action "+id)
	for b: Button in [hud.guide_led,hud.map_tool_btn,hud.talent_tool_btn,hud.menu_tool_btn]:
		expect(b.text.is_empty() and b.icon!=null and not b.accessibility_name.is_empty(),"shortcut uses a glyph with accessible name")
		expect(b.size.x>=44 and b.size.y>=44,"usable shortcut in design coordinates")
	expect("M" in hud.map_tool_btn.tooltip_text and "Esc" in hud.menu_tool_btn.tooltip_text,"keyboard hint discoverable")
	expect(not hud.guide_readout.is_visible_in_tree() and "G" in hud.guide_led.tooltip_text,"guide off until requested; keyboard shortcut discoverable")
	hud.set_status({"route_guidance":{"target":"Ferry shelter","text":"Turn right","enabled":true,"available":true,"distance":8}})
	expect(hud.guide_readout.is_visible_in_tree() and "Ferry shelter" in hud.guide_readout.text and "8 m" in hud.guide_readout.text,"compact active guide shows the destination and next turn distance")
	hud.set_status({"route_guidance":{"enabled":false}})
	hud.set_status({"pad_active":true,"pad_type":"ps"})
	expect("Share" in hud.map_tool_btn.tooltip_text and "Triangle" in hud.talent_tool_btn.tooltip_text,"controller hint follows hardware")
	var actions:Array[String]=[]
	hud.action.connect(func(id:String,_argument:String):actions.append(id))
	hud.map_tool_btn.pressed.emit()
	expect(actions==["map"],"physical atlas button routes the same action")
	hud.show_screen("map")
	await process_frame
	expect(is_instance_valid(hud.live_map) and hud.live_map.data.markers[0].id=="landing" and hud.live_map.data.roads[0][3],"full atlas still reads real markers and primary roads")
	hud.show_screen("pause")
	await process_frame
	var pause:=visible_label_text(hud.overlay)
	expect("Lower landing" in pause and "N 000" in pause and "Archivist" in pause and "Recorder" in pause and "Level 2" in pause and "3 talent points" in pause,"Pause preserves navigation, role and progression")
	for id: String in ["resume","map","skills","gear","help","mute","captions","language"]:
		expect(hud.playtest_button_center(id).size()==2,"pause action preserved: "+id)
	hud.show_screen("play")
	hud.set_language("th")
	await process_frame
	await process_frame
	expect("พลังชีวิต" in hud.vital_text.text and "พลังคลื่น" in hud.signal_text.text and hud.map_tool_btn.accessibility_name=="แผนที่ภาคสนาม","Thai rebuild retains meters and accessible shortcut")
	hud.set_status({"objective":""})
	expect(not hud.objective_text.get_parent().visible,"blank objectives remove their own frame")
	hud.touch_enabled=true
	hud.set_language("en")
	hud.stage.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	hud.stage.size=Vector2(390.,844.)
	hud.set_status({"hint":"Use  ·  Talk to Mali","hint_kind":"use"})
	await process_frame
	await process_frame
	expect(hud.field_use.is_visible_in_tree() and hud.field_use.size.x>=44.,"touch exposes a single usable context action")
	hud.set_status({"hint":"Pulse  ·  Tune","hint_kind":"pulse"})
	expect(not hud.field_use.is_visible_in_tree() and hud.reticle.targeted,"a pulse target doesn't expose an incorrect touch interact action")
	var wheel_button=hud.field_actions.get_child(hud.field_actions.get_child_count()-1)
	actions.clear()
	wheel_button.button_down.emit()
	wheel_button.button_up.emit()
	expect(actions==["gear_hold_start","gear_hold_end"],"touch wheel emits a hold and release without an additional duplicate action")
	var thumb_move:Rect2=hud.field_touch_move.get_global_rect()
	var thumb_look:Rect2=hud.field_touch_look.get_global_rect()
	expect(not thumb_move.intersects(thumb_look) and not thumb_look.intersects(hud.field_touch_actions.get_global_rect()),"touch regions do not overlap at narrow widths")
	expect(hud.field_touch_actions.get_global_rect().end.y<hud.stage.size.y*.80,"touch actions stay above floating sound captions at phone width")
	hud.set_status({"wheel_open":true})
	expect(not hud.reticle.visible and not hud.prompt_text.visible and not hud.field_vitals.visible,"equipment wheel does not compete with aim or resource HUD")
	hud.set_status({"wheel_open":false,"field_threat":true,"field_holstered":true})
	expect(hud.reticle.visible and hud.vital_text.is_visible_in_tree() and not hud.signal_text.is_visible_in_tree(),"holstered equipment leaves combat health but no ammo clutter")
	hud.queue_free()
	await process_frame
	await verify_manual_back("th",false)
	await verify_manual_back("en",true)
	print("HUD CHECKS ",checks," FAILURES ",failures)
	quit(1 if failures else 0)

# Enter the actual production menus using pointer/keyboard/controller events.
# A missing checkpoint must not turn into a playable but uninitialized world.
func ui_frames()->void:
	for i in 4:await process_frame

func click_action(app:Node,id:String)->bool:
	var point:Array=app.ui.playtest_button_center(id)
	if point.size()!=2:return false
	var at:=Vector2(point[0],point[1])
	var motion:=InputEventMouseMotion.new();motion.position=at;motion.global_position=at
	root.push_input(motion,true)
	for down:bool in [true,false]:
		var e:=InputEventMouseButton.new();e.button_index=MOUSE_BUTTON_LEFT;e.pressed=down
		e.button_mask=MOUSE_BUTTON_MASK_LEFT if down else 0;e.position=at;e.global_position=at
		root.push_input(e,true)
	await ui_frames()
	return true

func cancel_input(use_pad:bool)->void:
	for down:bool in [true,false]:
		if use_pad:
			var b:=InputEventJoypadButton.new();b.button_index=JOY_BUTTON_B;b.pressed=down;b.device=0
			root.push_input(b,true)
		else:
			var e:=InputEventKey.new();e.keycode=KEY_ESCAPE;e.physical_keycode=KEY_ESCAPE;e.pressed=down
			root.push_input(e,true)
	await ui_frames()

func verify_manual_back(locale:String,pause_origin:bool)->void:
	var app=load("res://main.tscn").instantiate()
	var path:="user://manual-back-%s-%d-%d.json"%[locale,OS.get_process_id(),Time.get_ticks_usec()]
	app.rpg.save_path=path
	root.add_child(app);await ui_frames()
	if locale!=app.lang:expect(await click_action(app,"language"),"title language switch is accessible")
	expect(app.lang==locale and app.screen=="title","fresh title in "+locale)
	var expected:="pause" if pause_origin else "title"
	if pause_origin:
		expect(await click_action(app,"new"),"start a real expedition")
		if app.screen=="cinematic":await cancel_input(false)
		expect(app.screen=="play" and app.rpg.active,"opening reaches live expedition")
		await cancel_input(false)
		expect(app.screen=="pause","Escape pauses the expedition")
	var checkpoint:String=FileAccess.get_file_as_string(path) if FileAccess.file_exists(path) else ""
	for use_pad:bool in ([true,false] if pause_origin else [false,true]):
		expect(await click_action(app,"help") and app.screen=="help",locale+" opens the actual Controls page from "+expected)
		if app.screen!="help":break
		await cancel_input(use_pad)
		expect(app.screen==expected and not app.player.active,"%s %s returns to %s without entering gameplay" % [locale,"controller B" if use_pad else "Escape",expected])
		if app.screen!=expected:break
		expect(app.pad_used==use_pad,"Back still detects the active input device")
		if use_pad:
			var focused:=root.gui_get_focus_owner()
			expect(is_instance_valid(focused) and app.ui.overlay.is_ancestor_of(focused) and focused.is_visible_in_tree(),"controller Back leaves focus on the returned menu")
	var after:String=FileAccess.get_file_as_string(path) if FileAccess.file_exists(path) else ""
	expect(after==checkpoint and app.rpg.active==pause_origin,"Controls does not create, replace, or change a run")
	app.queue_free();await ui_frames()
	for suffix:String in ["",".bak",".new"]:
		if FileAccess.file_exists(path+suffix):DirAccess.remove_absolute(ProjectSettings.globalize_path(path+suffix))
