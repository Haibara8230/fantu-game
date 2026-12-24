extends Node
## Pictures for review:  -- still DIR   or   -- film DIR
var world: Node3D
var args: PackedStringArray
var t := 0.0
var f := 0
var i := 0
var did := {}
const LONG_STAY := 260.0
const VIEWS := [["wide", Vector3(0, 0.0, 0.6), 34.0], ["play", Vector3(-0.6, 0.7, 0.6), 21.0], ["stele", Vector3(2.4, 0.9, -1.4), 13.0], ["near", Vector3.INF, 7.0]]


func _ready() -> void:
	for a in args:
		if a.begins_with("fine="):
			Me.d.fine = int(a.trim_prefix("fine="))
			Fine.apply.call_deferred(world, Me.d.fine)
	Lessons.off = not "lessons" in args
	process_mode = Node.PROCESS_MODE_ALWAYS      # the pause page must not stop the camera man
	if args[0] == "hold":
		var h: Node = load("res://capture_hold.gd").new()
		h.world = world
		h.args = args
		add_child(h)
		set_process(false)


func _process(delta: float) -> void:
	f += 1
	t += delta
	if args[0] in ["still", "film", "check"] and f == 1:
		world.fight.hud.clean = args[0] != "check"
	if args[0] in ["battle", "sim"]:
		_battle(delta)
	elif args[0] == "run":
		_run()
	elif args[0] == "save":
		_save()
	elif args[0] == "tale":
		_tale()
	elif args[0] == "arts":
		_all_arts(delta)
	elif args[0] == "fire":
		_fire()
	elif args[0] == "vigil":
		_vigil()
	elif args[0] == "trip":
		_trip()
	elif args[0] == "ordeal":
		_ordeal()
	elif args[0] == "stroll":
		_stroll()
	elif args[0] == "talk":
		_talk()
	elif args[0] == "models":
		_models()
	elif args[0] == "look":
		_look()
	elif args[0] == "keys":
		_keys()
	elif args[0] == "menus":
		_menus()
	elif args[0] == "check":
		_check()
	elif args[0] == "perf":
		if f == 1:
			DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
		world.hero.script_dir = Vector3(sin(t), 0, cos(t))
		if t > 3.0:
			i += 1
			did["t"] = float(did.get("t", 0.0)) + delta
			did["w"] = maxf(did.get("w", 0.0), delta)
		if t > 11.0:
			print("SHOTS mean fps %.1f, worst frame %.1f ms" % [i / float(did["t"]), float(did["w"]) * 1000.0])
			get_tree().quit()
	elif args[0] == "still":
		world.hero.script_dir = Vector3.ZERO
		if i < VIEWS.size():
			world.cam.set_meta("fixed", true)
			var v: Array = VIEWS[i]
			if v[0] == "near":
				world.hero.position = Vector3(-1.3, 0, 1.5)
			world.aim(world.hero.position + Vector3(0.3, 0.8, 0) if v[1] == Vector3.INF else v[1], v[2])
		if f % 40 == 39 and i < VIEWS.size():
			get_viewport().get_texture().get_image().save_png(args[1] + "/" + VIEWS[i][0] + ".png")
			i += 1
		if i >= VIEWS.size():
			print("SHOTS ", i, " fps ", Engine.get_frames_per_second())
			get_tree().quit()
	else:
		_film()


## The whole fight, played by the bot. `sim DIR SKILL SEED` only reports; `battle DIR SKILL SEED EVERY` also saves pictures.
func _battle(delta: float) -> void:
	var fi: Fight = world.fight
	if f == 1:
		seed(int(args[3]) if args.size() > 3 else 1)
		var b := Bot.new()
		b.fight = fi
		b.skill = float(args[2]) if args.size() > 2 else 0.8
		world.add_child(b)
		var from := int(args[5]) if args.size() > 5 else 1
		for q in from - 1:
			Me.d.level = mini(q + 1, 9)
			var rng := RandomNumberGenerator.new()
			rng.seed = q + int(args[3])
			Me.d.boons.append(Boons.offer(Me.d.boons, q, rng)[0])
		Me.refresh()
		world.hero.hp = Me.s.hp
		world.enter(from)
		if args[0] == "sim":
			fi.snd.process_mode = Node.PROCESS_MODE_DISABLED
	if args[0] == "battle" and world.hero.move.get("id", "") == "slash3" and world.hero.busy > 0.0 and int(did.get("spin", -99)) < i - 12:
		did["spin"] = i
		print("SHOTS spin at ", i)
	if args[0] == "battle" and int(args[4]) >= 1000 and fi.state == "fight":
		# no pictures: how fast it runs, all in all and with the most on the stone
		if f == 3:
			DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
		var full := "crowd" if fi.foes.size() >= 14 else "few"
		var now := Time.get_ticks_usec()
		var dt := (now - int(did.get("tick", now))) / 1e6
		did["tick"] = now
		did[full + "_n"] = int(did.get(full + "_n", 0)) + 1
		did[full + "_t"] = float(did.get(full + "_t", 0.0)) + dt
		did[full + "_w"] = maxf(did.get(full + "_w", 0.0), dt)
	if args[0] == "battle" and f > 2 and f % int(args[4]) == 0:
		get_viewport().get_texture().get_image().save_jpg(args[1] + "/%04d.jpg" % i, 0.95)
		i += 1
	if fi.state in ["won", "lost"]:
		did["end"] = float(did.get("end", 0.0)) + delta
	if float(did.get("end", 0.0)) > 3.0 or t > 170.0:
		var y := fi.tally
		for q: String in ["few", "crowd"]:
			if did.has(q + "_n"):
				print("SHOTS %s: %.0f fps, worst %.0f ms" % [q, int(did[q + "_n"]) / float(did[q + "_t"]), float(did[q + "_w"]) * 1000.0])
		print("SHOTS trial %d %s %s" % [fi.trial, Realm.title(Me.d.level), " ".join(Me.d.boons)])
		print("SHOTS %s wave %d clock %.0f hp %.0f hits %d crit %d dodged %d taken %.0f pictures %d" % [fi.state, fi.wave, fi.clock, fi.hero.hp, y.hits, y.crits, y.dodged, y.taken, i])
		get_tree().quit()


## Drives the real keys and watches that nobody leaves the stone or walks through a pillar.
func _check() -> void:
	var h: Hero = world.hero
	var keys := [KEY_D, KEY_S, KEY_A, KEY_W]
	var k := int(t / 1.6)
	if k != i or f == 1:
		for q: int in keys:
			_key(q, false)
		i = k
		if k < 12:
			_key(keys[(k * 3 + k / 4) % 4], true)
			_key(keys[(k * 3 + k / 4 + 1) % 4], k % 2 == 0)
		did["from"] = h.position
	if f % 97 in [0, 24]:
		_key(KEY_J, true)
		_key(KEY_J, false)
	if f % 211 == 0:
		_key(KEY_SPACE, true)
		_key(KEY_SPACE, false)
	did["far"] = maxf(did.get("far", 0.0), h.position.distance_to(did["from"]))
	did[h.anim.current_animation] = true
	var l: Vector3 = world.ground.to_local(h.position)
	var bad: bool = absf(l.x) > 5.0 or absf(l.z) > 5.0 or not h.position.is_finite()
	for s: Vector3 in world.solids:
		if Vector2(h.position.x - s.x, h.position.z - s.y).length() < s.z:
			bad = true
	if bad:
		did["bad"] = int(did.get("bad", 0)) + 1
	if t > 19.0:
		print("SHOTS check: moved %.1f m at most, frames out of bounds %d, clips seen %s" % [did["far"], did.get("bad", 0), ["idle", "run", "slash1", "slash2", "dodge"].filter(func(n: String) -> bool: return did.has(n))])
		get_tree().quit()


