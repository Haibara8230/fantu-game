class_name Fight
extends Node
## Runs the battle: waves, who may strike, what a blow does. The scenery is `world`, the picture is `hud`.

var world: Node3D
var hero: Hero
var hud: Hud
var snd: Snd
var foes: Array[Foe] = []
var orbs: Array[Orb] = []
var wave := -1
var state := "still"        # still, fight, won, lost
var clock := 0.0
var tally := {"dealt": 0.0, "taken": 0.0, "hits": 0, "crits": 0, "dodged": 0}
var _gap := 0.0
var _stop := 0.0
var _queue: Array = []      # delayed ground bursts: [time, foe, place, radius, power]


func begin() -> void:
	state = "fight"
	_gap = 1.6
	hud.say("问剑台。血衣客约你在此了结旧账。")
	snd.music("battle")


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
	if state != "fight":
		return
	clock += delta
	foes = foes.filter(func(f: Foe) -> bool: return is_instance_valid(f) and not f.dead)
	_keep_apart(delta)
	if foes.is_empty():
		_gap -= delta
		if _gap <= 0.0:
			_gap = 2.2
			wave += 1
			if wave >= Book.WAVES.size():
				state = "won"
				hud.finish(true)
				snd.music("calm", -12.0)
				return
			hud.say(Book.WAVES[wave].say)
			for f: Array in Book.WAVES[wave].foes:
				spawn(f[0], world.terrace.to_global(Vector3(f[1], 0, f[2])))
			if Book.WAVES[wave].foes[0][0] == "wolf":
				snd.play("howl", -10.0)


func spawn(kind: String, at: Vector3) -> Foe:
	var f: Foe = Wolf.new() if kind == "wolf" else Elder.new()
	f.setup(self, kind)
	world.add_child(f)
	f.position = at
	f.fell.connect(_fell)
	foes.append(f)
	if kind == "elder":
		hud.boss = f
		Fx.burst(world, f.chest(), Color(1.8, 0.10, 0.06), 60, 4.0, 0.9, 0.10, Vector3.UP, 180, 1.0)
	return f


func call_wolves(n: int) -> void:
	for i in n:
		var side := Vector3(randf_range(-1, 1), 0, 7.2) if i % 2 == 0 else Vector3(-7.2, 0, randf_range(-1, 1))
		spawn("wolf", world.terrace.to_global(side))


## Only so many may strike at once, or it stops being a fight and becomes a pile.
func may_attack(who: Foe) -> bool:
	var busy := 0
	for f in foes:
		if f != who and f is Wolf and f.state == "leap":
			busy += 1
	return busy < (1 if wave == 0 else 2)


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
	return Book.blow(Book.HERO.atk, power, guard, Book.HERO.crit, Book.HERO.crit_mul, randf(), randf())


func sweep(m: Dictionary, facing: float) -> int:
	var n := 0
	for o in orbs.duplicate():
		if Book.in_sweep(hero.position, facing, o.position, 0.2, m.reach + 0.3, m.arc):
			o.burst()
			snd.play("shard", -8.0, 1.2)
	for f in foes.duplicate():
		if Book.in_sweep(hero.position, facing, f.position, f.data.radius, m.reach, m.arc) and _land(f, m.power, m.push, false):
			n += 1
	if n > 0:
		stop(0.055)
		shake(0.05)
	return n


func strike(f: Foe, power: float, push: float, heavy := false) -> bool:
	return _land(f, power, push, heavy)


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
	var b := _roll(power, f.data.guard)
	if not f.take(b, hero.position if from == Vector3.INF else from, push, heavy):
		return false
	tally.dealt += b.amount
	tally.hits += 1
	tally.crits += int(b.crit)
	hero.will = minf(100.0, hero.will + float(f.data.will) * (0.5 if power < 0.9 else 1.0))
	var at := f.chest()
	Fx.star(world, at, Color(1.6, 1.5, 0.9) if b.crit else Color(0.7, 1.5, 1.7), 1.25 if b.crit else 0.85)
	Fx.burst(world, at, Color(0.8, 1.9, 2.2), 14, 5.0, 0.35, 0.045, (at - hero.position).normalized(), 55)
	Fx.burst(world, at, Color(0.55, 0.03, 0.02), 9, 3.2, 0.5, 0.07, (at - hero.position).normalized() + Vector3.UP * 0.5, 45, -9.0)
	snd.play("hit", -3.0)
	if b.crit:
		snd.play("clang", -9.0)
		shake(0.09)
	return true


## Returns true when the blow really landed.
func hurt_hero(who: Foe, power: float, from: Vector3) -> bool:
	if state != "fight" or hero.dead:
		return false
	if hero.safe > 0.0:
		if hero.dodge_reward():
			tally.dodged += 1
			hud.word(hero.position + Vector3(0, 2.0, 0), "避")
			hero.will = minf(100.0, hero.will + 6.0)
		return false
	var atk: float = Book.FOES["elder"].atk if not is_instance_valid(who) else who.data.atk
	var b := Book.blow(atk, power, Book.HERO.guard, 0.05, 1.5, randf(), randf())
	tally.taken += b.amount
	hero.take(b, from)
	hud.number(hero.position + Vector3(0, 2.0, 0), b.amount, false, true)
	snd.play("hit", 0.0, 0.8)
	shake(0.14)
	stop(0.05)
	if hero.dead:
		state = "lost"
		hud.finish(false)
		snd.music("calm", -14.0)
	return true


## The ground opens after `wait` seconds.
func eruption(who: Foe, at: Vector3, radius: float, wait: float, power: float) -> void:
	Fx.warn(world, at, Vector2.ONE * radius * 2.0, wait)
	_queue.append([wait, who, Vector3(at.x, 0, at.z), radius, power])


func _erupt(q: Array) -> void:
	var at: Vector3 = q[2]
	Fx.burst(world, at + Vector3(0, 0.1, 0), Color(2.6, 0.18, 0.08), 40, 7.0, 0.6, 0.10, Vector3.UP, 22, -9.0)
	Fx.light(world, at, Color(1, 0.16, 0.08), 4.0, 3.6, 0.35)
	Fx.dust(world, at, 8, 0.8, 2.2)
	snd.play("boom", -9.0, 1.25)
	shake(0.05)
	if Vector2(hero.position.x - at.x, hero.position.z - at.z).length() < float(q[3]) + 0.15:
		hurt_hero(q[1] if is_instance_valid(q[1]) else null, q[4], at)


func _fell(f: Foe) -> void:
	hero.qi = minf(Book.HERO.qi, hero.qi + 12.0)
	stop(0.09)
	if f.data.get("boss", false):
		Engine.time_scale = 0.25
		_stop = 0.9
		for w in foes:
			if w is Wolf and not w.dead:
				w.take({"amount": 99999.0, "crit": false}, f.position, 3.0)


func shake(a: float) -> void:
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
