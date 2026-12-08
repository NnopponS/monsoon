extends SceneTree
const CL:=preload("res://src/systems/classes.gd")
const GE:=preload("res://src/systems/gear.gd")
const R:=preload("res://src/core/rpg.gd")
var checks:=0
var failures:=0

func check(valid:bool,message:String) -> void:
	checks+=1
	if not valid:
		failures+=1
		printerr("FAIL ",message)

func _initialize() -> void:
	var base:=R.new().stats()
	var names:Dictionary={"listener":"Signal Engineer","keeper":"Photographer","warden":"Mechanic","runner":"River Scout"}
	var tools:Dictionary={"listener":"recorder","keeper":"lantern","warden":"bell","runner":"thread"}
	var cards_en:=CL.options("en")
	var cards_th:=CL.options("th")
	check(cards_en.size()==4 and cards_th.size()==4,"exactly four localized classes")
	for i in cards_en.size():
		var cd:Dictionary=cards_en[i]
		var thai:Dictionary=cards_th[i]
		var id:=String(cd.id)
		check(cd.title==names.get(id,"") and thai.id==id and cd.title!=thai.title,"public names and stable ids "+id)
		check(cd.gear==tools.get(id,"") and GE.ITEMS.has(cd.gear),"retains correct starting tool "+id)
		for key in ["description","ability","lore","passive","tradeoff","gear_name"]:
			check(not String(cd[key]).is_empty() and not String(thai[key]).is_empty(),"bilingual "+key+" "+id)
		for gear_id in GE.ORDER:
			var profile:=CL.tool_spec(id,gear_id)
			if gear_id!=cd.gear:
				check(profile==GE.ITEMS[gear_id],"non-specialty tool unchanged "+id+" "+gear_id)
			else:
				check(profile!=GE.ITEMS[gear_id] and profile.cost>0.0 and profile.range>0.0 and profile.aim>0.0 and profile.aim<1.0,"bounded distinct signature tool "+id)
	var engineer:=CL.apply_stats("listener",base)
	var engineer_spec:=CL.tool_spec("listener","recorder")
	check(engineer_spec.cost<GE.ITEMS.recorder.cost and engineer_spec.range>GE.ITEMS.recorder.range and engineer_spec.limit==1,"engineer efficient focused reach")
	var camera:=CL.apply_stats("keeper",base)
	var camera_spec:=CL.tool_spec("keeper","lantern")
	check(camera_spec.range>GE.ITEMS.lantern.range and camera_spec.power>GE.ITEMS.lantern.power and camera_spec.limit==1,"photographer long-range flash")
	var mechanic:=CL.apply_stats("warden",base)
	var mechanic_spec:=CL.tool_spec("warden","bell")
	check(is_equal_approx(mechanic.max_hp,124.0) and mechanic.ward>=.15 and mechanic_spec.limit==5,"mechanic extra armor, health and bell target")
	var scout:=CL.apply_stats("runner",base)
	var scout_spec:=CL.tool_spec("runner","thread")
	check(scout.speed>engineer.speed and scout.dash_cooldown<camera.dash_cooldown and scout.max_hp<camera.max_hp,"scout fast fragile movement")
	check(scout_spec.cost<GE.ITEMS.thread.cost and scout_spec.factor<GE.ITEMS.thread.factor,"scout fast economical spool")
	check(engineer.energy_rate>mechanic.energy_rate and engineer.energy_rate>camera.energy_rate and engineer.energy_rate>scout.energy_rate,"engineer fastest recharge")
	var kit:=CL.get_role("warden");kit.specialty["extra_targets"]=50
	mechanic_spec["range"]=999.0
	check(CL.tool_spec("warden","bell").limit==5 and GE.ITEMS.bell.range==15.0,"callers do not mutate class or equipment definitions")
	check(CL.get_role("unknown").id=="listener","unknown role safely defaults without a new save identifier")
	check(base==R.new().stats() and GE.ITEMS.recorder.cost==18.0,"class calculations do not mutate source")
	print("Class profiles: ",checks," checks, ",failures," failures")
	quit(failures)
