extends "res://stages/hold.gd"
## 旧日: the same yard twelve years ago, on the last afternoon. Everything stands, everybody is in. While he counts to a hundred it gets dark.

const COOK := Vector2(-7.6, -1.2)
const OSMAN := Vector2(-4.6, -5.0)
const HATCH := Vector2(5.7, -4.0)
const GATE := Vector2(0.0, 4.7)

var _night_to := 0.0
var _night := 0.0
var _torches: Array[Node3D] = []
var _shown := ""
var _mom: Person
var _kid: Person
var _open := false


func _part(_p: String) -> int:
	return 3


func _late() -> bool:
	return true


func _build() -> void:
	super()
	Tale.home = false
	place = "十二年前"
	gleam = 0.7
	_door()
	hero.position = at(HATCH.x - 0.4, HATCH.y + 1.2)


## A low door of charred planks behind the forge: high enough for a child.
func _door() -> void:
	var st := stone(Color(0.50, 0.47, 0.45), 0.6)
	var wood := StandardMaterial3D.new()
	wood.albedo_texture = _tex("plank_c.jpg")
	wood.albedo_color = Color(0.50, 0.42, 0.38)
	wood.roughness = 0.9
	block(Vector3(2.3, 1.55, 0.7), Vector3(HATCH.x, 0.76, HATCH.y - 0.95), st, null, 0.06)
	block(Vector3(2.5, 0.16, 0.86), Vector3(HATCH.x, 1.60, HATCH.y - 0.95), st, null, 0.05)
	block(Vector3(0.78, 0.96, 0.08), Vector3(HATCH.x, 0.48, HATCH.y - 0.58), wood, null, 0.02)
	block(Vector3(0.92, 0.10, 0.12), Vector3(HATCH.x, 1.0, HATCH.y - 0.57), stone(Color(0.30, 0.29, 0.30), 0.8), null, 0.02)
	var glow := QuadMesh.new()
	glow.size = Vector2(0.70, 0.05)
	glow.material = Fx.glow_mat(Color(2.0, 0.7, 0.18))
	var m := MeshInstance3D.new()
	m.mesh = glow
	m.position = Vector3(HATCH.x, 0.05, HATCH.y - 0.52)
	ground.add_child(m)
	solids.append(Vector3(at(HATCH.x, HATCH.y - 0.95).x, at(HATCH.x, HATCH.y - 0.95).z, 0.8))


func _tree() -> void:
	prop("osman", Vector3(OSMAN.x, 0, OSMAN.y), 5.4, 20.0, Color(0.96, 0.94, 0.90), 0.55)
	prop("maple2", Vector3(TREE.x + 0.6, 0, TREE.y - 0.6), 5.8, 20.0, Color(0.95, 0.95, 0.90), 0.55)
	prop("htable", Vector3(-1.9, 0, 1.6), 0.95, 12.0, Color(0.96, 0.95, 0.93), 0.75)
	falling(40, Vector3(0.7, 0, 0.3), Color(1.0, 0.76, 0.22), 1.0)
	_fallen(420)


func _fallen(n: int) -> void:
	var q := PlaneMesh.new()
	q.size = Vector2(0.045, 0.045)
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.95, 0.66, 0.14)
	m.roughness = 0.9
	q.material = m
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = q
	mm.instance_count = n
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	for i in n:
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, rng.randf() * TAU), Vector3(OSMAN.x + 0.3 + rng.randfn(0, 1.5), 0.016, OSMAN.y + 1.5 + rng.randfn(0, 1.0))))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ground.add_child(mi)


