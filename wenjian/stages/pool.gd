extends Snow
## 寒潭: behind the hill, at night, snow falling. The water does not freeze. Someone stands there with an umbrella.

const R := Vector2(8.2, 5.6)          # half axes of the ground one can stand on
const STAND := Vector2(0.4, -3.6)

var _he: Foe


func _build() -> void:
	snowy = true
	place = "寒潭"
	peace = true
	cam_dist = 18.5
	ground.rotation_degrees.y = -8
	_light()
	lay(56, 46, Vector2(0, -4), "stone", 0.35).set_shader_parameter("combed", 1.0)
	_water()
	_things()
	prints()
	mist(Vector3(0.5, -0.4, -9.0), Vector3(30, 1.3, 16), Color(0.62, 0.76, 1.0), 0.9)
	falling(900, Vector3(0.35, 0, 0.1), Color(0.70, 0.82, 1.0), 0.85)
	hero.position = at(-1.2, 4.9)


func at(x: float, z: float, y := 0.0) -> Vector3:
	return ground.to_global(Vector3(x, y, z))


## How far outside the pool's rim, in metres; below zero is water.
func _shore(x: float, z: float) -> float:
	var v := Vector2((x - 0.5) / 9.6, (z + 10.4) / 5.4)
	return (v.length() - 1.0) * 5.8 + 0.30 * sin(x * 1.1) + 0.18 * sin(x * 2.7 + 1.0)


func swept(x: float, z: float) -> float:
	return smoothstep(1.0, 0.1, _shore(x, z)) * 0.9


func rise(x: float, z: float) -> float:
	var s := _shore(x, z)
	var n := 0.09 * (sin(x * 0.9 + z * 0.5) + sin(z * 1.4 - x * 0.6))
	if s < 0.5:
		return -smoothstep(0.5, -1.2, s) * 1.5
	var out := Vector2(x / (R.x + 1.2), (z - 0.6) / (R.y + 1.2)).length() - 1.0
	var h := smoothstep(0.0, 0.5, out) * (0.7 + n * 2.0)
	if z < -6.0:
		h = smoothstep(0.6, 4.0, s) * (0.9 + 0.12 * (-z - 6.0) + n)
	elif z > 5.0:
		h = -smoothstep(0.0, 0.9, out) * 1.8 + n * 0.5
	return h


func inside(p: Vector3) -> Vector3:
	var l := ground.to_local(p)
	var v := Vector2(l.x / R.x, (l.z - 0.6) / R.y)
	if v.length() > 1.0:
		v = v.normalized()
	l.x = v.x * R.x
	l.z = v.y * R.y + 0.6
	var s := _shore(l.x, l.z)
	if s < 0.55:
		l.z += 0.55 - s
	return ground.to_global(l)


func _look() -> Vector3:
	var l := ground.to_local(hero.position)
	return at(clampf(l.x * 0.85, -5.0, 5.0), l.z * 0.72 - 1.3)


func _light() -> void:
	_sky()
	env.background_color = Color(0.035, 0.050, 0.075)
	env.ambient_light_color = Color(0.40, 0.54, 0.80)
	env.ambient_light_energy = 0.27
	env.fog_light_color = Color(0.060, 0.090, 0.135)
	env.fog_density = 0.006
	env.fog_height = -1.0
	env.fog_height_density = 0.10
	env.volumetric_fog_density = 0.012
	# the moon behind thin snow cloud
	sun(Vector3(-7.0, 9.0, 2.0), Color(0.66, 0.80, 1.0), 1.0, true)
	sun(Vector3(5, 7, 8), Color(0.45, 0.62, 1.0), 0.20)
	sun(Vector3(-4, 6, 8), Color(0.90, 0.95, 1.0), 0.80, false, 2)


func _water() -> void:
	var pm := PlaneMesh.new()
	pm.size = Vector2(24, 15)
	var m := MeshInstance3D.new()
	m.mesh = pm
	var s := ShaderMaterial.new()
	s.shader = load("res://fx/still.gdshader")
	s.set_shader_parameter("noise", _tex("cloud.png"))
	s.set_shader_parameter("to_ground", Projection(ground.global_transform.affine_inverse()))
	m.material_override = s
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.position = Vector3(0.5, -0.42, -10.4)
	m.layers = Mirror.WATER
	ground.add_child(m)
	Mirror.under(self, s, m.global_position.y)
	# breath over the water: it is warmer than the air
	var p := motes(at(0.5, -9.0, -0.2), Color(0.035, 0.050, 0.070), 70, 7.0, 4.2, Vector2(0.05, 0.16), 0.0, 0.0, Vector3(8.0, 0.1, 3.4))
	p.preprocess = 7.0


