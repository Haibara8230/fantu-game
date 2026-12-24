class_name Dust
extends Duelist
## 尘: what was left of him in the furnace. He fights with a sword that was never broken, and with whatever the hero himself has learnt:
## the 灵技, the 绝技 and the 神通 that are on the hero's own keys, slower, and marked on the ground beforehand.
## Behind him the boy counts. When he comes to 九百九十九 the whole heart of the furnace burns, except where the boy sits.

const SAFE := 1.9           # round the boy
const COUNT := 4.2          # seconds from the first number spoken aloud to the fire
const FIRE := Color(1.0, 0.36, 0.06)

var _next_count := 14.0
var _tally := -1.0          # seconds left until the fire, -1 when nobody counts aloud
var _said := 0
var _haven := Vector3.ZERO
var _lanes: Array = []      # [seconds, from, dir, width, length, power]
var _last := ""


func _dress(mi: MeshInstance3D) -> void:
	steel = Color(1.0, 0.42, 0.12)
	super(mi)
	mat.set_shader_parameter("painted", 1.0)
	mat.set_shader_parameter("cloth", load("res://art/hero_c.png"))
	mat.set_shader_parameter("tint", Vector3(0.11, 0.095, 0.09))
	mat.set_shader_parameter("split", 1.0)
	mat.set_shader_parameter("edge", Vector3(0.30, 0.10, 0.03))
	mat.set_shader_parameter("flash_colour", Color(1.0, 0.75, 0.45))
	for k in range(1, mi.mesh.get_surface_count()):
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.10, 0.08, 0.08)
		m.metallic = 0.6
		m.roughness = 0.35
		m.emission_enabled = true
		m.emission = Color(1.0, 0.32, 0.06)
		m.emission_energy_multiplier = 0.9
		mi.set_surface_override_material(k, m)


func _think(delta: float) -> void:
	super(delta)
	_burn(delta)
	_count(delta)


func _choose(far: float) -> void:
	var part := hp / full
	var r := randf()
	if r < 0.46:
		_do("rain" if r < 0.24 else "cleave")
	elif r < 0.62 and part < 0.70:
		_do("array")
	else:
		super(far)


## Uses the art that the hero himself carries in this slot.
func _do(slot: String) -> void:
	var id := Arts.worn(Me.d.arts, slot)
	if slot == "array" and _tally >= 0.0:
		id = Arts.worn(Me.d.arts, "rain")
	_last = id
	_done = false
	face_hero(60.0, 0.1)
	anim.stop()
	anim.play("slash2" if slot == "cleave" else "cast", 0.10, 0.75)
	go("art")
	fight.snd.play("qi", -5.0, 0.7)
	fight.hud.word(position + Vector3(0, 2.3, 0), Arts.ALL[id].name)


func _more(delta: float, _far: float) -> void:
	if state != "art":
		return
	if t < 0.28:
		face_hero(8.0, delta)
	elif not _done:
		_done = true
		_dir = ahead()
		_cast(_last)
	if t > (1.7 if Arts.ALL[_last].slot == "array" else 1.15):
		_rest(0.5, 1.2)


func _cast(id: String) -> void:
	var h := fight.hero.position
	match id:
		"rain":
			for i in 6:
				Orb.throw(fight, self, position + ahead() * 0.8 + Vector3(0, 1.05, 0), facing + (i - 2.5) * 0.24, 6.4)
		"orbit":
			for k in 2:
				fight.later(0.45 * k, func() -> void:
					if not dead:
						for i in 8:
							Orb.throw(fight, self, position + Vector3(0, 1.05, 0), TAU * (i + 0.5 * k) / 8.0, 4.6))
		"lotus":
			fight.eruption(self, h, 1.9, 0.95, 1.15)
			for i in 5:
				var a := TAU * i / 5.0 + facing
				fight.eruption(self, h + Vector3(sin(a), 0, cos(a)) * 3.0, 0.95, 1.40, 0.75)
		"chain":
			for i in 5:
				fight.later(0.24 * i, func() -> void:
					if not dead:
						fight.eruption(self, fight.hero.position + fight.hero.drift() * 0.25, 1.05, 0.72, 0.62, true))
		"cleave":
			_lane(position, _dir, 2.3, 7.5, 0.72, 1.35)
		"pierce":
			_lane(position, _dir, 1.1, 9.0, 0.60, 1.25)
			fight.later(0.60, func() -> void:
				if not dead:
					position = fight.world.hold_in(position + _dir * 6.5, data.radius))
		"waves":
			for i in 3:
				_lane(position, _dir.rotated(Vector3.UP, (i - 1) * 0.42), 1.9, 7.5, 0.62 + 0.30 * i, 0.85)
		"moon":
			fight.eruption(self, position, 3.7, 0.85, 1.25, true)
		"array":
			for i in 13:
				var a := randf() * TAU
				fight.eruption(self, h + Vector3(sin(a), 0, cos(a)) * 4.2 * sqrt(randf()) * float(i > 0), 0.95, 0.85 + 0.11 * i, 0.70)
		"giant":
			fight.eruption(self, h, 2.8, 1.35, 1.9)
		"dragon":
			_lane(position, _dir, 3.0, 13.0, 1.0, 1.35)
			var side := Vector3(_dir.z, 0, -_dir.x)
			fight.later(0.75, func() -> void:
				if not dead:
					_lane(fight.hero.position - side * 6.5, side, 3.0, 13.0, 1.0, 1.35))
		"hush":
			fight.eruption(self, position, 5.2, 1.55, 1.45, true)


