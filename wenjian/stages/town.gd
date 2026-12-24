extends Stage
## 青石镇 at dusk: one street along the river, houses on its north side, the smith at the west end, the gate at the east.
## Along the street is x, across it is z; the river lies on the camera's side.

const WEST := -17.0
const EAST := 17.5
const QUAY := 3.1           # where the paving ends and the river begins
const WATER := -1.05

var _beat := 1.0
var _strike := 0
var _feast := false          # the nights of 中元, chapter four


func _build() -> void:
	peace = true
	place = "青石镇"
	_feast = int(Me.d.chapter) >= 4 and Me.course == "tale" and not trip
	cam_dist = 19.0
	ground.rotation_degrees.y = 16
	_light()
	_street()
	_river()
	_houses()
	_goods()
	_green()
	hero.position = at(-6.0, 1.2)
	if Me.next.get("from", "") == "wood":
		hero.position = at(14.6, 0.4)
	if _feast:
		_mourning()
		if _said("c4_father"):
			hero.position = at(14.2, 0.4) if not _said("c4_blade") else at(-9.4, 0.6)


func at(x: float, z: float, y := 0.0) -> Vector3:
	return ground.to_global(Vector3(x, y, z))


func _opened(_layer: CanvasLayer) -> void:
	fight.snd.under("river", -22.0)
	fight.snd.under("night", -30.0)
	_folk()


func _begin() -> void:
	Me.use("tale")
	Me.d.place = "town"
	Me.write()
	fight.state = "roam"
	fight.snd.music("calm", -13.0)
	fight.hud.title(place)
	if _feast:
		fight.hud.title("七月十五" if _said("c4_blade") else "七月十四　青石镇")
		if not _said("c4_begun") or _said("c4_father") and not _said("c4_blade") or _said("c4_blade") and not _said("c4_night"):
			soon("arrive", 1.9)
		return
	if not Me.d.flags.has("arrived"):
		soon("arrive", 1.9)


func inside(p: Vector3) -> Vector3:
	var l := ground.to_local(p)
	l.x = clampf(l.x, WEST + 1.2, EAST - 0.6)
	l.z = clampf(l.z, -2.7, QUAY - 0.55)
	return ground.to_global(l)


## The smith at work, louder the nearer one stands.
func _live(delta: float) -> void:
	_walk_line(delta)
	if _feast:
		return
	_beat -= delta
	if _beat < 0.0 and not talk.busy():
		_strike = (_strike + 1) % 5
		_beat = 0.62 if _strike < 4 else 3.4
		var far := hero.position.distance_to(at(-12.8, -3.6))
		if far < 15.0:
			fight.snd.play("anvil", -13.0 - far * 1.5, 0.98 if _strike else 1.05)
		Fx.burst(self, at(-12.9, -3.9, 0.8), Color(3.0, 1.2, 0.3), 12, 2.6, 0.45, 0.03, Vector3.UP, 60)


func _look() -> Vector3:
	var l := ground.to_local(hero.position)
	l.x = clampf(l.x, WEST + 6.0, EAST - 6.0)
	return ground.to_global(Vector3(l.x, 0, l.z * 0.5 - 0.9))


func _said(flag: String) -> bool:
	return Me.d.flags.has(flag)


## The seventh month, long after dark: a high cold moon, and every other light is a candle in paper.
func _moonlit() -> void:
	env.background_color = Color(0.022, 0.032, 0.055)
	env.ambient_light_color = Color(0.40, 0.50, 0.78)
	env.ambient_light_energy = 0.50
	env.fog_light_color = Color(0.050, 0.066, 0.105)
	env.fog_density = 0.0035
	env.fog_height = -3.0
	env.fog_height_density = 0.0
	env.volumetric_fog_density = 0.007
	env.ssr_enabled = true
	env.ssr_max_steps = 48
	env.ssr_fade_in = 0.1
	env.ssr_fade_out = 3.0
	sun(Vector3(-7.0, 8.0, 3.4), Color(0.62, 0.76, 1.0), 1.05, true)
	sun(Vector3(5, 9, 5), Color(0.50, 0.62, 1.0), 0.32)
	sun(Vector3(-4, 6, 8), Color(1.0, 0.92, 0.86), 0.70, false, 2)


