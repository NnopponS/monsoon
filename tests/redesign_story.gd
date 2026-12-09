extends SceneTree
## Data and state-contract checks for the compressed redesign campaign spine.
const RS := preload("res://src/story/redesign_story.gd")
const DATA := preload("res://src/story/redesign_story_data.gd")

var checks := 0
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL: " + label)

func json_safe(value: Variant) -> bool:
	var text := JSON.stringify(value)
	var parsed: Variant = JSON.parse_string(text)
	return parsed != null

func test_data_contract() -> void:
	check(RS.validate_data().is_empty(), "embedded redesign data validates: " + str(RS.validate_data()))
	check(DATA.SCENES.size() == 57, "exactly 57 main scenes embedded")
	check(RS.party_characters() == ["ton", "khim", "aom", "ek"], "canonical playable party is exactly Ton/Khim/Aom/Ek")
	check(not RS.party_characters().has("kla"), "Kla is not a fifth playable party member")
	check(RS.mandatory_facts().size() == 15, "15 mandatory truth facts are present")
	for id: String in RS.REQUIRED_MAIN_SCENE_IDS:
		var row := RS.scene(id)
		check(not row.is_empty(), "scene exists " + id)
		check(not row.get("lines", []).is_empty(), "scene has spoken lines " + id)
		check(str(row.get("title_th", "")).length() > 2, "scene has Thai title " + id)
	for fact: String in RS.mandatory_facts():
		check(not str(DATA.FACTS[fact].get("th", "")).is_empty(), "fact has Thai label " + fact)
		check(not str(DATA.FACTS[fact].get("en", "")).is_empty(), "fact has English label " + fact)
		check(not DATA.FACTS[fact].get("scenes", []).is_empty(), "fact has reveal scene " + fact)
	var all_text := JSON.stringify(DATA.SCENES) + JSON.stringify(DATA.ENDING_SCENES)
	check(not all_text.contains("น้ำแข็ง"), "no player-facing Thai ice wording remains")
	check(all_text.contains("ข้าว"), "rice canon appears in embedded story")
	check(json_safe(DATA.SCENES), "scene data is JSON-safe")
	check(json_safe(DATA.ENDING_SCENES), "ending scene data is JSON-safe")

func test_scene_content() -> void:
	var opening := RS.scene_lines("SCN-P00")
	check(opening.size() >= 4, "opening cinematic has authored lines")
	check(str(opening[0].get("speaker", "")) == "ton", "opening speaker normalized to canonical Ton")
	var market := RS.scene("SCN-M02")
	check(str(market.get("district", "")) == "market", "market ledger scene assigned to market district")
	check(bool(market.get("core", false)), "market ledger scene is core path")
	check(RS.scene_facts("SCN-M06").has("M_EVAC_NOT_COMPLETE"), "market resolution reveals incomplete evacuation fact")
	check(RS.scene_recap("SCN-P00", 2).split("\n").size() <= 2, "scene recap is bounded")
	var ending := RS.ending_choice("END-E5", "en")
	check(str(ending.get("title", "")) == "Return Every Name", "E5 has English choice metadata")
	check(not DATA.ENDING_SCENES.get("END-E5-C1", {}).get("lines", []).is_empty(), "E5 ending scenes have authored lines")

func test_nonlinear_progress() -> void:
	var state := RS.fresh_state()
	check(RS.core_complete_count(state) == 0, "fresh campaign has zero district cores")
	check(not RS.midpoint_due(state), "fresh campaign does not trigger midpoint")
	state = RS.complete_district(state, "river")
	check(RS.core_complete_count(state) == 1, "river can complete first")
	check(RS.facts_found(state).has("R_EDITED_KLA_TAPE"), "river completion reveals edited Kla tape fact")
	check(RS.facts_found(state).has("FON_PROTECT_WITNESS"), "river completion reveals Fon witness-protection fact")
	state = RS.complete_district(state, "market")
	check(RS.core_complete_count(state) == 2, "market can complete second after river")
	check(RS.midpoint_due(state), "midpoint triggers after any two districts, independent of order")
	check(RS.facts_found(state).has("M_EVAC_NOT_COMPLETE"), "market completion reveals incomplete evacuation fact")
	state = RS.complete_scene(state, "SCN-MID03")
	check(not RS.midpoint_due(state), "midpoint scene clears due flag")
	check(RS.facts_found(state).has("SEK_MANIPULATED"), "midpoint reveals Sek manipulation")
	state = RS.complete_district(state, "school")
	state = RS.complete_district(state, "pump")
	check(RS.core_ready(state), "all four independent districts can complete")
	check(RS.core_complete_count(state) == 4, "core count reaches four")
	check(RS.available_endings(state).is_empty(), "endings stay locked until full truth and final ritual facts")

