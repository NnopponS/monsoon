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
	# The old action, outside the approved comparison, must no longer grant.
	book.turn("copy");await settle()
	ok(g.screen=="ledger" and book.active and g.progress.market.read.is_empty(),"single receipt shortcut cannot grant physical proof")
	if g.screen=="ledger":
		ok(not is_instance_valid(btn("compare")),"cannot compare unseen documents")
		var initial_zoom:float=book.lens.size
		ok(await trigger("inspect:bus_strip"),"individual bus strip opens close-up")
		ok(book.lens.size<initial_zoom,"actual desk camera moves in for readable document")
		var initial_page_size:float=book.lens.size
		key(KEY_EQUAL);await settle()
		ok(book.zoom>1. and book.lens.size<initial_page_size,"native keyboard magnifier changes the real orthographic view")
		key(KEY_E);await settle()
		ok(book.deduction_snapshot().pins.size()==1 and book.pin_visuals.size()==1,"native E pins the exposed bus paper")
		native_pad(JOY_BUTTON_RIGHT_SHOULDER);await settle()
		ok(book.document_id=="ferry_notice","controller turns to physically separate passenger cancellation notice")
		native_pad(JOY_BUTTON_X);await settle()
		ok(book.deduction_snapshot().pins.size()==2,"native X pins cancellation, not a voyage")
		key(KEY_BRACKETRIGHT);await settle()
		ok(book.document_id=="ice_receipt","keyboard turns to the stamped rice receipt")
		ok(await trigger("mark"),"mark the actual stamped receipt")
		book.deduction_state=book.DEDUCTION.pin(book.deduction_state,"ice_receipt",Vector2(.5,.2));book._rebuild_pin_visuals()
		ok(await trigger("compare"),"comparison now available")
		ok(book.document_nodes.ice_receipt.position.distance_to(book.COMPARE_CENTRES.ice_receipt)<.02 and not book.hinge.visible,"comparison sets three actual sheets side by side")
		for opt:Dictionary in book.DEDUCTION.view(book.deduction_snapshot(),book.locale).conclusions:
			var button:=btn("choose:"+str(opt.id))
			ok(button!=null and button.text.ends_with(str(opt.title)) and button.accessibility_name==opt.title and button.tooltip_text==opt.title,
				"visible, accessible and hover text offer the same inference: "+str(opt.id))
		ok(await trigger("choose:none_crossed"),"no-delivery interpretation is selectable")
		ok(await trigger("confirm"),"no-delivery interpretation is playable")
		ok(g.screen=="ledger" and g.progress.market.read.is_empty(),"wrong answer remains retriable and grants nothing")
		ok(await trigger("choose:passengers_confirmed"),"passenger overclaim is selectable")
		ok(await trigger("confirm"),"overclaim about named survivors is refused")
		ok(book.feedback_status=="unsupported","passenger overclaim produces explicit unsupported feedback")
		ok("passenger names" in book.paper_feedback or "ชื่อผู้โดยสาร" in book.paper_feedback,"retry explains the actual limit of the thumbprint")
		ok(await trigger("choose:lower_supply"),"reported deduction uses all three visible records")
		ok(await trigger("confirm"),"player explicitly confirms the supported deduction")
		ok(book.deduction_snapshot().verdict=="lower_supply" and book.flow_state()=="feedback","supported deduction waits in feedback before filing")
		ok(g.screen=="ledger" and g.progress.market.read.is_empty(),"a conclusion is not filed without the player’s choice")
		ok(await trigger("continue"),"player chooses to continue from verified feedback to filing")
		ok(book.flow_state()=="file" and book.stage==4,"filing stage is explicit")
		ok(await trigger("file:route_only"),"only route and delivery enter the field notes")
		ok(g.screen=="shop" and g.progress.market.read==["market-note-0"],"single original proof stamp and return to Mali")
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
	for command:String in ["shift","fold","inspect:bus_strip","mark","turn","mark"]:
		ok(await trigger(command),"legacy actual desk command "+command)
	book.deduction_state=book.DEDUCTION.pin(book.deduction_state,"ice_receipt",Vector2(.5,.2))
	book.deduction_state=book.DEDUCTION.pin(book.deduction_state,"ice_receipt",Vector2(.5,.55))
	for command2:String in ["turn","mark","compare","choose:lower_supply"]:
		ok(await trigger(command2),"legacy actual desk command "+command2)
	book.turn("confirm");await settle()
	book.turn("continue");await settle()
	book.turn("file:seal_original");await settle();ok(g._market_deduction_state().policy=="seal_original","legacy actual desk command file:seal_original")
	ok(g.progress.market.read==["market-note-0"] and g.rpg.xp==old_xp,"filing a legacy receipt cannot mint a second reward")
	ok(g._market_deduction_state().policy=="seal_original","second allowed filing keeps the original with Mali")
	g.queue_free();await settle(8)
	print("MARKET DOCUMENTS ",n," checks | ",bad," failures")
	quit(int(bad>0))
