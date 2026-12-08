extends SceneTree
const DECK = preload("res://src/systems/atmosphere.gd")
var n:=0
var failures:=0
func _initialize()->void:
	run.call_deferred()
func check(ok:bool,message:String)->void:
	n+=1
	if not ok:
		failures+=1
		printerr("FAIL ",message)
func run()->void:
	var game=load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	for name:String in DECK.FIELD_KEYS:
		var clip:AudioStream=game.sound.clips.get(name)
		check(clip is AudioStreamOggVorbis and clip.get_length()>.18,"recorded audio asset: "+name)
	check(game.sound.clips.get("boss_ring")!=game.sound.clips.get("boss_rush"),"distinct ring and rush")
	check(game.sound.clips.get("rain")!=game.sound.clips.get("rain_eave"),"outdoor and roof layers differ")
	check(game._rain_zone(Vector3(0,1,18))=="rain_eave","pavilion occludes rain")
	check(game._rain_zone(Vector3(-46,1,8))=="canal","canal water is local")
	check(game._rain_zone(Vector3(0,1,-25))=="rain","outdoor rain outside")
	check(game._step_surface(Vector3(0,1,-25))=="stone","road footstep")
	check(game._step_surface(Vector3(0,1,18))=="wood","pavilion footstep")
	check(game._step_surface(Vector3(5,1,-25))=="mud","unsealed verge footstep")
	check(game.sound.spatial.size()==3,"bounded spatial playback pool")
	check(game.sound.effects.size()==6,"bounded local effects pool")
	game.queue_free()
	await process_frame
	print("FIELD AUDIO ",n," checks, ",failures," failures")
	quit(int(failures>0))
