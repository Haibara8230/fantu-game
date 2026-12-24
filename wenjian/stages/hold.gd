extends Snow
## 沈家剑阁 by daylight. The same yard that burned; what stands in it is what has been paid for. Every second visit is towards evening.

const W := 9.4
const N := -4.4
const S := 4.7
const HALL := Vector2(0.0, -8.6)
const FORGE := Vector2(9.2, -6.4)
const BOOKS := Vector2(-9.6, -6.6)
const BEDS := Vector2(-7.0, 1.2)
const YARD := Vector2(5.6, 1.6)
const TREE := Vector2(4.6, -5.6)

var _dusk := false
var _walk: Array = []        # [person, from, to, seconds, offset]
var _petals: MultiMeshInstance3D
var _beasts: Array[Critter] = []
var _duel := ""


func _part(p: String) -> int:
	return int(Me.d.hold[p])


func _build() -> void:
	Tale.road = false
	Tale.home = true
	peace = true
	place = "沈家剑阁"
	cam_dist = 20.5
	mossy = 0.36
	gleam = 0.6
	daylight = 1.0
	faded.append("rubble")
	_dusk = _late()
	ground.rotation_degrees.y = -6
	_light()
	var m := lay(60, 46, Vector2(0, -5.0), "pave", 0.4)
	m.set_shader_parameter("damp", 0.15)
	m.set_shader_parameter("moss", 0.45)
	m.set_shader_parameter("snow", Color(0.215, 0.285, 0.115))
	m.set_shader_parameter("meadow", 1.0)
	m.set_shader_parameter("wet", Vector3(0.47, 0.46, 0.43))
	m.set_shader_parameter("crag", Color(0.52, 0.52, 0.48))
	_walls()
	_hall()
	_tree()
	_forge()
	_books()
	_beds()
	_yard()
	_green()
	hero.position = at(-1.0, 3.6)


## Every second visit is towards evening.
func _late() -> bool:
	return int(Me.d.trip.done) % 2 == 1


func at(x: float, z: float, y := 0.0) -> Vector3:
	return ground.to_global(Vector3(x, y, z))


func swept(x: float, z: float) -> float:
	var hall := _part("hall")
	var ways := [[Vector2(0, 5.6), Vector2(0, -6.0), 1.15], [Vector2(-9.0, -2.6), Vector2(9.0, -2.6), 0.85]]
	if _part("forge") > 0:
		ways.append([Vector2(8.4, -2.6), Vector2(8.8, -4.6), 0.8])
	if _part("books") > 0:
		ways.append([Vector2(-9.0, -2.6), Vector2(-9.4, -4.8), 0.8])
	var best := 0.0
	var p := Vector2(x + 0.18 * sin(z * 1.7), z + 0.18 * sin(x * 1.3))
	for q: Array in ways:
		var near_ := Geometry2D.get_closest_point_to_segment(p, q[0], q[1])
		best = maxf(best, smoothstep(float(q[2]) + 0.35, float(q[2]) - 0.25, p.distance_to(near_)))
	if _part("yard") > 0:
		best = maxf(best, smoothstep(3.3, 2.7, Vector2((x - YARD.x) * 0.92, (z - YARD.y) * 1.15).length()))
	# before anything was built the weeds had half of it
	var worn: float = [0.50, 0.72, 0.86, 0.94][hall]
	return clampf(best * (worn + 0.12 * sin(x * 2.3 + z) * sin(z * 1.9)), 0.0, 0.95)


func rise(x: float, z: float) -> float:
	var out := maxf(absf(x) - W - 5.0, maxf(N - 9.0 - z, z - S - 1.4))
	if out <= 0.0:
		return 0.0
	return -smoothstep(0.0, 5.0, out) * 1.2 if z > S else (0.14 * sin(x * 0.7 + z) + 0.12 * minf(out, 6.0)) * smoothstep(0.0, 1.0, out)


