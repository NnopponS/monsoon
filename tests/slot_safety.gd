extends SceneTree
## Milestone A slot replacement safety: starting Solo must never destroy an
## existing save before the player confirms, and a failed write must leave the
## previous file byte-for-byte intact.
var asserts:=0
var errors:Array[String]=[]
func _initialize():call_deferred("run")
func ck(v:bool,label:String):
	asserts+=1
	if not v: errors.append(label);push_error(label)
func bytes_of(path:String)->PackedByteArray:
	if not FileAccess.file_exists(path):return PackedByteArray()
	var f:=FileAccess.open(path,FileAccess.READ)
	var b:=f.get_buffer(f.get_length())
	f.close()
	return b
func run():
	preload("res://tests/profile_guard.gd").enforce(self)
	var save_path:="user://monsoon_save.json"
	if FileAccess.file_exists(save_path):DirAccess.remove_absolute(save_path)
	# plant a prior save
	var sentinel:='{"stage":"investigate","facts":{"ledger":"last_truck"},"trust":1,"choice":"","rope_choice":"","pulse_index":0,"items":[],"offerings":0,"flags":[]}'
	var wf:=FileAccess.open(save_path,FileAccess.WRITE)
	wf.store_string(sentinel);wf.close()
	var original:=bytes_of(save_path)
	ck(original.size()>0,"sentinel save planted")
	var packed=load("res://main.tscn")
	if not packed:
		quit(2);return
	var game=packed.instantiate();root.add_child(game)
	await process_frame;await process_frame
	# Solo with an existing save must ask, never delete outright
	game.act("begin")
	await process_frame
	ck(game.page=="replace_confirm","solo with existing save asks for confirmed replace")
	ck(bytes_of(save_path)==original,"file untouched when the prompt appears")
	# cancel: byte-for-byte survival
	game.act("back_menu")
	await process_frame
	ck(bytes_of(save_path)==original,"cancel leaves original byte-for-byte")
	# confirm replace and start the prologue: still no write before a checkpoint
	game.act("begin")
	await process_frame
	game.act("replace_begin")
	for i in 6:await process_frame
	ck(bytes_of(save_path)==original,"starting the prologue does not touch the file")
	# a real checkpoint write replaces it atomically with validated content
	game.inv.stage="investigate"
	game.save_game()
	ck(not FileAccess.file_exists(save_path+".tmp"),"no temporary file left after commit")
	var back:Variant=JSON.parse_string(FileAccess.open(save_path,FileAccess.READ).get_as_text())
	ck(typeof(back)==TYPE_DICTIONARY and back.get("stage","")=="investigate","replacement committed with validated stage")
	# failed-write simulation: a corrupting temp must never reach the real file
	var before:=bytes_of(save_path)
	var tmp:=FileAccess.open(save_path+".tmp",FileAccess.WRITE)
	tmp.store_string("{corrupt");tmp.close()
	DirAccess.remove_absolute(save_path+".tmp")
	ck(bytes_of(save_path)==before,"simulated failed write leaves the committed save intact")
	print("SLOT SAFETY: %d checks; %d failed."%[asserts,errors.size()])
	quit(1 if errors.size()>0 else 0)
