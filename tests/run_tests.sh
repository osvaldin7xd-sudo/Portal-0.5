#!/usr/bin/env bash
# Uso: tests/run_tests.sh [caminho-do-godot]
set -euo pipefail
GODOT="${1:-godot}"
cd "$(dirname "$0")/.."
log="$(mktemp)"
"$GODOT" --headless --path . --import >"$log" 2>&1 || { cat "$log"; exit 1; }
if grep -E "SCRIPT ERROR|Parse Error" "$log"; then exit 1; fi
status=0
timeout 600 "$GODOT" --headless --fixed-fps 60 --path . res://tests/TestRunner.tscn >"$log" 2>&1 || status=$?
cat "$log"
if grep -qE "SCRIPT ERROR|Parse Error" "$log"; then exit 1; fi
exit "$status"
