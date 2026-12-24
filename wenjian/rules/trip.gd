class_name Trip
## 云游. A walk of nine stages over a map that is new each time: beasts, strange meetings, a fire to rest at, a market,
## and at the end somebody who will not step aside. No pictures here.
##
## The record (Me.d.trip): on, seed, trail = the node taken in each stage behind him, next = the one he is on the way to
## (-1 while he chooses), hp = what part of his health he has left, done = walks finished, got = what this walk gave.

const ROWS := 9
const NONE := {"on": false, "seed": 0, "trail": [], "next": -1, "hp": 1.0, "done": 0, "got": 0}

## kind: [sign on the map, name, what to expect]
const KINDS := {
	"fight": ["妖", "妖踪", "有东西挡在路上。"],
	"elite": ["凶", "凶煞", "难缠，还带着变数。必有行装。"],
	"tide": ["潮", "兽潮", "几十只一起涌来，倒得也快。修为最多。"],
	"guard": ["守", "守灯", "一盏没人看的魂灯。天亮以前，不能灭。"],
	"event": ["奇", "奇遇", "说不好是福是祸。"],
	"rest": ["歇", "歇脚", "生一堆火，养一养伤。"],
	"market": ["市", "市集", "灵石换东西的地方。"],
	"boss": ["主", "拦路的人", "过了他，这一程才算走完。"],
}

## place: [names it may go by, where he comes in (ground space)]
const PLACES := {
	"wood": [["松林深处", "狼嚎坡", "无名山道", "旧猎道"], [[-9.0, -0.4], [5.0, -0.8], [18.0, -1.2]]],
	"pass": [["雪山荒门", "断碑岭"], [[0.0, 3.2]]],
	"yard": [["废弃道场", "无人的演武坪"], [[-1.0, 2.6]]],
	"pool": [["不冻潭", "寒水湾"], [[0.0, 2.8]]],
	"cliff": [["鹰愁栈", "一线天"], [[0.0, 0.8]]],
	"lamps": [["荒殿", "长明旧观"], [[0.0, 3.4]]],
	"peak": [["断剑峰", "落灰崖"], [[0.0, 3.6]]],
	"home": [["荒宅", "无主的院子"], [[0.0, 2.6]]],
	"ferry": [["野渡", "芦花渡"], [[-1.0, 2.4]]],
	"tea": [["官道茶棚", "没有人的茶棚"], [[-6.4, 1.8], [6.0, 0.4]]],
	"salt": [["白水原", "镜湖"], [[-1.0, 4.0], [5.0, 3.4]]],
	"heaven": [["天门"], [[-1.6, 3.6]]],
	"core": [["炉心"], [[0.0, 4.6]]],
	"grave": [["剑冢", "万剑坑"], [[0.0, 3.6], [-5.0, 2.6]]],
	"terrace": [["旧剑台"], [[-1.5, 1.6]]],
	"town": [["山下小镇", "渡口集市"], [[-3.0, 0.2]]],
}
## The hours and weathers a place may be found in; "" is the light of its own story.
const SKIES := {
	"wood": ["", "day", "dusk", "rain", "fog"], "pass": ["", "dusk", "night"], "yard": ["", "dusk", "night"], "pool": ["", "day", "dusk"],
	"cliff": ["", "day", "dusk", "fog"], "peak": ["", "day", "dusk"], "terrace": ["", "day", "dusk", "rain"], "town": ["", "day", "rain"],
	"home": ["", "day", "rain"], "ferry": ["", "dusk", "rain"], "lamps": [""],
	"tea": ["rain", "day", "dusk", "fog"], "salt": [""], "heaven": [""], "core": [""], "grave": [""],
}
const SKY_NAME := {"": "", "day": "晴", "dusk": "黄昏", "night": "夜", "rain": "雨　火烧不久，雷更响", "fog": "雾"}
const WILD := ["wood", "wood", "pass", "yard", "pool", "cliff", "lamps", "peak", "terrace", "home", "ferry", "tea", "salt", "grave"]
const CALM := ["wood", "pass", "yard", "pool", "terrace", "ferry", "tea", "salt"]
const LORDS := [["elder", "terrace"], ["lu", "yard"], ["umb", "pool"], ["xie", "peak"], ["seam", "ferry"], ["zu", "heaven"], ["dust", "core"]]

## Foes were made for different chapters. What each must be multiplied by to stand beside a wolf of 炼气七层: [health, attack]
const FIT := {"golem": [0.42, 0.52], "cinder": [0.30, 0.36], "elder": [1.0, 1.0], "lu": [0.50, 0.60], "umb": [0.34, 0.56], "xie": [0.13, 0.34], "wick": [0.20, 1.0], "seam": [0.11, 0.27], "gloom": [0.13, 0.20], "zu": [0.070, 0.18], "dust": [0.050, 0.125], "raider": [0.11, 0.19]}

