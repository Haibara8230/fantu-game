extends Node
## Pictures for review:  -- still DIR   or   -- film DIR
var world: Node3D
var args: PackedStringArray
var t := 0.0
var f := 0
var i := 0
var did := {}
const VIEWS := [["wide", Vector3(0, 0.0, 0.6), 34.0], ["play", Vector3(-0.6, 0.7, 0.6), 21.0], ["stele", Vector3(2.4, 0.9, -1.4), 13.0], ["near", Vector3.INF, 7.0]]


func _process(delta: float) -> void:
	f += 1
	t += delta
	if args[0] in ["still", "film", "check"] and f == 1:
		world.fight.hud.clean = args[0] != "check"
	if args[0] in ["battle", "sim"]:
		_battle(delta)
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
		fi.begin()
		if args[0] == "sim":
			fi.snd.process_mode = Node.PROCESS_MODE_DISABLED
	if args[0] == "battle" and f > 2 and f % int(args[4]) == 0:
		get_viewport().get_texture().get_image().save_jpg(args[1] + "/%04d.jpg" % i, 0.95)
		i += 1
	if fi.state in ["won", "lost"]:
		did["end"] = float(did.get("end", 0.0)) + delta
	if float(did.get("end", 0.0)) > 3.0 or t > 170.0:
		var y := fi.tally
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
	if f % 47 == 0:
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
