extends SceneTree
const RPG := preload("res://src/core/rpg.gd")
var errors:int=0
var n:int=0
func c(v:bool,why:String):
 n += 1
 if not v:
  printerr("FAIL "+why)
  errors += 1
func _initialize():
 var r=RPG.new()
 var r2=RPG.new()
 r.save_path="user://roundtrip-%d.json"%OS.get_process_id()
 r2.save_path=r.save_path
 r.new_run(1234)
 r2.new_run(1234)
 c(r.skill_list().size()==9,"skill count")
 c(r.skill_points==1,"starting point")
 c(not r.buy_skill("mend"),"prereq")
 c(r.buy_skill("echo"),"purchase")
 c(r.stats().damage==24,"damage")
 c(not r.buy_skill("stride"),"cost")
 for i in 50:
  c(r.roll_int(-10,77)==r2.roll_int(-10,77),"seed")
 var a=r.award_encounter("blue-temple",5)
 var b=r2.award_encounter("blue-temple",5)
 c(a==b,"independent keyed drops")
 c(r.award_encounter("blue-temple",5).is_empty(),"duplicate")
 c(r.level>=2 and r.skill_points>=1 and r.fragments>0,"award")
 c(r.buy_skill("overtone"),"purchase second node")
 c(r.stats().pulse_cooldown<0.65,"cooldown applied")
 c(r.save_game({"quest":4}),"save")
 var src=r.roll_int(0,99999999)
 var read=r2.load_game()
 c(read.ok and read.extra.quest==4 and r2.active,"load")
 c(src==r2.roll_int(0,99999999),"exact rng round trip")
 c(r2.ranks==r.ranks and r2.level==r.level and r2.xp==r.xp and r2.encounters==r.encounters,"progress round trip")
 var banked=r2.end_run(false)
 c(banked>0 and r2.bank==banked and not r2.active,"bank after failure")
 c(r2.end_run(false)==0 and r2.bank==banked,"idempotent bank")
 c(r2.buy_legacy("vessel"),"buy legacy")
 var b2=r2.bank
 r2.new_run(222)
 c(r2.bank==b2 and r2.stats().max_hp==108,"permanent")
 c(r2.ranks.is_empty() and r2.fragments==0 and r2.relics.is_empty(),"runs reset")
 c(r2.save_game({"post":2}),"second save")
 var f=FileAccess.open(r2.save_path,FileAccess.WRITE)
 f.store_string("corrupted"); f.close()
 c(r2.load_game().ok,"backup recovery")
 r2.grant_xp(99999999)
 c(r2.level<=35 and r2.xp<r2.xp_needed(),"cap")
 print("RPG CHECKS ",n," FAILURES ", errors)
 quit(errors)