func _key(code: int, down: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = code
	e.keycode = code
	e.pressed = down
	Input.parse_input_event(e)


func _film() -> void:
	var h: Hero = world.hero
	# round the formation, past the stele, strike twice, slip back
	var way := [[0.5, Vector3.ZERO], [2.3, Vector3(1, 0, -0.42)], [3.35, Vector3(0.75, 0, 1.0)], [4.7, Vector3(-1, 0, 0.35)], [5.6, Vector3(-0.3, 0, -1)], [6.4, Vector3(1, 0, -0.1)], [99.0, Vector3.ZERO]]
	for w: Array in way:
		if t < w[0]:
			h.script_dir = w[1]
			break
	for s: Array in [[6.55, "a"], [7.15, "b"]]:
		if t > s[0] and not did.has(s[1]):
			did[s[1]] = true
			h.aim = h.position + Vector3(sin(h.facing), 0, cos(h.facing)) * 3.0
			h.act("slash")
	if t > 8.35 and not did.has("d"):
		did["d"] = true
		h.act("dodge")
	if f > 2:
		get_viewport().get_texture().get_image().save_jpg(args[1] + "/%04d.jpg" % i, 0.95)
		i += 1
	if t > 9.6:
		print("FILM ", i)
		get_tree().quit()


## The real course of play: trial after trial, breakthroughs and choices included, until the bot falls.
## run DIR SKILL SEED LIMIT
func _run() -> void:
	var fi: Fight = world.fight
	if f == 1:
		seed(int(args[3]))
		var b := Bot.new()
		b.fight = fi
		b.skill = float(args[2])
		world.add_child(b)
		fi.snd.process_mode = Node.PROCESS_MODE_DISABLED
		did["log"] = []
		world.enter(1)
	if world.menu.page == "choose":
		if world.menu.cards.size() != 3 or world.menu.cards.any(func(c: String) -> bool: return c in Me.d.boons):
			print("SHOTS ERROR bad offer ", world.menu.cards)
		var pick: String = world.menu.cards[randi() % world.menu.cards.size()]
		world.menu.page = ""
		world.menu.chosen.emit(pick)
	elif fi.state in ["won", "lost"] and fi.hud._end_t > 1.0 and not world.quiet():
		did.log.append("%d:%ds,%d%%" % [fi.trial, fi.clock, 100.0 * fi.hero.hp / float(Me.s.hp)])
		if fi.state == "lost" or fi.trial >= int(args[4]):
			print("SHOTS run ended %s at trial %d, %s, %s | %s" % [fi.state, fi.trial, Realm.title(Me.d.level), " ".join(Me.d.boons), " ".join(did.log)])
			get_tree().quit()
			return
		var was := fi.trial
		world.after(true)
		if not world.quiet() and fi.trial != was + 1:
			print("SHOTS ERROR did not go on from ", was)
	if t > 1500.0:
		print("SHOTS ERROR run stuck in trial %d wave %d state %s" % [fi.trial, fi.wave, fi.state])
		get_tree().quit()


## Every art once, on three posts that do not move: what it deals, in shares of attack. Then all again with every boon.
##   arts DIR [only=ID] [shoot]
func _all_arts(delta: float) -> void:
	var fi: Fight = world.fight
	var h: Hero = world.hero
	if f == 1:
		seed(3)
		did = {"at": -1, "round": 0, "log": [], "bad": [], "t": 0.0, "end": 0.0}
		fi.state = "roam"
		world.peace = false
		h.script_dir = Vector3.ZERO
		fi.snd.process_mode = Node.PROCESS_MODE_DISABLED
		var ids := Arts.ALL.keys()
		for a in args:
			if a.begins_with("only="):
				ids = Array(a.trim_prefix("only=").split(","))
		did["ids"] = ids
		return
	did.t += delta
	var ids: Array = did.ids
	if "shoot" in args and did.at >= 0 and f % 2 == 0:
		get_viewport().get_texture().get_image().save_jpg(args[1] + "/art_%s_%03d.jpg" % [ids[did.at], int(did.t * 30.0)], 0.9)
	if did.t < did.end:
		if did.at >= 0:
			var id: String = ids[did.at]
			var slot: String = Arts.ALL[id].slot
			if slot == "slash":
				h.act("slash")
			if id == "guard" and did.t > 0.25 and not did.has("struck"):
				did["struck"] = true
				var hp := h.hp
				fi.hurt_hero(fi.foes[0], 1.0, fi.foes[0].position)
				if h.hp < hp:
					did.bad.append("the wall let a blow through")
		return
	if did.at >= 0:
		var id: String = ids[did.at]
		var part: float = float(fi.tally.dealt) / float(Me.s.atk)
		did.log.append("%s %.1f" % [id, part])
		if part < 0.5 and not id in ["dodge", "blink"]:
			did.bad.append("%s does nothing" % id)
		if id == "blink" and h.position.distance_to(did.from) < 2.0:
			did.bad.append("blink goes nowhere")
	did.at += 1
	did.erase("struck")
	if did.at >= ids.size():
		print("SHOTS arts ", "bare  " if did.round == 0 else "boons ", " | ".join(did.log))
		did.log = []
		did.round += 1
		did.at = 0
		if did.round > 1 or "shoot" in args:
			for b: String in did.bad:
				print("SHOTS ERROR ", b)
			get_tree().quit()
			return
		Me.d.boons = ["nine", "return", "split", "grand", "shade", "twice", "borrow", "wave", "triple"]
		Me.refresh()
	for x in fi.foes:
		x.queue_free()
	fi.foes.clear()
	var id: String = ids[did.at]
	var slot: String = Arts.ALL[id].slot
	Me.d.arts = {"known": {id: 1}, "on": {slot: id}}
	h.position = world.hold_in(Vector3(-2.2, 0, 1.0))
	h.facing = PI * 0.5
	for q: Array in [[0.4, 0.8], [1.6, -0.6], [1.7, 2.2]]:
		var s := fi.spawn("wolf" if "shoot" in args else "lock", Vector3(q[0], 0, q[1]))
		s.hp = 9e6
		s.full = 9e6
		s.go("idle")
		if "shoot" in args:
			s.chill = 0.0
			s.data = s.data.merged({"run": 0.0, "prowl": 0.0}, true)
			s.atk = 0.0
	fi.hud.boss = null
	h.aim = Vector3(0.4, 0, 0.8)
	h.cool = {}
	h.qi = 100.0
	h.will = 100.0
	h.busy = 0.0
	h.hold = 0.0
	fi.tally.dealt = 0.0
	did["from"] = h.position
	did.t = 0.0
	did.end = {"slash": 3.0, "array": 4.5, "dodge": 1.6}.get(slot, 3.6)
	if id in ["orbit", "hush"]:
		did.end = 8.8
	if not h.act(slot):
		did.bad.append("%s will not start" % id)


## Writing and reading the record, whole and damaged.
func _save() -> void:
	var bad := []
	# never on the player's own record
	if not OS.get_user_data_dir().contains("capture"):
		print("SHOTS save ERROR wrong folder ", OS.get_user_data_dir())
		get_tree().quit()
		return
	Me.keep = true
	Me.d.level = 3
	Me.d.xp = 77
	Me.d.boons = ["frost", "gold"]
	Me.d.trial = 4
	Me.d.music = 0.3
	Me.write()
	Me.d = Me.FRESH.duplicate(true)
	Me.read()
	if Me.d.level != 3 or Me.d.xp != 77 or Me.d.boons != ["frost", "gold"] or Me.d.trial != 4 or not is_equal_approx(Me.d.music, 0.3):
		bad.append("round trip")
	Me.write()
	Me.read()
	if Me.d.level != 3:
		bad.append("second write")
	for raw: Variant in [null, [], "x", {}, {"level": -5, "boons": ["nope", 3], "xp": "many"}, {"level": 999, "music": 40, "flags": []}]:
		var s: Dictionary = Me.sound(raw)
		if s.level < 0 or s.level >= Realm.STAGES.size() or not s.boons.is_empty() or not s.xp is int or s.music > 1.0 or not s.flags is Dictionary:
			bad.append("damaged %s" % str(raw))
	var arts := Arts.sound({"known": {"lotus": 9, "nope": 2, "moon": "x"}, "on": {"rain": "lotus", "cleave": "moon", "array": "lotus"}})
	if arts != {"known": {"lotus": 5}, "on": {"rain": "lotus"}} or Arts.sound([]) != Arts.fresh() or Arts.sound({"on": {"rain": "chain"}}) != Arts.fresh():
		bad.append("arts %s" % str(arts))
	Me.begin_again()
	if Me.d.level != 0 or not Me.d.boons.is_empty() or not is_equal_approx(Me.d.music, 0.3):
		bad.append("begin again")
	bad.append_array(_trade())
	bad.append_array(_wardrobe())
	bad.append_array(_pages())
	print("SHOTS save ", "ok" if bad.is_empty() else "ERROR " + str(bad))
	get_tree().quit()


## Turning back to another chapter and forward again: nothing may be lost, and the settings stay.
func _pages() -> Array:
	var bad := []
	for p: String in ["user://tale.json", Me.LAST, Me.MARK % 2, Me.MARK % 3, Me.MARK % 5]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)
	Me.use("tale")
	Me.begin_again()
	Skip.as_of(1)
	Me.d.bag["pill"] = 7
	Me.d.ease = 2
	Me.d.learnt = ["walk", "slash"]
	Me.write_own()
	if Tale.turn_page() != "pass" or not Me.marked(2):
		bad.append("chapter two left no mark")
	Me.d.level = 9
	Me.d.place = "yard"
	Me.write()
	if Tale.open_at(5) != "tea" or Me.d.level != Skip.LEVEL[3] or not Me.marked(5) or Me.d.ease != 2:
		bad.append("chapter five from nothing")
	if Me.lying(Me.LAST).get("level", 0) != 9:
		bad.append("what was in hand is lost")
	if Tale.open_at(2) != "pass" or int(Me.d.bag.pill) != 7 or Me.d.level != Skip.LEVEL[0]:
		bad.append("chapter two is not as it was")
	if Tale.open_at(1) != "town" or Me.d.level != 0 or int(Me.d.chapter) != 1 or Me.d.learnt != ["walk", "slash"]:
		bad.append("chapter one from the start")
	if Me.lying(Me.LAST).get("chapter", 0) != 2:
		bad.append("the last one should be chapter two")
	Me.take_up(Me.lying(Me.LAST))
	if int(Me.d.chapter) != 2 or int(Me.d.bag.pill) != 7:
		bad.append("back to the last one")
	Me.d.ease = 0
	Me.d.learnt = []
	Me.read_own()
	if Me.d.ease != 2 or Me.d.learnt != ["walk", "slash"]:
		bad.append("settings file")
	for raw: Variant in [{"ease": 77, "fine": -3, "learnt": [3, "walk", "nope"], "shake": 4}, {"learnt": "x"}]:
		var s: Dictionary = Me.sound(raw)
		if not s.ease in [0, 1, 2] or not s.fine in [0, 1, 2] or not s.shake is bool or not s.learnt in [["walk"], []]:
			bad.append("damaged settings %s" % str(raw))
	DirAccess.remove_absolute(Me.OWN)
	return bad


