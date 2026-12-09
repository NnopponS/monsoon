extends RefCounted
## Four small instruments. The saved state is data, not UI: an opened frame,
## recorded receipt, or marked splice survives a language switch and reload.
## An action's node is part of its ID so double clicks cannot cross a step.
## `complete` is additive but derived during every sanitize cycle; `filed_ending`
## is market-only additive migration data. Neither replaces the terminal `ending`.

# Each instrument node: [readout EN, TH, controls]. Control rows are
# [id, destination, label EN, TH, optional refusal EN, TH]. A dash means a
# plausible but uncorroborated reading. The two exits are actual editorial choices.
const MACHINES := {
 "market": {
  "title":["Mali’s folding ledger","บัญชีพับของป้ามะลิ"],
  "nodes":{
   "start":["The till strip reads BUS → shutter closed. A second sheet is still folded under the brass ferry token.","แถบกระดาษที่ลิ้นชักเขียนว่า รถออก → ปิดร้าน มีกระดาษอีกใบพับอยู่ใต้เหรียญเรือ",[
    ["bus","-","File the bus slip as the last delivery","เก็บตั๋วรถเป็นหลักฐานเที่ยวสุดท้าย","The bus slip has no consignee. The token is holding down a separate receipt.","ตั๋วรถไม่มีชื่อผู้รับ ใต้เหรียญยังมีใบรับของอีกใบ"],
    ["lift","manifest","Lift the token and unfold the receipt","ยกเหรียญแล้วคลี่ใบรับของ"]]],
   "manifest":["Three rice sacks. Dispatch: AFTER THE BUS. Receipt: a dry thumbprint under a fold. The pier stamp shows its letters backwards.","ข้าวสารสามกระสอบ ออกหลังรถเที่ยวสุดท้าย รอยนิ้วมือใต้รอยพับยังแห้งอยู่ ส่วนตัวอักษรในตราท่าเรือกลับด้าน",[
    ["open","start","Turn back to the till strip","พลิกกลับไปดูตั๋วรถ"],
    ["mirror","stamp","Hold the stamp to the lamp from behind","ยกตราทาบไฟแล้วอ่านจากด้านหลัง"],
    ["guess","-","Write ‘nobody home’ in the margin","เขียนว่า ‘ไม่มีคนอยู่’ ที่ริมกระดาษ","Then who took receipt of the baskets? Read the second pier stamp.","แล้วใครรับเข่งไป? ลองอ่านตราท่าเรือบนใบรับของ"]]],
   "stamp":["LOWER LANDING. Mali matches the brass token to the receipt. Three sacks of rice were received here after the last bus. What should the village keep?","ท่าล่าง ป้ามะลิเทียบเหรียญเรือกับใบรับของ หลังรถเที่ยวสุดท้ายออก ที่นี่รับข้าวสารสามกระสอบ จะเก็บหลักฐานแบบไหนดี",[
    ["copy","!signal","Post the delivery details, not the thumbprint","ติดเฉพาะรายการรับของ ไม่ลงรอยนิ้วมือ"],
    ["wrap","!seal","Wrap the stamped original for Mali","ห่อใบรับของฉบับจริงไว้ให้ป้ามะลิ"]]]
  }
 },
 "school":{
  "title":["Yaem’s enlarger","เครื่องอัดขยายของครูแย้ม"],
  "nodes":{
   "start":["In the enlarger the school print ends neatly at the river. The negative extends past the print on the right.","ในเครื่องอัดขยาย ขอบภาพที่โรงเรียนติดไว้ตัดพอดีกับแม่น้ำ แต่ฟิล์มทางขวายังยาวต่อไป",[
    ["focus","-","Turn the focus wheel","หมุนปุ่มปรับความชัด","The visible faces sharpen. No amount of focus shows what the paper mask covers.","ใบหน้าชัดขึ้น แต่ปรับความชัดแค่ไหนก็ไม่เห็นส่วนที่หน้ากากกระดาษบังไว้"],
    ["slide","edge","Slide the paper mask to the right","เลื่อนหน้ากากกระดาษไปทางขวา"]]],
   "edge":["Three stilt houses appear. A pencil house on the envelope is signed FON, AGE NINE. Move the transparent speaker diagram over the strip.","บ้านใต้ถุนสูงสามหลังปรากฏขึ้น บนซองฟิล์มมีรูปบ้านดินสอพร้อมลายเซ็น ฝน อายุ ๙ ขวบ ข้างกันมีผังลำโพงบนแผ่นใส",[
    ["mask","start","Close the mask to compare the wall print","ปิดหน้ากากเพื่อเทียบภาพติดผนัง"],
    ["roof","-","Line up the diagram with the pencil roof","ทาบผังกับหลังคาที่วาดดินสอ","The drawing has no scale. The stairs and the mast appear on both the film and the diagram.","ภาพวาดไม่มีมาตราส่วน แต่บันไดกับเสาปรากฏทั้งบนฟิล์มและในผัง"],
    ["mast","proof","Register the mast and stairs in both layers","เลื่อนให้เสาและบันไดของภาพทั้งสองตรงกัน"]]],
   "proof":["Now the loudspeaker arrow points away from the three houses. The drawn fourth house is a memory, not a surveyed address.","ลูกศรลำโพงชี้ไปคนละทางกับบ้านสามหลัง ส่วนบ้านหลังที่สี่เป็นภาพจากความทรงจำ ไม่ใช่ตำแหน่งที่สำรวจ",[
    ["trace","!signal","Trace the blind patch without faces","ลอกเฉพาะเขตที่เสียงไปไม่ถึง ไม่เก็บใบหน้า"],
    ["sleeve","!seal","Return the full negative to the class sleeve","คืนฟิล์มเต็มกรอบไว้ในซองของชั้นเรียน"]]]
  }
 },
 "pump":{
  "title":["Rit’s return board","แผงเสียงตอบของลุงฤทธิ์"],
  "nodes":{
   "start":["The switch log has two ticks. The return monitor is listening to NEAR. Its needle jumps twice in the same rhythm.","สมุดสวิตช์มีรอยติ๊กสองครั้ง แผงตั้งฟังฝั่งใกล้ เข็มกระดิกสองทีในจังหวะเดิม",[
    ["mark","-","Mark both banks as heard","ลงว่ายืนยันแล้วทั้งสองฝั่ง","Both ticks belong to one bank. Change the return, not the outgoing volume.","ทั้งสองขีดมาจากฝั่งเดียว เปลี่ยนช่องรับ ไม่ใช่เพิ่มเสียงส่ง"],
    ["far","far","Turn the return selector to FAR","หมุนตัวเลือกช่องรับไปยังฝั่งไกล"]]],
   "far":["FAR is quiet. The test card offers LOOP (a local echo) and RETURN (leave a gap for the other end).","ช่องฝั่งไกลเงียบอยู่ บัตรทดสอบมี วนกลับ (เสียงสะท้อนที่เครื่อง) และ รอตอบ (เว้นช่องให้อีกฝั่งพูด)",[
    ["near","start","Compare the near-bank track","เทียบเสียงจากฝั่งใกล้"],
    ["loop","loop","Press LOOP","กด วนกลับ"],
    ["wait","answer","Press RETURN and leave a reply gap","กด รอตอบ แล้วเว้นจังหวะ"]]],
   "loop":["Your own tap comes back without a breath between beats. The far-bank column stays blank.","เสียงเคาะของตัวเองดังกลับทันทีโดยไม่มีช่วงหายใจ ช่องยืนยันฝั่งไกลยังว่าง",[
    ["release","far","Release LOOP; listen to the far channel","ปล่อยปุ่ม วนกลับ แล้วฟังฝั่งไกล"]]],
   "answer":["An operator across the water answers the new test: ‘I hear you now, not then.’ The earlier warning is still unconfirmed.","คนอีกฝั่งตอบการทดสอบครั้งใหม่ว่า ‘ตอนนี้ได้ยินแล้ว แต่คืนนั้นไม่ได้ยิน’ คำเตือนในบันทึกเดิมยังไม่มีการยืนยัน",[
    ["call","!signal","Leave a gap on every public test call","เว้นช่องให้ตอบทุกครั้งที่ทดสอบสัญญาณ"],
    ["log","!seal","Keep the old blank beside the new reply","เก็บช่องว่างเดิมคู่กับใบบันทึกคำตอบใหม่"]]]
  }
 },
 "tower":{
  "title":["Fon’s splicing block","รางต่อเทปของฝน"],
  "nodes":{
   "start":["At the first chalk mark: ‘Don’t come back…’ The tape breaks. Under the second mark someone taps twice, then once, the way Fon knocks on Khim’s shutter.","ที่ขีดชอล์กแรกมีเสียง ‘อย่ากลับมา…’ แล้วเทปขาด ตรงขีดที่สองมีเสียงเคาะสองที เว้น แล้วเคาะอีกที แบบที่ฝนเคาะบานเกล็ดบ้านขิม",[
    ["end","-","Cut at the first silence","ตัดตรงช่องเงียบแรก","That turns half a sentence into an order. Look for the matching knock on the loose tail.","แบบนั้นจะทำให้ครึ่งประโยคกลายเป็นคำสั่ง ลองหาเสียงเคาะที่ตรงกันบนปลายเทป"],
    ["cue","tail","Cue the loose end at the three knocks","ตั้งปลายเทปตรงเสียงเคาะสามที"]]],
   "tail":["Now the words run into ‘…by the lower pier.’ A lullaby begins after the room tone changes. Fon wants the route warning, not her mother’s tape.","ตอนนี้ประโยคต่อเป็น ‘…ทางท่าน้ำล่างนะ’ จากนั้นเสียงห้องเปลี่ยนแล้วมีเพลงกล่อมเด็ก ฝนต้องการเฉพาะคำเตือนเส้นทาง ไม่ใช่เทปของแม่",[
    ["whole","-","Include the lullaby as proof of identity","ใส่เพลงกล่อมเป็นหลักฐานยืนยันตัวฝน","It is a separate private recording. The knock already matches; compare the room tone at the splice.","นั่นเป็นเทปส่วนตัวคนละม้วน เสียงเคาะตรงกันแล้ว ให้เทียบเสียงห้องที่รอยต่อ"],
    ["rewind","start","Wind back to the first mark","กรอกลับไปยังขีดแรก"],
    ["splice","master","Splice the warning up to the room change","ต่อเฉพาะคำเตือนก่อนเสียงห้องเปลี่ยน"]]],
   "master":["Played together, the warning is about the lower pier, not a goodbye. You set her mother’s reel aside, untouched.","พอฟังเต็มประโยคก็รู้ว่าเป็นคำเตือนให้เลี่ยงท่าล่าง ไม่ใช่คำลา ขิมแยกเทปของแม่ไว้โดยไม่แตะต้อง",[
    ["monitor","!signal","Put the route excerpt on the listening desk","วางเสียงเตือนสั้น ๆ ไว้ที่โต๊ะฟัง"],
    ["case","!seal","Give Fon the edited route reel in its case","ส่งเทปคำเตือนฉบับตัดต่อพร้อมกล่องคืนฝน"]]]
  }
 }
}

