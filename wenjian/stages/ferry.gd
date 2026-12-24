extends Snow
## 渡口: a stone landing on a wide river at midnight. Hundreds of lotus lamps on the water, a ship made of paper,
## and the people of the town waiting in line, each with a red thread at the wrist.

const W := 8.6
const N := -3.7
const S := 4.7
const HER := Vector2(0.4, -2.7)
const LINE := [Vector2(15.4, 3.6), Vector2(13.2, 2.5), Vector2(11.6, 0.9), Vector2(10.4, -1.0), Vector2(9.2, -2.9)]

var _river: RiverLamps
var _far: RiverLamps
var _hang := PaperLamps.new()
var _ship: Node3D
var _threads: ImmediateMesh
var _hands: Array = []          # wrists the red threads go to
var _cut := -1.0                # seconds since the end was chosen
var _dawn := false
var _suns: Array[DirectionalLight3D] = []
var _crowd: Array = []          # [living, dead]


func _build() -> void:
	peace = true
	place = "渡口"
	cam_dist = 19.5
	gleam = 0.8
	ground.rotation_degrees.y = 6
	_light()
	var m := lay(58, 26, Vector2(2, 6.0), "pave", 0.4)
	m.set_shader_parameter("damp", 0.75)
	m.set_shader_parameter("moss", 0.3)
	m.set_shader_parameter("snow", Color(0.15, 0.165, 0.12))
	m.set_shader_parameter("wet", Vector3(0.36, 0.37, 0.39))
	_quay()
	_water()
	_boat()
	_things()
	mist(Vector3(2, -0.6, -6.0), Vector3(52, 1.3, 20), Color(0.50, 0.62, 0.95), 0.9)
	Money.strew(ground, Vector3(1, 0, 1.6), Vector2(12, 2.6), 300, 8, func(_x: float, z: float) -> bool: return z > -1.6 and z < 5.0)
	Money.fall(ground, Vector3(1, 0, 0.5), Vector2(11, 4.0), 30)
	prints()
	hero.position = at(-4.6, 3.4)


func at(x: float, z: float, y := 0.0) -> Vector3:
	return ground.to_global(Vector3(x, y, z))


func swept(x: float, z: float) -> float:
	var stone_ := smoothstep(5.6, 4.2, z + 0.4 * sin(x * 0.8)) * smoothstep(17.5, 15.5, absf(x - 3.0))
	return clampf(0.90 * stone_ - 0.40 * maxf(0.0, sin(x * 0.61 + 1.3 + 0.5 * sin(z)) * sin(z * 1.1 + 0.3 * x)) * smoothstep(-2.4, 0.6, z), 0.0, 0.9)


func rise(x: float, z: float) -> float:
	if z < N - 0.6:
		return -1.6
	var out := z - S - 1.0
	return -smoothstep(0.0, 6.0, out) * 1.2 + 0.05 * sin(x * 1.3) * smoothstep(0.0, 1.0, out)


func inside(p: Vector3) -> Vector3:
	var l := ground.to_local(p)
	l.x = clampf(l.x, -W + 0.4, W - 0.4)
	l.z = clampf(l.z, N + 0.5, S)
	return ground.to_global(l)


func _look() -> Vector3:
	var l := ground.to_local(hero.position)
	return at(clampf(l.x * 0.8, -5.0, 5.4), l.z * 0.6 - 2.0)


func _light() -> void:
	_sky()
	env.background_color = Color(0.020, 0.030, 0.052)
	env.ambient_light_color = Color(0.40, 0.50, 0.80)
	env.ambient_light_energy = 0.42
	env.fog_light_color = Color(0.045, 0.062, 0.100)
	env.fog_density = 0.0035
	env.volumetric_fog_density = 0.007
	_suns.append(sun(Vector3(-6.5, 8.0, 1.0), Color(0.62, 0.76, 1.0), 1.25, true))
	_suns.append(sun(Vector3(4, 6, 8), Color(1.0, 0.78, 0.60), 0.24))
	_suns.append(sun(Vector3(3, 6, 8), Color(1.0, 0.94, 0.88), 0.72, false, 2))


