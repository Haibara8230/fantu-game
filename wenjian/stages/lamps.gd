extends Stage
## 命灯殿: three hundred and six lamps on their steps, one for every pupil. Three iron-locked stands hold them alight.

const W := 8.6              # half width of the floor
const N := -5.0
const S := 5.0
const STANDS := [Vector2(-5.4, 0.2), Vector2(5.4, 0.2), Vector2(0.0, 1.0)]
const COUNT := 306

var _mm: MultiMesh
var _lit: PackedFloat32Array = []        # how bright each lamp is
var _want: PackedFloat32Array = []       # and is going to be
var _lights: Array = []                  # [light, energy, third it belongs to]
var _left := 3
var _stands: Array[Node3D] = []
var _more := 0.0


func _build() -> void:
	peace = true
	place = "命灯殿"
	cam_dist = 18.5
	gleam = 0.8
	_light()
	_floor()
	_walls()
	_steps()
	_things()
	hero.position = at(0.0, 4.2)


func at(x: float, z: float, y := 0.0) -> Vector3:
	return ground.to_global(Vector3(x, y, z))


func inside(p: Vector3) -> Vector3:
	return Vector3(clampf(p.x, -W + 0.6, W - 0.6), p.y, clampf(p.z, N + 0.9, S))


func _look() -> Vector3:
	return Vector3(clampf(hero.position.x * 0.7, -3.4, 3.4), 0, clampf(hero.position.z * 0.6 - 1.0, -2.6, 1.6))


func _light() -> void:
	_sky()
	env.background_color = Color(0.010, 0.010, 0.014)
	env.ambient_light_color = Color(0.60, 0.58, 0.66)
	env.ambient_light_energy = 0.55
	env.fog_light_color = Color(0.040, 0.030, 0.028)
	env.fog_density = 0.002
	env.volumetric_fog_density = 0.014
	env.volumetric_fog_albedo = Color(1.0, 0.86, 0.72)
	env.ssr_enabled = true
	env.ssr_max_steps = 48
	env.tonemap_exposure = 1.08
	# cold night through the high windows behind us, warm lamps from before us
	sun(Vector3(-5.0, 8.0, 5.0), Color(0.58, 0.70, 1.0), 1.15, true)
	sun(Vector3(1.0, 5.0, -7.0), Color(1.0, 0.66, 0.36), 0.55)
	sun(Vector3(3, 6, 8), Color(1.0, 0.93, 0.86), 0.95, false, 2)


