class_name Tale
## Reads a chapter's data against the player's record. No pictures here.

const OPENS := ["town", "pass", "cliff", "town", "tea", "old"]          # where each chapter begins
const TITLES := ["第一章　旧账", "第二章　白伞", "第三章　封山", "第四章　纸衣", "第五章　无影", "第六章　数到一千"]


## The sword his father left unfinished, by the name he gives it.
const BLADES := [["blade_a", "归尘", "攻击加一成二"], ["blade_b", "听步", "会心加一成"], ["blade_c", "不问", "气血加一成五"]]

static var road := false            # on a walk (云游) the book is another one
static var home := false            # and so it is in the house that he builds up again


## The chapter being played: a script with START, NODES, GOALS and SIDE.
static func book() -> GDScript:
	if home:
		return Hearth
	return Road if road else books()[clampi(int(Me.d.chapter), 1, Lore.CHAPTERS) - 1]


static func books() -> Array[GDScript]:
	return [Ch1, Ch2, Ch3, Ch4, Ch5, Ch6]


## True when the chapter in hand is closed and another is written after it.
static func may_turn(d: Dictionary) -> bool:
	return int(d.chapter) < Lore.CHAPTERS and d.flags.has("ch%d_done" % int(d.chapter))


## On to the next chapter: what he carries and what he has done come along.
static func turn_page() -> String:
	Me.d.chapter = int(Me.d.chapter) + 1
	Me.d.place = OPENS[int(Me.d.chapter) - 1]
	Me.mark()
	return Me.d.place


## Opens the book at a chapter: as he stood there the first time, or, where he has never been, as one usually stands there.
static func open_at(chapter: int) -> String:
	if chapter == 1:
		Me.take_up({})
		return OPENS[0]
	if Me.marked(chapter):
		Me.take_up(Me.lying(Me.MARK % chapter))
		return Me.d.place if Me.d.place != "" else OPENS[chapter - 1]
	Me.take_up({})
	Skip.as_of(chapter - 1)
	return turn_page()


static func title() -> String:
	return TITLES[clampi(int(Me.d.chapter), 1, Lore.CHAPTERS) - 1]


static func node(id: String) -> Dictionary:
	return book().NODES[id]


## "~0.6 a b" is a throw of the dice between two nodes; anything else is itself.
static func toss(id: String) -> String:
	if not id.begins_with("~"):
		return id
	var q := id.trim_prefix("~").split(" ")
	return q[1] if randf() < float(q[0]) else q[2]


## What a line may ask for: flag, no (flags); bag, less (how much of a thing); part (how far a part of the house is built);
## with, tier (who walks beside him, and how close they are); fresh (what they have not talked about by a fire yet);
## walks (how many are behind him); told, new (what has been said in the house); beaten (in thought).
static func holds(c: Dictionary) -> bool:
	for p: String in c.get("part", {}):
		if int(Me.d.hold[p]) < int(c.part[p]):
			return false
	if int(Me.d.trip.done) < int(c.get("walks", 0)):
		return false
	if c.has("with") and (Bond.beside(Me.d) != c.with or Bond.tier(Me.d, c.with) < int(c.get("tier", 0))):
		return false
	for f: String in c.get("fresh", []):
		if f in Me.d.mates.said:
			return false
	for f: String in c.get("told", []):
		if not f in Me.d.hold.tale:
			return false
	for f: String in c.get("new", []):
		if f in Me.d.hold.tale:
			return false
	for f: String in c.get("beaten", []):
		if not f in Me.d.hold.beaten:
			return false
	for f: String in c.get("flag", []):
		if not Me.d.flags.has(f):
			return false
	for f: String in c.get("no", []):
		if Me.d.flags.has(f):
			return false
	for k: String in c.get("bag", {}):
		if int(Me.d.bag.get(k, 0)) < int(c.bag[k]):
			return false
	for k: String in c.get("less", {}):
		if int(Me.d.bag.get(k, 0)) >= int(c.less[k]):
			return false
	return true


static func first(list: Array) -> String:
	for q: Array in list:
		if holds(q[0]):
			return q[1]
	return ""


static func start(who: String) -> String:
	return first(book().START.get(who, []))


