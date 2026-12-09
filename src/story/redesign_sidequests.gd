extends RefCounted
## Machine-readable foundation for the twenty redesigned side quests.
## Thai remains the creative master. This module stores compact quest metadata,
## mechanic differentiators, outcome contracts, and source references. It does
## not embed the full dialogue script or replace the live side-yard runtime.

const SCHEMA_VERSION := 1
const AUTHORITY_FILE := "tools/MONSOON_REDESIGN_FINAL/04_SIDE_QUESTS_20_FULL_DIALOGUE_TH.md"
const SCENE_MANIFEST_FILE := "tools/MONSOON_REDESIGN_FINAL/09_SCENE_MANIFEST.json"
const DIALOGUE_INDEX_FILE := "tools/MONSOON_REDESIGN_FINAL/10_DIALOGUE_LINES.jsonl"
const LOCALE_MASTER := "th_TH"
const QUEST_COUNT := 20

const ZONE_ORDER: Array[String] = ["market", "school_temple", "pump", "river_tower"]
const ZONE_DEFINITIONS := {
	"market": {"source_zone": "M", "legacy_wing": "market", "main_district": "market", "title_th": "บ้านต้น / ตลาดคลองตาล"},
	"school_temple": {"source_zone": "S", "legacy_wing": "school", "main_district": "school_temple", "title_th": "วัดคลองตาล / โรงเรียน"},
	"pump": {"source_zone": "P", "legacy_wing": "pump", "main_district": "pump", "title_th": "ทุ่งนา / โรงสูบน้ำ"},
	"river_tower": {"source_zone": "R", "legacy_wing": "tower", "main_district": "river_tower", "title_th": "หอเก่า / บ้านท้ายคุ้ง"},
}

const LEGACY_SITE_ID_ORDER: Array[String] = [
	"icehouse", "looms", "kiln", "weighhouse", "shadow",
	"rainlab", "observatory", "botany", "typeset", "masks",
	"sluice", "pots", "paddy", "mill", "boatyard",
	"kites", "battery", "gong", "relay", "antenna",
]
const GENERIC_LEGACY_PATTERNS: Array[String] = ["sequence", "collect", "defend", "purge"]

const GLOBAL_RULES := {
	"main_truth_required": false,
	"renewable_resources_separate_from_completion": true,
	"npc_property_requires_permission": true,
	"remote_party_dialogue": "rendezvous_or_radio",
	"locale_master": LOCALE_MASTER,
	"present_year_be": 2547,
}

