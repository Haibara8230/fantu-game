class_name Hold
## 沈家剑阁, built up again after chapter four: five parts, three levels each, paid for in 灵石. No pictures here.
##
## The record (Me.d.hold): a level for each part; crop = 回春丹 ripe in the beds; bless = the incense that burns until the
## next walk is over; fought = whom he has already met in thought since the last walk; beaten = whom he has ever beaten there;
## tale = what the people of the house have already said.

const PARTS := {
	"hall": {"name": "正厅", "verb": "重修正厅", "gives": ["能住人了。气血加五分，供桌前可以上香。", "檐下挂起灯。气血再加五分，别处可以修到二重。", "匾额重新挂上。气血再加五分，别处可以修到三重。"]},
	"forge": {"name": "剑炉", "verb": "重起剑炉", "gives": ["可以祭炼法宝；可以重铸身上的行装，主词条只升不降，其余重来。", "可以升品，最高到绝品。", "可以升到天品，附一道改命。"]},
	"books": {"name": "书阁", "verb": "重建书阁", "gives": ["学过的功法可以在这里参悟，最深三重。", "最深五重。", "每走完一程云游，抄回一本秘籍。"]},
	"herbs": {"name": "药圃", "verb": "开一方药圃", "gives": ["每走完一程云游，熟两颗回春丹。", "熟三颗。", "熟五颗。"]},
	"yard": {"name": "练功坪", "verb": "平整练功坪", "gives": ["攻击加三分。可以在这里坐忘，与旧对手再打一场。", "攻击再加三分。能想起的对手更多。", "攻击再加三分。能让他们两个一起来。"]},
}
const COST := [40, 120, 280]
const TOP := 3
const FRESH := {"hall": 0, "forge": 0, "books": 0, "herbs": 0, "yard": 0, "crop": 0, "bless": "", "fought": [], "beaten": [], "tale": []}

const INCENSE := {
	"fire": ["沉香", "攻击加一成，到下一程云游走完。"],
	"root": ["柏子", "气血加一成二，到下一程云游走完。"],
	"wind": ["冷梅", "招式冷却短一成，到下一程云游走完。"],
}
const SMOKE := 15           # 灵石 for a stick

## Whom he can meet in thought: [name, foes, from which level of the yard, a line]
const SHADES := {
	"elder": ["血衣客", ["elder"], 1, "“出剑之前，先想好为什么。”"],
	"lu": ["陆沉舟", ["lu"], 1, "“请。这次不必留手。”"],
	"umb": ["撑白伞的人", ["umb"], 2, "雪落在院子里。没有声音。"],
	"xie": ["谢掌门", ["xie"], 2, "“你让我想起一个人。”"],
	"seam": ["纸衣娘", ["seam"], 3, "“这一件，是给你量的。”"],
	"zu": ["没有影子的人", ["zu"], 3, "“重吗？”"],
	"dust": ["烧剩下的那一半", ["dust"], 3, "“你会的，我都会。”"],
	"pair": ["陆沉舟与撑白伞的人", ["lu", "umb"], 3, "两个人对看了一眼，都没有说话。"],
}
const LESSON := 0.01        # what each opponent beaten for the first time adds to every blow
const LIFT := [30, 60, 120, 260]


static func level(d: Dictionary, part: String) -> int:
	return int(d.hold.get(part, 0))


static func stones(d: Dictionary) -> int:
	return int(d.bag.get("stone", 0))


## Why this part cannot be raised now; "" when it can.
static func hinder(d: Dictionary, part: String) -> String:
	var l := level(d, part)
	if l >= TOP:
		return "已经修好了。"
	if part != "hall" and l >= level(d, "hall"):
		return "先把正厅修到%s重。" % ["一", "二", "三"][l]
	if stones(d) < COST[l]:
		return "灵石不够，还差 %d。" % (int(COST[l]) - stones(d))
	return ""


static func build(d: Dictionary, part: String) -> bool:
	if hinder(d, part) != "":
		return false
	_pay(d, COST[level(d, part)])
	d.hold[part] = level(d, part) + 1
	return true


static func _pay(d: Dictionary, n: int) -> void:
	d.bag["stone"] = stones(d) - n


