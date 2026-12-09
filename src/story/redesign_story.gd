extends RefCounted
## Redesign campaign truth/state layer. Scene rows are generated in redesign_story_data.gd;
## this module owns validation, nonlinear district completion, facts, checkpoints, and endings.

const DATA := preload("res://src/story/redesign_story_data.gd")
const SCHEMA_VERSION := 3
const CHARACTER_IDS: Array[String] = DATA.CHARACTER_IDS
const DISTRICT_ORDER: Array[String] = DATA.DISTRICT_ORDER
const ENDING_ORDER: Array[String] = DATA.ENDING_ORDER
const MANDATORY_FACTS: Array[String] = DATA.MANDATORY_FACTS
const REQUIRED_MAIN_SCENE_IDS: Array[String] = DATA.REQUIRED_MAIN_SCENE_IDS

static func party_characters() -> Array[String]: return CHARACTER_IDS.duplicate()
static func mandatory_facts() -> Array[String]: return MANDATORY_FACTS.duplicate()

static func fresh_state() -> Dictionary:
	var districts: Dictionary = {}
	for id: String in DISTRICT_ORDER:
		districts[id] = {"done": false, "scenes": [], "facts": []}
	return {
		"schema_version": SCHEMA_VERSION,
		"campaign_id": "",
		"episode": "ACT_I",
		"flood_phase": 0,
		"evidence": [],
		"completed_scenes": [],
		"finished_side_quests": [],
		"dialogue_choices": {},
		"relationship_flags": {},
		"released_spirits": [],
		"anchor_states": {},
		"ending_available": [],
		"districts": districts,
		"facts": [],
		"care_marks": [],
		"midpoint_seen": false,
		"kla_met": false,
		"father_tape_preserved": false,
		"fon_master_preserved": false,
		"final_ritual_resolved": false,
		"ending": ""
	}

static func _strings(value: Variant) -> Array[String]:
	var out: Array[String] = []
	if value is Array:
		for item in value:
			var text := str(item).strip_edges()
			if not text.is_empty() and not out.has(text): out.append(text)
	return out

static func restore_state(raw: Variant) -> Dictionary:
	var state := fresh_state()
	if not raw is Dictionary: return state
	var data: Dictionary = raw
	for key in ["campaign_id", "episode", "ending"]:
		state[key] = str(data.get(key, state[key]))
	state["flood_phase"] = clampi(int(data.get("flood_phase", 0)), 0, 3)
	for key in ["evidence", "completed_scenes", "finished_side_quests", "released_spirits", "facts", "care_marks", "ending_available"]:
		state[key] = _strings(data.get(key, []))
	for key in ["dialogue_choices", "relationship_flags", "anchor_states"]:
		if data.get(key) is Dictionary: state[key] = Dictionary(data[key]).duplicate(true)
	for key in ["midpoint_seen", "kla_met", "father_tape_preserved", "fon_master_preserved", "final_ritual_resolved"]:
		state[key] = bool(data.get(key, false))
	if data.get("districts") is Dictionary:
		for id: String in DISTRICT_ORDER:
			var row: Variant = Dictionary(data["districts"]).get(id, {})
			if row is Dictionary:
				state["districts"][id] = {
					"done": bool(row.get("done", false)),
					"scenes": _strings(row.get("scenes", [])),
					"facts": _strings(row.get("facts", []))
				}
	return state

static func snapshot(state: Variant) -> Dictionary:
	return restore_state(state).duplicate(true)

static func scene(scene_id: String) -> Dictionary:
	return DATA.SCENES.get(scene_id, {}).duplicate(true)

static func scene_lines(scene_id: String) -> Array:
	return DATA.SCENES.get(scene_id, {}).get("lines", []).duplicate(true)

static func scene_recap(scene_id: String, max_lines: int = 5) -> String:
	var rows: Array = scene_lines(scene_id)
	var parts: Array[String] = []
	var start := maxi(0, rows.size() - maxi(1, max_lines))
	for i in range(start, rows.size()):
		parts.append(str(rows[i].get("speaker_th", "")) + ": " + str(rows[i].get("text_th", "")))
	return "\n".join(parts)

static func scene_facts(scene_id: String) -> Array[String]:
	var out: Array[String] = []
	for fact: String in MANDATORY_FACTS:
		if DATA.FACTS[fact].get("scenes", []).has(scene_id): out.append(fact)
	return out

