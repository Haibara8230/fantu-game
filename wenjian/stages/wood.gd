extends Stage
## 松林: a path along the mountainside at night. Uphill lies away from the camera, downhill falls into mist.

## x, z, half width of the way at each point
const WAY := [Vector3(-25, 0.6, 1.9), Vector3(-17.5, 1.8, 2.0), Vector3(-9.0, -0.4, 4.6), Vector3(-2.2, 1.4, 2.2), Vector3(5.0, -0.8, 4.8), Vector3(11.0, 1.0, 2.4), Vector3(18.5, -1.2, 5.2), Vector3(25.5, -2.6, 2.6)]
const PACKS := [
	{"flag": "wood_a", "hp": 1.0, "atk": 1.0, "x": -11.5, "say": "灌木后面，两点绿光。", "foes": ["wolf", "wolf"], "at": [Vector2(-6.0, -4.6), Vector2(-5.2, 1.6)]},
	{"flag": "wood_b", "hp": 1.15, "atk": 1.15, "x": 2.6, "say": "前后都有。它们会绕后。", "foes": ["wolf", "wolf", "wolf"], "at": [Vector2(9.0, -3.8), Vector2(9.2, 1.4), Vector2(-1.5, 1.2)]},
	{"flag": "wood_c", "hp": 1.35, "atk": 1.3, "x": 15.8, "say": "狼王。它一直在这儿等。", "foes": ["alpha", "wolf", "wolf"], "at": [Vector2(22.5, -2.6), Vector2(20.0, -5.6), Vector2(21.0, 2.4)]},
]

## Red maples by the way: x, z, height, turn, model.
const MAPLES := [[-20.4, -3.2, 5.6, 40.0, "maple"], [-9.6, -6.6, 6.2, 200.0, "maple"], [-1.0, -2.6, 5.0, 100.0, "maple2"], [7.9, -6.4, 6.4, 310.0, "maple"], [14.4, -3.6, 5.4, 20.0, "maple2"], [21.0, -7.6, 6.4, 150.0, "maple"]]

var _on := {}
var _lanterns: Array = []


func _build() -> void:
	place = "松林"
	tread = "leaf"
	cam_dist = 18.5
	mossy = 0.8
	_light()
	_earth()
	_trees()
	_temple()
	_low()
	_brook()
	_leaves()
	mist(Vector3(0, 0, 0), Vector3(58, 0.8, 22), Color(0.45, 0.66, 0.90), 0.7)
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
		soon("wood", 1.8)


func _live(_delta: float) -> void:
	if trip:
		return
	if ordeal or fight.state != "roam" or quiet() or hero.dead or not fight.foes.is_empty():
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


## Where the brook runs at this z, and how high its bed lies: a fall up on the hill, then level across the way, then down.
func _bed(z: float) -> Vector2:
	var y := 0.0
	if z < -1.2:
		y = (-1.2 - z) * 0.07
		y += smoothstep(-5.0, -5.5, z) * 1.25 + smoothstep(-8.6, -9.2, z) * 1.1
	elif z > 3.4:
		y = -(z - 3.4) * 0.40
	return Vector2(11.5 + 0.75 * sin(z * 0.46 + 0.4), y)


func _rise(x: float, z: float) -> float:
	var q := _near_way(x, z)
	var d := Vector2(x - q.x, z - q.y).length() - q.z
	var h := 0.0
	if d > 0.0:
		var up := smoothstep(-0.5, 0.5, (q.y - z) / maxf(q.z, 1.0))
		var k := smoothstep(0.0, 1.6, d) * d
		h = lerpf(-0.62 * k, 0.42 * k, up) + 0.16 * smoothstep(0.0, 1.2, d) * (sin(x * 1.3 + z * 0.7) + sin(z * 1.9 - x * 0.6))
	var b := _bed(z)
	return lerpf(h, b.y - 0.50, smoothstep(1.75, 0.85, absf(x - b.x)))


func _look() -> Vector3:
	var l := ground.to_local(hero.position)
	return ground.to_global(Vector3(clampf(l.x, -19.5, 20.5), 0, l.z * 0.8 - 0.4))


