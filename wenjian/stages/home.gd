extends Snow
## 沈家剑阁: a house that burned twelve years ago, its yard lit tonight by paper lanterns. Ash lies where snow lies elsewhere,
## and takes the print of a living foot; those who came back leave none.

const W := 8.2
const N := -4.3
const S := 4.6
const FORGE := Vector2(4.6, -4.6)
const FATHER := Vector2(3.0, -3.3)
const WARM := Color(1.0, 0.80, 0.56)
const SICK := Color(0.36, 1.0, 0.48)

var _lamps := PaperLamps.new()
var _walk: Array = []         # those who go about their work: [person, from, to, seconds for the way, offset]
var _wave := 0
var _fire := -1.0             # seconds he has been burning
var _dad: Person


func _build() -> void:
	faded.append("rubble")
	peace = true
	place = "沈家剑阁"
	cam_dist = 19.0
	mossy = 0.28
	gleam = 0.85
	ground.rotation_degrees.y = -10
	_light()
	var m := lay(46, 40, Vector2(0, -3.0), "pave", 0.4)
	m.set_shader_parameter("damp", 0.35)
	m.set_shader_parameter("moss", 0.55)
	m.set_shader_parameter("dirt", 1.0)
	m.set_shader_parameter("snow", Color(0.215, 0.205, 0.20))
	m.set_shader_parameter("wet", Vector3(0.40, 0.40, 0.41))
	_walls()
	_house()
	_lights()
	_green()
	mist(Vector3(0, 0, -1.6), Vector3(34, 0.9, 22), Color(0.55, 0.68, 0.95), 1.0)
	Money.strew(ground, Vector3(-0.6, 0, -0.2), Vector2(W - 0.8, 4.0), 420, 3, func(x: float, z: float) -> bool: return absf(x) < W and z < S)
	Money.fall(ground, Vector3(0, 0, -0.5), Vector2(8, 4.5))
	prints()
	hero.position = at(-1.0, 4.0)


func at(x: float, z: float, y := 0.0) -> Vector3:
	return ground.to_global(Vector3(x, y, z))


func swept(x: float, z: float) -> float:
	var path := smoothstep(1.7, 0.4, absf(x + 1.0 + 0.4 * sin(z * 0.9))) * 0.55 + smoothstep(1.6, 0.3, absf(z + 1.2 + 0.3 * sin(x * 0.8))) * 0.45
	var patch := 0.35 + 0.30 * sin(x * 0.73 + z * 0.41) * sin(z * 0.62 - x * 0.27)
	return clampf(maxf(path, patch) if absf(x) < W + 1.0 and z > N - 5.0 and z < S + 1.6 else 0.0, 0.0, 0.85)


func rise(x: float, z: float) -> float:
	var out := maxf(absf(x) - W - 2.0, maxf(N - 5.6 - z, z - S - 1.0))
	if out > 0.0:
		return (0.12 * sin(x * 0.7 + z) + 0.16 * minf(out, 4.0)) * smoothstep(0.0, 1.0, out) if z < S else -smoothstep(0.0, 4.0, out) * 1.4
	return 0.0


func inside(p: Vector3) -> Vector3:
	var l := ground.to_local(p)
	l.x = clampf(l.x, -W + 0.5, W - 0.5)
	l.z = clampf(l.z, N + 0.6, S - 0.2)
	return ground.to_global(l)


func _look() -> Vector3:
	var l := ground.to_local(hero.position)
	return at(clampf(l.x * 0.8, -4.6, 4.6), l.z * 0.6 - 1.3)


func _light() -> void:
	_sky()
	env.background_color = Color(0.030, 0.042, 0.066)
	env.ambient_light_color = Color(0.46, 0.54, 0.76)
	env.ambient_light_energy = 0.62
	env.fog_light_color = Color(0.060, 0.075, 0.105)
	env.fog_density = 0.004
	env.volumetric_fog_density = 0.010
	env.volumetric_fog_albedo = Color(0.90, 0.88, 0.86)
	sun(Vector3(-6.0, 8.5, 1.5), Color(0.62, 0.76, 1.0), 1.55, true)
	sun(Vector3(5, 7, 8), Color(0.55, 0.66, 1.0), 0.30)
	sun(Vector3(3, 6, 8), Color(1.0, 0.94, 0.88), 0.70, false, 2)


