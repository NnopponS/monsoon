extends SceneTree
const Workspace:=preload("res://src/world/market_documents.gd")
var g
var n:=0
var bad:=0
func ok(v:bool,label:String)->void:
	n+=1
	if not v:bad+=1;printerr("FAIL ",label)
func settle(count:int=3)->void:
	for i in count:await process_frame
func btn(arg:String)->Button:
	for child:Node in g.market_ledger.panel.find_children("*","Button",true,false):
		if child.get_meta("playtest_arg","")==arg and child.is_visible_in_tree() and not child.disabled:
			return child
	return null
func trigger(arg:String)->bool:
	var found:=btn(arg)
	if not is_instance_valid(found):return false
	found.pressed.emit()
	await settle()
	return true
func key(value:Key)->void:
	for down:bool in [true,false]:
		var ev:=InputEventKey.new();ev.pressed=down;ev.keycode=value;ev.physical_keycode=value
		root.push_input(ev,true)

func native_pad(value:JoyButton)->void:
	for down:bool in [true,false]:
		var ev:=InputEventJoypadButton.new();ev.pressed=down;ev.button_index=value;ev.device=6
		root.push_input(ev,true)

func page_point(book,id:String,u:float,v:float)->Vector2:
	var size:Vector2=book.PAPER_SIZES[id]
	var local:=Vector3((u-.5)*size.x,.025,(v-.5)*size.y)
	return book.lens.unproject_position(book.document_nodes[id].to_global(local))

func compare_cross_pair(book)->bool:
	var view:Dictionary=book.DEDUCTION.view(book.deduction_snapshot(),book.locale)
	var first:Dictionary={}
	var second:Dictionary={}
	for row:Dictionary in view.pins:
		if first.is_empty():first=row
		elif str(row.get("document",""))!=str(first.get("document","")):
			second=row
			break
	if first.is_empty() or second.is_empty():return false
	if not await trigger("pin:"+str(first.id)):return false
	if not await trigger("pin:"+str(second.id)):return false
	return await trigger("compare_pins")

func workspace_model()->void:
	var docs:Array=["field_note","harbor_notice"]
	var state:=Workspace.fresh_state()
	ok(str(state.workspace.phase)==Workspace.PHASE_DESK and state.pins.is_empty(),"workspace starts in an explicit desk state with no secret pins")
	state=Workspace.pin_active(state,Vector2(.3,.4),docs)
	ok(state.pins.is_empty(),"strict workspace reducer cannot pin before inspecting a document")
	state=Workspace.inspect(state,"field_note",docs)
	state=Workspace.adjust_zoom(state,1.25,docs)
	state=Workspace.pan(state,Vector2(.08,-.04),docs)
	ok(is_equal_approx(Workspace.lens_zoom(state,"field_note",docs),1.25) and Workspace.lens_center(state,"field_note",docs).distance_to(Vector2(.58,.46))<.001,"workspace serializes explicit zoom and pan as normalized lens state")
	state=Workspace.pin_active(state,Vector2(.31,.42),docs)
	state=Workspace.pin_active(state,Vector2(.32,.43),docs)
	ok(state.pins.size()==1 and not str(state.pins[0].get("id","")).is_empty() and is_equal_approx(float(state.pins[0].get("zoom",0.)),1.25),"inspecting pins one precise merged detail with a deterministic id and lens context")
	state=Workspace.overview(state,docs)
	state=Workspace.pin_active(state,Vector2(.5,.5),docs)
	ok(state.pins.size()==1,"leaving inspect state prevents accidental desk pins")
	state=Workspace.inspect(state,"harbor_notice",docs)
	state=Workspace.pin_active(state,Vector2(.66,.54),docs)
	state=Workspace.open_compare(state,docs)
	var first:=str(state.pins[0].id)
	var second:=str(state.pins[1].id)
	state=Workspace.toggle_compare_pin(state,first,docs)
	state=Workspace.toggle_compare_pin(state,second,docs)
	state=Workspace.compare_selected(state,docs)
	ok(state.workspace.comparisons.size()==1 and Workspace.is_cross_document_pair(state,state.workspace.comparisons[0]),"player-selected pins form an explicit cross-record comparison")
	var roundtrip:Variant=JSON.parse_string(JSON.stringify(state))
	ok(Workspace.restore(roundtrip,docs)==state,"full evidence workspace survives an exact JSON round-trip")
	var removed:=Workspace.remove_pin(state,first,docs)
	ok(removed.pins.size()==1 and removed.workspace.comparisons.is_empty() and int(removed.workspace.revision)==1,"removing a pin removes its comparison links and records evidence revision")
	var revised:=Workspace.revise(state,docs)
	ok(revised.pins.size()==2 and str(revised.workspace.phase)==Workspace.PHASE_DESK and int(revised.workspace.revision)==1,"revision returns to the desk without deleting pinned evidence")