func _light() -> void:
	_sky()
	env.background_color = Color(0.022, 0.036, 0.056)
	env.ambient_light_color = Color(0.34, 0.50, 0.72)
	env.ambient_light_energy = 0.40
	env.fog_light_color = Color(0.040, 0.075, 0.110)
	env.fog_density = 0.0030
	env.fog_height = -0.9
	env.fog_height_density = 0.22
	env.volumetric_fog_density = 0.020
	env.volumetric_fog_anisotropy = 0.62
	env.adjustment_contrast = 1.10
	env.adjustment_saturation = 1.16
	# the moon stands on the camera's side: the trees show their faces and throw their shadows uphill
	sun(Vector3(-8.0, 9.0, 4.2), Color(0.74, 0.88, 1.0), 2.3, true)
	sun(Vector3(5, 7, 9), Color(0.42, 0.62, 0.95), 0.40)
	sun(Vector3(-5, 6, 8), Color(0.92, 0.96, 1.0), 0.80, false, 2)


## Moss and grass on the slopes, wet needles where people walk, and what is left of an old paved road down the middle.
func _earth() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var nx := 190
	var nz := 105
	var s := 0.4
	for i in nx + 1:
		for k in nz + 1:
			var x := (i - nx / 2) * s
			var z := (k - 65) * s
			var d := _off(x, z)
			var b := absf(x - _bed(z).x)
			var trod := (1.0 - smoothstep(-1.6, 0.4, d)) * 0.40
			var laid := smoothstep(1.9, 0.5, _aside(x, z)) * (0.72 + 0.28 * sin(x * 0.7) * sin(x * 0.31 + 1.0)) * smoothstep(1.1, 1.6, b)
			st.set_color(Color(maxf(trod, 0.30 * smoothstep(1.7, 1.0, b)), clampf(smoothstep(1.5, 7.0, d) * 0.9, 0.0, 0.9), laid))
			st.add_vertex(Vector3(x, _rise(x, z), z))
	for i in nx:
		for k in nz:
			var a := i * (nz + 1) + k
			for q: int in [a, a + nz + 1, a + 1, a + 1, a + nz + 1, a + nz + 2]:
				st.add_index(q)
	st.generate_normals()
	var m := ShaderMaterial.new()
	m.shader = load("res://fx/snow.gdshader")
	for q: Array in [["noise", _tex("cloud.png")], ["pave", _tex("pave_c.jpg")], ["pave_n", _tex("pave_n.jpg")], ["snow", Color(0.105, 0.165, 0.085)],
			["wet", Vector3(0.40, 0.41, 0.40)], ["meadow", 1.0], ["mud", 1.0], ["track", 1.0], ["ids", _tex("pave_id.png")], ["own", 1.0], ["damp", 0.3], ["moss", 0.7]]:
		m.set_shader_parameter(q[0], q[1])
	grain(m)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = m
	ground.add_child(mi)


## Metres from the middle line of the way.
func _aside(x: float, z: float) -> float:
	var q := _near_way(x, z)
	return Vector2(x - q.x, z - q.y).length()