func _dark(v := 0.30, warm := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = _tex("plank_c.jpg")
	m.albedo_color = Color(v * (1.0 + warm), v * (1.0 - warm * 0.25), v * (1.0 - warm * 0.4))
	m.roughness = 0.46
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE * 0.45
	return m


func _floor() -> void:
	var pm := PlaneMesh.new()
	pm.size = Vector2(26, 18)
	var m := StandardMaterial3D.new()
	m.albedo_texture = _tex("pave_c.jpg")
	m.albedo_color = Color(0.66, 0.64, 0.66)
	m.normal_enabled = true
	m.normal_texture = _tex("pave_n.jpg")
	m.normal_scale = 0.45
	m.roughness = 0.26
	m.metallic_specular = 0.6
	m.uv1_scale = Vector3(26 / 3.2, 18 / 3.2, 1)
	var mi := MeshInstance3D.new()
	mi.mesh = pm
	mi.material_override = m
	ground.add_child(mi)
	# a long dark carpet to the image
	var red := StandardMaterial3D.new()
	red.albedo_texture = _tex("litter_c.jpg")
	red.albedo_color = Color(1.0, 0.26, 0.20)
	red.roughness = 0.95
	red.uv1_triplanar = true
	red.uv1_scale = Vector3.ONE * 0.8
	block(Vector3(1.9, 0.02, 8.0), Vector3(0, 0.012, 1.6), red, null, 0.004)
	var gold := StandardMaterial3D.new()
	gold.albedo_color = Color(0.52, 0.36, 0.14)
	gold.roughness = 0.6
	for s: float in [-1.0, 1.0]:
		block(Vector3(0.07, 0.024, 8.0), Vector3(s * 0.86, 0.013, 1.6), gold, null, 0.004)


func _walls() -> void:
	var wall := _dark(0.42)
	var beam := _dark(0.55, 0.2)
	var foot := stone(Color(0.42, 0.42, 0.45), 0.6)
	block(Vector3(24, 7.0, 0.4), Vector3(0, 3.4, N - 4.2), wall)
	for s: float in [-1.0, 1.0]:
		block(Vector3(0.4, 7.0, 13.0), Vector3(s * (W + 2.6), 3.4, -1.6), wall)
		block(Vector3(2.4, 0.30, 11.4), Vector3(s * (W + 1.4), 0.10, 0.0), foot, null, 0.05)
	# red pillars on stone drums, beams between them
	var post := CylinderMesh.new()
	post.top_radius = 0.27
	post.bottom_radius = 0.29
	post.height = 7.0
	var drum := CylinderMesh.new()
	drum.top_radius = 0.40
	drum.bottom_radius = 0.48
	drum.height = 0.34
	for x: float in [-W - 0.1, -4.6, 4.6, W + 0.1]:
		for z: float in ([N - 1.0] if absf(x) < 5.0 else [N - 1.0, -0.8, S + 0.6]):
			var p := MeshInstance3D.new()
			p.mesh = post
			var lac := _dark(0.85, 0.55)
			lac.roughness = 0.30
			p.material_override = lac
			p.position = Vector3(x, 3.6, z)
			ground.add_child(p)
			_screens.append([p, p.global_position - Vector3(0, 3.5, 0), 0.3, 7.0])
			var d := MeshInstance3D.new()
			d.mesh = drum
			d.material_override = foot
			d.position = Vector3(x, 0.17, z)
			ground.add_child(d)
			solids.append(Vector3(x, z, 0.45))
	for x: float in [-6.7, 0.0, 6.7]:
		block(Vector3(4.1 if x != 0.0 else 9.0, 0.42, 0.30), Vector3(x, 5.2, N - 1.0), beam)
		block(Vector3(4.1 if x != 0.0 else 9.0, 0.16, 0.38), Vector3(x, 4.7, N - 1.0), beam)
	# the door we came through
	for s: float in [-1.0, 1.0]:
		block(Vector3(6.6, 0.26, 0.5), Vector3(s * 5.4, 0.08, S + 0.75), beam)
	block(Vector3(3.4, 0.12, 0.6), Vector3(0, 0.02, S + 0.75), foot)


## Three hundred and six bowls on five steps along three walls.
func _steps() -> void:
	var shelf := _dark(0.55, 0.15)
	var where: Array[Vector3] = []
	for k in 5:
		var y := 0.34 + k * 0.42
		var z := N - 0.35 - k * 0.46
		for s: float in [-1.0, 1.0]:
			block(Vector3(6.0, y, 0.48), Vector3(s * 5.3, y * 0.5, z), shelf, null, 0.02)
			for i in 19:
				where.append(Vector3(s * (2.45 + i * 0.318), y, z + 0.05))
	for k in 4:
		var y := 0.34 + k * 0.42
		for s: float in [-1.0, 1.0]:
			block(Vector3(0.48, y, 6.6), Vector3(s * (W + 0.35 + k * 0.46), y * 0.5, 0.2), shelf, null, 0.02)
			for i in 15:
				if where.size() < COUNT:
					where.append(Vector3(s * (W + 0.30 + k * 0.46), y, -2.6 + i * 0.42))
	var bowl := CylinderMesh.new()
	bowl.top_radius = 0.085
	bowl.bottom_radius = 0.04
	bowl.height = 0.08
	bowl.radial_segments = 10
	bowl.rings = 0
	var br := StandardMaterial3D.new()
	br.albedo_color = Color(0.42, 0.28, 0.12)
	br.metallic = 0.7
	br.roughness = 0.42
	bowl.material = br
	var quad := QuadMesh.new()
	quad.size = Vector2(0.17, 0.27)
	quad.center_offset = Vector3(0, 0.13, 0)
	var fm := ShaderMaterial.new()
	fm.shader = load("res://fx/flame.gdshader")
	quad.material = fm
	var mb := MultiMesh.new()
	mb.transform_format = MultiMesh.TRANSFORM_3D
	mb.mesh = bowl
	mb.instance_count = where.size()
	_mm = MultiMesh.new()
	_mm.transform_format = MultiMesh.TRANSFORM_3D
	_mm.use_colors = true
	_mm.mesh = quad
	_mm.instance_count = where.size()
	var rng := RandomNumberGenerator.new()
	rng.seed = 306
	for i in where.size():
		var p := where[i] + Vector3(rng.randfn(0, 0.012), 0.04, rng.randfn(0, 0.012))
		mb.set_instance_transform(i, Transform3D(Basis(), p))
		var s := rng.randf_range(0.8, 1.15)
		_mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * s), p + Vector3(0, 0.035, 0)))
		_lit.append(1.0)
		_want.append(1.0)
		_mm.set_instance_color(i, Color(1.0, rng.randf(), 0))
	for q: MultiMesh in [mb, _mm]:
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = q
		mi.custom_aabb = AABB(Vector3(-14, -1, -10), Vector3(28, 6, 18))
		if q == _mm:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ground.add_child(mi)
	for q: Array in [[-7.4, 1.9, N - 0.2, 0], [-4.0, 1.9, N - 0.2, 2], [4.0, 1.9, N - 0.2, 2], [7.4, 1.9, N - 0.2, 1], [-W - 0.1, 1.7, 1.6, 0], [W + 0.1, 1.7, 1.6, 1]]:
		_lights.append([_lamp(at(q[0], q[2], q[1]), Color(1.0, 0.66, 0.34), 3.0, 7.4, absf(q[0]) < 5.0), 2.7, q[3]])