const MECHANIC_DEFINITIONS := {
	"cold_chain_name_reading": {
		"id": "cold_chain_name_reading",
		"design_label": "cold-chain repair and crate-name reading",
		"sensory_channel": "thermal_machine_sound",
		"player_verbs": ["isolate_power", "repair_cooler", "sort_spoiled_stock", "read_crate_name"],
		"object_focus": "medicine_cold_room",
		"pressure": "forgotten_cold_courier",
		"failure_behavior": "safe_power_down_reset",
		"noncombat_resolution": true,
		"anti_pattern": "no_compressor_attack_sequence",
		"twist_th": "ซ่อมห้องเย็น คัดของเสีย และอ่านชื่อบนลังยาแทนการโจมตีคอมเพรสเซอร์",
	},
	"weave_thread_ownership": {
		"id": "weave_thread_ownership",
		"design_label": "woven ownership trace and false thread removal",
		"sensory_channel": "visual_textile_light",
		"player_verbs": ["inspect_weave", "compare_before_after", "lift_false_thread", "choose_return_or_donate"],
		"object_focus": "unfinished_child_blanket",
		"pressure": "dead_child_ownership_without_public_exposure",
		"failure_behavior": "stop_before_cloth_tears",
		"noncombat_resolution": true,
		"anti_pattern": "no_colored_shuttle_collect",
		"twist_th": "อ่านลายทอและคลายด้ายปลอมโดยไม่ฉีกผ้าห่มเด็ก แล้วเลือกคืนให้ครอบครัวหรือฝากป้าสายอย่างปลอดภัย",
	},
	"acoustic_kiln_vent": {
		"id": "acoustic_kiln_vent",
		"design_label": "acoustic triangulation inside a heated clay vessel",
		"sensory_channel": "acoustic_echo",
		"player_verbs": ["record_knocks", "separate_live_response", "vent_kiln_safely", "extract_sealed_note"],
		"object_focus": "sealed_clay_vessel",
		"pressure": "hidden_family_note_under_heat",
		"failure_behavior": "cool_down_and_retry",
		"noncombat_resolution": true,
		"anti_pattern": "no_hold_defense_timer",
		"twist_th": "แยกเสียงเคาะจริงจากเสียงเก่า ระบายเตาเผาอย่างปลอดภัย แล้วเก็บสำเนาจดหมายโดยไม่ทำลายของจริง",
	},
	"scale_calibration_restitution": {
		"id": "scale_calibration_restitution",
		"design_label": "measurement fraud puzzle and social restitution choice",
		"sensory_channel": "measurement_balance",
		"player_verbs": ["calibrate_documented_weights", "audit_receiving_ledger", "choose_expose_or_negotiate", "verify_restitution"],
		"object_focus": "rice_scale_and_receiving_ledger",
		"pressure": "accused_worker_against_flood_relief",
		"failure_behavior": "recheck_weights_before_blame",
		"noncombat_resolution": true,
		"anti_pattern": "no_three_button_sequence",
		"twist_th": "ปรับตาชั่งกับน้ำหนักต้นแบบ ตรวจบัญชีรับข้าว แล้วเลือกเปิดโปงหรือเจรจาชดเชยอย่างเป็นธรรม",
	},
	"stage_light_false_names": {
		"id": "stage_light_false_names",
		"design_label": "stage-light silhouette and respectful name correction",
		"sensory_channel": "stage_light_silhouette",
		"player_verbs": ["angle_stage_light", "match_portrait_to_ledger", "read_correct_names", "hold_portraits_for_relatives"],
		"object_focus": "likay_backdrop_and_portraits",
		"pressure": "ghost_audience_rejects_false_names",
		"failure_behavior": "curtain_reset_without_banishing",
		"noncombat_resolution": true,
		"anti_pattern": "no_paper_echo_purge",
		"twist_th": "ปรับแสงลิเกเพื่อเห็นเงาพยาน เปรียบเทียบรูปกับบัญชี และคืนชื่อที่ถูกเรียกผิดอย่างสุภาพ",
	},
	"rainfall_gate_timeline": {
		"id": "rainfall_gate_timeline",
		"design_label": "rain-gauge timeline reconstruction",
		"sensory_channel": "documented_water_timeline",
		"player_verbs": ["align_rain_chart", "read_waterline_marks", "compare_gate_hours", "recover_erased_entry"],
		"object_focus": "manual_rain_gauge_records",
		"pressure": "natural_disaster_claim_conflicts_with_timing",
		"failure_behavior": "mark_uncertain_overlap",
		"noncombat_resolution": true,
		"anti_pattern": "no_three_prewritten_readings",
		"twist_th": "เรียงแผนภูมิฝน รอยระดับน้ำ และเวลาเปิดประตูน้ำจนเจอบันทึกที่ถูกลบ",
	},
	"mirror_reveal_child_witness": {
		"id": "mirror_reveal_child_witness",
		"design_label": "cheap optics reveal and child witness care",
		"sensory_channel": "low_cost_optics",
		"player_verbs": ["repair_battery_light", "aim_small_mirrors", "reveal_hidden_ink", "separate_real_shadow_from_ghost_light"],
		"object_focus": "school_science_kit",
		"pressure": "child_memory_of_kla",
		"failure_behavior": "safe_power_off_reset",
		"noncombat_resolution": true,
		"anti_pattern": "no_telescope_alignment_sequence",
		"twist_th": "ใช้ไฟฉายและกระจกราคาถูกเปิดหมึกบนกระดาษ แล้วแยกเงาจริงจากแสงผีโดยไม่ปฏิเสธคำพูดเด็ก",
	},
	"plant_care_false_ward": {
		"id": "plant_care_false_ward",
		"design_label": "plant care versus false occult binding",
		"sensory_channel": "botanical_touch",
		"player_verbs": ["inspect_soil_and_leaves", "distinguish_care_from_binding", "remove_fake_ward_safely", "leave_tree_uncut"],
		"object_focus": "banana_grove",
		"pressure": "fear_mislabels_guardian_spirit",
		"failure_behavior": "leave_grove_undamaged",
		"noncombat_resolution": true,
		"anti_pattern": "no_mist_bed_defense",
		"twist_th": "แยกการดูแลต้นกล้วยออกจากเส้นผูกปลอม รักษาดินและใบ แล้วถอนของปลอมเฉพาะเมื่อปลอดภัย",
	},
	"stencil_overlay_erasure": {
		"id": "stencil_overlay_erasure",
		"design_label": "mimeograph overlay proof of erased names",
		"sensory_channel": "print_overlay",
		"player_verbs": ["overlay_stencil_holes", "compare_notice_versions", "track_ink_residue_time", "listen_for_removed_names"],
		"object_focus": "mimeograph_stencil_and_evacuation_notices",
		"pressure": "village_names_removed_from_notice",
		"failure_behavior": "preserve_both_sheets_as_evidence",
		"noncombat_resolution": true,
		"anti_pattern": "no_printing_block_collect",
		"twist_th": "ซ้อนรูแบบโรเนียวกับประกาศสองฉบับและตามรอยหมึกเพื่อพิสูจน์ชื่อที่ถูกตัดออก",
	},
	"mask_provenance_voice": {
		"id": "mask_provenance_voice",
		"design_label": "mask provenance and recorded-voice comparison",
		"sensory_channel": "craft_and_voice_comparison",
		"player_verbs": ["compare_mask_craftsmanship", "replay_recorded_voices", "return_borrowed_masks", "isolate_occult_replica"],
		"object_focus": "festival_mask_chest",
		"pressure": "hidden_child_record_inside_playful_voice",
		"failure_behavior": "close_chest_and_reassess",
		"noncombat_resolution": true,
		"anti_pattern": "no_mask_echo_purge",
		"twist_th": "เปรียบเทียบฝีมือหัวโขนของจริงกับของปลอมและเสียงอัด แล้วคืนของยืมก่อนแยกของต้องห้าม",
	},
	"downstream_safe_gate_test": {
		"id": "downstream_safe_gate_test",
		"design_label": "hydrology test with downstream consequences",
		"sensory_channel": "hydraulic_consequence",
		"player_verbs": ["read_downstream_map", "verify_residents_visually", "order_safe_gate_test", "monitor_escape_route"],
		"object_focus": "old_sluice_gate",
		"pressure": "water_release_can_reharm_far_bank",
		"failure_behavior": "return_to_safe_test_state",
		"noncombat_resolution": true,
		"anti_pattern": "no_three_gate_buttons",
		"twist_th": "อ่านแผนที่ปลายน้ำ ตรวจคนด้วยตา แล้วทดสอบบานประตูน้ำตามลำดับที่ปลอดภัยพร้อมทางหนี",
	},
	"trap_current_locket": {
		"id": "trap_current_locket",
		"design_label": "fish-trap repair guided by current and ownership",
		"sensory_channel": "current_observation",
		"player_verbs": ["read_current_and_reeds", "repair_trap_mesh", "remove_illicit_thread", "return_lost_locket"],
		"object_focus": "bamboo_fish_traps",
		"pressure": "human_tampering_behind_water_spirit_warning",
		"failure_behavior": "leave_gear_dry_and_retry",
		"noncombat_resolution": true,
		"anti_pattern": "no_trap_tag_collect",
		"twist_th": "ดูทิศน้ำและกกหัก ซ่อมลอบอย่างปลอดภัย ถอนด้ายดำ และคืนล็อกเก็ตให้เจ้าของทางน้ำ",
	},
	"moisture_seedbank_note": {
		"id": "moisture_seedbank_note",
		"design_label": "seed-bank moisture triage and buried owner note",
		"sensory_channel": "moisture_weight",
		"player_verbs": ["sort_dry_seed_sacks", "brace_storage_frame", "follow_rice_ghost_signal", "uncover_owner_note"],
		"object_focus": "community_seed_bank",
		"pressure": "future_food_against_buried_memory",
		"failure_behavior": "quarantine_wet_sacks",
		"noncombat_resolution": true,
		"anti_pattern": "no_seed_yard_defense",
		"twist_th": "เลือกกระสอบแห้งจากความชื้น ค้ำยุ้ง และตามสัญญาณในทุ่งไปหาโน้ตของเจ้าของพันธุ์ข้าว",
	},
	"machine_noise_witness_rescue": {
		"id": "machine_noise_witness_rescue",
		"design_label": "machine-noise source separation and live witness rescue",
		"sensory_channel": "machine_audio_space",
		"player_verbs": ["isolate_motor_noise", "inspect_shafts_safely", "locate_hidden_worker", "shield_witness_escape"],
		"object_focus": "rice_mill_machinery",
		"pressure": "living_whistleblower_mistaken_for_ghost",
		"failure_behavior": "power_down_machine",
		"noncombat_resolution": true,
		"anti_pattern": "no_axle_belt_hopper_sequence",
		"twist_th": "แยกเสียงมอเตอร์จากเสียงคนไอ ตรวจเพลาอย่างปลอดภัย ช่วยคนงานที่หลบอยู่ และหลีกเลี่ยงการฆ่าคนไล่ตาม",
	},
	"boat_hull_passenger_check": {
		"id": "boat_hull_passenger_check",
		"design_label": "boat repair tutorial with full passenger accountability",
		"sensory_channel": "vehicle_handling",
		"player_verbs": ["inspect_hull_damage", "patch_leak", "start_engine_and_dock", "count_four_passengers"],
		"object_focus": "long_tail_boat",
		"pressure": "no_passenger_left_across_canal",
		"failure_behavior": "return_to_safe_dock",
		"noncombat_resolution": true,
		"anti_pattern": "no_under_hull_purge",
		"twist_th": "ตรวจรอยรั่ว อุดเรือ สตาร์ตเครื่อง เทียบท่า และนับผู้โดยสารครบสี่คนก่อนออก",
	},
	"kite_tension_repeater_trace": {
		"id": "kite_tension_repeater_trace",
		"design_label": "kite wind tell versus hidden tension line",
		"sensory_channel": "wind_tension",
		"player_verbs": ["compare_ribbon_to_wind", "follow_tension_line", "trace_hidden_cable", "free_child_kite"],
		"object_focus": "traditional_kite_line",
		"pressure": "human_repeater_masquerades_as_haunting",
		"failure_behavior": "ground_kite_before_storm",
		"noncombat_resolution": true,
		"anti_pattern": "no_three_pennant_fetch",
		"twist_th": "เทียบริบบิ้นบอกลมกับแรงดึงผิดปกติ ตามสายลับไปหาตัวทวนวิทยุ แล้วเอาว่าวของเด็กลงมา",
	},
	"power_load_transmitter_audit": {
		"id": "power_load_transmitter_audit",
		"design_label": "finite power audit and stolen transmitter feed",
		"sensory_channel": "electrical_load",
		"player_verbs": ["isolate_switchboard", "reason_load_timeline", "trace_unauthorized_line", "secure_battery_bank"],
		"object_focus": "tower_battery_bank",
		"pressure": "shared_power_stolen_for_guide_transmitter",
		"failure_behavior": "safe_breaker_reset",
		"noncombat_resolution": true,
		"anti_pattern": "no_cell_replacement_sequence",
		"twist_th": "คิดโหลดไฟและเวลาจากแผงจำลอง แล้วเปิดเผยแบตเตอรี่ที่ถูกขโมยไปเลี้ยงเครื่องส่งของไกด์",
	},
	"bell_timing_live_rescue": {
		"id": "bell_timing_live_rescue",
		"design_label": "bell timing comparison that prioritizes a living rescue",
		"sensory_channel": "bell_timing",
		"player_verbs": ["compare_bell_to_cassette", "identify_live_pattern", "search_side_loft", "rescue_before_ghost_story"],
		"object_focus": "temple_bell_loft",
		"pressure": "living_villager_against_phantom_repeat",
		"failure_behavior": "stop_answering_and_verify_visually",
		"noncombat_resolution": true,
		"anti_pattern": "no_long_note_hold",
		"twist_th": "เทียบเสียงระฆังกับเทป แยกจังหวะคนจริงออกจากเสียงผีซ้ำ แล้วช่วยชาวบ้านก่อนฟังเรื่องวิญญาณ",
	},
	"cable_route_callsign_trace": {
		"id": "cable_route_callsign_trace",
		"design_label": "radio-route tracing and nonlethal lookout confrontation",
		"sensory_channel": "radio_cross_talk",
		"player_verbs": ["follow_cable_sightline", "listen_to_cross_talk", "verify_false_callsign", "confront_lookout_nonlethal"],
		"object_focus": "torn_radio_relay_route",
		"pressure": "human_lookout_extends_guide_manipulation",
		"failure_behavior": "isolate_repeater_without_violence",
		"noncombat_resolution": true,
		"anti_pattern": "no_cable_end_collect",
		"twist_th": "ตามเส้นสายและแนวเสา ฟังเสียงแทรก ยืนยันรหัสเรียกปลอม แล้วเผชิญหน้าคนเฝ้าสายโดยไม่ฆ่า",
	},
	"radio_source_triangulation": {
		"id": "radio_source_triangulation",
		"design_label": "real versus supernatural transmission triangulation",
		"sensory_channel": "radio_source_comparison",
		"player_verbs": ["compare_portable_radio_sources", "inspect_tags_and_cloth", "expose_fake_tape", "avoid_wind_hazard"],
		"object_focus": "hill_antenna_transmitter",
		"pressure": "grief_baiting_voice_from_human_source",
		"failure_behavior": "descend_in_wind_and_recheck",
		"noncombat_resolution": true,
		"anti_pattern": "no_last_broadcast_purge",
		"twist_th": "ใช้วิทยุพกพาเทียบต้นทาง ตรวจป้ายและผ้าพิธี แล้วค้นม้วนเทปปลอมในกล่องส่งท่ามกลางลมแรง",
	},
}

