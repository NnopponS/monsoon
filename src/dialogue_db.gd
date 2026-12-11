class_name DialogueDB
extends RefCounted

## Central data-driven dialogue store (redesign canon).
## Loads data/dialogue_scenes.json — 194 scenes / 851 lines, TH+EN per line.

const PATH := "res://data/dialogue_scenes.json"

## Thai display name -> canonical character id (07 spec §1.1)
const SPEAKER_MAP := {
	"ต้น": "ton", "ขิม": "khim", "อ้อม": "aom", "เอก": "ek",
	"ฝน": "fon", "กล้า": "kla", "สมพร": "somphon", "ลุงฤทธิ์": "rit",
	"ป้ามะลิ": "mali", "ครูแย้ม": "yaem", "ผู้ใหญ่จวบ": "chuap", "เสี่ยเดช": "det",
	"พ่อครูเพ็ง": "pheng", "นพ": "nop", "เสก": "sek", "ลุงขวัญ": "kwan",
	"แม่ชื่น": "chuen", "คนขับ": "driver", "ป้าสาย": "sai", "ช่างเฉลิม": "chaloem",
	"ลุงแป้น": "paen", "พี่เพชร": "phet", "เด็กนักเรียน": "student",
	"ผู้ดูแลศาลา": "caretaker", "ยายประนอม": "pranom", "เจ้าของโรงสี": "mill_owner",
	"คนงาน": "worker", "เด็กชายโอ๊ต": "ot", "ชาวบ้าน": "villager",
	"คนเฝ้าสาย": "lookout", "แม่คำแก้ว": "kamkaew", "Bot": "bot",
	"เจ้าของบ้าน": "homeowner", "เสียงชาวบ้าน": "villager_voice",
	"ชาวบ้านหญิง": "villager_woman", "เจ้าหน้าที่ไปรษณีย์": "postal",
	"นายทวี": "thawi", "แป้ง": "paeng", "เสียงหญิง": "female_voice",
	"เสียงผีชาย": "male_ghost", "เสียงเด็ก": "child_voice", "เสียงผี": "ghost_voice",
	"เสียงผีผู้หญิง": "female_ghost", "เด็กชาย": "boy",
}

var scenes: Dictionary = {}
var line_index: Dictionary = {}

static func load_default() -> DialogueDB:
	var db: DialogueDB = (load("res://src/dialogue_db.gd") as GDScript).new()
	var err := db.load_from(PATH)
	if err != OK:
		push_error("DialogueDB: failed to load %s (err %d)" % [PATH, err])
	return db

func load_from(path: String) -> int:
	if not FileAccess.file_exists(path):
		return ERR_FILE_NOT_FOUND
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return FileAccess.get_open_error()
	var parsed = JSON.parse_string(f.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		return ERR_PARSE_ERROR
	scenes = parsed
	line_index.clear()
	for scene_id in scenes:
		for line in scenes[scene_id]:
			line_index[line["id"]] = line
	return OK

func scene_ids() -> Array:
	return scenes.keys()

func has_scene(scene_id: String) -> bool:
	return scenes.has(scene_id)

func get_lines(scene_id: String) -> Array:
	return scenes.get(scene_id, [])

func get_line(line_id: String) -> Dictionary:
	return line_index.get(line_id, {})

func line_count() -> int:
	return line_index.size()

## text for a line in the given locale ("th" or "en"), th fallback
func text_of(line: Dictionary, lang: String) -> String:
	if lang == "en" and line.get("en", "") != "":
		return line["en"]
	return line.get("th", "")

## canonical character id for a line's speaker (empty if unknown)
func character_of(line: Dictionary) -> String:
	return SPEAKER_MAP.get(line.get("speaker", ""), "")