## Title, fight, pause, settings and back again, by the real keys.
func _keys() -> void:
	const STEPS := [
		["title", KEY_UP], ["title", KEY_DOWN], ["title", KEY_DOWN], ["title", KEY_ENTER], ["chapters", KEY_DOWN], ["chapters", KEY_ESCAPE], ["title", KEY_DOWN], ["title", KEY_DOWN], ["title", KEY_ENTER], ["", KEY_ESCAPE], ["pause", KEY_S], ["pause", KEY_ENTER],
		["settings", KEY_LEFT], ["settings", KEY_ESCAPE], ["pause", KEY_ESCAPE], ["", KEY_C], ["self", KEY_C], ["", 0]]
	if f == 1:
		did["bad"] = []
		world.menu.open("title")
	if f % 20 != 10:
		return
	if t > 20.0:
		print("SHOTS keys ERROR stuck at step ", i)
		get_tree().quit()
	var s: Array = STEPS[i]
	var stopped: bool = s[0] in ["pause", "settings", "self"]
	if world.menu.page != s[0] or get_tree().paused != stopped:
		did.bad.append("step %d: page '%s' instead of '%s', paused %s" % [i, world.menu.page, s[0], get_tree().paused])
	if i == 9 and (world.fight.state != "fight" or world.fight.trial != 1):
		did.bad.append("no fight after Enter")
	if i == 13 and not is_equal_approx(Me.d.music, 0.6):
		did.bad.append("music did not change: %s" % Me.d.music)
	if s[1] != 0:
		_key(s[1], true)
		_key(s[1], false)
	i += 1
	if i >= STEPS.size():
		print("SHOTS keys ", "ok" if did.bad.is_empty() else "ERROR " + str(did.bad))
		get_tree().quit()


func _menus() -> void:
	const PAGES := ["title", "settings", "chapters", "pause", "choose", "self", "worn", "road", "company", "full", "bag", "arts", "won"]
	if f % 260 == 1 and i < PAGES.size():
		get_tree().paused = false
		Me.d.best = 6
		Me.d.trial = 6
		Me.d.level = 4
		Me.d.boons = ["frost", "gold", "nine"]
		match PAGES[i]:
			"self":
				world.fight.state = "roam"
				Me.course = "tale"
				Me.d.flags = {"mended": true}
				Me.d.bag = {"pill": 2, "charm": 1, "herb": 1, "token": 1}
				Me.d.boons = ["frost", "gold", "nine", "burn", "defy"]
				Me.refresh()
				world.menu.open("self")
			"company":
				Me.d.trip = {"on": true, "seed": 5, "trail": [], "next": -1, "hp": 1.0, "done": 1, "got": 0}
				Me.d.flags.merge({"ch4_done": true, "spared": true})
				Me.d.hold.merge({"hall": 2, "yard": 2}, true)
				Me.d.mates = {"with": "umb", "bond": {"umb": 44}, "said": [], "used": false}
				world.menu.open("trip")
			"road":
				Me.d.trip = {"on": true, "seed": 5, "trail": [], "next": -1, "hp": 0.72, "done": 1, "got": 0}
				var rows := Trip.map(5, 1)
				for n in 4:
					var may := Trip.open(Me.d.trip, rows)
					Me.d.trip.trail.append(may[n % may.size()])
				Me.d.bag.stone = 86
				world.menu.open("trip")
			"full":
				Me.course = "tale"
				Me.d.boons = Boons.ALL.keys().slice(0, 17)
				Me.d.flags.mended = true
				Me.d.bag = {"token": 1, "charm": 1, "pill": 3, "stone": 120, "coin": 1, "knot": 1, "half": 1, "white": 1, "herb": 1, "temper": 2}
				world.menu._leaf = 0
				world.menu.open("self")
			"bag":
				world.menu.open("self")
				world.menu._leaf = 3
			"arts":
				Me.d.arts = {"known": {"lotus": 3, "moon": 1, "dragon": 2, "blink": 1, "blaze": 4, "chain": 1, "seal": 2, "rope": 1, "gourd": 1}, "on": {"rain": "lotus", "array": "dragon", "relic": "seal"}}
				world.menu.open("self")
				world.menu._leaf = 1
				world.menu._arts.row = 5
				world.menu._arts.ready()
			"worn":
				var rng := RandomNumberGenerator.new()
				rng.seed = 8
				Me.d.gear = Gear.empty()
				for n in 19:
					Me.receive(Gear.make(Gear.SLOTS[n % 4], [2, 4, 1, 3, 5, 0, 3, 2][n % 8], rng), null)
				world.menu.open("self")
				world.menu._leaf = 2
				world.menu._worn.at = 4
			"choose": world.menu.offer(["split", "burn", "thunder"])
			"won":
				world.menu.open("")
				world.fight.trial = 6
				world.fight.gained = 96
				world.fight.state = "won"
				Me.d.xp = 120
				world.fight.hud.finish(true)
			"settings":
				world.menu.open("settings")
			_: world.menu.open(PAGES[i])
	if f % 260 == 259 and i < PAGES.size():
		get_viewport().get_texture().get_image().save_jpg(args[1] + "/" + PAGES[i] + ".jpg", 0.95)
		i += 1
		if i == PAGES.size():
			print("SHOTS menus ", i)
			get_tree().quit()