## What is left of the walls: burnt plaster with a moon gate on either side, stumps along the front.
func _walls() -> void:
	var w := Color(0.60, 0.58, 0.57)
	prop("ruinwall", Vector3(-W - 1.4, 0, 0.4), 3.3, 90.0, w)
	prop("ruinwall", Vector3(W + 1.4, 0, -0.4), 3.3, -90.0, w)
	prop("ruinwall", Vector3(0.6, 0, N - 4.6), 3.5, 0.0, w)
	prop("ruinwall", Vector3(9.4, 0, N - 3.4), 3.2, -24.0, w)
	prop("ruinwall", Vector3(-11.4, 0, N - 3.6), 3.2, 30.0, w)
	var st := stone(Color(0.40, 0.39, 0.39), 0.5)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i in 13:
		var x := -W - 0.6 + i * 1.42
		if absf(x + 1.0) < 1.3:
			continue
		var h := rng.randf_range(0.22, 0.62)
		var b := block(Vector3(rng.randf_range(1.0, 1.4), h, 0.42), Vector3(x, h * 0.5 - 0.03, S + 0.75 + rng.randf_range(-0.06, 0.06)), st, null, 0.05)
		b.rotation.y = rng.randf_range(-0.05, 0.05)
	for q: Array in [[-6.4, 3.9, 0.55], [6.9, 3.6, 0.7], [7.3, -1.8, 0.6], [-7.2, -2.0, 0.5], [1.6, -4.4, 0.5]]:
		prop("rubble", Vector3(q[0], -0.04, q[1]), q[2], q[0] * 60.0, Color(0.84, 0.82, 0.82), 0.4)


func _house() -> void:
	var w := Color(0.66, 0.63, 0.62)
	prop("ruin", Vector3(-4.6, 0, N - 4.2), 6.2, 12.0, w)
	prop("ruin", Vector3(6.4, 0, N - 6.0), 5.6, 200.0, w * 0.85)
	prop("ruin", Vector3(-14.6, 0, -3.4), 5.0, 70.0, w * 0.7)
	prop("tablets", Vector3(-4.6, 0, N - 0.5), 2.0, 0.0, Color(0.95, 0.92, 0.90), 1.0)
	prop("forge", Vector3(FORGE.x, 0, FORGE.y), 1.45, -18.0, Color(0.72, 0.70, 0.70), 1.1)
	# embers have been put into the furnace again
	_lamp(at(FORGE.x - 0.1, FORGE.y + 0.9, 0.7), Color(1.0, 0.42, 0.13), 2.4, 4.4)
	motes(Vector3(FORGE.x, 1.3, FORGE.y), Color(1.0, 0.42, 0.10), 26, 2.4, 0.03, Vector2(0.3, 0.9))
	# candles before the tablets, and the smoke of the incense
	_lamp(at(-4.6, N + 0.35, 1.35), Color(1.0, 0.62, 0.26), 2.6, 4.2, false)
	motes(Vector3(-4.6, 1.5, N - 0.35), Color(0.10, 0.10, 0.12), 22, 4.0, 0.55, Vector2(0.25, 0.5), 0.06)
	motes(Vector3(-4.6, 0.7, N + 0.2), Color(1.0, 0.55, 0.16), 14, 2.6, 0.03, Vector2(0.3, 0.8), 0.5)
	# the small door behind it
	var dark := stone(Color(0.20, 0.19, 0.19), 0.4)
	block(Vector3(0.16, 1.25, 0.24), Vector3(7.0, 0.6, N - 0.6), dark, null, 0.02)
	block(Vector3(0.16, 1.25, 0.24), Vector3(7.9, 0.6, N - 0.6), dark, null, 0.02)
	block(Vector3(1.2, 0.18, 0.3), Vector3(7.45, 1.30, N - 0.6), dark, null, 0.02)
	var hole := StandardMaterial3D.new()
	hole.albedo_color = Color(0.008, 0.009, 0.012)
	block(Vector3(0.8, 1.2, 0.06), Vector3(7.45, 0.6, N - 0.66), hole, null, 0.0)
	# paper things brought for the dead
	for q: Array in [["phorse", -7.3, 1.6, 1.75, 100.0, 0.5], ["phorse", -7.1, 3.0, 1.7, 80.0, 0.5], ["phouse", 2.4, N - 1.5, 2.1, -14.0, 0.8]]:
		var p := prop(q[0], Vector3(q[1], 0, q[2]), q[3], q[4], Color(0.92, 0.90, 0.88), q[5])
		_lit(p, 0.16)


## Paper with a candle behind it.
func _lit(p: Node3D, much: float) -> void:
	if p == null:
		return
	var m := (p.get_child(0) as MeshInstance3D).get_surface_override_material(0) as StandardMaterial3D
	m.metallic = 0.0
	m.metallic_texture = null
	m.emission_enabled = true
	m.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	m.emission_texture = m.albedo_texture
	m.emission = Color(1.0, 0.74, 0.48)
	m.emission_energy_multiplier = much


