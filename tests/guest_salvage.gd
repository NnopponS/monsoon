extends SceneTree
## Two actual game scenes. Packet capture isolates UI, authoritative validation
## and economy from transport; the separate WebRTC test uses real browser seats.
class Wire extends Node:
	var data:Array=[]
	func send(k:String,p:Dictionary,to:String="")->bool:
		data.append({"k":k,"p":p.duplicate(true),"to":to});return true
var count:=0
var fail:=0
func ck(ok:bool,label:String):
	count+=1
	if not ok:fail+=1;printerr("FAIL: ",label)
func _initialize():run.call_deferred()
func run():
	var host=load("res://main.tscn").instantiate()
	var client=load("res://main.tscn").instantiate()
	root.add_child(host);root.add_child(client)
	await process_frame
	for g in [host,client]:
		g.rpg.save_path="user://cases-"+str(OS.get_process_id())+"-"+str(g.get_instance_id())
		g._new(true)
	var hw:=Wire.new();var cw:=Wire.new()
	root.add_child(hw);root.add_child(cw)
	host.coop.net=hw;client.coop.net=cw
	var c=host.coop;var g=client.coop
	var start:int=client.rpg.fragments
	c.poses["p1"]={"alive":true,"pos":Vector3.ZERO}
	var key:="stash-2"
	var row:Dictionary
	for o in host.nodes:
		if o.id==key:row=o;break
	c._host_use("p1",key)
	ck(hw.data.is_empty(),"far seat cannot open case")
	c.poses.p1.pos=Vector3(row.position)+Vector3.UP
	c._host_use("p1",key)
	ck(hw.data.back().k=="case_state" and hw.data.back().to=="p1" and host.screen=="play","open targeted only, host stays in its game")
	g._guest_case_state(hw.data.back().p)
	ck(client.screen=="choice" and client.salvage_id==key and is_instance_valid(client.ui.case_meter.model),"guest has working 3D inspector")
	var id:int=g.guest_case_token
	var invalid={"id":key,"token":id,"action":"award","rev":0}
	c._host_case_step("p1",invalid)
	ck(c.open_cases.p1.rev==0,"unknown operation ignored")
	g.guest_case_step("send");c._host_case_step("p1",cw.data.back().p);g._guest_case_state(hw.data.back().p)
	ck(client.salvage_state.feedback=="unsafe" and client.salvage_state.stage==0,"wrong cable leaves case closed")
	var meter=client.ui.case_meter
	g.guest_case_step("cut")
	var cmd:Dictionary=cw.data.back().p
	c._host_case_step("p1",cmd);c._host_case_step("p1",cmd)
	g._guest_case_state(hw.data.back().p)
	ck(client.salvage_state.stage==1 and c.open_cases.p1.rev==2 and meter==client.ui.case_meter,"replayed input changes stage only once without remounting model")
	g.guest_case_step("leave");c._host_case_step("p1",cw.data.back().p)
	ck(client.screen=="play" and not c.case_busy(key) and not host.progress.records.has(key),"cancel unlocks and pays nothing")
	c._host_use("p1",key);g._guest_case_state(hw.data.back().p)
	c._host_case_step("p1",cmd)
	ck(g.guest_case_token>id and c.open_cases.p1.rev==0,"previous inspection token cannot be replayed")
	var wrong={"id":key,"token":g.guest_case_token,"action":"cut","rev":0}
	c.poses.p1.pos=Vector3.ZERO;c._host_case_step("p1",wrong);g._guest_case_state(hw.data.back().p)
	ck(not c.case_busy(key) and client.screen=="play","walking out of range closes the guest inspector")
	c.poses.p1.pos=Vector3(row.position)+Vector3.UP
	c._host_use("p1",key);g._guest_case_state(hw.data.back().p)
	for k in ["cut","return","send"]:
		g.guest_case_step(k);c._host_case_step("p1",cw.data.back().p);g._guest_case_state(hw.data.back().p)
	ck(host.progress.records.count(key)==1 and host.rpg.fragments==0 and client.screen=="play" and host.screen=="play","shared case recovered without awarding host inventory")
	var earned:Array=c.poses.p1.awards
	g._apply_guest_awards(earned);var balance:int=client.rpg.fragments;var exp_points:int=client.rpg.xp
	g._apply_guest_awards(earned)
	ck(earned==[key] and balance>start and client.rpg.fragments==balance and client.rpg.xp==exp_points,"host-issued payout applied to opener once despite repeated snapshots")
	var n:int=hw.data.size();c._host_use("p1",key)
	ck(hw.data.size()==n and not c.case_busy(key),"finished cache cannot be reopened")
	for scene in [host,client]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(scene.rpg.save_path))
		scene.queue_free()
	hw.queue_free();cw.queue_free();await process_frame;await process_frame
	print("GUEST SALVAGE ",count-fail,"/",count)
	quit(1 if fail else 0)
