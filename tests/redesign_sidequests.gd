extends SceneTree
# Headless validation for the redesigned twenty-side-quest foundation.

const SQ = preload("res://src/story/redesign_sidequests.gd")
const RS = preload("res://src/story/redesign_story.gd")
const AREAS = preload("res://src/core/areas.gd")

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

func read_text_file(path: String) -> String:
	if not FileAccess.file_exists(path):
		return ""
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return ""
	return file.get_as_text()

func expected_legacy_ids() -> Array:
	return [
		"icehouse", "looms", "kiln", "weighhouse", "shadow",
		"rainlab", "observatory", "botany", "typeset", "masks",
		"sluice", "pots", "paddy", "mill", "boatyard",
		"kites", "battery", "gong", "relay", "antenna",
	]

func shared_string_count(a: Array, b: Array) -> int:
	var count := 0
	for item: Variant in a:
		if b.has(item):
			count += 1
	return count

func test_schema_and_accessors() -> void:
	var errors: Array = SQ.validate_schema()
	check(errors.is_empty(), "module schema self-validation is clean: " + str(errors))
	check(int(SQ.schema_version()) == 1, "schema version is explicit")
	var summary: Dictionary = SQ.canon_summary()
	check(String(summary.get("locale_master", "")) == "th_TH", "Thai locale is the creative master")
	check(String(summary.get("integration_claim", "")) == "data_module_only", "module is integration-neutral data")
	var rules: Dictionary = SQ.global_rules()
	check(not bool(rules.get("main_truth_required", true)), "global rules keep side quests optional for main truth")
	check(bool(rules.get("renewable_resources_separate_from_completion", false)), "renewable resources are separate from completion")
	check(bool(rules.get("npc_property_requires_permission", false)), "NPC property permission rule is explicit")
	var quests: Array = SQ.side_quests()
	check(quests.size() == 20, "exactly twenty side quests are registered")
	check(SQ.legacy_site_ids() == expected_legacy_ids(), "legacy IDs preserve the authored order exactly")
	var zone_counts := {}
	for quest: Dictionary in quests:
		var legacy_id := String(quest.get("legacy_id", ""))
		var redesign_id := String(quest.get("redesign_id", ""))
		check(pure_variant(quest), legacy_id + " is pure serializable data")
		check(SQ.side_quest_by_legacy_id(legacy_id).get("redesign_id", "") == redesign_id, legacy_id + " lookup by legacy ID returns the same redesign ID")
		check(SQ.side_quest_by_redesign_id(redesign_id).get("legacy_id", "") == legacy_id, redesign_id + " lookup by redesign ID returns the same legacy ID")
		check(SQ.mechanic_for_legacy_id(legacy_id).get("id", "") == String(quest.get("mechanic_key", "")), legacy_id + " mechanic lookup resolves")
		check(not quest.has("lines") and not quest.has("dialogue"), legacy_id + " stores references rather than embedded dialogue lines")
		zone_counts[String(quest.get("zone", ""))] = int(zone_counts.get(String(quest.get("zone", "")), 0)) + 1
	for zone: String in ["market", "school_temple", "pump", "river_tower"]:
		check(int(zone_counts.get(zone, 0)) == 5, zone + " has five side quests")
	var zones: Dictionary = SQ.zone_definitions()
	check(String(zones.get("river_tower", {}).get("legacy_wing", "")) == "tower", "river tower zone maps to the legacy tower wing")

func test_legacy_alignment() -> void:
	var area_sites := {}
	for site: Dictionary in AREAS.SITES:
		area_sites[String(site.get("id", ""))] = site
	check(area_sites.size() == 20, "areas.gd still exposes exactly twenty legacy side sites")
	for legacy_id: String in expected_legacy_ids():
		var quest := SQ.side_quest_by_legacy_id(legacy_id)
		check(area_sites.has(legacy_id), legacy_id + " exists in areas.gd")
		if area_sites.has(legacy_id):
			var site: Dictionary = area_sites[legacy_id]
			check(String(site.get("kind", "")) == String(quest.get("legacy_pattern_replaced", "")), legacy_id + " records the legacy mechanic it replaces")
			check(String(site.get("wing", "")) == SQ.legacy_wing_for_legacy_id(legacy_id), legacy_id + " zone maps to the existing legacy wing")
	check(not SQ.side_quest_by_legacy_id("missing").has("legacy_id"), "unknown legacy ID lookup is empty")

