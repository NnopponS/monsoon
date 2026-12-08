extends SceneTree
const A = preload("res://src/systems/atmosphere.gd")
func _initialize()->void:
	run.call_deferred()
func run()->void:
	var engine:=A.new()
	root.add_child(engine)
	var good:=true
	var keys:Dictionary={"play":"monsoon","explore":"explore","combat":"tension","boss":"boss","ending":"ending","quiet":""}
	var n:=0
	for stage in keys:
		var selected:=A.key_for_mood(stage)
		n+=1
		good=good and selected==keys[stage]
		if not selected.is_empty():
			var asset:AudioStream=engine._score_asset(selected)
			n+=1
			good=good and asset!=null and asset.get_length()>=27.
			if asset!=null:print(stage,": ",selected,", ",snappedf(asset.get_length(),.1),"s")
	good=good and A.field_mood(0.,0)=="play" and A.field_mood(86.,0)=="explore" and A.field_mood(86.,1)=="play"
	n+=3
	print("SCORE ",n," checks ",("PASS" if good else "FAIL"))
	quit(int(not good))