const TERMINAL_ENDINGS := ["signal","seal"]
# Additive save key used only by market. It records which terminal custody the
# immutable ledger filing implies, so the reconstruction can reject a contradictory
# second answer without ever overwriting the player's original filing.
const MARKET_FILED_ENDING_KEY := "filed_ending"

static func _tr(pair:Array, lang:String) -> String:
	return String(pair[1 if lang == "th" else 0])

static func _clean(district:String, raw:Dictionary) -> Dictionary:
	var state := {"district":district,"seen":0,"node":"start","ending":"","refusal":"","complete":false}
	if not MACHINES.has(district) or String(raw.get("district",district)) != district: return state
	state.seen=clampi(int(raw.get("seen",0)),0,3)
	var node := String(raw.get("node","start"))
	var nodes:Dictionary=MACHINES[district].nodes
	if nodes.has(node): state.node=node
	if int(state.seen)==3 and String(raw.get("ending","")) in TERMINAL_ENDINGS:
		state.ending=String(raw.ending)
	# `complete` is a sanitized derived cache, never independent proof. Corrupt
	# true values cannot mint completion, and corrupt false values cannot erase a
	# valid terminal ending through save/restore cycles.
	state.complete=int(state.seen)==3 and String(state.ending) in TERMINAL_ENDINGS
	state.refusal=String(raw.get("refusal",""))
	if district=="market" and String(raw.get(MARKET_FILED_ENDING_KEY,"")) in TERMINAL_ENDINGS:
		state[MARKET_FILED_ENDING_KEY]=String(raw.get(MARKET_FILED_ENDING_KEY,""))
	return state

