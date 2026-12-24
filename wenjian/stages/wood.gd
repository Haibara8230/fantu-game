extends Stage
## 松林: a path along the mountainside at night. Uphill lies away from the camera, downhill falls into mist.

## x, z, half width of the way at each point
const WAY := [Vector3(-25, 0.6, 1.9), Vector3(-17.5, 1.8, 2.0), Vector3(-9.0, -0.4, 4.6), Vector3(-2.2, 1.4, 2.2), Vector3(5.0, -0.8, 4.8), Vector3(11.0, 1.0, 2.4), Vector3(18.5, -1.2, 5.2), Vector3(25.5, -2.6, 2.6)]
const PACKS := [
	{"flag": "wood_a", "hp": 1.0, "atk": 1.0, "x": -11.5, "say": "灌木后面，两点绿光。", "foes": ["wolf", "wolf"], "at": [Vector2(-6.0, -4.6), Vector2(-5.2, 1.6)]},
	{"flag": "wood_b", "hp": 1.15, "atk": 1.15, "x": 2.6, "say": "前后都有。它们会绕后。", "foes": ["wolf", "wolf", "wolf"], "at": [Vector2(9.0, -3.8), Vector2(9.2, 1.4), Vector2(-1.5, 1.2)]},
	{"flag": "wood_c", "hp": 1.35, "atk": 1.3, "x": 15.8, "say": "狼王。它一直在这儿等。", "foes": ["alpha", "wolf", "wolf"], "at": [Vector2(22.5, -2.6), Vector2(20.0, -5.6), Vector2(21.0, 2.4)]},
]

var _on := {}


func _build() -> void:
	place = "松林"
	tread = "leaf"
	cam_dist = 18.5
	_light()
	_earth()
	_road()
	_trees()
	_temple()
	_low()
	hero.position = ground.to_global(Vector3(-23.0, 0, 0.8))


func _opened(_layer: CanvasLayer) -> void:
	fight.snd.under("night", -20.0)
	spot("back", ground.to_global(Vector3(-24.6, 0, 0.6)), 1.3, "回镇")
	spot("temple", ground.to_global(Vector3(24.6, 0, -2.8)), 1.7, "查看")
	spot("bones", ground.to_global(Vector3(-3.4, 0, 2.4)), 1.4)
	fight.cleared.connect(_quiet_again)


func _begin() -> void:
	Me.use("tale")
	Me.d.place = "wood"
	Me.write()
	fight.state = "roam"
	fight.snd.music("calm", -16.0)
	fight.hud.title(place)
	if not Me.d.flags.has("wood_seen"):
		await get_tree().create_timer(1.8).timeout
		talk.begin("wood")


func _live(_delta: float) -> void:
	if fight.state != "roam" or quiet() or hero.dead or not fight.foes.is_empty():
		return
	var x := ground.to_local(hero.position).x
	for p: Dictionary in PACKS:
		if not Me.d.flags.has(p.flag) and _on.is_empty() and x > p.x:
			_on = p
			fight.hud.say(p.say)
			fight.ambush(p.foes, p.at.map(func(v: Vector2) -> Vector3: return ground.to_global(Vector3(v.x, 0, v.y))), p.hp, p.atk)


func _quiet_again() -> void:
	if _on.is_empty():
		return
	Me.d.flags[_on.flag] = true
	_on = {}
	hero.heal(0.25)
	Me.write()
	fight.snd.music("calm", -16.0)
	if Me.d.flags.has("wood_c"):
		fight.hud.say("庙里有烛光。")
	elif int(Me.d.bag.get("fang", 0)) >= 3 and Me.d.flags.has("wood_b"):
		fight.hud.say("狼牙够了。林子深处，还有什么在喘气。")


func felled(f: Foe) -> void:
	if f is Wolf:
		Me.d.bag["fang"] = int(Me.d.bag.get("fang", 0)) + (2 if f.kind == "alpha" else 1)
		fight.hud.word(f.global_position + Vector3(0, 0.8, 0), "妖狼牙")


## Fallen in the wood: he wakes at its edge, and what was cleared stays cleared.
func _retry() -> void:
	go("wood", {"tale": true})


# ---------------------------------------------------------------- the way