func _lights() -> void:
	ground.add_child(_lamps)
	var pole := StandardMaterial3D.new()
	pole.albedo_color = Color(0.10, 0.08, 0.07)
	var tops := {}
	for q: Array in [["a", -7.9, 3.9], ["b", 7.9, 3.9], ["c", -7.9, -3.6], ["d", 7.9, -3.4], ["e", 0.7, -5.2]]:
		block(Vector3(0.10, 4.2, 0.10), Vector3(q[1], 2.1, q[2]), pole, null, 0.02)
		tops[q[0]] = Vector3(q[1], 4.15, q[2])
	for q: Array in [["a", "c", 6], ["c", "e", 7], ["e", "d", 6], ["d", "b", 6]]:
		_lamps.string(tops[q[0]], tops[q[1]], q[2], 0.75)
	_lamps.done()
	for q: Array in [[-5.4, 0.8], [5.2, 0.9], [-1.4, -2.4], [0.2, 3.0], [-4.4, -4.6]]:
		var l := _lamp(at(q[0], q[1], 2.5), WARM, 4.2, 6.4, false)
		_lamps.lights.append(l)


func _green() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 14
	var xs: Array[Transform3D] = []
	for i in 210:
		var x := rng.randf_range(-W - 1.5, W + 1.5)
		var z := rng.randf_range(N - 3.6, S + 0.9)
		if swept(x, z) > 0.52 or Vector2(x - FORGE.x, z - FORGE.y).length() < 1.5:
			continue
		tuft(xs, Vector3(x, 0, z), rng, 0.09, 1.3)
	grass(xs)
	for q: Array in [["dead", -10.4, -6.6, 6.2], ["dead", 11.8, -5.0, 5.4], ["willow", 14.0, 0.4, 6.4], ["bamboo", -12.4, 3.0, 4.6], ["bamboo", 12.4, 4.6, 4.4], ["bamboo", 3.4, N - 8.2, 5.0]]:
		prop(q[0], Vector3(q[1], rise(q[1], q[2]) - 0.1, q[2]), q[3], q[1] * 47.0, Color(0.52, 0.56, 0.56))
	for i in 40:
		var x := rng.randf_range(-24, 24)
		var z := rng.randf_range(-22, 2)
		if absf(x) < 13.5 and z > -13.0:
			continue
		var g := rng.randf_range(0.40, 0.56)
		prop("fir2", Vector3(x, rise(x, z) - 0.2, z), rng.randf_range(5, 8), rng.randf_range(0, 360), Color(g, g * 1.04, g * 1.06))


func _opened(_layer: CanvasLayer) -> void:
	fight.snd.under("night", -28.0)
	if Me.d.flags.has("spared") or not Me.d.flags.has("killed"):
		person("elder", at(-4.2, 3.7), 1.62, 150.0)
	else:
		person("redpaper", at(-4.2, 3.7), 1.62, 150.0)
	if Me.d.flags.has("let_go"):
		var u := Umbrella.new()
		ground.add_child(u)
		u.position = Vector3(-2.7, 0.06, N + 0.2)
		u.rotation_degrees = Vector3(0, 150, 38)
		spot("white", at(-3.0, N + 1.0), 1.2)
	else:
		person("umb", at(-4.6, N + 1.35), 1.80, 180.0)
	spot("tablets", at(-6.0, N + 1.1), 1.2)
	spot("smalldoor", at(7.3, N + 0.8), 1.2)
	spot("out", at(-1.0, S - 0.3), 1.0, "离开")
	if Me.d.flags.has("c4_father"):
		_lamps.turn(Color(0.20, 0.19, 0.20))
		return
	_dad = person("father", at(FATHER.x, FATHER.y), 1.84, -20.0)
	for q: Array in [["servant", -6.6, 0.6, 1.0, 0.9, 9.0], ["", 1.2, 2.8, 6.4, 1.6, 8.0], ["", -2.2, -3.0, -6.6, -1.8, 7.0], ["", 5.4, 3.4, -0.4, 1.7, 10.0]]:
		var p := person("servant", at(q[1], q[2]), [1.46, 1.66, 1.58, 1.52][_walk.size()], 0.0, false) if q[0] != "" else _other(_walk.size(), at(q[1], q[2]))
		_walk.append([p, at(q[1], q[2]), at(q[3], q[4]), q[5], _walk.size() * 3.1])
	fight.cleared.connect(_beaten)


## Somebody who came back but has nothing to say.
func _other(i: int, where: Vector3) -> Person:
	var p := Person.make(self, ["servant", "man", "liu", "pei"][i % 4], where, 1.62, 0.0)
	p.pale()
	return p


