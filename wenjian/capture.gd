extends Node
## Pictures for review:  -- still DIR   or   -- film DIR
var world: Node3D
var args: PackedStringArray
var t := 0.0
var f := 0
var i := 0
var did := {}
const VIEWS := [["wide", Vector3(0, 0.0, 0.6), 34.0], ["play", Vector3(-0.6, 0.7, 0.6), 21.0], ["stele", Vector3(2.4, 0.9, -1.4), 13.0], ["near", Vector3.INF, 7.0]]


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS      # the pause page must not stop the camera man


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
	if args[0] == "battle" and f > 2 and f % int(args[4]) == 0:
		get_viewport().get_texture().get_image().save_jpg(args[1] + "/%04d.jpg" % i, 0.95)
		i += 1
	if fi.state in ["won", "lost"]:
		did["end"] = float(did.get("end", 0.0)) + delta
	if float(did.get("end", 0.0)) > 3.0 or t > 170.0:
		var y := fi.tally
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
	var l: Vector3 = world.terrace.to_local(h.position)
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
		if world.menu.cards.size() != 3 or world.menu.cards.any(func(c: String) -> bool: return Me.has(c)):
			print("SHOTS ERROR bad offer ", world.menu.cards)
		var pick: String = world.menu.cards[randi() % world.menu.cards.size()]
		world.menu.page = ""
		world.menu.chosen.emit(pick)
	elif fi.state in ["won", "lost"] and fi.hud._end_t > 1.0:
		did.log.append("%d:%ds,%d%%" % [fi.trial, fi.clock, 100.0 * fi.hero.hp / float(Me.s.hp)])
		if fi.state == "lost" or fi.trial >= int(args[4]):
			print("SHOTS run ended %s at trial %d, %s, %s | %s" % [fi.state, fi.trial, Realm.title(Me.d.level), " ".join(Me.d.boons), " ".join(did.log)])
			get_tree().quit()
			return
		var was := fi.trial
		world.after(true)
		if world.menu.page == "" and fi.trial != was + 1:
			print("SHOTS ERROR did not go on from ", was)
	if t > 1500.0:
		print("SHOTS ERROR run stuck in trial %d wave %d state %s" % [fi.trial, fi.wave, fi.state])
		get_tree().quit()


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
	Me.begin_again()
	if Me.d.level != 0 or not Me.d.boons.is_empty() or not is_equal_approx(Me.d.music, 0.3):
		bad.append("begin again")
	print("SHOTS save ", "ok" if bad.is_empty() else "ERROR " + str(bad))
	get_tree().quit()


## Title, fight, pause, settings and back again, by the real keys.
func _keys() -> void:
	const STEPS := [
		["title", KEY_UP], ["title", KEY_DOWN], ["title", KEY_ENTER], ["", KEY_ESCAPE], ["pause", KEY_S], ["pause", KEY_ENTER],
		["settings", KEY_LEFT], ["settings", KEY_ESCAPE], ["pause", KEY_ESCAPE], ["", 0]]
	if f == 1:
		did["bad"] = []
		world.menu.open("title")
	if f % 20 != 10:
		return
	var s: Array = STEPS[i]
	var stopped: bool = s[0] in ["pause", "settings"]
	if world.menu.page != s[0] or get_tree().paused != stopped:
		did.bad.append("step %d: page '%s' instead of '%s', paused %s" % [i, world.menu.page, s[0], get_tree().paused])
	if i == 3 and (world.fight.state != "fight" or world.fight.trial != 1):
		did.bad.append("no fight after Enter")
	if i == 7 and not is_equal_approx(Me.d.music, 0.6):
		did.bad.append("music did not change: %s" % Me.d.music)
	if s[1] != 0:
		_key(s[1], true)
		_key(s[1], false)
	i += 1
	if i >= STEPS.size():
		print("SHOTS keys ", "ok" if did.bad.is_empty() else "ERROR " + str(did.bad))
		get_tree().quit()


func _menus() -> void:
	const PAGES := ["title", "settings", "pause", "choose", "won"]
	if f % 260 == 1 and i < PAGES.size():
		get_tree().paused = false
		Me.d.best = 6
		Me.d.trial = 6
		Me.d.level = 4
		Me.d.boons = ["frost", "gold", "nine"]
		match PAGES[i]:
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