func _things() -> void:
	var st := stone(Color(0.50, 0.50, 0.53), 0.5)
	block(Vector3(4.2, 0.4, 2.2), Vector3(0, 0.2, N - 1.4), st, null, 0.06)
	block(Vector3(3.6, 0.35, 1.8), Vector3(0, 0.55, N - 1.5), st, null, 0.06)
	if ResourceLoader.exists("res://art/props/ancestor.glb"):
		prop("ancestor", Vector3(0, 0.72, N - 1.5), 3.1, 0.0, Color(0.80, 0.78, 0.78))
	prop("ding", Vector3(0, 0, N + 0.55), 0.95, 0, Color(0.85, 0.80, 0.72), 0.5)
	if ResourceLoader.exists("res://art/props/bell.glb"):
		prop("bell", Vector3(-W + 0.9, 0, 3.7), 2.3, 62.0, Color(0.85, 0.85, 0.85), 0.75)
	for s: float in [-1.0, 1.0]:
		if ResourceLoader.exists("res://art/props/banner.glb"):
			prop("banner", Vector3(s * 2.75, 0, N + 0.15), 3.3, 0.0, Color(0.8, 0.8, 0.82), 0.25)
	_lamp(at(0, N + 0.6, 1.5), Color(1.0, 0.44, 0.15), 1.6, 3.4, false)
	motes(Vector3(0, 1.4, 0), Color(0.30, 0.17, 0.08), 90, 8.0, 0.03, Vector2(0.02, 0.12), 0.0, 0.0, Vector3(8.0, 1.6, 4.4))


