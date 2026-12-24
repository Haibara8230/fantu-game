class_name Fight
extends Node
## Runs the battle: waves, who may strike, what a blow does. The scenery is `world`, the picture is `hud`.

signal cleared               # an ambush, or the last wave of a story fight, is over

var world: Node3D
var hero: Hero
var hud: Hud
var snd: Snd
var foes: Array[Foe] = []
var mate: Mate               # whoever walks beside him, or null
var lamp: Vigil              # what has to be kept burning, or null
var orbs: Array[Orb] = []
var wave := -1
var state := "still"        # still, roam (story, foes may come), fight, won, lost
var clock := 0.0
var plan := {}              # waves and strength, from Book.trial
var trial := 0
var gained := 0
var count := 0              # hits landed, for 引雷
var tally := {"dealt": 0.0, "taken": 0.0, "hits": 0, "crits": 0, "dodged": 0}
var _gap := 0.0
var _storm := 5.0
var _rng := RandomNumberGenerator.new()
var _ambush := false
var _stop := 0.0
var _queue: Array = []      # delayed ground bursts: [time, foe, place, radius, power]


func begin(n := 1) -> void:
	trial = n
	plan = Book.trial(n)
	plan.twists = Book.twists(n, int(Me.d.salt))
	state = "fight"
	_gap = 1.4
	hud.title("第%s问" % Hud.han(n))
	_storm = 5.0
	snd.music("battle")


## A fight that belongs to the story: its waves are given and nothing is counted at the end.
## A wave is [what is said, who comes], or [what is said, [], a tide].
func stage(p: Dictionary) -> void:
	plan = p.duplicate(true)
	trial = 0
	wave = -1
	state = "fight"
	_gap = 1.0
	hero._defied = false
	hero._shaded = false
	snd.music("battle")


## Foes come at once at the given places while the hero is walking about.
func ambush(names: Array, places: Array, hp := 1.0, atk := 1.0) -> void:
	plan = {"hp": hp, "atk": atk, "waves": [], "extra": 0}
	trial = 0
	wave = 1
	if state != "roam":
		state = "roam"
	for i in names.size():
		spawn(names[i], places[i % places.size()])
	if Me.mercy() < 1.0:
		hud.word(hero.position + Vector3(0, 2.0, 0), "又来一次　受伤 −%d%%" % roundi(100.0 - 100.0 * Me.mercy()))
	if "wolf" in names or "alpha" in names:
		snd.play("howl", -10.0)
	snd.music("battle")
	_ambush = true


func twist(id: String) -> bool:
	return id in plan.get("twists", [])


func again(n: int) -> void:
	wave = -1
	clock = 0.0
	gained = 0
	tally = {"dealt": 0.0, "taken": 0.0, "hits": 0, "crits": 0, "dodged": 0}
	hero._defied = false
	hero._shaded = false
	begin(n)


func _process(delta: float) -> void:
	if _stop > 0.0:
		_stop -= delta / maxf(Engine.time_scale, 0.01)
		if _stop <= 0.0:
			Engine.time_scale = 1.0
	for q: Array in _queue.duplicate():
		q[0] -= delta
		if q[0] <= 0.0:
			_queue.erase(q)
			_erupt(q)
	foes = foes.filter(func(f: Foe) -> bool: return is_instance_valid(f) and not f.dead)
	if state != "fight" and state != "roam":
		return
	clock += delta
	streak_t += delta
	_keep_apart(delta)
	if twist("storm") and not foes.is_empty():
		_storm -= delta
		if _storm <= 0.0:
			_storm = randf_range(3.6, 5.2)
			eruption(foes[0], hero.position + hero.drift() * 0.4, 1.15, 0.95, 1.1, true)
	if state == "roam":
		if _ambush and foes.is_empty():
			_ambush = false
			Me.falls = 0
			cleared.emit()
		return
	if plan.has("tide"):
		_flood(delta)
		return
	if plan.has("guard"):
		_vigil(delta)
		return
	if foes.is_empty():
		_gap -= delta
		if _gap <= 0.0:
			_gap = 2.2
			wave += 1
			if wave >= plan.waves.size():
				_over()
				return
			if plan.waves[wave].size() > 2:
				plan["tide"] = plan.waves[wave][2]
				plan.tide.say = plan.waves[wave][0]
				_gap = 0.4
				return
			hud.say(plan.waves[wave][0])
			if mate:
				mate.say("self" if mate.id in plan.waves[wave][1] else "come", mate.id in plan.waves[wave][1])
			var names: Array = plan.waves[wave][1].duplicate()
			for i in int(plan.extra):
				names.append("wolf" if i % 2 == 0 else "wraith")
			if twist("tide"):
				names.append_array(["wolf", "wolf"])
			for i in names.size():
				var at: Array = Book.STAIRS[i % 6] if names[i] in ["wolf", "alpha"] else Book.SPOTS[i % 4]
				spawn(names[i], world.open_spot() if plan.get("road", false) else world.ground.to_global(Vector3(at[0], 0, at[1])))
			if "wolf" in names:
				snd.play("howl", -10.0)


