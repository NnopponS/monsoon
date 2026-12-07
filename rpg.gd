extends RefCounted
## Local-only expedition progression. The world owns encounter placement and HP.
const SAVE_VERSION := 1
const MAX_LEVEL := 35
const SKILLS := [
 ["echo","Resonance","Tuned String","สายเสียง","Pulse damage +4 per rank.","พลังโจมตีคลื่นเพิ่ม 4 ต่อขั้น",3,""],
 ["overtone","Resonance","Quick Chime","ระฆังไว","Pulse recharge is 10% faster per rank.","คลื่นพร้อมใช้เร็วขึ้น 10% ต่อขั้น",3,"echo"],
 ["thunder","Resonance","Thunderhead","เมฆาคำราม","Pulse damage +10 per rank.","พลังโจมตีคลื่นเพิ่ม 10 ต่อขั้น",2,"overtone"],
 ["stride","Wayfarer","Canal Runner","นักวิ่งริมคลอง","Move 6% faster per rank.","เคลื่อนที่เร็วขึ้น 6% ต่อขั้น",3,""],
 ["slip","Wayfarer","Ghost Step","ย่างเงา","Dash recovery improves 15% per rank.","พุ่งได้บ่อยขึ้น 15% ต่อขั้น",3,"stride"],
 ["compass","Wayfarer","Long Sight","สายตาไกล","Scan range +12 m per rank.","ระยะสำรวจเพิ่ม 12 เมตรต่อขั้น",2,"slip"],
 ["vital","Warden","Banyan Heart","ใจไทร","Maximum health +15 per rank.","พลังชีวิตสูงสุดเพิ่ม 15 ต่อขั้น",3,""],
 ["ward","Warden","Spirit Ward","ขวัญคุ้มภัย","Reduce incoming damage by 8% per rank.","ลดความเสียหายที่ได้รับ 8% ต่อขั้น",3,"vital"],
 ["mend","Warden","Still Water","ธารสงบ","Recover 0.7 health per second per rank.","ฟื้นพลังชีวิต 0.7 ต่อวินาทีต่อขั้น",2,"ward"]
]
const LEGACY := [
 ["vessel","Jade Vessel","ภาชนะหยก","Start with +8 maximum health per rank.","เริ่มด้วยพลังชีวิตสูงสุดเพิ่ม 8 ต่อขั้น",4,3],
 ["wick","Copper Wick","ไส้ทองแดง","Start with +2 damage per rank.","เริ่มด้วยพลังโจมตีเพิ่ม 2 ต่อขั้น",4,4],
 ["lesson","Old Teacher","ครูเก่า","Start a run with an extra skill point per rank.","เริ่มรอบด้วยแต้มทักษะเพิ่ม 1 ต่อขั้น",3,6]
]
const RELICS := ["brass_bell","jade_leaf","wind_ribbon","river_pearl"]
const RELIC_INFO := {
 "brass_bell":["Brass Bell","กระดิ่งทองเหลือง","+3 pulse damage","+3 พลังโจมตีคลื่น"],
 "jade_leaf":["Jade Leaf","ใบหยก","+6 max health","+6 พลังชีวิตสูงสุด"],
 "wind_ribbon":["Wind Ribbon","ริบบิ้นลม","+2.5% move speed","+2.5% ความเร็วเคลื่อนที่"],
 "river_pearl":["River Pearl","ไข่มุกแม่น้ำ","+0.15 health per second","+0.15 พลังชีวิตต่อวินาที"]
}
var save_path:String = "user://last_night_rpg_v1.json"
var run_seed:int = 1
var level:int = 1
var xp:int = 0
var skill_points:int = 1
var fragments:int = 0
var bank:int = 0
var active:bool = false
var relics:Dictionary = {}
var ranks:Dictionary = {}
var legacies:Dictionary = {}
var encounters:Dictionary = {}
var rng := RandomNumberGenerator.new()

func new_run(seed_value:int=0) -> void:
 if seed_value == 0:
  var source := RandomNumberGenerator.new()
  source.randomize()
  seed_value = source.randi_range(1, 2147483646)
 run_seed = clampi(seed_value, 1, 2147483646)
 rng.seed = run_seed
 level = 1
 xp = 0
 skill_points = 1 + int(legacies.get("lesson",0))
 fragments = 0
 relics.clear()
 ranks.clear()
 encounters.clear()
 active = true