## Where the herbs grow now there was a kitchen under the open sky.
func _beds() -> void:
	prop("stove", Vector3(COOK.x - 0.5, 0, COOK.y - 1.2), 1.7, 20.0, Color(0.92, 0.92, 0.90), 0.9)
	_lamp(at(COOK.x, COOK.y - 0.5, 0.6), Color(1.0, 0.52, 0.20), 1.6, 3.4, false)
	motes(Vector3(COOK.x - 0.5, 1.7, COOK.y - 1.2), Color(0.42, 0.42, 0.44), 16, 3.0, 0.5, Vector2(0.3, 0.7), 0.16)
	prop("laundry", Vector3(-8.0, 0, 3.1), 2.0, 14.0, Color(0.96, 0.96, 0.95), 0.7)
	prop("jars", Vector3(-W - 0.6, 0, -0.4), 0.9, 30.0, Color(0.95, 0.95, 0.95), 0.5)
	prop("horse", Vector3(-3.2, 0, 3.5), 0.72, 200.0, Color(0.95, 0.92, 0.90), 0.4)


func _opened(_layer: CanvasLayer) -> void:
	fight.snd.under("night", -44.0)
	fight.cleared.connect(func() -> void:
		peace = true
		fight.snd.music("calm", -18.0)
		soon("old_after", 1.8))
	if Me.d.flags.has("c6_night"):
		_dark(1.0)
		return
	person("mother", at(COOK.x + 1.0, COOK.y - 0.2), 1.66, 30.0)
	person("father2", at(7.9, N + 0.75), 1.84, -20.0)
	person("umb_y", at(HATCH.x - 1.5, HATCH.y + 0.1), 1.80, 20.0)
	person("boy", at(OSMAN.x + 0.7, OSMAN.y + 1.15), 1.26, 10.0)
	person("maid", at(-6.6, 3.5), 1.58, 40.0)
	person("pupil", at(4.7, 1.7), 1.72, 90.0)
	var other := Person.make(self, "pupil", at(6.5, 1.7), 1.70, -90.0)
	other.set_meta("extra", true)
	solids.append(Vector3(other.position.x, other.position.z, 0.34))
	_walk.append([_one("granny", 1.55), at(2.2, -2.9), at(-3.4, -2.4), 8.0, 0.0])
	_walk.append([_one("pupil", 1.68), at(-1.0, 3.9), at(7.6, 3.9), 9.0, 3.0])
	spot("horse", at(-2.6, 2.9), 0.9)
	spot("plaque_o", at(0.6, N + 0.5), 1.2, "匾")
	for q: Array in [[-7.2, 1.2], [-6.2, 0.8], [-8.2, 1.4]]:
		_beasts.append(Critter.put(self, "hen", at(q[0], q[1]), 1.0))
	_beasts.append(Critter.put(self, "cat", at(-1.2, N + 0.7)))
	_beasts.append(Critter.put(self, "dog", at(2.4, 2.8)))


## Somebody who only passes by.
func _one(who: String, tall: float) -> Person:
	var p := Person.make(self, who, at(0, 0), tall)
	p.set_meta("extra", true)
	return p


func _live(delta: float) -> void:
	super(delta)
	_night = move_toward(_night, _night_to, delta * 0.35)
	if _night > 0.0 and absf(_night - night) > 0.002:
		_set_night(_night * 0.68)
	var line: int = talk.line if talk.busy() else -1
	if talk.node == "bo_count" and line >= 0:
		_night_to = maxf(_night_to, clampf(line / 7.0, 0.0, 1.0))
		for p in people:
			if p.who == "boy" and line >= 1:
				p.visible = false
			if p.who in ["pupil", "maid"] and line >= 3:
				p.visible = false
		if line >= 3:
			_extras(false)
	elif talk.node == "old_after" and line >= 0:
		for f in get_children():
			if f is Foe and f.state == "kneel":           # smoke, like the rest of it
				f.state = "gone"
				f.t = 1.0
		if line >= 1 and _torches.is_empty():
			_dark(1.0)
		if line >= 3 and _mom == null:
			_mom = Person.make(self, "mother", at(-3.0, 0.4), 1.66)
			_kid = Person.make(self, "boy", at(-2.3, 0.1), 1.26)
		if _mom:
			_to(_mom, at(HATCH.x - 0.8, HATCH.y + 0.5), delta)
			_to(_kid, at(HATCH.x, HATCH.y + 0.1), delta)
			_kid.visible = line < 9
	elif talk.node == "old_after2" and line >= 3 and _mom:
		_kid.visible = false
		_to(_mom, at(GATE.x, GATE.y - 0.5), delta * 1.25)
		if line >= 5:
			for q in _torches:
				q.position = q.position.lerp((q.get_meta("to") as Vector3), 1.0 - exp(-delta * 1.6))
	elif Me.d.flags.has("c6_night"):
		if _mom:
			_mom.queue_free()
			_kid.queue_free()
			_mom = null
		if not _open and not talk.busy():
			_open = true
			spot("hatch", at(HATCH.x, HATCH.y + 0.2), 1.3, "小门")