## Nobody is left.
func _over() -> void:
	if plan.get("story", false):
		state = "roam"
		Me.falls = 0
		cleared.emit()
		return
	state = "won"
	# what the trial itself owes him
	Loot.drop(self, Gear.found(luck(), 1 if trial % 5 == 0 else 0, _rng), hero.position + Vector3(0.6, 0, 0.4))
	if trial % 2 == 0:
		give_book(hero.position + Vector3(-0.6, 0, 0.4))
	if trial == 2 or trial % 4 == 0:
		give_relic(hero.position + Vector3(0, 0, -0.7))
	Me.d.trial = trial
	Me.d.best = maxi(Me.d.best, trial)
	Me.write()
	hud.finish(true)
	snd.music("calm", -12.0)


## 兽潮: they keep coming in handfuls until the number is up; then whoever drove them.
func _flood(delta: float) -> void:
	var q: Dictionary = plan.tide
	if not q.has("left"):
		q["left"] = q.many
		wave = maxi(wave, 0)
		hud.say(q.say)
		snd.play("howl", -8.0, 0.8)
	_gap -= delta
	if int(q.left) > 0:
		if _gap <= 0.0 and foes.size() < int(q.most):
			_gap = 0.85
			var at: Vector3 = world.open_spot()
			for i in mini(mini(5, q.left), int(q.most) - foes.size() + 1):
				var a := _rng.randf() * TAU
				spawn(q.kinds[_rng.randi() % q.kinds.size()], world.hold_in(at + Vector3(sin(a), 0, cos(a)) * _rng.randf_range(0.2, 1.4), 0.35))
				q.left = int(q.left) - 1
	elif not q.lords.is_empty():
		if foes.size() < 6:
			for k: String in q.lords:
				spawn(k, world.open_spot())
			if twist("tide"):
				for i in 2:
					spawn("wolf", world.open_spot())
			hud.say("赶着它们来的，在后头。")
			q.lords = []
			_gap = 1.5
	elif foes.is_empty() and _gap <= 0.0:
		plan.erase("tide")
		_gap = 1.6
		if plan.waves.is_empty():
			_over()


## 守灯: they come for the lamp until the night is over. If it goes out, those who are left turn on him.
func _vigil(delta: float) -> void:
	var q: Dictionary = plan.guard
	if lamp == null:
		wave = 0
		lamp = Vigil.light(self, _open_ground(), q.life)
		hud.say("一盏没人看的魂灯。天亮以前，别让它灭。")
		snd.play("qi", -6.0, 0.7)
		create_tween().tween_method(world._set_night, 0.0, 0.80 if world.env.ambient_light_energy * world.env.ambient_light_color.v > 0.42 else 0.56, 2.6)
		_gap = 2.8
	if not lamp.alight:
		plan.erase("guard")
		plan["kept"] = 0.0
		hud.say("灯灭了。它们转过头来看你。")
		_gap = 1.6
		create_tween().tween_method(world._set_night, world.night, 0.0, 9.0)
		return
	q.left = float(q.left) - delta
	if q.left <= 0.0:
		plan.erase("guard")
		plan["kept"] = lamp.share()
		hud.say("天亮了。")
		lamp.dawn()
		create_tween().tween_method(world._set_night, world.night, 0.0, 1.6)
		for f in foes.duplicate():
			f.take({"amount": f.hp + 1.0, "crit": false}, lamp.position, 6.0)
		_gap = 2.0
		return
	_gap -= delta
	if _gap <= 0.0 and foes.size() < int(q.most) and float(q.left) > 3.0:
		_gap = float(q.every)
		var at := _dark_spot()
		for i in mini(2 + _rng.randi() % 2, int(q.most) - foes.size() + 1):
			var a := _rng.randf() * TAU
			var f := spawn(q.kinds[_rng.randi() % q.kinds.size()], world.hold_in(at + Vector3(sin(a), 0, cos(a)) * _rng.randf_range(0.2, 1.2), 0.35))
			if _rng.randf() < 0.8:
				f.prey = lamp
	if not q.guests.is_empty() and 1.0 - float(q.left) / float(q.seconds) > float(q.guests[0][0]):
		for k: String in q.guests.pop_front()[1]:
			spawn(k, _dark_spot())
		hud.say("这几个不是来看灯的。")


