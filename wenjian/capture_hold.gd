extends Node
## Tests of the house (stage=hold):  hold DIR SEED [pics]
## The rules first, then every page by its own buttons, everyone who lives there, and the fights in thought played by the bot.

var world: Node3D
var args: PackedStringArray
var bad: Array[String] = []
var log_: Array[String] = []
var pics := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	pics = "pics" in args
	_run()


func _check(ok: bool, what: String) -> void:
	if not ok:
		bad.append(what)


func _wait(frames: int) -> void:
	for i in frames:
		await get_tree().process_frame


func _shot(n: String) -> void:
	if pics:
		await _wait(40)
		get_viewport().get_texture().get_image().save_jpg(args[1] + "/%s.jpg" % n, 0.93)


func _run() -> void:
	seed(int(args[2]))
	_rules()
	Me.course = "tale"
	Me.d.level = 12
	Me.d.flags.merge({"ch4_done": true, "ch1_done": true, "spared": true, "gu_home": true, "mended": true, "swords": true, "blade_a": true, "c4_read": true}, true)
	Me.d.boons = ["gold", "edge", "clear", "blood", "frost", "endless", "split", "triple", "defy", "cold", "grand"]
	Me.d.bag = {"stone": 9000, "pill": 2}
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for s: String in Gear.SLOTS:
		Me.receive(Gear.make(s, 2, rng), null)
	for id: String in ["blaze", "lotus", "chain", "moon", "waves", "blink", "dragon"]:
		Arts.learn(Me.d.arts, id)
	Me.refresh()
	await _wait(120)
	await _pages()
	_people()
	await _duels()
	_way_out()
	for b in bad:
		print("SHOTS hold ERROR ", b)
	print("SHOTS hold ", "ok " if bad.is_empty() else "failed ", " | ".join(log_))
	get_tree().quit()