## Who comes, by how far along: lists of waves.
const NEAR := [
	[["wolf", "wolf"], ["wolf", "wolf", "wolf"]],
	[["wraith"], ["wraith", "wolf"]],
	[["wolf", "wolf"], ["wraith", "wolf", "wolf"]],
	[["cinder", "cinder"], ["cinder", "wolf"]],
	[["archer"], ["archer", "wolf", "wolf"]],
	[["paper", "paper", "paper"], ["caller"]],
]
const FAR := [
	[["wraith", "wraith"], ["wraith", "wraith", "wolf"]],
	[["cinder", "cinder"], ["cinder", "cinder", "cinder"]],
	[["golem"], ["golem", "wraith"]],
	[["wolf", "wolf", "wolf"], ["alpha", "wolf"]],
	[["archer", "archer"], ["archer", "archer", "wraith"]],
	[["caller"], ["caller", "archer"]],
	[["gloom"], ["gloom", "gloom"]],
]
const HARD := [
	[["wolf", "wolf", "wolf"], ["alpha", "wolf", "wolf"]],
	[["golem", "golem"], ["golem", "wraith", "wraith"]],
	[["cinder", "cinder", "cinder"], ["golem", "cinder", "cinder"]],
	[["wraith", "wraith"], ["wraith", "wraith", "wraith"], ["alpha"]],
	[["caller", "archer"], ["caller", "caller"]],
	[["golem"], ["golem", "archer", "archer"]],
	[["gloom", "gloom"], ["gloom", "gloom", "gloom"]],
]


## A new walk. What was learnt from the ones before stays.
static func start(d: Dictionary, seed_: int) -> void:
	var done := int(d.trip.get("done", 0))
	d.trip = NONE.duplicate(true)
	d.trip.merge({"on": true, "seed": seed_, "done": done}, true)
	Bond.set_out(d)