func _opened(_layer: CanvasLayer) -> void:
	fight.snd.under("night", -44.0)
	person("han", at(2.4, 3.4), 1.78, -20.0)
	spot("rack", at(-5.4, 1.3), 1.2)
	spot("rack", at(5.4, 1.3), 1.2)
	spot("rack", at(0.0, 2.1), 1.1)
	spot("mine", at(W - 0.8, 3.2), 1.1)
	spot("stair", at(-W + 0.9, N + 1.2), 1.2, "殿后石阶")
	if Me.course == "tale" and Me.d.flags.has("c3_lamps_out"):
		_left = 0
		for k in 3:
			_put_out(k)
	else:
		for q: Vector2 in STANDS:
			var g := prop("lamps", Vector3(q.x, 0, q.y), 2.3, 0.0, Color(1, 1, 1), 0.6)
			if g:
				_stands.append(g)
				_lamp(at(q.x, q.y + 0.4, 1.8), Color(1.0, 0.58, 0.24), 1.2, 3.6, false).name = "stand%d" % _stands.size()
	fight.cleared.connect(func() -> void:
		peace = true
		fight.snd.music("calm", -14.0)
		await get_tree().create_timer(1.6).timeout
		talk.begin("lamps_after"))


func _live(delta: float) -> void:
	for i in _lit.size():
		if _lit[i] != _want[i]:
			_lit[i] = move_toward(_lit[i], _want[i], delta * (0.5 + 2.0 * fmod(i * 0.618, 1.0)))
			_mm.set_instance_color(i, Color(_lit[i], fmod(i * 0.37, 1.0), 0))
	for q: Array in _lights:
		if q[2] < 0:
			var l: OmniLight3D = q[0]
			l.set_meta("e", move_toward(float(l.get_meta("e")), 0.10, delta * 1.6))
	if fight.state != "roam" or fight.foes.is_empty() or _left == 0:
		return
	# the ash keeps coming while a stand still burns
	_more -= delta
	if _more <= 0.0:
		_more = 8.0
		if fight.foes.filter(func(f: Foe) -> bool: return f is Cinder).size() < 2:
			_come(1)


## Out of the floor by the walls, never on top of him.
func _come(n: int) -> void:
	for i in n:
		var p := hero.position
		for k in 12:
			p = at(randf_range(-W + 1.2, W - 1.2), randf_range(N + 1.6, S - 0.4))
			if p.distance_to(hero.position) > 3.2:
				break
		fight.spawn("cinder", hold_in(p, 0.4))


## A third of the lamps goes dark.
func _put_out(k: int) -> void:
	for i in _want.size():
		var x := _mm.get_instance_transform(i).origin.x
		var part := 2 if absf(x) < 5.6 else (0 if x < 0.0 else 1)
		if part == k:
			_want[i] = 0.0
	for q: Array in _lights:
		if q[2] == k:
			q[2] = -1


func felled(f: Foe) -> void:
	if f.kind != "lock":
		return
	_left -= 1
	var k := 0 if f.position.x < -2.0 else (1 if f.position.x > 2.0 else 2)
	_put_out(k)
	jolt = 0.2
	fight.snd.play("bell", -3.0, 0.8 + 0.1 * _left)
	fight.hud.say(["最后一把锁断了。守住！", "还有一把。", "灭了一面墙。灰从地缝里漫上来。"][_left])
	_come(3 if _left == 0 else 2)
	_more = 8.0


func _begin() -> void:
	Me.use("tale")
	Me.d.place = "lamps"
	Me.write()
	fight.state = "roam"
	fight.snd.music("calm", -16.0)
	fight.hud.title(place)
	if not Me.d.flags.has("c3_han") and not Me.d.flags.has("c3_lamps_out"):
		await get_tree().create_timer(1.9).timeout
		talk.begin("lamps")


func _told(to: String) -> void:
	if to == "@fight_lamps":
		for g in _stands:
			solids = solids.filter(func(s: Vector3) -> bool: return Vector2(s.x - g.global_position.x, s.y - g.global_position.z).length() > 0.1)
			g.queue_free()
		_stands.clear()
		for l in embers.duplicate():
			if String(l.name).begins_with("stand"):
				embers.erase(l)
				l.queue_free()
		peace = false
		fight.ambush(["lock", "lock", "lock"], STANDS.map(func(p: Vector2) -> Vector3: return at(p.x, p.y)))
		_more = 1.2
		fight.hud.say("斩断三根灯柱。灰已经进来了。")
	else:
		super(to)


func _retry() -> void:
	go("lamps", {"tale": true})