## Views of a place:  look DIR stage=town   (x, z along the place, distance)
func _look() -> void:
	var at: Array = {"old": [[0.0, 1.0, 20.0], [-7.0, 0.6, 14.0], [-4.4, -2.4, 13.0], [6.4, -2.0, 14.0], [5.0, 1.2, 16.0], [-7.0, 3.0, 14.0]], "grave": [[-6.0, 2.6, 20.5], [0.4, 0.6, 20.5], [6.4, 2.4, 18.0], [0.4, -3.4, 15.0], [0.0, 2.0, 27.0]], "core": [[0.0, 5.0, 21.0], [0.0, 1.6, 14.0], [5.0, -3.0, 17.0], [-5.0, -2.0, 17.0], [0.0, 1.0, 27.0]], "town": [[-13.0, 0.0, 19.0], [-5.0, 0.0, 19.0], [2.0, 0.0, 19.0], [9.0, 0.0, 19.0], [14.0, 0.0, 19.0], [1.0, 1.0, 9.0], [0.0, 0.0, 34.0]], "terrace": [[4.4, -4.2, 17.5], [3.9, 2.6, 17.5], [-3.9, -3.9, 17.5], [3.4, -1.9, 17.5]], "wood": [[-21.0, 0.0, 18.5], [12.0, 0.0, 18.5], [-9.0, 0.0, 18.5], [5.0, 0.0, 18.5], [18.0, -1.0, 18.5], [23.5, -2.0, 14.0]]}.merged({"tea": [[-6.0, 2.0, 19.5], [0.0, 0.0, 19.5], [6.0, 1.0, 19.5], [-1.0, -2.6, 11.0], [0.0, 0.0, 32.0]], "salt": [[-1.0, 4.0, 20.0], [-4.6, -1.0, 20.0], [4.8, -1.0, 20.0], [0.0, 1.0, 12.0], [0.0, 0.0, 36.0]], "heaven": [[-1.6, 3.6, 20.5], [0.0, -1.0, 20.5], [6.0, 0.0, 20.5], [0.0, -1.6, 12.0], [0.0, 0.0, 34.0]]}).merged({"pass": [[0.0, 6.0, 19.0], [0.0, 1.0, 19.0], [0.0, -4.0, 19.0], [5.0, 2.0, 13.0], [0.0, 0.0, 30.0]], "yard": [[-7.0, 2.4, 19.5], [-1.0, -2.0, 19.5], [6.0, -2.0, 19.5], [9.0, 3.0, 19.5], [-7.5, -3.0, 12.0], [0.0, 0.0, 32.0]], "pool": [[0.0, 4.5, 18.5], [0.4, -2.2, 18.5], [-5.0, 0.0, 18.5], [5.0, 0.0, 18.5], [0.4, -2.2, 10.0]], "cliff": [[-16.0, 0.5, 19.0], [-7.2, 0.0, 19.0], [0.5, 0.5, 19.0], [7.0, 0.0, 19.0], [15.0, 0.5, 19.0], [0.0, 0.0, 34.0]], "lamps": [[0.0, 3.6, 18.5], [-5.0, 0.0, 18.5], [5.0, 0.0, 18.5], [0.0, -1.0, 11.0], [0.0, 0.0, 26.0]], "home": [[-1.0, 3.6, 19.0], [-5.0, -1.0, 19.0], [4.6, -1.6, 19.0], [3.0, -2.6, 10.0], [0.0, 0.0, 30.0]], "hold": [[0.0, 2.0, 20.5], [-6.0, -1.0, 20.5], [6.0, -1.0, 20.5], [5.4, 2.4, 20.5], [0.0, -1.0, 34.0]], "ferry": [[-4.6, 3.0, 19.5], [0.4, 0.0, 19.5], [6.6, 0.4, 19.5], [0.4, -2.0, 11.0], [0.0, 0.0, 32.0]], "peak": [[0.0, 5.0, 20.0], [0.0, -1.5, 20.0], [-5.0, 0.0, 20.0], [5.0, 0.0, 20.0], [0.0, 0.0, 36.0]]}).get(world_name(), [[0.0, 0.0, 18.0]])
	if f == 1:
		world.fight.state = "roam"
		world.fight.snd.process_mode = Node.PROCESS_MODE_DISABLED
		Me.course = "tale"
		if world is Snow:
			Me.d.chapter = 2
		for p: Dictionary in world.get("PACKS") if world.get("PACKS") else []:
			Me.d.flags[p.flag] = true
	if f % 40 == 5 and i < at.size():
		world.hero.position = world.inside(world.ground.to_global(Vector3(at[i][0], 0, at[i][1])))
		world.cam_dist = at[i][2]
		world.focus = world._look()
	if f % 40 == 39 and i < at.size():
		get_viewport().get_texture().get_image().save_jpg(args[1] + "/%s%d.jpg" % [world_name(), i], 0.95)
		i += 1
		if i == at.size():
			print("SHOTS look ", world_name(), " ", i, " fps ", Engine.get_frames_per_second())
			get_tree().quit()


## A quiet walk through a place, filmed.   stroll DIR FROM_X TO_X Z CAMERA SECONDS
func _stroll() -> void:
	var a := Vector2(float(args[2]), float(args[4]))
	var b := Vector2(float(args[3]), float(args[4]))
	if f == 1:
		Me.course = "tale"
		world.fight.state = "roam"
		world.fight.snd.process_mode = Node.PROCESS_MODE_DISABLED
		world.hero.position = world.inside(world.ground.to_global(Vector3(a.x, 0, a.y)))
		world.cam_dist = float(args[5])
		world._due_in = 9999.0
		return
	var to: Vector3 = world.ground.to_global(Vector3(b.x, 0, b.y)) - world.hero.position
	to.y = 0.0
	world.hero.script_dir = to.normalized() * 0.45 if to.length() > 0.3 else Vector3.ZERO
	if f > 60 and f % 2 == 0:
		get_viewport().get_texture().get_image().save_jpg(args[1] + "/%s_%04d.jpg" % [world_name(), f], 0.93)
	if t > float(args[6]) + 2.0:
		print("SHOTS stroll done")
		get_tree().quit()


func world_name() -> String:
	return (world.get_script() as Script).resource_path.get_file().get_basename()


