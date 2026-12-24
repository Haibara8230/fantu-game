class_name Gear
## 行装. Four things worn: what they are, what they give, how they turn up. Grades are those of Boons: 0 凡 .. 5 逆天.
## An item: {"slot", "grade", "mods": {stat: value}, "boon": id or ""}. The first of its mods is what its slot is for.

const SLOTS := ["tassel", "jade", "robe", "boots"]
const SLOT_NAME := {"tassel": "剑穗", "jade": "佩玉", "robe": "法衣", "boots": "靴"}
const NOUN := {"tassel": ["青穗", "银铃穗", "赤晶穗"], "jade": ["素玉", "云纹佩", "龙纹佩"], "robe": ["布袍", "云袍", "鹤氅"], "boots": ["布靴", "皮靴", "云靴"]}
const MAIN := {"tassel": "atk", "jade": "crit", "robe": "hp", "boots": "speed"}
const FULL := 24            # how many he can carry unworn
const MELT := [4, 8, 15, 28, 55, 110]      # 修为 from melting one, by grade
const ODDS := [40.0, 34.0, 17.0, 6.5, 2.0, 0.5]

## stat: [what it is called, value at grade 0, more per grade, first word of a name, on which slots, percent?]
const STATS := {
	"atk": ["攻击", 4.0, 2.4, "断水", ["tassel", "jade"], true],
	"hp": ["气血上限", 6.0, 4.0, "长生", ["robe", "jade", "boots"], true],
	"guard": ["护体", 5.0, 4.0, "玄甲", ["robe", "boots"], false],
	"crit": ["会心机会", 2.5, 1.5, "破军", ["jade", "tassel"], true],
	"crit_mul": ["会心伤害", 8.0, 5.0, "惊鸿", ["tassel", "jade"], true],
	"regen": ["真气恢复", 10.0, 6.0, "归元", ["jade", "robe"], true],
	"slash": ["左键伤害", 6.0, 3.5, "流云", ["tassel", "robe"], true],
	"rain": ["灵技伤害", 7.0, 4.0, "御风", ["tassel", "jade"], true],
	"cleave": ["绝技伤害", 7.0, 4.0, "开山", ["tassel", "boots"], true],
	"array": ["神通伤害", 9.0, 5.0, "万象", ["tassel", "jade"], true],
	"haste": ["招式冷却缩短", 3.0, 1.8, "疾影", ["boots", "jade"], true],
	"will": ["剑意积攒", 6.0, 4.0, "藏锋", ["robe", "tassel"], true],
	"leech": ["击杀回复气血", 1.2, 0.8, "饮血", ["tassel", "robe"], true],
	"speed": ["步速", 3.0, 1.6, "追月", ["boots"], true],
	"tough": ["受到伤害减少", 2.0, 1.2, "不动", ["robe", "boots"], true],
}


static func make(slot: String, grade: int, rng: RandomNumberGenerator) -> Dictionary:
	grade = clampi(grade, 0, 5)
	var main: String = MAIN[slot]
	var mods := {main: _value(main, grade, rng)}
	var pool := STATS.keys().filter(func(k: String) -> bool: return k != main and slot in STATS[k][4])
	for i in mini(grade, 3):
		if pool.is_empty():
			break
		var k: String = pool.pop_at(rng.randi() % pool.size())
		mods[k] = _value(k, grade, rng) * 0.8
	for k: String in mods:
		mods[k] = snappedf(mods[k], 0.1)
	var it := {"slot": slot, "grade": grade, "mods": mods, "boon": ""}
	if grade >= 4:
		# the great ones carry a piece of fate: a boon that lasts as long as they are worn
		var ids := Boons.ALL.keys().filter(func(b: String) -> bool:
			var g: int = Boons.ALL[b].grade
			return g >= 4 if grade == 5 else g in [2, 3])
		it.boon = ids[rng.randi() % ids.size()]
	return it


static func _value(k: String, grade: int, rng: RandomNumberGenerator) -> float:
	return (float(STATS[k][1]) + float(STATS[k][2]) * grade) * rng.randf_range(0.82, 1.22)


