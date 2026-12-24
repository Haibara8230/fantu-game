extends Stage
## 问剑台: a square of old stone above the clouds. Trials are fought here, and the night of chapter one.

const HALF := 5.5

var ring_light: OmniLight3D
var _glow_mat: ShaderMaterial


func _build() -> void:
	ground.rotation_degrees.y = 45
	_lights()
	_floor()
	_walls_and_stairs()
	_props()
	_plants()
	_clouds()
	motes(Vector3(0, 1.0, -4.35), Color(3.2, 1.15, 0.3), 46, 2.4, 0.035, Vector2(0.35, 0.95))
	motes(Vector3.ZERO, Color(0.5, 1.7, 2.0), 90, 6.0, 0.026, Vector2(0.10, 0.34), 0.0, 3.0)
	hero.position = Vector3(-3.4, 0, 1.6)


func _opened(_layer: CanvasLayer) -> void:
	fight.cleared.connect(func() -> void:
		soon("kneel", 1.6))


const NIGHT := {"story": true, "hp": 1.75, "atk": 1.5, "extra": 0, "road": true, "fit": {"egui": [0.42, 0.55]}, "waves": [
	["石阶下面，脚步很轻。", ["wolf", "wolf"]],
	["狼后面跟着饿鬼。它们闻见了十二年前的血。", [], {"say": "", "kinds": ["egui"], "many": 32, "most": 13, "lords": []}],
	 ["血衣客：“沈家的剑，果然还没断干净。”", ["elder"]]]}


func _told(to: String) -> void:
	match to:
		"@fight":
			fight.stage(NIGHT)
		"@end":
			_close()
		_:
			super(to)


## The chapter closes: the old man's fate, then the title page.
func _close() -> void:
	if Me.d.flags.has("killed"):
		for f in get_children():
			if f is Elder:
				f.finish()
	elif Me.d.flags.has("spared"):
		for f in get_children():
			if f is Elder:
				f.fade_out()
	Me.d.place = "town"
	Me.write()
	fight.snd.music("calm", -10.0)
	await get_tree().create_timer(2.2).timeout
	fight.hud.close_chapter("第一章　旧账　完", "杀他的人，学会了他的剑。" if Me.d.flags.has("killed") else "另外半块腰牌，在一个姓沈的人身上。")


func _retry() -> void:
	if Me.course == "tale":
		go("terrace", {"tale": true})
	else:
		super()


func _begin() -> void:
	if Me.next.get("tale", false):
		Me.use("tale")
		Me.d.place = "terrace"
		Me.write()
		fight.state = "roam"
		fight.hud.title("问剑台")
		fight.snd.music("calm", -16.0)
		soon("stage", 1.8)
	elif Me.next.has("trial"):
		enter(Me.next.trial)
	else:
		menu.open("title")
		fight.snd.music("calm", -12.0)


func _live(_delta: float) -> void:
	ring_light.light_energy = 1.15 + 0.25 * sin(_t * 1.3) + 3.0 * surge
	_glow_mat.set_shader_parameter("power", 1.0 + 2.2 * surge)


func _look() -> Vector3:
	return hero.position * Vector3(0.88, 0, 0.88)


func _title_view() -> bool:
	if menu.page in ["title", "chapters"] or menu.page == "settings" and fight.state == "still":
		aim(Vector3(-2.6 + 0.5 * sin(_t * 0.11), 1.2, -0.4), 27.0 + 0.8 * sin(_t * 0.07))
		focus = Vector3(0, 0, -4)
		return true
	return false


func inside(p: Vector3) -> Vector3:
	var l := ground.to_local(p)
	var lim := HALF - 0.62
	l.x = clampf(l.x, -lim, lim)
	l.z = clampf(l.z, -lim, lim)
	return ground.to_global(l)


func _lights() -> void:
	_sky()
	sun(Vector3(-9.5, 9.5, -2.6), Color(0.93, 0.96, 1.0), 2.6, true)
	sun(Vector3(5, 7, 9), Color(0.66, 0.78, 1.0), 0.60)         # a faint answer from the camera's side
	sun(Vector3(-5, 6, 8), Color(0.95, 0.96, 1.0), 0.75, false, 2)      # only the people feel this one
	ring_light = OmniLight3D.new()
	ring_light.light_color = Color(0.22, 0.80, 1.0)
	ring_light.omni_range = 5.2
	ring_light.omni_attenuation = 1.3
	ring_light.position = Vector3(0, 0.32, 0)
	ring_light.light_specular = 0.4
	add_child(ring_light)


