class_name Master
extends Foe
## 掌门谢. He hardly walks. The whisk sweeps the front, tides of ash cross the ground leaving one gap,
## a seal comes down where you stand. Twice he lights three lamps and feeds on them: put them out.

const REACH := 3.3
const TIDE := 1.15
const LANES := 7
const WIDE := 1.75          # metres between two lanes

var wait := 1.2
var _done := false
var _feeds := 0             # how often he has lit his lamps
var _dir := Vector3.FORWARD
var _gap := 0
var _next := ""
var _last := ""
var _halo: OmniLight3D


func _dress(mi: MeshInstance3D) -> void:
	paint(mi)
	_gone = 0.0
	mat.set_shader_parameter("flash_colour", Color(0.60, 0.48, 0.30))
	for k in range(1, mi.mesh.get_surface_count()):
		mi.set_surface_override_material(k, mi.mesh.surface_get_material(k))
	_halo = OmniLight3D.new()
	_halo.light_color = Color(1.0, 0.60, 0.22)
	_halo.omni_range = 4.0
	_halo.position = Vector3(0, 1.4, 0.5)
	body.add_child(_halo)


func lamps() -> Array:
	return fight.foes.filter(func(f: Foe) -> bool: return f.kind == "wick" and not f.dead)


func _think(delta: float) -> void:
	var d := to_hero()
	var far := d.length()
	_halo.light_energy = move_toward(_halo.light_energy, (3.4 if state in ["feed", "cast"] else 0.7) * float(fight.world.gleam), delta * 7.0)
	match state:
		"enter":
			face_hero(6.0, delta)
			if t > 1.2:
				go("walk")
		"walk":
			wait -= delta
			face_hero(6.0, delta)
			if far > 5.0:
				position += ahead() * float(data.run) * delta
				_clip("run", 0.55)
			else:
				_clip("idle", 1.0)
			if wait <= 0.0:
				_choose(far)
		"cut":
			if t < 0.35:
				face_hero(5.0, delta)
			if not _done and t > 0.72:
				_done = true
				fight.snd.play("whoosh", -1.0, 0.6)
				for i in 5:
					var a := facing + (i - 2) * 0.42
					Fx.burst(fight.world, position + Vector3(sin(a), 0.5, cos(a)) * 1.9, Color(1.5, 0.9, 0.4), 12, 5.0, 0.4, 0.07, Vector3(sin(a), 0, cos(a)), 30)
				if Book.in_sweep(position, facing, fight.hero.position, 0.28, REACH, 170.0):
					fight.hurt_hero(self, 1.05, position)
			if t > 1.3:
				_rest()
		"cast":
			if not _done and t > 0.45:
				_done = true
				call("_" + _next)
			if t > (1.0 if _next != "tide" else TIDE + 0.7):
				_rest()
		"tide_end":
			_rest()
		"step":
			_gone = clampf(1.0 - absf(t - 0.35) / 0.35, 0.0, 1.0)
			mat.set_shader_parameter("gone", _gone)
			if t > 0.35 and not _done:
				_done = true
				position = _away()
				Fx.burst(fight.world, chest(), Color(0.5, 0.46, 0.45), 40, 3.0, 1.0, 0.12, Vector3.UP, 180, -2.0)
			if t > 0.75:
				_gone = 0.0
				wait = 0.15
				go("walk")
		"feed":
			var n := lamps().size()
			hp = minf(full, hp + full * 0.0035 * n * delta)
			if fmod(t, 0.35) < delta:
				for l: Foe in lamps():
					var v := chest() - l.chest()
					Fx.burst(fight.world, l.chest(), Color(2.2, 1.0, 0.25), 6, v.length() / 0.8, 0.8, 0.07, v.normalized(), 3, 0.0)
			if fmod(t, 2.4) < delta and t > 1.0:
				fight.eruption(self, fight.hero.position + fight.hero.drift() * 0.35, 1.35, 0.95, 0.85)
			if n == 0 and t > 1.0:
				fight.hud.say("灯灭了，他的影子忽然老了十岁。")
				anim.stop()
				anim.play("dodge", 0.1, 0.4)
				go("hurt")
			elif t > 22.0:
				for l: Foe in lamps():
					l.take({"amount": 99999.0, "crit": false}, l.position + Vector3.RIGHT, 0.0)
				_rest()
		"hurt":
			if t > (2.4 if _feeds > 0 and _last == "feed" else 0.5):
				_last = ""
				_rest()


func _clip(n: String, rate: float) -> void:
	if anim.current_animation != n:
		anim.play(n, 0.25, rate)


func _rest() -> void:
	wait = randf_range(0.6, 1.4) * lerpf(0.55, 1.0, hp / full)
	go("walk")


func _choose(far: float) -> void:
	if (_feeds == 0 and hp < full * 0.68) or (_feeds == 1 and hp < full * 0.34):
		_feed()
		return
	var r := randf()
	if far < 2.7 and r < 0.55:
		_done = false
		anim.stop()
		anim.play("slash2", 0.12, 0.62)
		go("cut")
		Fx.warn(fight.world, position + ahead() * 0.6, Vector2.ONE * 5.4, 0.72, false, 0.0, Color(0.95, 0.50, 0.08))
	elif far < 2.7 and r < 0.75:
		_done = false
		go("step")
		fight.snd.play("qi", -6.0, 1.4)
	else:
		var may := ["tide", "seal", "fan"].filter(func(k: String) -> bool: return k != _last)
		_next = may[randi() % may.size()]
		_last = _next
		_done = false
		anim.stop()
		anim.play("cast", 0.12, 0.9)
		go("cast")
		face_hero(60.0, 0.1)
		fight.snd.play("qi", -4.0, 0.75)