func _brook() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 110
	for i in n + 1:
		var z := -15.0 + i * 0.22
		var b := _bed(z)
		var fall := clampf((_bed(z - 0.2).y - _bed(z + 0.2).y) * 1.1, 0.0, 1.0)
		for k in 5:
			st.set_color(Color(maxf(fall, 0.34 * maxf(0.0, absf(k - 2.0) - 1.0)), 0, 0))
			st.set_normal(Vector3.UP)
			st.add_vertex(Vector3(b.x + (k - 2) * 0.75, b.y - 0.17, z))
	for i in n:
		for k in 4:
			var a := i * 5 + k
			for q: int in [a, a + 1, a + 5, a + 1, a + 6, a + 5]:
				st.add_index(q)
	var m := MeshInstance3D.new()
	m.mesh = st.commit()
	var s := ShaderMaterial.new()
	s.shader = load("res://fx/water.gdshader")
	for q: Array in [["noise", _tex("cloud.png")], ["deep", Color(0.018, 0.045, 0.055)], ["sky", Color(0.10, 0.17, 0.27)], ["glow", Color(0.60, 0.72, 0.90)], ["flow", Vector2(0.0, -0.10)], ["chop", 1.4], ["rill", 1.0]]:
		s.set_shader_parameter(q[0], q[1])
	m.material_override = s
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.layers = Mirror.WATER
	ground.add_child(m)
	Mirror.under(self, s, -0.17, 0.4).only_near = ground.to_global(Vector3(11.4, 0, 0))
	# three flat stones to cross by
	var a := stone(Color(0.66, 0.67, 0.66), 0.5)
	for q: Array in [[-0.95, 0.10, 0.62], [-0.05, -0.12, 0.74], [0.86, 0.08, 0.60]]:
		var o := _near_way(11.4 + q[0], 1.0)
		var b := block(Vector3(0.74, 0.44, 1.5 * q[2] + 0.3), Vector3(11.4 + q[0], -0.21, o.y + q[1]), a, null, 0.08)
		b.rotation.y = q[1] * 1.2
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i in 26:
		var z := rng.randf_range(-9.6, 6.0)
		if absf(z - 0.9) < 2.3:
			continue
		var side := -1.0 if i % 2 else 1.0
		var b := _bed(z)
		var x := b.x + side * rng.randf_range(1.05, 1.5)
		prop("boulder", Vector3(x, b.y - 0.35, z), rng.randf_range(0.5, 1.15), rng.randf_range(0, 360), Color(0.62, 0.68, 0.70))
	motes(Vector3(_bed(-5.0).x, 0.6, -4.9), Color(0.10, 0.14, 0.18), 26, 2.2, 0.9, Vector2(0.1, 0.5), 0.5)


## Leaves on the ground under the maples, and some on their way down.
func _leaves() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tips := [Vector2(0, 0.062), Vector2(0.016, 0.018), Vector2(0.056, 0.026), Vector2(0.024, -0.008), Vector2(0.034, -0.040), Vector2(0.0, -0.022), Vector2(-0.034, -0.040), Vector2(-0.024, -0.008), Vector2(-0.056, 0.026), Vector2(-0.016, 0.018)]
	for i in tips.size():
		for v: Vector2 in [Vector2.ZERO, tips[(i + 1) % tips.size()], tips[i]]:
			st.set_normal(Vector3.UP)
			st.add_vertex(Vector3(v.x, 0, v.y))
	var q := st.commit()
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.roughness = 0.85
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	q.surface_set_material(0, m)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = q
	var per := 230
	mm.instance_count = per * MAPLES.size()
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	for i in mm.instance_count:
		var t: Array = MAPLES[i / per]
		var x: float = t[0] + rng.randfn(0.6, 2.2)
		var z: float = t[1] + rng.randfn(1.4, 1.9)
		mm.set_instance_transform(i, Transform3D(Basis.from_euler(Vector3(rng.randf_range(-0.3, 0.3), rng.randf() * TAU, 0)), Vector3(x, _rise(x, z) + 0.03, z)))
		mm.set_instance_color(i, Color(0.20, 0.022, 0.014).lerp(Color(0.34, 0.085, 0.020), rng.randf() * rng.randf()))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ground.add_child(mi)
	var p := GPUParticles3D.new()
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(25, 0.8, 4.0)
	pm.direction = Vector3(0.4, -1, 0.15)
	pm.spread = 14.0
	pm.initial_velocity_min = 0.45
	pm.initial_velocity_max = 0.85
	pm.gravity = Vector3.ZERO
	pm.angle_max = 360.0
	pm.angular_velocity_min = -130.0
	pm.angular_velocity_max = 130.0
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 0.8
	pm.turbulence_noise_scale = 2.4
	pm.turbulence_influence_min = 0.04
	pm.turbulence_influence_max = 0.12
	p.process_material = pm
	p.amount = 90
	p.lifetime = 9.0
	p.preprocess = 9.0
	var pq := QuadMesh.new()
	pq.size = Vector2(0.12, 0.075)
	var pmat := StandardMaterial3D.new()
	pmat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	pmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	pmat.albedo_texture = _tex("dot.png")
	pmat.albedo_color = Color(0.42, 0.06, 0.03)
	pmat.roughness = 1.0
	pq.material = pmat
	p.draw_pass_1 = pq
	p.position = Vector3(0, 4.6, -1.0)
	p.visibility_aabb = AABB(Vector3(-28, -8, -8), Vector3(56, 12, 16))
	ground.add_child(p)


