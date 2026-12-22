extends SceneTree
## Validates the redesign dialogue dataset loads and is complete.
const DialogueDB = preload("res://src/dialogue_db.gd")

var failures := PackedStringArray()
var checks := 0

func ck(condition: bool, label: String) -> void:
	checks += 1
	if not condition:
		failures.append(label)

func _init() -> void:
	var db := DialogueDB.load_default()
	ck(db.line_count() >= 851, "canon floor 851 lines loaded (got %d)" % db.line_count())
	ck(db.scene_ids().size() >= 194, "canon floor 194 scenes (got %d)" % db.scene_ids().size())
	var unmapped := {}
	for scene_id in db.scene_ids():
		for line in db.get_lines(scene_id):
			if db.character_of(line) == "":
				unmapped[line["speaker"]] = true
	ck(unmapped.is_empty(), "all speakers mapped (missing: %s)" % str(unmapped.keys()))
	for canon in ["ton", "khim", "aom", "ek"]:
		var found := false
		for scene_id in db.scene_ids():
			for line in db.get_lines(scene_id):
				if db.character_of(line) == canon:
					found = true
		ck(found, "canonical cast member %s has lines" % canon)
	var missing_en := 0
	var missing_th := 0
	var bad_ids := 0
	for scene_id in db.scene_ids():
		var lines: Array = db.get_lines(scene_id)
		ck(lines.size() > 0, "scene %s non-empty" % scene_id)
		for line in lines:
			if line.get("th", "") == "":
				missing_th += 1
			if line.get("en", "") == "":
				missing_en += 1
			if not String(line["id"]).begins_with(scene_id) and not String(line["id"]).begins_with("END-") and not String(line["id"]).begins_with("NPC-") and not String(line["id"]).begins_with("PARTY-") and not String(line["id"]).begins_with("SYS-") and not String(line["id"]).begins_with("REL-") and not String(line["id"]).begins_with("RADIO-") and not String(line["id"]).begins_with("GHOST-") and not String(line["id"]).begins_with("SQ-") and not String(line["id"]).begins_with("POST-"):
				bad_ids += 1
	ck(missing_th == 0, "no missing th text (%d)" % missing_th)
	ck(missing_en == 0, "no missing en text (%d)" % missing_en)
	# spot check canon content
	var p00 := db.get_lines("SCN-P00")
	ck(p00.size() == 7, "SCN-P00 has 7 lines")
	ck(db.text_of(db.get_line("SCN-P00-004"), "th") == "กล้า?", "P00-004 th exact")
	ck(db.text_of(db.get_line("SCN-P00-004"), "en") == "Kla?", "P00-004 en exact")
	# endings present
	for e in ["END-E1-C1", "END-E2-C1", "END-E3-C1", "END-E4-C1", "END-E5-C1"]:
		ck(db.has_scene(e), "ending scene %s present" % e)
	print("dialogue_db_test: %d checks, %d failures" % [checks, failures.size()])
	for f in failures:
		print("  FAIL: ", f)
	quit(1 if failures.size() > 0 else 0)