func inside(p: Vector3) -> Vector3:
	var l := ground.to_local(p)
	l.x = clampf(l.x, -W + 0.4, W - 0.4)
	l.z = clampf(l.z, N + 0.4, S)
	return ground.to_global(l)


func _look() -> Vector3:
	var l := ground.to_local(hero.position)
	return at(clampf(l.x * 0.82, -6.2, 6.2), l.z * 0.62 - 1.7)


func _light() -> void:
	_sky()
	env.volumetric_fog_enabled = true
	env.volumetric_fog_density = 0.003
	env.fog_height_density = 0.0
	env.adjustment_contrast = 1.10
	env.adjustment_saturation = 1.08
	if _dusk:
		env.background_color = Color(0.52, 0.40, 0.36)
		env.ambient_light_color = Color(0.62, 0.58, 0.72)
		env.ambient_light_energy = 0.52
		env.fog_light_color = Color(0.62, 0.45, 0.36)
		env.fog_density = 0.0042
		env.tonemap_exposure = 0.95
		sun(Vector3(-9.0, 4.4, 3.2), Color(1.0, 0.66, 0.36), 2.5, true)
		sun(Vector3(6, 7, 6), Color(0.55, 0.62, 1.0), 0.34)
	else:
		env.background_color = Color(0.56, 0.68, 0.76)
		env.ambient_light_color = Color(0.62, 0.72, 0.86)
		env.ambient_light_energy = 0.62
		env.fog_light_color = Color(0.58, 0.67, 0.72)
		env.fog_density = 0.0036
		env.tonemap_exposure = 0.90
		sun(Vector3(-6.4, 8.6, 5.0), Color(1.0, 0.93, 0.80), 2.4, true)
		sun(Vector3(6, 7, 6), Color(0.66, 0.78, 1.0), 0.34)
	sun(Vector3(3, 6, 8), Color(1.0, 0.97, 0.94), 0.40, false, 2)


func _walls() -> void:
	var fixed := _part("hall") >= 2
	var n := "wall" if fixed else "ruinwall"
	var c := Color(0.95, 0.94, 0.92) if fixed else Color(0.78, 0.76, 0.74)
	prop(n, Vector3(-W - 4.4, 0, -1.6), 3.2, 90.0, c)
	prop(n, Vector3(W + 4.6, 0, -1.8), 3.2, -90.0, c)
	for x: float in [-5.4, 5.8] if fixed else [-5.0]:
		prop(n, Vector3(x, 0, N - 6.4), 3.2, 0.0, c)
	var st := stone(Color(0.72, 0.73, 0.72), 0.5)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i in 17:
		var x := -W - 2.4 + i * 1.45
		if absf(x) < 1.5:
			continue
		var h := 0.42 if fixed else rng.randf_range(0.16, 0.5)
		var b := block(Vector3(1.42 if fixed else rng.randf_range(0.9, 1.3), h, 0.42), Vector3(x, h * 0.5 - 0.03, S + 0.85), st, null, 0.05)
		b.rotation.y = 0.0 if fixed else rng.randf_range(-0.08, 0.08)
	if _part("hall") < 1:
		for q: Array in [[-5.4, 3.6, 0.6], [6.9, 3.2, 0.7], [7.3, -1.6, 0.6], [-3.6, -3.4, 0.5]]:
			prop("rubble", Vector3(q[0], -0.04, q[1]), q[2], q[0] * 60.0, Color(0.92, 0.90, 0.84), 0.4)