static func sanitize(district:String, raw:Variant) -> Dictionary:
	return _clean(district,raw if raw is Dictionary else {})

static func complete(state:Variant, district_hint:String="") -> bool:
	if not (state is Dictionary): return false
	# Callers that know which progress key supplied the state should pass that
	# district as a hint. This prevents a corrupted cross-district record from
	# completing the wrong receiver while still allowing the simple one-argument
	# query for reducer-owned data.
	var district := district_hint if not district_hint.is_empty() else String(state.get("district",""))
	if not MACHINES.has(district): return false
	return bool(_clean(district,state).get("complete",false))

static func custody_ending(state:Variant, district_hint:String="") -> String:
	# The reducer's `ending` remains the historical instrument answer. For market,
	# a validated filed ledger decision is the externally authoritative custody
	# fact, so epilogues and other downstream readers should use this projection.
	if not (state is Dictionary): return ""
	var district := district_hint if not district_hint.is_empty() else String(state.get("district",""))
	if district=="market":
		var filed:=String(state.get(MARKET_FILED_ENDING_KEY,""))
		if filed in TERMINAL_ENDINGS: return filed
	var ending:=String(state.get("ending",""))
	return ending if ending in TERMINAL_ENDINGS else ""

static func reconcile_filing(district:String, state:Variant, filed_ending:String) -> Dictionary:
	var out:=_clean(district,state if state is Dictionary else {})
	# Treat the additive link as a synchronized cache of the immutable filing,
	# never as independent proof. An empty or invalid canonical policy clears an
	# orphaned cache; a valid policy is authoritative.
	out.erase(MARKET_FILED_ENDING_KEY)
	if district=="market" and filed_ending in TERMINAL_ENDINGS:
		out[MARKET_FILED_ENDING_KEY]=filed_ending
	return out