func _quay() -> void:
	var before := ground.find_children("*", "MeshInstance3D", false, false).size()
	var a := stone(Color(0.60, 0.62, 0.64))
	var dark := stone(Color(0.36, 0.38, 0.40), 0.3)
	var rng := RandomNumberGenerator.new()
	rng.seed = 8
	var x := -18.0
	while x < 21.0:
		var w := rng.randf_range(0.9, 1.7)
		block(Vector3(w - 0.015, 0.26, 0.56), Vector3(x + w / 2, -0.095 + rng.randf_range(-0.014, 0.014), N - 0.35 + rng.randf_range(-0.02, 0.02)), a, null, 0.035)
		x += w
	for c in 2:
		x = -18.0
		while x < 21.0:
			var w := rng.randf_range(0.6, 1.3)
			block(Vector3(w - 0.02, 0.44, 0.4), Vector3(x + w / 2, -0.45 - c * 0.46, N - 0.42 + rng.randf_range(-0.03, 0.05)), dark, null, 0.05)
			x += w
	for b: MeshInstance3D in ground.find_children("*", "MeshInstance3D", false, false).slice(before):
		b.layers = Mirror.WATER            # it lies between the mirror's eye and the water
	# planks out to the ship
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.17, 0.12, 0.085)
	wood.roughness = 0.9
	for k in 11:
		var b := block(Vector3(1.7, 0.07, 0.27), Vector3(8.6 + 0.02 * sin(k * 2.1), 0.02 + 0.05 * k, N - 0.5 - k * 0.29), wood, null, 0.01)
		b.rotation = Vector3(0.16, 0.02 * sin(k * 3.3), 0)
	for q: Array in [[-7.6, N - 0.7], [-2.6, N - 0.7], [4.4, N - 0.7]]:
		block(Vector3(0.24, 1.5, 0.24), Vector3(q[0], 0.1, q[1]), wood, null, 0.05)


func _water() -> void:
	var pm := PlaneMesh.new()
	pm.size = Vector2(130, 60)
	var m := MeshInstance3D.new()
	m.mesh = pm
	var s := ShaderMaterial.new()
	s.shader = load("res://fx/water.gdshader")
	s.set_shader_parameter("noise", _tex("cloud.png"))
	s.set_shader_parameter("deep", Color(0.020, 0.052, 0.078))
	s.set_shader_parameter("sky", Color(0.070, 0.105, 0.190))
	s.set_shader_parameter("glow", Color(0.55, 0.62, 0.80))
	s.set_shader_parameter("chop", 0.7)
	m.material_override = s
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.position = Vector3(0, -0.62, N - 30.4)
	m.layers = Mirror.WATER
	ground.add_child(m)
	Mirror.under(self, s, m.global_position.y)
	var clear := func(x: float, z: float) -> bool:
		return not (x > -8.0 and x < 10.4 and z > -0.4 and z < 4.0)        # where the ship lies
	_river = RiverLamps.lay(ground, Vector3(1.0, -0.60, N - 7.6), Vector2(44.0, 13.2), 210, 3, clear)
	_far = RiverLamps.lay(ground, Vector3(2.0, -0.60, N - 21.0), Vector2(56.0, 13.0), 190, 11)
	for q: Array in [[-9.0, -6.6], [-3.4, -9.6], [3.0, -10.6], [12.6, -7.0]]:
		_lamp(at(q[0], q[1], 0.6), Color(1.0, 0.58, 0.28), 1.5, 5.6, false)


func _boat() -> void:
	_ship = prop("pboat", Vector3(1.6, -0.95, N - 5.0), 9.6, 8.0, Color(0.74, 0.73, 0.72))
	if _ship:
		_screens = _screens.filter(func(s: Array) -> bool: return s[0] != _ship.get_child(0))
		var m := (_ship.get_child(0) as MeshInstance3D).get_surface_override_material(0) as StandardMaterial3D
		m.metallic = 0.0
		m.metallic_texture = null
		m.roughness = 0.92
		m.emission_enabled = true
		m.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
		m.emission_texture = m.albedo_texture
		m.emission = Color(1.0, 0.72, 0.46)
		m.emission_energy_multiplier = 0.20
	ground.add_child(_hang)
	var top := Vector3(1.6, 8.4, N - 5.0)
	for q: Array in [[Vector3(-7.2, 1.7, N - 4.4), 10], [Vector3(10.0, 2.1, N - 5.6), 10], [Vector3(-2.6, 2.3, N - 3.4), 7], [Vector3(5.4, 2.3, N - 3.6), 7]]:
		_hang.string(top, q[0], q[1], 0.5, 1.05)
	# along the landing
	var pole := StandardMaterial3D.new()
	pole.albedo_color = Color(0.10, 0.08, 0.07)
	var last := Vector3.ZERO
	for x: float in [-8.8, -3.0, 5.6, 11.4, 17.0]:
		block(Vector3(0.10, 3.2, 0.10), Vector3(x, 1.6, N - 0.1), pole, null, 0.02)
		var p := Vector3(x, 3.15, N - 0.1)
		if last != Vector3.ZERO and x != 5.6:
			_hang.string(last, p, 5, 0.6)
		last = p
	_hang.done()
	for q: Array in [[-5.6, -2.8, 2.2, 3.6], [1.2, -2.9, 2.2, 3.4], [6.6, -2.8, 2.2, 3.6], [1.4, -7.0, 3.6, 4.0], [12.0, 0.4, 2.8, 3.0]]:
		var l := _lamp(at(q[0], q[1], q[2]), Color(1.0, 0.76, 0.50), q[3], 7.0, false)
		_hang.lights.append(l)