func _hall() -> void:
	var l := _part("hall")
	if l == 0:
		prop("ruin", Vector3(HALL.x, 0, HALL.y), 5.8, 0.0, Color(0.80, 0.76, 0.74))
		prop("hpile", Vector3(-3.4, 0, N - 0.9), 1.5, 24.0, Color(0.95, 0.94, 0.92), 0.9)
		return
	prop("hhall", Vector3(HALL.x, 0, HALL.y), 6.4, 90.0)
	prop("tablets", Vector3(0.0, 0.3, HALL.y + 1.2), 1.4, 0.0, Color(0.9, 0.88, 0.86))
	if l >= 2:
		var hang := PaperLamps.new()
		ground.add_child(hang)
		hang.turn(Color(1.0, 0.70, 0.40))
		hang.string(Vector3(-7.0, 3.6, N - 0.8), Vector3(-2.6, 3.7, N - 1.4), 5, 0.5)
		hang.string(Vector3(2.6, 3.7, N - 1.4), Vector3(7.0, 3.6, N - 0.8), 5, 0.5)
		hang.done()
		var pole := StandardMaterial3D.new()
		pole.albedo_color = Color(0.16, 0.10, 0.07)
		for x: float in [-7.0, 7.0]:
			block(Vector3(0.10, 3.7, 0.10), Vector3(x, 1.85, N - 0.8), pole, null, 0.02)
		for s: float in [-1.0, 1.0]:
			prop("hjar", Vector3(s * 3.0, 0, N - 0.5), 0.9, s * 40.0, Color.WHITE, 0.62)
	if l >= 3:
		prop("ding", Vector3(0.0, 0, N - 1.1), 1.35, 0.0, Color(0.90, 0.88, 0.84), 0.7)
		motes(Vector3(0.0, 1.6, N - 1.1), Color(0.16, 0.16, 0.17), 16, 5.0, 0.8, Vector2(0.2, 0.5), 0.12)
		for s: float in [-1.0, 1.0]:
			prop("lamp", Vector3(s * 2.9, 0, S - 0.1), 1.6, 0.0, Color(0.95, 0.95, 0.95), 0.3)


func _tree() -> void:
	var l := _part("hall")
	if l == 0:
		prop("dead", Vector3(TREE.x, 0, TREE.y), 4.2, 40.0, Color(0.62, 0.58, 0.56), 0.4)
		return
	prop("hbloom", Vector3(TREE.x, 0, TREE.y), [0.0, 4.6, 5.3, 6.0][l], 20.0, Color(1.0, 0.86, 0.88), 0.55)
	prop("htable", Vector3(TREE.x - 1.9, 0, TREE.y + 1.7), 0.95, 12.0, Color(0.96, 0.95, 0.93), 0.75)
	falling(26 + 16 * l, Vector3(0.9, 0, 0.3), Color(1.0, 0.72, 0.78), 0.95)
	_fallen(110 + 90 * l)


## Petals that have come down already.
func _fallen(n: int) -> void:
	var q := PlaneMesh.new()
	q.size = Vector2(0.07, 0.055)
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.95, 0.66, 0.72)
	m.roughness = 0.9
	m.vertex_color_use_as_albedo = true
	q.material = m
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = q
	mm.instance_count = n
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	for i in n:
		var p := Vector3(TREE.x + 1.2 + rng.randfn(0, 2.6), 0.016, TREE.y + 1.6 + rng.randfn(0, 1.9))
		mm.set_instance_transform(i, Transform3D(Basis.from_euler(Vector3(rng.randf_range(-0.2, 0.2), rng.randf() * TAU, 0)), p))
		mm.set_instance_color(i, Color(1, 1, 1).lerp(Color(1.0, 0.78, 0.82), rng.randf()))
	_petals = MultiMeshInstance3D.new()
	_petals.multimesh = mm
	_petals.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ground.add_child(_petals)


func _forge() -> void:
	var l := _part("forge")
	if l == 0:
		prop("forge", Vector3(FORGE.x - 0.4, 0, FORGE.y + 1.6), 1.45, -24.0, Color(0.88, 0.86, 0.84), 1.0)
		return
	prop("smithy", Vector3(FORGE.x, 0, FORGE.y), 4.1, -18.0, Color(0.96, 0.94, 0.92))
	_lamp(at(FORGE.x - 0.4, FORGE.y + 1.2, 1.2), Color(1.0, 0.46, 0.16), 2.2, 4.2, false)
	motes(Vector3(FORGE.x, 2.2, FORGE.y + 0.4), Color(1.0, 0.45, 0.12), 14 + 10 * l, 2.4, 0.03, Vector2(0.3, 0.9))
	if l >= 2:
		prop("hrack", Vector3(6.8, 0, N - 0.6), 1.3, -8.0, Color.WHITE, 0.6)
		prop("jars", Vector3(W + 1.0, 0, -2.4), 0.85, 30.0, Color(0.95, 0.95, 0.95), 0.5)
	if l >= 3:
		prop("forge", Vector3(W + 1.6, 0, -4.0), 1.5, -60.0, Color(0.95, 0.93, 0.92), 1.0)
		prop("banner", Vector3(6.0, 0, N - 1.6), 3.2, -10.0, Color(0.95, 0.9, 0.9), 0.2)


