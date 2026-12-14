extends Node
## Data-driven playback of redesign canon dialogue scenes (data/dialogue_scenes.json).
## Renders each line as a subtitle sheet with speaker prefix; E advances.
## Falls back to a no-op when the database is unavailable so callers never break.

const DBScript = preload("res://src/dialogue_db.gd")

var host = null
var scene_id := ""
var lines: Array = []
var index := 0
var active := false
var finished := false

func setup(owner_game, p_scene_id: String) -> bool:
	host = owner_game
	scene_id = p_scene_id
	var db = DBScript.new()
	if db.load_from(DBScript.PATH) != OK:
		return false
	lines = db.get_lines(scene_id)
	if lines.is_empty():
		return false
	active = true
	finished = false
	index = 0
	return true

func speaker_prefix(line: Dictionary) -> String:
	var speaker := str(line.get("speaker", ""))
	if speaker == "" or speaker == "narrator":
		return ""
	if host.ui.th:
		if speaker == "Bot": return ""
		return speaker + ": "
	var canon_id := str(DBScript.new().character_of(line))
	if canon_id == "" or canon_id == "narrator" or canon_id == "bot":
		return ""
	return canon_id.capitalize().replace(" ", "") + ": "

func line_text(line: Dictionary) -> String:
	var key := "th" if host.ui.th else "en"
	return speaker_prefix(line) + str(line.get(key, ""))

func current_text() -> String:
	if index >= lines.size():
		return ""
	return line_text(lines[index])

func next() -> bool:
	## Returns true when the scene is exhausted.
	if not active:
		return true
	index += 1
	if index >= lines.size():
		finished = true
		active = false
		return true
	return false

func line_count() -> int:
	return lines.size()