func _things() -> void:
	var w := Color(0.70, 0.70, 0.72)
	prop("ferry", Vector3(-11.4, 0, -1.6), 3.7, 24.0, w)
	prop("willow", Vector3(-14.6, 0, 1.4), 7.0, 40.0, Color(0.62, 0.70, 0.60))
	prop("willow", Vector3(18.6, 0, -0.6), 7.4, 200.0, Color(0.62, 0.70, 0.60))
	prop("boat", Vector3(-6.4, -0.78, N - 2.3), 1.45, 12.0, Color(0.72, 0.72, 0.74))
	prop("jars", Vector3(-8.0, 0, -0.6), 0.85, 30.0, w, 0.5)
	prop("wood", Vector3(-8.0, 0, 3.4), 0.9, 80.0, w, 0.6)
	# her table, and what is waiting on it
	prop("table", Vector3(-2.3, 0, N + 0.75), 0.9, 4.0, w, 0.7)
	var paper := StandardMaterial3D.new()
	paper.albedo_color = Color(0.86, 0.84, 0.80)
	var red := StandardMaterial3D.new()
	red.albedo_color = Color(0.42, 0.05, 0.04)
	for i in 6:
		var b := block(Vector3(0.34, 0.05 + 0.02 * (i % 3), 0.24), Vector3(-2.75 + 0.18 * i, 0.93 + 0.03 * (i % 2), N + 0.72 + 0.06 * sin(i * 2.0)), red if i % 3 == 1 else paper, null, 0.0)
		b.rotation.y = i * 0.7
	for q: Array in [["phorse", -5.0, N + 0.5, 1.6, 10.0], ["phouse", 6.9, N + 0.2, 1.7, -8.0]]:
		var p := prop(q[0], Vector3(q[1], 0, q[2]), q[3], q[4], Color(0.92, 0.90, 0.88), 0.6)
		if p:
			var m := (p.get_child(0) as MeshInstance3D).get_surface_override_material(0) as StandardMaterial3D
			m.metallic = 0.0
			m.metallic_texture = null
	reeds([[-10.0, N - 0.8, 1.1, 40], [-13.0, N - 0.6, 1.2, 46], [13.6, N - 0.8, 1.0, 40], [16.4, N - 0.6, 1.2, 44]])
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	var xs: Array[Transform3D] = []
	for i in 170:
		var x := rng.randf_range(-15.0, 18.0)
		var z := rng.randf_range(S + 0.2, S + 2.6)
		tuft(xs, Vector3(x, rise(x, z), z), rng, 0.09, 1.25)
	grass(xs)


func _opened(_layer: CanvasLayer) -> void:
	fight.snd.under("river", -20.0)
	fight.snd.under("night", -32.0)
	person("seam", at(HER.x, HER.y), 1.74, 0.0)
	person("oldtao", at(-6.6, 1.6), 1.70, 70.0)
	_file()
	person("queue", at(7.9, -1.2), 1.52, 200.0)
	var mom := Person.make(self, "liu", at(8.75, -1.0), 1.66, 200.0)
	mom.pale()
	_crowd.append([people[-1], mom])
	_hands.append(people[-1])
	spot("line", at(-0.8, N + 0.6), 1.0, "河灯")
	_threads = ImmediateMesh.new()
	var mi := MeshInstance3D.new()
	mi.mesh = _threads
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(1.5, 0.08, 0.06)
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	fight.cleared.connect(func() -> void:
		peace = true
		fight.snd.music("calm", -16.0)
		soon("seam_after", 1.8))


## Two by two, a living hand in a paper one, from the road to the planks.
func _file() -> void:
	var who := ["man", "smith", "granny", "pei", "man", "han", "heng", "liu", "man", "xiaoman"]
	var dead := ["granny", "man", "liu", "man", "pei", "man", "granny", "smith", "liu", "granny"]
	var tall := [1.72, 1.80, 1.48, 1.60, 1.70, 1.75, 1.58, 1.64, 1.76, 1.50]
	var n := who.size()
	for i in n:
		var u := float(i) / (n - 1) * (LINE.size() - 1)
		var k := mini(int(u), LINE.size() - 2)
		var p: Vector2 = (LINE[k] as Vector2).lerp(LINE[k + 1], u - k)
		var v: Vector2 = (LINE[k + 1] - LINE[k]).normalized()
		var side := Vector2(-v.y, v.x) * 0.36
		var face := rad_to_deg(atan2(v.x, v.y)) + 6.0
		var a := Person.make(self, who[i], at(p.x + side.x, p.y + side.y), tall[i], face)
		var b := Person.make(self, dead[i], at(p.x - side.x, p.y - side.y), tall[(i + 3) % n], face)
		b.pale()
		_crowd.append([a, b])
		_hands.append(a)


