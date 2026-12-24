extends Snow
## 云栈: a way cut into the mountain's face, three ledges joined by planks, clouds below. Ash falls, still warm.

const N := -3.0             # foot of the cliff
const LEDGES := [Vector3(-14.5, 5.4, 2.7), Vector3(0.0, 5.2, 3.3), Vector3(14.5, 5.6, 3.1)]      # middle x, half length, southern edge
const PLANK := Vector2(-2.55, 0.95)      # the planks' northern and southern edge

var _wave := 0


func _build() -> void:
	faded = ["rock1", "rock2"]
	peace = true
	place = "云栈"
	cam_dist = 19.0
	gleam = 0.75
	_light()
	var m := lay(76, 26, Vector2(0, -4.0), "pave", 0.4)
	m.set_shader_parameter("damp", 0.0)
	m.set_shader_parameter("moss", 0.0)
	m.set_shader_parameter("dirt", 0.7)
	m.set_shader_parameter("snow", Color(0.20, 0.185, 0.180))
	m.set_shader_parameter("wet", Vector3(0.30, 0.285, 0.275))
	m.set_shader_parameter("cut", _tex("stone_c.jpg"))
	m.set_shader_parameter("cut_n", _tex("stone_n.jpg"))
	m.set_shader_parameter("own_cut", 1.0)
	m.set_shader_parameter("ember", 1.0)
	m.set_shader_parameter("rocky", 1.0)
	m.set_shader_parameter("crag", Color(0.40, 0.42, 0.46))
	_cliff()
	_planks()
	_things()
	_sea()
	prints()
	_burnt()
	falling(520, Vector3(0.30, 0, 0.10), Color(0.52, 0.50, 0.50), 0.8)
	_sparks()
	hero.position = at(-19.0, 1.2)


func at(x: float, z: float, y := 0.0) -> Vector3:
	return ground.to_global(Vector3(x, y, z))


## Southern edge of the ground at x; on the planks it is close.
func _south(x: float) -> float:
	for l: Vector3 in LEDGES:
		if absf(x - l.x) < l.y:
			var u := absf(x - l.x) / l.y
			return minf(l.z, l.z * sqrt(1.0 - pow(u, 6.0)) + 1.0 * u) + 0.22 * sin(x * 1.7)
	return PLANK.y


func _ledge(x: float) -> bool:
	return LEDGES.any(func(l: Vector3) -> bool: return absf(x - l.x) < l.y)


func swept(x: float, z: float) -> float:
	if not _ledge(x):
		return 1.0
	# worn slabs along the middle, ash blown up on both sides
	return clampf(1.02 - 0.42 * absf(z - 0.4 - 0.5 * sin(x * 0.45)) + 0.16 * sin(x * 0.7 + z) , 0.0, 0.92)


## Where fire shows through the rock: at the foot of the wall and along the broken edge, never where one walks.
func hot(x: float, z: float) -> float:
	return clampf(maxf(smoothstep(-1.2, -2.6, z), smoothstep(1.7, 2.9, z)), 0.0, 1.0)


func rise(x: float, z: float) -> float:
	var n := 0.5 * (sin(x * 0.8 + z * 1.1) + sin(x * 1.9 - z * 0.7))
	if z < N - 0.3:
		var u := N - 0.3 - z
		# the face leans back in broken steps, with ribs standing out of it
		var rib := 0.9 * sin(x * 0.55 + 0.8) + 0.55 * sin(x * 1.25 + 2.0) + 0.3 * sin(x * 2.9)
		u = maxf(0.0, u + rib * minf(1.0, u * 0.8) * 0.55)
		var up := u * 3.4
		return minf(up + 0.55 * sin(up * 1.9 + x * 0.35), 12.0 + u) + n * minf(u, 1.2) * 0.9
	var low := _south(x) + 0.25
	if not _ledge(x):
		low = N + 0.1
	if z > low:
		var u := z - low
		return -minf(u * 7.0, 12.0) - n * minf(u, 1.0) * 0.8
	return 0.0