func roll_int(low:int,high:int) -> int:
 return rng.randi_range(mini(low,high),maxi(low,high))

func xp_needed() -> int:
 return 24 + (level - 1) * 12

func grant_xp(amount:int) -> void:
 if not active or amount <= 0 or level >= MAX_LEVEL: return
 xp += mini(amount,10000)
 while level < MAX_LEVEL and xp >= xp_needed():
  xp -= xp_needed()
  level += 1
  skill_points = mini(skill_points+1,99)
 if level >= MAX_LEVEL: xp = 0

func award_encounter(encounter_id:String,tier:int=1) -> Dictionary:
 if not active or encounter_id.is_empty() or encounter_id.length() > 120 or encounters.has(encounter_id) or encounters.size() >= 4096: return {}
 encounters[encounter_id] = true
 var loot := RandomNumberGenerator.new()
 loot.seed = (str(run_seed) + ":" + encounter_id).sha256_text().substr(0,15).hex_to_int()
 tier = clampi(tier,1,6)
 var exp_amount:int = 14 + 7*tier + loot.randi_range(0,5)
 var shards:int = 1 + int(tier/2.0)
 var item := ""
 if loot.randf() < minf(0.17 + 0.08*tier,0.60):
  item = RELICS[loot.randi_range(0,RELICS.size()-1)]
  if int(relics.get(item,0)) < 3: relics[item] = int(relics.get(item,0))+1
  else:
   item = ""
   shards += 2
 grant_xp(exp_amount)
 fragments = mini(99999,fragments + shards)
 return {"xp":exp_amount,"fragments":shards,"relic":item}

func relic_info(id:String) -> Dictionary:
 if not RELIC_INFO.has(id): return {}
 var r:Array = RELIC_INFO[id]
 return {"id":id,"name_en":r[0],"name_th":r[1],"desc_en":r[2],"desc_th":r[3],"stacks":int(relics.get(id,0))}

func skill_list() -> Array[Dictionary]:
 var choices:Array[Dictionary] = []
 for s in SKILLS:
  var rank:int = ranks.get(s[0],0)
  var cost:int = 1 if rank < 2 else 2
  var eligible:bool = s[7] == "" or int(ranks.get(s[7],0)) >= 1
  choices.append({"id":s[0],"path":s[1],"name_en":s[2],"name_th":s[3],"desc_en":s[4],"desc_th":s[5],"rank":rank,"max_rank":s[6],"cost":cost,"prereq":s[7],"can_buy":active and eligible and rank < s[6] and skill_points >= cost})
 return choices

func buy_skill(id:String) -> bool:
 for s in skill_list():
  if s.id == id and s.can_buy:
   ranks[id] = int(s.rank) + 1
   skill_points -= int(s.cost)
   return true
 return false

func _r(key:String) -> int: return int(ranks.get(key,0))
func _l(key:String) -> int: return int(legacies.get(key,0))
func _t(key:String) -> int: return int(relics.get(key,0))

func stats() -> Dictionary:
 return {"max_hp":100+15*_r("vital")+8*_l("vessel")+6*_t("jade_leaf"),
  "damage":20+4*_r("echo")+10*_r("thunder")+2*_l("wick")+3*_t("brass_bell"),
  "speed":6.0*(1.0+0.06*_r("stride")+0.025*_t("wind_ribbon")),
  "dash_cooldown":2.0*(1.0-0.15*_r("slip")),
  "pulse_cooldown":0.65*(1.0-0.10*_r("overtone")),
  "regen":0.7*_r("mend")+0.15*_t("river_pearl"),"ward":0.08*_r("ward"),
  "scan_radius":24.0+12.0*_r("compass")}

func end_run(victory:bool) -> int:
 if not active: return 0
 active = false
 var kept:int = fragments + (6 if victory else 0)
 bank = mini(99999,bank + kept)
 fragments = 0
 save_game()
 return kept

