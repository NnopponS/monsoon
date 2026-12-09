extends SceneTree
# Headless validation for the compressed redesign campaign canon data module.

const RS = preload("res://src/story/redesign_story.gd")

var checks := 0
var failures := 0

func check(condition: bool, label: String) -> void:
	checks += 1
	if condition:
		print("ok: ", label)
	else:
		failures += 1
		printerr("FAIL ", label)

func pure_variant(value: Variant) -> bool:
	if value is Dictionary:
		for key: Variant in value:
			if not pure_variant(key) or not pure_variant(value[key]):
				return false
		return true
	if value is Array:
		for item: Variant in value:
			if not pure_variant(item):
				return false
		return true
	return typeof(value) in [TYPE_NIL, TYPE_BOOL, TYPE_INT, TYPE_FLOAT, TYPE_STRING, TYPE_STRING_NAME]

func player_facing_texts() -> Array:
	var texts: Array = []
	for scene: Dictionary in RS.scenes_in_compressed_order():
		texts.append(String(scene.get("title_th", "")))
		texts.append(String(scene.get("objective_th", "")))
		texts.append(String(scene.get("location_hint_th", "")))
		for line: Dictionary in scene.get("lines", []):
			texts.append(String(line.get("text_th", "")))
	for evidence_id: String in RS.evidence_definitions():
		var ev: Dictionary = RS.evidence_definition(evidence_id)
		texts.append(String(ev.get("title_th", "")))
		texts.append(String(ev.get("summary_th", "")))
		texts.append(String(ev.get("player_facing_th", "")))
	for ending_id: String in RS.ending_definitions():
		var ending: Dictionary = RS.ending_definition(ending_id)
		texts.append(String(ending.get("title_th", "")))
		texts.append(String(ending.get("choice_text_th", "")))
		for req: Variant in ending.get("resolution_requirements", []):
			texts.append(String(req))
		var epilogue: Dictionary = ending.get("epilogue", {})
		texts.append(String(epilogue.get("card_th", "")))
		texts.append(String(epilogue.get("summary_th", "")))
	return texts

func test_schema_shape() -> void:
	var errors: Array = RS.validate_schema()
	check(errors.is_empty(), "module schema self-validation is clean: " + str(errors))
	var summary: Dictionary = RS.canon_summary()
	check(summary.get("locale_master", "") == "th_TH", "Thai locale is the creative master")
	check(int(summary.get("present_year_be", 0)) == 2547 and int(summary.get("tragedy_year_be", 0)) == 2546, "canonical years are represented")
	check(String(summary.get("village_th", "")) == "บ้านคลองตาล", "canonical village name is represented")

	var scenes: Dictionary = RS.scene_records()
	check(scenes.size() >= 40, "compressed spine has substantial scene coverage")
	check(scenes.size() == RS.compressed_scene_order().size(), "scene records and compressed order have the same coverage")
	var required_keys := ["id", "title_th", "act", "district", "location_id", "location_hint_th", "order_group", "order_index", "unordered_group", "actor_presence", "lines", "objective_th", "evidence_granted", "required_evidence", "facts_granted", "flags_set", "requires"]
	for scene_id: String in scenes:
		var scene: Dictionary = scenes[scene_id]
		var missing: Array = []
		for key: String in required_keys:
			if not scene.has(key):
				missing.append(key)
		check(missing.is_empty(), scene_id + " has the complete scene schema")
		check(scene.get("lines", []) is Array and not scene.get("lines", []).is_empty(), scene_id + " has short playable Thai lines")
		check(not String(scene.get("objective_th", "")).is_empty(), scene_id + " has a Thai objective summary")
		check(scene.get("actor_presence", []) is Array and not scene.get("actor_presence", []).is_empty(), scene_id + " has actor presence")
		check(pure_variant(scene), scene_id + " is pure serializable data")
		for line: Dictionary in scene.get("lines", []):
			check(scene.get("actor_presence", []).has(String(line.get("speaker", ""))), scene_id + " line speaker is present: " + String(line.get("speaker", "")))
		var derived_facts: Array = []
		for evidence_id: String in scene.get("evidence_granted", []):
			var ev := RS.evidence_definition(evidence_id)
			var fact_id := String(ev.get("fact_id", ""))
			if not fact_id.is_empty() and not derived_facts.has(fact_id):
				derived_facts.append(fact_id)
		for fact_id: String in scene.get("facts_granted", []):
			check(derived_facts.has(fact_id), scene_id + " direct fact " + fact_id + " is backed by granted evidence")

	for evidence_id: String in RS.evidence_definitions():
		var ev: Dictionary = RS.evidence_definition(evidence_id)
		check(pure_variant(ev), "evidence is pure data: " + evidence_id)
		check(not String(ev.get("player_facing_th", "")).is_empty(), "evidence has player-facing Thai: " + evidence_id)