## The first chapter played as a player would, in one process: every place is built in turn, every talk walked
## through, every pack fought by the bot.   tale DIR SKILL SEED ENDING(0 kill, 1 spare)
func _tale() -> void:
	if get_parent() != get_tree().root:
		reparent.call_deferred(get_tree().root)
		return
	if not did.has("on"):
		did["on"] = true
		seed(int(args[3]))
		Me.course = "tale"
		Me.begin_again()
		did["bad"] = Tale.faults()
		did["log"] = []
		if args[2].begins_with("c"):                 # c4 before the skill: from chapter four on
			Skip.as_of(int(args[2][1]) - 1, int(args[4]))
			_open_place(Tale.turn_page())
		else:
			_open_place("town")
		return
	var w: Node3D = did.w
	if w == null or not is_instance_valid(w) or not w.is_inside_tree():
		return
	did["here"] = float(did.get("here", 0.0)) + get_process_delta_time()
	# clip=wood:12:8 – pictures of eight seconds from the twelfth in the wood, then stop
	for c in args:
		if c.begins_with("clip="):
			var k := c.trim_prefix("clip=").split(":")
			if did.place == k[0] and did.here > float(k[1]) and f % 2 == 0:
				get_viewport().get_texture().get_image().save_jpg(args[1] + "/%s_%04d.jpg" % [k[0], i], 0.93)
				i += 1
				if did.here > float(k[1]) + float(k[2]):
					print("SHOTS clip ", k[0], " ", i)
					get_tree().quit()
	did["low"] = minf(did.get("low", 1.0), w.hero.hp / float(Me.s.hp))
	for q: Foe in w.fight.foes:
		if is_instance_valid(q) and q.data.get("boss", false):
			did["boss_" + q.kind] = float(did.get("boss_" + q.kind, 0.0)) + get_process_delta_time()
	if w.hero.dead:
		# fallen: read the page, try again from the edge of the place
		if w.fight.hud._end == 2 and w.fight.hud._end_t > 1.0:
			did["falls"] = int(did.get("falls", 0)) + 1
			if did.falls > 6:
				_tale_over("fell seven times, last in " + did.place)
			else:
				did.log.append("fell")
				w.after(false)
				did.w = null
		return
	if did.here > (LONG_STAY if did.place != "salt" else 130.0) or t > 1300.0:
		_tale_over("stuck in %s, step %d, near %s, leaving %s, flags %s, page '%s', node '%s', foes %s" % [did.place, did.step, str(w.near), str(w._leaving), str(Me.d.flags.keys().slice(-5)), w.menu.page, w.talk.node, " ".join(w.fight.foes.map(func(q: Foe) -> String: return "%s:%s:%d%%:%.1fm" % [q.kind, q.state, 100.0 * q.hp / q.full, q.to_hero().length()]))])
		return
	if w.ordeal:
		return
	if w.menu.page == "choose":
		var pick: String = w.menu.cards[randi() % w.menu.cards.size()]
		w.menu.page = ""
		w.menu.chosen.emit(pick)
		return
	if w.talk.busy():
		did.idle = 0.0
		if w.talk.asking:
			var n: String = w.talk.node
			w.talk.at = int(args[4]) if n in ["kneel_2", "umb_live", "close_1", "after_2", "zu_after", "bs_2"] else (0 if n.begins_with("gate") or n in ["back", "door_ask", "door_in", "path_go", "down", "puppet_ask", "lu_ask", "up_go", "rack_ask", "stair_go", "gate_home", "boat_go", "out_go", "path_1", "guest_go", "bo_go", "hatch", "deep_1", "deep_go"] else (w.talk._asks.size() - 1 if n in ["shop", "pei_shop"] and randf() < 0.4 else randi() % w.talk._asks.size()))
		if ("slow=" + String(w.talk.node)) in args:
			did["hush"] = float(did.get("hush", 0.0)) + get_process_delta_time()        # let this one be read
			if did.hush < 1.6:
				return
			did.hush = 0.0
		w.talk._shown = 999.0
		w.talk._next()
		return
	if w.may_sit():
		w.sit()
		return
	if w.fight.hud._end == 3:
		if Tale.may_turn(Me.d):
			did.log.append("| %s |" % Realm.title(Me.d.level))
			_open_place(Tale.turn_page())
		else:
			_tale_over("done")
		return
	did.idle = float(did.get("idle", 0.0)) + get_process_delta_time()
	if did.idle < 0.6 or not w.fight.foes.is_empty() or w.fight.state == "fight" or did.place == "terrace":
		return
	# walk the list of errands for this place
	var todo: Array = ({"town": ["smith", "liu", "liu", "taoist", "xiaoman", "xiaoman", "man", "granny", "boat", "well", "gate"] if not Me.d.flags.has("wood_c") else ["smith", "liu", "liu", "xiaoman", "man", "gate"], "wood": ["bones", "temple", "back"], "pass": ["sweeper", "pei", "puppet", "puppet", "door"] if not Me.d.flags.has("cut_name") else ["sweeper", "pei", "door"], "yard": ["han", "heng", "heng", "lu", "lu", "tower", "han", "down"] if not Me.d.flags.has("pool_known") else ["path"], "pool": ["umbrella"], "cliff": ["pei", "stele", "cloud", "lu", "up"], "lamps": ["han", "mine", "rack", "stair", "stair"], "peak": ["xie"], "home": ["elder", "umb", "redpaper", "white", "tablets", "smalldoor", "father", "umb", "out", "out"], "ferry": ["oldtao", "queue", "line", "seam", "seam"], "tea": ["cha", "walker", "w2", "cart", "mile", "wayside", "pei", "guest", "cha", "cha", "pei", "guest", "guest", "guest", "guest", "guest"], "salt": ["rows", "xing", "xing", "cook", "shoe", "path", "path", "path", "path", "path", "path"], "heaven": ["zu"], "old": ["mother", "father2", "umb_y", "boy", ["maid", "pupil", "horse", "plaque_o"][int(args[3]) % 4], "boy", "hatch", "hatch"], "grave": ["y1", "y2", "y3", "deep", "deep"], "core": ["marks", "dust"]} as Dictionary).merged({"town": _feast_errands()} if int(Me.d.chapter) >= 4 else {}, true)[did.place]
	if did.step >= todo.size():
		return
	var who: String = todo[did.step]
	var goal := Vector3.INF
	for p: Person in w.people:
		if p.who == who:
			goal = p.global_position
	for s: Dictionary in w.spots:
		if s.who == who:
			goal = s.at
	if goal == Vector3.INF and who in ["elder", "redpaper", "umb", "white"] and did.place == "home":
		did.step += 1         # which two of these four are here depends on chapter three
		return
	if goal == Vector3.INF and did.place == "old":
		return                # the small door is a door only after that night
	var d: Vector3 = goal - w.hero.position
	d.y = 0.0
	if w.near.get("who", "") == who:
		w.hero.script_dir = Vector3.ZERO
		did.step += 1
		did.idle = 0.0
		w.talk.begin(who)
	else:
		w.hero.script_dir = _lane(w, goal) if did.place == "town" else (_along(w, goal) if did.place == "wood" else _round(w, goal))
		did["walk"] = float(did.get("walk", 0.0)) + get_process_delta_time()
		if did.walk > 60.0:
			did.bad.append("cannot reach %s in %s (stands %.1f m off, at %s, state %s, way %s)" % [who, did.place, d.length(), str(w.ground.to_local(w.hero.position).snapped(Vector3.ONE * 0.1)), w.fight.state, str(w.hero.script_dir)])
			did.walk = 0.0
			did.step += 1


## Chapter four comes to the town three times.
func _feast_errands() -> Array:
	if Me.d.flags.has("c4_blade"):
		return ["liu", "xiaogu", "xiaogu", "boat"]
	if Me.d.flags.has("c4_father"):
		return ["taoist", "smith"]
	return ["pei", "pei", "liu", "liu", "knock", "man", "xiaoman", "mom", "xiaogu", "granny", "taoist", "smith", "smith", "well", "gate"]