## Beside him, with room to fight all round.
func _open_ground() -> Vector3:
	var best := hero.position
	var most := -1.0
	for i in 24:
		var a := _rng.randf() * TAU
		var p: Vector3 = world.hold_in(hero.position + Vector3(sin(a), 0, cos(a) * 0.8) * _rng.randf_range(1.5, 3.2), 0.5)
		var s := 0.0
		for k in 12:
			var w := p + Vector3(sin(TAU * k / 12.0), 0, cos(TAU * k / 12.0)) * 2.2
			s += float((world.hold_in(w, 0.4) as Vector3).distance_to(Vector3(w.x, 0, w.z)) < 0.2)
		if p.distance_to(hero.position) > 1.0 and s > most:
			most = s
			best = p
	return best


## Somewhere at the edge of the lamp's light.
func _dark_spot() -> Vector3:
	var best := lamp.position
	for i in 14:
		var a := _rng.randf() * TAU
		var p: Vector3 = world.hold_in(lamp.position + Vector3(sin(a) * 6.6, 0, cos(a) * 5.0), 0.5)
		if p.distance_to(lamp.position) > best.distance_to(lamp.position):
			best = p
		if best.distance_to(lamp.position) > 4.6:
			break
	return best


## How many of the flood are still to fall; -1 when there is none.
func flood_left() -> int:
	if state != "fight" or not plan.has("tide") or not plan.tide.has("left"):
		return -1
	return int(plan.tide.left) + foes.size() + (plan.tide.lords as Array).size()


## Of the small ones four may strike at once.
func may_swarm(who: Foe) -> bool:
	var busy := 0
	for f in foes:
		if f != who and f.state == "cut":
			busy += 1
	return busy < 4


## How kind chance is to him: later trials, higher stages.
func luck() -> float:
	return 0.35 * trial + 1.0 * plan.get("twists", []).size() if trial > 0 else 0.4 * float(Me.d.level) + (float(Me.d.trip.done) if world.trip else 0.0)


func spawn(kind: String, at: Vector3) -> Foe:
	var f: Foe
	match kind:
		"elder": f = Elder.new()
		"wraith": f = Wraith.new()
		"golem": f = Golem.new()
		"lu": f = Duelist.new()
		"umb": f = Umbra.new()
		"cinder": f = Cinder.new()
		"lock", "wick": f = Still.new()
		"xie": f = Master.new()
		"archer": f = Archer.new()
		"caller": f = Caller.new()
		"paper": f = Paper.new()
		"seam": f = Seam.new()
		"fold": f = Fold.new()
		"gloom": f = Gloom.new()
		"zu": f = Founder.new()
		"dust": f = Dust.new()
		"raider": f = Raider.new()
		"egui", "shanxiao", "yong", "huoya": f = Imp.new()
		_: f = Wolf.new()
	f.setup(self, kind)
	var fit: Array = plan.get("fit", {}).get(kind, [1.0, 1.0])
	f.strengthen(float(plan.get("hp", 1.0)) * float(fit[0]), float(plan.get("atk", 1.0)) * float(fit[1]))
	world.add_child(f)
	f.position = at
	f.fell.connect(_fell)
	foes.append(f)
	if f.data.get("boss", false):
		hud.boss = f
		snd.lord(kind)
	if kind == "elder":
		Fx.burst(world, f.chest(), Color(1.8, 0.10, 0.06), 60, 4.0, 0.9, 0.10, Vector3.UP, 180, 1.0)
	return f


func call_wolves(n: int) -> void:
	for i in n:
		var side := Vector3(randf_range(-1, 1), 0, 7.2) if i % 2 == 0 else Vector3(-7.2, 0, randf_range(-1, 1))
		spawn("wolf", world.ground.to_global(side))


