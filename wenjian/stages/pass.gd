extends Snow
## 山门: a terrace on the mountain, early, after a night of snow. The gate stands to the north; two stone soldiers sleep before it.

const STONES := [Vector2(-3.4, -3.2), Vector2(3.4, -3.2)]

var _asleep: Array[Node3D] = []


func _build() -> void:
	peace = true
	place = "玄霄宗山门"
	cam_dist = 19.0
	ground.rotation_degrees.y = -12
	_light()
	lay(56, 44, Vector2(0, -4))
	_stairs()
	_things()
	prints()
	falling(420)
	hero.position = at(0.6, 6.6)
	if Me.next.get("from", "") == "yard":
		hero.position = at(0.0, -3.6)


func at(x: float, z: float, y := 0.0) -> Vector3:
	return ground.to_global(Vector3(x, y, z))


func swept(x: float, z: float) -> float:
	var way := 1.0 - smoothstep(1.25, 2.1, absf(x + 0.25 * sin(z * 0.8)))
	if z > 3.4:
		way *= 0.30
	var court := 1.0 - smoothstep(3.6, 5.4, Vector2(x * 0.72, z + 2.4).length())
	return maxf(way, court * 0.62) * (1.0 - smoothstep(12.0, 15.0, absf(z)))


func rise(x: float, z: float) -> float:
	var n := 0.10 * (sin(x * 0.9 + z * 0.4) + sin(z * 1.3 - x * 0.5))
	var out := maxf(smoothstep(8.6, 12.5, absf(x)), 0.0)
	var h := out * (1.2 + 0.16 * (absf(x) - 8.6)) + out * n
	if z > 8.4:        # the mountain falls away on the camera's side
		h -= smoothstep(8.4, 14.0, z) * 5.0
	if z < -6.8 and absf(x) > 3.2:
		h += smoothstep(-6.8, -9.5, z) * (0.9 + 0.16 * (-z - 6.8)) + n * 0.5
	return h


func inside(p: Vector3) -> Vector3:
	var l := ground.to_local(p)
	l.x = clampf(l.x, -8.0, 8.0)
	l.z = clampf(l.z, -5.4, 7.4)
	return ground.to_global(l)


func _look() -> Vector3:
	var l := ground.to_local(hero.position)
	return at(clampf(l.x, -4.5, 4.5), clampf(l.z * 0.75 - 1.3, -4.4, 3.4))


func _light() -> void:
	_sky()
	env.background_color = Color(0.62, 0.70, 0.80)
	env.ambient_light_color = Color(0.56, 0.69, 0.92)
	env.ambient_light_energy = 0.62
	env.fog_light_color = Color(0.62, 0.70, 0.82)
	env.fog_density = 0.0045
	env.fog_height = -1.4
	env.fog_height_density = 0.32
	env.volumetric_fog_density = 0.006
	env.volumetric_fog_albedo = Color(0.9, 0.94, 1.0)
	env.tonemap_exposure = 0.86
	env.adjustment_contrast = 1.14
	env.adjustment_saturation = 1.06
	env.glow_bloom = 0.02
	# a low sun has just come over the eastern ridge
	sun(Vector3(9.0, 5.4, 3.0), Color(1.0, 0.84, 0.66), 1.95, true)
	sun(Vector3(-5, 7, 7), Color(0.62, 0.76, 1.0), 0.34)
	sun(Vector3(3, 6, 8), Color(1.0, 0.96, 0.92), 0.45, false, 2)


func _stairs() -> void:
	var a := pale(0.80)
	var b := pale(0.66)
	# beyond the gate the way climbs to the outer court
	for i in 13:
		var z := -7.6 - i * 0.62
		var y := i * 0.21
		block(Vector3(6.2, 0.24, 0.66), Vector3(0, y + 0.02, z), a if i % 2 else b, null, 0.03)
		cap(Vector3(5.9, 0.03, 0.10), Vector3(0, y + 0.145, z - 0.26))
		for s: float in [-1.0, 1.0]:
			cap(Vector3(1.35, 0.07, 0.42), Vector3(s * 2.45, y + 0.17, z - 0.06))
			block(Vector3(0.46, 0.95, 0.66), Vector3(s * 3.3, y + 0.30, z), b, null, 0.05)
			cap(Vector3(0.52, 0.10, 0.67), Vector3(s * 3.3, y + 0.81, z))
	# a low wall holds the terrace at its edges
	for s: float in [-1.0, 1.0]:
		var z := -5.8
		while z < 8.0:
			block(Vector3(0.42, 0.62, 1.55), Vector3(s * 8.75, 0.28, z), b, null, 0.05)
			cap(Vector3(0.50, 0.12, 1.58), Vector3(s * 8.75, 0.63, z))
			block(Vector3(0.5, 0.98, 0.5), Vector3(s * 8.75, 0.45, z + 0.95), a, null, 0.07)
			cap(Vector3(0.56, 0.12, 0.56), Vector3(s * 8.75, 0.98, z + 0.95))
			z += 1.9
	for s: float in [-1.0, 1.0]:
		for i in 3:
			var x := s * (3.0 + i * 1.95)
			block(Vector3(1.9, 0.5, 0.42), Vector3(x, 0.2, 8.0), b, null, 0.05)
			cap(Vector3(1.94, 0.11, 0.48), Vector3(x, 0.49, 8.0))