func _live(delta: float) -> void:
	for q: Array in _walk:
		var p: Person = q[0]
		if not is_instance_valid(p):
			continue
		if talk.busy() and p.global_position.distance_to(hero.position) < 2.4:
			continue
		q[4] += delta
		var k := fposmod(q[4] / q[3], 2.0)
		var out := k < 1.0
		var u: float = smoothstep(0.08, 0.92, k if out else 2.0 - k)
		p.global_position = (q[1] as Vector3).lerp(q[2], u)
		var v: Vector3 = (q[2] - q[1]) * (1.0 if out else -1.0)
		p.home = atan2(v.x, v.z)
	if talk.node == "father_6" and talk.line >= 2 or talk.node == "home_after":
		_lamps.turn(SICK if talk.node == "father_6" else WARM)
	if talk.node == "home_after" and talk.line >= 1:
		_kindle(delta)
	elif _fire >= 0.0:
		_kindle(delta)


## He burns slowly while he speaks, and is gone soon after.
func _kindle(delta: float) -> void:
	if _dad == null:
		return
	if _fire < 0.0:
		_fire = 0.0
		people.erase(_dad)         # nobody talks to a man on fire twice
		var h := hero.position
		_dad.global_position = hold_in(h + Vector3(1.3, 0, -0.5))
		fight.snd.play("boom", -8.0, 1.3)
		Fx.burst(self, _dad.global_position + Vector3(0, 1.0, 0), Color(2.4, 0.5, 0.2), 40, 3.6, 0.7, 0.08)
		_lamp(_dad.global_position + Vector3(0, 1.0, 0.3), Color(1.0, 0.48, 0.16), 2.6, 4.6, false)
	_fire += delta
	if fmod(_fire, 0.14) < delta:
		Fx.burst(self, _dad.global_position + Vector3(randf_range(-0.3, 0.3), randf_range(0.5, 1.5), 0.1), Color(2.4, 0.9, 0.2), 5, 0.9, 1.4, 0.04, Vector3.UP, 30, 0.8)
	var over := clampf((_fire - 1.0) / 4.0, 0.0, 1.0) if not talk.busy() else 0.0
	if not talk.busy() and not has_meta("gone"):
		set_meta("gone", _fire)
	if has_meta("gone"):
		over = clampf((_fire - float(get_meta("gone"))) / 3.6, 0.0, 1.0)
	_dad.scorch(0.5 + 0.6 * minf(1.0, _fire * 0.3), over)
	if over >= 1.0:
		_dad.queue_free()
		_dad = null
		_fire = -1.0
		embers[-1].set_meta("e", 0.0)
		_lamps.turn(Color(0.20, 0.19, 0.20))
		solids = solids.filter(func(s: Vector3) -> bool: return Vector2(s.x - at(FATHER.x, FATHER.y).x, s.y - at(FATHER.x, FATHER.y).z).length() > 0.1)


func _begin() -> void:
	Me.use("tale")
	Me.d.place = "home"
	Me.write()
	fight.state = "roam"
	fight.snd.music("calm", -16.0)
	fight.hud.title(place)
	if not Me.d.flags.has("c4_home"):
		soon("home", 2.0)


func _told(to: String) -> void:
	if to != "@fight_home":
		super(to)
		return
	peace = false
	_lamps.turn(SICK)
	fight.snd.play("bell", 0.0, 1.5)
	for q: Array in _walk:
		Paper.scraps(self, (q[0] as Person).global_position + Vector3(0, 0.8, 0), 20)
		people.erase(q[0])
		(q[0] as Person).queue_free()
	_walk.clear()
	_wave = 1
	fight.ambush(["caller", "paper", "paper", "archer"], [at(-5.4, -1.8), at(-3.6, 1.6), at(1.4, 2.8), at(6.4, 2.6)], _much(), _hard())
	fight.hud.say("幡影里有人在念账本：沈家，三十七件，未付。")


## Foes of an earlier chapter, made to stand up to who he has become: the same measure a walk uses.
func _much() -> float:
	return float(Me.s.atk) / 165.0 * 2.5


func _hard() -> float:
	return float(Me.s.hp) / 1500.0 * 1.9


func _beaten() -> void:
	if _wave == 1:
		_wave = 2
		fight.ambush(["caller", "caller", "archer", "paper", "paper"], [at(-6.0, 0.6), at(6.2, 0.4), at(0.4, 4.0), at(-1.6, -2.4), at(1.8, -2.4)], _much(), _hard())
		fight.hud.say("墙头上，又立起两杆幡。")
		return
	_wave = 3
	peace = true
	fight.snd.music("calm", -16.0)
	soon("home_after", 1.3)


func _retry() -> void:
	go("home", {"tale": true})