const SIDE_QUESTS: Array[Dictionary] = [
	{
		"legacy_id": "icehouse",
		"redesign_id": "SQ-icehouse",
		"zone": "market",
		"legacy_pattern_replaced": "sequence",
		"title_th": "โรงเก็บข้าว",
		"narrative_role": "community_relief_memory",
		"narrative_summary_th": "รักษายาและอาหารของชาวบ้าน พร้อมเปิดเรื่องคนขนของที่ถูกลืม",
		"mechanic_key": "cold_chain_name_reading",
		"primary_npcs": [{"id": "mali", "name_th": "ป้ามะลิ", "role": "quest_giver_shopkeeper"}],
		"evidence_outcomes": [{"id": "SQEV_COLD_MEDICINE_CRATE_LABEL", "kind": "object_provenance", "required_for_completion": true, "supports_facts": ["M_EVAC_NOT_COMPLETE"], "summary_th": "ลังยาจ่าหน้าถึงบ้านท้ายคุ้งแต่ไม่เคยออกจากร้าน ชี้ว่ายังมีผู้รอของรักษาอยู่ฝั่งนั้น"}],
		"care_outcomes": [{"id": "SQCARE_COLD_GHOST_NAMED", "kind": "spirit_naming", "required_for_completion": true, "epilogue_tag": "cold_ghost_name_added", "summary_th": "อ่านชื่อบนลังอย่างสุภาพเพื่อหยุดผีเงาเย็นและบันทึกชื่อผู้ตายข้างเคียง"}],
		"relationship_effects": [{"npc_id": "mali", "effect": "trust_plus_one"}],
		"world_rewards": ["medical_restock_slow_limited"],
		"renewable_loop": "clinic_supply_rotation",
		"main_truth_required": false,
		"source": {"scene_id": "SQ-icehouse", "heading_line": 11, "play_line": 23, "resolution_line": 28, "dialogue_first": "SQ-icehouse-001", "dialogue_last": "SQ-icehouse-009", "dialogue_count": 9},
	},
	{
		"legacy_id": "looms",
		"redesign_id": "SQ-looms",
		"zone": "market",
		"legacy_pattern_replaced": "collect",
		"title_th": "เรือนทอผ้าป้าสาย",
		"narrative_role": "victim_identity_restoration",
		"narrative_summary_th": "ค้นหาเจ้าของผ้าห่มเด็กและคืนความทรงจำโดยไม่บังคับเปิดตัวต่อสาธารณะ",
		"mechanic_key": "weave_thread_ownership",
		"primary_npcs": [{"id": "sai", "name_th": "ป้าสาย", "role": "quest_giver_weaver"}],
		"evidence_outcomes": [{"id": "SQEV_CHILD_BLANKET_WEAVE", "kind": "textile_provenance", "required_for_completion": true, "supports_facts": [], "summary_th": "ลายทอและด้ายปลอมระบุเจ้าของผ้าห่มเด็กโดยไม่ต้องเปิดเผยชื่อต่อสาธารณะ"}],
		"care_outcomes": [{"id": "SQCARE_CHILD_CLOTH_RETURNED", "kind": "object_return", "required_for_completion": true, "epilogue_tag": "child_blanket_owner_recorded", "summary_th": "เลือกมอบผ้าให้ครอบครัวหรือคืนให้ป้าสายเก็บอย่างปลอดภัยพร้อมบอกสิ่งที่รู้จริง"}],
		"relationship_effects": [{"npc_id": "sai", "effect": "trust_plus_one"}],
		"world_rewards": ["cloth_restock_by_work"],
		"renewable_loop": "weaving_work_exchange",
		"main_truth_required": false,
		"source": {"scene_id": "SQ-looms", "heading_line": 30, "play_line": 39, "resolution_line": 44, "dialogue_first": "SQ-looms-001", "dialogue_last": "SQ-looms-008", "dialogue_count": 8},
	},
	{
		"legacy_id": "kiln",
		"redesign_id": "SQ-kiln",
		"zone": "market",
		"legacy_pattern_replaced": "defend",
		"title_th": "ลานเผาโอ่ง",
		"narrative_role": "displaced_family_testimony",
		"narrative_summary_th": "ใช้เสียงและความร้อนเปิดจดหมายของครอบครัวที่ถูกบังคับอพยพ",
		"mechanic_key": "acoustic_kiln_vent",
		"primary_npcs": [{"id": "chaloem", "name_th": "ช่างเฉลิม", "role": "quest_giver_potter"}],
		"evidence_outcomes": [{"id": "SQEV_KILN_SEALED_FAMILY_NOTE", "kind": "document_trace", "required_for_completion": true, "supports_facts": ["M_EVAC_NOT_COMPLETE"], "summary_th": "จดหมายขอเรือช่วยในโอ่งมีเวลาที่ขัดกับเรื่องเล่าว่าคนออกไปหมดแล้ว"}],
		"care_outcomes": [{"id": "SQCARE_FAMILY_NOTE_PRESERVED", "kind": "evidence_care", "required_for_completion": true, "epilogue_tag": "kiln_family_note_preserved", "summary_th": "เก็บสำเนาจดหมายโดยไม่ทำลายต้นฉบับของครอบครัวที่ถูกอพยพ"}],
		"relationship_effects": [{"npc_id": "chaloem", "effect": "trust_plus_one"}],
		"world_rewards": ["clay_repair_crafting"],
		"renewable_loop": "",
		"main_truth_required": false,
		"source": {"scene_id": "SQ-kiln", "heading_line": 46, "play_line": 56, "resolution_line": 60, "dialogue_first": "SQ-kiln-001", "dialogue_last": "SQ-kiln-008", "dialogue_count": 8},
	},
	{
		"legacy_id": "weighhouse",
		"redesign_id": "SQ-weighhouse",
		"zone": "market",
		"legacy_pattern_replaced": "sequence",
		"title_th": "โรงชั่งข้าว",
		"narrative_role": "social_restitution",
		"narrative_summary_th": "แยกความผิดของเครื่องชั่งออกจากข้อกล่าวหาลูกจ้างและเลือกวิธีชดเชยที่เป็นธรรม",
		"mechanic_key": "scale_calibration_restitution",
		"primary_npcs": [{"id": "paen", "name_th": "ลุงแป้น", "role": "quest_giver_rice_buyer"}],
		"evidence_outcomes": [{"id": "SQEV_WEIGHHOUSE_LEDGER_MISMATCH", "kind": "measurement_record", "required_for_completion": true, "supports_facts": [], "summary_th": "ตาชั่งที่เสียและตัวเลขที่ถูกจดทับพิสูจน์ว่าข้าวไม่ได้ถูกขโมยตามที่ตลาดเข้าใจ"}],
		"care_outcomes": [{"id": "SQCARE_WEIGHHOUSE_RESTITUTION", "kind": "social_repair", "required_for_completion": true, "epilogue_tag": "weighhouse_worker_treated_fairly", "summary_th": "เลือกเปิดโปงหรือเจรจาให้ลุงแป้นขอโทษลูกจ้างและแบ่งข้าวช่วยบ้านท้ายคุ้งอย่างเป็นธรรม"}],
		"relationship_effects": [{"npc_id": "paen", "effect": "trust_follows_fair_treatment"}],
		"world_rewards": ["rice_ration_trade_tasks"],
		"renewable_loop": "rice_ration_exchange",
		"main_truth_required": false,
		"source": {"scene_id": "SQ-weighhouse", "heading_line": 62, "play_line": 70, "resolution_line": 75, "dialogue_first": "SQ-weighhouse-001", "dialogue_last": "SQ-weighhouse-009", "dialogue_count": 9},
	},
	{
		"legacy_id": "shadow",
		"redesign_id": "SQ-shadow",
		"zone": "market",
		"legacy_pattern_replaced": "purge",
		"title_th": "ศาลาคณะลิเก",
		"narrative_role": "false_names_and_bribe_witness",
		"narrative_summary_th": "แยกการแสดงผีเล่นออกจากพยานจริงและคืนชื่อคนตายที่ถูกใช้เป็นเครื่องล้อ",
		"mechanic_key": "stage_light_false_names",
		"primary_npcs": [{"id": "phet", "name_th": "พี่เพชร", "role": "quest_giver_troupe_leader"}],
		"evidence_outcomes": [{"id": "SQEV_LIKAY_BRIBE_TRAIL", "kind": "witness_thread", "required_for_completion": true, "supports_facts": ["DET_COVERUP"], "summary_th": "เหรียญของบริษัทเสี่ยเดช รูปคนตาย และบัญชีคณะเชื่อมการแสดงปลอมกับเส้นทางติดสินบน"}],
		"care_outcomes": [{"id": "SQCARE_STAGE_NAMES_RETURNED", "kind": "spirit_naming", "required_for_completion": true, "epilogue_tag": "stage_names_returned", "summary_th": "อ่านชื่อที่ถูกต้องและเก็บรูปไว้ให้ญาติมารับแทนการใช้ชื่อคนตายล้อเล่น"}],
		"relationship_effects": [{"npc_id": "phet", "effect": "respectful_correction"}],
		"world_rewards": ["stage_backdrop_cloth", "market_music_ambience"],
		"renewable_loop": "",
		"main_truth_required": false,
		"source": {"scene_id": "SQ-shadow", "heading_line": 77, "play_line": 86, "resolution_line": 91, "dialogue_first": "SQ-shadow-001", "dialogue_last": "SQ-shadow-008", "dialogue_count": 8},
	},
	{
		"legacy_id": "rainlab",
		"redesign_id": "SQ-rainlab",
		"zone": "school_temple",
		"legacy_pattern_replaced": "collect",
		"title_th": "กระท่อมวัดฝนของครูแย้ม",
		"narrative_role": "natural_disaster_doubt",
		"narrative_summary_th": "ใช้บันทึกฝนของครูแย้มท้าทายคำอธิบายว่าน้ำท่วมเป็นเพียงภัยธรรมชาติ",
		"mechanic_key": "rainfall_gate_timeline",
		"primary_npcs": [{"id": "yaem", "name_th": "ครูแย้ม", "role": "quest_giver_teacher"}],
		"evidence_outcomes": [{"id": "SQEV_RAIN_GATE_ERASED_ENTRY", "kind": "measurement_record", "required_for_completion": true, "supports_facts": [], "summary_th": "แผนภูมิฝน รอยระดับน้ำ และเวลาเปิดประตูน้ำเผยบันทึกที่ถูกลบออก"}],
		"care_outcomes": [{"id": "SQCARE_TEACHER_RECORDS_TRUTH", "kind": "witness_validation", "required_for_completion": true, "epilogue_tag": "teacher_writes_missing_entry", "summary_th": "ให้ครูแย้มเขียนสิ่งที่เคยเห็นอีกครั้งแทนการปล่อยความกลัวไว้ในบันทึก"}],
		"relationship_effects": [{"npc_id": "yaem", "effect": "truthful_record_encouraged"}],
		"world_rewards": ["weather_forecast_cues"],
		"renewable_loop": "",
		"main_truth_required": false,
		"source": {"scene_id": "SQ-rainlab", "heading_line": 96, "play_line": 103, "resolution_line": 107, "dialogue_first": "SQ-rainlab-001", "dialogue_last": "SQ-rainlab-007", "dialogue_count": 7},
	},
	{
		"legacy_id": "observatory",
		"redesign_id": "SQ-observatory",
		"zone": "school_temple",
		"legacy_pattern_replaced": "sequence",
		"title_th": "ห้องเก็บอุปกรณ์วิทยาศาสตร์",
		"narrative_role": "child_witness_to_kla",
		"narrative_summary_th": "เปิดความทรงจำของเด็กที่เคยเห็นกล้าช่วยคนแม้ตอนหนีตาย",
		"mechanic_key": "mirror_reveal_child_witness",
		"primary_npcs": [{"id": "school_student", "name_th": "เด็กนักเรียน", "role": "child_witness"}],
		"evidence_outcomes": [{"id": "SQEV_KLA_MIRROR_INK_NOTE", "kind": "handwriting_trace", "required_for_completion": true, "supports_facts": ["KLA_ALIVE"], "summary_th": "หมึกที่เปิดด้วยกระจกเป็นลายมือกล้าและยืนยันความทรงจำของเด็กที่เคยได้รับความช่วยเหลือ"}],
		"care_outcomes": [{"id": "SQCARE_CHILD_WITNESS_BELIEVED", "kind": "witness_validation", "required_for_completion": true, "epilogue_tag": "child_witness_believed", "summary_th": "รับฟังเด็กนักเรียนเป็นพยานโดยไม่บังคับให้เด็กเผชิญอันตรายหรือแบบนักสืบ"}],
		"relationship_effects": [{"npc_id": "school_student", "effect": "child_witness_protected"}],
		"world_rewards": ["reflector_upgrade"],
		"renewable_loop": "",
		"main_truth_required": false,
		"source": {"scene_id": "SQ-observatory", "heading_line": 109, "play_line": 117, "resolution_line": 121, "dialogue_first": "SQ-observatory-001", "dialogue_last": "SQ-observatory-007", "dialogue_count": 7},
	},
	{
		"legacy_id": "botany",
		"redesign_id": "SQ-botany",
		"zone": "school_temple",
		"legacy_pattern_replaced": "defend",
		"title_th": "สวนกล้วยหลังโรงเรียน",
		"narrative_role": "nonhostile_folklore_guardian",
		"narrative_summary_th": "สอนว่าความเชื่อเรื่องผีตานีไม่ควรกลายเป็นข้ออ้างทำลายต้นไม้หรือผู้พิทักษ์",
		"mechanic_key": "plant_care_false_ward",
		"primary_npcs": [{"id": "chuen", "name_th": "แม่ชื่น", "role": "quest_giver_elder"}],
		"evidence_outcomes": [{"id": "SQEV_BOTANY_FALSE_BINDING_THREAD", "kind": "ritual_trace", "required_for_completion": true, "supports_facts": [], "summary_th": "เส้นดำในสวนกล้วยเป็นของที่คนเอามาผูก ไม่ใช่สัญลักษณ์ที่แม่ชื่นหรือเด็กทำไว้"}],
		"care_outcomes": [{"id": "SQCARE_GROVE_PROTECTED", "kind": "plant_and_spirit_care", "required_for_completion": true, "epilogue_tag": "banana_grove_left_alive", "summary_th": "รักษาดินและใบกล้วย ถอนของผูกปลอมอย่างปลอดภัย และไม่ตีความผู้พิทักษ์เป็นศัตรู"}],
		"relationship_effects": [{"npc_id": "chuen", "effect": "trust_plus_one"}],
		"world_rewards": ["low_tier_herbs_renewable"],
		"renewable_loop": "elder_garden_help",
		"main_truth_required": false,
		"source": {"scene_id": "SQ-botany", "heading_line": 123, "play_line": 132, "resolution_line": 136, "dialogue_first": "SQ-botany-001", "dialogue_last": "SQ-botany-007", "dialogue_count": 7},
	},
	{
		"legacy_id": "typeset",
		"redesign_id": "SQ-typeset",
		"zone": "school_temple",
		"legacy_pattern_replaced": "collect",
		"title_th": "ห้องโรเนียวใบประกาศ",
		"narrative_role": "documented_erasure",
		"narrative_summary_th": "พิสูจน์ว่าบ้านท้ายคุ้งเคยอยู่ในประกาศอพยพก่อนถูกตัดชื่อออก",
		"mechanic_key": "stencil_overlay_erasure",
		"primary_npcs": [{"id": "yaem", "name_th": "ครูแย้ม", "role": "quest_giver_teacher"}],
		"evidence_outcomes": [{"id": "SQEV_TYPESET_REMOVED_NAME_STENCIL", "kind": "document_trace", "required_for_completion": true, "supports_facts": ["M_EVAC_NOT_COMPLETE", "S_HOUSES_EXIST"], "summary_th": "แบบโรเนียวและประกาศสองเวอร์ชันพิสูจน์ว่าชื่อบ้านท้ายคุ้งถูกตัดออกหลังพิมพ์ครั้งแรก"}],
		"care_outcomes": [{"id": "SQCARE_ERASED_NAMES_WITNESSED", "kind": "memory_witness", "required_for_completion": true, "epilogue_tag": "erased_notice_names_heard", "summary_th": "ฟังเสียงที่ตำแหน่งชื่อถูกลบและเก็บแบบพิมพ์ไว้เป็นหลักฐานแทนการทำลายความผิดของครู"}],
		"relationship_effects": [{"npc_id": "yaem", "effect": "trust_through_shared_truth"}],
		"world_rewards": ["corrected_notice_ui"],
		"renewable_loop": "",
		"main_truth_required": false,
		"source": {"scene_id": "SQ-typeset", "heading_line": 138, "play_line": 147, "resolution_line": 151, "dialogue_first": "SQ-typeset-001", "dialogue_last": "SQ-typeset-007", "dialogue_count": 7},
	},
	{
		"legacy_id": "masks",
		"redesign_id": "SQ-masks",
		"zone": "school_temple",
		"legacy_pattern_replaced": "purge",
		"title_th": "ห้องเก็บหัวโขนงานวัด",
		"narrative_role": "ritual_victim_disguises",
		"narrative_summary_th": "แยกของแสดงที่ยืมมาออกจากของปลอมทางพิธีและเสียงเด็กที่ถูกซ่อนในของเล่น",
		"mechanic_key": "mask_provenance_voice",
		"primary_npcs": [{"id": "caretaker", "name_th": "ผู้ดูแลศาลา", "role": "quest_giver_caretaker"}],
		"evidence_outcomes": [{"id": "SQEV_MASK_REPLICA_CHILD_RECORD", "kind": "object_provenance", "required_for_completion": true, "supports_facts": ["PHENG_BOUND_DEAD"], "summary_th": "หัวโขนที่ไม่มีชื่อคณะและเสียงอัดเผยบันทึกเด็กที่เกี่ยวข้องกับเหยื่อพิธี"}],
		"care_outcomes": [{"id": "SQCARE_BORROWED_MASKS_RETURNED", "kind": "object_return", "required_for_completion": true, "epilogue_tag": "borrowed_masks_returned", "summary_th": "คืนหัวโขนที่ยืมมาให้เจ้าของ แยกของปลอม และตอบเสียงเด็กโดยไม่ใช้ความรุนแรง"}],
		"relationship_effects": [{"npc_id": "caretaker", "effect": "caretaker_relieved"}],
		"world_rewards": ["protective_costume_cosmetic", "fair_scene_optional"],
		"renewable_loop": "",
		"main_truth_required": false,
		"source": {"scene_id": "SQ-masks", "heading_line": 153, "play_line": 162, "resolution_line": 166, "dialogue_first": "SQ-masks-001", "dialogue_last": "SQ-masks-006", "dialogue_count": 6},
	},
	{
		"legacy_id": "sluice",
		"redesign_id": "SQ-sluice",
		"zone": "pump",
		"legacy_pattern_replaced": "sequence",
		"title_th": "ประตูระบายน้ำเก่า",
		"narrative_role": "safe_infrastructure_consequence",
		"narrative_summary_th": "ทำให้งานช่างมีผลทางกายภาพและไม่ซ้ำความผิดที่เคยท่วมบ้านท้ายคุ้ง",
		"mechanic_key": "downstream_safe_gate_test",
		"primary_npcs": [{"id": "rit", "name_th": "ลุงฤทธิ์", "role": "quest_giver_gatekeeper"}],
		"evidence_outcomes": [{"id": "SQEV_SLUICE_DOWNSTREAM_ROUTE_CHECK", "kind": "safety_verification", "required_for_completion": true, "supports_facts": [], "summary_th": "แผนที่ปลายน้ำและการตรวจด้วยตายืนยันเส้นทางที่ทดสอบได้โดยไม่ท่วมบ้านท้ายคุ้งอีก"}],
		"care_outcomes": [{"id": "SQCARE_DOWNSTREAM_LIVES_CHECKED", "kind": "community_protection", "required_for_completion": true, "epilogue_tag": "downstream_lives_checked", "summary_th": "ตรวจคนปลายน้ำก่อนเปิดทดสอบและยอมช้ากว่าเพื่อไม่ทำร้ายชุมชนซ้ำ"}],
		"relationship_effects": [{"npc_id": "rit", "effect": "trust_through_safe_work"}],
		"world_rewards": ["verified_safe_shortcut", "pump_repair_material_jobs"],
		"renewable_loop": "pump_repair_community_jobs",
		"main_truth_required": false,
		"source": {"scene_id": "SQ-sluice", "heading_line": 171, "play_line": 178, "resolution_line": 182, "dialogue_first": "SQ-sluice-001", "dialogue_last": "SQ-sluice-007", "dialogue_count": 7},
	},
	{
		"legacy_id": "pots",
		"redesign_id": "SQ-pots",
		"zone": "pump",
		"legacy_pattern_replaced": "collect",
		"title_th": "ลานสานลอบ",
		"narrative_role": "human_tampering_and_water_spirit_care",
		"narrative_summary_th": "ซ่อมเครื่องมือหาปลาโดยแยกรอยคนทำลายออกจากคำเตือนของผีทางน้ำ",
		"mechanic_key": "trap_current_locket",
		"primary_npcs": [{"id": "kwan", "name_th": "ลุงขวัญ", "role": "quest_giver_fisherman"}],
		"evidence_outcomes": [{"id": "SQEV_TRAP_CUT_AND_BLACK_THREAD", "kind": "object_provenance", "required_for_completion": true, "supports_facts": [], "summary_th": "รอยมีดและด้ายดำบนลอบแสดงว่าคนแก้แหล่งหาปลาและผูกของแปลกเข้ากับทางน้ำ"}],
		"care_outcomes": [{"id": "SQCARE_LOCKET_RETURNED_TO_WATER_SPIRIT", "kind": "object_return", "required_for_completion": true, "epilogue_tag": "river_light_benign", "summary_th": "คืนล็อกเก็ตที่ไม่ใช่ของผู้เล่นเพื่อให้แสงผีในแม่น้ำเปลี่ยนเป็นสัญญาณที่ไม่เป็นศัตรู"}],
		"relationship_effects": [{"npc_id": "kwan", "effect": "trust_plus_one"}],
		"world_rewards": ["fish_trade_timed", "lure_materials"],
		"renewable_loop": "fishing_work_exchange",
		"main_truth_required": false,
		"source": {"scene_id": "SQ-pots", "heading_line": 184, "play_line": 192, "resolution_line": 195, "dialogue_first": "SQ-pots-001", "dialogue_last": "SQ-pots-006", "dialogue_count": 6},
	},
	{
		"legacy_id": "paddy",
		"redesign_id": "SQ-paddy",
		"zone": "pump",
		"legacy_pattern_replaced": "defend",
		"title_th": "ยุ้งพันธุ์ข้าว",
		"narrative_role": "survivor_continuity",
		"narrative_summary_th": "รักษาอาหารอนาคตของหมู่บ้านและเห็นแม่คำแก้วเป็นคนที่ดูแลคนอยู่ต่อ",
		"mechanic_key": "moisture_seedbank_note",
		"primary_npcs": [{"id": "pranom", "name_th": "ยายประนอม", "role": "quest_giver_seed_keeper"}],
		"evidence_outcomes": [{"id": "SQEV_SEED_SACK_OWNER_NOTE", "kind": "document_trace", "required_for_completion": true, "supports_facts": [], "summary_th": "โน้ตข้างกระสอบแสดงว่าแม่คำแก้วฝากพันธุ์ข้าวไว้ให้ฤดูหน้าและคิดถึงคนที่อยู่ต่อ"}],
		"care_outcomes": [{"id": "SQCARE_KHAMKAEW_SEED_TRUST_HONORED", "kind": "family_memory_care", "required_for_completion": true, "epilogue_tag": "khamkaew_seed_trust_honored", "summary_th": "เก็บพันธุ์ข้าวตามเจตนาของแม่คำแก้วโดยไม่ลดเธอให้เป็นเพียงศพในคดี"}],
		"relationship_effects": [{"npc_id": "pranom", "effect": "trust_plus_one"}],
		"world_rewards": ["food_farming_loop_timed"],
		"renewable_loop": "seed_bank_farming",
		"main_truth_required": false,
		"source": {"scene_id": "SQ-paddy", "heading_line": 197, "play_line": 205, "resolution_line": 209, "dialogue_first": "SQ-paddy-001", "dialogue_last": "SQ-paddy-007", "dialogue_count": 7},
	},
	{
		"legacy_id": "mill",
		"redesign_id": "SQ-mill",
		"zone": "pump",
		"legacy_pattern_replaced": "sequence",
		"title_th": "โรงสีสมหวัง",
		"narrative_role": "human_whistleblower",
		"narrative_summary_th": "ค้นว่าผีในเสียงเครื่องคือคนเป็นแอบฟังสินบนและต้องการความปลอดภัย",
		"mechanic_key": "machine_noise_witness_rescue",
		"primary_npcs": [{"id": "mill_owner", "name_th": "เจ้าของโรงสี", "role": "quest_giver_owner"}, {"id": "mill_worker", "name_th": "คนงาน", "role": "hidden_witness"}],
		"evidence_outcomes": [{"id": "SQEV_MILL_BRIBE_PAYMENT_LEDGER", "kind": "finance_record", "required_for_completion": true, "supports_facts": ["DET_COVERUP"], "summary_th": "ใบจ่ายเงินใต้โรงสีเชื่อมคนของเสี่ยเดชกับการปิดปากพยาน"}],
		"care_outcomes": [{"id": "SQCARE_MILL_WORKER_PROTECTED", "kind": "witness_protection", "required_for_completion": true, "epilogue_tag": "mill_worker_protected", "summary_th": "เอาน้ำให้คนงานและพาหลบคนไล่ตามด้วยการซ่อนตัวแทนการฆ่า"}],
		"relationship_effects": [{"npc_id": "mill_owner", "effect": "mill_reopened_to_party"}, {"npc_id": "mill_worker", "effect": "witness_trusts_party"}],
		"world_rewards": ["grain_food_restock"],
		"renewable_loop": "grain_milling_work",
		"main_truth_required": false,
		"source": {"scene_id": "SQ-mill", "heading_line": 211, "play_line": 219, "resolution_line": 223, "dialogue_first": "SQ-mill-001", "dialogue_last": "SQ-mill-007", "dialogue_count": 7},
	},
	{
		"legacy_id": "boatyard",
		"redesign_id": "SQ-boatyard",
		"zone": "pump",
		"legacy_pattern_replaced": "purge",
		"title_th": "อู่เรือลุงขวัญ",
		"narrative_role": "vehicle_trust_and_no_abandonment",
		"narrative_summary_th": "ทำให้เรือเป็นเครื่องมือรับผิดชอบต่อผู้โดยสาร ไม่ใช่รางวัลเชิงกลเท่านั้น",
		"mechanic_key": "boat_hull_passenger_check",
		"primary_npcs": [{"id": "kwan", "name_th": "ลุงขวัญ", "role": "quest_giver_boatwright"}],
		"evidence_outcomes": [{"id": "SQEV_BOAT_LOST_NAMEPLATE", "kind": "object_provenance", "required_for_completion": true, "supports_facts": [], "summary_th": "ป้ายชื่อที่หล่นผูกวิญญาณข้ามคลองกับเส้นทางเรือและคนที่เคยถูกทิ้งไว้"}],
		"care_outcomes": [{"id": "SQCARE_NO_PASSENGER_LEFT_BEHIND", "kind": "community_protection", "required_for_completion": true, "epilogue_tag": "no_passenger_left_behind", "summary_th": "นับผู้โดยสารครบสี่คนก่อนออกเรือและรักษาสัญญาว่าจะไม่ทิ้งใครไว้อีกฝั่ง"}],
		"relationship_effects": [{"npc_id": "kwan", "effect": "boat_use_entrusted"}],
		"world_rewards": ["boat_upgrade", "safe_dock_unlock", "engine_fuel_trade"],
		"renewable_loop": "boat_fuel_work",
		"main_truth_required": false,
		"source": {"scene_id": "SQ-boatyard", "heading_line": 225, "play_line": 234, "resolution_line": 237, "dialogue_first": "SQ-boatyard-001", "dialogue_last": "SQ-boatyard-007", "dialogue_count": 7},
	},
	{
		"legacy_id": "kites",
		"redesign_id": "SQ-kites",
		"zone": "river_tower",
		"legacy_pattern_replaced": "collect",
		"title_th": "ลานว่าวหลังวัด",
		"narrative_role": "child_object_and_repeater_conspiracy",
		"narrative_summary_th": "ใช้ของเล่นเด็กเปิดเครือข่ายวิทยุของคนเป็นโดยไม่ยึดว่าวของเด็กเป็นของหลักฐานถาวร",
		"mechanic_key": "kite_tension_repeater_trace",
		"primary_npcs": [{"id": "ot", "name_th": "เด็กชายโอ๊ต", "role": "child_owner"}],
		"evidence_outcomes": [{"id": "SQEV_KITE_HIDDEN_REPEATER_CABLE", "kind": "machine_trace", "required_for_completion": true, "supports_facts": ["SEK_MANIPULATED"], "summary_th": "สายและตัวทวนกำลังต่ำที่ซ่อนอยู่อธิบายเสียงไกด์ที่ดังผิดทิศ"}],
		"care_outcomes": [{"id": "SQCARE_CHILD_KITE_RESTORED", "kind": "object_return", "required_for_completion": true, "epilogue_tag": "ot_kite_restored", "summary_th": "เอาว่าวของโอ๊ตลงมาคืนแทนการทิ้งไว้บนต้นไม้เพราะใช้เป็นหลักฐาน"}],
		"relationship_effects": [{"npc_id": "ot", "effect": "child_trust_plus_one"}],
		"world_rewards": ["boat_wind_cues", "guide_repeater_source_known"],
		"renewable_loop": "",
		"main_truth_required": false,
		"source": {"scene_id": "SQ-kites", "heading_line": 242, "play_line": 250, "resolution_line": 255, "dialogue_first": "SQ-kites-001", "dialogue_last": "SQ-kites-008", "dialogue_count": 8},
	},
	{
		"legacy_id": "battery",
		"redesign_id": "SQ-battery",
		"zone": "river_tower",
		"legacy_pattern_replaced": "sequence",
		"title_th": "ห้องเก็บแบตเตอรี่หอ",
		"narrative_role": "shared_power_theft",
		"narrative_summary_th": "ทรัพยากรไฟที่จำกัดของหอถูกคนเป็นใช้เลี้ยงเครื่องส่งหลอก",
		"mechanic_key": "power_load_transmitter_audit",
		"primary_npcs": [{"id": "fon", "name_th": "ฝน", "role": "tower_operator"}],
		"evidence_outcomes": [{"id": "SQEV_STOLEN_BATTERY_POWER_ROUTE", "kind": "machine_trace", "required_for_completion": true, "supports_facts": ["SEK_MANIPULATED"], "summary_th": "โหลดไฟและเส้นสายที่ไม่ได้รับอนุญาตพิสูจน์ว่าแบตเตอรี่หอถูกใช้เลี้ยงเครื่องส่งของไกด์"}],
		"care_outcomes": [{"id": "SQCARE_SHARED_TOWER_POWER_PRESERVED", "kind": "community_resource_care", "required_for_completion": true, "epilogue_tag": "tower_power_preserved", "summary_th": "ตัดวงจรเท่าที่จำเป็นโดยไม่ริบไฟที่หอและชาวบ้านยังต้องใช้"}],
		"relationship_effects": [{"npc_id": "fon", "effect": "tower_access_trust"}],
		"world_rewards": ["longer_tower_uptime", "radio_recording_capacity"],
		"renewable_loop": "",
		"main_truth_required": false,
		"source": {"scene_id": "SQ-battery", "heading_line": 257, "play_line": 264, "resolution_line": 268, "dialogue_first": "SQ-battery-001", "dialogue_last": "SQ-battery-007", "dialogue_count": 7},
	},
	{
		"legacy_id": "gong",
		"redesign_id": "SQ-gong",
		"zone": "river_tower",
		"legacy_pattern_replaced": "defend",
		"title_th": "ศาลาระฆังวัดเก่า",
		"narrative_role": "living_rescue_before_ghost_story",
		"narrative_summary_th": "บังคับให้ผู้เล่นแยกคนเจ็บจริงออกจากเสียงผีและช่วยคนเป็นก่อนเสมอ",
		"mechanic_key": "bell_timing_live_rescue",
		"primary_npcs": [{"id": "chuen", "name_th": "แม่ชื่น", "role": "quest_giver_elder"}, {"id": "trapped_villager", "name_th": "ชาวบ้าน", "role": "rescued_villager"}],
		"evidence_outcomes": [{"id": "SQEV_GONG_BELL_TIMING_MISMATCH", "kind": "acoustic_comparison", "required_for_completion": true, "supports_facts": [], "summary_th": "การเทียบระฆังกับเทปแยกจังหวะคนจริงออกจากเสียงผีที่เล่นซ้ำ"}],
		"care_outcomes": [{"id": "SQCARE_TRAPPED_VILLAGER_RESCUED_FIRST", "kind": "rescue", "required_for_completion": true, "epilogue_tag": "trapped_villager_rescued_first", "summary_th": "ค้นหาและพาชาวบ้านที่ติดอยู่ลงก่อนค่อยฟังเรื่องของวิญญาณ"}],
		"relationship_effects": [{"npc_id": "chuen", "effect": "elder_trust_plus_one"}, {"npc_id": "trapped_villager", "effect": "villager_rescued"}],
		"world_rewards": ["bell_timing_knowledge", "safehouse_blessing_dialogue"],
		"renewable_loop": "",
		"main_truth_required": false,
		"source": {"scene_id": "SQ-gong", "heading_line": 270, "play_line": 279, "resolution_line": 282, "dialogue_first": "SQ-gong-001", "dialogue_last": "SQ-gong-007", "dialogue_count": 7},
	},
	{
		"legacy_id": "relay",
		"redesign_id": "SQ-relay",
		"zone": "river_tower",
		"legacy_pattern_replaced": "collect",
		"title_th": "โรงเก็บสายช่างหอ",
		"narrative_role": "human_lookout_manipulation",
		"narrative_summary_th": "ตามเครือข่ายสายที่ทำให้เสกรู้เส้นทางทีมโดยไม่ต้องอยู่ในหอ",
		"mechanic_key": "cable_route_callsign_trace",
		"primary_npcs": [{"id": "fon", "name_th": "ฝน", "role": "tower_operator"}, {"id": "line_lookout", "name_th": "คนเฝ้าสาย", "role": "human_lookout"}],
		"evidence_outcomes": [{"id": "SQEV_RELAY_REUSED_SEK_CALLSIGN", "kind": "machine_trace", "required_for_completion": true, "supports_facts": ["SEK_MANIPULATED"], "summary_th": "รหัสเรียกของเสกถูกใช้ซ้ำหลังเหตุการณ์และเสียงแทรกเผยเครือข่ายคนเฝ้าสาย"}],
		"care_outcomes": [{"id": "SQCARE_LOOKOUT_CONFRONTED_ALIVE", "kind": "nonlethal_confrontation", "required_for_completion": true, "epilogue_tag": "lookout_confronted_alive", "summary_th": "กดดันคนเฝ้าสายให้บอกผู้จ่ายเงินโดยไม่ฆ่าหรือทำให้เขาเป็นแพะ"}],
		"relationship_effects": [{"npc_id": "fon", "effect": "radio_map_shared"}, {"npc_id": "line_lookout", "effect": "lookout_cooperates_if_alive"}],
		"world_rewards": ["isolated_repeater", "optional_ammo_material_supply"],
		"renewable_loop": "",
		"main_truth_required": false,
		"source": {"scene_id": "SQ-relay", "heading_line": 284, "play_line": 293, "resolution_line": 296, "dialogue_first": "SQ-relay-001", "dialogue_last": "SQ-relay-007", "dialogue_count": 7},
	},
	{
		"legacy_id": "antenna",
		"redesign_id": "SQ-antenna",
		"zone": "river_tower",
		"legacy_pattern_replaced": "purge",
		"title_th": "เสารับวิทยุหลังหอ",
		"narrative_role": "grief_bait_independent_verification",
		"narrative_summary_th": "ท้าทายการเชื่อเสียงกล้าจากวิทยุและให้ต้นตรวจต้นทางก่อนเสมอ",
		"mechanic_key": "radio_source_triangulation",
		"primary_npcs": [{"id": "fon", "name_th": "ฝน", "role": "tower_operator"}],
		"evidence_outcomes": [{"id": "SQEV_ANTENNA_FAKE_KLA_TAPE", "kind": "tape_trace", "required_for_completion": true, "supports_facts": ["R_EDITED_KLA_TAPE", "SEK_MANIPULATED"], "summary_th": "ม้วนเทปเล็กในกล่องส่งตรงกับเสียงกล้าปลอมและพิสูจน์ว่าไกด์ไม่น่าเชื่อถือ"}],
		"care_outcomes": [{"id": "SQCARE_TON_GRIEF_NOT_EXPLOITED", "kind": "party_care", "required_for_completion": true, "epilogue_tag": "ton_verifies_before_following_voice", "summary_th": "ช่วยให้ต้นตรวจหลักฐานก่อนวิ่งตามเสียงน้องชายแทนการปล่อยให้ความโศกถูกใช้"}],
		"relationship_effects": [{"npc_id": "fon", "effect": "independent_radio_crosscheck"}],
		"world_rewards": ["rare_upgrade_blueprint"],
		"renewable_loop": "",
		"main_truth_required": false,
		"source": {"scene_id": "SQ-antenna", "heading_line": 298, "play_line": 305, "resolution_line": 310, "dialogue_first": "SQ-antenna-001", "dialogue_last": "SQ-antenna-006", "dialogue_count": 6},
	},
]