func _rules() -> void:
	var pieces: Array = Snd.LORDS.values() + ["boss"]
	for q: Array in Snd.SCORE.values():
		pieces.append_array(q)
	for n: String in pieces:
		_check(ResourceLoader.exists("res://audio/%s.ogg" % n), "no music " + n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var d: Dictionary = Me.FRESH.duplicate(true)
	_check(Hold.FRESH == Me.FRESH.hold, "the two fresh records differ")
	_check(Hold.sound(null) == Hold.FRESH and Hold.sound([1]) == Hold.FRESH, "an empty file")
	var odd := Hold.sound({"hall": 9.0, "forge": -2, "books": "x", "crop": 99, "bless": "none", "fought": ["lu", "lu", 4, "nobody"], "beaten": "lu", "tale": ["a", 3, "a"]})
	_check(odd.hall == 3 and odd.forge == 0 and odd.books == 0 and odd.crop == 12 and odd.bless == "" and odd.fought == ["lu"] and odd.beaten == [] and odd.tale == ["a"], "a damaged file: %s" % str(odd))
	d.bag.stone = 39
	_check(not Hold.build(d, "hall") and Hold.stones(d) == 39, "built without the money")
	d.bag.stone = 100
	_check(not Hold.build(d, "forge"), "the forge before the hall")
	_check(Hold.build(d, "hall") and Hold.stones(d) == 60 and d.hold.hall == 1, "the hall")
	_check(Hold.build(d, "forge") and not Hold.build(d, "forge"), "the forge only as far as the hall")
	d.bag.stone = 5000
	for p: String in Hold.PARTS:
		while Hold.build(d, p):
			pass
	_check(Hold.PARTS.keys().all(func(p: String) -> bool: return d.hold[p] == Hold.TOP), "everything built: %s" % str(d.hold))
	for p: String in Hold.PARTS:
		_check(Hold.PARTS[p].gives.size() == Hold.TOP, p + " says too little")
	for i in 60:
		var it := Gear.make(Gear.SLOTS[i % 4], i % 4, rng)
		var main: String = Gear.MAIN[it.slot]
		var again := Gear.recast(it, rng)
		_check(again.mods[main] >= it.mods[main] and again.grade == it.grade, "recast")
		var up := Gear.lift(it, rng)
		_check(up.grade == it.grade + 1 and it.mods.keys().all(func(k: String) -> bool: return up.mods[k] > it.mods[k]) and (up.grade < 4 or up.boon != "") and Gear._sound_one(up) == up, "lift %s -> %s" % [str(it), str(up)])
	d.hold.bless = "fire"
	d.hold.fought = ["lu"]
	var said := Hold.walked(d, true, rng)
	_check(d.hold.bless == "" and d.hold.fought == [] and d.hold.crop == 5 and said.size() == 2, "after a walk: %s" % str(said))
	Hold.walked(d, false, rng)
	_check(d.hold.crop == 5, "a broken walk ripens nothing")
	for i in 9:
		Hold.walked(d, true, rng)
	_check(d.hold.crop == 12, "the beds overflow")
	_check(Hold.act(d, "herbs", "pick", rng) != "" and int(d.bag.pill) == 12 and Hold.act(d, "herbs", "pick", rng) == "", "picking")


func _pages() -> void:
	var m: Menu = world.menu
	for p: String in Hold.PARTS:
		m.house(p)
		await _shot("page_%s_0" % p)
		for l in 3:
			if Me.d.hold[p] >= 3:
				break
			_check(Hold.build(Me.d, p), "cannot build %s %d: %s" % [p, l, Hold.hinder(Me.d, p)])
		Me.d.hold.crop = 5
		m.house(p)
		await _shot("page_%s" % p)
		if p == "yard":
			m.open("")
			continue
		var n := Hold.offers(Me.d, p).size()
		_check(n > 0, p + " offers nothing")
		for i in n:
			m._hold.at = i + 1
			var before := Hold.stones(Me.d)
			var o: Array = Hold.offers(Me.d, p)
			if i >= o.size():
				break
			m._hold._do()
			_check(Hold.stones(Me.d) == before - (int(o[i].cost) if o[i].no == "" else 0), "%s %s paid %d" % [p, o[i].id, before - Hold.stones(Me.d)])
		m.open("")
	log_.append("stones left %d" % Hold.stones(Me.d))


## Everybody is asked everything: before chapter five, after it with either ending, with many walks behind him, and in the ruin.
func _people() -> void:
	var kept: Dictionary = Me.d.duplicate(true)
	var heard := {}
	var n := _ask_all(heard)
	Me.d.trip.done = 9
	Me.d.hold.beaten = Hold.SHADES.keys()
	Me.d.flags["ch5_done"] = true
	Me.d.flags["c5_truth"] = true
	n += _ask_all(heard)
	Me.d.flags.erase("c5_truth")
	Me.d.flags["c5_lie"] = true
	n += _ask_all(heard)
	Me.d.flags["ch6_done"] = true
	Me.d.flags["c6_count"] = true
	n += _ask_all(heard)
	Me.d.flags.erase("c6_count")
	Me.d.flags["c6_meal"] = true
	n += _ask_all(heard)
	for p: String in Hold.PARTS:
		Me.d.hold[p] = 0
	n += _ask_all(heard)
	for id: String in Hearth.NODES:
		if not heard.has(id):
			bad.append("never said: " + id)
	Me.d = kept
	Me.refresh()
	log_.append("%d things said" % n)


func _ask_all(heard: Dictionary) -> int:
	var n := 0
	for who: String in Hearth.START:
		for i in 12:
			var id := Tale.toss(Tale.start(who))
			var steps := 0
			while id != "" and not id.begins_with("@") and steps < 20:
				Tale.settle(id)
				heard[id] = true
				n += 1
				steps += 1
				var q := Tale.node(id)
				id = Tale.toss(q.ask[0][1] if q.has("ask") else q.get("to", ""))
			_check(steps < 20, who + " never stops talking")
	return n


func _duels() -> void:
	var b := Bot.new()
	b.fight = world.fight
	b.skill = 0.7
	world.add_child(b)
	for id: String in Hold.SHADES:
		Me.d.hold.fought = []
		Hold.act(Me.d, "yard", id, RandomNumberGenerator.new())
		world.think_of(id)
		var t := 0.0
		var low := 1.0
		while not world.peace and t < 200.0 and not world.hero.dead:
			await get_tree().process_frame
			t += get_process_delta_time()
			low = minf(low, world.hero.hp / float(Me.s.hp))
			if pics and int(t * 60.0) == 420:
				await _shot("duel_" + id)
		log_.append("%s %.0fs %d%%%s" % [id, t, low * 100.0, " fell" if world.hero.dead else ""])
		if world.hero.dead:
			break
		_check(world.peace, id + " does not end")
		await _wait(200)
		_check(world.fight.foes.is_empty() and world.people.all(func(p: Person) -> bool: return p.visible), "the shades stay after " + id)
	b.queue_free()


func _way_out() -> void:
	if world.hero.dead:
		return
	world._told("@walk")
	_check(world.menu.page == "trip" and Me.d.trip.on, "no way out")
