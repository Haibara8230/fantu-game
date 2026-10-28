"""Summarises tools/playtest.gd runs for comparing batches (docs/MCS_ROADMAP_20261028.md, batch 0).

Reads the PLAYTEST_RESULT line of each output file and prints, per run: how far it got and how long it
took to run; the years each realm was reached; where the in-game days went (retreat, travel, gathering,
hunting, …) as shares; the longest run of one action; fights won against foes the realm had outgrown;
and script errors. With --json it also writes the same figures to a file.

Usage: python -I tools/playtest_report.py <output files…> [--json <file>]
"""
import json
import re
import sys

REALMS = ["筑基", "金丹", "元婴", "化神"]


def load(path):
    text = open(path, encoding="utf-8", errors="replace").read()
    found = re.search(r"PLAYTEST_RESULT (\{.*\})", text)
    result = json.loads(found.group(1)) if found else None
    return result, text.count("SCRIPT ERROR")


def summary(path):
    result, errors = load(path)
    if result is None:
        return {"run": path, "finished": False, "script_errors": errors}
    actions = result.get("actions", {})
    days = sum(int(entry["days"]) for entry in actions.values()) or 1
    shares = sorted(((label, int(entry["days"]) * 100 // days) for label, entry in actions.items()), key=lambda pair: -pair[1])
    milestones = result.get("milestone_days", {})
    outgrown = sum(int(count) for count in result.get("outgrown_fights", {}).values())
    streaks = sorted(result.get("longest_streak", {}).items(), key=lambda pair: -pair[1])
    return {
        "run": "%s %s %s" % (result["seed"], result["strategy"], result["route"]),
        "finished": not result.get("guard_exhausted", False),
        "wall_seconds": round(float(result.get("wall_seconds", 0)), 1),
        "steps": result["steps"],
        "years": round(int(result["day"]) / 360, 1),
        "realm": result["realm"],
        "reached": {name: round(int(milestones[name]) / 360, 1) for name in REALMS if name in milestones},
        "losses": result.get("losses", 0),
        "breakthrough_failures": result.get("breakthrough_failures", 0),
        "day_shares": [pair for pair in shares if pair[1] > 0][:6],
        "longest_streak": streaks[:3],
        "outgrown_fights": outgrown,
        "script_errors": errors,
    }


def main(argv):
    out = None
    if "--json" in argv:
        index = argv.index("--json")
        out = argv[index + 1]
        argv = argv[:index] + argv[index + 2:]
    rows = [summary(path) for path in argv]
    sys.stdout.reconfigure(encoding="utf-8")
    for row in rows:
        if "wall_seconds" not in row:
            print("%s: no result (script errors %d)" % (row["run"], row["script_errors"]))
            continue
        reached = " ".join("%s %s" % pair for pair in row["reached"].items()) or "—"
        days = "、".join("%s %d%%" % pair for pair in row["day_shares"])
        streak = "、".join("%s×%d" % pair for pair in row["longest_streak"])
        print("%-24s %5.1f 年 境界%d · 到达 %s · 落败 %d · 突破失败 %d · 用时 %.0f 秒 %d 步%s" % (row["run"], row["years"], row["realm"], reached, row["losses"], row["breakthrough_failures"], row["wall_seconds"], row["steps"], "" if row["finished"] else " · 步数耗尽"))
        print("    日子花在：%s" % days)
        print("    最长连做：%s · 打已超出境界的对手 %d 场 · 脚本错误 %d" % (streak, row["outgrown_fights"], row["script_errors"]))
    if out:
        json.dump(rows, open(out, "w", encoding="utf-8"), ensure_ascii=False, indent=1)


if __name__ == "__main__":
    main(sys.argv[1:])
