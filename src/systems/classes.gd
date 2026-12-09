extends RefCounted
## These IDs are save/room identifiers, not translated display text. Old saves
## retain their class and tool. Every profile uses a different existing tool
## and specializes it without changing its inputs or enabling it for new roles.

const GE:=preload("res://src/systems/gear.gd")
const CLASSES := [
	{
		"id":"listener","slug":"signal_engineer","en":"Signal Engineer","th":"วิศวกรสัญญาณ",
		"detail_en":"Tuned recorder pulses reach farther and use less charge. Best against a single echo.",
		"detail_th":"จูนเครื่องอัดเทปให้ส่งคลื่นได้ไกลขึ้นและใช้พลังน้อยลง เหมาะกับเงาทีละตัว",
		"ability_en":"Filter tuning","ability_th":"จูนตัวกรอง",
		"lore_en":"A reply that comes too quickly might never have crossed the canal. Listen to the return before you trust the log.",
		"lore_th":"เสียงตอบที่กลับมาเร็วเกินไปอาจยังไม่เคยข้ามคลอง ฟังช่องรับกลับก่อนเชื่อสิ่งที่เขียนในสมุด",
		"passive_en":"Fastest emergency hand-crank","passive_th":"หมุนกำลังคลื่นฉุกเฉินเร็วที่สุด",
		"tradeoff_en":"One echo per pulse","tradeoff_th":"คลื่นหนึ่งครั้งโดนเงาได้ทีละตัว",
		"gear":"recorder","color":"#92e0cd","hp":0.0,"speed":1.0,"impact":1.20,"armor":0.0,"regen":0.2,"dash":1.0,"energy":27.0,
		"specialty":{"range":1.16,"cost":.82}
	},
	{
		"id":"keeper","slug":"photographer","en":"Photographer","th":"ช่างภาพ",
		"detail_en":"Focus the Mirror Lantern into a farther-reaching flash. Give yourself space to line up every shot.",
		"detail_th":"เล็งตะเกียงกระจกเพื่อส่งแสงวาบได้ไกลขึ้น ถอยให้มีระยะก่อนจัดแนวแสงแต่ละครั้ง",
		"ability_en":"Long exposure","ability_th":"เปิดหน้ากล้องนาน",
		"lore_en":"The official print stopped at the waterline. You learned to look past the edge of the frame.",
		"lore_th":"รูปที่ติดประกาศถูกตัดพอดีขอบน้ำ คุณจึงรู้ว่าบางครั้งเรื่องสำคัญอยู่นอกกรอบ",
		"passive_en":"Faster dodges than the Engineer","passive_th":"พุ่งหลบได้ถี่กว่าวิศวกรสัญญาณ",
		"tradeoff_en":"Longest pause between flashes","tradeoff_th":"ต้องรอระหว่างการยิงแสงวาบนานที่สุด",
		"gear":"lantern","color":"#e6aaca","hp":4.0,"speed":1.0,"impact":1.03,"armor":0.04,"regen":0.24,"dash":0.92,"energy":25.0,
		"specialty":{"range":1.18,"power":1.07,"aim_delta":-.009}
	},
	{
		"id":"warden","slug":"mechanic","en":"Mechanic","th":"ช่างกล",
		"detail_en":"A reinforced Storm Bell sweeps up to five nearby echoes. You can take more hits but move more slowly.",
		"detail_th":"เสริมระฆังมรสุมให้กวาดเงาใกล้ ๆ ได้สูงสุดห้าตัว รับแรงกระแทกได้มากขึ้นแต่เดินช้าลง",
		"ability_en":"Reinforced bell","ability_th":"เสริมระฆัง",
		"lore_en":"The pump crew taught you to hear what changed when a machine started rattling. Tonight it is your turn to hold the line.",
		"lore_th":"ช่างโรงสูบสอนให้คุณฟังว่าอะไรเปลี่ยนไปเมื่อเครื่องเริ่มสั่น คืนนี้ถึงตาคุณยืนรับมือกับมัน",
		"passive_en":"Most health and damage protection","passive_th":"พลังชีวิตและการกันแรงกระแทกสูงที่สุด",
		"tradeoff_en":"Slower on foot; the bell is short-ranged","tradeoff_th":"เดินช้ากว่า และระฆังใช้ได้ในระยะใกล้",
		"gear":"bell","color":"#f2bd7c","hp":24.0,"speed":0.9,"impact":0.96,"armor":0.15,"regen":0.45,"dash":1.09,"energy":21.0,
		"specialty":{"range":1.14,"factor":.94,"extra_targets":1}
	},
	{
		"id":"runner","slug":"river_scout","en":"River Scout","th":"ผู้สำรวจลำน้ำ",
		"detail_en":"The Jade Spool resets faster and uses less charge. Dash often and fight on the move.",
		"detail_th":"ปล่อยคลื่นด้วยกระสวยหยกได้ถี่และใช้พลังน้อยลง เหมาะกับพุ่งหลบแล้วสู้ระหว่างเคลื่อนที่",
		"ability_en":"Quick cast","ability_th":"ปล่อยคลื่นฉับไว",
		"lore_en":"When a road vanished under water, you kept track of the landings people could still reach.",
		"lore_th":"พอถนนจมน้ำ คุณจำไว้ว่าคนยังไปถึงท่าน้ำไหนได้บ้าง",
		"passive_en":"Fastest movement and dash recovery","passive_th":"เคลื่อนที่เร็วและพุ่งซ้ำได้ถี่ที่สุด",
		"tradeoff_en":"Least health; keep moving","tradeoff_th":"พลังชีวิตน้อยที่สุด ต้องขยับตัวตลอด",
		"gear":"thread","color":"#c9dda4","hp":-16.0,"speed":1.18,"impact":0.94,"armor":0.0,"regen":0.1,"dash":0.66,"energy":22.0,
		"specialty":{"cost":.87,"factor":.86}
	}
]