## Nearest point of the way: x, z, half width there.
func _near_way(x: float, z: float) -> Vector3:
	var best := Vector3.ZERO
	var least := 1e9
	for i in WAY.size() - 1:
		var a: Vector3 = WAY[i]
		var b: Vector3 = WAY[i + 1]
		var ab := Vector2(b.x - a.x, b.y - a.y)
		var u := clampf(Vector2(x - a.x, z - a.y).dot(ab) / ab.length_squared(), 0.0, 1.0)
		var q := a.lerp(b, u)
		q.z = lerpf(a.z, b.z, smoothstep(0.0, 1.0, u))
		var d := Vector2(x - q.x, z - q.y).length() - q.z
		if d < least:
			least = d
			best = q
	return best


## Metres outside the way; negative on it.
func _off(x: float, z: float) -> float:
	var q := _near_way(x, z)
	return Vector2(x - q.x, z - q.y).length() - q.z


func inside(p: Vector3) -> Vector3:
	var l := ground.to_local(p)
	var q := _near_way(l.x, l.z)
	var d := Vector2(l.x - q.x, l.z - q.y)
	var lim := q.z - 0.25
	if d.length() > lim:
		d = d.normalized() * lim
	l.x = clampf(q.x + d.x, -25.2, 26.0)
	l.z = q.y + d.y
	return ground.to_global(l)


func _rise(x: float, z: float) -> float:
	var q := _near_way(x, z)
	var d := Vector2(x - q.x, z - q.y).length() - q.z
	if d <= 0.0:
		return 0.0
	var up := smoothstep(-0.5, 0.5, (q.y - z) / maxf(q.z, 1.0))
	var k := smoothstep(0.0, 1.6, d) * d
	return lerpf(-0.62 * k, 0.42 * k, up) + 0.16 * smoothstep(0.0, 1.2, d) * (sin(x * 1.3 + z * 0.7) + sin(z * 1.9 - x * 0.6))


func _look() -> Vector3:
	var l := ground.to_local(hero.position)
	return ground.to_global(Vector3(clampf(l.x, -19.5, 20.5), 0, l.z * 0.8 - 0.4))


func _light() -> void:
	_sky()
	env.background_color = Color(0.030, 0.045, 0.062)
	env.ambient_light_color = Color(0.40, 0.52, 0.66)
	env.ambient_light_energy = 0.42
	env.fog_light_color = Color(0.050, 0.080, 0.105)
	env.fog_density = 0.0025
	env.fog_height = -1.2
	env.fog_height_density = 0.16
	env.volumetric_fog_density = 0.008
	env.volumetric_fog_anisotropy = 0.5
	# the moon stands on the camera's side: the trees show their faces and throw their shadows uphill
	sun(Vector3(-8.0, 9.0, 4.2), Color(0.82, 0.91, 1.0), 2.5, true)
	sun(Vector3(5, 7, 9), Color(0.50, 0.68, 0.95), 0.50)
	sun(Vector3(-5, 6, 8), Color(0.92, 0.96, 1.0), 0.85, false, 2)


func _earth() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var nx := 150
	var nz := 84
	var s := 0.5
	for i in nx + 1:
		for k in nz + 1:
			var x := (i - nx / 2) * s
			var z := (k - 52) * s
			var d := _off(x, z)
			st.set_color(Color(1.0 - smoothstep(-1.3, 0.5, d), smoothstep(1.0, 6.0, d) * 0.7, 0))
			st.add_vertex(Vector3(x, _rise(x, z), z))
	for i in nx:
		for k in nz:
			var a := i * (nz + 1) + k
			for q: int in [a, a + nz + 1, a + 1, a + 1, a + nz + 1, a + nz + 2]:
				st.add_index(q)
	st.generate_normals()
	var m := ShaderMaterial.new()
	m.shader = load("res://fx/earth.gdshader")
	m.set_shader_parameter("col", _tex("litter_c.jpg"))
	m.set_shader_parameter("bumps", _tex("litter_n.jpg"))
	m.set_shader_parameter("noise", _tex("cloud.png"))
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = m
	ground.add_child(mi)


