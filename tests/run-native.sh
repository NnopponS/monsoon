#!/usr/bin/env bash
# Godot can log a GDScript compile error and still exit zero. Fail on it explicitly.
set -euo pipefail
engine="${GODOT_BIN:-godot}"
evidence="${NATIVE_LOG_DIR:-build/evidence/native}"
mkdir -p "$evidence"
checked() {
  local name="$1"
  shift
  "$engine" "$@" 2>&1 | tee "$evidence/$name.log"
  if grep -Eq '^SCRIPT ERROR:|^ERROR:' "$evidence/$name.log"; then
    printf 'Godot error detected during %s.\n' "$name" >&2
    return 1
  fi
}
checked import --headless --editor --import --path .
for name in test properties expedition integration routes field_sites equipment roles_story class_profiles narrative_blackbox echo_finale tactical_combat hud_smoke field_audio echo_skeleton merchant_rig mali_receipt mali_stage coop_avatar_rig recorder_hands tool_viewmodels salvage_game salvage_gestures score_rules interiors village_npcs monsoon_verge sentinel_counter title_checkpoint_ux pause_help_layout mali_touch_layout monsoon_mobile_ux monsoon_narrative_progress campaign_pump_regression cinematic_focus cinematic_actors presentation_view coop_interiors receiver_checkpoint guest_salvage coop_salvage_lifecycle \
  field_loadout scene_presentation grip_detail relief_pier field_ambush hybrid_memory motion_comic pier_print_ui pump_gallery pump_threshold_walk school_grounds monsoon_meadow floodworks field_guide field_atlas atlas_investigation market_deduction interaction_focus landing_services gear_wheel building_parcels market_ledger market_documents market_runoff mali_stall_set quest_repairs map_metrics graphics_settings graphics_integration party_bots party_integration jumpscare redesign_story redesign_story_integration; do
  checked "$name" --headless --path . --fixed-fps 60 --script "res://tests/$name.gd"
done
# PCM capture uses real elapsed mixer time, even with the Dummy driver.
for name in listening_mix encounter_audio combat_audio; do
  checked "$name" --headless --audio-driver Dummy --path . --script "res://tests/$name.gd"
done