## Lamps on the river, paper horses at the doors, white lanterns over the street.
func _mourning() -> void:
	var clear := func(x: float, z: float) -> bool: return not (absf(x - 8.6) < 3.2 and z > -3.0)
	RiverLamps.lay(ground, Vector3(0, WATER + 0.02, QUAY + 8.6), Vector2(50, 15.5), 260 if _said("c4_father") else 120, 5, clear)
	var hang := PaperLamps.new()
	ground.add_child(hang)
	var pole := StandardMaterial3D.new()
	pole.albedo_color = Color(0.10, 0.08, 0.07)
	var last := Vector3.ZERO
	for i in 7:
		var p := Vector3(-16.0 + i * 5.3, 3.5, -3.1 if i % 2 == 0 else QUAY - 0.35)
		block(Vector3(0.10, 3.6, 0.10), Vector3(p.x, 1.75, p.z), pole, null, 0.02)
		if i > 0:
			hang.string(last, p, 7, 0.7)
		last = p
	hang.done()
	for x: float in [-8.0, 2.4, 13.0]:
		hang.lights.append(_lamp(at(x, 0.0, 2.8), Color(1.0, 0.80, 0.56), 1.7, 6.0, false))
	for q: Array in [["phorse", -3.0, -2.9, 1.7, 30.0], ["phorse", 9.0, -3.0, 1.7, -30.0], ["phouse", -8.6, -3.0, 1.9, 0.0], ["phouse", 14.9, -2.9, 2.0, 0.0]]:
		var p := prop(q[0], Vector3(q[1], 0, q[2]), q[3], q[4], Color(0.92, 0.90, 0.88), 0.5)
		if p:
			var m := (p.get_child(0) as MeshInstance3D).get_surface_override_material(0) as StandardMaterial3D
			m.metallic = 0.0
			m.metallic_texture = null
	Money.strew(ground, Vector3(0, 0, 0.4), Vector2(16, 2.4), 420, 9, func(x: float, z: float) -> bool: return z > -2.6 and z < QUAY - 0.4)
	Money.fall(ground, Vector3(0, 0, 0), Vector2(16, 4.0), 46)
	for q: Array in [[-6.4, 1.9], [3.0, 2.0], [12.2, -1.9]]:
		_pyre(Vector3(q[0], 0, q[1]))


## An iron bowl in which paper money burns.
func _pyre(p: Vector3) -> void:
	var c := CylinderMesh.new()
	c.top_radius = 0.34
	c.bottom_radius = 0.22
	c.height = 0.24
	c.radial_segments = 20
	var iron := StandardMaterial3D.new()
	iron.albedo_color = Color(0.055, 0.05, 0.05)
	iron.roughness = 0.7
	c.material = iron
	var m := MeshInstance3D.new()
	m.mesh = c
	m.position = p + Vector3(0, 0.12, 0)
	ground.add_child(m)
	var coal := CylinderMesh.new()
	coal.top_radius = 0.29
	coal.bottom_radius = 0.29
	coal.height = 0.02
	var hot := StandardMaterial3D.new()
	hot.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	hot.albedo_color = Color(1.9, 0.62, 0.14)
	coal.material = hot
	var k := MeshInstance3D.new()
	k.mesh = coal
	k.position = p + Vector3(0, 0.235, 0)
	k.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ground.add_child(k)
	motes(p + Vector3(0, 0.36, 0), Color(1.4, 0.50, 0.12), 26, 0.7, 0.34, Vector2(0.5, 1.1), 0.14)
	motes(p + Vector3(0, 0.5, 0), Color(1.6, 0.62, 0.18), 18, 2.6, 0.045, Vector2(0.5, 1.3), 0.2)
	_lamp(ground.to_global(p + Vector3(0, 0.6, 0)), Color(1.0, 0.48, 0.16), 1.9, 3.8, false)
	var w := ground.to_global(p)
	solids.append(Vector3(w.x, w.z, 0.4))