static func schema_version() -> int:
	return SCHEMA_VERSION

static func canon_summary() -> Dictionary:
	return {
		"schema_version": SCHEMA_VERSION,
		"quest_count": QUEST_COUNT,
		"locale_master": LOCALE_MASTER,
		"authority_file": AUTHORITY_FILE,
		"scene_manifest_file": SCENE_MANIFEST_FILE,
		"dialogue_index_file": DIALOGUE_INDEX_FILE,
		"integration_claim": "data_module_only",
		"main_truth_required": false,
	}

static func global_rules() -> Dictionary:
	return GLOBAL_RULES.duplicate(true)

static func zone_definitions() -> Dictionary:
	return ZONE_DEFINITIONS.duplicate(true)

static func legacy_site_ids() -> Array:
	return LEGACY_SITE_ID_ORDER.duplicate()

static func mechanic_definitions() -> Dictionary:
	return MECHANIC_DEFINITIONS.duplicate(true)

static func side_quests() -> Array:
	var out: Array = []
	for quest: Dictionary in SIDE_QUESTS:
		out.append(quest.duplicate(true))
	return out

static func side_quest_records() -> Dictionary:
	var out := {}
	for quest: Dictionary in SIDE_QUESTS:
		out[String(quest.get("legacy_id", ""))] = quest.duplicate(true)
	return out