func _live(delta: float) -> void:
	if _threads:
		_draw_threads()
	if _cut >= 0.0:
		_cut += delta
		_part(delta)


func _her() -> Vector3:
	for f in fight.foes:
		if is_instance_valid(f) and f.kind == "seam":
			return f.position + Vector3(0, 1.1, 0)
	return people[0].global_position + Vector3(0.1, 1.05, 0.2)


## From her fingers to every wrist, slack in the middle.
func _draw_threads() -> void:
	_threads.clear_surfaces()
	if _cut > 0.0 or _hands.is_empty() or fight.foes.any(func(f: Foe) -> bool: return is_instance_valid(f) and f is Fold):
		return             # among the four of her they would tell which one is real
	var o := _her()
	_threads.surface_begin(Mesh.PRIMITIVE_LINES)
	for i in range(0, _hands.size(), 1 if peace else 3):
		var p: Person = _hands[i]
		var e := p.global_position + Vector3(0, 0.82, 0)
		var sag := 0.35 + 0.05 * sin(_t * 1.3 + i)
		var last := o
		for k in range(1, 13):
			var u := k / 12.0
			var q := o.lerp(e, u) - Vector3(0, sag * 4.0 * u * (1.0 - u), 0)
			_threads.surface_add_vertex(last)
			_threads.surface_add_vertex(q)
			last = q
	_threads.surface_end()


## The paper people go: all at once if the thread was cut, one by one down to the water if they were let finish.
func _part(delta: float) -> void:
	for i in _crowd.size():
		if not is_instance_valid(_crowd[i][1]):
			continue
		var b: Person = _crowd[i][1]
		if not _dawn:
			if _cut > 0.4 + 0.05 * i:
				Paper.scraps(self, b.global_position + Vector3(0, 0.9, 0), 24)
				b.queue_free()
		elif _cut > 1.2 + 0.55 * i:
			var l := ground.to_local(b.global_position)
			l.z -= delta * 1.3
			l.y = minf(0.0, move_toward(l.y, -1.9 if l.z < N - 0.4 else 0.0, delta * 0.7))
			b.global_position = ground.to_global(l)
			b.home = ground.rotation.y + PI
			if l.y < -1.8:
				b.queue_free()
	if _dawn:
		var k := smoothstep(0.0, 9.0, _cut)
		env.background_color = Color(0.020, 0.030, 0.052).lerp(Color(0.50, 0.50, 0.58), k)
		env.ambient_light_color = Color(0.40, 0.50, 0.80).lerp(Color(0.66, 0.70, 0.84), k)
		env.fog_light_color = Color(0.045, 0.062, 0.100).lerp(Color(0.58, 0.52, 0.52), k)
		_suns[1].light_energy = lerpf(0.24, 1.9, k)
		_river.dim(1.0 - 0.7 * k)
		_far.dim(1.0 - 0.7 * k)
	else:
		var k := 1.0 - smoothstep(0.3, 3.0, _cut)
		_river.dim(0.12 + 0.88 * k)
		_far.dim(0.12 + 0.88 * k)


func _begin() -> void:
	Me.use("tale")
	Me.d.place = "ferry"
	Me.write()
	fight.state = "roam"
	fight.snd.music("calm", -17.0)
	fight.hud.title(place)
	soon("ferry", 2.0)


func _told(to: String) -> void:
	match to:
		"@fight_seam":
			var p := people[0]
			p.visible = false
			solids = solids.filter(func(s: Vector3) -> bool: return Vector2(s.x - p.global_position.x, s.y - p.global_position.z).length() > 0.1)
			peace = false
			var tao := people[1]       # out of the way of the swords
			solids = solids.filter(func(s: Vector3) -> bool: return Vector2(s.x - tao.global_position.x, s.y - tao.global_position.z).length() > 0.1)
			tao.global_position = at(-10.6, 1.4)
			fight.ambush(["seam"], [p.global_position])
			fight.hud.say("纸衣娘：“别动。量一量尺寸。”")
		"@end":
			_close()
		_:
			super(to)


func _close() -> void:
	_dawn = Me.d.flags.has("c4_wait")
	_cut = 0.001
	fight.snd.play("shard", 0.0, 0.7)
	if not _dawn:
		_hang.turn(Color(0.05, 0.05, 0.06))
	Me.write()
	await get_tree().create_timer(9.0 if _dawn else 5.0).timeout
	var tail := "阿蛮家的门，半个月后有人敲。敲得很响，还跺了跺脚。" if Me.d.flags.has("c4_read") else "她收了剪刀，第二天一早，往山上去了。"
	fight.hud.close_chapter("第四章　纸衣　完", tail, "hold")


func _retry() -> void:
	go("ferry", {"tale": true})