static func complete_scene(raw_state: Variant, scene_id: String) -> Dictionary:
	var state := restore_state(raw_state)
	if not DATA.SCENES.has(scene_id): return state
	if not state["completed_scenes"].has(scene_id): state["completed_scenes"].append(scene_id)
	var district := str(DATA.SCENES[scene_id].get("district", ""))
	for fact: String in scene_facts(scene_id):
		if not state["facts"].has(fact): state["facts"].append(fact)
		if not state["evidence"].has(fact): state["evidence"].append(fact)
		if DISTRICT_ORDER.has(district) and not state["districts"][district]["facts"].has(fact):
			state["districts"][district]["facts"].append(fact)
	if DISTRICT_ORDER.has(district):
		if not state["districts"][district]["scenes"].has(scene_id): state["districts"][district]["scenes"].append(scene_id)
		if scene_id in ["SCN-M06", "SCN-S06", "SCN-PM06", "SCN-R06"]: state["districts"][district]["done"] = true
	if scene_id == "SCN-A310": state["kla_met"] = true
	if scene_id == "SCN-A406": state["final_ritual_resolved"] = true
	if scene_id in ["SCN-MID01", "SCN-MID02", "SCN-MID03"]: state["midpoint_seen"] = true
	state["ending_available"] = available_endings(state)
	state["episode"] = episode_for(state)
	return state

static func complete_district(raw_state: Variant, district: String) -> Dictionary:
	var state := restore_state(raw_state)
	if not DISTRICT_ORDER.has(district): return state
	var prefix := str(DATA.DISTRICT_SCENE_PREFIX[district])
	for sid: String in REQUIRED_MAIN_SCENE_IDS:
		if sid.begins_with(prefix) and str(DATA.SCENES[sid].get("district", "")) == district:
			state = complete_scene(state, sid)
	state["districts"][district]["done"] = true
	state["ending_available"] = available_endings(state)
	state["episode"] = episode_for(state)
	return state

static func core_complete_count(raw_state: Variant) -> int:
	var state := restore_state(raw_state)
	var count := 0
	for id: String in DISTRICT_ORDER:
		if bool(state["districts"][id].get("done", false)): count += 1
	return count

static func midpoint_due(raw_state: Variant) -> bool:
	return core_complete_count(raw_state) >= 2 and not bool(restore_state(raw_state).get("midpoint_seen", false))

static func facts_found(raw_state: Variant) -> Array[String]:
	return restore_state(raw_state).get("facts", [])

static func missing_facts(raw_state: Variant) -> Array[String]:
	var found := facts_found(raw_state)
	var out: Array[String] = []
	for fact: String in MANDATORY_FACTS:
		if not found.has(fact): out.append(fact)
	return out

static func fact_label(fact: String, lang: String = "th") -> String:
	return str(DATA.FACTS.get(fact, {}).get("th" if lang == "th" else "en", fact))

static func add_care_mark(raw_state: Variant, mark: String) -> Dictionary:
	var state := restore_state(raw_state)
	if DATA.CARE_EVENTS.has(mark) and not state["care_marks"].has(mark): state["care_marks"].append(mark)
	state["ending_available"] = available_endings(state)
	return state

static func set_story_flag(raw_state: Variant, flag: String, value: bool = true) -> Dictionary:
	var state := restore_state(raw_state)
	if flag in ["father_tape_preserved", "fon_master_preserved", "final_ritual_resolved", "kla_met"]: state[flag] = value
	state["ending_available"] = available_endings(state)
	return state

static func care_count(raw_state: Variant) -> int:
	return restore_state(raw_state).get("care_marks", []).size()

static func core_ready(raw_state: Variant) -> bool:
	return core_complete_count(raw_state) >= 4

static func truth_complete(raw_state: Variant) -> bool:
	return missing_facts(raw_state).is_empty()

static func available_endings(raw_state: Variant) -> Array[String]:
	var state := restore_state(raw_state)
	var out: Array[String] = []
	if not core_ready(state) or not truth_complete(state): return out
	for id: String in ENDING_ORDER:
		if bool(DATA.ENDINGS[id].get("always_after_core", false)): out.append(id)
	if care_count(state) >= 5 and bool(state.get("kla_met", false)) and bool(state.get("father_tape_preserved", false)) and bool(state.get("fon_master_preserved", false)) and bool(state.get("final_ritual_resolved", false)):
		out.append("END-E5")
	return out

static func ending_choice(ending_id: String, lang: String = "th") -> Dictionary:
	var row: Dictionary = DATA.ENDINGS.get(ending_id, {})
	if row.is_empty(): return {}
	return {"id": ending_id, "title": str(row.get("title_th" if lang == "th" else "title_en", "")), "description": str(row.get("choice_th" if lang == "th" else "choice_en", ""))}

