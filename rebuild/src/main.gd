extends Node3D
const Case = preload("res://src/investigation.gd")
const Player = preload("res://src/player.gd")
const Display = preload("res://src/ui.gd")
const ACTORS = {"mali":"characters/mali","party_khim":"characters/party_khim","party_aom":"characters/party_aom","party_ek":"characters/party_ek","ghost":"enemies/ghosts/g01_phrai_nam"}
var inv=Case.new()
var p=Player.new()
var ui=Display.new()
var world:Node3D
var marks:Dictionary={}
var actors:Dictionary={}
var nearest:=""
var page:="cover"
var evidence_page:=""
var elapsed:=0.0
var wave_clock:=0.0
var last_bell:=-1
var last_group:=-1
var cast_rallied:=false
var view_cam:Camera3D
var web_probe:=false
var next_probe:=0.0
const KNOCK_TIMES := [0.35, 0.67, 1.70, 2.75, 3.06, 3.39]
var synth:AudioStreamPlayer
var field_effect:OmniLight3D
var busy:=false

func _ready():
	get_window().size_changed.connect(sync_scale)
	sync_scale()
	world=load("res://src/khlong_tan.gd").new()
	add_child(world)
	if world.has_method("setup"): world.setup()
	for k in ["ledger","notice","crate","mali","ghost","dock","barrier","party_khim","party_aom","party_ek"]:
		var marker=world.find_child(k,true,false)
		if marker is Node3D: marks[k]=marker
		else: push_error("World missing marker: "+k)
	for k in ACTORS:
		if not marks.has(k): continue
		var asset_path="res://assets/models/"+ACTORS[k]+".glb"
		if not ResourceLoader.exists(asset_path):
			push_warning("No staged actor: "+asset_path)
			continue
		var actor=load(asset_path).instantiate()
		marks[k].add_child(actor)
		actors[k]=actor
		if k=="ghost": actor.hide()
		var ap=actor.find_children("*","AnimationPlayer",true,false)
		if not ap.is_empty():
			var player_anim:AnimationPlayer=ap[0]
			var anims=player_anim.get_animation_list()
			if not anims.is_empty():
				var chosen=anims[0]
				for anim in anims:
					if "idle" in anim.to_lower(): chosen=anim;break
				player_anim.play(chosen)
	add_child(p)
	p.global_position=world.get_spawn()
	if marks.has("barrier"): p.face(marks.barrier.global_position)
	view_cam=Camera3D.new();view_cam.fov=57.0;add_child(view_cam)
	add_child(ui)
	ui.selected.connect(act)
	ui.interact.connect(interact)
	field_effect=OmniLight3D.new()
	field_effect.light_color=Color("#92d1bd");field_effect.omni_range=4.0;field_effect.light_energy=0.0
	if marks.has("ghost"): marks.ghost.add_child(field_effect);field_effect.position.y=1.3
	setup_knock_sound()
	if OS.has_feature("web"): web_probe=bool(JavaScriptBridge.eval("new URLSearchParams(location.search).has('playtest')"))
	sheet("cover")

func sync_scale():
	var win:=get_window()
	var sz:=win.size
	if sz.x<=0 or sz.y<=0:return
	var portrait:=float(sz.x)/float(sz.y)<0.83
	var mobile_landscape:bool=(sz.y<=575 and sz.x<1100) or (DisplayServer.is_touchscreen_available() and not portrait and float(sz.x)/float(sz.y)>1.6)
	var base:=Vector2i(390,700) if portrait else (Vector2i(844,390) if mobile_landscape else Vector2i(1280,720))
	if win.content_scale_size!=base:win.content_scale_size=base
	if is_instance_valid(ui) and ui.is_inside_tree():ui.call_deferred("layout_active")
func t(th:String,en:String)->String: return ui.pair(th,en)
func item_name(k:String)->String:
	var names={"barrier":["บานเลื่อนหน้าตลาด","Market shutter"],"mali":["ป้ามะลิ","Aunt Mali"],"ledger":["สมุดรับของ","Dispatch ledger"],"notice":["ประกาศท่าเรือ","Pier notice"],"crate":["ใบรับข้าว","Rice receipt"],"ghost":["เงาที่ท่าน้ำ","Figure by the pier"],"dock":["เรือที่นัดไว้","Rally boat"]}
	return t(names[k][0],names[k][1]) if names.has(k) else ""