## A stretch of ground that will be cut.
func _lane(from: Vector3, dir: Vector3, wide: float, far: float, wait_: float, power: float) -> void:
	Fx.warn(fight.world, from, Vector2(wide, far), wait_, true, atan2(dir.x, dir.z), FIRE)
	_lanes.append([wait_, from, dir, wide, far, power])


func _in(q: Array, p: Vector3) -> bool:
	var d := p - (q[1] as Vector3)
	var u := d.dot(q[2])
	return u > -0.2 and u < float(q[4]) and (d - (q[2] as Vector3) * u).length() < float(q[3]) * 0.5 + 0.15


func _burn(delta: float) -> void:
	for q: Array in _lanes.duplicate():
		q[0] -= delta
		if q[0] > 0.0:
			continue
		_lanes.erase(q)
		fight.snd.play("whoosh", -1.0, 0.6)
		fight.shake(0.06)
		for i in 6:
			Fx.burst(fight.world, (q[1] as Vector3) + (q[2] as Vector3) * float(q[4]) * (i + 0.5) / 6.0 + Vector3(0, 0.1, 0), Color(2.4, 0.70, 0.12), 14, 5.0, 0.5, 0.10, Vector3.UP, 30, -8.0)
		if _in(q, fight.hero.position):
			fight.hurt_hero(self, q[5], fight.hero.position - (q[2] as Vector3))


# ---------------------------------------------------------------- 九百九十九

## Where the boy sits. Elsewhere (on a walk, or in thought) a patch of ground stands for him.
func _boy() -> Vector3:
	if fight.world.has_method("heart"):
		return fight.world.heart()
	return open_place()


func _count(delta: float) -> void:
	if _tally < 0.0:
		_next_count -= delta
		if _next_count <= 0.0 and hp < full * 0.86 and state == "walk":
			_haven = _boy()
			_tally = COUNT
			_said = 0
			fight.hud.say("他快数到头了。——到他身边去。")
			Fx.warn(fight.world, _haven, Vector2.ONE * SAFE * 2.0, COUNT, false, 0.0, Color(0.25, 0.85, 0.95))
			Fx.light(fight.world, _haven + Vector3(0, 1.5, 0), Color(0.5, 0.9, 1.0), 3.0, 5.0, COUNT)
			for i in 9:
				var a := TAU * i / 9.0
				Fx.warn(fight.world, _haven + Vector3(sin(a), 0, cos(a)) * 5.6, Vector2.ONE * 4.0, COUNT, false, 0.0, FIRE)
		return
	_tally -= delta
	var at := int((COUNT - _tally) / COUNT * 4.0)
	if at >= _said and _said < 4:
		fight.hud.word(_haven + Vector3(0, 1.7, 0), "九百九十" + ["六", "七", "八", "九"][_said])
		fight.snd.play("bell", -9.0, 1.5 + 0.1 * _said)
		_said += 1
	if _tally <= 0.0:
		_tally = -1.0
		_next_count = lerpf(13.0, 21.0, hp / full)
		fight.snd.play("boom", 2.0, 0.55)
		fight.shake(0.24)
		fight.world.surge = 1.6
		for i in 26:
			var a := TAU * i * 0.618
			var r := 2.6 + 6.0 * sqrt(i / 26.0)
			Fx.burst(fight.world, _haven + Vector3(sin(a) * r, 0.1, cos(a) * r), Color(2.8, 0.75, 0.12), 16, 7.0, 0.8, 0.14, Vector3.UP, 24, -7.0)
		var d := fight.hero.position - _haven
		d.y = 0.0
		if d.length() > SAFE + 0.25:
			fight.hurt_hero(self, 2.1, _haven)


func lure() -> Vector3:
	if dead or _tally < 0.0 or _tally > COUNT * 0.75:
		return Vector3.INF
	var d := fight.hero.position - _haven
	return _haven + Vector3(d.x, 0, d.z).normalized() * 1.0 if Vector2(d.x, d.z).length() > SAFE - 0.5 else Vector3.INF


func threat() -> Vector3:
	for q: Array in _lanes:
		if q[0] < 0.20 and _in(q, fight.hero.position):
			var side := Vector3(q[2].z, 0, -q[2].x)
			return side * (1.0 if (fight.hero.position - (q[1] as Vector3)).dot(side) >= 0.0 else -1.0)
	return super()


func _stagger() -> void:
	if state == "art":
		return
	super()


func _die(away: Vector3) -> void:
	_tally = -1.0
	_lanes.clear()
	super(away)
