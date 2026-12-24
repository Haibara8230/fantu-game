class_name Skip
## The record as it usually stands when a chapter has just been closed. For a reader who opens the book in the middle, and for the tests.
## `kind`: 1 where he spared people, 0 where he did not.

const BOONS := [
	["gold", "edge", "leech"],
	["gold", "edge", "leech", "clear", "blood", "frost", "endless"],
	["gold", "edge", "clear", "blood", "frost", "endless", "split", "triple", "defy", "cold", "grand"],
	["gold", "edge", "clear", "blood", "frost", "endless", "split", "triple", "defy", "cold", "grand", "thread", "borrow"],
	["gold", "edge", "clear", "blood", "frost", "endless", "split", "triple", "defy", "cold", "grand", "thread", "borrow", "name", "still"]]
const LEVEL := [5, 8, 11, 13, 15]
const GEAR := [-1, 2, 3, 3, 4]
const SEED := [0, 5, 7, 7, 9]


static func as_of(n: int, kind := 1) -> void:
	var d: Dictionary = Me.d
	d.chapter = n
	d.level = LEVEL[n - 1]
	d.boons = (BOONS[n - 1] as Array).filter(func(b: String) -> bool: return Boons.ALL.has(b))
	d.bag = [
		{"token": 1, "pill": 2, "herb": 1, "charm": 1},
		{"token": 1, "pill": 2, "half": 1, "knot": 1, "charm": 1, "white": 1},
		{"token": 1, "pill": 3, "half": 1, "knot": 1, "charm": 1, "white": 1, "stone": 300}][mini(n, 3) - 1]
	d.flags = {"swords": true, "mended": true}
	for i in n:
		d.flags["ch%d_done" % (i + 1)] = true
	if n == 1:
		d.flags["spared"] = true
	elif n == 2:
		d.flags.merge({"spared": true, "believed": true, "han_owned": true})
	else:
		d.flags["gu_home"] = true
		d.flags.merge({"spared": true, "believed": true, "let_go": true} if kind == 1 else {"killed": true, "refused": true, "sealed": true})
	if n >= 4:
		d.flags.merge({"blade_a": true, "c4_read": true})
	if n >= 5:
		d.flags["c5_truth" if kind == 1 else "c5_lie"] = true
	if GEAR[n - 1] >= 0:
		var rng := RandomNumberGenerator.new()
		rng.seed = SEED[n - 1]
		for s: String in Gear.SLOTS:
			Me.receive(Gear.make(s, GEAR[n - 1], rng), null)
	Me.refresh()