static func side_quest_by_legacy_id(legacy_id: String) -> Dictionary:
	return side_quest_records().get(legacy_id, {}).duplicate(true)

static func side_quest_by_redesign_id(redesign_id: String) -> Dictionary:
	for quest: Dictionary in SIDE_QUESTS:
		if String(quest.get("redesign_id", "")) == redesign_id:
			return quest.duplicate(true)
	return {}

static func mechanic_for_legacy_id(legacy_id: String) -> Dictionary:
	var quest := side_quest_by_legacy_id(legacy_id)
	var key := String(quest.get("mechanic_key", ""))
	return MECHANIC_DEFINITIONS.get(key, {}).duplicate(true)

static func legacy_wing_for_legacy_id(legacy_id: String) -> String:
	var quest := side_quest_by_legacy_id(legacy_id)
	var zone := String(quest.get("zone", ""))
	return String(ZONE_DEFINITIONS.get(zone, {}).get("legacy_wing", ""))

static func source_reference_for_legacy_id(legacy_id: String) -> Dictionary:
	return side_quest_by_legacy_id(legacy_id).get("source", {}).duplicate(true)

static func _unique_strings(value: Variant) -> Array:
	var out: Array = []
	if not (value is Array):
		return out
	for item: Variant in value:
		if typeof(item) in [TYPE_STRING, TYPE_STRING_NAME]:
			var text := String(item)
			if not text.is_empty() and not out.has(text):
				out.append(text)
	return out