func _light() -> void:
	_sky()
	if _feast:
		_moonlit()
		return
	env.background_color = Color(0.060, 0.062, 0.092)
	env.ambient_light_color = Color(0.44, 0.55, 0.72)
	env.ambient_light_energy = 0.68
	env.fog_light_color = Color(0.115, 0.105, 0.140)
	env.fog_density = 0.0035
	env.fog_height = -3.0
	env.fog_height_density = 0.0
	env.volumetric_fog_density = 0.008
	env.volumetric_fog_albedo = Color(0.86, 0.88, 0.95)
	env.ssr_enabled = true
	env.ssr_max_steps = 48
	env.ssr_fade_in = 0.1
	env.ssr_fade_out = 3.0
	# the sun is almost down behind the west roofs
	sun(Vector3(-10.0, 4.6, 3.4), Color(1.0, 0.76, 0.54), 1.75, true)
	sun(Vector3(5, 9, 5), Color(0.56, 0.70, 1.0), 0.75)
	sun(Vector3(-4, 6, 8), Color(1.0, 0.92, 0.86), 0.65, false, 2)


func _street() -> void:
	var m := ShaderMaterial.new()
	m.shader = load("res://fx/pave.gdshader")
	for q: Array in [["noise", "cloud.png"], ["pave", "pave_c.jpg"], ["pave_n", "pave_n.jpg"], ["orm", "pave_orm.jpg"], ["ids", "pave_id.png"]]:
		m.set_shader_parameter(q[0], _tex(q[1]))
	m.set_shader_parameter("own", 1.0)
	m.set_shader_parameter("tint", Vector3(0.60, 0.66, 0.64))
	m.set_shader_parameter("damp", 0.55)
	m.set_shader_parameter("moss", 0.35)
	var pm := PlaneMesh.new()
	pm.size = Vector2(60, 24)
	var f := MeshInstance3D.new()
	f.mesh = pm
	f.material_override = m
	f.position = Vector3(0, 0, QUAY - 12.0)
	ground.add_child(f)
	# the quay: coping stones, rough courses below, steps to the water
	var a := stone(Color(0.66, 0.67, 0.68))
	var dark := stone(Color(0.40, 0.42, 0.44), 0.3)
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	var x := -30.0
	while x < 30.0:
		var w := rng.randf_range(0.9, 1.7)
		block(Vector3(w - 0.015, 0.26, 0.56), Vector3(x + w / 2, -0.095 + rng.randf_range(-0.012, 0.012), QUAY - 0.02 + rng.randf_range(-0.02, 0.02)), a, null, 0.035)
		x += w
	for c in 3:
		x = -30.0
		while x < 30.0:
			var w := rng.randf_range(0.6, 1.3)
			block(Vector3(w - 0.02, 0.44, 0.4), Vector3(x + w / 2, -0.45 - c * 0.46, QUAY + 0.02 + rng.randf_range(-0.05, 0.03)), dark, null, 0.05)
			x += w
	for k in 6:
		block(Vector3(1.9, 0.18, 0.42), Vector3(-1.0, -0.14 - k * 0.18, QUAY + 0.42 + k * 0.30), a, null, 0.03)


func _river() -> void:
	var pm := PlaneMesh.new()
	pm.size = Vector2(120, 60)
	var m := MeshInstance3D.new()
	m.mesh = pm
	var s := ShaderMaterial.new()
	s.shader = load("res://fx/water.gdshader")
	s.set_shader_parameter("noise", _tex("cloud.png"))
	if _feast:
		s.set_shader_parameter("deep", Color(0.022, 0.055, 0.080))
		s.set_shader_parameter("sky", Color(0.075, 0.110, 0.195))
		s.set_shader_parameter("glow", Color(0.55, 0.62, 0.80))
	m.material_override = s
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.position = Vector3(0, WATER, QUAY + 30.0)
	m.layers = Mirror.WATER
	ground.add_child(m)
	Mirror.under(self, s, m.global_position.y)