## Only so many may strike at once, or it stops being a fight and becomes a pile.
func may_attack(who: Foe) -> bool:
	var busy := 0
	for f in foes:
		if f != who and f.state in ["leap", "cut"]:
			busy += 1
	return busy < (1 if wave == 0 and trial < 3 else 2)


func _keep_apart(delta: float) -> void:
	for i in foes.size():
		for k in range(i + 1, foes.size()):
			var d := foes[k].position - foes[i].position
			d.y = 0.0
			var want: float = foes[i].data.radius + foes[k].data.radius + 0.35
			if d.length() < want and d.length() > 0.001:
				var v := d.normalized() * (want - d.length()) * minf(1.0, delta * 6.0)
				foes[i].position -= v * 0.5
				foes[k].position += v * 0.5


# ---------------------------------------------------------------- blows

func _roll(power: float, guard: float) -> Dictionary:
	var atk: float = Me.s.atk
	if Me.has("burn") and hero.hp < float(Me.s.hp) * 0.4:
		atk *= 1.5
	return Book.blow(atk, power, guard, Me.s.crit, Me.s.crit_mul, randf(), randf())


func sweep(m: Dictionary, facing: float) -> int:
	var n := 0
	for o in orbs.duplicate():
		if Book.in_sweep(hero.position, facing, o.position, 0.2, m.reach + 0.3, m.arc):
			o.burst()
			snd.play("shard", -8.0, 1.2)
	for f in foes.duplicate():
		if Book.in_sweep(hero.position, facing, f.position, f.data.radius, m.reach, m.arc) and _land(f, m.power, m.push, false):
			n += 1
			if Me.has("frost"):
				f.chill = 2.0
			if m.has("fire"):
				f.burn(m.fire)
	if n > 0:
		stop(0.055)
		shake(0.05)
	return n


func strike(f: Foe, power: float, push: float, heavy := false, from := Vector3.INF) -> bool:
	return _land(f, power, push, heavy, from)


func around(at: Vector3, radius: float, power: float, push: float) -> int:
	var n := 0
	for f in foes.duplicate():
		if Vector2(f.position.x - at.x, f.position.z - at.z).length() < radius + float(f.data.radius):
			if _land(f, power, push, false, at):
				n += 1
	return n


func _land(f: Foe, power: float, push: float, heavy: bool, from := Vector3.INF) -> bool:
	if not is_instance_valid(f) or f.dead:
		return false
	if Me.has("cold") and f.hp < f.full * 0.3:
		power *= 1.6
	if hero.veiled:
		power *= 1.5
	if f.bound > 0.0:
		power *= 1.25
	var b := _roll(power, float(f.data.guard) + (50.0 if twist("stone") else 0.0))
	var asked := Me.has("name") and not f.has_meta("named")
	if asked:                                   # 问名
		b.amount = roundf(float(b.amount) * 1.8 * (1.0 if b.crit else float(Me.s.crit_mul)))
		b.crit = true
	if Me.has("thousand") and count % 10 == 9:       # 数到一千
		b.amount = roundf(float(b.amount) * 2.0 * (1.0 if b.crit else float(Me.s.crit_mul)))
		b.crit = true
	if not f.take(b, hero.position if from == Vector3.INF else from, push, heavy):
		return false
	hero.veiled = false
	var small: bool = f.data.get("small", false)
	f.set_meta("named", true)
	tally.dealt += b.amount
	tally.hits += 1
	if Me.has("thread") and not f.dead:
		_pass_on(f, float(b.amount) * 0.3)
	tally.crits += int(b.crit)
	count += 1
	hero.will = minf(100.0, hero.will + float(f.data.will) * (0.5 if power < 0.9 else 1.0) * (1.5 if Me.has("endless") else 1.0) * float(Me.s.will) * (0.25 if hero.lull > 0.0 else 1.0))
	if b.crit and Me.has("soul"):
		hero.qi = minf(Me.s.qi, hero.qi + 6.0)
	if Me.has("thunder") and count % 8 == 0:
		_thunder(f)
	var at := f.chest()
	Fx.star(world, at, Color(1.6, 1.5, 0.9) if b.crit else Color(0.7, 1.5, 1.7), 1.25 if b.crit else 0.85)
	if not small:
		Fx.burst(world, at, Color(0.8, 1.9, 2.2), 14, 5.0, 0.35, 0.045, (at - hero.position).normalized(), 55)
		Fx.burst(world, at, Color(0.55, 0.03, 0.02), 9, 3.2, 0.5, 0.07, (at - hero.position).normalized() + Vector3.UP * 0.5, 45, -9.0)
	snd.play("hit", -3.0)
	if b.crit:
		snd.play("clang", -9.0)
		shake(0.09)
	return true