## The whole map, always the same for one seed: rows of {kind, place, name, x (0..1 across), to: [indices in the next row]}.
static func map(seed_: int, done: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var rows := []
	for r in ROWS:
		var n := 1 if r == ROWS - 1 else (3 if r in [0, 4] else rng.randi_range(2, 4))
		var row := []
		var bag: Array = _bag(r)
		for i in n:
			var kind: String = "boss" if r == ROWS - 1 else bag[rng.randi() % bag.size()]
			# a row that offers the same twice offers no choice
			if n > 1 and r > 0 and i > 0 and row.all(func(q: Dictionary) -> bool: return q.kind == kind):
				kind = "fight" if kind != "fight" else "event"
			var place := ""
			match kind:
				"boss": place = LORDS[done % LORDS.size()][1]
				"market": place = "town"
				"event": place = CALM[rng.randi() % CALM.size()]
				"rest": place = CALM[rng.randi() % CALM.size()]
				_: place = WILD[rng.randi() % WILD.size()]
			var names: Array = PLACES[place][0]
			row.append({"row": r, "kind": kind, "place": place, "name": names[rng.randi() % names.size()], "x": (i + 0.5 + rng.randf_range(-0.22, 0.22)) / n, "roll": rng.randi(), "to": []})
		rows.append(row)
	# some of the plain fights are vigils. Decided last, so that the walks already begun keep their ways.
	for r: int in [2, 3, 5, 6]:
		for q: Dictionary in rows[r]:
			if q.kind == "fight" and int(q.roll) / 13 % 5 < 2:
				q.kind = "guard"
	for r in ROWS - 1:
		var a: Array = rows[r]
		var b: Array = rows[r + 1]
		# each goes to what lies nearest, and nothing is left without a way in
		for q: Dictionary in a:
			for k in b.size():
				if absf(b[k].x - q.x) < 0.30 or b.size() == 1:
					q.to.append(k)
			if q.to.is_empty():
				q.to.append(_nearest(b, q.x))
		for k in b.size():
			if not a.any(func(q: Dictionary) -> bool: return k in q.to):
				(a[_nearest(a, b[k].x)].to as Array).append(k)
		for q: Dictionary in a:
			(q.to as Array).sort()
	return rows


static func _bag(r: int) -> Array:
	match r:
		0: return ["fight"]
		1: return ["fight", "event", "event"]
		4: return ["market", "rest", "event"]
		7: return ["rest", "rest", "market"]
		_: return ["fight", "tide", "fight", "event", "event", "elite"] if r > 1 else ["fight"]


static func _nearest(row: Array, x: float) -> int:
	var best := 0
	for i in row.size():
		if absf(row[i].x - x) < absf(row[best].x - x):
			best = i
	return best


static func sky(n: Dictionary) -> String:
	var all: Array = SKIES[n.place]
	return all[(int(n.roll) / 97) % all.size()]


## What may be chosen now: indices into the next row.
static func open(trip: Dictionary, rows: Array) -> Array:
	var r: int = trip.trail.size()
	if r >= ROWS:
		return []
	if r == 0:
		return range(rows[0].size())
	return rows[r - 1][trip.trail[-1]].to


## The node he is at or on the way to; empty while he chooses.
static func here(trip: Dictionary) -> Dictionary:
	if not trip.on or int(trip.next) < 0:
		return {}
	return map(trip.seed, trip.done)[trip.trail.size()][trip.next]


## This stage is behind him.
static func passed(trip: Dictionary, hp: float) -> void:
	trip.trail.append(int(trip.next))
	trip.next = -1
	trip.hp = snappedf(clampf(hp, 0.05, 1.0), 0.001)
	if trip.trail.size() >= ROWS:
		trip.on = false
		trip.done = int(trip.done) + 1


static func failed(trip: Dictionary) -> void:
	trip.on = false
	trip.next = -1


## The fight at a node: waves and strength. `level` and `s` are his stage and his stats as they stand;
## strength follows both, so that good things to wear are worth wearing and yet the road does not become empty.
static func plan(n: Dictionary, done: int, level: int, s: Dictionary, heavier := 1.0) -> Dictionary:
	var r: int = n.row
	var bare := Realm.stats(level)
	var a := lerpf(bare.atk, s.atk, 0.55) / 165.0
	var h := lerpf(bare.hp, s.hp, 0.55) / 1500.0
	var out := {"story": true, "road": true, "extra": 0, "fit": FIT, "twists": [], "waves": [],
		"hp": a * (1.25 + 0.14 * r) * (1.0 + 0.22 * done) * heavier, "atk": h * (1.45 + 0.11 * r) * (1.0 + 0.10 * done)}
	var names: Array
	match n.kind:
		"tide":
			out["tide"] = Book.tide(n.roll, 45 + 5 * r + 6 * mini(done, 6), 18 + r, [["alpha"], ["golem"], ["wraith", "wraith"], ["caller"], ["cinder", "cinder", "cinder"]][n.roll / 7 % 5])
			return out
		"guard":
			out["guard"] = Book.vigil(n.roll, 38.0 + 2.0 * r + 1.5 * mini(done, 6), 6 + r / 4, 25.0 + r, r)
			out.hp *= 0.80               # they come without end, and he is not free to choose his ground
			out.atk *= 0.72
			return out
		"boss":
			var lord: String = LORDS[done % LORDS.size()][0]
			out.waves = [[{"elder": "“这条路，十二年前我也走过。”", "lu": "“又见面了。这次不必留手。”", "umb": "“雪又下起来了。”", "xie": "“孩子，你还是来了。”", "seam": "“你这个身量，我记得。”", "zu": "“累不累？影子重，我替你背一程。”", "dust": "“又是你。我还是比你多睡不着一夜。”"}[lord], [lord]]]
			out.hp *= 1.15
			if done > 0:
				out.twists = _some(1 if done < 4 else 2, n.roll)
			return out
		"elite":
			names = HARD[n.roll % HARD.size()]
			out.twists = _some(1 if done < 3 else 2, n.roll)
		_:
			var pool := NEAR if r < 3 else FAR
			names = pool[n.roll % pool.size()]
	const SAY := ["有东西跟上来了。", "它们叫来了同伴。", "最后一拨。"]
	for i in names.size():
		out.waves.append([SAY[2 if i == names.size() - 1 and i > 0 else i], names[i]])
	return out


static func _some(many: int, roll: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = roll
	var ids := Book.TWISTS.keys()
	var out := []
	while out.size() < many:
		out.append(ids.pop_at(rng.randi() % ids.size()))
	return out


## 修为 for getting past a node, and the gear that comes with it: [luck, least grade] or empty.
static func prize(n: Dictionary, done: int) -> Dictionary:
	var xp: int = {"fight": 14, "tide": 30, "guard": 30, "elite": 36, "boss": 90}.get(n.kind, 8) + 3 * int(n.row)
	var gear := []
	match n.kind:
		"tide": gear = [1.0 + 0.3 * n.row + done, 1]
		"guard": gear = [1.4 + 0.3 * n.row + done, 1]
		"elite": gear = [2.0 + 0.4 * n.row + done, 2]
		"boss": gear = [6.0 + 1.5 * done, 3]
	return {"xp": roundi(xp * (1.0 + 0.15 * done)), "gear": gear}


## From a file: anything odd and he simply is not on the road.
static func sound(raw: Variant) -> Dictionary:
	var out := NONE.duplicate(true)
	if not raw is Dictionary:
		return out
	for k: String in ["seed", "done", "got"]:
		if raw.get(k) is float or raw.get(k) is int:
			out[k] = maxi(0, int(raw[k]))
	if raw.get("on") != true or not raw.get("trail") is Array:
		return out
	var rows := map(out.seed, out.done)
	var trail := []
	for v: Variant in raw.trail:
		if not (v is float or v is int) or trail.size() >= ROWS - 1 or not int(v) in open({"trail": trail}, rows):
			return out
		trail.append(int(v))
	out.on = true
	out.trail = trail
	if raw.get("hp") is float or raw.get("hp") is int:
		out.hp = clampf(float(raw.hp), 0.05, 1.0)
	if (raw.get("next") is float or raw.get("next") is int) and int(raw.next) in open(out, rows):
		out.next = int(raw.next)
	return out