func _floor() -> void:
	var pm := PlaneMesh.new()
	pm.size = Vector2(HALF * 2, HALF * 2)
	var m := StandardMaterial3D.new()
	m.albedo_texture = _tex("floor_c.jpg")
	m.normal_enabled = true
	m.normal_texture = _tex("floor_n.jpg")
	m.normal_scale = 1.0
	m.orm_texture = null
	m.ao_enabled = true
	m.ao_texture = _tex("floor_orm.jpg")
	m.ao_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
	m.ao_light_affect = 0.55
	m.roughness_texture = _tex("floor_orm.jpg")
	m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
	m.metallic_specular = 0.45
	m.albedo_color = Color(0.40, 0.395, 0.385)
	var f := MeshInstance3D.new()
	f.mesh = pm
	f.material_override = m
	ground.add_child(f)
	var g := MeshInstance3D.new()
	g.mesh = pm
	var sm := ShaderMaterial.new()
	sm.shader = load("res://floor_glow.gdshader")
	sm.set_shader_parameter("mask", _tex("floor_glow.png"))
	_glow_mat = sm
	g.material_override = sm
	g.position.y = 0.006
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ground.add_child(g)


func _walls_and_stairs() -> void:
	var a := stone(Color(0.62, 0.66, 0.70))
	var dark := stone(Color(0.40, 0.43, 0.47), 0.3)
	var tread := [stone(Color(0.86, 0.88, 0.90), 0.9), stone(Color(0.70, 0.73, 0.76), 0.9), stone(Color(0.98, 0.98, 0.96), 0.9)]
	var riser := stone(Color(0.10, 0.105, 0.115), 0.6)
	# the terrace is a stack: coping, a recessed course, a wide foot
	block(Vector3(11.36, 0.20, 11.36), Vector3(0, -0.115, 0), a, null, 0.04)
	block(Vector3(11.0, 0.16, 11.0), Vector3(0, -0.28, 0), dark)
	block(Vector3(11.2, 0.10, 11.2), Vector3(0, -0.40, 0), a)
	for i in 4:
		var r := Node3D.new()
		r.rotation_degrees.y = 90 * i
		ground.add_child(r)
		# big rough blocks below
		var rng := RandomNumberGenerator.new()
		rng.seed = 11 + i
		for c in 3:
			var xx := -5.5
			while xx < 5.45:
				var w := minf(rng.randf_range(0.7, 1.5), 5.5 - xx)
				if 5.5 - xx - w < 0.5:
					w = 5.5 - xx
				var out := rng.randf_range(-0.03, 0.05)
				var shade_ := rng.randf_range(0.80, 1.1)
				var mm := a if shade_ > 0.95 else dark
				block(Vector3(w - 0.02, 0.50, 0.5), Vector3(xx + w / 2, -0.71 - c * 0.52, 5.24 + out - c * 0.02), mm, r, 0.045)
				xx += w
	block(Vector3(10.2, 6, 10.2), Vector3(0, -3.6, 0), dark)
	# two flights of steps, on the two sides that face the camera
	for s in 2:
		var g := Node3D.new()
		g.rotation_degrees.y = 0.0 if s == 0 else -90.0
		ground.add_child(g)
		for k in 30:
			var y := -0.17 * (k + 1)
			var rr := RandomNumberGenerator.new()
			rr.seed = k * 7 + s
			var split := rr.randf_range(-0.8, 0.8)
			for p: Array in ([[-1.5, split], [split, 1.5]] if rr.randf() < 0.22 else [[-1.5, 1.5]]):
				var w2: float = p[1] - p[0]
				block(Vector3(w2 - 0.012, 0.045, 0.36), Vector3((p[0] + p[1]) / 2.0, y - 0.0225 + rr.randf_range(-0.006, 0.006), HALF + 0.22 + k * 0.33), tread[rr.randi() % 3], g, 0.018)
			block(Vector3(3.0, 0.6, 0.33), Vector3(0, y - 0.345, HALF + 0.215 + k * 0.33), riser, g, 0.006)
		for sx: float in [-1.0, 1.0]:
			var slope := block(Vector3(0.30, 0.22, 11.2), Vector3(sx * 1.67, -2.42, HALF + 5.08), a, g, 0.04)
			slope.rotation.x = atan2(0.17, 0.33)
			var under := block(Vector3(0.24, 0.8, 11.1), Vector3(sx * 1.67, -2.88, HALF + 4.94), dark, g, 0.02)
			under.rotation.x = atan2(0.17, 0.33)