## A companion's blow. It is his own: it feeds nothing of the hero's.
func mate_hit(who: Mate, f: Foe, power: float, push: float, heavy := false) -> void:
	if not is_instance_valid(f) or f.dead:
		return
	var b := Book.blow(float(Me.s.atk) * Bond.arm(Me.d, who.id), power, float(f.data.guard) + (50.0 if twist("stone") else 0.0), 0.08, 1.6, randf(), randf())
	b["mate"] = true
	if not f.take(b, who.position, push, heavy):
		return
	Fx.star(world, f.chest(), Mate.TINT[who.id] * 1.5, 0.7)
	snd.play("hit", -9.0, 1.1)
	if f.dead and not f.data.get("small", false):
		who.say("kill")


## 红线: part of a blow runs on to whoever stands nearest.
func _pass_on(f: Foe, amount: float) -> void:
	var other: Foe = null
	var best := 5.0
	for q in foes:
		if is_instance_valid(q) and q != f and not q.dead and q.position.distance_to(f.position) < best:
			best = q.position.distance_to(f.position)
			other = q
	if other == null or other.state == "enter" and other.t < 0.2:
		return
	tally.dealt += roundf(amount)
	other.take({"amount": maxf(1.0, roundf(amount)), "crit": false}, f.position, 0.0)
	thread(f.chest(), other.chest())
	snd.play("string", -16.0, 1.2)


## A red line between two places, there for a moment.
func thread(a: Vector3, to: Vector3) -> void:
	var d := to - a
	var c := CylinderMesh.new()
	c.top_radius = 0.018
	c.bottom_radius = 0.018
	c.height = maxf(d.length(), 0.01)
	c.radial_segments = 4
	c.material = Fx.glow_mat(Color(2.2, 0.12, 0.10))
	(c.material as StandardMaterial3D).billboard_mode = BaseMaterial3D.BILLBOARD_DISABLED
	var m := MeshInstance3D.new()
	m.mesh = c
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.add_child(m)
	m.global_transform = Transform3D(Basis(Quaternion(Vector3.UP, d.normalized())) if d.length() > 0.05 else Basis(), a + d * 0.5)
	var t := m.create_tween()
	t.tween_property(m, "transparency", 1.0, 0.34)
	t.tween_callback(m.queue_free)


## Returns true when the blow really landed.
func hurt_hero(who: Foe, power: float, from: Vector3) -> bool:
	if not state in ["fight", "roam"] or hero.dead or world.quiet():
		return false
	if hero.ward > 0.0:
		hero.parry(from)
		return false
	if hero.safe > 0.0:
		if hero.dodge_reward():
			tally.dodged += 1
			hud.word(hero.position + Vector3(0, 2.0, 0), "避")
			hero.will = minf(100.0, hero.will + 6.0)
		return false
	var atk: float = Book.FOES["elder"].atk if not is_instance_valid(who) else who.atk
	if is_instance_valid(who) and who.dull > 0.0:
		power *= 0.65
	var b := Book.blow(atk, power, Me.s.guard, 0.05, 1.5, randf(), randf())
	b.amount = roundf(float(b.amount) * Me.mercy() * Me.ease_() * float(Me.s.tough))
	tally.taken += b.amount
	hero.take(b, from)
	if twist("thirst") and is_instance_valid(who) and not who.dead:
		who.hp = minf(who.full, who.hp + who.full * 0.06)
		Fx.burst(world, who.chest(), Color(1.6, 0.2, 0.2), 14, 2.0, 0.6, 0.06)
	hud.number(hero.position + Vector3(0, 2.0, 0), b.amount, false, true)
	snd.play("hit", 0.0, 0.8)
	shake(0.14)
	stop(0.05)
	if hero.dead:
		state = "lost"
		Me.write()
		hud.finish(false)
		snd.music("calm", -14.0)
	return true