## The same thing melted and cast again: its grade stays, what its slot is for never gets worse, the rest is new.
static func recast(it: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	var out := make(it.slot, it.grade, rng)
	var main: String = MAIN[it.slot]
	out.mods[main] = maxf(out.mods[main], it.mods[main])
	return out


## One grade better: everything on it grows, and up to 绝 something is added.
static func lift(it: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	var g := mini(5, int(it.grade) + 1)
	var out := {"slot": it.slot, "grade": g, "mods": {}, "boon": it.boon}
	for k: String in it.mods:
		out.mods[k] = snappedf(float(it.mods[k]) * (float(STATS[k][1]) + float(STATS[k][2]) * g) / (float(STATS[k][1]) + float(STATS[k][2]) * int(it.grade)), 0.1)
	var fresh := make(it.slot, g, rng)
	for k: String in fresh.mods:
		if out.mods.size() < 1 + mini(g, 3) and not out.mods.has(k):
			out.mods[k] = fresh.mods[k]
	if out.boon == "":
		out.boon = fresh.boon
	return out


## A grade by chance. `luck` 0 and up makes the good ones likelier; `least` is what a great foe owes.
static func grade_for(luck: float, least: int, rng: RandomNumberGenerator) -> int:
	var sum := 0.0
	var w := []
	for g in 6:
		w.append(ODDS[g] * pow(1.0 + 0.12 * luck, g) if g >= least else 0.0)
		sum += w[g]
	var roll := rng.randf() * sum
	for g in 6:
		roll -= w[g]
		if roll <= 0.0 and w[g] > 0.0:
			return g
	return least


## What a foe leaves: nothing, mostly.
const LEAVES := {"wolf": [0.07, 0], "wraith": [0.12, 0], "alpha": [1.0, 1], "golem": [0.5, 1], "elder": [1.0, 2], "lu": [1.0, 2], "umb": [1.0, 3], "cinder": [0.10, 1], "lock": [0.4, 1], "archer": [0.10, 0], "caller": [0.30, 1], "xie": [1.0, 4], "seam": [1.0, 4], "zu": [1.0, 4], "dust": [1.0, 4], "raider": [0.10, 1], "gloom": [0.08, 1]}

static func from_foe(kind: String, luck: float, rng: RandomNumberGenerator) -> Dictionary:
	var q: Array = LEAVES.get(kind, [0.0, 0])
	return found(luck, q[1], rng) if rng.randf() < float(q[0]) else {}


static func found(luck: float, least: int, rng: RandomNumberGenerator) -> Dictionary:
	return make(SLOTS[rng.randi() % 4], grade_for(luck, least, rng), rng)


static func title(it: Dictionary) -> String:
	var best := ""
	for k: String in it.mods:
		if k != MAIN[it.slot] and (best == "" or float(it.mods[k]) / float(STATS[k][1]) > float(it.mods[best]) / float(STATS[best][1])):
			best = k
	return (STATS[best][3] if best != "" else "") + NOUN[it.slot][tier(it)]


## Which of the three pictures.
static func tier(it: Dictionary) -> int:
	return int(it.grade) / 2


static func line(k: String, v: float) -> String:
	return "%s +%s%s" % [STATS[k][0], ("%.1f" % v).trim_suffix(".0"), "%" if STATS[k][5] else ""]


## One number to compare by; only the test player trusts it.
static func score(it: Dictionary) -> float:
	var s := 0.0
	if it.is_empty():
		return s
	for k: String in it.mods:
		s += float(it.mods[k]) / (float(STATS[k][1]) + float(STATS[k][2]))
	return s + (1.5 if it.boon != "" else 0.0)


## Everything worn, added up.
static func sum(worn: Dictionary) -> Dictionary:
	var out := {}
	for k: String in STATS:
		out[k] = 0.0
	for slot: String in worn:
		for k: String in worn[slot].mods:
			out[k] += float(worn[slot].mods[k])
	out.haste = minf(out.haste, 40.0)
	out.tough = minf(out.tough, 40.0)
	return out


static func lent(worn: Dictionary) -> Array:
	var out := []
	for slot: String in worn:
		if worn[slot].boon != "":
			out.append(worn[slot].boon)
	return out


# ---------------------------------------------------------------- what a file may say

static func empty() -> Dictionary:
	return {"on": {}, "bag": []}


## Keeps what can be trusted of a saved wardrobe.
static func sound(raw: Variant) -> Dictionary:
	var out := empty()
	if not raw is Dictionary:
		return out
	if raw.get("on") is Dictionary:
		for slot: String in SLOTS:
			var it := _sound_one(raw.on.get(slot))
			if not it.is_empty() and it.slot == slot:
				out.on[slot] = it
	if raw.get("bag") is Array:
		for q: Variant in raw.bag:
			var it := _sound_one(q)
			if not it.is_empty() and out.bag.size() < FULL:
				out.bag.append(it)
	return out


static func _sound_one(q: Variant) -> Dictionary:
	if not q is Dictionary or not q.get("slot") in SLOTS or not (q.get("grade") is float or q.get("grade") is int) or not q.get("mods") is Dictionary:
		return {}
	var g := clampi(int(q.grade), 0, 5)
	var mods := {}
	for k: Variant in q.mods:
		if k is String and STATS.has(k) and (q.mods[k] is float or q.mods[k] is int):
			mods[k] = clampf(float(q.mods[k]), 0.0, (float(STATS[k][1]) + float(STATS[k][2]) * g) * 1.25)
	if not mods.has(MAIN[q.slot]):
		return {}
	var b: Variant = q.get("boon", "")
	return {"slot": q.slot, "grade": g, "mods": mods, "boon": b if b is String and Boons.ALL.has(b) and g >= 4 else ""}