## What the house adds to him: factors on health and blow, and what is left of every wait.
static func gifts(h: Dictionary) -> Dictionary:
	var b: String = h.get("bless", "")
	return {
		"hp": (1.0 + 0.05 * int(h.get("hall", 0))) * (1.12 if b == "root" else 1.0),
		"atk": (1.0 + 0.03 * int(h.get("yard", 0)) + LESSON * (h.get("beaten", []) as Array).size()) * (1.10 if b == "fire" else 1.0),
		"haste": 0.9 if b == "wind" else 1.0}


## A walk is behind him: the beds ripen, the incense has burnt down. Returns lines to show.
static func walked(d: Dictionary, whole: bool, rng: RandomNumberGenerator) -> Array[String]:
	var out: Array[String] = []
	d.hold.bless = ""
	d.hold.fought = []
	if not whole:
		return out
	var herbs := level(d, "herbs")
	if herbs > 0:
		d.hold.crop = mini(12, int(d.hold.crop) + [0, 2, 3, 5][herbs])
		out.append("药圃里熟了 %d 颗回春丹" % int(d.hold.crop))
	if level(d, "books") >= TOP:
		var b := Arts.found(d.arts, rng)
		if not b.is_empty():
			var deep := Arts.learn(d.arts, b.art)
			out.append("书阁抄回一本 %s（第%s重）" % [Arts.ALL[b.art].name, ["一", "二", "三", "四", "五"][deep - 1]])
	return out


# ---------------------------------------------------------------- what can be done at a part

## What the page offers: [{id, name, text, cost, no}]; `no` says why not now, "" when it can be done.
static func offers(d: Dictionary, part: String) -> Array:
	var out := []
	var l := level(d, part)
	if l == 0:
		return out
	match part:
		"hall":
			for id: String in INCENSE:
				var on: bool = d.hold.bless == id
				out.append(_offer(d, id, INCENSE[id][0], INCENSE[id][1], SMOKE, "正点着。" if on else ("炉里已经有一炷了。" if d.hold.bless != "" else "")))
		"forge":
			for slot: String in Gear.SLOTS:
				if not d.gear.on.has(slot):
					continue
				var it: Dictionary = d.gear.on[slot]
				out.append(_offer(d, "cast " + slot, "重铸　" + Gear.title(it), "其余词条重来一遍，主词条只升不降。", 15 + 15 * int(it.grade), ""))
				if l >= 2 and int(it.grade) < 4:
					var most := 3 if l == 2 else 4
					out.append(_offer(d, "lift " + slot, "升品　" + Gear.title(it), "%s品升到%s品，词条都留着。" % [Boons.GRADE[it.grade], Boons.GRADE[int(it.grade) + 1]], LIFT[it.grade], "" if int(it.grade) < most else "炉子还不够好。"))
			for id: String in Arts.of("relic"):
				var deep := Arts.layer(d.arts, id)
				if deep > 0 and deep < Arts.TOP:
					out.append(_offer(d, "temper " + id, "祭炼　" + Arts.ALL[id].name, "第%s重 → 第%s重，威力加一成二。" % [["一", "二", "三", "四", "五"][deep - 1], ["一", "二", "三", "四", "五"][deep]], study(id, deep), "" if deep < [0, 2, 4, 5][l] else "炉子还不够好。"))
		"books":
			var most: int = [0, 3, 5, 5][l]
			for id: String in Arts.ALL:
				var deep := Arts.layer(d.arts, id)
				if Arts.ALL[id].slot != "relic" and deep > 0 and deep < Arts.TOP:
					out.append(_offer(d, id, Arts.ALL[id].name, "第%s重 → 第%s重" % [["一", "二", "三", "四", "五"][deep - 1], ["一", "二", "三", "四", "五"][deep]], study(id, deep), "" if deep < most else "书阁里的书还不够。"))
		"herbs":
			out.append(_offer(d, "pick", "收药", "熟了 %d 颗回春丹。" % int(d.hold.crop) if int(d.hold.crop) > 0 else "还没有熟。走完一程云游再来。", 0, "" if int(d.hold.crop) > 0 else "还没有熟。"))
		"yard":
			for id: String in SHADES:
				var q: Array = SHADES[id]
				if l >= int(q[2]):
					var won: bool = id in d.hold.beaten
					out.append(_offer(d, id, q[0], ("赢过。" if won else "还没有赢过。第一次赢，攻击永久加一分。"), 0, "这一程已经想过了。" if id in d.hold.fought else ""))
	return out