## A stroke from the sky takes a part of his whole health. True when it really landed.
func smite(share: float, from: Vector3) -> bool:
	if hero.dead or world.quiet():
		return false
	if hero.ward > 0.0:
		hero.parry(from)
		return false
	if hero.safe > 0.0:
		if hero.dodge_reward():
			hud.word(hero.position + Vector3(0, 2.0, 0), "避")
			hero.will = minf(100.0, hero.will + 6.0)
		return false
	var amount := roundf(float(Me.s.hp) * share * Me.ease_() * float(Me.s.tough))
	hero.take({"amount": amount, "crit": false}, from)
	hud.number(hero.position + Vector3(0, 2.0, 0), amount, false, true)
	snd.play("hit", 0.0, 0.8)
	shake(0.14)
	stop(0.05)
	return true


## One bite of fire: a fifth of a plain stroke, and nothing that counts as a hit.
func sear(f: Foe) -> void:
	var b := Book.blow(Me.s.atk, 0.20, 0.0, 0.0, 1.0, 1.0, randf())
	tally.dealt += b.amount
	f.take(b, f.position, 0.0)
	Fx.burst(world, f.chest(), Color(2.2, 0.7, 0.15), 6, 1.6, 0.6, 0.05, Vector3.UP, 50, 1.5)


## 裂地: the stone bursts under whoever stands there.
func crack(at: Vector3, wait: float) -> void:
	later(wait, func() -> void:
		around(at, 1.15, 0.9, 1.5)
		Fx.burst(world, at + Vector3(0, 0.1, 0), Color(0.8, 1.9, 2.2), 26, 6.0, 0.5, 0.07, Vector3.UP, 28)
		Fx.dust(world, at, 8, 0.9, 2.4)
		Fx.light(world, at, Color(0.4, 0.9, 1.0), 3.0, 3.2, 0.25)
		snd.play("rock", -4.0, 0.8)
		shake(0.07))


## 剑影: a still image of the hero that goes off a moment later.
func shade(at: Vector3, body: Node3D) -> void:
	var b := Fx.blade(world, 0.9)
	b.global_position = at
	b.rotation.y = body.rotation.y
	Fx.warn(world, at, Vector2.ONE * 3.0, 0.5, false, 0.0, Color(0.10, 0.62, 0.85))
	later(0.5, func() -> void:
		b.queue_free()
		around(at, 1.5, 1.3, 3.0)
		Fx.burst(world, at + Vector3(0, 0.6, 0), Color(0.8, 1.9, 2.2), 34, 6.5, 0.45, 0.06, Vector3.UP, 90)
		Fx.light(world, at, Color(0.4, 0.9, 1.0), 3.5, 3.6, 0.25)
		snd.play("shard", -4.0, 0.8))


## The ground opens after `wait` seconds.
func eruption(who: Foe, at: Vector3, radius: float, wait: float, power: float, cold := false) -> void:
	Fx.warn(world, at, Vector2.ONE * radius * 2.0, wait, false, 0.0, Color(0.45, 0.75, 1.0) if cold else Color(0.95, 0.045, 0.02))
	_queue.append([wait, who, Vector3(at.x, 0, at.z), radius, power, cold])


func _erupt(q: Array) -> void:
	var at: Vector3 = q[2]
	Fx.burst(world, at + Vector3(0, 0.1, 0), Color(1.1, 1.8, 2.4) if q[5] else Color(2.6, 0.18, 0.08), 40, 7.0, 0.6, 0.10, Vector3.UP, 22, -9.0)
	Fx.light(world, at, Color(0.6, 0.85, 1.0) if q[5] else Color(1, 0.16, 0.08), 4.0, 3.6, 0.35)
	Fx.dust(world, at, 8, 0.8, 2.2)
	snd.play("boom", -9.0, 1.25)
	shake(0.05)
	if Vector2(hero.position.x - at.x, hero.position.z - at.z).length() < float(q[3]) + 0.15:
		hurt_hero(q[1] if is_instance_valid(q[1]) else null, q[4], at)