static func _join_strings(values: Array, separator: String) -> String:
	var out := ""
	for i in range(values.size()):
		if i > 0:
			out += separator
		out += String(values[i])
	return out

static func _is_machine_id(text: String) -> bool:
	if text.is_empty():
		return false
	for i in range(text.length()):
		var code := text.unicode_at(i)
		var valid := code >= 97 and code <= 122
		valid = valid or (code >= 48 and code <= 57)
		valid = valid or code == 95
		if not valid:
			return false
	return text.unicode_at(0) >= 97 and text.unicode_at(0) <= 122

static func _dialogue_tail_number(dialogue_id: String, redesign_id: String) -> int:
	var prefix := redesign_id + "-"
	if not dialogue_id.begins_with(prefix):
		return -1
	var tail := dialogue_id.substr(prefix.length())
	if not tail.is_valid_int():
		return -1
	return int(tail)

static func _shared_string_count(a: Array, b: Array) -> int:
	var count := 0
	for item: Variant in a:
		if b.has(item):
			count += 1
	return count

static func _validate_outcome(raw: Variant, quest_id: String, category: String, errors: Array, seen_outcome_ids: Dictionary) -> void:
	if not (raw is Dictionary):
		errors.append(quest_id + " has non-dictionary " + category + " outcome")
		return
	var outcome: Dictionary = raw
	var outcome_id := String(outcome.get("id", ""))
	var prefix := "SQEV_" if category == "evidence" else "SQCARE_"
	if outcome_id.is_empty() or not outcome_id.begins_with(prefix):
		errors.append(quest_id + " has bad " + category + " outcome id " + outcome_id)
	if seen_outcome_ids.has(outcome_id):
		errors.append("duplicate outcome id " + outcome_id)
	seen_outcome_ids[outcome_id] = true
	for key: String in ["id", "kind", "required_for_completion", "summary_th"]:
		if not outcome.has(key):
			errors.append(outcome_id + " missing key " + key)
	if not _is_machine_id(String(outcome.get("kind", ""))):
		errors.append(outcome_id + " has non-machine kind")
	if typeof(outcome.get("required_for_completion", null)) != TYPE_BOOL:
		errors.append(outcome_id + " required_for_completion must be bool")
	if String(outcome.get("summary_th", "")).is_empty():
		errors.append(outcome_id + " missing Thai summary")
	if category == "evidence":
		if not outcome.has("supports_facts") or not (outcome.get("supports_facts") is Array):
			errors.append(outcome_id + " missing supports_facts array")
		elif outcome.get("supports_facts") != _unique_strings(outcome.get("supports_facts")):
			errors.append(outcome_id + " has duplicate or non-string supports_facts")
	else:
		if String(outcome.get("epilogue_tag", "")).is_empty():
			errors.append(outcome_id + " missing epilogue tag")