func _trees() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 31
	var stood: Array[Vector2] = []
	var tries := 0
	for q: Array in MAPLES:
		stood.append(Vector2(q[0], q[1]))
		prop(q[4], Vector3(q[0], _rise(q[0], q[1]) - 0.1, q[1]), q[2], q[3], Color(0.60, 0.46, 0.42), 0.0)
	while stood.size() < 92 and tries < 4000:
		tries += 1
		var x := rng.randf_range(-33.0, 33.0)
		var z := rng.randf_range(-19.0, 12.0)
		var q := _near_way(x, z)
		var d := _off(x, z)
		var south := z > q.y
		# nothing tall may stand between the camera and the way
		if d < 0.9 or absf(x - _bed(z).x) < 2.0 or (south and d < 6.8) or (absf(x - 25.0) < 3.6 and z < -2.0 and z > -10.0):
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
	# lanterns somebody still fills with oil, a god of the hill, and what grows on rotten wood
	for x: float in [-22.4, -13.2, -5.4, 2.6, 9.2, 16.6]:
		var w := _near_way(x, -9.0)
		var z := w.y - w.z - 0.35
		prop("slamp", Vector3(x, _rise(x, z), z), 1.25, 0.0, Color(0.80, 0.84, 0.88), 0.35)
		_lamp(ground.to_global(Vector3(x, _rise(x, z) + 0.95, z + 0.25)), Color(1.0, 0.60, 0.26), 1.7, 4.4, false)
	prop("hillgod", Vector3(-16.0, _rise(-16.0, -1.4), -1.4), 1.1, 10.0, Color(0.80, 0.84, 0.82), 0.4)
	for q: Array in [[-18.6, -2.4], [-7.4, -6.0], [4.4, -6.4], [13.6, -3.0], [19.4, -7.2], [-0.4, -2.0]]:
		prop("fungus", Vector3(q[0], _rise(q[0], q[1]) - 0.03, q[1]), 0.62, q[0] * 60.0, Color(1.0, 1.0, 1.0))
		_lamp(ground.to_global(Vector3(q[0], _rise(q[0], q[1]) + 0.45, q[1] + 0.35)), Color(0.25, 0.85, 1.0), 0.9, 2.8, false)
	var rng := RandomNumberGenerator.new()
	rng.seed = 8
	var xs: Array[Transform3D] = []
	for i in 8000:
		var x := rng.randf_range(-29.0, 30.0)
		var z := rng.randf_range(-9.0, 8.0)
		var d := _off(x, z)
		if d < -0.3 and rng.randf() < 0.955 or d > 4.0 and rng.randf() < 0.6 or d > 7.0 or absf(x - _bed(z).x) < 1.3:
			continue
		tuft(xs, Vector3(x, _rise(x, z), z), rng, 0.10, 1.25)
	grass(xs)
	for i in 150:
		var x := rng.randf_range(-29.0, 30.0)
		var z := rng.randf_range(-8.0, 8.0)
		var d := _off(x, z)
		if d < 0.25 or d > 4.5 or absf(x - _bed(z).x) < 1.9 or (absf(x - 25.0) < 3.0 and z < -2.0):
			continue
		var r := rng.randf()
		if r < 0.55:
			prop("fern", Vector3(x, _rise(x, z) - 0.04, z), rng.randf_range(0.5, 0.95), rng.randf_range(0, 360), Color(0.60, 0.66, 0.50))
		elif r < 0.82:
			prop("boulder", Vector3(x, _rise(x, z) - 0.15, z), rng.randf_range(0.6, 1.3), rng.randf_range(0, 360), Color(0.66, 0.70, 0.70))
		else:
			prop("log", Vector3(x, _rise(x, z) - 0.05, z), rng.randf_range(0.45, 0.7), rng.randf_range(0, 360), Color(0.70, 0.66, 0.60))
	motes(Vector3(0, 1.1, 0), Color(1.1, 2.1, 0.5), 110, 7.0, 0.034, Vector2(0.05, 0.22), 0.0, 0.0, Vector3(27, 0.9, 5.5))