func targets()->Array:
	match inv.stage:
		"entry": return ["barrier"]
		"meet","compare","decide": return ["mali"]
		"investigate": return ["ledger","notice","crate"]
		"listen": return ["ghost"]
		"rally": return ["dock"]
	return []

func nearest_to_player()->String:
	var best:=""
	var score:=INF
	for k in targets():
		if not marks.has(k):continue
		var diff:Vector3=marks[k].global_position-p.global_position
		var flat:=Vector2(diff.x,diff.z)
		if flat.length()>3.65 or absf(diff.y)>3.4:continue
		var ahead:Vector3=-p.global_transform.basis.z
		var facing:=Vector2(ahead.x,ahead.z).dot(flat.normalized())
		if flat.length()>1.65 and facing<0.05:continue
		var value:=flat.length()-facing*0.65
		if value<score: best=k;score=value
	return best

func _process(dt):
	elapsed+=dt
	if web_probe and elapsed>=next_probe:
		next_probe=elapsed+0.18
		var probe={"stage":inv.stage,"page":page,"pos":[snappedf(p.position.x,0.01),snappedf(p.position.y,0.01),snappedf(p.position.z,0.01)],"yaw":p.yaw,"target":nearest_to_player(),"modal":ui.modal,"opts":[],"marks":{},"th":ui.th}
		for b in ui.buttons.get_children():
			var r:Rect2=b.get_global_rect()
			probe.opts.append([b.text,r.get_center().x,r.get_center().y])
		probe["size"]=[ui.root.size.x,ui.root.size.y]
		for m in marks:
			var mp:Vector3=marks[m].global_position
			probe.marks[m]=[mp.x,mp.y,mp.z]
		JavaScriptBridge.eval("window.monsoonReadOnly="+JSON.stringify(probe),true)
	if page=="cover" and view_cam and view_cam.current:
		var ca:=Vector3(0.7+0.44*sin(elapsed*0.14),3.35,5.84)
		view_cam.global_position=ca;view_cam.look_at(Vector3(-2.4,1.30,-6.4))
	if inv.stage in ["listen","rally"]:
		if actors.has("ghost"):
			actors.ghost.visible=inv.stage=="listen"
			actors.ghost.position.y=0.035*sin(elapsed*1.8)
		if page=="tune": update_knocks(dt)
		field_effect.light_energy=0.64+0.36*sin(elapsed*5.0) if inv.stage=="listen" else 0.0
	if p.global_position.y < -5:
		p.global_position=world.get_spawn();p.velocity=Vector3.ZERO
	if inv.stage=="rally" and not cast_rallied and marks.has("dock"):
		cast_rallied=true
		var i:=0
		for member in ["party_khim","party_aom","party_ek"]:
			if actors.has(member):
				actors[member].global_position=marks.dock.global_position+Vector3([-1.25,0.35,1.68][i],0.02,0.9)
				actors[member].rotation.y=0.2*(1-i)
			i+=1
	if ui.modal:return
	nearest=nearest_to_player()
	ui.prompt.visible=nearest!=""
	if nearest!="":ui.prompt.text="[ E ]   "+item_name(nearest)
	update_objective()

func update_objective():
	ui.chapter.text=t("คลองตาล    /    ตุลาคม ๒๕๔๗","KHLONG TAN    /    OCTOBER 2004")
	var obj=""
	match inv.stage:
		"entry":obj=t("เปิดบานไม้เข้าตลาด","Lift the market shutter")
		"meet":obj=t("หาร้านของชำ คุยกับป้ามะลิ","Find Mali at the grocery counter")
		"investigate":obj=t("ตรวจสมุด ประกาศ และใบรับข้าว","Check the ledger, pier notice and rice receipt")+"   %d / 3"%inv.facts.size()
		"compare","decide":obj=t("กลับไปเทียบหลักฐานกับป้ามะลิ","Return to Mali and compare the records")
		"listen":obj=t("ตามเสียงไปหาเงาที่ท่าน้ำ","Find the figure by the landing")
		"rally":obj=t("กลับไปรวมทีมที่เรือ","Regroup at the moored boat")
	ui.quest.text=obj