func _initialize()->void:run.call_deferred()
func run()->void:
	workspace_model()
	root.size=Vector2i(1152,648)
	g=load("res://main.tscn").instantiate();root.add_child(g);await settle()
	g.rpg.save_path="user://market-docs-%d.json"%OS.get_process_id()
	g._new(true);g.player.reduced_motion=true
	g._greet_mali();g._action("inspect_market_ledger","");await settle()
	var book=g.market_ledger
	ok(g.screen=="ledger" and book.active,"actual shop branch opens physical notebook")
	ok(await trigger("shift"),"shift existing physical weight")
	ok(await trigger("fold"),"lift existing paper fold")
	book.turn("copy");await settle()
	ok(g.screen=="ledger" and book.active and g.progress.market.read.is_empty(),"single receipt shortcut cannot grant physical proof")
	if g.screen=="ledger":
		ok(not is_instance_valid(btn("compare")),"cannot compare before the player pins evidence")
		var initial_zoom:float=book.lens.size
		ok(await trigger("inspect:bus_strip"),"individual bus strip opens close-up")
		ok(book.lens.size<initial_zoom and book.flow_state()=="pin","actual desk camera moves in and enters explicit pin state")
		ok(not book.readable.text.contains("LAST BUS") and (book.readable.text.contains("Zoom in") or book.readable.text.contains("ขยายเข้าไป")),"reading aid does not transcribe evidence before the player zooms")
		var initial_page_size:float=book.lens.size
		key(KEY_EQUAL);await settle()
		ok(book.zoom>1. and book.lens.size<initial_page_size,"native keyboard magnifier changes the real orthographic view")
		ok(book.readable.text.contains("LAST BUS") or book.readable.text.contains("รถเที่ยวสุดท้าย"),"zooming reveals the readable document text")
		var pan_before:Vector2=book.pan
		key(KEY_RIGHT);await settle()
		ok(book.pan.x>pan_before.x,"keyboard pan moves the close-up without choosing evidence")
		book.pan_page(Vector2.ZERO-book.pan)
		key(KEY_E);await settle()
		ok(book.deduction_snapshot().pins.size()==1 and book.document_marks.has("bus_strip"),"native E pins the exposed bus paper")
		var partial_workspace:Variant=JSON.parse_string(JSON.stringify(book.deduction_snapshot()))
		book.open_book(book.locale,true,partial_workspace)
		await settle()
		ok(book.stage==2 and book.document_id=="bus_strip" and book.zoom>1.1 and book.deduction_snapshot().pins.size()==1,"serialized partial workspace restores the inspected sheet, lens and pin")
		ok(await trigger("compare"),"one player pin is enough to open comparison")
		ok(book.stage==3 and book.flow_state()=="compare" and book.document_nodes.bus_strip.visible,"comparison is an explicit player state")
		ok(not book.document_nodes.ferry_notice.visible and not book.document_nodes.ice_receipt.visible,"comparison shows only pinned evidence, not every possible answer")
		ok(not is_instance_valid(btn("confirm")),"confirm is unavailable before an explicit conclusion choice")
		ok((book.row_label.text.contains("Choose two pinned details") or book.row_label.text.contains("เลือกหมุดสองจุด")) and book.readable.visible,"pre-confirmation panel asks for pin comparison rather than offering answers")
		ok(book.DEDUCTION.view(book.deduction_snapshot(),book.locale).conclusions.is_empty(),"conclusion choices stay hidden before explicit pin comparison")
		var neutral:String=str(book.row_label.text)+"\n"+str(book.doc_count.text)+"\n"+str(book.readable.text)
		ok(not neutral.contains("till strip") and not neutral.contains("cancellation notice") and not neutral.contains("stamped receipt") and not neutral.contains("/ 3"),"pre-confirmation guidance does not identify required documents or a completion total")
		var prior_revision:int=int(book.deduction_snapshot().workspace.get("revision",0))
		ok(await trigger("review"),"player can return from comparison to inspect and pin more")
		ok(int(book.deduction_snapshot().workspace.get("revision",0))==prior_revision+1 and not book.deduction_snapshot().compared,"revision is serialized and requires a fresh comparison pass")
		ok(await trigger("inspect:ferry_notice"),"individual ferry notice opens close-up")
		native_pad(JOY_BUTTON_X);await settle()
		ok(book.deduction_snapshot().pins.size()==2,"native X pins the ferry detail without a correctness verdict")
		key(KEY_BRACKETRIGHT);await settle()
		ok(book.document_id=="ice_receipt","keyboard turns to the stamped rice receipt")
		ok(await trigger("mark"),"pin the lower receipt detail at the current centre")
		var before_tap:int=book.deduction_snapshot().pins.size()
		var spot:Vector2=page_point(book,"ice_receipt",.5,.22)
		book._desk_down(spot);book._desk_up(spot);await settle()
		ok(book.deduction_snapshot().pins.size()==before_tap+1,"tapping the paper pins the exact suspicious timing region")
		book._desk_down(spot);book._desk_up(spot);await settle()
		ok(book.deduction_snapshot().pins.size()==before_tap,"tapping an existing pin removes it for evidence revision")
		book._desk_down(spot);book._desk_up(spot);await settle()
		ok(book.deduction_snapshot().pins.size()==before_tap+1,"the player can restore a removed precise pin before comparing")
		ok(await trigger("compare"),"comparison reopens after additional player-selected pins")
		ok(book.document_nodes.ice_receipt.position.distance_to(book.COMPARE_CENTRES.ice_receipt)<.02 and not book.hinge.visible,"comparison sets three pinned sheets side by side")
		ok(book.document_nodes.bus_strip.visible and book.document_nodes.ferry_notice.visible and book.document_nodes.ice_receipt.visible,"all and only the pinned sheets are visible in the final comparison")
		ok(await compare_cross_pair(book),"player explicitly selects and compares two pinned records")
		ok(book.DEDUCTION.view(book.deduction_snapshot(),book.locale).comparison_satisfied,"cross-record pin comparison unlocks interpretation without grading pin placement")
		var compare_workspace:Variant=JSON.parse_string(JSON.stringify(book.deduction_snapshot()))
		book.open_book(book.locale,true,compare_workspace)
		await settle()
		ok(book.stage==3 and book.flow_state()=="compare" and book.DEDUCTION.view(book.deduction_snapshot(),book.locale).comparison_satisfied,"serialized comparison workspace restores the comparison board")
		ok(book.document_nodes.bus_strip.visible and book.document_nodes.ferry_notice.visible and book.document_nodes.ice_receipt.visible,"restored comparison keeps the player's pinned sheets visible")
		var pin_keys:Array=book.pin_nodes.keys()
		ok(not pin_keys.is_empty(),"restored comparison rebuilds physical pin nodes")
		if not pin_keys.is_empty():
			var selected_before:Array=book.deduction_snapshot().workspace.get("selected_pins",[]).duplicate()
			var physical_pin:Node3D=book.pin_nodes[pin_keys[0]]
			var pin_point:Vector2=book.lens.unproject_position(physical_pin.global_position)
			book._desk_down(pin_point);book._desk_up(pin_point);await settle()
			ok(book.deduction_snapshot().workspace.get("selected_pins",[])==selected_before,"physical pin taps stay inert once comparison has advanced to interpretation")
		for opt:Dictionary in book.DEDUCTION.view(book.deduction_snapshot(),book.locale).conclusions:
			var button:=btn("choose:"+str(opt.id))
			ok(button!=null and button.text.ends_with(str(opt.title)) and button.accessibility_name==opt.title and button.tooltip_text==opt.title,
				"visible, accessible and hover text offer the same inference: "+str(opt.id))
		ok(await trigger("choose:none_crossed"),"no-delivery interpretation is selectable")
		ok(book.deduction_snapshot().verdict.is_empty() and book.paper_feedback.is_empty() and book.flow_state()=="confirm","selection alone records no verdict and gives no feedback")
		ok(await trigger("confirm"),"wrong explicit confirmation is playable")
		ok(book.feedback_status=="unsupported" and book.readable.visible and (book.readable.text.contains("Evidence quality") or book.readable.text.contains("คุณภาพหลักฐาน")),"wrong confirmation produces explicit failure and evidence quality")
		ok(not book.readable.text.contains("Three sacks") and not book.readable.text.contains("reached the lower landing") and not book.readable.text.contains("ข้าวสารสามกระสอบ") and not book.readable.text.contains("ถึงท่าล่างหลัง"),"wrong confirmation feedback does not reveal the supported answer")
		ok(g.screen=="ledger" and g.progress.market.read.is_empty() and book.stage==3,"wrong answer remains retriable and grants nothing")
		ok(await trigger("choose:passengers_confirmed"),"overclaim about named survivors is selectable")
		ok(await trigger("confirm"),"second wrong explicit confirmation is playable")
		ok(book.feedback_status=="unsupported" and ("passenger list" in book.readable.text or "รายชื่อผู้โดยสาร" in book.readable.text),"retry explains the actual limit of the receiving mark after confirmation")
		ok(await trigger("choose:lower_supply"),"supported deduction is selectable")
		ok(book.deduction_snapshot().verdict.is_empty() and g.progress.market.read.is_empty(),"choosing the correct option still does not silently verify it")
		ok(await trigger("confirm"),"correct explicit confirmation is playable")
		ok(book.feedback_status=="verified" and book.deduction_snapshot().verdict=="lower_supply" and book.stage==3,"correct confirmation succeeds without silent auto-completion")
		ok((book.row_label.text.contains("supported") or book.row_label.text.contains("รองรับ")) and (book.readable.text.contains("Evidence quality: strong") or book.readable.text.contains("คุณภาพหลักฐาน: แข็งแกร่ง")),"success feedback reports clear support and strong evidence quality")
		ok(not is_instance_valid(btn("review")),"verified evidence no longer offers a misleading revision action")
		book.turn("review");await settle()
		ok(book.stage==3 and book.flow_state()=="feedback","direct review input cannot strand a verified deduction back at the desk")
		ok(g.progress.market.read.is_empty(),"verification alone does not file or grant the ledger clue")
		ok(await trigger("continue"),"player explicitly continues after successful feedback")
		ok(book.stage==4 and book.flow_state()=="file" and g.progress.market.read.is_empty(),"filing choice is separate from deduction confirmation")
		ok(await trigger("file:route_only"),"only route and delivery enter the field notes")
		ok(g.screen=="shop" and g.progress.market.read==["market-note-0"],"single original proof stamp and return to Mali")
		var saved:Dictionary=g.progress.get("market_deduction",{})
		ok(saved.get("pins",[]).size()==4 and saved.get("attempts",[]).size()==3 and saved.get("choices",[]).size()==3,"saved snapshot serializes pins, choices and confirmation attempts")
		ok(not str(saved.get("pins",[{}])[0].get("id","")).is_empty() and saved.get("workspace",{}).get("comparisons",[]).size()==1 and saved.get("workspace",{}).get("lens",{}).has("bus_strip"),"saved snapshot serializes precise pin IDs, comparison state and lens workspace")
	else:
		ok(false,"expanded comparison stage absent")
	g._write();g._title();g._continue();await settle()
	ok(g._market_deduction_state().policy=="route_only" and not g.market_ledger_available(),"Continue preserves filed proof and prevents replay")
	# Synthetic historical save fixture: the original reward was already granted.
	g._new(true)
	g.progress.market.read=["market-note-0"]
	g._refresh_marks()
	var old_xp:int=g.rpg.xp
	g._write();g._title();g._continue();await settle()
	ok(g._market_deduction_state().seen==["ice_receipt"] and g.market_ledger_available(),"legacy receipt is only one observed source, not a fake verdict")
	g._greet_mali();g._action("inspect_market_ledger","");await settle()
	for command:String in ["shift","fold","inspect:bus_strip","mark","turn","mark","compare"]:
		ok(await trigger(command),"legacy actual desk command "+command)
	book=g.market_ledger
	ok(await compare_cross_pair(book),"legacy player explicitly compares bus and ferry pins")
	ok(await trigger("choose:lower_supply"),"legacy correct conclusion remains selectable")
	ok(book.deduction_snapshot().verdict.is_empty(),"legacy selection still requires explicit confirmation")
	ok(await trigger("confirm"),"legacy correct conclusion can be confirmed")
	ok(book.deduction_snapshot().verdict=="lower_supply" and book.deduction_snapshot().quality=="adequate","legacy broad document mark verifies with lower evidence quality")
	ok(await trigger("continue"),"legacy confirmation requires explicit continuation")
	ok(await trigger("file:seal_original"),"legacy actual desk command file:seal_original")
	ok(g.progress.market.read==["market-note-0"] and g.rpg.xp==old_xp,"filing a legacy receipt cannot mint a second reward")
	ok(g._market_deduction_state().policy=="seal_original","second allowed filing keeps the original with Mali")
	var legacy_verified:Dictionary={"version":1,"seen":book.DEDUCTION.DOC_IDS,"verdict":"lower_supply"}
	book.open_book(book.locale,true,legacy_verified)
	await settle()
	ok(book.stage==3 and book.flow_state()=="feedback" and is_instance_valid(btn("continue")),"a verified legacy checkpoint resumes at explicit feedback instead of dead-ending before filing")
	ok(book.deduction_snapshot().quality=="adequate","legacy broad evidence keeps adequate quality when a verified checkpoint resumes")
	ok(await trigger("continue"),"legacy verified checkpoint can explicitly continue to filing")
	ok(book.stage==4 and book.flow_state()=="file","legacy verified checkpoint reaches the separated filing choice")
	book.dismiss()
	g.queue_free();await settle(8)
	print("MARKET DOCUMENTS ",n," checks | ",bad," failures")
	quit(int(bad>0))