func inside(p: Vector3) -> Vector3:
	var l := ground.to_local(p)
	l.x = clampf(l.x, -19.4, 19.4)
	var south := _south(l.x) - 0.35
	var north := N + 0.45
	if not _ledge(l.x):
		north = PLANK.x + 0.3
	elif l.z > PLANK.y - 0.3 or l.z < PLANK.x + 0.3:
		# the corner between ledge and planks: stay on the ledge
		for q: Vector3 in LEDGES:
			if absf(l.x - q.x) < q.y:
				var held := clampf(l.x, q.x - q.y + 0.35, q.x + q.y - 0.35)
				if held != l.x and absf(l.x) < 19.0:
					l.z = move_toward(l.z, 0.5 * (PLANK.x + PLANK.y), 0.035)        # slides along the edge to the planks
				l.x = held
	l.z = clampf(l.z, north, south)
	return ground.to_global(l)


func _look() -> Vector3:
	var l := ground.to_local(hero.position)
	return at(clampf(l.x + 0.8, -16.0, 16.0), clampf(l.z * 0.4 + 1.1, 0.2, 2.3))


func _light() -> void:
	_sky()
	env.background_color = Color(0.030, 0.040, 0.060)
	env.ambient_light_color = Color(0.44, 0.52, 0.66)
	env.ambient_light_energy = 0.55
	env.fog_light_color = Color(0.070, 0.085, 0.120)
	env.fog_density = 0.004
	env.volumetric_fog_density = 0.008
	env.tonemap_exposure = 1.05
	sun(Vector3(-6.0, 8.0, 4.5), Color(0.72, 0.80, 0.96), 1.7, true)
	sun(Vector3(7, 4, 6), Color(1.0, 0.46, 0.20), 0.55)
	sun(Vector3(-3, 6, 8), Color(0.92, 0.95, 1.0), 0.70, false, 2)