func reopen_world():
	page="";p.cam.current=true;ui.clear_modal();p.touch_walk=-1;p.touch_look=-1;p.stick=Vector2.ZERO;p.locked=false
	if not DisplayServer.is_touchscreen_available() and DisplayServer.get_name()!="headless":
		p.ignore_look_until=Time.get_ticks_msec()+330
		Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
	update_objective()

func sheet(id:String,feedback:String=""):
	page=id;p.locked=true;Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	var tag=t("บ้านคลองตาล  /  ตุลาคม ๒๕๔๗","BAN KHLONG TAN  /  OCTOBER 2004")
	var title:="";var body:="";var opts:Array=[]
	match id:
		"cover":
			title=t("เที่ยวสุดท้ายที่ไม่ได้กลับ","The Last Crossing")
			body=t("ปีที่แล้ว ทางการบอกว่าคนท้ายคุ้งขึ้นรถเที่ยวสุดท้ายหมดแล้ว คืนนี้มีเสียงคนขอให้เซ็นรับของ ดังมาจากท่าน้ำที่ไม่มีใครอยู่","Last year, the report said everyone from the bend took the last truck out. Tonight someone at the empty landing is asking you to sign for a delivery.")
			opts=[["begin",t("เข้าเล่นเป็นต้น","Play as Ton")],["lang",t("English","ภาษาไทย")]]
		"pause":
			title=t("พักที่ชายคา","Under the eaves")
			body=t("เดิน WASD / ลูกศร · เมาส์มอง · E สำรวจ · Esc พัก   |   จอสัมผัส: ลากซ้ายเดิน ลากขวามอง","WASD / arrows to walk · Mouse to look · E to inspect · Esc to pause   |   Touch: left drag to walk, right drag to look.")
			opts=[["leave",t("เล่นต่อ","Resume")],["lang",t("English","ภาษาไทย")],["restart",t("เริ่มบทใหม่","Restart chapter")]]
		"shutter":
			title=t("บานเลื่อนหน้าตลาด","The market shutter")
			body=t("ชายบานเหล็กติดพื้น เอกยกบานค้างไว้ แสงจากร้านของชำลอดออกมาตามร่อง","The corrugated shutter catches against the wet floor. Ek lifts its weight; light from the grocery cuts through the gap.")
			opts=[["lift",t("ดึงสลักขณะเอกยกบาน","Slide the bolt while Ek holds the shutter")],["leave",t("ถอยออกมา","Step away")]]
		"talk":
			title=t("มะลิ  /  ร้านของชำ","Mali  /  Grocer")
			body=t("“ป้าไม่อยากให้เอ็งอ่านบัญชีเล่มนี้ต่อหน้าคนทั้งตลาด … เพราะมีชื่อคนที่ยังหายใจอยู่”","“Don't read that ledger aloud in the market. Some of the people in it are still breathing.”")
			opts=[["ask",t("ถามเรื่องเรือที่ยังออกหลังน้ำมา","Ask which boats still ran that night")],["leave",t("ไว้ค่อยคุย","Come back later")]]
		"ask":
			title=t("เรือข้าวของป้า","Her rice boat")
			body=t("“เรือโดยสารหยุด แต่เรือขนข้าวของป้าไม่ได้หยุด” มะลิดันบัญชีมาให้ บอกให้เทียบกับประกาศที่เสากับใบรับบนกระสอบริมน้ำ","“The passenger service stopped. My rice boat didn't.” She slides the ledger over. Compare it with the notice on the post and the receipt on the sacks by the water.")
			opts=[["meet",t("รับปากว่าจะตรวจเอกสารเอง","Tell her you'll check the records")]]
		"ledger","notice","crate":
			evidence_page=id
			tag=t("เอกสารตัวจริง   /   คืนอพยพ ๒๕๔๖","ORIGINAL RECORD   /   FLOOD NIGHT 2003")
			title=item_name(id)
			if id=="ledger":
				body=t("ท่าตลาด  ๑๘.๑๐ น.\nรถเที่ยวสุดท้ายออกแล้ว · ช่องนับคน: ไม่ได้ลงยอด\nกระดาษคนละหมึกเย็บทับ: “อพยพครบ”","Market landing  18:10\nLast truck departed. Passenger count: left blank.\nA slip in different ink is stapled on top: “Evacuation complete.”")
				opts=[["last_truck",t("ขีดเส้นใต้: รถออก ไม่ได้ระบุจำนวนคน","Mark: departure recorded, but no head count")],["all_safe",t("สรุป: ทุกคนขึ้นรถแล้ว","Mark: every resident boarded")]]
			elif id=="notice":
				body=t("ติดประกาศ  ๑๗.๓๐ น.\nงดเดินเรือโดยสารที่ท่าบน จนกว่าระดับน้ำจะลด\nนายท่า · หมึกสีน้ำเงิน","Posted  17:30\nPassenger sailings from the UPPER pier suspended until the water recedes.\nSigned by the harbourmaster in blue ink.")
				opts=[["no_boats",t("ขีดเส้นใต้: เรือทุกลำหยุด","Mark: all boats were grounded")],["upper_only",t("ขีดเส้นใต้: เฉพาะเรือโดยสารท่าบน","Mark: upper-pier passenger service only")]]
			else:
				body=t("สำเนาใบรับสินค้า  ๑๙.๒๕ น.\nข้าวสาร ๓ กระสอบ · ท่าล่าง · มีตรารับเปียกฝน\nชื่อผู้รับอ่านไม่ออก","Delivery carbon  19:25\nThree rice sacks · LOWER pier · wet receiving stamp\nThe recipient's name is illegible.")
				opts=[["lower_three",t("วงตรารับข้าวที่ท่าล่าง","Circle the lower-pier receiving stamp")],["cargo_left",t("จดว่าไม่มีใครมารับข้าว","Mark the delivery as unclaimed")]]
			opts.append(["leave",t("วางเอกสาร","Put it down")])
		"compare":
			tag=t("ที่โต๊ะป้ามะลิ    /    เรียงเวลา","MALI'S COUNTER    /    RECONSTRUCTION")
			title=t("สามใบนี้บอกอะไรได้จริง?","What can the three records prove?")
			body=t("๑๗.๓๐ ท่าบนงดเรือโดยสาร  •  ๑๘.๑๐ รถเที่ยวสุดท้ายออก  •  ๑๙.๒๕ ท่าล่างรับข้าว","17:30 Upper passenger service stops  •  18:10 Last truck departs  •  19:25 Lower pier signs for rice")
			opts=[["boat_rescue",t("เรือโดยสารพาคนที่เหลือออกไปหมด","A passenger boat evacuated everyone else")],["received_after",t("ยังมีคนรับข้าว หลังรายงานว่าอพยพครบ","Someone received rice after the all-clear")],["same_person",t("ชื่อคนเซ็นรับคือคนขับรถ","The driver signed the receipt")]]
		"decide":
			title=t("บัญชีนี้เป็นของใคร?","Whose record is this?")
			body=t("อ้อม: “คนบ้านกูยังอยู่กันตอนนั้น... พวกมึงเขียนว่าอพยพหมดได้ไง”\nมะลิมองไปที่ลายมือผู้รับ ต้นตัดสินใจว่าจะเก็บหรือเปิดหลักฐานอย่างไร","Aom: “My neighbours were still there. How could anyone write that everyone got out?”\nMali looks at the signature. Ton must decide what leaves the shop.")
			opts=[["copy",t("ทำสำเนา ปิดชื่อ เก็บพยานไว้กับป้า","Make a redacted copy; leave the witness with Mali")],["publish",t("นำรายการไปประกาศ แต่ไม่อ่านชื่อออกอากาศ","Release the entries without reading the names")]]
		"tune":
			title=t("เสียงจากท่าล่าง","A voice from below")
			body=t("เสียงเคาะแบ่งเป็นสามกลุ่ม ฟังหรือดูขีดสัญญาณบนเครื่องอัด แล้วกดจำนวนครั้งทีละกลุ่ม","There are three groups of knocks. Listen, or watch the recorder needle. Enter each group’s knock count in order.")+"   %d / 3"%inv.pulse_index
			opts=[["band1",t("I     หนึ่งครั้ง","I     One knock")],["band2",t("II    สองครั้ง","II    Two knocks")],["band3",t("III   สามครั้ง","III   Three knocks")],["leave",t("ลดเครื่องอัดเสียง","Lower the recorder")]]
		"done":
			tag=t("จบบททดลอง    /    คลองตาล","CHAPTER COMPLETE    /    KHLONG TAN")
			title=t("สำเนาที่ไม่มีชื่อ","The unsigned copy") if inv.choice=="copy" else t("ข่าวจากท่าล่าง","News from the lower pier")
			body=t("มะลิเก็บต้นฉบับไว้ คืนนี้ไม่มีชื่อใครออกจากร้าน แต่เวลาบนใบรับข้าวจะไม่หายไปอีก","Mali keeps the original. No name leaves her shop tonight, but the time on that receipt will not disappear again.") if inv.choice=="copy" else t("ชาวตลาดรวมตัวกันฟังเวลารับของจากต้น มะลิพับบัญชีเก็บเองและไม่ยอมให้ต้นยืมอีก","The market gathers to hear the delivery time. Mali folds the original shut herself; she will not lend it to Ton again.")
			opts=[["restart",t("เล่นใหม่ ลองอีกทาง","Replay the crossing")],["lang",t("English","ภาษาไทย")]]
	if feedback!="": body+="\n\n"+feedback
	ui.show_sheet(tag,title,body,opts)
	ui.visual_mode(id)
	if id=="cover":
		view_cam.current=true
		view_cam.global_position=Vector3(0.7,3.35,5.84)
		view_cam.look_at(Vector3(-2.4,1.3,-6.4))
	elif id in ["talk","ask","decide","compare"] and marks.has("mali"):
		var at:Vector3=marks.mali.global_position+Vector3.UP*1.45
		view_cam.global_position=at+Vector3(2.15,0.05,1.60)
		view_cam.look_at(at+Vector3(0.59,-0.04,-0.80));view_cam.current=true
		if actors.has("mali"):
			var seat:Vector3=actors.mali.global_position
			var eye:Vector3=view_cam.global_position
			actors.mali.look_at(Vector3(eye.x,seat.y,eye.z),Vector3.UP)
	elif id in ["ledger","notice","crate"] and marks.has(id):
		var at:Vector3=marks[id].global_position
		view_cam.global_position=at+Vector3(1.7,0.8,1.47)
		view_cam.look_at(at+Vector3(0.50,0,-0.57));view_cam.current=true
	elif id=="tune" and marks.has("ghost"):
		var at:Vector3=marks.ghost.global_position+Vector3.UP*1.30
		view_cam.global_position=at+Vector3(1.90,0.30,2.5)
		view_cam.look_at(at+Vector3(0.50,0,-0.57));view_cam.current=true