## Walks (云游) one after another, from the end of chapter one: every meeting is answered, every fight fought by the bot.
##   trip DIR SKILL SEED WALKS
## ordeal OUT SKILL SEED LEVEL [stage=NAME]: one tribulation from beginning to end; pictures every fourth frame unless headless
func _ordeal() -> void:
	if get_parent() != get_tree().root:
		reparent.call_deferred(get_tree().root)
		return
	if not did.has("on"):
		did["on"] = true
		seed(int(args[3]))
		did["log"] = []
		Me.course = "tale"
		Me.begin_again()
		Me.d.level = int(args[4])
		Me.d.xp = 5000
		Me.d.boons = ["edge", "gold", "clear", "blood", "triple"]
		Me.d.flags = {"ch1_done": true, "swords": true, "mended": true, "ch4_done": true}
		Me.d.trip = {"on": true, "seed": 5, "trail": [0], "next": -1, "hp": 1.0, "done": 1, "got": 0}
		Me.refresh()
		var n := "terrace"
		for c in args:
			if c.begins_with("stage="):
				n = c.trim_prefix("stage=")
		Me.next = {"tale": true}
		_open_place(n)
		return
	var w: Node3D = did.w
	did["here"] = float(did.get("here", 0.0)) + get_process_delta_time()
	if did.here < 1.0:
		return
	if not did.has("sat"):
		did["sat"] = true
		w.talk.at = 0
		w._due = ""
		w.sit()
		did["lvl"] = int(Me.d.level)
	did["low"] = minf(did.get("low", 1.0), w.hero.hp / float(Me.s.hp))
	if "why" in args and f % 20 == 0:
		print("SHOTS why %.1f %s dir %s quiet %s spots %d busy %.2f" % [did.here, w.hero.position, w.hero.script_dir, w.quiet(), w.ordeal.spots.size() if w.ordeal else -1, w.hero.busy])
	if DisplayServer.get_name() != "headless" and f % 4 == 0:
		get_viewport().get_texture().get_image().save_jpg(args[1] + "/o_%04d.jpg" % i, 0.92)
		i += 1
	if w.ordeal:
		did["hits"] = w.ordeal.hits
		did["what"] = w.ordeal._what
	elif not did.has("end"):
		did["end"] = did.here
		did["page"] = ""
	if did.has("end") and w.menu.page == "choose":
		did["page"] = "choose"
		did["read"] = float(did.get("read", 0.0)) + get_process_delta_time()
		if did.read > 1.2:
			var pick: String = w.menu.cards[0]
			w.menu.page = ""
			w.menu.chosen.emit(pick)
	if did.has("end") and did.here > float(did.end) + 9.0 or did.here > 120.0:
		if is_instance_valid(w.hero.seat) or w.close != 1.0 or w.quiet():
			print("SHOTS ERROR still sitting")
		print("SHOTS ordeal %d %s in %d s, hits %d, low %d%%, last %s, page '%s', %s xp %d" % [did.lvl, "stood" if int(Me.d.level) > int(did.lvl) else "thrown", did.here, did.get("hits", 0), 100.0 * float(did.low), did.get("what", "none"), did.get("page", ""), JSON.stringify(Me.d.ordeal), int(Me.d.xp)])
		if JSON.stringify(Me.sound(JSON.parse_string(JSON.stringify(Me.d))).ordeal) != JSON.stringify(Me.d.ordeal):
			print("SHOTS ERROR the ordeal does not survive the file")
		get_tree().quit()


## fire DIR stage=NAME with=WHO:POINTS: a rest on a walk.
func _fire() -> void:
	if get_parent() != get_tree().root:
		reparent.call_deferred(get_tree().root)
		return
	if not did.has("on"):
		did["on"] = true
		did["log"] = []
		Me.course = "tale"
		Me.begin_again()
		Me.d.level = 6
		Me.d.flags = {"ch1_done": true, "swords": true, "mended": true, "ch4_done": true, "spared": true}
		Me.d.hold.merge({"hall": 2, "yard": 2}, true)
		var n := "wood"
		for c in args:
			if c.begins_with("stage="):
				n = c.trim_prefix("stage=")
			if c.begins_with("with="):
				var q := c.trim_prefix("with=").split(":")
				Me.d.mates.with = q[0]
				Me.d.mates.bond[q[0]] = int(q[1])
				for k in q.slice(2):
					Me.d.mates.said.append(k)
		# a walk whose next stop is a rest in this place
		for s in 20000:
			var rows := Trip.map(s, 0)
			for k in rows[7].size():
				if rows[7][k].kind == "rest" and rows[7][k].place == n and Trip.sky(rows[7][k]) == "":
					var trail := [k]
					for r in range(6, -1, -1):
						for i2 in rows[r].size():
							if trail[0] in rows[r][i2].to:
								trail.push_front(i2)
								break
					trail.pop_back()
					Me.d.trip = {"on": true, "seed": s, "trail": trail, "next": k, "hp": 0.6, "done": 0, "got": 0}
					Me.refresh()
					Me.next = {"trip": true}
					did["from"] = t
					_open_place(n)
					return
		print("SHOTS ERROR no such rest")
		get_tree().quit()
		return
	var w: Node3D = did.w
	if t - float(did.from) > [1.2, 2.6, 6.0, 12.5][i]:
		get_viewport().get_texture().get_image().save_jpg(args[1] + "/fire_%d.jpg" % i, 0.93)
		i += 1
		if i == 3:
			w.fight.hud.visible = false
			w.talk.visible = false
	if i == 3 and "on" in args:                    # read on: the last picture comes after what is said
		w.talk._shown = 999.0
		if not w.talk.asking:
			w.talk._next()
	if i > 3:
		print("SHOTS fire at %s, mate %s" % [w.place, Me.d.mates.with])
		get_tree().quit()


## vigil DIR SKILL SEED ROW: one night by the lamp, played by the bot; `every=N` saves every n-th picture.
func _vigil() -> void:
	var fi: Fight = world.fight
	if f == 1:
		seed(int(args[3]))
		Me.course = "tale"
		Me.begin_again()
		Me.d.level = 6
		Me.d.boons = ["edge", "gold", "clear"]
		Me.refresh()
		world.hero.hp = Me.s.hp
		world.peace = false
		if float(args[2]) >= 0.0:
			var b := Bot.new()
			b.fight = fi
			b.skill = float(args[2])
			world.add_child(b)
		fi.cleared.connect(func() -> void: did.merge({"end": t, "kept": fi.plan.get("kept", 0.0)}))
		var rows := int(args[4])
		fi.stage(Trip.plan({"kind": "guard", "row": rows, "roll": int(args[3]) * 7919}, 0, 6, Me.s))
	for c in args:
		if c.begins_with("every=") and f % int(c.trim_prefix("every=")) == 0 and i < 300:
			get_viewport().get_texture().get_image().save_jpg(args[1] + "/vigil_%04d.jpg" % i, 0.92)
			i += 1
	if world.hero.dead or did.has("end") and t > float(did.end) + 1.5 or t > 150.0:
		print("SHOTS vigil: %s, lamp %d%%, hero %d%%, kills %d, %d s" % ["fell" if world.hero.dead else ("over" if did.has("end") else "ERROR stuck"), 100.0 * float(did.get("kept", 0.0)), 100.0 * world.hero.hp / float(Me.s.hp), fi.gained, t])
		get_tree().quit()


func _trip() -> void:
	if get_parent() != get_tree().root:
		reparent.call_deferred(get_tree().root)
		return
	if not did.has("on"):
		did["on"] = true
		seed(int(args[3]))
		did["bad"] = []
		did["log"] = []
		did["walks"] = 0
		for k in 300:
			_map_ok(k)
		Me.course = "tale"
		Me.begin_again()
		Me.d.level = 5
		Me.d.boons = ["edge", "gold", "clear", "blood"]
		Me.d.bag = {"pill": 2, "stone": 40}
		Me.d.flags = {"ch1_done": true, "swords": true, "mended": true}
		for c in args:
			if c.begins_with("with="):           # with=lu:40 somebody comes along, so many points old
				var q := c.trim_prefix("with=").split(":")
				Me.d.flags.merge({"ch4_done": true, "spared": true})
				Me.d.hold.merge({"hall": 2, "yard": 2}, true)
				Me.d.mates.with = q[0]
				Me.d.mates.bond[q[0]] = int(q[1])
		Me.refresh()
		_set_out()
		return
	var w: Node3D = did.w
	if w == null or not is_instance_valid(w) or not w.is_inside_tree():
		return
	did["low"] = minf(did.get("low", 1.0), w.hero.hp / float(Me.s.hp))
	did["here"] = float(did.get("here", 0.0)) + get_process_delta_time()
	for c in args:
		if c.begins_with("clip=") and int(c.trim_prefix("clip=")) == (Me.d.trip.trail as Array).size() + 1 and f % 3 == 0 and i < 400:
			get_viewport().get_texture().get_image().save_jpg(args[1] + "/trip_%s_%04d.jpg" % [c.trim_prefix("clip="), i], 0.92)
			i += 1
	if w.hero.dead:
		if w.fight.hud._end == 2 and w.fight.hud._end_t > 1.0:
			w.after(false)
			did.w = null
			_trip_over("fell at %s" % " ".join((did.log as Array).slice(-1)))
		return
	if w.fight.hud._end == 3:
		did.walks += 1
		did.log.append("|walk %d, %s, stone %d|" % [did.walks, Realm.title(Me.d.level), int(Me.d.bag.get("stone", 0))])
		if int(did.walks) >= int(args[4]):
			_trip_over("done")
		else:
			_set_out()
		return
	if did.here > 200.0:
		did.bad.append("stuck")
		_trip_over("stuck in %s, page '%s', node '%s', state %s, foes %d, near %s" % [did.place, w.menu.page, w.talk.node, w.fight.state, w.fight.foes.size(), str(w.near)])
		return
	if w.ordeal:
		return
	if w.menu.page == "choose":
		var pick: String = w.menu.cards[randi() % w.menu.cards.size()]
		w.menu.page = ""
		w.menu.chosen.emit(pick)
		return
	if w.menu.page == "trip":
		if Me.ready_to_rise():
			w.menu.page = ""
			w.sit()
			return
		_choose_way(w)
		return
	if w.talk.busy():
		if w.talk.asking:
			w.talk.at = randi() % w.talk._asks.size()
		w.talk._shown = 999.0
		w.talk._next()
		return
	if w.near.has("who"):
		w.hero.script_dir = Vector3.ZERO
		w.talk.begin(w.near.who)
	elif w.fight.foes.is_empty() and not w.people.is_empty() and w.people[0].visible:
		w.hero.script_dir = _round(w, w.people[0].global_position)