static func get_role(id:String) -> Dictionary:
	for c in CLASSES:
		if String(c.id)==id: return c.duplicate(true)
	return CLASSES[0].duplicate(true)

static func options(language:String) -> Array[Dictionary]:
	var lang: String="th" if language=="th" else "en"
	var out:Array[Dictionary]=[]
	for c in CLASSES:
		out.append({
			"id":c.id,"slug":c.slug,"title":c[lang],"description":c["detail_"+lang],"color":c.color,
			"gear":c.gear,"gear_name":GE.title(c.gear,lang),"ability":c["ability_"+lang],
			"lore":c["lore_"+lang],"passive":c["passive_"+lang],"tradeoff":c["tradeoff_"+lang]
		})
	return out

# Drop-in replacement for the original role adjustments. Pure so saving and
# opening the role picker cannot mutate the RPG's stats, kit or base data.
static func apply_stats(role_id:String, base:Dictionary) -> Dictionary:
	var c:=get_role(role_id)
	var s:=base.duplicate(true)
	s["max_hp"]=float(s.get("max_hp",100.0))+float(c.hp)
	s["speed"]=float(s.get("speed",8.0))*float(c.speed)
	s["damage"]=float(s.get("damage",20.0))*float(c.impact)
	s["ward"]=minf(.66,float(s.get("ward",0.0))+float(c.armor))
	s["regen"]=float(s.get("regen",0.0))+float(c.regen)
	s["dash_cooldown"]=float(s.get("dash_cooldown",1.1))*float(c.dash)
	s["energy_rate"]=float(c.energy)
	return s

# Both solo shot validation and host-side co-op validation read this profile.
# Ordinary tools keep their original behavior after a class acquires them.
static func tool_spec(role_id:String, tool_id:String) -> Dictionary:
	var c:=get_role(role_id)
	var base:Dictionary=GE.ITEMS.get(tool_id,GE.ITEMS.recorder)
	var spec:=base.duplicate(true)
	if tool_id!=c.gear: return spec
	var bonus:Dictionary=c.specialty
	for key:String in ["range","cost","factor","power"]:
		if bonus.has(key): spec[key]=float(spec[key])*float(bonus[key])
	spec["aim"]=clampf(float(spec["aim"])+float(bonus.get("aim_delta",0.0)),.50,.995)
	spec["limit"]=mini(6,int(spec["limit"])+int(bonus.get("extra_targets",0)))
	return spec
