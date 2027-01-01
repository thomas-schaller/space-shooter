#!/usr/bin/env bash
set -euo pipefail
project_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
test_dir="$(mktemp -d /tmp/space-shooter-tests.XXXXXX)"
trap 'rm -rf -- "$test_dir"' EXIT
export XDG_DATA_HOME="$test_dir/userdata"
export SPACE_SHOOTER_TEST_USERDATA=1
mkdir -p "$XDG_DATA_HOME"
for suite in player_movement player_shooting enemy_spawn projectile_collision player_health hud_health health_pickup score game_over camera_scroll world_wrap offscreen_enemy_indicators enemy_shooting local_coop input_diagnostics; do
  godot --headless --path "$project_dir" --log-file "$test_dir/$suite.log" --script "res://tests/${suite}_test.gd"
done
# Separate processes verify the default user:// location survives application exit.
godot --headless --path "$project_dir" --log-file "$test_dir/persistence-write.log" --script res://tests/record_process_test.gd -- --write
godot --headless --path "$project_dir" --log-file "$test_dir/persistence-read.log" --script res://tests/record_process_test.gd -- --read