func _books() -> void:
	var l := _part("books")
	if l == 0:
		prop("rubble", Vector3(BOOKS.x, -0.04, BOOKS.y), 1.1, 30.0, Color(0.92, 0.90, 0.84), 0.9)
		prop("rubble", Vector3(BOOKS.x + 1.6, -0.04, BOOKS.y + 1.0), 0.7, 130.0, Color(0.92, 0.90, 0.84), 0.6)
		return
	prop("hbooks", Vector3(BOOKS.x, 0, BOOKS.y), 7.2, 16.0)
	_lamp(at(BOOKS.x + 0.4, BOOKS.y + 2.2, 2.0), Color(1.0, 0.72, 0.42), 1.0, 4.0, false)
	if l >= 2:
		for q: Array in [[-13.0, -7.4, 5.0], [-6.4, -9.6, 4.6], [-12.4, -9.4, 5.4]]:
			prop("bamboo", Vector3(q[0], -0.55, q[1]), q[2], q[0] * 50.0, Color(0.92, 0.98, 0.90))
		prop("table", Vector3(-7.0, 0, N - 0.1), 0.9, 14.0, Color(0.95, 0.94, 0.92), 0.7)
	if l >= 3:
		prop("crane", Vector3(-11.6, 0, -3.6), 1.7, 40.0, Color(0.96, 0.96, 0.94), 0.5)


func _beds() -> void:
	var l := _part("herbs")
	var xs := [[-8.0, 0.2], [-8.0, 2.4], [-5.2, 3.2]]
	for i in l:
		prop("hbeds", Vector3(xs[i][0], 0, xs[i][1]), 0.62, 90.0 if i < 2 else 0.0, Color.WHITE, 0.95)
	if l >= 2:
		prop("hdry", Vector3(-W - 0.9, 0, -1.2), 1.55, 70.0, Color.WHITE, 0.6)
	if l >= 3:
		prop("well", Vector3(-W - 1.0, 0, 3.8), 1.7, 20.0, Color(0.95, 0.95, 0.93), 0.9)


func _yard() -> void:
	var l := _part("yard")
	if l == 0:
		return
	prop("hrack", Vector3(W + 0.9, 0, 0.6), 1.3, -84.0, Color.WHITE, 0.6)
	var xs := [[8.4, 3.6, -30.0], [7.2, 4.4, -10.0], [9.0, 2.2, -60.0]]
	for i in l:
		prop("dummy", Vector3(xs[i][0], 0, xs[i][1]), 1.72, xs[i][2], Color(0.95, 0.94, 0.92), 0.3)
	if l >= 2:
		prop("drum", Vector3(W + 1.4, 0, -1.4), 2.0, -70.0, Color(0.96, 0.94, 0.92), 0.7)
	if l >= 3:
		for z: float in [3.0, 5.4]:
			prop("banner", Vector3(W + 1.6, 0, z), 3.2, -80.0, Color(0.95, 0.92, 0.92), 0.2)