func test_mandatory_facts_reachable_without_hero_or_side_grind() -> void:
	var expected := [
		"M_EVAC_NOT_COMPLETE", "S_HOUSES_EXIST", "P_ALTERNATE_CONTROL", "FATHER_ORDER_OPEN", "R_EDITED_KLA_TAPE",
		"FON_PROTECT_WITNESS", "RIT_PARTIAL_TESTIMONY", "SEK_MANIPULATED", "PHENG_BOUND_DEAD", "NOP_MISTAKE",
		"KLA_ALIVE", "FATHER_MURDER", "DET_COVERUP", "CHUAP_DIVERSION", "FLOOD_REDIVERSION_STOPPED",
	]
	check(RS.mandatory_facts() == expected, "mandatory fact IDs are exact and complete")
	var scenes: Dictionary = RS.scene_records()
	for fact_id: String in expected:
		var fact := RS.fact_definition(fact_id)
		check(not fact.is_empty() and not String(fact.get("truth_th", "")).is_empty(), "fact has Thai canonical truth: " + fact_id)
		check(not fact.get("proof_evidence", []).is_empty(), "fact has proof evidence: " + fact_id)
		var granting: Array = []
		for scene_id: String in scenes:
			if scenes[scene_id].get("facts_granted", []).has(fact_id):
				granting.append(scene_id)
		check(not granting.is_empty(), "mandatory fact is granted by a scene: " + fact_id)
		for scene_id: String in granting:
			var reqs: Dictionary = scenes[scene_id].get("requires", {})
			check(String(reqs.get("hero", "")).is_empty(), fact_id + " does not require a specific hero in " + scene_id)
			check(reqs.get("side_quests_required", []).is_empty(), fact_id + " does not require side-quest completion in " + scene_id)

	var state: Dictionary = RS.new_campaign_state()
	for scene_id: String in RS.compressed_scene_order():
		var missing: Dictionary = RS.missing_scene_requirements(state, scene_id)
		check(RS.can_play_scene(state, scene_id), "compressed order prerequisite satisfied before " + scene_id + ": " + str(missing))
		var result: Dictionary = RS.apply_scene_completion(state, scene_id)
		check(bool(result.get("accepted", false)), "compressed order scene completion accepted: " + scene_id)
		state = result.get("state", state)
	for fact_id: String in expected:
		check(state.get("facts", []).has(fact_id), "reachable compressed campaign grants " + fact_id)
	check(RS.validate_campaign_graph().is_empty(), "campaign graph validation is clean: " + str(RS.validate_campaign_graph()))

func test_four_canonical_characters_appear() -> void:
	check(RS.party_characters() == ["ton", "khim", "aom", "ek"], "canonical four-character roster is exact")
	var scenes: Dictionary = RS.scene_records()
	for character: String in RS.party_characters():
		var presence_count := 0
		var spoken_count := 0
		for scene_id: String in scenes:
			var scene: Dictionary = scenes[scene_id]
			if scene.get("actor_presence", []).has(character):
				presence_count += 1
			for line: Dictionary in scene.get("lines", []):
				if String(line.get("speaker", "")) == character:
					spoken_count += 1
		check(presence_count >= 5, character + " appears in at least five scene records")
		check(spoken_count >= 1, character + " has at least one playable Thai line")