func test_mechanic_differentiation() -> void:
	var errors: Array = SQ.validate_mechanic_differentiation()
	check(errors.is_empty(), "mechanic differentiation validation is clean: " + str(errors))
	var definitions: Dictionary = SQ.mechanic_definitions()
	check(definitions.size() == 20, "twenty quest-specific mechanic definitions exist")
	var generic := ["sequence", "collect", "defend", "purge"]
	var keys := {}
	var channels := {}
	var verb_sets := {}
	var entries: Array = []
	for key: String in definitions:
		var mechanic: Dictionary = definitions[key]
		check(not generic.has(key), key + " is not a legacy generic mechanic label")
		check(bool(mechanic.get("noncombat_resolution", false)), key + " resolves without combat as the core path")
		check(not String(mechanic.get("anti_pattern", "")).is_empty(), key + " names the repeated loop it rejects")
		check(not String(mechanic.get("twist_th", "")).is_empty(), key + " has a Thai mechanic twist")
		var verbs: Array = mechanic.get("player_verbs", [])
		check(verbs.size() >= 3, key + " has at least three concrete player verbs")
		keys[key] = true
		channels[String(mechanic.get("sensory_channel", ""))] = true
		var sorted := verbs.duplicate()
		sorted.sort()
		verb_sets[str(sorted)] = key
		entries.append({"key": key, "verbs": verbs})
	check(keys.size() == 20, "mechanic keys are unique")
	check(channels.size() >= 12, "mechanics span at least twelve sensory channels")
	check(verb_sets.size() == 20, "no two mechanics share the same verb set")
	var max_overlap := 0
	for i in range(entries.size()):
		for j in range(i + 1, entries.size()):
			max_overlap = maxi(max_overlap, shared_string_count(entries[i].get("verbs", []), entries[j].get("verbs", [])))
	check(max_overlap <= 2, "pairwise mechanic verb overlap stays at two or fewer, measured max " + str(max_overlap))

func dialogue_index() -> Dictionary:
	var out := {"counts": {}, "first": {}, "last": {}, "speakers": {}, "texts": []}
	var path := "res://" + SQ.DIALOGUE_INDEX_FILE
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return out
	while not file.eof_reached():
		var line := file.get_line().strip_edges()
		if line.is_empty():
			continue
		var parsed: Variant = JSON.parse_string(line)
		if not (parsed is Dictionary):
			continue
		var scene_id := String(parsed.get("scene_id", ""))
		if not scene_id.begins_with("SQ-"):
			continue
		var counts: Dictionary = out["counts"]
		counts[scene_id] = int(counts.get(scene_id, 0)) + 1
		var first: Dictionary = out["first"]
		if not first.has(scene_id):
			first[scene_id] = String(parsed.get("line_id", ""))
		var last: Dictionary = out["last"]
		last[scene_id] = String(parsed.get("line_id", ""))
		var speakers: Dictionary = out["speakers"]
		if not speakers.has(scene_id):
			speakers[scene_id] = []
		var scene_speakers: Array = speakers[scene_id]
		var speaker := String(parsed.get("speaker", ""))
		if not speaker.is_empty() and not scene_speakers.has(speaker):
			scene_speakers.append(speaker)
		var texts: Array = out["texts"]
		texts.append({"line_id": String(parsed.get("line_id", "")), "text_th": String(parsed.get("text_th", ""))})
	return out

func test_authority_references() -> void:
	var authority := read_text_file("res://" + SQ.AUTHORITY_FILE)
	check(not authority.is_empty(), "side-quest authority file is readable")
	var lines := authority.split("\n")
	var index := dialogue_index()
	var counts: Dictionary = index.get("counts", {})
	var first: Dictionary = index.get("first", {})
	var last: Dictionary = index.get("last", {})
	var speakers: Dictionary = index.get("speakers", {})
	var npc_speaker_mismatches: Array = []
	check(counts.size() == 20, "dialogue index has exactly twenty SQ scenes")
	var total_lines := 0
	for count: Variant in counts.values():
		total_lines += int(count)
	check(total_lines == 145, "dialogue index covers all 145 side-quest spoken lines")
	for quest: Dictionary in SQ.side_quests():
		var legacy_id := String(quest.get("legacy_id", ""))
		var redesign_id := String(quest.get("redesign_id", ""))
		var source: Dictionary = quest.get("source", {})
		var heading_line := int(source.get("heading_line", 0))
		var play_line := int(source.get("play_line", 0))
		var resolution_line := int(source.get("resolution_line", 0))
		check(lines.size() >= resolution_line, legacy_id + " source lines are inside the authority file")
		if lines.size() >= resolution_line:
			var heading := String(lines[heading_line - 1])
			check(heading.contains("[" + redesign_id + "]") and heading.contains("`" + legacy_id + "`"), legacy_id + " heading reference names the scene and legacy ID")
			check(String(lines[play_line - 1]).begins_with("**PLAY:**"), legacy_id + " play reference points at the PLAY block")
			check(String(lines[resolution_line - 1]).begins_with("**Resolution:**"), legacy_id + " resolution reference points at the Resolution block")
		check(int(counts.get(redesign_id, 0)) == int(source.get("dialogue_count", -1)), legacy_id + " dialogue count matches the index")
		check(String(first.get(redesign_id, "")) == String(source.get("dialogue_first", "")), legacy_id + " first dialogue reference matches the index")
		check(String(last.get(redesign_id, "")) == String(source.get("dialogue_last", "")), legacy_id + " last dialogue reference matches the index")
		var scene_speakers: Array = speakers.get(redesign_id, [])
		for npc: Dictionary in quest.get("primary_npcs", []):
			if not scene_speakers.has(String(npc.get("name_th", ""))):
				npc_speaker_mismatches.append(legacy_id + ":" + String(npc.get("id", "")))
	check(npc_speaker_mismatches.is_empty(), "primary NPC Thai names appear as dialogue speakers: " + str(npc_speaker_mismatches))
	var manifest_text := read_text_file("res://" + SQ.SCENE_MANIFEST_FILE)
	var manifest: Variant = JSON.parse_string(manifest_text)
	check(manifest is Dictionary, "scene manifest is readable JSON")
	if manifest is Dictionary:
		var manifest_scenes := {}
		for section: Variant in manifest.get("scene_sections", []):
			if section is Dictionary and String(section.get("scene_id", "")).begins_with("SQ-"):
				manifest_scenes[String(section.get("scene_id", ""))] = section
		check(manifest_scenes.size() == 20, "scene manifest has exactly twenty SQ scenes")
		for quest: Dictionary in SQ.side_quests():
			var source: Dictionary = quest.get("source", {})
			var scene_id := String(source.get("scene_id", ""))
			check(manifest_scenes.has(scene_id) and int(manifest_scenes[scene_id].get("source_line", -1)) == int(source.get("heading_line", -2)), scene_id + " manifest source line matches the model")