func test_truth_and_endings() -> void:
	var state := RS.fresh_state()
	for district: String in RS.DISTRICT_ORDER:
		state = RS.complete_district(state, district)
	for sid in ["SCN-MID01", "SCN-MID02", "SCN-MID03", "SCN-A303", "SCN-A305", "SCN-A306", "SCN-A308", "SCN-A309", "SCN-A310", "SCN-A311", "SCN-A401", "SCN-A404", "SCN-A406"]:
		state = RS.complete_scene(state, sid)
	check(RS.truth_complete(state), "compressed core path reveals every mandatory fact in one run: " + str(RS.missing_facts(state)))
	check(RS.facts_found(state).has("KLA_ALIVE"), "Kla-alive truth is mandatory path")
	check(RS.facts_found(state).has("FATHER_MURDER"), "father murder truth is mandatory path")
	check(RS.facts_found(state).has("FLOOD_REDIVERSION_STOPPED"), "final flood diversion truth is mandatory path")
	var endings := RS.available_endings(state)
	for id in ["END-E1", "END-E2", "END-E3", "END-E4"]:
		check(endings.has(id), id + " is available after core truth")
	check(not endings.has("END-E5"), "E5 is not automatic without care and preservation flags")
	for mark in DATA.CARE_EVENTS.keys():
		state = RS.add_care_mark(state, str(mark))
	check(RS.care_count(state) == 7, "all seven care marks can be recorded without duplication")
	state = RS.set_story_flag(state, "father_tape_preserved", true)
	state = RS.set_story_flag(state, "fon_master_preserved", true)
	state = RS.set_story_flag(state, "final_ritual_resolved", false)
	check(not RS.available_endings(state).has("END-E5"), "E5 still requires final ritual resolution")
	state = RS.set_story_flag(state, "final_ritual_resolved", true)
	check(RS.available_endings(state).has("END-E5"), "E5 unlocks in the same run after care, Kla, preservation, and ritual conditions")
	check(RS.available_endings(state).size() == 5, "all five endings available in one campaign")
	state["ending"] = "END-E5"
	var restored := RS.restore_state(JSON.parse_string(JSON.stringify(state)))
	check(str(restored.get("ending", "")) == "END-E5", "story state survives JSON save roundtrip")
	check(RS.available_endings(restored).has("END-E5"), "ending availability survives save roundtrip")

func test_checkpoint_contract() -> void:
	var state := RS.complete_district(RS.fresh_state(), "market")
	var party := [
		{"character": "ton", "owner": "human", "hp": 100, "downed": false, "inventory": {}},
		{"character": "khim", "owner": "bot", "hp": 100, "downed": false, "inventory": {}},
		{"character": "aom", "owner": "bot", "hp": 100, "downed": false, "inventory": {}},
		{"character": "ek", "owner": "bot", "hp": 100, "downed": false, "inventory": {}}
	]
	var cp := RS.checkpoint(state, "CP_TEST", party, "campaign-test")
	check(RS.validate_checkpoint(cp).is_empty(), "valid checkpoint passes schema checks: " + str(RS.validate_checkpoint(cp)))
	check(json_safe(cp), "checkpoint is JSON-safe")
	var bad := cp.duplicate(true)
	bad["party"].append({"character": "kla", "owner": "bot"})
	check(RS.validate_checkpoint(bad).has("party_size"), "checkpoint rejects fifth party member")
	bad = cp.duplicate(true)
	bad["party"][1]["character"] = "kla"
	check(RS.validate_checkpoint(bad).has("party_character"), "checkpoint rejects Kla as playable character")
	bad = cp.duplicate(true)
	bad["party"][1]["character"] = "ton"
	check(RS.validate_checkpoint(bad).has("party_duplicate"), "checkpoint rejects duplicate character claims")

func run() -> void:
	test_data_contract()
	test_scene_content()
	test_nonlinear_progress()
	test_truth_and_endings()
	test_checkpoint_contract()
	print("REDESIGN STORY CHECKS " + str(checks) + " FAILURES " + str(failures))
	quit(1 if failures > 0 else 0)
