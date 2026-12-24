extends Snow
## 外门: the practice court, swept clean. Rows of pupils at one same stroke; the hall to the north, the library beside it.

const W := 13.0
const N := -5.0
const S := 6.2
const LU := Vector2(8.2, -3.6)

var _drill: Array[AnimationPlayer] = []
var _beat := 1.5
var _turn := 0
var _lu: Foe


func _build() -> void:
	snowy = true
	peace = true
	place = "玄霄宗外门"
	cam_dist = 19.5
	ground.rotation_degrees.y = 10
	_light()
	var m := lay(60, 46, Vector2(0, -5), "pave")
	m.set_shader_parameter("damp", 0.45)
	m.set_shader_parameter("moss", 0.1)
	m.set_shader_parameter("seal", _tex("floor_c.jpg"))
	m.set_shader_parameter("seal_n", _tex("floor_n.jpg"))
	m.set_shader_parameter("seal_at", Vector3(0.0, 0.6, 4.7))
	_walls()
	_things()
	prints()
	falling(260)
	hero.position = at(-1.0, 5.2)
	if Me.next.get("from", "") == "pool":
		hero.position = at(3.9, -3.4)


func at(x: float, z: float, y := 0.0) -> Vector3:
	return ground.to_global(Vector3(x, y, z))


func swept(x: float, z: float) -> float:
	var q := Vector2(maxf(absf(x) - 10.4, 0.0), maxf(absf(z - 0.4) - 4.0, 0.0)).length()
	var way := (1.0 - smoothstep(0.7, 1.5, absf(x + 1.0))) * smoothstep(3.0, 5.0, z)
	return maxf(1.0 - smoothstep(0.0, 1.9, q), way * 0.8) * 0.95


func rise(x: float, z: float) -> float:
	var n := 0.08 * (sin(x * 0.8 + z * 0.5) + sin(z * 1.2 - x * 0.4))
	var h := smoothstep(14.0, 17.0, absf(x)) * (0.8 + n)
	if z > 7.6 and absf(x + 1.0) > 1.6:
		h -= smoothstep(7.6, 12.0, z) * 3.0
	return h


func inside(p: Vector3) -> Vector3:
	var l := ground.to_local(p)
	l.x = clampf(l.x, -W + 0.6, W - 0.6)
	l.z = clampf(l.z, N + 0.5, S)
	return ground.to_global(l)


func _look() -> Vector3:
	var l := ground.to_local(hero.position)
	return at(clampf(l.x, -W + 5.6, W - 5.6), l.z * 0.62 - 1.2)


func _light() -> void:
	_sky()
	env.background_color = Color(0.40, 0.46, 0.56)
	env.ambient_light_color = Color(0.56, 0.66, 0.84)
	env.ambient_light_energy = 0.60
	env.fog_light_color = Color(0.46, 0.53, 0.64)
	env.fog_density = 0.0045
	env.fog_height_density = 0.0
	env.volumetric_fog_density = 0.005
	env.tonemap_exposure = 0.88
	env.adjustment_contrast = 1.14
	env.adjustment_saturation = 1.05
	env.ssr_enabled = true
	env.ssr_max_steps = 32
	# afternoon, a pale sun through thin cloud
	sun(Vector3(-8.0, 6.6, 4.4), Color(1.0, 0.88, 0.74), 1.75, true)
	sun(Vector3(6, 7, 6), Color(0.60, 0.74, 1.0), 0.36)
	sun(Vector3(3, 6, 8), Color(1.0, 0.97, 0.94), 0.45, false, 2)


