extends SceneTree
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

func _initialize()->void:run.call_deferred()
func run()->void:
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
		ok(await trigger("compare"),"one player pin is enough to open comparison")
		ok(book.stage==3 and book.flow_state()=="compare" and book.document_nodes.bus_strip.visible,"comparison is an explicit player state")
		ok(not book.document_nodes.ferry_notice.visible and not book.document_nodes.ice_receipt.visible,"comparison shows only pinned evidence, not every possible answer")
		ok(not is_instance_valid(btn("confirm")),"confirm is unavailable before an explicit conclusion choice")
		ok((book.row_label.text.contains("Select a conclusion") or book.row_label.text.contains("เลือกข้อสรุป")) and not book.readable.visible,"pre-confirmation panel is neutral and shows no feedback")
		var neutral:String=str(book.row_label.text)+"\n"+str(book.doc_count.text)
		ok(not neutral.contains("till strip") and not neutral.contains("cancellation notice") and not neutral.contains("stamped receipt") and not neutral.contains("/ 3"),"pre-confirmation guidance does not identify required documents or a completion total")
		ok(await trigger("review"),"player can return from comparison to inspect and pin more")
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
		ok(await trigger("compare"),"comparison reopens after additional player-selected pins")
		ok(book.document_nodes.ice_receipt.position.distance_to(book.COMPARE_CENTRES.ice_receipt)<.02 and not book.hinge.visible,"comparison sets three pinned sheets side by side")
		ok(book.document_nodes.bus_strip.visible and book.document_nodes.ferry_notice.visible and book.document_nodes.ice_receipt.visible,"all and only the pinned sheets are visible in the final comparison")
		for opt:Dictionary in book.DEDUCTION.view(book.deduction_snapshot(),book.locale).conclusions:
			var button:=btn("choose:"+str(opt.id))
			ok(button!=null and button.text.ends_with(str(opt.title)) and button.accessibility_name==opt.title and button.tooltip_text==opt.title,
				"visible, accessible and hover text offer the same inference: "+str(opt.id))
		ok(await trigger("choose:none_crossed"),"no-delivery interpretation is selectable")
		ok(book.deduction_snapshot().verdict.is_empty() and book.paper_feedback.is_empty() and book.flow_state()=="confirm","selection alone records no verdict and gives no feedback")
		ok(await trigger("confirm"),"wrong explicit confirmation is playable")
		ok(book.feedback_status=="unsupported" and book.readable.visible and (book.readable.text.contains("Evidence quality") or book.readable.text.contains("คุณภาพหลักฐาน")),"wrong confirmation produces explicit failure and evidence quality")
		ok(g.screen=="ledger" and g.progress.market.read.is_empty() and book.stage==3,"wrong answer remains retriable and grants nothing")
		ok(await trigger("choose:passengers_confirmed"),"overclaim about named survivors is selectable")
		ok(await trigger("confirm"),"second wrong explicit confirmation is playable")
		ok(book.feedback_status=="unsupported" and ("passenger names" in book.readable.text or "ชื่อผู้โดยสาร" in book.readable.text),"retry explains the actual limit of the thumbprint after confirmation")
		ok(await trigger("choose:lower_supply"),"supported deduction is selectable")
		ok(book.deduction_snapshot().verdict.is_empty() and g.progress.market.read.is_empty(),"choosing the correct option still does not silently verify it")
		ok(await trigger("confirm"),"correct explicit confirmation is playable")
		ok(book.feedback_status=="verified" and book.deduction_snapshot().verdict=="lower_supply" and book.stage==3,"correct confirmation succeeds without silent auto-completion")
		ok((book.row_label.text.contains("supported") or book.row_label.text.contains("รองรับ")) and (book.readable.text.contains("Evidence quality: strong") or book.readable.text.contains("คุณภาพหลักฐาน: แข็งแกร่ง")),"success feedback reports clear support and strong evidence quality")
		ok(g.progress.market.read.is_empty(),"verification alone does not file or grant the ledger clue")
		ok(await trigger("continue"),"player explicitly continues after successful feedback")
		ok(book.stage==4 and book.flow_state()=="file" and g.progress.market.read.is_empty(),"filing choice is separate from deduction confirmation")
		ok(await trigger("file:route_only"),"only route and delivery enter the field notes")
		ok(g.screen=="shop" and g.progress.market.read==["market-note-0"],"single original proof stamp and return to Mali")
		var saved:Dictionary=g.progress.get("market_deduction",{})
		ok(saved.get("pins",[]).size()==4 and saved.get("attempts",[]).size()==3 and saved.get("choices",[]).size()==3,"saved snapshot serializes pins, choices and confirmation attempts")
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
	ok(await trigger("choose:lower_supply"),"legacy correct conclusion remains selectable")
	book=g.market_ledger
	ok(book.deduction_snapshot().verdict.is_empty(),"legacy selection still requires explicit confirmation")
	ok(await trigger("confirm"),"legacy correct conclusion can be confirmed")
	ok(book.deduction_snapshot().verdict=="lower_supply" and book.deduction_snapshot().quality=="adequate","legacy broad document mark verifies with lower evidence quality")
	ok(await trigger("continue"),"legacy confirmation requires explicit continuation")
	ok(await trigger("file:seal_original"),"legacy actual desk command file:seal_original")
	ok(g.progress.market.read==["market-note-0"] and g.rpg.xp==old_xp,"filing a legacy receipt cannot mint a second reward")
	ok(g._market_deduction_state().policy=="seal_original","second allowed filing keeps the original with Mali")
	g.queue_free();await settle(8)
	print("MARKET DOCUMENTS ",n," checks | ",bad," failures")
	quit(int(bad>0))
