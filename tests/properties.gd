extends SceneTree
const RPG = preload("res://src/core/rpg.gd")
var err:int=0
func ck(v:bool,why:String):
 if not v: printerr(why); err += 1
func _initialize():
 var s = RPG.new()
 var same = RPG.new()
 var marks:Dictionary={}
 var relic_types:Dictionary={}
 var n:int=0
 for i in range(1,301):
  s.new_run(i); same.new_run(i)
  var incomes := {}
  for j in 21:
   var key="district-"+str(j)
   var a=s.award_encounter(key,1+j%5)
   n += 1
   incomes[key]=a
   ck(a.xp>0 and a.fragments>0,"positive reward")
   if a.relic!="": relic_types[a.relic]=true
  var marker:String=""
  for j in range(20,-1,-1):
   var key="district-"+str(j)
   var reverse:Dictionary = same.award_encounter(key,1+j%5)
   ck(incomes[key].xp==reverse.xp, "keyed XP independent of visiting order")
   marker += str(incomes[key].xp) + ","
  marks[marker]=true
  s.grant_xp(10000)
  for choice in s.skill_list():
   var id:String=choice.id
   while s.buy_skill(id): pass
   ck(s.ranks.get(id,0) <= choice.max_rank,"rank bounded")
  var st=s.stats()
  ck(st.damage > 20 and st.max_hp > 100 and st.speed>6 and st.ward<1 and st.ward>0 and st.dash_cooldown>0 and st.regen>0, "effects in bounds")
 ck(marks.size()==300, "variety"); ck(relic_types.size()==4,"relic coverage")
 print("LOOT AND SKILL TEST: ",n," encounters, ",marks.size()," distinct rewards across 300 seeds, ",relic_types.size()," relics, ",err," failures")
 quit(err)