## An old road: slabs half sunk, some gone, moss where nobody steps any more.
func _road() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	var mats := [stone(Color(0.86, 0.80, 0.68), 0.5), stone(Color(0.70, 0.66, 0.56), 0.5), stone(Color(0.58, 0.62, 0.44), 0.5)]
	for i in WAY.size() - 1:
		var a := Vector2(WAY[i].x, WAY[i].y)
		var b := Vector2(WAY[i + 1].x, WAY[i + 1].y)
		var dir := (b - a).normalized()
		var side := Vector2(-dir.y, dir.x)
		var s := 0.0
		while s < a.distance_to(b):
			var deep := rng.randf_range(0.52, 0.80)
			var x := -1.15 + rng.randf_range(-0.2, 0.2)
			while x < 1.05:
				var wide := rng.randf_range(0.55, 1.05)
				var o := a + dir * (s + deep * 0.5) + side * (x + wide * 0.5)
				if rng.randf() < 0.80 - 0.25 * absf(x + wide * 0.5):
					var q := block(Vector3(deep - 0.05, 0.16, wide - 0.05), Vector3(o.x, -0.066 + rng.randf_range(-0.022, 0.012), o.y), mats[rng.randi() % 3], null, 0.035)
					q.rotation = Vector3(rng.randfn(0, 0.018), -dir.angle() + rng.randfn(0, 0.035), rng.randfn(0, 0.018))
					q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				x += wide
			s += deep


func _trees() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 31
	var stood: Array[Vector2] = []
	var tries := 0
	while stood.size() < 92 and tries < 4000:
		tries += 1
		var x := rng.randf_range(-33.0, 33.0)
		var z := rng.randf_range(-19.0, 12.0)
		var q := _near_way(x, z)
		var d := _off(x, z)
		var south := z > q.y
		# nothing tall may stand between the camera and the way
		if d < 0.9 or (south and d < 6.8) or (absf(x - 25.0) < 3.6 and z < -2.0 and z > -10.0):
			continue
		if stood.any(func(o: Vector2) -> bool: return o.distance_to(Vector2(x, z)) < (1.7 if d < 6.0 else 2.3)):
			continue
		stood.append(Vector2(x, z))
		var r := rng.randf()
		var n := "fir" if r < 0.46 else ("fir2" if r < 0.78 else ("dead" if r < 0.90 else "pine"))
		var tall: float = {"fir": 8.6, "fir2": 5.6, "dead": 5.0, "pine": 5.0}[n] * rng.randf_range(0.8, 1.25)
		if south:
			tall *= 0.62
		var g := rng.randf_range(0.62, 0.86) * (0.62 if n == "fir2" else 1.0)
		prop(n, Vector3(x, _rise(x, z) - 0.15, z), tall, rng.randf_range(0, 360), Color(g, g * 1.02, g * 0.98), 0.0)


func _temple() -> void:
	prop("temple", Vector3(25.4, 0, -6.3), 4.6, 0.0, Color(0.72, 0.74, 0.78))
	_lamp(ground.to_global(Vector3(25.0, 1.3, -4.2)), Color(1.0, 0.64, 0.34), 2.6, 5.4)
	prop("sign", Vector3(-20.6, 0.0, -1.2), 1.5, 0.0, Color(0.8, 0.8, 0.8), 0.2)
	prop("bones", Vector3(-3.4, 0.0, 3.0), 0.55, 40.0, Color(0.85, 0.85, 0.82), 0.4)


func _low() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 8
	var xs: Array[Transform3D] = []
	for i in 8000:
		var x := rng.randf_range(-29.0, 30.0)
		var z := rng.randf_range(-9.0, 8.0)
		var d := _off(x, z)
		if d < -0.3 and rng.randf() < 0.955 or d > 4.0 and rng.randf() < 0.6 or d > 7.0:
			continue
		tuft(xs, Vector3(x, _rise(x, z), z), rng, 0.10, 1.25)
	grass(xs)
	for i in 150:
		var x := rng.randf_range(-29.0, 30.0)
		var z := rng.randf_range(-8.0, 8.0)
		var d := _off(x, z)
		if d < 0.25 or d > 4.5 or (absf(x - 25.0) < 3.0 and z < -2.0):
			continue
		var r := rng.randf()
		if r < 0.55:
			prop("fern", Vector3(x, _rise(x, z) - 0.04, z), rng.randf_range(0.5, 0.95), rng.randf_range(0, 360), Color(0.66, 0.62, 0.52))
		elif r < 0.82:
			prop("boulder", Vector3(x, _rise(x, z) - 0.15, z), rng.randf_range(0.6, 1.3), rng.randf_range(0, 360), Color(0.92, 0.88, 0.78))
		else:
			prop("log", Vector3(x, _rise(x, z) - 0.05, z), rng.randf_range(0.45, 0.7), rng.randf_range(0, 360), Color(0.70, 0.66, 0.60))
	motes(Vector3(0, 1.1, 0), Color(1.1, 2.1, 0.5), 110, 7.0, 0.034, Vector2(0.05, 0.22), 0.0, 0.0, Vector3(27, 0.9, 5.5))