func _set_out() -> void:
	Trip.start(Me.d, randi() % 1000000)
	var rows := Trip.map(Me.d.trip.seed, Me.d.trip.done)
	Me.d.trip.next = randi() % rows[0].size()
	Me.next = {"trip": true}
	_note(Trip.here(Me.d.trip))
	_open_place(Trip.here(Me.d.trip).place)


func _choose_way(w: Node3D) -> void:
	var held: Dictionary = Me.sound(JSON.parse_string(JSON.stringify(Me.d)))
	if JSON.stringify(held.trip) != JSON.stringify(Me.d.trip):
		did.bad.append("the walk does not survive the file: %s / %s" % [str(held.trip), str(Me.d.trip)])
	if JSON.stringify(held.mates) != JSON.stringify(Me.d.mates):
		did.bad.append("the company does not survive the file: %s / %s" % [str(held.mates), str(Me.d.mates)])
	w.menu._road.at = randi() % w.menu._road._open.size()
	w.menu._road._t = 1.0
	Me.next = {"trip": true}
	w.menu._road.go()
	_note(Trip.here(Me.d.trip))


func _note(n: Dictionary) -> void:
	did.log.append("%s@%s:%d%%" % [n.kind, n.place, 100.0 * float(Me.d.trip.hp)])


func _map_ok(seed_: int) -> void:
	var rows := Trip.map(seed_, seed_ % 5)
	if str(rows) != str(Trip.map(seed_, seed_ % 5)) or rows.size() != Trip.ROWS or rows[-1].size() != 1:
		did.bad.append("map %d is not itself" % seed_)
	for r in rows.size() - 1:
		for k in rows[r + 1].size():
			if not rows[r].any(func(q: Dictionary) -> bool: return k in q.to):
				did.bad.append("map %d: no way into %d/%d" % [seed_, r + 1, k])
		for q: Dictionary in rows[r]:
			if q.to.is_empty() or q.x < 0.0 or q.x > 1.0:
				did.bad.append("map %d: dead end in row %d" % [seed_, r])


func _trip_over(how: String) -> void:
	print("SHOTS trip %s | %s | %s | stone %d | %s" % [how, Realm.title(Me.d.level), " ".join(Me.d.boons), int(Me.d.bag.get("stone", 0)), " ".join(did.log)])
	if Me.d.mates.with != "":
		print("SHOTS with ", JSON.stringify(Me.d.mates))
	for b: String in did.bad:
		print("SHOTS ERROR ", b)
	get_tree().quit()


## Straight on; where something stands in the way, round it.
func _round(w: Node3D, goal: Vector3) -> Vector3:
	var here: Vector3 = w.hero.position
	var d := ((goal - here) * Vector3(1, 0, 1)).normalized()
	did["aside"] = float(did.get("aside", 0.0)) - get_process_delta_time()
	if f % 20 == 0:
		if here.distance_to(did.get("was", Vector3.INF)) < 0.25 and did.aside < 0.0:
			did["tries"] = float(did.get("tries", 0.0)) + 1.0
			did.aside = minf(0.6 + 0.3 * did.tries, 2.4)
			did["turn"] = -float(did.get("turn", 1.0))
		elif did.aside < -2.0:
			did["tries"] = 0.0
		did["was"] = here
	return d.rotated(Vector3.UP, 1.45 * float(did.turn)) if did.aside > 0.0 else d


func _along(w: Node3D, goal: Vector3) -> Vector3:
	var x: float = w.hero.position.x + signf(goal.x - w.hero.position.x) * 1.5
	if absf(goal.x - w.hero.position.x) < 2.0:
		return ((goal - w.hero.position) * Vector3(1, 0, 1)).normalized()
	var q: Vector3 = w._near_way(x, w._near_way(x, 0.0).y)
	return ((Vector3(q.x, 0, q.y) - w.hero.position) * Vector3(1, 0, 1)).normalized()


func _open_place(n: String) -> void:
	did["place"] = n
	did["step"] = 0
	did["here"] = 0.0
	did["walk"] = 0.0
	did["idle"] = -1.0
	did.log.append("(low %d%%) %s@%d" % [100.0 * float(did.get("low", 1.0)), n, t])
	did["low"] = 1.0
	for old in get_tree().root.get_children():
		if old is Stage:
			old.queue_free()
	if is_instance_valid(world):
		world.queue_free()
	if not Me.next.get("trip", false):
		Me.next = {"tale": true}
	var w: Node3D = load("res://stages/%s.gd" % n).new()
	w.set_meta("driven", true)
	w.set_meta("driver", self)
	did["w"] = w
	get_tree().root.add_child(w)
	w.start_here()
	w.fight.snd.process_mode = Node.PROCESS_MODE_DISABLED
	w.hero.script_dir = Vector3.ZERO
	var b := Bot.new()
	b.fight = w.fight
	b.skill = float(args[2].trim_prefix("c2").trim_prefix("c3").trim_prefix("c4").trim_prefix("c5").trim_prefix("c6"))
	w.add_child(b)


func _tale_over(how: String) -> void:
	did.log.append("(low %d%%)" % (100.0 * float(did.get("low", 1.0))))
	print("SHOTS tale %s | %s | %s | flags %d bag %s | %s" % [how, Realm.title(Me.d.level), " ".join(Me.d.boons), Me.d.flags.size(), str(Me.d.bag), " ".join(did.log)])
	for b: String in did.keys().filter(func(k: Variant) -> bool: return str(k).begins_with("boss_")):
		print("SHOTS %s %.0f s" % [b, did[b]])
	for b: String in did.bad:
		print("SHOTS ERROR ", b)
	get_tree().quit()


## Pages of conversation:  talk DIR stage=town
func _talk() -> void:
	const PAGES := [["smith_1", 1, false], ["liu_true", 1, false], ["kneel_2", 1, true], ["arrive", 2, false], ["tao_2", 0, true], ["smith_mend", 1, false]]
	if f == 1:
		world.fight.state = "roam"
		Me.course = "tale"
	if f % 70 == 5 and i < PAGES.size():
		var k: Talk = world.talk
		k._go(PAGES[i][0])
		k.line = mini(PAGES[i][1], Tale.node(PAGES[i][0]).say.size() - 1)
		k._shown = 999.0
		if PAGES[i][2]:
			k.line = Tale.node(PAGES[i][0]).say.size() - 1
			k._next()
	if f % 70 == 69 and i < PAGES.size():
		get_viewport().get_texture().get_image().save_jpg(args[1] + "/%d.jpg" % i, 0.95)
		i += 1
		if i == PAGES.size():
			print("SHOTS talk ", i)
			get_tree().quit()