## name, x, z, height, turn (0 looks to the river)
func _houses() -> void:
	var w := Color(0.80, 0.80, 0.82)
	for h: Array in [
		["smithy", -13.6, -5.4, 4.3, 270.0], ["house3", -7.6, -6.4, 4.4, 0.0], ["inn", 0.4, -7.6, 8.6, 90.0],
		["house2", 7.8, -6.4, 6.4, 270.0], ["house3", 13.6, -6.6, 4.6, 0.0],
		["house2", -10.8, -12.8, 6.8, 278.0], ["house3", -5.2, -14.4, 5.2, -6.0], ["house2", 5.6, -15.0, 7.4, 275.0], ["house3", 11.6, -13.2, 5.6, 0.0], ["house2", 18.6, -12.4, 6.8, 262.0], ["house3", -17.8, -11.6, 5.2, 10.0]]:
		prop(h[0], Vector3(h[1], 0, h[2]), h[3], h[4], w)
		_awake(h)
	_inn_front(Vector3(0.4, 0.0, -7.6 + 2.36))
	prop("gate", Vector3(EAST - 0.2, 0, -0.2), 5.4, 90.0, Color(0.72, 0.74, 0.78))
	prop("bridge", Vector3(8.6, WATER - 0.5, QUAY + 5.4), 3.6, 90.0, Color(0.72, 0.74, 0.76))


## The front of the inn: its door stands open, the hall lies behind it, and paper windows glow on both sides.
func _inn_front(p: Vector3) -> void:
	var wood := StandardMaterial3D.new()
	wood.albedo_texture = _tex("plank_c.jpg")
	wood.albedo_color = Color(0.46, 0.20, 0.13)
	wood.roughness = 0.62
	wood.uv1_triplanar = true
	wood.uv1_scale = Vector3.ONE * 0.8
	var dark := _feast
	var hall := ShaderMaterial.new()
	hall.shader = load("res://fx/room.gdshader")
	hall.set_shader_parameter("room", _tex("inn_hall.jpg"))
	hall.set_shader_parameter("power", 1.0 if dark else 1.5)
	var q := QuadMesh.new()
	q.size = Vector2(1.84, 1.98)
	_front(q, hall, p + Vector3(0, 1.36, 0.08))
	# frame, lintel, threshold
	for s: float in [-1.0, 1.0]:
		block(Vector3(0.13, 2.10, 0.26), p + Vector3(s * 0.96, 1.40, 0.14), wood)
	block(Vector3(2.16, 0.14, 0.30), p + Vector3(0, 2.42, 0.15), wood)
	block(Vector3(2.06, 0.13, 0.28), p + Vector3(0, 0.40, 0.14), wood)
	# the leaves, folded back against the wall
	var leaf := StandardMaterial3D.new()
	leaf.albedo_texture = _tex("inn_door.jpg")
	leaf.albedo_color = Color(0.80, 0.70, 0.66)
	leaf.roughness = 0.6
	leaf.emission_enabled = true
	leaf.emission_texture = _tex("inn_door.jpg")
	leaf.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	leaf.emission = Color(1.0, 0.62, 0.28)
	leaf.emission_energy_multiplier = 0.35
	leaf.cull_mode = BaseMaterial3D.CULL_DISABLED
	for s: float in [-1.0, 1.0]:
		var d := QuadMesh.new()
		d.size = Vector2(0.80, 1.92)
		var m := _front(d, leaf, p + Vector3(s * (0.92 + 0.40 * sin(0.45)), 1.42, 0.22 + 0.40 * cos(0.45)))
		m.rotation.y = -s * (PI * 0.5 - 0.45)
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		var rim := block(Vector3(0.84, 1.98, 0.05), Vector3(0, 0, -0.032), wood, m, 0.01)
		rim.layers = m.layers
	# windows
	var paper := _paper(0.8 if dark else 1.25)
	for s: float in [-1.0, 1.0]:
		var w := QuadMesh.new()
		w.size = Vector2(1.44, 1.30)
		_front(w, paper, p + Vector3(s * 2.10, 1.76, 0.09))
		for e: float in [-1.0, 1.0]:
			block(Vector3(1.60, 0.09, 0.16), p + Vector3(s * 2.10, 1.76 + e * 0.68, 0.10), wood, null, 0.015)
			block(Vector3(0.09, 1.36, 0.16), p + Vector3(s * 2.10 + e * 0.75, 1.76, 0.10), wood, null, 0.015)
	# upstairs
	for q_: Array in [[-1.83, 0.86], [0.0, 2.04], [1.83, 0.86]]:
		var w := QuadMesh.new()
		w.size = Vector2(q_[1], 0.74)
		_front(w, paper, p + Vector3(q_[0], 4.92, -0.62))
	# its name
	var board := block(Vector3(1.50, 0.46, 0.08), p + Vector3(0, 2.82, 0.52), wood, null, 0.02)
	board.rotation_degrees.x = 14
	var l := Label3D.new()
	l.text = "望河楼"
	l.font = load("res://ui/MaShanZheng.ttf")
	l.font_size = 150
	l.pixel_size = 0.0030
	l.modulate = Color(0.92, 0.72, 0.34)
	l.outline_size = 0
	l.shaded = true
	l.position = Vector3(0, 0, 0.045)
	board.add_child(l)