## Somewhere open, well away from the sword.
func _away() -> Vector3:
	var best := position
	var far := 0.0
	for i in 16:
		var a := randf() * TAU
		var p: Vector3 = fight.world.hold_in(fight.hero.position + Vector3(sin(a), 0, cos(a)) * randf_range(4.0, 6.5), 0.5)
		var d := p.distance_to(fight.hero.position)
		if d > far:
			far = d
			best = p
	return best


## Lanes of ash across the whole ground, all but one. In his second half two tides cross.
func _tide() -> void:
	_dir = ahead()
	_lanes(_dir, 0.0)
	if hp < full * 0.5:
		_lanes(Vector3(_dir.z, 0, -_dir.x), 1.25)
	fight.hud.say("灰像潮水一样漫过来——找那一线空处。")


func _lanes(dir: Vector3, late: float) -> void:
	var side := Vector3(dir.z, 0, -dir.x)
	var mid := fight.hero.position
	var gap := (randi() % 3 - 1) if randf() < 0.5 else (2 if randf() < 0.5 else -2)
	fight.later(late, func() -> void:
		if late > 0.0:
			mid = fight.hero.position
		for i in range(-LANES / 2, LANES / 2 + 1):
			if i == gap:
				continue
			Fx.warn(fight.world, mid + side * WIDE * i - dir * 9.0, Vector2(WIDE * 0.94, 18.0), TIDE, true, atan2(dir.x, dir.z), Color(0.95, 0.42, 0.06))
		lanes.append([TIDE, mid, side, gap]))
	fight.later(late + TIDE, func() -> void:
		if dead:
			return
		lanes.pop_front()
		fight.snd.play("boom", -3.0, 0.7)
		fight.shake(0.14)
		for i in range(-LANES / 2, LANES / 2 + 1):
			if i == gap:
				continue
			for k in 5:
				Fx.burst(fight.world, mid + side * WIDE * i + dir * (k - 2) * 2.6 + Vector3(0, 0.1, 0), Color(0.75, 0.42, 0.25), 12, 5.0, 0.7, 0.13, Vector3.UP, 30, -7.0)
		if not _free(mid, side, gap):
			fight.hurt_hero(self, 1.25, fight.hero.position - dir))


var lanes: Array = []        # tides on their way: [seconds shown, middle, side, gap]


func _free(mid: Vector3, side: Vector3, gap: int) -> bool:
	var u := (fight.hero.position - mid).dot(side) / WIDE
	return absf(u - gap) < 0.55 or absf(u) > LANES / 2.0


## Only the test player asks: the gap, while a tide is on its way.
func lure() -> Vector3:
	if lanes.is_empty() or dead:
		return Vector3.INF
	var q: Array = lanes[0]
	if _free(q[1], q[2], q[3]):
		return Vector3.INF
	var h := fight.hero.position
	return h + q[2] * (float(q[3]) - (h - q[1]).dot(q[2]) / WIDE) * WIDE


## One great seal where you stand, small ones round it a moment later.
func _seal() -> void:
	var at := fight.hero.position
	fight.eruption(self, at, 2.3, 1.05, 1.35)
	var n := 6 if hp > full * 0.5 else 9
	for i in n:
		var a := TAU * i / n + facing
		fight.eruption(self, at + Vector3(sin(a), 0, cos(a)) * 3.7, 0.95, 1.55 + 0.04 * i, 0.85)


func _fan() -> void:
	var n := 5 if hp > full * 0.5 else 7
	for i in n:
		Orb.throw(fight, self, position + ahead() * 0.8 + Vector3(0, 1.05, 0), facing + (i - (n - 1) / 2.0) * 0.30, 5.6)
	if hp < full * 0.5:
		fight.later(0.45, func() -> void:
			if not dead:
				for i in n - 1:
					Orb.throw(fight, self, position + ahead() * 0.8 + Vector3(0, 1.05, 0), facing + (i - (n - 2) / 2.0) * 0.30, 5.6))


func _feed() -> void:
	_feeds += 1
	_last = "feed"
	anim.stop()
	anim.play("cast", 0.15, 0.35)
	go("feed")
	fight.snd.play("bell", 0.0, 0.7)
	fight.hud.say("他点起三盏命灯。灯不灭，他就不会倒。")
	for i in 3:
		var a := TAU * i / 3.0 + facing + 0.5
		fight.spawn("wick", fight.world.hold_in(position + Vector3(sin(a), 0, cos(a)) * 3.8, 0.6))


func threat() -> Vector3:
	var d := to_hero()
	if state == "cut" and not _done and t > 0.50 and d.length() < REACH + 0.3:
		return d.normalized()
	return Vector3.ZERO


func _stagger() -> void:
	if state != "walk":
		return
	super()


func take(b: Dictionary, from: Vector3, force: float, heavy := false) -> bool:
	if state == "feed":
		b = {"amount": roundf(float(b.amount) * 0.2), "crit": false}
	return super(b, from, force * 0.5, heavy)


func _die(away: Vector3) -> void:
	for l: Foe in lamps():
		l.take({"amount": 99999.0, "crit": false}, l.position + Vector3.RIGHT, 0.0)
	if fight.world.trip:
		super(away)
	else:
		give_in()