## Buying and tempering: only what can be paid for is offered, the price is taken once, the goods count.
func _trade() -> Array:
	var bad := []
	Me.course = "tale"
	Me.d = Me.FRESH.duplicate(true)
	Me.d.flags = {"mended": true, "met_man": true}
	Me.refresh()
	var base := [float(Me.s.atk), float(Me.s.guard)]
	var open := func(id: String) -> Array:
		return (Tale.node(id).ask as Array).filter(func(a: Array) -> bool: return a[1] != "" and Tale.holds(a[2])).map(func(a: Array) -> String: return a[1])
	if open.call("shop") != [] or open.call("smith_done") != []:
		bad.append("offered to an empty purse")
	Me.d.bag["stone"] = 200
	if open.call("shop") != ["buy_pill", "buy_coin", "buy_gear"]:
		bad.append("shop offers %s" % str(open.call("shop")))
	Tale.settle("buy_pill")
	Tale.settle("buy_coin")
	if Me.d.bag.stone != 158 or Me.d.bag.pill != 1 or float(Me.s.guard) != base[1] + 15.0 or open.call("shop") != ["buy_pill", "buy_gear"]:
		bad.append("bought %s" % str(Me.d.bag))
	for want: String in ["smith_temper", "smith_temper_2", "smith_temper_3"]:
		if open.call("smith_done") != [want]:
			bad.append("smith offers %s, not %s" % [str(open.call("smith_done")), want])
		Tale.settle(want)
	if Me.d.bag.stone != 53 or Me.d.bag.temper != 3 or not open.call("smith_done").is_empty() or absf(float(Me.s.atk) - base[0] * 1.18) > 1.0:
		bad.append("tempered %s atk %s from %s" % [str(Me.d.bag), str(Me.s.atk), str(base[0])])
	return bad


## Things worn: made within bounds, counted once, kept through writing, and never believed blindly.
func _wardrobe() -> Array:
	var bad := []
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	Me.d = Me.FRESH.duplicate(true)
	Me.refresh()
	var bare: Dictionary = Me.s.duplicate()
	var seen := {}
	for i in 600:
		var it := Gear.found(i * 0.02, 0, rng)
		seen[it.grade] = true
		if Gear.title(it).length() < 2 or it.mods.is_empty() or (it.boon != "") != (int(it.grade) >= 4) or Gear.sound({"on": {it.slot: it}}).on.get(it.slot, {}).hash() != it.hash():
			bad.append("odd item %s" % str(it))
			break
	if seen.size() < 6:
		bad.append("only grades %s in six hundred" % str(seen.keys()))
	var a := {"slot": "tassel", "grade": 4, "mods": {"atk": 10.0, "slash": 20.0}, "boon": "nine"}
	var b := {"slot": "tassel", "grade": 1, "mods": {"atk": 5.0}, "boon": ""}
	Me.receive(a, null)
	Me.receive(b, null)
	if absf(float(Me.s.atk) - float(bare.atk) * 1.1) > 1.0 or not Me.has("nine") or float(Me.s.slash) != 1.2 or Me.d.gear.bag.size() != 1:
		bad.append("wearing: %s" % str(Me.s))
	Me.write()
	Me.read()
	Me.wear(0)
	if absf(float(Me.s.atk) - float(bare.atk) * 1.05) > 1.0 or Me.has("nine") or Me.d.gear.bag.size() != 1 or int(Me.d.gear.bag[0].grade) != 4:
		bad.append("changing: %s" % str(Me.d.gear))
	Me.take_off("tassel")
	if float(Me.s.atk) != float(bare.atk) or Me.d.gear.bag.size() != 2:
		bad.append("taking off")
	for i in 40:
		Me.receive(Gear.make("tassel", 0, rng), null)
	if Me.d.gear.bag.size() != Gear.FULL or not Me.d.gear.bag.any(func(q: Dictionary) -> bool: return int(q.grade) == 4):
		bad.append("full bag kept %d and lost the best" % Me.d.gear.bag.size())
	var x := int(Me.d.xp)
	Me.melt(0)
	if int(Me.d.xp) <= x or Me.d.gear.bag.size() != Gear.FULL - 1:
		bad.append("melting")
	for n in range(1, 30):
		var w := Book.twists(n, 77)
		if w.size() != (0 if n < 4 else (1 if n < 9 else (2 if n < 16 else 3))) or w != Book.twists(n, 77) or w.any(func(k: String) -> bool: return w.count(k) > 1):
			bad.append("twists of %d: %s" % [n, str(w)])
	for raw: Variant in [null, 3, {"on": 4, "bag": "x"}, {"on": {"tassel": {"slot": "robe"}}, "bag": [1, {}, {"slot": "jade", "grade": 2, "mods": {"nope": 3}}]}]:
		if Gear.sound(raw) != Gear.empty():
			bad.append("believed %s" % str(raw))
	var wild := Gear.sound({"bag": [{"slot": "jade", "grade": 99, "mods": {"crit": 1e9}, "boon": "nope"}]})
	if float(wild.bag[0].mods.crit) > 20.0 or int(wild.bag[0].grade) != 5 or wild.bag[0].boon != "":
		bad.append("believed %s" % str(wild))
	return bad


## Every model from four sides, row by row, turned 0, 90, 180, 270:  models DIR name,name,...
func _models() -> void:
	var names := args[2].split(",")
	if f == 2:
		var v := SubViewport.new()
		v.size = Vector2i(1200, 300)
		v.own_world_3d = true
		v.msaa_3d = Viewport.MSAA_4X
		v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		add_child(v)
		var e := WorldEnvironment.new()
		e.environment = Environment.new()
		e.environment.background_mode = Environment.BG_COLOR
		e.environment.background_color = Color(0.25, 0.28, 0.32)
		e.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		e.environment.ambient_light_color = Color.WHITE
		e.environment.ambient_light_energy = 0.55
		v.add_child(e)
		var s := DirectionalLight3D.new()
		s.rotation_degrees = Vector3(-45, 30, 0)
		v.add_child(s)
		var c := Camera3D.new()
		c.projection = Camera3D.PROJECTION_ORTHOGONAL
		c.size = 1.25
		v.add_child(c)
		c.look_at_from_position(Vector3(0, 4, 6), Vector3(0, 0.02, 0))
		did["v"] = v
		did["set"] = []
	if f < 3:
		return
	var at := f % 8
	if at == 3 and i < names.size():
		for n: Node in did.set:
			n.queue_free()
		did.set = []
		var where := "res://art/props/%s.glb" % names[i]
		if not ResourceLoader.exists(where):
			where = "res://art/people/%s.glb" % names[i]
		for k in 4:
			var m := (load(where) as PackedScene).instantiate() as Node3D
			var mi := m.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
			var box := mi.mesh.get_aabb()
			var hold := Node3D.new()
			var z := 1.0 / maxf(box.size.y, Vector2(box.size.x, box.size.z).length())
			m.position = -box.get_center() * z
			m.scale = Vector3.ONE * z
			hold.position.x = (k - 1.5) * 1.22
			hold.rotation_degrees.y = k * 90
			hold.add_child(m)
			did.v.add_child(hold)
			did.set.append(hold)
	if at == 7 and i < names.size():
		did.v.get_texture().get_image().save_jpg(args[1] + "/%02d_%s.jpg" % [i, names[i]], 0.95)
		i += 1
		if i == names.size():
			print("SHOTS models ", i)
			get_tree().quit()


## In the street: to the clear middle first, along it, then up to whoever is wanted.
func _lane(w: Node3D, goal: Vector3) -> Vector3:
	const MID := -0.4
	var at: Vector3 = w.ground.to_local(w.hero.position)
	var to: Vector3 = w.ground.to_local(goal)
	var go := Vector3(to.x - at.x, 0, to.z - at.z)
	if absf(go.x) > 1.0:
		go = Vector3(0, 0, MID - at.z) if absf(at.z - MID) > 0.25 else Vector3(go.x, 0, 0)
	return (w.ground.global_basis * go).normalized()
