#!/bin/bash
# Runs the same suites as check.cmd, several at a time, all headless. Logs go to .tmp/fast/.
# usage: tools/check_fast.sh            every suite listed in check.cmd
#        tools/check_fast.sh a b c      only these
#        JOBS=4 tools/check_fast.sh     fewer at once
cd "$(dirname "$0")/.." || exit 1
export G=.tools/godot/Godot_v4.7.2-stable_win64_console.exe
mkdir -p .tmp/fast
if [ $# -eq 0 ]; then
	set -- $(grep -oE 'for %%T in \([^)]*\)' check.cmd | sed 's/.*(//; s/)//')
fi
if [ -z "$NOIMPORT" ]; then
	timeout 600 $G --headless --log-file .tmp/fast/godot_import.log --path . --import > .tmp/fast/import.log 2>&1
	grep -E "SCRIPT ERROR|Parse Error|^ERROR" .tmp/fast/import.log | head -20
fi
one() {
	L=.tmp/fast/$1.log; S=$(date +%s)
	timeout 240 $G --headless --log-file .tmp/fast/godot_$1.log --path . --script "res://tests/$1.gd" > "$L" 2>&1; C=$?
	E=$(grep -cE "SCRIPT ERROR|Lambda capture" "$L"); R=ok
	if [ $C -ne 0 ] || [ "$E" -ne 0 ]; then R=FAIL; fi
	echo "$R $1 exit=$C scripterr=$E $(( $(date +%s) - S ))s"
	if [ $R = FAIL ]; then grep -iE "FAIL|SCRIPT ERROR|Lambda capture|Parse Error|at: " "$L" | head -${FAILS:-12} | cut -c1-260 | sed 's/^/    /'; fi
}
export -f one
# Longest first, by the last known times, so no slow suite is left running alone at the end.
# events_smoke measures its own speed, so it runs by itself after the others.
SLOW="ui_smoke polish_smoke lives_smoke story_smoke content_smoke layers_smoke growth_smoke region_smoke"
[ -f .tmp/fast/times.txt ] && SLOW=$(sort -k2 -rn .tmp/fast/times.txt | awk '{print $1}')
ORDER=$( { for T in $SLOW; do printf '%s\n' "$@" | grep -x "$T"; done; printf '%s\n' "$@"; } | awk '!seen[$0]++' | grep -vx events_smoke)
{
	[ -n "$ORDER" ] && printf '%s\n' $ORDER | xargs -P "${JOBS:-8}" -I{} bash -c 'one {}'
	printf '%s\n' "$@" | grep -qx events_smoke && one events_smoke
} | tee .tmp/fast/summary.txt
[ $# -gt 40 ] && grep -E '^(ok|FAIL) ' .tmp/fast/summary.txt | sed -E 's/^[a-zA-Z]+ ([a-z_]+) .* ([0-9]+)s$/\1 \2/' > .tmp/fast/times.txt
echo "suites: $(grep -cE '^(ok|FAIL) ' .tmp/fast/summary.txt), failed: $(grep -c '^FAIL ' .tmp/fast/summary.txt)"
! grep -q '^FAIL ' .tmp/fast/summary.txt