static func _offer(d: Dictionary, id: String, name_: String, text: String, cost: int, no: String) -> Dictionary:
	if no == "" and stones(d) < cost:
		no = "灵石不够。"
	return {"id": id, "name": name_, "text": text, "cost": cost, "no": no}


static func study(id: String, deep: int) -> int:
	return roundi((25 + 30 * deep) * (1.0 + 0.2 * float(Arts.ALL[id].grade)) / 5.0) * 5


## Does it, when it can be done. Returns the word to show, or "" when nothing happened. A shade is only paid here, not fought.
static func act(d: Dictionary, part: String, id: String, rng: RandomNumberGenerator) -> String:
	for o: Dictionary in offers(d, part):
		if o.id != id:
			continue
		if o.no != "":
			return ""
		_pay(d, o.cost)
		match part:
			"hall":
				d.hold.bless = id
				return INCENSE[id][0] + "　点上了"
			"forge":
				var slot := id.get_slice(" ", 1)
				if id.begins_with("temper"):
					return "%s　第%s重" % [Arts.ALL[slot].name, ["一", "二", "三", "四", "五"][Arts.learn(d.arts, slot) - 1]]
				var it: Dictionary = d.gear.on[slot]
				d.gear.on[slot] = Gear.recast(it, rng) if id.begins_with("cast") else Gear.lift(it, rng)
				return "成了　" + Gear.title(d.gear.on[slot])
			"books":
				return "%s　第%s重" % [Arts.ALL[id].name, ["一", "二", "三", "四", "五"][Arts.learn(d.arts, id) - 1]]
			"herbs":
				var n := int(d.hold.crop)
				d.hold.crop = 0
				d.bag["pill"] = int(d.bag.get("pill", 0)) + n
				return "回春丹 ×%d" % n
			"yard":
				d.hold.fought.append(id)
				return SHADES[id][0]
	return ""


## A fight in thought: as hard as the end of a walk, and a little harder with each one beaten.
static func duel(d: Dictionary, id: String, s: Dictionary) -> Dictionary:
	var bare := Realm.stats(d.level)
	var more: float = 1.0 + 0.06 * (d.hold.beaten as Array).size()
	var each: float = 1.0 / (SHADES[id][1] as Array).size()
	return {"story": true, "road": true, "extra": 0, "fit": Trip.FIT, "twists": [], "waves": [[SHADES[id][3], SHADES[id][1]]],
		"hp": lerpf(bare.atk, s.atk, 0.55) / 165.0 * 2.5 * more * lerpf(1.0, each, 0.7), "atk": lerpf(bare.hp, s.hp, 0.55) / 1500.0 * 2.0 * more * lerpf(1.0, each, 0.4)}


## Beaten. Returns [修为, 灵石, whether for the first time].
static func won(d: Dictionary, id: String) -> Array:
	var first: bool = not id in d.hold.beaten
	if first:
		d.hold.beaten.append(id)
	var stone := (30 if first else 18) * (2 if id == "pair" else 1)
	d.bag["stone"] = stones(d) + stone
	return [120 if first else 50, stone, first]


## From a file: whatever is odd is left out.
static func sound(raw: Variant) -> Dictionary:
	var out := FRESH.duplicate(true)
	if not raw is Dictionary:
		return out
	for p: String in PARTS:
		if raw.get(p) is float or raw.get(p) is int:
			out[p] = clampi(int(raw[p]), 0, TOP)
	if raw.get("crop") is float or raw.get("crop") is int:
		out.crop = clampi(int(raw.crop), 0, 12)
	if raw.get("bless") is String and INCENSE.has(raw.bless):
		out.bless = raw.bless
	for k: String in ["fought", "beaten"]:
		if raw.get(k) is Array:
			for v: Variant in raw[k]:
				if v is String and SHADES.has(v) and not v in out[k]:
					out[k].append(v)
	if raw.get("tale") is Array:
		for v: Variant in raw.tale:
			if v is String and not v in out.tale and out.tale.size() < 200:
				out.tale.append(v)
	return out
