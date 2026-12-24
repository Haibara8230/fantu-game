class_name Ordeal
## 天劫: what stands between one great realm and the next. No pictures here (see fx/tempest.gd).
##
## The record (Me.d.ordeal): lost = times the thunder has thrown him back since the last success, marks = {level: hits taken}.

const NONE := {"lost": 0, "marks": {}}
const NAMES := {3: "筑基雷劫", 7: "金丹火劫", 11: "元婴心劫", 15: "化神九重劫"}
const OPENS := {3: "云压下来了。它在找你。", 7: "雷里裹着火。这一回，它要看你里头是什么。", 11: "云里头站着一个人。他长得跟你一样。", 15: "九重云。一重比一重低。"}
## What comes, in order: [kind, how many]. aim: at him, one by one. rain: many at once. march: a row that walks at him.
## eye: everywhere but one spot. mind: himself. blade: the last one, which cannot be avoided, only cut down.
const ROUNDS := {
	3: [["aim", 4], ["rain", 2], ["blade", 1]],
	7: [["aim", 4], ["march", 3], ["rain", 2], ["blade", 1]],
	11: [["aim", 3], ["eye", 2], ["mind", 1], ["march", 3], ["blade", 1]],
	15: [["aim", 5], ["march", 3], ["eye", 3], ["mind", 1], ["rain", 3], ["blade", 1]],
}
const SHARE := {"aim": 0.15, "rain": 0.15, "march": 0.13, "eye": 0.24, "blade": 0.55}       # of his whole health
const CUTS := {"slash": 0.075, "rain": 0.14, "cleave": 0.24, "array": 0.55, "relic": 0.20, "dodge": 0.0}      # what each move takes off the last one
const GRACE := ["无垢", "从容", "带伤"]
const GIFT := [0.05, 0.03, 0.01]            # health and blow, for good


static func due(d: Dictionary, tale: bool) -> bool:
	return tale and NAMES.has(int(d.level))


## How heavy a stroke of the round is for him now; every defeat takes some of the weight away.
static func share(d: Dictionary, kind: String) -> float:
	return float(SHARE[kind]) * (0.9 + 0.05 * (int(d.level) - 3) / 4.0) * (1.0 - 0.15 * mini(int(d.ordeal.lost), 4))


## How much of the last stroke has to be cut away: 1 at the first ordeal, more later.
static func thick(level: int) -> float:
	return 1.0 + 0.12 * (level - 3) / 4.0


static func grace(hits: int) -> int:
	return 0 if hits == 0 else (1 if hits <= 3 else 2)


## It is over and he stands. Call before the level goes up.
static func stood(d: Dictionary, hits: int) -> int:
	d.ordeal.marks[str(int(d.level))] = grace(hits)
	d.ordeal.lost = 0
	return grace(hits)


## He was thrown back: a tenth of what he had gathered is gone.
static func thrown(d: Dictionary) -> int:
	d.ordeal.lost = int(d.ordeal.lost) + 1
	var off := roundi(int(d.xp) * 0.10)
	d.xp = int(d.xp) - off
	return off


## Factor on health and blow from all the ordeals behind him.
static func worth(d: Dictionary) -> float:
	var k := 1.0
	for m: String in d.ordeal.marks:
		k += float(GIFT[int(d.ordeal.marks[m])])
	return k


static func sound(raw: Variant) -> Dictionary:
	var out := NONE.duplicate(true)
	if raw is Dictionary:
		if raw.get("lost") is float or raw.get("lost") is int:
			out.lost = clampi(int(raw.lost), 0, 99)
		if raw.get("marks") is Dictionary:
			for k: Variant in raw.marks:
				if k is String and NAMES.has(int(k)) and (raw.marks[k] is float or raw.marks[k] is int):
					out.marks[k] = clampi(int(raw.marks[k]), 0, 2)
	return out
