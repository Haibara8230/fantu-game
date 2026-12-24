class_name Bond
## 同行. Who of the people in the house goes along on a walk, how well they know each other by now, and what that is worth.
## No pictures here. The record (Me.d.mates): with = who goes along ("" nobody), bond = {id: points}, said = talks by the
## fire that have been had, used = he has already stood in for the hero on this walk.

const NONE := {"with": "", "bond": {}, "said": [], "used": false}
const STEPS := [0, 14, 40, 90]
const TIERS := ["同路", "相熟", "同袍", "生死之交"]
## What each step brings, for everybody alike; the first has a gift of its own.
const BRINGS := ["", "随身的好处", "你放神通，合剑", "一程里替你挡一次死"]

const MATES := {
	"lu": {"name": "陆沉舟", "need": {"part": {"yard": 1}}, "way": "剑快，先手。盯着离群的打，攒一口气，长驱直突。", "gift": "会心 +6%"},
	"umb": {"name": "沈怀璧", "need": {"part": {"yard": 2}}, "way": "剑慢，带雪，冻得住人。你伤重的时候，把伞撑到你头上。", "gift": "受伤 −8%"},
	"seam": {"name": "纸衣娘", "need": {"part": {"hall": 2}}, "way": "站得远，银针红线。人多的时候，一线缚住几个。", "gift": "真气回复 +20%"},
	"elder": {"name": "血衣客", "need": {"flag": ["spared"]}, "way": "走得慢，手重。把它们拖到一处，再一起炸开。", "gift": "杀敌回血 1.2%"},
}

## What they say in a fight, over their shoulder.
const SAYS := {
	"lu": {"come": ["左边归我。", "别看我，看前面。", "来了。"], "kill": ["一个。", "记在我账上。", "下一个。"], "low": ["退后。", "你手抖了。"], "save": ["……欠我一回。"], "join": ["起。"], "self": ["那是我？……站得太直了。"]},
	"umb": {"come": ["慢一点，看清楚。", "先听脚步。", "我在后头。"], "kill": ["走好。", "对不住。", "干净了。"], "low": ["到伞底下来。", "够了，歇一口气。"], "save": ["这一回，我在。"], "join": ["你爹那一式。"], "self": ["……打吧。我也想看看他输。"]},
	"seam": {"come": ["线别踩着。", "都低头。", "哎呀，又来了。"], "kill": ["回去吧。", "天亮了。", "剪断了。"], "low": ["慢着，我给你缝上。", "别逞能。"], "save": ["我还在这儿呢。"], "join": ["线给你，拿稳。"], "self": ["那身衣裳，还是我自己裁的。"]},
	"elder": {"come": ["我先。", "让我来，我不怕疼。", "站我后头。"], "kill": ["轻的。", "还不够。", "没有下回了。"], "low": ["你不能死。", "退到我后头去。"], "save": ["……还差三十六回。"], "join": ["借你的剑光一用。"], "self": ["那是从前的我。杀了他。"]},
}


## Those who would come, in the order they are asked.
static func may(d: Dictionary) -> Array:
	return MATES.keys().filter(func(id: String) -> bool: return _ready_to_go(d, MATES[id].need))


static func _ready_to_go(d: Dictionary, need: Dictionary) -> bool:
	for p: String in need.get("part", {}):
		if int(d.hold[p]) < int(need.part[p]):
			return false
	for f: String in need.get("flag", []):
		if not d.flags.has(f):
			return false
	return d.flags.has("ch4_done")


## Asks the next one ("" is: nobody). Only before the first step of a walk.
static func ask_next(d: Dictionary, way := 1) -> void:
	var all := [""] + may(d)
	d.mates.with = all[posmod(all.find(d.mates.with) + way, all.size())]


static func points(d: Dictionary, id: String) -> int:
	return int(d.mates.bond.get(id, 0))


static func tier(d: Dictionary, id: String) -> int:
	var n := 0
	for i in STEPS.size():
		if points(d, id) >= int(STEPS[i]):
			n = i
	return n


## Something was gone through together. True when that brought them a step closer.
static func grow(d: Dictionary, n: int) -> bool:
	var id: String = d.mates.with
	if id == "":
		return false
	var was := tier(d, id)
	d.mates.bond[id] = mini(points(d, id) + n, int(STEPS[-1]) + 60)
	return tier(d, id) > was


static func worth(kind: String) -> int:
	return {"fight": 2, "tide": 3, "guard": 3, "elite": 3, "boss": 6, "rest": 1}.get(kind, 1)


## A new walk begins.
static func set_out(d: Dictionary) -> void:
	d.mates.used = false
	if not d.mates.with in may(d):
		d.mates.with = ""


## Who walks beside him now, if anybody.
static func beside(d: Dictionary) -> String:
	return d.mates.with if d.trip.on else ""


## The gift of the first step, laid over his stats.
static func lend(d: Dictionary, s: Dictionary) -> void:
	var id := beside(d)
	if id == "" or tier(d, id) < 1:
		return
	match id:
		"lu": s.crit += 0.06
		"umb": s.tough *= 0.92
		"seam": s.qi_regen *= 1.2
		"elder": s.leech += 0.012


## What part of the hero's own strength a companion strikes with.
static func arm(d: Dictionary, id: String) -> float:
	return 0.30 + 0.05 * tier(d, id)


## And how much harder the road is for two.
static func weight(d: Dictionary) -> float:
	var id := beside(d)
	return 1.0 if id == "" else 1.14 + 0.03 * tier(d, id)


static func sound(raw: Variant) -> Dictionary:
	var out := NONE.duplicate(true)
	if not raw is Dictionary:
		return out
	if raw.get("with") is String and MATES.has(raw.with):
		out.with = raw.with
	if raw.get("bond") is Dictionary:
		for id: Variant in raw.bond:
			if id is String and MATES.has(id) and (raw.bond[id] is float or raw.bond[id] is int):
				out.bond[id] = clampi(int(raw.bond[id]), 0, int(STEPS[-1]) + 60)
	if raw.get("said") is Array:
		out.said = raw.said.filter(func(s: Variant) -> bool: return s is String)
	out.used = raw.get("used") == true
	return out
