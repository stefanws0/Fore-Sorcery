#!/usr/bin/env bash
# Runs every gdUnit4 test from the command line, like `bin/phpunit`.
#
#   GODOT_BIN=/path/to/godot ./run_tests.sh
#   GODOT_BIN=/path/to/godot ./run_tests.sh -a res://tests/unit/bag_test.gd   # one file
#
# --ignoreHeadlessMode: our tests call the drag and drop methods directly and
# never rely on real mouse events, so they are safe to run without a window.
set -euo pipefail
cd "$(dirname "$0")"

if [ -z "${GODOT_BIN:-}" ]; then
  echo "Set GODOT_BIN to your Godot 4.7.2 executable, e.g."
  echo "  GODOT_BIN=/Applications/Godot.app/Contents/MacOS/Godot ./run_tests.sh"
  exit 1
fi

if [ "$#" -eq 0 ]; then
  set -- -a res://tests/unit
fi

exec ./addons/gdUnit4/runtest.sh --godot_binary "$GODOT_BIN" --headless --ignoreHeadlessMode "$@"