func _things() -> void:
	var w := Color(0.82, 0.86, 0.94)
	for q: Array in [[-6.8, -5.4, 1.9, 0.0], [-8.2, -3.6, 1.4, 80.0], [7.6, -5.6, 2.3, 200.0], [8.9, -3.0, 1.3, 30.0], [-3.0, -15.6, 2.8, 50.0], [4.6, -16.2, 3.6, 140.0], [9.4, -12.0, 2.6, 10.0], [-9.4, -11.6, 3.0, 220.0]]:
		prop("snowrock", Vector3(q[0], rise(q[0], q[1]) - 0.15, q[1]), q[2], q[3], w)
	plum(Vector3(-6.9, 0, -0.6), 4.8, 200.0, 0.4, 4)
	prop("bamboo", Vector3(9.4, 0.2, 0.4), 4.2, 0.0, w)
	prop("bamboo", Vector3(10.0, 0.3, -1.4), 4.8, 90.0, w)
	lantern(Vector3(4.4, 0, 3.6), 1.7)
	lantern(Vector3(-4.8, 0, -3.5), 1.5)
	# a boat nobody has untied since the first snow
	var b := prop("boat", Vector3(5.6, -0.52, -6.9), 1.55, 62.0, w, 0.0, null, Vector3(4, 0, -5))
	if b:
		_screens = _screens.filter(func(s: Array) -> bool: return s[0] != b.get_child(0))
	for q: Array in [[-3.2, -4.9, 0.42], [-2.1, -5.0, 0.30], [2.9, -5.0, 0.36], [3.6, -4.4, 0.55], [-6.4, 6.3, 0.9], [-5.2, 7.2, 0.6], [6.9, 5.6, 1.1], [5.6, 6.9, 0.6], [1.4, 7.4, 0.5], [-1.0, 7.3, 0.7]]:
		prop("snowrock", Vector3(q[0], rise(q[0], q[1]) - 0.10, q[1]), q[2], q[0] * 77.0, w)
	reeds([[-4.4, -5.0, 1.0, 30], [-5.6, -4.8, 0.7, 24], [4.9, -4.9, 0.9, 34], [6.7, -4.6, 0.7, 22], [-7.6, 5.0, 0.8, 26], [-3.4, 7.1, 0.9, 22], [3.6, 7.0, 0.8, 24], [8.0, 4.4, 0.7, 24]])
	# he came round the plum tree and stopped at the water; nobody else has been here
	track([Vector2(-8.4, 1.6), Vector2(-5.2, 1.2), Vector2(-2.4, -0.9), Vector2(-0.3, -2.9), STAND])
	var rng := RandomNumberGenerator.new()
	rng.seed = 6
	for i in 130:
		var x := rng.randf_range(-27.0, 27.0)
		var z := rng.randf_range(-26.0, 6.0)
		if _shore(x, z) < 1.8 or Vector2(x / 11.0, (z - 0.6) / 8.6).length() < 1.0 or z > 2.0 and absf(x) < 13.0:
			continue
		var g := rng.randf_range(0.62, 0.86)
		if rng.randf() < 0.16:
			prop("dead", Vector3(x, rise(x, z) - 0.2, z), rng.randf_range(3.6, 5.2), rng.randf_range(0, 360), Color(g, g, g) * 0.7)
		else:
			prop("snowfir", Vector3(x, rise(x, z) - 0.2, z), rng.randf_range(4.4, 8.0), rng.randf_range(0, 360), Color(g, g * 1.03, g * 1.06))


func _opened(_layer: CanvasLayer) -> void:
	fight.snd.under("river", -30.0)
	var p := person("umb", at(STAND.x, STAND.y), 1.82, 170.0)
	var u := Umbrella.new()
	p.body.add_child(u)
	u.position = Vector3(0.34, 0.95, 0.10)
	u.rotation_degrees = Vector3(8, 0, -10)
	p.who = "umbrella"
	fight.cleared.connect(func() -> void:
		fight.snd.music("calm", -13.0)
		soon("umb_after", 1.6))


func _begin() -> void:
	Me.use("tale")
	Me.d.place = "pool"
	Me.write()
	fight.state = "roam"
	fight.snd.music("calm", -18.0)
	fight.hud.title(place)
	soon("pool", 2.0)


func _told(to: String) -> void:
	match to:
		"@fight_umb":
			var p: Person = people[0]
			p.visible = false
			solids = solids.filter(func(s: Vector3) -> bool: return Vector2(s.x - p.global_position.x, s.y - p.global_position.z).length() > 0.1)
			peace = false
			fight.ambush(["umb"], [p.global_position])
			_he = fight.foes[-1]
			fight.hud.say("沈怀璧：“让我看看，问尘到了你手里，还问不问。”")
		"@end":
			_close()
		_:
			super(to)


func _close() -> void:
	Me.d.place = "yard"
	Me.write()
	await get_tree().create_timer(2.0).timeout
	fight.hud.close_chapter("第二章　白伞　完", "伞在你手里。山顶的灰，还没有落。" if Me.d.flags.has("believed") else "三十七块牌位，还差一个人跪下。")


func _retry() -> void:
	go("pool", {"tale": true})