func _green() -> void:
	var hall := _part("hall")
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	var xs: Array[Transform3D] = []
	for i in 1100:
		var x := rng.randf_range(-W - 4.0, W + 4.0)
		var z := rng.randf_range(N - 4.8, S + 2.0)
		if swept(x, z) > 0.45:
			continue
		if solids.any(func(s: Vector3) -> bool: return Vector2(at(x, z).x - s.x, at(x, z).z - s.y).length() < s.z):
			continue
		tuft(xs, Vector3(x, rise(x, z), z), rng, 0.11, 1.5 if hall == 0 else 0.8)
	grass(xs)
	for q: Array in [["willow", 14.6, 1.6, 6.6], ["willow", -15.6, 3.4, 6.2], ["bamboo", 13.4, -9.4, 5.0], ["bamboo", 3.0, -13.6, 5.4], ["bamboo", -3.4, -13.8, 5.0]]:
		prop(q[0], Vector3(q[1], rise(q[1], q[2]) - (0.55 if q[0] == "bamboo" else 0.1), q[2]), q[3], q[1] * 47.0, Color(0.92, 0.98, 0.88))
	for i in 60:
		var x := rng.randf_range(-30, 30)
		var z := rng.randf_range(-28, 2)
		if absf(x) < 17.0 and z > -15.0:
			continue
		var g := rng.randf_range(0.72, 0.95)
		prop("fir2", Vector3(x, rise(x, z) - 0.2, z), rng.randf_range(5, 8.5), rng.randf_range(0, 360), Color(g, g * 1.04, g * 0.98))


func _opened(_layer: CanvasLayer) -> void:
	fight.snd.under("night", -44.0)
	var f: Dictionary = Me.d.flags
	spot("p_hall", at(0.0, N + 0.5), 1.3, "正厅")
	spot("p_forge", at(7.9, N + 0.6), 1.25, "剑炉")
	spot("p_books", at(-8.4, N + 0.6), 1.25, "书阁")
	spot("p_herbs", at(-6.6, 1.2), 1.1, "药圃")
	spot("p_yard", at(6.4, 2.2), 1.25, "练功坪")
	spot("plum", at(TREE.x + 0.2, N + 0.4), 0.95, "山樱")
	spot("road", at(0.0, S - 0.1), 1.0, "出门")
	if f.has("ch5_done"):
		spot("mouth", at(5.9, N + 0.5), 0.9, "炉膛")
	if f.has("spared"):
		person("elder", at(-2.0, 4.2), 1.62, 160.0)
	if _part("hall") >= 1:
		person("taoist", at(TREE.x - 2.0, N + 0.75), 1.70, 20.0)
	if _part("hall") >= 2:
		person("liu", at(-2.6, N + 0.7), 1.68, 10.0)
		person("seam", at(-4.4, N + 0.8), 1.70, 20.0)
	if _part("forge") >= 1:
		person("smith", at(8.9, N + 0.7), 1.86, -40.0)
	if _part("books") >= 1:
		person("pei", at(-7.0, N + 1.0), 1.58, 20.0)
	if _part("herbs") >= 1:
		person("xiaoman", at(-5.5, 0.7), 1.52, -70.0)
		if f.has("gu_home"):
			var gu := person("xiaogu", at(-3.4, 2.2), 1.28, 0.0, false)
			_walk.append([gu, at(-3.4, 2.2), at(3.2, 2.8), 5.5, 0.0])
	if _part("yard") >= 1:
		person("lu", at(8.4, 0.6), 1.84, -70.0)
	if _part("yard") >= 2:
		person("umb", at(W - 0.5, -0.9), 1.80, -80.0)
	# a house that is lived in again draws animals
	if _part("herbs") >= 1:
		for q: Array in [[-7.6, 3.4], [-8.2, 2.7], [-7.0, 2.9]]:
			_beasts.append(Critter.put(self, "hen", at(q[0], q[1]), 1.0))
	if _part("hall") >= 1:
		_beasts.append(Critter.put(self, "cat", at(1.7, N + 0.9)))
	if _part("hall") >= 2:
		var dog := Critter.put(self, "dog", at(1.6, 3.0))
		dog.friend = hero
		_beasts.append(dog)
	fight.cleared.connect(_beaten)


