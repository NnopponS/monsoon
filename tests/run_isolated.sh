#!/bin/bash
# Milestone A: run a Godot test with an isolated throwaway user profile.
# The real player profile under XDG_DATA_HOME/godot is never mounted into the
# test, so saves and options in tests cannot delete or corrupt progress.
# Usage: tests/run_isolated.sh tests/chapter_flow.gd [extra godot args...]
set -eu
REPO_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
GODOT="${GODOT:-$HOME/godot472/Godot_v4.7.2-stable_linux.x86_64}"
TEST="$1"; shift || true
PROFILE_ROOT="$(mktemp -d /tmp/monsoon_isolated_profile.XXXXXX)"
cleanup() { rm -rf "$PROFILE_ROOT"; }
trap cleanup EXIT
export XDG_DATA_HOME="$PROFILE_ROOT/xdg"
export MONSOON_TEST_ISOLATED=1
mkdir -p "$XDG_DATA_HOME"
timeout "${TEST_TIMEOUT:-240}" "$GODOT" --headless --script "$TEST" --path "$REPO_ROOT" "$@"