func test_rice_wording_and_no_player_facing_ice() -> void:
	var combined := ""
	for text: Variant in player_facing_texts():
		combined += String(text) + "\n"
	check("ข้าวสารสามกระสอบ" in combined, "Aunt Mali proof uses the exact relief-rice wording")
	check(not "น้ำแข็ง" in combined, "player-facing text never uses ice cargo")
	check(not "ice" in combined.to_lower(), "player-facing text never uses English ice wording")
	var rice := RS.evidence_definition("EV_MALI_RELIEF_RICE_RECEIPT")
	check("ข้าวสารสามกระสอบ" in String(rice.get("player_facing_th", "")), "canonical rice evidence itself is player-facing rice proof")
	check(rice.get("legacy_ids", []).has("ice_receipt"), "legacy receipt ID is retained only as compatibility metadata")
	for scene: Dictionary in RS.scenes_in_compressed_order():
		var scene_text := String(scene.get("title_th", "")) + String(scene.get("objective_th", ""))
		for line: Dictionary in scene.get("lines", []):
			scene_text += String(line.get("text_th", ""))
		check(not "น้ำแข็ง" in scene_text and not "ice_receipt" in scene_text and not "icehouse" in scene_text, String(scene.get("id", "")) + " has no old player-facing ice references")

func test_district_order_metadata() -> void:
	var metadata: Dictionary = RS.district_metadata()
	for district: String in ["market", "school_temple", "pump", "river_tower"]:
		check(metadata.has(district), "core district metadata exists: " + district)
		var meta: Dictionary = metadata.get(district, {})
		check(bool(meta.get("unordered", false)) and String(meta.get("unordered_group", "")) == "core_districts", district + " is explicitly unordered within the core district group")
		var ordered: Array = meta.get("ordered_scene_ids", [])
		check(not ordered.is_empty() and ordered[0] == String(meta.get("entry_scene", "")) and ordered[-1] == String(meta.get("completion_scene", "")), district + " exposes entry/completion and internally ordered scenes")
		for i in range(1, ordered.size()):
			var scene := RS.scene_record(String(ordered[i]))
			check(scene.get("requires", {}).get("scenes", []).has(String(ordered[i - 1])), district + " internal order has a direct prerequisite: " + String(ordered[i]))
		var entry := RS.scene_record(String(meta.get("entry_scene", "")))
		check(entry.get("requires", {}).get("scenes", []) == ["SCN-P06"], district + " can start immediately after party assembly without another district")
		check(entry.get("requires", {}).get("facts", []).is_empty() and entry.get("requires", {}).get("evidence", []).is_empty(), district + " entry does not depend on cross-district truth")

func test_endings_are_five_distinct_and_testable() -> void:
	var endings: Dictionary = RS.ending_definitions()
	check(endings.size() == 5, "exactly five ending definitions exist")
	var ids := ["E1", "E2", "E3", "E4", "E5"]
	var cards := {}
	var requirement_signatures := {}
	var titles := {}
	for ending_id: String in ids:
		check(endings.has(ending_id), "canonical ending exists: " + ending_id)
		var ending: Dictionary = endings.get(ending_id, {})
		check(bool(ending.get("requires_all_mandatory_facts", false)), ending_id + " requires the full known case truth")
		check(not ending.get("resolution_requirements", []).is_empty(), ending_id + " has distinct resolution requirements")
		check(not String(ending.get("epilogue", {}).get("card_th", "")).is_empty(), ending_id + " has an epilogue card")
		check(not cards.has(String(ending.get("epilogue", {}).get("card_th", ""))), ending_id + " epilogue card is distinct")
		cards[String(ending.get("epilogue", {}).get("card_th", ""))] = true
		check(not titles.has(String(ending.get("title_th", ""))), ending_id + " title is distinct")
		titles[String(ending.get("title_th", ""))] = true
		var signature := str(ending.get("resolution_requirements", []))
		check(not requirement_signatures.has(signature), ending_id + " requirement set is distinct")
		requirement_signatures[signature] = true
	check(int(endings["E5"].get("min_care_marks", 0)) == 5, "E5 requires five of seven recoverable care marks")
	for ending_id: String in ["E1", "E2", "E3", "E4"]:
		check(int(endings[ending_id].get("min_care_marks", 99)) == 0, ending_id + " remains always available after the base truth")

	var state: Dictionary = RS.new_campaign_state()
	for scene_id: String in RS.compressed_scene_order():
		state = RS.apply_scene_completion(state, scene_id).get("state", state)
	var available: Array = RS.available_endings(state)
	for ending_id: String in ["E1", "E2", "E3", "E4"]:
		check(available.has(ending_id), ending_id + " is available after the complete compressed base campaign")
	check(not available.has("E5"), "E5 is not silently available without care marks")
	for care_index in range(5):
		state = RS.grant_care_mark(state, String(RS.care_mark_ids()[care_index]))
	available = RS.available_endings(state)
	check(available.has("E5"), "E5 becomes available with five care marks in the same run")
	var missing_e5: Dictionary = RS.ending_requirement_status(RS.new_campaign_state(), "E5")
	check(not bool(missing_e5.get("available", true)) and int(missing_e5.get("care_marks_needed", 0)) == 5, "E5 missing-requirement reporting is explicit")

