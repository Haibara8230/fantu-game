#!/bin/bash
# Runs tools/duel_styles.gd for many foes at once, one process per foe. usage: tools/duel_styles.sh foe:realm:stage …
cd "$(dirname "$0")/.." || exit 1
mkdir -p .tmp/fast
one() { N=$(echo "$1" | tr ':' '_'); FANTU_FOES=$1 .tools/godot/Godot_v4.7.2-stable_win64_console.exe --headless --log-file ".tmp/fast/godot_sty_$N.log" --path . --script res://tools/duel_styles.gd 2>&1 | grep -E "^STY|SCRIPT ERROR|at: " | head -12 | sed 's/^STY //'; }
export -f one
printf '%s\n' "$@" | xargs -P "${JOBS:-8}" -I{} bash -c 'one {}' | sort
