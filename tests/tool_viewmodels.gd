extends SceneTree
var passed:=0
var failed:=0
func _initialize()->void:run.call_deferred()
func check(value:bool,note:String)->void:
	if value:passed+=1
	else:failed+=1;printerr("FAIL ",note)
func run()->void:
	var inst=preload("res://src/systems/instrument.gd").new()
	root.add_child(inst)
	await process_frame
	check(not inst.base_parts.is_empty(),"recorder base parts are tracked")
	check(inst.base_parts.all(func(item):return item.visible),"recorder base visible by default")
	var counts:={}
	for id in ["bell","lantern","thread"]:
		inst.change_tool(id,Color("#ffffff"))
		await process_frame
		check(is_instance_valid(inst.attachment),id+" standalone attachment exists")
		check(inst.base_parts.all(func(item):return not item.visible),id+" hides recorder chassis instead of reskinning it")
		counts[id]=inst.attachment.get_child_count()
		check(counts[id]>=15,id+" has a distinct detailed silhouette")
	inst.change_tool("recorder",Color("#ffffff"))
	await process_frame
	check(inst.base_parts.all(func(item):return item.visible),"recorder chassis returns when reselected")
	check(counts.bell!=counts.lantern or counts.lantern!=counts.thread,"tool silhouettes are structurally distinct")
	inst.queue_free()
	print("TOOL VIEWMODELS ",passed," checks, ",failed," failures")
	quit(1 if failed else 0)