func _fell(f: Foe) -> void:
	var small: bool = f.data.get("small", false)
	var part := 0.12 if small else 1.0             # of what a kill is worth
	hero.qi = minf(Me.s.qi, hero.qi + 12.0 * (0.3 if small else 1.0))
	_count_kill()
	var xp := int(f.data.xp * (0.75 + 0.05 * trial if trial > 0 else (0.45 if world.trip else 1.0)))
	gained += xp
	Me.gain(xp)
	if Me.has("blood"):
		hero.heal(0.10 * part)
	if float(Me.s.leech) > 0.0:
		hero.hp = minf(Me.s.hp, hero.hp + float(Me.s.hp) * float(Me.s.leech) * part)
	if Me.has("river") and f.kind != "fold" and _rng.randf() < part:
		Keepsake.leave(self, f.position)
	if twist("blast"):
		eruption(f, f.position, 1.5, 1.0, 1.2)
	if f.data.get("hollow", false):              # nothing is left of him, and no story waits for his end
		return
	var left := Gear.from_foe(f.kind, luck(), _rng)
	if not left.is_empty():
		Loot.drop(self, left, f.position)
	if _rng.randf() < float(Arts.LEAVES.get(f.kind, 0.0)) * (1.0 if f.data.get("boss", false) or world.trip else 0.6):
		give_book(f.position + Vector3(0.5, 0, 0.3))
	if world.trip and f.kind in ["alpha", "golem", "caller"] and _rng.randf() < 0.10 or f.data.get("boss", false) and trial == 0 and (Me.art("relic") == "" or _rng.randf() < 0.35):
		give_relic(f.position + Vector3(-0.6, 0, 0.5))
	if not small:
		stop(0.09)
	if Me.course == "tale" and (not small or _rng.randf() < 0.3):
		var n := int(3 + f.data.xp * 0.12) if not small else 1
		Me.d.bag["stone"] = int(Me.d.bag.get("stone", 0)) + n
		hud.word(f.global_position + Vector3(0, 0.8, 0), "灵石 +%d" % n)
	if not world.trip:
		world.felled(f)
	if f.data.get("boss", false):
		Engine.time_scale = 0.25
		_stop = 0.9
		for w in foes:
			if w is Wolf and not w.dead:
				w.take({"amount": 99999.0, "crit": false}, f.position, 3.0)


const STREAK := 3.2          # seconds between two kills before the count is lost
var streak := 0
var streak_t := 99.0


## 连斩. Every twenty-fifth gives him breath for one more.
func _count_kill() -> void:
	streak = streak + 1 if streak_t < STREAK else 1
	streak_t = 0.0
	if streak % 25 == 0:
		hero.qi = Me.s.qi
		hero.will = minf(100.0, hero.will + 30.0)
		hero.heal(0.06)
		snd.play("bell", -6.0, 1.3)
		hud.word(hero.position + Vector3(0, 2.4, 0), "真气回满")


func _thunder(f: Foe) -> void:
	var at := f.global_position
	Bolt.fall(world, at)
	snd.play("thunder", -8.0, 1.25)
	shake(0.10)
	for q in foes.duplicate():
		if is_instance_valid(q) and not q.dead and q.position.distance_to(at) < 1.6:
			var b := Book.blow(Me.s.atk, 1.4 * (1.3 if world.sky == "rain" else 1.0), q.data.guard, 0.0, 1.0, 1.0, randf())
			tally.dealt += b.amount
			q.take(b, at, 1.0)


## A 秘籍 on the ground, unless there is nothing left to learn.
func give_book(at: Vector3) -> void:
	var b := Arts.found(Me.d.arts, _rng)
	if not b.is_empty():
		Loot.drop(self, b, at)


## A 法宝, the same way.
func give_relic(at: Vector3) -> void:
	var b := Arts.found(Me.d.arts, _rng, true)
	if not b.is_empty():
		Loot.drop(self, b, at)


## Does something after a while, unless the fight is gone by then.
func later(seconds: float, what: Callable) -> void:
	var t := create_tween()
	t.tween_interval(seconds)
	t.tween_callback(what)


func shake(a: float) -> void:
	if Me.d.shake:
		world.jolt = maxf(world.jolt, a)


func stop(seconds: float) -> void:
	if _stop <= 0.0:
		Engine.time_scale = 0.05
		_stop = seconds


## Best foe for something thrown toward `aim`.
func target(from: Vector3, heading: float, skip: Array = []) -> Foe:
	var best: Foe = null
	var score := 1e9
	for f in foes:
		if f.dead or f in skip:
			continue
		var d := f.position - from
		var s := d.length() + absf(angle_difference(heading, atan2(d.x, d.z))) * 3.0
		if s < score:
			score = s
			best = f
	return best