## When she runs, the eye goes with her.
func _look() -> Vector3:
	if talk and talk.busy() and talk.node == "old_after2" and talk.line >= 3:
		return at(GATE.x, GATE.y + 2.4)
	return super()


## The people of that night must be seen.
func _nightly(k: float) -> void:
	super(k)
	env.ambient_light_color = Color(0.72, 0.74, 0.92) if k > 0.3 else env.ambient_light_color
	env.ambient_light_energy = maxf(env.ambient_light_energy, 0.34)
	for q: Array in _by_day.suns:
		var l: DirectionalLight3D = q[0]
		if l.light_cull_mask == 2:
			l.light_energy = float(q[1]) * lerpf(1.0, 0.85, k)


func _to(p: Person, goal: Vector3, delta: float) -> void:
	var d := goal - p.global_position
	d.y = 0.0
	if d.length() > 0.08:
		p.global_position += d.normalized() * minf(d.length(), 3.0 * delta)
		p.home = atan2(d.x, d.z)
		p.body.rotation.y = p.home


func _extras(on: bool) -> void:
	for c in get_children():
		if c.has_meta("extra"):
			c.visible = on
	for b in _beasts:
		b.visible = on


## Night, and red lights over the wall.
func _dark(k: float) -> void:
	_night_to = k
	_night = maxf(_night, k * 0.9)
	for i in 7:
		var x := -6.3 + i * 2.1
		var n := Node3D.new()
		add_child(n)
		n.position = at(x, S + 0.6 + 0.4 * (i % 2), 1.7)
		n.set_meta("to", at(x * 0.45, S + 6.5 + (i % 3), 1.2))
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.30, 0.10)
		l.light_energy = 2.2
		l.omni_range = 5.2
		n.add_child(l)
		var p := motes(Vector3.ZERO, Color(1.0, 0.36, 0.08), 26, 0.8, 0.16, Vector2(0.6, 1.4), 0.10)
		p.reparent(n, false)
		p.position = Vector3.ZERO
		_torches.append(n)


func _told(to: String) -> void:
	if to != "@fight_old":
		super(to)
		return
	peace = false
	for p in people:
		p.visible = false
	_extras(false)
	solids = solids.filter(func(s: Vector3) -> bool: return not people.any(func(p: Person) -> bool: return Vector2(s.x - p.global_position.x, s.y - p.global_position.z).length() < 0.1))
	_dark(1.0)
	surge = 1.0
	fight.stage({"hp": 1.0, "atk": 1.0, "extra": 0, "story": true, "road": true, "fit": {"elder": [16.0, 6.0], "archer": [7.0, 4.4]}, "waves": [
		["院门没有响。是用钥匙开的。", ["raider", "raider", "raider"]],
		["他们进来的头一件事，是灭灯。", ["raider", "raider", "archer", "archer"]],
		["最后进来的那个人，摘下了斗笠。他那时候还很年轻。", ["elder"]]]})


func _begin() -> void:
	Me.use("tale")
	Me.d.place = "old"
	Me.write()
	fight.state = "roam"
	fight.snd.music("calm", -16.0)
	fight.hud.title(place)
	if not Me.d.flags.has("c6_begun"):
		soon("old", 2.0)


func _retry() -> void:
	go("old", {"tale": true})