static func validate_mechanic_differentiation() -> Array:
	var errors: Array = []
	var used_keys := {}
	var signatures := {}
	var verb_signatures := {}
	var channels := {}
	var entries: Array = []
	for quest: Dictionary in SIDE_QUESTS:
		var legacy_id := String(quest.get("legacy_id", ""))
		var key := String(quest.get("mechanic_key", ""))
		if key.is_empty():
			errors.append(legacy_id + " missing mechanic key")
			continue
		if GENERIC_LEGACY_PATTERNS.has(key):
			errors.append(legacy_id + " uses generic legacy mechanic key " + key)
		if used_keys.has(key):
			errors.append("mechanic key shared by multiple quests: " + key)
		used_keys[key] = true
		if not MECHANIC_DEFINITIONS.has(key):
			errors.append(legacy_id + " references missing mechanic " + key)
			continue
		var mechanic: Dictionary = MECHANIC_DEFINITIONS[key]
		if String(mechanic.get("id", "")) != key:
			errors.append(key + " mechanic id mismatch")
		for field: String in ["design_label", "sensory_channel", "object_focus", "pressure", "failure_behavior", "anti_pattern", "twist_th"]:
			if String(mechanic.get(field, "")).is_empty():
				errors.append(key + " missing nonempty " + field)
		if not bool(mechanic.get("noncombat_resolution", false)):
			errors.append(key + " core resolution is not marked noncombat")
		var verbs := _unique_strings(mechanic.get("player_verbs", []))
		if verbs.size() < 3:
			errors.append(key + " needs at least three distinct player verbs")
		if verbs != mechanic.get("player_verbs", []):
			errors.append(key + " player verbs contain duplicates or non-strings")
		for verb: Variant in verbs:
			if not _is_machine_id(String(verb)):
				errors.append(key + " has non-machine player verb " + String(verb))
		verbs.sort()
		var channel := String(mechanic.get("sensory_channel", ""))
		channels[channel] = int(channels.get(channel, 0)) + 1
		var signature := _join_strings([channel, String(mechanic.get("object_focus", "")), String(mechanic.get("pressure", "")), String(mechanic.get("failure_behavior", ""))], "|")
		if signatures.has(signature):
			errors.append("duplicate mechanic pressure signature: " + signature)
		signatures[signature] = key
		var verb_signature := _join_strings(verbs, ",")
		if verb_signatures.has(verb_signature):
			errors.append("duplicate mechanic verb set: " + verb_signature)
		verb_signatures[verb_signature] = key
		entries.append({"key": key, "verbs": verbs})
	for key: String in MECHANIC_DEFINITIONS:
		if not used_keys.has(key):
			errors.append("unreferenced mechanic definition " + key)
	if channels.size() < 12:
		errors.append("mechanics use too few sensory channels: " + str(channels.size()))
	for i in range(entries.size()):
		for j in range(i + 1, entries.size()):
			var overlap := _shared_string_count(entries[i].get("verbs", []), entries[j].get("verbs", []))
			if overlap > 2:
				errors.append("mechanics " + String(entries[i].get("key", "")) + " and " + String(entries[j].get("key", "")) + " share " + str(overlap) + " verbs")
	return errors