func act(code:String):
	match code:
		"lang":ui.th=not ui.th;sheet(page);return
		"begin":
			reopen_world()
			ui.say(t("WASD เดิน · เมาส์มอง · E สำรวจ   |   มือถือ: ลากซ้ายเดิน ลากขวามอง","WASD to walk · Mouse to look · E to inspect   |   Touch: drag left to move, right to look"))
			return
		"leave":reopen_world();return
		"restart":get_tree().reload_current_scene();return
		"lift":
			if inv.enter_market():
				for method in ["open_shutter","open_barrier","lift_shutter"]:
					if world.has_method(method):world.call(method);break
				reopen_world();ui.say(t("เอก: ไปเลยต้น เดี๋ยวทางนี้กูจัดการเอง","Ek: Go, Ton. I've got the shutter."));return
		"ask":sheet("ask");return
		"meet":
			if inv.meet():reopen_world();return
	if page in ["ledger","notice","crate"]:
		var source:=page
		if inv.mark_fact(page,code):
			reopen_world()
			match source:
				"ledger":ui.say(t("ขิม: รถออกไปแล้วจริง แต่ไม่มีใครจดว่าคนขึ้นรถกี่คน อย่าเพิ่งเชื่อกระดาษที่เย็บทับเลยนะต้น","Khim: That truck left, yes. Nobody counted who got on. Don't take that stapled slip at its word, Ton."))
				"notice":ui.say(t("เอก: เขางดเรือโดยสารที่ท่าบน ไม่ได้สั่งปิดท่าล่างเสียหน่อย","Ek: They suspended the upper ferry. Nothing here says the lower pier closed."))
				"crate":ui.say(t("อ้อม: ตรารับยังอยู่ แต่น้ำลบชื่อคนเซ็นไปแล้ว","Aom: The stamp is still here. The water took the name."))
		else:
			sheet(page,t("ต้น: ตัวหนังสือตรงไหนยืนยันข้อสรุปนั้น?","Ton: Which words actually support that reading?"))
		return
	if page=="compare":
		if inv.deduce(code):sheet("decide")
		else:sheet("compare",t("ขิม: เรารู้ว่าเกิดอะไรขึ้น แต่ยังไม่รู้ว่าใคร","Khim: We know what happened, not who did it."))
		return
	if page=="decide":
		if inv.decide(code):
			reopen_world();ui.say(t("มีเสียงเคาะดังมาจากหลังร้าน","Knocking carries from the landing behind the shop."))
		return
	if page=="tune" and code.begins_with("band"):
		var pass_step:bool=inv.tune(int(code.right(1)))
		if inv.stage=="rally":
			reopen_world();ui.say(t("ขิม: คุณปรีชา เรารู้แล้วว่าคุณอยู่ที่นี่","Khim: Preecha, we know you were here."))
		else:
			sheet("tune","" if pass_step else t("คลื่นขาด ลองฟังจังหวะแรกใหม่","Signal lost. Listen from the first group again."))
		return

