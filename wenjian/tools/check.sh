#!/bin/bash
# Headless checks, all at once, from a copy so the player's own record is never touched:
#   bash wenjian/tools/check.sh          keys, saving, bounds, three story runs, four trial runs
#   TALES="0.4_2_0" RUNS="0.7_6" LIMIT=5 bash wenjian/tools/check.sh
# TALES: skill_seed_ending (0 kill, 1 spare); c2 before the skill starts at chapter two.  RUNS: skill_seed.  TRIPS: skill_seed_walks, and _with=lu:40 for company.  ORDEALS: skill_seed_level.  Any line with ERROR is a failure.
R="$(cd "$(dirname "$0")/../.." && pwd)"; W="$R/.tmp/wj"; P="$(cygpath -m "$W")"; G="$R/.tools/godot/Godot_v4.7.2-stable_win64_console.exe"
mkdir -p "$W"; cp -ru "$R/wenjian/." "$W/"
grep -qs use_custom_user_dir "$W/override.cfg" || printf '[application]\nconfig/use_custom_user_dir=true\nconfig/custom_user_dir_name="wenjian_capture"\n' > "$W/override.cfg"
F="ERROR|SCRIPT|SHOTS|at: .*res:|Invalid"; N="Pages in use|Unreferenced|resources still|ObjectDB|unref|RID"
timeout 170 "$G" --headless --path "$P" --import > "$W/import.log" 2>&1
grep -E "SCRIPT ERROR|Parse Error" -A2 "$W/import.log" | head -8
go() { timeout ${TL:-150} "$G" --headless --path "$P" --fixed-fps 60 --log-file "$P/r$1.log" -- $2 x $3 $4 $5 $6 2>&1 | grep -E "$F" | grep -vE "$N" | sort | uniq -c | sort -rn | head -6 | sed "s/^ *//"; }
[ -n "$SKIP" ] || { (TL=90; go a arts) & (TL=40; go s save) & (TL=40; go k keys) & (TL=50; go c check) & (TL=300; go h hold 5 stage=hold) & }
for a in ${TALES:-0.4_2_0 0.8_3_1 c20.4_5_1}; do (R1=$(go t$a tale ${a//_/ }); echo "[tale $a] $R1") & done
for a in ${RUNS:-0.0_2 0.4_3 0.7_6 1.0_8}; do (R1=$(go $a run ${a//_/ } ${LIMIT:-6}); echo "[$a] $R1") & done
for a in ${TRIPS:-0.5_4_2}; do (R1=$(go w$a trip ${a//_/ }); echo "[trip $a] $R1") & done
for a in ${ORDEALS:-0.8_1_3 0.7_2_7 0.7_3_11 0.8_4_15 0.0_5_3}; do (R1=$(go o$a ordeal ${a//_/ }); echo "[ordeal $a] $R1") & done
wait