func test_story_gates_checkpoints_and_migration() -> void:
	var gates: Dictionary = RS.story_gates()
	for gate_id: String in ["GATE_PARTY_RALLY", "GATE_MIDPOINT", "GATE_VAULT_ENTRY", "GATE_FINAL_CRISIS", "GATE_ENDING_CHOICE"]:
		check(gates.has(gate_id), "story gate exists: " + gate_id)
	check(gates["GATE_VAULT_ENTRY"].get("requires_party_characters", []) == ["ton", "khim", "aom", "ek"], "vault gate requires all four canonical characters")
	check(not bool(gates["GATE_VAULT_ENTRY"].get("bots_count_as_human_confirmation", true)), "bots do not secretly satisfy human confirmation")
	check(String(gates["GATE_ENDING_CHOICE"].get("required_fact_group", "")) == "all_mandatory", "ending gate requires all mandatory facts")
	var checkpoints: Dictionary = RS.checkpoint_requirements()
	check(checkpoints.has("CP_PRE_ENDING_CHOICE"), "pre-ending checkpoint requirement exists")
	check(bool(checkpoints["CP_PRE_ENDING_CHOICE"].get("atomic_snapshot", false)) and bool(checkpoints["CP_PRE_ENDING_CHOICE"].get("allow_return_to_world", false)), "pre-ending checkpoint is atomic and allows return to the world")

	check(RS.migrate_legacy_identity("listener") == "ton", "legacy listener loadout maps to Ton compatibility seat")
	check(RS.migrate_legacy_identity("warden") == "khim", "legacy warden loadout maps to Khim compatibility seat")
	check(RS.migrate_legacy_identity("keeper") == "aom", "legacy keeper loadout maps to Aom compatibility seat")
	check(RS.migrate_legacy_identity("runner") == "ek", "legacy runner loadout maps to Ek compatibility seat")
	check(RS.migrate_legacy_evidence_ids(["ice_receipt", "market-note-0", "unknown"]) == ["EV_MALI_RELIEF_RICE_RECEIPT"], "legacy receipt aliases migrate to canonical rice evidence exactly once")
	check(RS.legacy_side_site_compatibility().size() == 20, "all twenty legacy side-site IDs are preserved as compatibility metadata")

	var migrated: Dictionary = RS.migrate_legacy_progress({
		"class": "warden",
		"market_deduction": {"version": 1, "seen": ["bus_strip", "ferry_notice", "ice_receipt"], "verdict": "lower_supply", "policy": "route_only"},
		"districts": {"icehouse": {"id": "icehouse", "done": true}},
	})
	check(String(migrated.get("hero", "")) == "khim", "legacy class migration chooses the compatible canonical character")
	check(migrated.get("evidence", []).has("EV_MALI_RELIEF_RICE_RECEIPT"), "filed legacy rice proof migrates as rice evidence")
	check(migrated.get("facts", []).has("M_EVAC_NOT_COMPLETE"), "filed legacy rice proof migrates the evacuation fact")
	check(not migrated.get("finished_side_quests", []).has("icehouse"), "legacy side-site completion does not become a mandatory main-story requirement")
	check(migrated.get("legacy", {}).get("side_sites", {}).has("icehouse"), "legacy icehouse side ID is preserved only in compatibility metadata")

func _initialize() -> void:
	test_schema_shape()
	test_mandatory_facts_reachable_without_hero_or_side_grind()
	test_four_canonical_characters_appear()
	test_rice_wording_and_no_player_facing_ice()
	test_district_order_metadata()
	test_endings_are_five_distinct_and_testable()
	test_story_gates_checkpoints_and_migration()
	print("REDESIGN STORY CHECKS done, checks: ", checks, ", failures: ", failures)
	quit(failures)
