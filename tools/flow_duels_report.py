"""Summarises tools/flow_duels.gd (docs/MCS_ROADMAP_20261028.md, batch 2).

Prints, for each flow and the plain control: wins by way of casting, then by realm, then by opponent
(never one average); and the duels whose outcome the order of casting alone changed (the same flow,
realm, opponent and seed won one way and lost the other).

Usage: python -I tools/flow_duels_report.py <flow_duels output>
"""
import json
import re
import sys
from collections import defaultdict

NAMES = {"plain": "对照（生成功法）", "sword_qi": "剑气", "flame": "叠焰", "frost": "寒霜", "poison": "毒缠", "mind": "神识", "sea": "气海"}


def main(path):
    sys.stdout.reconfigure(encoding="utf-8")
    text = open(path, encoding="utf-8", errors="replace").read()
    result = json.loads(re.search(r"FLOW_DUELS (\{.*\})", text).group(1))
    rows = result["rows"]
    flows = list(dict.fromkeys(row["flow"] for row in rows))
    realms = sorted(set(row["realm"] for row in rows))
    opponents = list(dict.fromkeys(row["opponent"].split(":")[0] for row in rows))
    tally = defaultdict(lambda: [0, 0])
    for row in rows:
        for key in [(row["flow"], row["way"]), (row["flow"], "realm", row["realm"]), (row["flow"], "vs", row["opponent"].split(":")[0])]:
            tally[key][0] += row["wins"]
            tally[key][1] += row["duels"]
    print("每局 %d 个种子，境界 %s，用时 %.0f 秒" % (result["seeds"], realms, result["msec"] / 1000))
    for flow in flows:
        ways = "　".join("%s %d/%d" % ({"patient": "先攒后放", "hasty": "能打就打"}[way], *tally[(flow, way)]) for way in ["patient", "hasty"])
        by_realm = "　".join("境界%d %d/%d" % (realm, *tally[(flow, "realm", realm)]) for realm in realms)
        print("%s：%s｜%s" % (NAMES.get(flow, flow), ways, by_realm))
        print("    对手：" + "　".join("%s %d/%d" % (NAMES.get(name, "妖兽" if name == "beast" else name), *tally[(flow, "vs", name)]) for name in opponents))
    flips = []
    by_key = defaultdict(dict)
    for row in rows:
        by_key[(row["flow"], row["realm"], row["opponent"])][row["way"]] = row["by_seed"]
    for key, ways in by_key.items():
        if "patient" in ways and "hasty" in ways:
            for seed, (a, b) in enumerate(zip(ways["patient"], ways["hasty"])):
                if a != b and "win" in (a, b):
                    flips.append((key, seed, "先攒后放" if a == "win" else "能打就打"))
    print("只换出手顺序就翻盘的对局：%d 场" % len(flips))
    for key, seed, winner in flips[:8]:
        print("    %s · 境界%d · 对%s · 种子%d：%s赢" % (NAMES.get(key[0], key[0]), key[1], key[2], seed, winner))


if __name__ == "__main__":
    main(sys.argv[1])