func interact():
	if ui.modal:return
	nearest=nearest_to_player()
	match nearest:
		"barrier":sheet("shutter")
		"mali":
			if inv.stage=="meet":sheet("talk")
			elif inv.stage=="compare":sheet("compare")
			elif inv.stage=="decide":sheet("decide")
		"ledger","notice","crate":sheet(nearest)
		"ghost":
			wave_clock=0.0;last_bell=-1;sheet("tune")
		"dock":
			if inv.finish():sheet("done")

func _input(ev):
	if not is_node_ready() or not ui.is_inside_tree(): return
	if ev is InputEventKey and ev.pressed and not ev.echo:
		if ev.keycode==KEY_E and not ui.modal:interact();get_viewport().set_input_as_handled()
		elif ev.keycode==KEY_ESCAPE and inv.stage!="done":
			if not ui.modal:sheet("pause")
			elif page not in ["cover","decide"]:reopen_world()
			get_viewport().set_input_as_handled()
	if ev is InputEventJoypadButton and ev.pressed:
		if ev.button_index==JOY_BUTTON_A and not ui.modal:interact()
		elif ev.button_index==JOY_BUTTON_START and not ui.modal:sheet("pause")
	if ev is InputEventMouseButton and ev.pressed and not ui.modal and Input.mouse_mode!=Input.MOUSE_MODE_CAPTURED and not DisplayServer.is_touchscreen_available():
		p.ignore_look_until=Time.get_ticks_msec()+330
		Input.mouse_mode=Input.MOUSE_MODE_CAPTURED