func _things() -> void:
	var w := Color(0.92, 0.93, 0.96)
	prop("sgate", Vector3(0, -0.02, -6.4), 7.0, 0.0, w)
	for s: float in [-1.0, 1.0]:
		solids.append(Vector3(at(s * 1.75, -6.2).x, at(s * 1.75, -6.2).z, 0.55))
		solids.append(Vector3(at(s * 3.9, -6.2).x, at(s * 3.9, -6.2).z, 0.65))
	prop("hall", Vector3(0, 2.5, -19.6), 7.2, 0.0, Color(0.82, 0.86, 0.92))
	for q: Array in [[-2.3, 2.6], [2.3, 2.6], [-2.3, 6.2], [2.3, 6.2]]:
		lantern(Vector3(q[0], 0, q[1]), 0.7)
	prop("crane", Vector3(-5.2, 0, -4.8), 2.5, 24.0, w, 0.45)
	prop("crane", Vector3(5.2, 0, -4.8), 2.5, -204.0, w, 0.45)
	plum(Vector3(7.7, 0, -3.3), 4.3, 20.0, 0.4, 2)
	plum(Vector3(-7.8, 0, -3.0), 3.7, 160.0, 0.4, 5)
	prop("snowrock", Vector3(7.4, -0.1, 4.6), 1.5, 40.0, w, 0.8)
	prop("snowrock", Vector3(-7.9, -0.1, 0.8), 1.5, 200.0, w, 0.9)
	var rng := RandomNumberGenerator.new()
	rng.seed = 17
	for i in 150:
		var x := rng.randf_range(-27.0, 27.0)
		var z := rng.randf_range(-23.0, 5.0)
		if absf(x) < 10.2 and z > -8.8 or absf(x) < 5.6 or Vector2(x, z + 19.6).length() < 8.5 or z > 1.0 and rng.randf() < 0.4:
			continue
		if rng.randf() < 0.24:
			prop("snowrock", Vector3(x, rise(x, z) - 0.3, z), rng.randf_range(1.2, 3.4), rng.randf_range(0, 360), w)
		else:
			prop("snowfir", Vector3(x, rise(x, z) - 0.2, z), rng.randf_range(4.2, 7.8), rng.randf_range(0, 360), Color(0.86, 0.90, 0.92) * rng.randf_range(0.82, 1.0))


func _opened(_layer: CanvasLayer) -> void:
	person("pei", at(-1.9, -4.5), 1.58, -12.0 + 14.0)
	person("sweeper", at(4.7, 1.7), 1.70, -70.0)
	if not (Me.course == "tale" and Me.d.flags.has("stone_won")):
		for i in 2:
			_stand(STONES[i], 0.0)
	else:
		_rubble()
	spot("puppet", at(0.0, -2.6), 1.5)
	spot("door", at(0.0, -5.2), 1.0, "进山门")
	fight.cleared.connect(func() -> void:
		await get_tree().create_timer(1.2).timeout
		talk.begin("stone_after"))


## A stone soldier asleep on his feet.
func _stand(p: Vector2, face: float) -> void:
	if not ResourceLoader.exists("res://art/golem.glb"):
		return
	var g := (load("res://art/golem.glb") as PackedScene).instantiate() as Node3D
	ground.add_child(g)
	g.position = Vector3(p.x, 0, p.y)
	g.rotation_degrees.y = face
	var an: AnimationPlayer = g.find_children("*", "AnimationPlayer", true, false)[0]
	an.play("sleep")
	an.seek(0.0, true)
	an.pause()
	_asleep.append(g)
	var q := at(p.x, p.y)
	solids.append(Vector3(q.x, q.z, 0.6))


func _rubble() -> void:
	for p: Vector2 in STONES:
		for i in 5:
			var a := TAU * i / 5.0 + p.x
			prop("snowrock", Vector3(p.x + 0.6 * sin(a), -0.05, p.y + 0.6 * cos(a)), 0.32 + 0.12 * (i % 3), i * 70.0, Color(0.70, 0.78, 0.74))


func _begin() -> void:
	Me.use("tale")
	Me.d.place = "pass"
	Me.write()
	fight.state = "roam"
	fight.snd.music("calm", -13.0)
	fight.hud.title(place)
	if not Me.d.flags.has("ch2_begun"):
		await get_tree().create_timer(1.9).timeout
		talk.begin("dawn")


func _told(to: String) -> void:
	if to == "@fight_stone":
		peace = false
		solids = solids.filter(func(s: Vector3) -> bool: return not STONES.any(func(p: Vector2) -> bool: return Vector2(s.x, s.y).distance_to(Vector2(at(p.x, p.y).x, at(p.x, p.y).z)) < 0.1))
		for g in _asleep:
			g.queue_free()
		_asleep.clear()
		fight.snd.play("rock", 0.0, 0.7)
		jolt = 0.2
		for p: Vector2 in STONES:
			Fx.dust(self, at(p.x, p.y), 20, 1.3, 2.4)
			Fx.burst(self, at(p.x, p.y, 2.2), Color(0.9, 0.95, 1.0), 40, 2.6, 1.0, 0.07, Vector3.UP, 120, -7.0)
		fight.ambush(["golem", "golem"], STONES.map(func(p: Vector2) -> Vector3: return at(p.x, p.y)))
		fight.hud.say("石头醒了。")
	else:
		super(to)


func felled(f: Foe) -> void:
	for i in 6:
		var a := TAU * i / 6.0
		var l := ground.to_local(f.position)
		prop("snowrock", l + Vector3(0.6 * sin(a), -0.05, 0.6 * cos(a)), 0.30 + 0.12 * (i % 3), i * 70.0, Color(0.70, 0.78, 0.74))
	if fight.foes.filter(func(o: Foe) -> bool: return not o.dead).is_empty():
		peace = true
		fight.snd.music("calm", -13.0)


func _retry() -> void:
	go("pass", {"tale": true})