func legacy_list() -> Array[Dictionary]:
 var choices:Array[Dictionary] = []
 for s in LEGACY:
  var rank:int = legacies.get(s[0],0)
  var cost:int = int(s[6])*(rank+1)
  choices.append({"id":s[0],"name_en":s[1],"name_th":s[2],"desc_en":s[3],"desc_th":s[4],"rank":rank,"max_rank":s[5],"cost":cost,"can_buy":not active and rank < s[5] and bank >= cost})
 return choices

func buy_legacy(id:String) -> bool:
 for s in legacy_list():
  if s.id == id and s.can_buy:
   legacies[id] = int(s.rank) + 1
   bank -= int(s.cost)
   save_game()
   return true
 return false

func has_save() -> bool:
 return FileAccess.file_exists(save_path) or FileAccess.file_exists(save_path + ".bak")

func save_game(extra:Dictionary={}) -> bool:
 var state := {"version":SAVE_VERSION,"seed":run_seed,"rng_state":str(rng.state),"level":level,"xp":xp,"sp":skill_points,"fragments":fragments,"bank":bank,"active":active,"relics":relics,"ranks":ranks,"legacies":legacies,"encounters":encounters.keys(),"extra":extra}
 var text := JSON.stringify(state)
 if text.to_utf8_buffer().size() > 1048576: return false
 var f := FileAccess.open(save_path+".new",FileAccess.WRITE)
 if f == null: return false
 f.store_string(text)
 f.flush()
 var ok := f.get_error() == OK
 f.close()
 if not ok: return false
 if FileAccess.file_exists(save_path):
  if DirAccess.rename_absolute(save_path,save_path+".bak") != OK: return false
 return DirAccess.rename_absolute(save_path+".new",save_path) == OK

func _bounded(value:Variant, fallback:int, hi:int, lo:int=0) -> int:
 if typeof(value) != TYPE_INT and typeof(value) != TYPE_FLOAT: return fallback
 if not is_finite(float(value)): return fallback
 return clampi(int(value),lo,hi)

func _dict(value:Variant) -> Dictionary:
 return value if typeof(value) == TYPE_DICTIONARY else {}

func load_game() -> Dictionary:
 for path in [save_path,save_path+".bak"]:
  if not FileAccess.file_exists(path): continue
  var f := FileAccess.open(path,FileAccess.READ)
  if f == null: continue
  if f.get_length() > 1048576:
   f.close()
   continue
  var decoder := JSON.new()
  var parsed := decoder.parse(f.get_as_text()) == OK
  f.close()
  if not parsed: continue
  var d:Dictionary = _dict(decoder.data)
  if d.get("version",0) != SAVE_VERSION or not d.has("seed") or typeof(d.get("active")) != TYPE_BOOL: continue
  run_seed = _bounded(d.get("seed"),1,2147483646,1)
  rng.seed = run_seed
  var rs:Variant = d.get("rng_state")
  if typeof(rs) == TYPE_STRING and rs.length() <= 20 and rs.is_valid_int(): rng.state = rs.to_int()
  level = _bounded(d.get("level"),1,MAX_LEVEL,1)
  xp = _bounded(d.get("xp"),0,xp_needed()-1) if level < MAX_LEVEL else 0
  skill_points = _bounded(d.get("sp"),0,99)
  fragments = _bounded(d.get("fragments"),0,99999)
  bank = _bounded(d.get("bank"),0,99999)
  active = d.active
  ranks.clear()
  legacies.clear()
  relics.clear()
  encounters.clear()
  for s in SKILLS:
   var n:int = _bounded(_dict(d.get("ranks")).get(s[0]),0,s[6])
   if n > 0 and (s[7] == "" or int(ranks.get(s[7],0)) > 0): ranks[s[0]] = n
  for s in LEGACY:
   var n:int = _bounded(_dict(d.get("legacies")).get(s[0]),0,s[5])
   if n > 0: legacies[s[0]] = n
  for id in RELICS:
   var n:int = _bounded(_dict(d.get("relics")).get(id),0,3)
   if n > 0: relics[id] = n
  if typeof(d.get("encounters")) == TYPE_ARRAY:
   for raw in d.encounters.slice(0,4096):
    if typeof(raw) == TYPE_STRING and not raw.is_empty() and raw.length() <= 120: encounters[raw] = true
  return {"ok":true,"extra":_dict(d.get("extra"))}
 return {"ok":false,"extra":{}}