func _wood(v := 1.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = _tex("plank_c.jpg")
	m.albedo_color = Color(v, v, v)
	m.roughness = 0.82
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE * 0.5
	return m


func _cliff() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	# broken faces of rock before the sheer wall, so that it is no curtain
	var x := -27.0
	while x < 27.0:
		var t := rng.randf_range(3.6, 6.4)
		var g := rng.randf_range(0.70, 0.95)
		if absf(x - 17.2) < 3.4 or absf(x + 15.6) < 2.0:        # the door and the names stay clear
			x += 0.8
			continue
		prop(["rock1", "rock2"][rng.randi() % 2], Vector3(x, rng.randf_range(-1.6, -0.6), N - rng.randf_range(0.9, 1.5)), t * 0.8, rng.randf_range(0, 360), Color(g, g * 1.03, g * 1.08))
		if rng.randf() < 0.7:
			prop(["rock1", "rock2"][rng.randi() % 2], Vector3(x + 1.0, rng.randf_range(1.6, 3.4), N - rng.randf_range(1.9, 2.6)), t * 1.1, rng.randf_range(0, 360), Color(g, g * 1.03, g * 1.08) * 0.85)
		x += t * rng.randf_range(0.42, 0.58)
	for l: Vector3 in LEDGES:
		for i in 9:
			var u := -1.0 + 2.0 * i / 8.0
			var px := l.x + u * l.y
			var g2 := rng.randf_range(0.60, 0.80)
			prop(["rock1", "rock2"][i % 2], Vector3(px, rng.randf_range(-7.0, -6.2), _south(l.x + u * (l.y - 0.1)) + rng.randf_range(0.1, 0.7)), rng.randf_range(4.4, 5.3), rng.randf_range(0, 360), Color(g2, g2 * 1.03, g2 * 1.08))
	for i in 5:
		var px := -17.0 + i * 8.2 + rng.randf_range(-1.5, 1.5)
		prop("pine", Vector3(px, rng.randf_range(2.6, 5.2), N - 2.1), rng.randf_range(1.8, 3.2), rng.randf_range(0, 360), Color(0.42, 0.44, 0.42))


func _planks() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	var mats := [_wood(0.62), _wood(0.78), _wood(0.50)]
	for g: Vector2 in [Vector2(-9.3, -5.0), Vector2(5.0, 9.1)]:
		var x := g.x
		while x < g.y:
			var w := rng.randf_range(0.24, 0.34)
			var out := rng.randf_range(-0.10, 0.12)
			var b := block(Vector3(w - 0.025, 0.07, PLANK.y - PLANK.x + 0.5), Vector3(x + w * 0.5, -0.04 + rng.randf_range(-0.012, 0.012), (PLANK.x + PLANK.y) * 0.5 + out), mats[rng.randi() % 3], null, 0.012)
			b.rotation_degrees.y = rng.randf_range(-1.6, 1.6)
			x += w
		# beams let into the rock, a post on each, iron between the posts
		var posts: Array[Vector3] = []
		var n := 4
		for i in n:
			var px := lerpf(g.x + 0.3, g.y - 0.3, i / float(n - 1))
			block(Vector3(0.20, 0.22, 4.4), Vector3(px, -0.20, PLANK.y - 1.95), mats[2], null, 0.02)
			var strut := block(Vector3(0.16, 0.16, 3.0), Vector3(px, -1.25, PLANK.y - 1.05), mats[2], null, 0.02)
			strut.rotation_degrees.x = -48
			block(Vector3(0.15, 1.05, 0.15), Vector3(px, 0.48, PLANK.y + 0.14), mats[0], null, 0.03)
			posts.append(at(px, PLANK.y + 0.14, 0.86))
		for i in n - 1:
			_chain(posts[i], posts[i + 1])


func _things() -> void:
	var w := Color(0.66, 0.68, 0.72)
	# the names of the old masters, cut into a smoothed face
	prop("stele", Vector3(-15.6, 0, N - 0.1), 2.9, 0.0, w, 0.7, null, Vector3.ZERO, 0.6)
	for q: Array in [[-18.2, N + 0.5], [-10.4, N + 0.5], [-3.6, N + 0.5], [0.9, N + 0.5], [11.0, N + 0.5]]:
		lantern(Vector3(q[0], 0, q[1]), 1.3, 1.35)
	# the door of the hall, in the rock at the far end
	var d := pale(0.42)
	for s: float in [-1.0, 1.0]:
		block(Vector3(0.62, 3.3, 0.7), Vector3(17.2 + s * 1.35, 1.6, N - 0.1), d, null, 0.06)
	block(Vector3(3.9, 0.55, 0.9), Vector3(17.2, 3.45, N - 0.1), d, null, 0.07)
	block(Vector3(3.4, 0.30, 0.7), Vector3(17.2, 3.9, N - 0.15), d, null, 0.07)
	block(Vector3(3.0, 0.16, 0.9), Vector3(17.2, 0.06, N + 0.2), d, null, 0.04)
	for s: float in [-1.0, 1.0]:
		var leaf := block(Vector3(0.98, 2.9, 0.16), Vector3(17.2 + s * 0.60, 1.5, N - 0.25), stone(Color(0.34, 0.33, 0.34), 0.7), null, 0.03)
		leaf.rotation_degrees.y = s * -16.0
	var glow := QuadMesh.new()
	glow.size = Vector2(0.42, 2.8)
	glow.material = Fx.glow_mat(Color(2.4, 1.05, 0.30))
	var gm := MeshInstance3D.new()
	gm.mesh = glow
	gm.position = Vector3(17.2, 1.48, N - 0.42)
	ground.add_child(gm)
	_lamp(at(17.2, N + 0.9, 1.4), Color(1.0, 0.56, 0.22), 2.6, 4.6, false)
	if ResourceLoader.exists("res://art/props/banner.glb"):
		for q: Array in [[14.6, 10.0], [19.4, -14.0]]:
			prop("banner", Vector3(q[0], 0, N + 0.35), 3.4, q[1], w, 0.3)
	for q: Array in [[-12.2, 1.9, 0.9], [2.9, 2.5, 0.7], [-0.8, -2.9, 0.7], [18.4, 2.0, 1.0], [12.2, 2.3, 0.7]]:
		prop("rock1", Vector3(q[0], -0.2, q[1]), q[2], q[0] * 40.0, Color(0.52, 0.54, 0.58), q[2] * 0.5)
	for q: Array in [[-1.6, 2.9], [1.8, -1.6], [13.2, 2.4], [15.9, 0.4], [16.3, 3.4]]:
		prop("sword1" if q[0] > 0 else "sword2", Vector3(q[0], -0.28, q[1]), 1.35, q[0] * 90.0, Color(0.7, 0.68, 0.68), 0.0, null, Vector3(12, 0, -9))


func _sea() -> void:
	var p := PlaneMesh.new()
	p.size = Vector2(260, 260)
	var m := MeshInstance3D.new()
	m.mesh = p
	var s := ShaderMaterial.new()
	s.shader = load("res://clouds.gdshader")
	s.set_shader_parameter("noise", _tex("cloud.png"))
	s.set_shader_parameter("lit", Color(0.36, 0.37, 0.42))
	s.set_shader_parameter("open", 1.0)
	s.render_priority = -9
	m.material_override = s
	m.position.y = -2.3
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	for q: Array in [[-24, 15, 9.0], [-8, 19, 7.5], [9, 17, 8.4], [25, 14, 10.0], [17, 24, 9.0]]:
		prop("crag" if ResourceLoader.exists("res://art/props/crag.glb") else "rock1", Vector3(q[0], -12.5, q[1]), q[2], q[0] * 31.0, Color(0.46, 0.50, 0.56))
	# something breathes light far below
	for x: float in [-13.0, -7.2, 0.5, 7.0, 15.0]:
		_lamp(at(x, 4.6 if _ledge(x) else 0.8, -2.6), Color(1.0, 0.34, 0.09), 5.0, 6.5, false)


## What the fire left: trees like charcoal, iron and paper along the edge, the bones of those who held the road.
func _burnt() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 8
	for q: Array in [[-12.0, N + 0.35, 3.6, 30.0], [-19.0, 2.2, 2.6, 160.0], [3.9, N + 0.3, 4.0, 200.0], [9.9, N + 0.2, 2.8, 75.0], [19.2, 1.9, 3.0, 20.0]]:
		prop("dead", Vector3(q[0], -0.1, q[1]), q[2], q[3], Color(0.20, 0.17, 0.16), 0.22)
	prop("bones", Vector3(-11.0, -0.04, 1.9), 0.42, 40.0, Color(0.62, 0.58, 0.52))
	prop("bones", Vector3(11.0, -0.04, -1.9), 0.38, 210.0, Color(0.55, 0.50, 0.46))
	# posts and chains at the edge, paper on the chains
	var iron := stone(Color(0.26, 0.25, 0.26), 0.8)
	var slips: Array[Transform3D] = []
	for l: Vector3 in LEDGES:
		var tops: Array[Vector3] = []
		for i in 5:
			var u := lerpf(-0.80, 0.80, i / 4.0)
			var x := l.x + u * l.y
			var z := _south(x) - 0.02
			var p := block(Vector3(0.19, 1.0, 0.19), Vector3(x, 0.42, z), iron, null, 0.04)
			p.rotation_degrees = Vector3(rng.randf_range(-5, 7), rng.randf_range(0, 40), rng.randf_range(-6, 6))
			tops.append(at(x, z, 0.80))
		for i in 4:
			if rng.randf() < 0.22:
				continue                    # torn away
			_chain(tops[i], tops[i + 1])
			for k in rng.randi_range(2, 4):
				var v := rng.randf_range(0.16, 0.84)
				var o := tops[i].lerp(tops[i + 1], v) - Vector3(0, 0.55 * 4.0 * v * (1.0 - v) + 0.02, 0)
				slips.append(Transform3D(Basis(Vector3.UP, rng.randf_range(-0.5, 0.5)), ground.to_local(o)))
	_papers(slips)


func _papers(at_: Array[Transform3D]) -> void:
	var q := QuadMesh.new()
	q.size = Vector2(0.105, 0.30)
	q.center_offset = Vector3(0, -0.15, 0)
	var m := ShaderMaterial.new()
	m.shader = load("res://fx/slip.gdshader")
	q.material = m
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = q
	mm.instance_count = at_.size()
	for i in at_.size():
		mm.set_instance_transform(i, at_[i])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ground.add_child(mi)


## A few of the flakes are still burning.
func _sparks() -> void:
	motes(Vector3(0, 1.6, 0.8), Color(1.0, 0.36, 0.08), 90, 6.0, 0.035, Vector2(0.05, 0.4), 0.0, 0.0, Vector3(19.0, 1.8, 3.2))


func _opened(_layer: CanvasLayer) -> void:
	person("pei", at(-16.6, 0.0), 1.58, 60.0)
	person("lu", at(3.2, N + 1.2), 1.84, -10.0)
	spot("stele", at(-15.6, N + 1.0), 1.3)
	spot("cloud", at(-13.4, 1.9), 1.2)
	spot("up", at(17.2, N + 1.1), 1.2, "命灯殿")
	fight.cleared.connect(_beaten)


func _live(_delta: float) -> void:
	if trip or ordeal or Me.course != "tale" or fight.state != "roam" or quiet() or not fight.foes.is_empty():
		return
	var x := ground.to_local(hero.position).x
	if x > -4.2 and not Me.d.flags.has("c3_cliff_b"):
		_rise_up(1, ["cinder", "cinder", "cinder"], [at(0.6, 2.2), at(1.9, 0.2), at(-0.6, -1.4)], "灰里站起来几个人。他们穿着外门的旧衣裳。")
	elif x > 4.6 and not Me.d.flags.has("c3_crows") and not Me.d.flags.has("c3_cliff_c"):
		_wave = 3
		peace = false
		fight.stage({"hp": 2.6, "atk": 1.7, "extra": 0, "story": true, "road": true, "waves": [
			["灰里有翅膀响。山顶的火，养了一群乌鸦。", [], {"say": "", "kinds": ["huoya"], "many": 30, "most": 12, "lords": []}]]})
	elif x > 10.4 and not Me.d.flags.has("c3_cliff_c"):
		_rise_up(2, ["cinder", "cinder", "cinder", "golem"], [at(12.6, 1.9), at(16.8, 1.9), at(13.6, -1.6), at(16.4, 0.2)], "守殿的石头，还有守殿的人。")


func _rise_up(n: int, who: Array, where: Array, line: String) -> void:
	_wave = n
	peace = false
	fight.ambush(who, where, 1.0 if n == 1 else 1.3, 1.0 if n == 1 else 1.2)
	fight.hud.say(line)


func _beaten() -> void:
	Me.d.flags[["", "c3_cliff_b", "c3_cliff_c", "c3_crows"][_wave]] = true
	Me.write()
	peace = true
	fight.snd.music("calm", -14.0)
	fight.snd.play("bell", -10.0, 0.7)
	fight.hud.title(["", "灰　散", "殿门开了", "鸦　散"][_wave])


func _begin() -> void:
	Me.use("tale")
	Me.d.place = "cliff"
	Me.write()
	fight.state = "roam"
	fight.snd.music("calm", -14.0)
	fight.hud.title(place)
	if Me.d.flags.has("c3_cliff_b"):
		hero.position = at(-3.6, 0.4) if not Me.d.flags.has("c3_cliff_c") else at(12.0, 0.6)
	if not Me.d.flags.has("ch3_begun"):
		soon("ashfall", 1.9)


func _retry() -> void:
	go("cliff", {"tale": true})