func _live(delta: float) -> void:
	for q: Array in _walk:
		var p: Person = q[0]
		if not p.visible or talk.busy() or p.global_position.distance_to(hero.position) < 1.5:
			continue
		q[4] += delta
		var k := fposmod(q[4] / q[3], 2.0)
		p.global_position = (q[1] as Vector3).lerp(q[2], smoothstep(0.06, 0.94, k if k < 1.0 else 2.0 - k))
		var v: Vector3 = (q[2] - q[1]) * (1.0 if k < 1.0 else -1.0)
		p.home = atan2(v.x, v.z)


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo and not quiet() and e.physical_keycode == KEY_E and (near.get("who", "") as String).begins_with("p_"):
		get_viewport().set_input_as_handled()
		menu.house((near.who as String).trim_prefix("p_"))
		return
	super(e)


## A part has gone up a level: dust, and then the place as it is now.
func raised(part: String) -> void:
	var o: Vector2 = {"hall": HALL, "forge": FORGE, "books": BOOKS, "herbs": BEDS, "yard": YARD}[part]
	Me.next = {}
	for i in 5:
		Fx.burst(self, at(o.x + randf_range(-2, 2), o.y + randf_range(0, 2), 0.4), Color(0.80, 0.74, 0.62), 26, 2.6, 1.3, 0.22, Vector3.UP, 70, 1.0)
	jolt = 0.12
	fight.hud.title("%s　%s重" % [Hold.PARTS[part].name, ["一", "二", "三"][int(Me.d.hold[part]) - 1]])
	await get_tree().create_timer(1.1).timeout
	var l := ground.to_local(hero.position)
	go("hold", {"tale": true, "stand": [l.x, l.z], "quiet": true})


## 坐忘: an old opponent, met in thought.
func think_of(id: String) -> void:
	_duel = id
	peace = false
	for p in people:
		p.visible = false
	for b in _beasts:
		b.visible = false
	hero.position = at(YARD.x - 2.6, YARD.y + 0.6)
	surge = 1.5
	fight.snd.play("bell", -4.0, 0.7)
	create_tween().tween_property(env, "adjustment_saturation", 0.35, 1.2)
	fight.stage(Hold.duel(Me.d, id, Me.s))


func _beaten() -> void:
	if _duel == "":
		return
	var got := Hold.won(Me.d, _duel)
	_duel = ""
	peace = true
	Me.gain(got[0])
	Me.refresh()
	Me.write()
	fight.snd.music("calm", -15.0)
	fight.hud.title("心得" if got[2] else "又想通了一点")
	fight.hud.word(hero.position + Vector3(0, 2.2, 0), "修为 +%d　灵石 +%d%s" % [got[0], got[1], "　攻击永久加一分" if got[2] else ""])
	create_tween().tween_property(env, "adjustment_saturation", 1.08, 1.6)
	await get_tree().create_timer(1.6).timeout
	for f in get_children():
		if f is Foe:                        # only a thought: it goes like one
			f.state = "gone"
			f.t = 1.0
	for p in people:
		p.visible = true
	for b in _beasts:
		b.visible = true
	hero.heal(1.0)


func _told(to: String) -> void:
	if to == "@next":
		go(Tale.turn_page() if Tale.may_turn(Me.d) else String(Me.d.place), {"tale": true})
		return
	if to != "@walk":
		super(to)
		return
	if not Me.d.trip.on:
		Trip.start(Me.d, randi() % 1000000)
		Me.write()
	var n := Trip.here(Me.d.trip)
	if n.is_empty():
		menu.open("trip")
	else:
		go(n.place, {"trip": true})


func _begin() -> void:
	Me.use("tale")
	Me.falls = 0
	fight.state = "roam"
	fight.snd.music("calm", -17.0)
	var s: Array = Me.next.get("stand", [])
	if s.size() == 2:
		hero.position = hold_in(at(s[0], s[1]))
		focus = _look()
	if not Me.next.get("quiet", false):
		fight.hud.title(place)
	var who := Tale.start("welcome")
	if who != "hush":
		soon("welcome", 1.6)


func _retry() -> void:
	go("hold", {"tale": true})
