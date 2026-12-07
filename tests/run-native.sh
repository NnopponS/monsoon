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
for name in test properties expedition integration routes field_sites equipment roles_story class_profiles narrative_blackbox echo_finale hud_smoke field_audio echo_skeleton merchant_rig coop_avatar_rig recorder_hands salvage_game salvage_gestures score_rules; do
  checked "$name" --headless --path . --fixed-fps 60 --script "res://tests/$name.gd"
done