func test_outcome_integration_contract() -> void:
	var facts: Array = RS.mandatory_facts()
	var outcome_ids := {}
	var canonical_npc_names := {"mali": "ป้ามะลิ", "yaem": "ครูแย้ม", "chuen": "แม่ชื่น", "rit": "ลุงฤทธิ์", "kwan": "ลุงขวัญ", "fon": "ฝน"}
	var npc_id_mismatches: Array = []
	var compatibility_mismatches: Array = []
	var compatibility: Dictionary = RS.legacy_side_site_compatibility()
	for quest: Dictionary in SQ.side_quests():
		var legacy_id := String(quest.get("legacy_id", ""))
		if String(compatibility.get(legacy_id, {}).get("redesigned_id", "")) != String(quest.get("redesign_id", "")) or String(compatibility.get(legacy_id, {}).get("title_th", "")) != String(quest.get("title_th", "")):
			compatibility_mismatches.append(legacy_id)
		check(not bool(quest.get("main_truth_required", true)), legacy_id + " is not required for the main truth")
		var npc_ids: Array = []
		for npc: Dictionary in quest.get("primary_npcs", []):
			var npc_id := String(npc.get("id", ""))
			npc_ids.append(npc_id)
			if canonical_npc_names.values().has(String(npc.get("name_th", ""))) and String(canonical_npc_names.get(npc_id, "")) != String(npc.get("name_th", "")):
				npc_id_mismatches.append(legacy_id + ":" + npc_id)
		for effect: Dictionary in quest.get("relationship_effects", []):
			check(npc_ids.has(String(effect.get("npc_id", ""))), legacy_id + " relationship effect targets a primary NPC")
		for outcome: Dictionary in quest.get("evidence_outcomes", []):
			var outcome_id := String(outcome.get("id", ""))
			check(not outcome_ids.has(outcome_id), outcome_id + " is unique")
			outcome_ids[outcome_id] = true
			check(bool(outcome.get("required_for_completion", false)), outcome_id + " is required for side-quest completion")
			for fact_id: Variant in outcome.get("supports_facts", []):
				check(facts.has(String(fact_id)), outcome_id + " supports known main fact " + String(fact_id))
		for outcome: Dictionary in quest.get("care_outcomes", []):
			var outcome_id := String(outcome.get("id", ""))
			check(not outcome_ids.has(outcome_id), outcome_id + " is unique")
			outcome_ids[outcome_id] = true
			check(bool(outcome.get("required_for_completion", false)), outcome_id + " is required for side-quest completion")
			check(not String(outcome.get("epilogue_tag", "")).is_empty(), outcome_id + " exposes an epilogue tag")
	check(npc_id_mismatches.is_empty(), "canonical NPC names keep canonical IDs: " + str(npc_id_mismatches))
	check(compatibility_mismatches.is_empty(), "legacy compatibility metadata matches redesign story: " + str(compatibility_mismatches))

func test_references_not_script_copy() -> void:
	var module_text := read_text_file("res://src/story/redesign_sidequests.gd")
	check(not module_text.is_empty(), "module text is readable for copy audit")
	var copied: Array = []
	for item: Dictionary in dialogue_index().get("texts", []):
		var text := String(item.get("text_th", ""))
		if text.length() >= 8 and module_text.contains(text):
			copied.append(String(item.get("line_id", "")))
	check(copied.is_empty(), "module stores dialogue references rather than copying authored lines: " + str(copied))

func _initialize() -> void:
	test_schema_and_accessors()
	test_legacy_alignment()
	test_mechanic_differentiation()
	test_authority_references()
	test_outcome_integration_contract()
	test_references_not_script_copy()
	print("REDESIGN SIDEQUEST CHECKS done, checks: ", checks, ", failures: ", failures)
	quit(failures)