func _walls() -> void:
	var a := pale(0.72)
	var b := pale(0.58)
	# the raised step on which the buildings stand
	for x in range(-16, 17, 2):
		if x == 4:
			continue        # the way to the back hill
		block(Vector3(1.98, 0.42, 0.6), Vector3(x, 0.08, N - 0.5), a, null, 0.04)
		block(Vector3(1.98, 0.42, 1.4), Vector3(x, 0.24, N - 1.4), b, null, 0.04)
		cap(Vector3(1.98, 0.06, 0.9), Vector3(x, 0.47, N - 1.75))
	for s: float in [-1.0, 1.0]:
		for i in 7:
			var z := N + 0.6 + i * 1.75
			block(Vector3(0.44, 0.9, 1.72), Vector3(s * (W + 0.5), 0.42, z), b, null, 0.05)
			cap(Vector3(0.54, 0.13, 1.74), Vector3(s * (W + 0.5), 0.92, z))
	for i in 14:
		var x := -12.2 + i * 1.9
		if absf(x + 1.0) < 1.6:
			continue
		block(Vector3(1.86, 0.40, 0.4), Vector3(x, 0.16, S + 0.75), b, null, 0.05)
		cap(Vector3(1.9, 0.10, 0.46), Vector3(x, 0.40, S + 0.75))


func _things() -> void:
	var w := Color(0.92, 0.93, 0.96)
	prop("hall", Vector3(-4.8, 0.35, N - 6.2), 7.4, 0.0, w)
	prop("tower", Vector3(9.6, 0.35, N - 5.6), 13.0, 0.0, w)
	prop("hall", Vector3(-19.0, 0.4, N - 3.4), 6.2, 62.0, w)
	_lamp(at(9.4, N - 1.4, 1.8), Color(1.0, 0.68, 0.38), 1.5, 4.0, false)
	_lamp(at(-4.8, N - 1.4, 1.8), Color(1.0, 0.68, 0.38), 1.3, 4.0, false)
	prop("rack", Vector3(-10.6, 0, N + 0.7), 1.35, 0.0, w, 0.7)
	prop("rack", Vector3(1.4, 0, N + 0.6), 1.35, 0.0, w, 0.7)
	prop("drum", Vector3(-12.0, 0, 0.6), 2.3, 62.0, w, 0.85)
	prop("table", Vector3(-1.4, 0, N + 1.1), 0.95, 0.0, Color(0.48, 0.44, 0.42), 0.7)
	for q: Array in [[11.8, 1.2, 10.0], [11.4, 3.2, -30.0], [11.9, 5.0, 60.0]]:
		prop("dummy", Vector3(q[0], 0, q[1]), 1.75, q[2], w, 0.35)
	for q: Array in [[2.8, N - 1.6], [5.3, N - 1.6]]:
		lantern(Vector3(q[0], 0.4, q[1]), 0.7, 1.5)
	for q: Array in [[2.2, -9.6, 5.0], [6.0, -9.8, 4.6], [3.0, -12.5, 5.4], [5.6, -13.0, 5.2], [14.8, -7.5, 4.6], [-12.4, -7.4, 4.4]]:
		prop("bamboo", Vector3(q[0], rise(q[0], q[1]), q[1]), q[2], q[1] * 70.0, w)
	plum(Vector3(12.3, 0, -3.6), 4.2, 80.0, 0.4, 3)
	plum(Vector3(-12.2, 0, 4.6), 3.2, 10.0, 0.4, 7)
	prop("snowrock", Vector3(12.4, -0.1, -1.0), 1.1, 90.0, w, 0.5)
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	for i in 70:
		var x := rng.randf_range(-29.0, 29.0)
		var z := rng.randf_range(-26.0, 3.0)
		if absf(x) < 15.6 and z > -15.5 or absf(x - 4.0) < 1.6 or Vector2(x + 19.0, z + 8.4).length() < 7.0:
			continue
		prop("snowfir", Vector3(x, rise(x, z) - 0.2, z), rng.randf_range(5.0, 8.5), rng.randf_range(0, 360), Color(0.86, 0.90, 0.92) * rng.randf_range(0.8, 1.0))