func setup_knock_sound():
	# Original hollow timber taps: impulse-excited damped wood modes, no voice recording.
	var stream:=AudioStreamWAV.new()
	stream.mix_rate=22050
	stream.format=AudioStreamWAV.FORMAT_16_BITS
	var samples:=PackedByteArray()
	samples.resize(4400*2)
	var rng:=RandomNumberGenerator.new()
	rng.seed=715
	for i in 4400:
		var sec:float=float(i)/22050.0
		var val:=0.30*sin(TAU*173.0*sec)*exp(-sec*35.0)+0.16*sin(TAU*427.0*sec)*exp(-sec*62.0)+0.13*rng.randf_range(-1.,1.)*exp(-sec*240.0)
		samples.encode_s16(i*2,roundi(val*32767.0))
	stream.data=samples
	synth=AudioStreamPlayer.new();synth.stream=stream;synth.volume_db=-5.0;add_child(synth)

func update_knocks(dt:float):
	var prev:=wave_clock
	wave_clock+=dt
	var phase:=fmod(wave_clock,5.0)
	if floori(prev/5.0)!=floori(wave_clock/5.0):last_bell=-1
	for i in KNOCK_TIMES.size():
		if phase>=KNOCK_TIMES[i] and i>last_bell:
			last_bell=i
			synth.play()
	var group:=1 if phase<1.42 else (2 if phase<2.44 else 3)
	var count:=0
	if group==1:count=clampi(last_bell+1,0,2)
	elif group==2:count=1 if last_bell>=2 else 0
	else:count=clampi(last_bell-2,0,3)
	ui.eyebrow.text=t("หัวอ่าน","RECORDER")+"   %d / 3     "%group+"▮ ".repeat(count)