static func validate_schema() -> Array:
	var errors: Array = []
	if LEGACY_SITE_ID_ORDER.size() != QUEST_COUNT:
		errors.append("legacy id order does not contain exactly twenty ids")
	if SIDE_QUESTS.size() != QUEST_COUNT:
		errors.append("side quest registry does not contain exactly twenty quests")
	if bool(GLOBAL_RULES.get("main_truth_required", true)):
		errors.append("side quests must stay optional for main truth")
	if String(GLOBAL_RULES.get("locale_master", "")) != LOCALE_MASTER:
		errors.append("global locale master mismatch")
	var seen_legacy := {}
	var seen_redesign := {}
	var outcome_ids := {}
	var zone_counts := {}
	for i in range(SIDE_QUESTS.size()):
		var quest: Dictionary = SIDE_QUESTS[i]
		var legacy_id := String(quest.get("legacy_id", ""))
		if i < LEGACY_SITE_ID_ORDER.size() and legacy_id != LEGACY_SITE_ID_ORDER[i]:
			errors.append("quest order mismatch at " + str(i) + ": " + legacy_id)
		for key: String in ["legacy_id", "redesign_id", "zone", "legacy_pattern_replaced", "title_th", "narrative_role", "narrative_summary_th", "mechanic_key", "primary_npcs", "evidence_outcomes", "care_outcomes", "relationship_effects", "world_rewards", "renewable_loop", "main_truth_required", "source"]:
			if not quest.has(key):
				errors.append(legacy_id + " missing key " + key)
		if legacy_id.is_empty():
			errors.append("quest with empty legacy id")
			continue
		if seen_legacy.has(legacy_id):
			errors.append("duplicate legacy id " + legacy_id)
		seen_legacy[legacy_id] = true
		var redesign_id := String(quest.get("redesign_id", ""))
		if redesign_id != "SQ-" + legacy_id:
			errors.append(legacy_id + " has bad redesign id " + redesign_id)
		if seen_redesign.has(redesign_id):
			errors.append("duplicate redesign id " + redesign_id)
		seen_redesign[redesign_id] = true
		var zone := String(quest.get("zone", ""))
		if not ZONE_DEFINITIONS.has(zone):
			errors.append(legacy_id + " has unknown zone " + zone)
		else:
			zone_counts[zone] = int(zone_counts.get(zone, 0)) + 1
		if not GENERIC_LEGACY_PATTERNS.has(String(quest.get("legacy_pattern_replaced", ""))):
			errors.append(legacy_id + " has unknown replaced legacy pattern")
		for key: String in ["title_th", "narrative_role", "narrative_summary_th"]:
			if String(quest.get(key, "")).is_empty():
				errors.append(legacy_id + " missing nonempty " + key)
		if not _is_machine_id(String(quest.get("narrative_role", ""))):
			errors.append(legacy_id + " narrative role must be a machine id")
		if typeof(quest.get("main_truth_required", null)) != TYPE_BOOL or bool(quest.get("main_truth_required", true)):
			errors.append(legacy_id + " must explicitly remain optional for main truth")
		var npcs: Array = quest.get("primary_npcs", [])
		if npcs.is_empty():
			errors.append(legacy_id + " has no primary NPC")
		var npc_ids: Array = []
		for npc_raw: Variant in npcs:
			if not (npc_raw is Dictionary):
				errors.append(legacy_id + " has non-dictionary NPC")
				continue
			var npc: Dictionary = npc_raw
			var npc_id := String(npc.get("id", ""))
			if not _is_machine_id(npc_id):
				errors.append(legacy_id + " has bad NPC id " + npc_id)
			if npc_ids.has(npc_id):
				errors.append(legacy_id + " duplicates NPC " + npc_id)
			npc_ids.append(npc_id)
			for npc_key: String in ["id", "name_th", "role"]:
				if not npc.has(npc_key) or String(npc.get(npc_key, "")).is_empty():
					errors.append(legacy_id + " NPC missing nonempty " + npc_key)
		for effect_raw: Variant in quest.get("relationship_effects", []):
			if not (effect_raw is Dictionary):
				errors.append(legacy_id + " has non-dictionary relationship effect")
				continue
			var effect: Dictionary = effect_raw
			if not npc_ids.has(String(effect.get("npc_id", ""))):
				errors.append(legacy_id + " relationship effect references non-primary NPC")
			if String(effect.get("effect", "")).is_empty():
				errors.append(legacy_id + " relationship effect missing effect")
		var evidence_outcomes: Array = quest.get("evidence_outcomes", [])
		var care_outcomes: Array = quest.get("care_outcomes", [])
		if evidence_outcomes.is_empty():
			errors.append(legacy_id + " has no evidence outcome")
		if care_outcomes.is_empty():
			errors.append(legacy_id + " has no care outcome")
		var has_required_outcome := false
		for outcome: Variant in evidence_outcomes:
			_validate_outcome(outcome, legacy_id, "evidence", errors, outcome_ids)
			if outcome is Dictionary and bool(outcome.get("required_for_completion", false)):
				has_required_outcome = true
		for outcome: Variant in care_outcomes:
			_validate_outcome(outcome, legacy_id, "care", errors, outcome_ids)
			if outcome is Dictionary and bool(outcome.get("required_for_completion", false)):
				has_required_outcome = true
		if not has_required_outcome:
			errors.append(legacy_id + " has no required evidence or care outcome")
		var rewards := _unique_strings(quest.get("world_rewards", []))
		if rewards.is_empty():
			errors.append(legacy_id + " has no world reward")
		for reward: Variant in rewards:
			if not _is_machine_id(String(reward)):
				errors.append(legacy_id + " has non-machine world reward " + String(reward))
		var renewable_loop := String(quest.get("renewable_loop", ""))
		if not renewable_loop.is_empty() and not _is_machine_id(renewable_loop):
			errors.append(legacy_id + " has non-machine renewable loop")
		var source: Dictionary = quest.get("source", {})
		for source_key: String in ["scene_id", "heading_line", "play_line", "resolution_line", "dialogue_first", "dialogue_last", "dialogue_count"]:
			if not source.has(source_key):
				errors.append(legacy_id + " source missing " + source_key)
		if String(source.get("scene_id", "")) != redesign_id:
			errors.append(legacy_id + " source scene id mismatch")
		var heading := int(source.get("heading_line", 0))
		var play := int(source.get("play_line", 0))
		var resolution := int(source.get("resolution_line", 0))
		if heading <= 0 or play <= heading or resolution <= play:
			errors.append(legacy_id + " source lines are not ordered")
		var dialogue_first := String(source.get("dialogue_first", ""))
		var dialogue_last := String(source.get("dialogue_last", ""))
		var first_index := _dialogue_tail_number(dialogue_first, redesign_id)
		var last_index := _dialogue_tail_number(dialogue_last, redesign_id)
		var dialogue_count := int(source.get("dialogue_count", 0))
		if first_index != 1 or last_index != dialogue_count or dialogue_count <= 0:
			errors.append(legacy_id + " dialogue reference range is inconsistent")
	for legacy_id: String in LEGACY_SITE_ID_ORDER:
		if not seen_legacy.has(legacy_id):
			errors.append("missing legacy id " + legacy_id)
	for zone: String in ZONE_ORDER:
		if int(zone_counts.get(zone, 0)) != 5:
			errors.append("zone does not contain exactly five quests: " + zone)
	errors.append_array(validate_mechanic_differentiation())
	return errors