static func _filing_note(matches:bool, lang:String) -> String:
	if matches:
		return _tr(["Consistent with the ledger already filed with Mali.","สอดคล้องกับบัญชีที่ขิมเลือกเก็บไว้กับป้ามะลิแล้ว"],lang)
	return _tr(["Conflicts with the ledger already filed with Mali.","ขัดกับบัญชีที่ขิมเลือกเก็บไว้กับป้ามะลิแล้ว"],lang)

static func _filing_refusal(lang:String) -> String:
	return _tr(["Mali already filed the ledger the other way. The notebook cannot overwrite that custody choice; choose the matching record.","ป้ามะลิเก็บบัญชีไว้อีกแบบแล้ว บันทึกภาคสนามเขียนทับการตัดสินใจนั้นไม่ได้ เลือกบันทึกที่ตรงกัน"],lang)

static func observe(district:String, state:Dictionary, index:int) -> Dictionary:
	var out:=_clean(district,state)
	if MACHINES.has(district) and index in [0,1]:
		out.seen=int(out.seen) | (1 << index)
	return out

static func panel(district:String, state:Dictionary, lang:String) -> Dictionary:
	var s:=_clean(district,state)
	var valid:=MACHINES.has(district)
	var ready:=valid and int(s.seen)==3
	var done:=ready and bool(s.get("complete",false))
	var p:Dictionary={"ready":ready,"complete":done,"choices":[],"title":"","body":""}
	if not valid: return p
	var machine:Dictionary=MACHINES[district]
	p.title=_tr(machine.title,lang)
	p.eyebrow=_tr(["FIELD RECONSTRUCTION","ปะติดปะต่อหลักฐาน"],lang)
	if done:
		p.body=_tr(["Reconstruction recorded.","บันทึกผลแล้ว"],lang)
		return p
	if not ready:
		p.body=_tr(["Find both pieces of evidence first.","เก็บหลักฐานให้ครบสองชิ้นก่อน"],lang)
		return p
	var node:Array=machine.nodes[s.node]
	p.body=_tr(node,lang)
	var filed:=String(s.get(MARKET_FILED_ENDING_KEY,"")) if district=="market" else ""
	for row:Array in node[2]:
		var id:="recon:%s:%s:%s"%[district,s.node,row[0]]
		var destination:=String(row[1])
		var description:=""
		var terminal:=destination.begins_with("!")
		if terminal and not filed.is_empty():
			description=_filing_note(destination.substr(1)==filed,lang)
		p.choices.append({"id":id,"title":_tr([row[2],row[3]],lang),"description":description})
		if row.size()==6 and String(s.refusal)==id:
			p.body=_tr([row[4],row[5]],lang)+"\n"+String(p.body)
		elif terminal and not filed.is_empty() and String(s.refusal)==id:
			p.body=_filing_refusal(lang)+"\n"+String(p.body)
	return p

static func answer(district:String,state:Dictionary,choice_id:String,lang:String) -> Dictionary:
	var s:=_clean(district,state)
	var out:Dictionary={"state":s,"accepted":false,"feedback":"","complete":bool(s.get("complete",false))}
	if not MACHINES.has(district) or int(s.seen)!=3 or out.complete: return out
	var node:Array=MACHINES[district].nodes[s.node]
	for row:Array in node[2]:
		if choice_id!="recon:%s:%s:%s"%[district,s.node,row[0]]: continue
		var destination:=String(row[1])
		if destination=="-":
			s.refusal=choice_id
			out.feedback=_tr([row[4],row[5]],lang)
			return out
		if destination.begins_with("!"):
			var terminal:=destination.substr(1)
			var filed:=String(s.get(MARKET_FILED_ENDING_KEY,"")) if district=="market" else ""
			if not filed.is_empty() and terminal!=filed:
				# The immutable ledger filing was the player's real editorial choice.
				# Do not silently overwrite either fact; reject the contradictory
				# notebook answer with explicit feedback and keep the terminal open.
				s.refusal=choice_id
				out.feedback=_filing_refusal(lang)
				return out
			s.refusal=""
			out.accepted=true
			s.ending=terminal
			s.complete=true
			out.complete=true
			out.feedback=_tr(["Reconstruction recorded.","บันทึกผลแล้ว"],lang)
		else:
			s.refusal=""
			out.accepted=true
			s.node=destination
		return out
	return out