## What a node does to the record once its words have been read. Returns the lines to show for it.
static func settle(id: String) -> Array[String]:
	var n: Dictionary = book().NODES[id]
	var out: Array[String] = []
	if home and not id in Me.d.hold.tale:
		Me.d.hold.tale.append(id)
	for k: String in n.get("take", {}):
		Me.d.bag[k] = maxi(0, int(Me.d.bag.get(k, 0)) - int(n.take[k]))
	for k: String in n.get("give", {}):
		Me.d.bag[k] = int(Me.d.bag.get(k, 0)) + int(n.give[k])
		out.append("得到　%s" % Lore.ITEMS[k][0] + ("×%d" % n.give[k] if int(n.give[k]) > 1 else ""))
	for f: String in n.get("set", []):
		Me.d.flags[f] = true
	if "mended" in n.get("set", []):
		out.append("问尘　攻击加一成五")
	for q: Array in BLADES:
		if q[0] in n.get("set", []):
			out.append("%s　%s" % [q[1], q[2]])
	if n.has("bond"):
		Me.d.mates.said.append(id)
		if Bond.grow(Me.d, n.bond):
			out.append("%s　%s" % [Bond.MATES[Me.d.mates.with].name, Bond.TIERS[Bond.tier(Me.d, Me.d.mates.with)]])
	if n.has("xp"):
		Me.gain(n.xp)
		out.append("修为　+%d" % n.xp)
	if n.has("book"):
		var rng := RandomNumberGenerator.new()
		rng.randomize()
		var b := Arts.found(Me.d.arts, rng)
		if b.is_empty():
			Me.gain(80)
			out.append("都读过了　修为　+80")
		else:
			var deep := Arts.learn(Me.d.arts, b.art)
			out.append("秘籍　%s%s" % [Arts.ALL[b.art].name, "" if deep == 1 else "　第%s重" % Hud.han(deep)])
	if n.has("gear"):
		var rng := RandomNumberGenerator.new()
		rng.randomize()
		var it := Gear.found(float(n.gear[0]), int(n.gear[1]), rng)
		Me.receive(it, null)
		out.append("得到　%s（%s）" % [Gear.title(it), Boons.GRADE[it.grade]])
	var b: String = n.get("boon", "")
	if b == "heart":
		b = heart()
	if b != "" and not Me.has(b):
		Me.d.boons.append(b)
		out.append("改命　%s" % Boons.ALL[b].name)
	Me.refresh()
	Me.write()
	return out


## The answers given to the drunk Taoist, most frequent first; ties go to the last answer.
static func heart() -> String:
	var got: Array = Me.d.flags.get("heart", [])
	var best := "origin"
	var most := 0
	for k: String in got:
		if got.count(k) >= most:
			most = got.count(k)
			best = k
	return best


static func answer(a: Array) -> void:
	if a.size() > 3:
		var h: Array = Me.d.flags.get("heart", [])
		h.append(a[3])
		Me.d.flags["heart"] = h


## Every way through every node must end, and every name must exist. Used by the tests.
static func faults() -> Array[String]:
	var bad: Array[String] = []
	if books().size() != Lore.CHAPTERS or TITLES.size() != Lore.CHAPTERS:
		bad.append("chapters do not add up")
	for b: GDScript in books() + [Road, Hearth]:
		bad.append_array(_faults(b))
	return bad


## Where a way may lead: both ends of a throw of the dice.
static func _ends(to: String) -> Array:
	return Array(to.trim_prefix("~").split(" ").slice(1)) if to.begins_with("~") else [to]


static func _faults(from: GDScript) -> Array[String]:
	var bad: Array[String] = []
	for who: String in from.START:
		for q: Array in from.START[who]:
			for id: String in _ends(q[1]):
				if not from.NODES.has(id):
					bad.append("start %s -> %s" % [who, id])
		if not (from.START[who][-1][0] as Dictionary).is_empty():
			bad.append("%s may have nothing to say" % who)
	var seen := {}
	for id: String in from.NODES:
		var n: Dictionary = from.NODES[id]
		for s: Array in n.say:
			if not Lore.NAMES.has(s[0]):
				bad.append("%s speaker %s" % [id, s[0]])
		var on := [n.get("to", "")]
		for a: Array in n.get("ask", []):
			on.append_array(_ends(a[1]))
		if n.has("ask") and n.ask.all(func(a: Array) -> bool: return a.size() > 2 and not (a[2] as Dictionary).is_empty()):
			bad.append("%s may have no answer" % id)
		for t: String in on:
			seen[t] = true
			if t != "" and not t.begins_with("@") and not from.NODES.has(t):
				bad.append("%s -> %s" % [id, t])
		for k: String in n.get("give", {}).keys() + n.get("take", {}).keys():
			if not Lore.ITEMS.has(k):
				bad.append("%s item %s" % [id, k])
		var b: String = n.get("boon", "")
		if b != "" and b != "heart" and not Boons.ALL.has(b):
			bad.append("%s boon %s" % [id, b])
	for who: String in from.START:
		for q: Array in from.START[who]:
			for id: String in _ends(q[1]):
				seen[id] = true
	for id: String in from.NODES:
		if not seen.has(id):
			bad.append("never reached: %s" % id)
	return bad