func _opened(_layer: CanvasLayer) -> void:
	fight.snd.under("night", -40.0)
	person("han", at(-1.4, N + 0.55), 1.78, 10.0, false)
	person("heng", at(-8.6, N + 0.95), 1.05, 10.0)
	person("lu", at(LU.x, LU.y), 1.84, 0.0)
	spot("tower", at(9.6, N + 0.55), 1.25, "藏书楼")
	spot("path", at(4.0, N + 0.55), 1.1, "后山小路")
	spot("down", at(-1.0, S - 0.1), 1.0, "下山门")
	_pupils()
	fight.cleared.connect(func() -> void:
		peace = true
		fight.snd.music("calm", -13.0)
		soon("lu_after", 1.1))


## Three rows of four at the west side, every face to the south.
func _pupils() -> void:
	for i in 12:
		var n := "discf" if i in [1, 6, 8, 11] else "discm"
		if not ResourceLoader.exists("res://art/%s.glb" % n):
			return
		var g := (load("res://art/%s.glb" % n) as PackedScene).instantiate() as Node3D
		ground.add_child(g)
		g.position = Vector3(-10.2 + (i % 4) * 2.15, 0, -1.7 + (i / 4) * 2.1)
		g.rotation_degrees.y = 0.0
		g.scale = Vector3.ONE * (0.94 if n == "discf" else 0.99 + 0.015 * (i % 3))
		var an: AnimationPlayer = g.find_children("*", "AnimationPlayer", true, false)[0]
		an.get_animation("idle").loop_mode = Animation.LOOP_LINEAR
		an.play("idle")
		an.seek(randf() * 2.5)
		_drill.append(an)
		var q := at(g.position.x, g.position.z)
		solids.append(Vector3(q.x, q.z, 0.42))


## One stroke, all together, or nearly.
func _live(delta: float) -> void:
	_beat -= delta
	if _beat > 0.0 or quiet() or not fight.foes.is_empty() or _drill.is_empty():
		return
	_beat = 2.2 if _turn % 4 < 3 else 4.4
	_turn += 1
	var clip := "slash1" if _turn % 2 else "slash2"
	for i in _drill.size():
		var an := _drill[i]
		var tw := an.create_tween()
		tw.tween_interval(0.04 + 0.10 * randf() + (0.22 if i == 7 else 0.0))        # one of them is always late
		tw.tween_callback(func() -> void:
			an.play(clip, 0.15, 0.85)
			an.queue("idle"))
	var far := hero.position.distance_to(at(-7.0, 0.4))
	fight.snd.play("whoosh", -14.0 - far * 0.9, 0.9)


func _begin() -> void:
	Me.use("tale")
	Me.d.place = "yard"
	Me.write()
	fight.state = "roam"
	fight.snd.music("calm", -13.0)
	fight.hud.title(place)
	if not Me.d.flags.has("yard_seen"):
		soon("yard", 1.7)


func _who(id: String) -> Person:
	for p in people:
		if p.who == id:
			return p
	return null


func _told(to: String) -> void:
	match to:
		"@fight_lu":
			var p := _who("lu")
			p.visible = false
			solids = solids.filter(func(s: Vector3) -> bool: return Vector2(s.x - p.global_position.x, s.y - p.global_position.z).length() > 0.1)
			peace = false
			fight.ambush(["lu"], [p.global_position])
			_lu = fight.foes[-1]
			fight.hud.say("陆沉舟：“请。”")
		"@pass":
			go("pass", {"tale": true, "from": "yard"})
		_:
			super(to)


## After the talk he goes back to being someone one can speak to, where he stands.
func _process(delta: float) -> void:
	super(delta)
	if is_instance_valid(_lu) and _lu.dead and not talk.busy() and Me.d.flags.has("lu_won"):
		var p := _who("lu")
		p.global_position = _lu.global_position
		p.body.rotation.y = _lu.body.rotation.y
		p.visible = true
		solids.append(Vector3(p.global_position.x, p.global_position.z, 0.34))
		_lu.queue_free()
		_lu = null


func _retry() -> void:
	go("yard", {"tale": true})