func _paper(power: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = _tex("inn_win.jpg")
	m.albedo_color = Color(0.70, 0.62, 0.55)
	m.roughness = 0.8
	m.emission_enabled = true
	m.emission_texture = _tex("inn_win.jpg")
	m.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	m.emission = Color(1.0, 0.70, 0.36)
	m.emission_energy_multiplier = power
	return m


## Where the windows of each kind of house are, as it was measured at one height: [height, turn, [x, y, z, wide, tall] ...]
const PANES := {"house3": [4.4, 0.0, [0.96, 1.55, 1.72, 0.92, 0.84]], "house2": [6.4, 270.0, [-0.90, 3.90, 1.93, 0.36, 0.56], [1.29, 3.62, 2.02, 0.36, 0.60]]}


## Somebody is still up: behind some of the windows there is a light.
func _awake(h: Array) -> void:
	if not PANES.has(h[0]):
		return
	var q: Array = PANES[h[0]]
	var k: float = h[3] / q[0]
	for i in range(2, q.size()):
		var luck := fposmod(float(h[1]) * 0.37 + i * 0.41, 1.0)
		if luck > (0.35 if _feast else 0.75):
			continue
		var hold := Node3D.new()
		hold.position = Vector3(h[1], 0, h[2])
		hold.rotation_degrees.y = h[4] - q[1]
		ground.add_child(hold)
		var w := QuadMesh.new()
		w.size = Vector2(q[i][3], q[i][4]) * k
		var m := _front(w, _paper(0.55 + 0.7 * luck), Vector3(q[i][0], q[i][1], q[i][2]) * k)
		m.reparent(hold, false)


func _front(mesh: QuadMesh, mat: Material, at_: Vector3) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = mat
	m.position = at_
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ground.add_child(m)
	return m


func _goods() -> void:
	var w := Color(0.86, 0.84, 0.82)
	prop("stall", Vector3(5.0, 0, -1.9), 2.5, 0.0, w, 0.95)
	prop("stall", Vector3(-4.6, 0, -2.2), 2.4, 12.0, w, 0.95)
	prop("well", Vector3(10.6, 0, 1.0), 2.0, 20.0, w, 0.85)
	prop("table", Vector3(2.9, 0, -2.6), 0.95, 10.0, w, 0.75)
	for j: Array in [[-2.3, -3.1, 0.95, 0.0], [-10.6, -2.9, 0.9, 80.0], [7.2, -2.8, 0.8, 140.0], [13.9, -2.5, 1.0, 40.0]]:
		prop("jars", Vector3(j[0], 0, j[1]), j[2], j[3], w, 0.5)
	for j: Array in [[-15.6, -2.4, 1.1, 0.0], [-8.4, -3.0, 0.9, 30.0]]:
		prop("wood", Vector3(j[0], 0, j[1]), j[2], j[3], w, 0.6)
	for l: Array in [[-11.4, 2.35], [-3.4, 2.4], [4.2, 2.35], [15.4, 2.3]]:
		prop("lamp", Vector3(l[0], 0, l[1]), 3.0, 0.0, w, 0.2)
		_lamp(at(l[0], l[1], 2.35), Color(1.0, 0.50, 0.20), 2.6, 5.2, false)
	prop("boat", Vector3(-7.4, WATER - 0.18, QUAY + 3.0), 1.5, 8.0, w)
	prop("boat", Vector3(2.6, WATER - 0.18, QUAY + 5.2), 1.5, -14.0, w)
	_lamp(at(0.4, -3.6, 1.7), Color(1.0, 0.58, 0.26), 3.4, 6.0)
	_lamp(at(-13.6, -4.2, 1.5), Color(1.0, 0.50, 0.17), 3.6, 5.6)
	_lamp(at(7.6, -3.4, 1.6), Color(1.0, 0.60, 0.30), 1.5, 4.2, false)
	_lamp(at(-7.6, -3.7, 1.5), Color(1.0, 0.60, 0.30), 1.5, 4.2, false)
	var fire := Fx.blaze(Vector2(0.95, 0.95), 0.72)
	fire.position = Vector3(-13.8, 1.03, -5.36)
	ground.add_child(fire)
	motes(Vector3(-13.6, 1.0, -4.4), Color(3.2, 1.15, 0.3), 40, 1.9, 0.035, Vector2(0.4, 1.2))


func _green() -> void:
	var g := Color(0.92, 0.95, 0.80)
	prop("willow", Vector3(10.7, -0.1, -4.9), 6.0, 30.0, g)
	prop("willow", Vector3(-10.4, -0.1, -5.9), 6.4, 200.0, g)
	prop("pine", Vector3(-20.5, 0, -5.5), 6.0, 40.0, Color(0.5, 0.46, 0.4))
	prop("pine", Vector3(21.6, 0, -5.0), 6.5, 140.0, Color(0.5, 0.46, 0.4))
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	var xs: Array[Transform3D] = []
	for i in 230:
		var x := rng.randf_range(-19.0, 19.0)
		var z := -3.3 - absf(rng.randfn(0.0, 0.5)) if rng.randf() < 0.6 else QUAY - 0.3 + absf(rng.randfn(0.0, 0.08))
		tuft(xs, Vector3(x, 0, z), rng)
	grass(xs)


func _folk() -> void:
	if _feast:
		_come_back()
		return
	_life()
	person("smith", at(-12.2, -2.2), 1.86, 16.0)
	person("liu", at(1.2, -2.9), 1.68, 16.0)
	person("taoist", at(8.3, 2.0), 1.70, -60.0)
	person("xiaoman", at(13.2, 0.9), 1.52, 60.0)
	person("man", at(6.5, -1.5), 1.74, 10.0)
	person("granny", at(-5.9, -1.5), 1.45, 40.0)
	if Me.course == "tale" and Me.d.flags.has("gu_home"):
		person("xiaogu", at(13.9, 1.5), 1.28, 200.0)
	spot("boat", at(-1.0, 2.4), 1.0)
	spot("well", at(10.6, 1.0), 1.7)
	spot("gate", at(EAST - 1.0, 0.0), 1.5, "出镇")


## Those who have nothing to do with the story: they carry, stroll, run after the dog. The street is theirs too.
func _life() -> void:
	var r := func(q: Array) -> Array:
		return q.map(func(a: Array) -> Array: return [at(a[0], a[1]), a[2]] + ([ground.rotation.y + deg_to_rad(a[3])] if a.size() > 3 else []))
	_pass("porter", 1.76, r.call([[-15.4, 0.9, 5.0, 180.0], [-6.0, 0.3, 0.0], [3.0, 0.2, 0.0], [12.0, -0.4, 0.0], [16.4, -0.2, 7.0, 90.0], [9.0, -0.6, 0.0], [0.0, 1.0, 0.0], [-8.0, 1.3, 0.0]]), 1.05, 0.30)
	_pass("scholar", 1.74, r.call([[6.6, 2.1, 9.0, 0.0], [1.6, 1.7, 0.0], [-2.0, 1.5, 6.0, 0.0], [-9.2, 1.6, 8.0, 0.0], [-2.2, 1.0, 0.0], [3.0, 1.2, 0.0]]), 0.70, 0.0)
	_pass("basket", 1.62, r.call([[-3.6, -0.7, 7.0, 180.0], [0.6, -0.8, 0.0], [4.6, -0.5, 8.0, 180.0], [8.4, -1.6, 0.0], [13.4, -1.4, 9.0, 180.0], [6.0, -0.2, 0.0], [-1.0, 0.0, 0.0]]), 0.88, 0.55)
	var loop: Array = r.call([[-13.6, 0.4, 1.0], [-7.4, -0.4, 0.0], [-0.4, 0.9, 0.0], [6.4, 0.9, 2.0], [2.0, 0.0, 0.0], [-6.6, 1.0, 0.0]])
	var dog := Critter.put(self, "dog", loop[0][0])
	dog.round_ = loop
	_pass("kid", 1.12, [[at(-14.6, 0.2), 0.0]], 1.55, 0.0).after = dog
	for q: Array in [[-9.6, -2.0], [-8.9, -1.5], [-9.3, -1.0]]:
		Critter.put(self, "hen", at(q[0], q[1]), 0.9)
	Critter.put(self, "cat", at(3.6, -3.3))
	for q: Array in [[-4.0, 2.4], [-4.7, 2.9], [5.4, 3.0]]:
		Critter.put(self, "duck", at(q[0], QUAY + q[1], WATER - 0.05), 1.5)


func _pass(who: String, tall: float, round_: Array, speed: float, share: float) -> Passer:
	var p := Passer.set_out(self, who, tall, round_, speed).ahead(share)
	p.lines = Street.says(who)
	return p


## Chapter four: half of those in the street are made of paper. On the second night most have gone down to the river.
func _come_back() -> void:
	var late := _said("c4_blade")
	person("smith", at(-12.2, -2.2), 1.86, 16.0)
	person("liu", at(1.2, -2.9), 1.68, 16.0)
	spot("boat", at(-1.0, 2.4), 1.0, "上船" if late else "查看")
	spot("well", at(10.6, 1.0), 1.7)
	spot("gate", at(EAST - 1.0, 0.0), 1.5, "出镇")
	if late:
		person("xiaogu", at(-2.6, 1.7), 1.28, 160.0)
		person("granny", at(-5.9, -1.5), 1.45, 20.0)
		var who := ["man", "pei", "liu", "smith", "granny", "man"]
		for i in 5:
			var x := 5.2 + i * 1.9
			var a := Person.make(self, who[i], at(x, -1.05), 1.55 + 0.06 * (i % 4), -74.0)
			var b := Person.make(self, who[(i + 2) % 6], at(x + 0.1, -0.42), 1.6 + 0.05 * (i % 3), -74.0)
			b.pale()
			_line.append(a)
			_line.append(b)
		return
	person("taoist", at(8.3, 2.0), 1.70, -60.0)
	person("xiaoman", at(13.2, 0.9), 1.52, 60.0)
	person("mom", at(14.1, 1.3), 1.66, 20.0)
	person("xiaogu", at(11.9, 2.0), 1.28, 60.0)
	person("man", at(6.5, -1.5), 1.74, 10.0)
	person("granny", at(-5.9, -1.5), 1.45, 40.0)
	person("knock", at(2.6, -3.3), 1.76, 200.0)
	if not _said("c4_father"):
		person("pei", at(-2.4, 0.3), 1.58, 30.0)
	for q: Array in [["man", -9.6, 0.9, 80.0], ["liu", -8.8, 1.1, 80.0], ["granny", 4.0, 0.6, 200.0], ["smith", 10.2, -1.3, 0.0]]:
		var p := Person.make(self, q[0], at(q[1], q[2]), 1.55 if q[0] == "granny" else 1.7, q[3])
		p.pale()


var _line: Array[Person] = []       # those walking to the river on the second night


## They never arrive: whoever comes to the end of the street begins it again in the dark.
func _walk_line(delta: float) -> void:
	for p in _line:
		var l := ground.to_local(p.global_position)
		l.x -= delta * 0.42
		if l.x < 3.4:
			l.x += 9.6
		p.global_position = ground.to_global(l)