func _props() -> void:
	var grey := Color(0.66, 0.72, 0.78)
	var st := stone(Color(0.62, 0.66, 0.70))
	for c: Array in [[-1, -1, 200.0], [1, -1, 250.0], [1, 1, 20.0], [-1, 1, 110.0]]:
		var p := Vector3(c[0] * 4.95, 0, c[1] * 4.95)
		block(Vector3(1.12, 0.16, 1.12), p + Vector3(0, 0.08, 0), st, null, 0.04)
		block(Vector3(0.94, 0.12, 0.94), p + Vector3(0, 0.21, 0), st, null, 0.03)
		if c[0] == -1 and c[1] == 1:
			# this one was cut through; its upper half lies where it fell
			prop("stump", p + Vector3(0, 0.26, 0), 1.52, c[2], grey, 0.62)
			prop("fallen", Vector3(-3.75, 0.33, 3.95), 2.42, -24.0, grey, 0.0, null, Vector3(0, 0, -87))
			for k: float in [0.3, 1.0, 1.7]:
				var w := ground.to_global(Vector3(-3.75, 0, 3.95) + Vector3(cos(deg_to_rad(24.0)), 0, sin(deg_to_rad(24.0))) * k)
				solids.append(Vector3(w.x, w.z, 0.36))
		else:
			prop("pillar", p + Vector3(0, 0.26, 0), 3.9, c[2], grey, 0.62)
	# the stele stands against the north-east side and looks at the formation
	block(Vector3(1.3, 0.18, 2.2), Vector3(4.55, 0.09, 0), st, null, 0.05)
	prop("stele", Vector3(4.6, 0.18, 0), 3.7, -90, grey, 1.05, null, Vector3.ZERO, 0.52)
	var words := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.62, 1.86)
	words.mesh = q
	var wm := StandardMaterial3D.new()
	wm.albedo_texture = _tex("words.png")
	wm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	wm.emission_enabled = true
	wm.emission_texture = _tex("words.png")
	wm.emission = Color(1.0, 0.13, 0.05)
	wm.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	wm.emission_energy_multiplier = 1.5
	wm.albedo_color = Color(0.75, 0.10, 0.05)
	words.material_override = wm
	words.position = Vector3(4.6 - 0.292, 2.02, 0)
	words.rotation_degrees.y = -90
	words.name = "words"
	ground.add_child(words)
	prop("ding", Vector3(0.0, 0, -4.35), 1.25, 0, Color(0.85, 0.95, 0.92), 0.62)
	for l: Array in [[-3.3, -4.75], [3.3, -4.75], [4.75, -3.3], [4.75, 3.3], [-4.75, -2.6], [2.6, 4.75]]:
		prop("lantern", Vector3(l[0], 0, l[1]), 1.12, 15.0, grey, 0.28)
		_lamp(ground.to_global(Vector3(l[0], 0.72, l[1])), Color(1.0, 0.62, 0.27), 2.1, 3.4, false)
	_lamp(ground.to_global(Vector3(0, 1.35, -4.35)), Color(1.0, 0.40, 0.13), 3.2, 5.0)
	prop("beast", Vector3(2.05, 0, 4.85), 1.25, 0, Color(0.98, 1.02, 1.06), 0.45)
	prop("beast", Vector3(-2.05, 0, 4.85), 1.25, 0, Color(0.98, 1.02, 1.06), 0.45)
	prop("beast", Vector3(-4.85, 0, 2.05), 1.25, -90, Color(0.98, 1.02, 1.06), 0.45)
	prop("beast", Vector3(-4.85, 0, -2.05), 1.25, -90, Color(0.98, 1.02, 1.06), 0.45)
	# balustrades on every side that is not a stair
	for r: Array in [[-3.2, -5.3, 0], [-1.2, -5.3, 0], [1.2, -5.3, 0], [3.2, -5.3, 0], [5.3, -3.2, 90], [5.3, -1.4, 90], [5.3, 1.4, 90], [5.3, 3.2, 90], [-3.4, 5.3, 0], [3.4, 5.3, 0], [-5.3, 3.4, 90], [-5.3, -3.4, 90]]:
		prop("rail", Vector3(r[0], 0, r[1]), 0.86, r[2], grey)
	# blades left behind by those who lost
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for s: Array in [[-3.9, -3.2], [-3.3, -3.7], [-2.6, -3.5], [-3.7, -2.4], [3.6, -3.9], [2.9, -3.6], [3.9, 2.6], [3.4, 3.7], [2.7, 3.9], [-4.4, 3.3], [-4.0, 2.7], [-1.2, 4.5], [1.6, -4.4], [-1.7, -4.3]]:
		var two := rng.randf() > 0.6
		prop("sword2" if two else "sword1", Vector3(s[0], -0.28, s[1]), rng.randf_range(1.25, 1.6), rng.randf_range(0, 360), Color(0.8, 0.8, 0.85), 0.0, null, Vector3(rng.randf_range(-13, 13), 0, rng.randf_range(-13, 13)))
	if ResourceLoader.exists("res://art/props/rubble.glb"):
		for s: Array in [[-3.0, 1.7, 0.20], [2.4, -3.0, 0.16], [3.7, 1.9, 0.22], [-1.9, -4.7, 0.2], [4.3, 4.0, 0.26]]:
			prop("rubble", Vector3(s[0], -0.02, s[1]), s[2] * 0.8, rng.randf_range(0, 360), Color(0.46, 0.36, 0.40))
	_chain(ground.to_global(Vector3(-5.05, 1.7, 4.7)), ground.to_global(Vector3(-7.6, -0.9, 1.75)))
	_chain(ground.to_global(Vector3(-4.7, 1.7, 5.05)), ground.to_global(Vector3(-1.75, -0.9, 7.6)))
	_chain(ground.to_global(Vector3(4.7, 1.7, 5.05)), ground.to_global(Vector3(1.75, -0.9, 7.6)))
	_chain(ground.to_global(Vector3(-5.05, 1.7, -4.7)), ground.to_global(Vector3(-7.6, -0.9, -1.75)))
	# the cliff underneath, and lonely peaks in the clouds
	if ResourceLoader.exists("res://art/props/rock1.glb"):
		for i in 26:
			var side := i % 4
			var u := rng.randf_range(-5.6, 5.6)
			var d := rng.randf_range(5.2, 6.4)
			if (side == 0 or side == 3) and absf(u) < 2.4:
				u = signf(u) * rng.randf_range(2.6, 5.6)
			var at := [Vector3(u, 0, d), Vector3(d, 0, u), Vector3(u, 0, -d), Vector3(-d, 0, u)][side] as Vector3
			at.y = rng.randf_range(-6.8, -5.0)
			prop("rock1" if rng.randf() > 0.5 else "rock2", at, rng.randf_range(4.0, 5.6), rng.randf_range(0, 360), Color(0.62, 0.66, 0.72))
		for p: Array in [[-13, -9, 9.0], [-9.5, -13, 7.5], [13.5, -10, 10.0], [16, -3, 7.0], [-17, 0, 8.0], [2, -18, 9.0], [10, -17, 8.0], [-12, 8, 5.5], [13, 8, 5.0]]:
			prop("rock1" if int(p[0]) % 2 == 0 else "rock2", Vector3(p[0], -8.5, p[1]), p[2], rng.randf_range(0, 360), Color(0.5, 0.55, 0.63), 0.0, self)
	if ResourceLoader.exists("res://art/props/pine.glb"):
		for p: Array in [[-6.4, -5.6, 3.2, -1.1], [6.7, -4.2, 2.9, -1.4], [-7.0, 4.9, 2.5, -1.7], [5.2, 6.9, 2.3, -2.0]]:
			prop("pine", Vector3(p[0], p[3], p[1]), p[2], rng.randf_range(0, 360), Color(0.50, 0.46, 0.40))
		for p: Array in [[-13, -9, 0.2], [13.5, -10, 1.1], [2, -18, 0.2]]:
			prop("pine", Vector3(p[0], p[2], p[1]), 2.6, rng.randf_range(0, 360), Color(0.42, 0.42, 0.40), 0.0, self)


func _plants() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	var xs: Array[Transform3D] = []
	for c in 420:
		var e := rng.randi() % 4
		var u := rng.randf_range(-5.2, 5.2)
		var d := 5.35 - absf(rng.randfn(0.0, 0.30))
		if rng.randf() < 0.08:
			d = rng.randf_range(3.5, 5.0)
		if (e == 0 or e == 3) and absf(u) < 1.6:
			continue
		var o := [Vector3(u, 0, d), Vector3(d, 0, u), Vector3(u, 0, -d), Vector3(-d, 0, u)][e] as Vector3
		tuft(xs, o, rng)
	grass(xs)


func _clouds() -> void:
	var p := PlaneMesh.new()
	p.size = Vector2(240, 240)
	var m := MeshInstance3D.new()
	m.mesh = p
	var s := ShaderMaterial.new()
	s.shader = load("res://clouds.gdshader")
	s.set_shader_parameter("noise", _tex("cloud.png"))
	s.render_priority = -9
	m.material_override = s
	m.position.y = -2.0
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