static func episode_for(raw_state: Variant) -> String:
	var count := core_complete_count(raw_state)
	if bool(restore_state(raw_state).get("final_ritual_resolved", false)): return "EPILOGUE"
	if count >= 4: return "ACT_IV"
	if count >= 2: return "ACT_II_III"
	if count >= 1: return "ACT_I"
	return "PROLOGUE"

static func objective(raw_state: Variant, lang: String = "th") -> String:
	var state := restore_state(raw_state)
	var count := core_complete_count(state)
	if count < 2:
		return "คืนหลักฐานแกนเรื่องให้ครบสี่ย่าน (" + str(count) + "/4)" if lang == "th" else "Restore the four district cores (" + str(count) + "/4)"
	if count < 4:
		return "รอดจากผลของพิธีและคืนแกนที่เหลือ (" + str(count) + "/4)" if lang == "th" else "Survive the ritual consequences and restore the remaining cores (" + str(count) + "/4)"
	if not truth_complete(state): return "ตามหาความจริงที่ยังขาดในห้องลับ" if lang == "th" else "Find the missing truth in the hidden room"
	if not bool(state.get("final_ritual_resolved", false)): return "หยุดการเบี่ยงน้ำซ้ำและแก้พิธีสุดท้าย" if lang == "th" else "Stop the repeat diversion and resolve the final ritual"
	return "เลือกว่าความจริงและคนตายจะได้รับการคืนสิทธิอย่างไร" if lang == "th" else "Choose how truth and the dead are restored"

static func validate_checkpoint(raw: Variant) -> Array[String]:
	var errors: Array[String] = []
	if not raw is Dictionary: return ["checkpoint_not_dictionary"]
	var data: Dictionary = raw
	if int(data.get("schema_version", 0)) != SCHEMA_VERSION: errors.append("schema_version")
	if str(data.get("campaign_id", "")).is_empty(): errors.append("campaign_id")
	if not data.get("story") is Dictionary: errors.append("story")
	if not data.get("party") is Array: errors.append("party")
	elif data["party"].size() != 4: errors.append("party_size")
	else:
		var seen: Array[String] = []
		for row in data["party"]:
			if not row is Dictionary or not CHARACTER_IDS.has(str(row.get("character", ""))): errors.append("party_character")
			elif seen.has(str(row.character)): errors.append("party_duplicate")
			else: seen.append(str(row.character))
	if errors.is_empty() and str(data.get("gameplay", {}).get("checkpoint_id", "")).is_empty(): errors.append("checkpoint_id")
	return errors

static func checkpoint(raw_state: Variant, checkpoint_id: String, party_rows: Array, campaign_id: String = "") -> Dictionary:
	var state := restore_state(raw_state)
	if not campaign_id.is_empty(): state["campaign_id"] = campaign_id
	return {
		"schema_version": SCHEMA_VERSION,
		"campaign_id": state.get("campaign_id", ""),
		"episode": episode_for(state),
		"world": {"flood_phase": state.get("flood_phase", 0), "time_phase": "night", "weather": "storm", "scene_tags": []},
		"story": snapshot(state),
		"party": party_rows.duplicate(true),
		"gameplay": {"checkpoint_id": checkpoint_id, "vehicles": [], "vendors": {}, "renewable_jobs": {}, "boss_states": {}}
	}

static func validate_data() -> Array[String]:
	var errors: Array[String] = []
	if DATA.SCENES.size() != 57: errors.append("main_scene_count")
	for id: String in REQUIRED_MAIN_SCENE_IDS:
		if not DATA.SCENES.has(id): errors.append("missing_scene:" + id)
		elif DATA.SCENES[id].get("lines", []).is_empty(): errors.append("empty_scene:" + id)
	for fact: String in MANDATORY_FACTS:
		if not DATA.FACTS.has(fact): errors.append("missing_fact:" + fact)
		elif DATA.FACTS[fact].get("scenes", []).is_empty(): errors.append("fact_no_scene:" + fact)
	for id: String in ENDING_ORDER:
		if not DATA.ENDINGS.has(id): errors.append("missing_ending:" + id)
		for sid in DATA.ENDINGS.get(id, {}).get("scenes", []):
			if not DATA.ENDING_SCENES.has(sid) or DATA.ENDING_SCENES[sid].get("lines", []).is_empty(): errors.append("ending_scene:" + sid)
	if CHARACTER_IDS.has("kla") or CHARACTER_IDS.size() != 4: errors.append("party_canon")
	return errors
