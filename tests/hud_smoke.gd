extends SceneTree
## Exercises visible Godot Controls through the HUD's normal screen/status API.
const HUD=preload("res://hud.gd")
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
	expect("Lower landing" not in field and "Recorder" not in field and "talent points" not in field,"optional info is off the field")
	expect(hud.field.find_children("*","Button",true,false).size()==3,"desktop field has only three compact actions")
	for id: String in ["map","skills","pause"]:
		expect(hud.playtest_button_center(id).size()==2,"visible field action "+id)
	for b: Button in [hud.map_tool_btn,hud.talent_tool_btn,hud.menu_tool_btn]:
		expect(b.text.is_empty() and b.icon!=null and not b.accessibility_name.is_empty(),"shortcut uses a glyph with accessible name")
		expect(b.size.x>=44 and b.size.y>=44,"usable shortcut in design coordinates")
	expect("M" in hud.map_tool_btn.tooltip_text and "Esc" in hud.menu_tool_btn.tooltip_text,"keyboard hint discoverable")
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
	hud.queue_free()
	await process_frame
	print("HUD CHECKS ",checks," FAILURES ",failures)
	quit(1 if failures else 0)
