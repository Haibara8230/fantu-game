class_name Snow
extends Stage
## A place under snow: the ground with its swept ways, falling flakes, footprints. A place says what is swept and where the ground rises.

const STEP := 0.60          # metres between two prints
const PRINTS := 90

var _mm: MultiMesh
var _last := Vector3.INF
var _foot := 1.0
var _nth := 0
var _flakes: Array[GPUParticles3D] = []


## 1 where the broom has been, 0 in deep snow. In ground space.
func swept(_x: float, _z: float) -> float:
	return 0.0


## Height of the ground; 0 wherever one can walk.
func rise(_x: float, _z: float) -> float:
	return 0.0


## The sheet of ground, `w` by `d` metres about `mid`.
func hot(_x: float, _z: float) -> float:
	return 0.0


func lay(w: float, d: float, mid := Vector2.ZERO, pave := "pave", s := 0.4) -> ShaderMaterial:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var nx := int(w / s)
	var nz := int(d / s)
	for i in nx + 1:
		for k in nz + 1:
			var x := mid.x - w * 0.5 + i * s
			var z := mid.y - d * 0.5 + k * s
			st.set_color(Color(swept(x, z), clampf(-rise(x, z) * 0.6, 0.0, 0.8), hot(x, z)))
			st.add_vertex(Vector3(x, rise(x, z), z))
	for i in nx:
		for k in nz:
			var a := i * (nz + 1) + k
			for q: int in [a, a + nz + 1, a + 1, a + 1, a + nz + 1, a + nz + 2]:
				st.add_index(q)
	st.generate_normals()
	var m := ShaderMaterial.new()
	m.shader = load("res://fx/snow.gdshader")
	m.set_shader_parameter("noise", _tex("cloud.png"))
	m.set_shader_parameter("pave", _tex(pave + "_c.jpg"))
	m.set_shader_parameter("pave_n", _tex(pave + "_n.jpg"))
	if ResourceLoader.exists("res://art/%s_id.png" % pave):
		m.set_shader_parameter("ids", _tex(pave + "_id.png"))
		m.set_shader_parameter("own", 1.0)
	grain(m)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = m
	ground.add_child(mi)
	return m


## Flakes round the camera's middle: a near, large, few and a far, small, many.
func falling(amount: int, wind := Vector3(0.5, 0, 0.12), colour := Color(0.95, 0.98, 1.0), bright := 1.0) -> void:
	for q: Array in [[amount, 0.045, 1.0, Vector3(13, 0.5, 11)], [amount / 6, 0.085, 1.35, Vector3(9, 0.5, 8)]]:
		var p := GPUParticles3D.new()
		p.amount = maxi(1, q[0])
		p.lifetime = 9.0
		p.preprocess = 9.0
		p.local_coords = false
		p.visibility_aabb = AABB(Vector3(-16, -12, -16), Vector3(32, 24, 32))
		var pm := ParticleProcessMaterial.new()
		pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
		pm.emission_box_extents = q[3]
		pm.direction = Vector3(wind.x, -1.0, wind.z)
		pm.spread = 8.0
		pm.initial_velocity_min = 0.75 * float(q[2])
		pm.initial_velocity_max = 1.25 * float(q[2])
		pm.gravity = Vector3.ZERO
		pm.turbulence_enabled = true
		pm.turbulence_noise_strength = 0.6
		pm.turbulence_noise_scale = 3.0
		pm.turbulence_influence_min = 0.03
		pm.turbulence_influence_max = 0.09
		pm.scale_min = 0.5
		pm.scale_max = 1.25
		p.process_material = pm
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_texture = _tex("dot.png")
		m.albedo_color = Color(colour.r * bright, colour.g * bright, colour.b * bright, 0.85)
		var quad := QuadMesh.new()
		quad.size = Vector2.ONE * float(q[1])
		quad.material = m
		p.draw_pass_1 = quad
		p.position = Vector3(0, 7.0, 0)
		add_child(p)
		_flakes.append(p)


func prints() -> void:
	var quad := PlaneMesh.new()
	quad.size = Vector2(0.17, 0.34)
	_mm = MultiMesh.new()
	_mm.transform_format = MultiMesh.TRANSFORM_3D
	_mm.use_colors = true
	_mm.mesh = quad
	_mm.instance_count = PRINTS
	for i in PRINTS:
		_mm.set_instance_transform(i, Transform3D(Basis(), Vector3(0, -50, 0)))
		_mm.set_instance_color(i, Color(1, 1, 1, 0))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = _mm
	mi.custom_aabb = AABB(Vector3(-40, -1, -40), Vector3(80, 2, 80))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := ShaderMaterial.new()
	m.shader = load("res://fx/print.gdshader")
	mi.material_override = m
	add_child(mi)


## Old footprints along a line of points, half filled with snow.
func track(line: Array) -> void:
	var xs: Array[Transform3D] = []
	var side := 1.0
	for i in line.size() - 1:
		var a: Vector2 = line[i]
		var b: Vector2 = line[i + 1]
		var d := (b - a).normalized()
		var l := 0.0
		while l < a.distance_to(b):
			var p := a.lerp(b, l / a.distance_to(b)) + Vector2(-d.y, d.x) * 0.11 * side
			xs.append(Transform3D(Basis(Vector3.UP, atan2(d.x, d.y) + PI + 0.16 * sin(l * 9.0)), Vector3(p.x, 0.016, p.y)))
			side = -side
			l += STEP
	var quad := PlaneMesh.new()
	quad.size = Vector2(0.18, 0.35)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = quad
	mm.instance_count = xs.size()
	for i in xs.size():
		mm.set_instance_transform(i, xs[i])
		mm.set_instance_color(i, Color(1, 1, 1, 0.62))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := ShaderMaterial.new()
	m.shader = load("res://fx/print.gdshader")
	mi.material_override = m
	ground.add_child(mi)


## Dry reeds, broken by the frost: [x, z, spread, how many].
func reeds(beds: Array) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 17
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for bed: Array in beds:
		for i in int(bed[3]):
			var x: float = bed[0] + rng.randfn(0, 0.42) * bed[2]
			var z: float = bed[1] + rng.randfn(0, 0.26) * bed[2]
			var tall := rng.randf_range(0.65, 1.65)
			var lean := Vector3(rng.randfn(0.10, 0.12), 0, rng.randfn(0, 0.12))
			var c := Color(0.34, 0.27, 0.17).lerp(Color(0.52, 0.45, 0.33), rng.randf())
			var foot := Vector3(x, rise(x, z) - 0.06, z)
			var bend := rng.randf_range(0.5, 0.9) if rng.randf() < 0.22 else 9.0          # snapped at that height
			var last := foot
			for k in range(1, 6):
				var u := k / 5.0
				var p := foot + Vector3(0, tall * u, 0) + lean * tall * u * u * 2.0
				if u > bend:
					p = last + Vector3(signf(lean.x) * 0.16, -0.10, lean.z)
				_blade(st, last, p, 0.015 * (1.35 - u * 0.75), c)
				if k in [2, 3] and rng.randf() < 0.7:
					var out := Vector3(rng.randf_range(-1, 1), 0, rng.randf_range(-1, 1)).normalized()
					_blade(st, last, last + out * 0.20 + Vector3(0, 0.16, 0), 0.013, c * 0.9)
					_blade(st, last + out * 0.20 + Vector3(0, 0.16, 0), last + out * 0.42 + Vector3(0, 0.04, 0), 0.007, c * 0.9)
				last = p
			if bend > 1.0 and rng.randf() < 0.6:         # the plume, white with rime
				var up := (lean * 1.6 + Vector3(0.25, 0.75, 0)).normalized()
				for k in 11:
					var q := last + up * (0.024 * k - 0.05)
					var fan := 0.055 * sin(PI * (k + 1.0) / 12.0)
					_blade(st, q, q + up * 0.075 + Vector3(fan * (1.0 if k % 2 else -0.6), 0, 0), 0.010, Color(0.50, 0.47, 0.42).lerp(Color(0.72, 0.72, 0.72), k / 10.0))
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = 0.9
	mi.material_override = m
	ground.add_child(mi)


## A flat strip from a to b, turned to the south so the camera sees its width.
func _blade(st: SurfaceTool, a: Vector3, b: Vector3, w: float, c: Color) -> void:
	var s := Vector3(w, 0, 0)
	st.set_color(c)
	for v: Vector3 in [a - s, a + s, b + s * 0.6, a - s, b + s * 0.6, b - s * 0.6]:
		st.add_vertex(v)


func _init() -> void:
	gleam = 0.34


func _process(delta: float) -> void:
	super(delta)
	for p in _flakes:
		p.position = Vector3(focus.x, p.position.y, focus.z)
	var l := ground.to_local(hero.position)
	var bare := swept(l.x, l.z)
	tread = "step" if bare > 0.5 else "snow"
	if _mm == null:
		return
	if _last == Vector3.INF or _last.distance_to(hero.position) > 3.0:
		_last = hero.position
	var d := hero.position - _last
	d.y = 0.0
	if d.length() > STEP:
		_last = hero.position
		if bare < 0.42:
			var n := d.normalized()
			_foot = -_foot
			var b := Basis(Vector3.UP, atan2(n.x, n.z) + PI + randf_range(-0.12, 0.12))
			_mm.set_instance_transform(_nth, Transform3D(b, hero.position + Vector3(-n.z, 0, n.x) * 0.10 * _foot + Vector3(0, 0.018, 0)))
			_mm.set_instance_color(_nth, Color(1, 1, 1, clampf(1.1 - bare * 1.6, 0.3, 1.0)))
			_nth = (_nth + 1) % PRINTS


## A white cap where snow would lie: on top of a wall or a stone.
func cap(size: Vector3, at: Vector3, parent: Node3D = null) -> MeshInstance3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.86, 0.90, 0.95)
	m.roughness = 0.9
	m.metallic_specular = 0.25
	return block(size, at, m, parent, 0.06)


## Kerbs, terraces and stairs: pale stone.
func pale(v := 0.85) -> StandardMaterial3D:
	var m := stone(Color(1.0, 1.02, 1.04) * v * 1.55, 0.45)
	m.metallic_specular = 0.35
	return m


## An old plum: a bare tree, snow in its forks, and blossoms small and many as they really are.
func plum(at_: Vector3, tall: float, turn: float, radius := 0.0, seed_ := 1) -> void:
	var hold := prop("dead", at_, tall, turn, Color(1.5, 1.25, 1.15), radius)
	if hold == null:
		return
	var body := hold.get_child(0) as MeshInstance3D
	body.scale *= Vector3(0.80, 1.0, 0.80)
	body.position *= Vector3(0.80, 1.0, 0.80)
	_dress(body, "plum", Color(1.0, 0.92, 0.95))
	var pts := (body.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array)
	var box := body.mesh.get_aabb()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * 0.095
	var m := StandardMaterial3D.new()
	m.albedo_texture = _tex("blossom.png")
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.vertex_color_use_as_albedo = true
	m.roughness = 0.8
	m.backlight_enabled = true
	m.backlight = Color(0.45, 0.06, 0.08)
	quad.material = m
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = quad
	var xs: Array[Transform3D] = []
	var mid := Vector2(box.get_center().x, box.get_center().z)
	while xs.size() < 900:
		var p := pts[rng.randi() % pts.size()]
		var up := (p.y - box.position.y) / box.size.y
		var out := Vector2(p.x, p.z).distance_to(mid) / (box.size.x * 0.5)
		if up < 0.36 or rng.randf() > 0.25 + out:
			continue
		var q := body.transform * p
		# buds sit in small groups along the twig
		for k in rng.randi_range(1, 4):
			var b := Basis.from_euler(Vector3(rng.randf_range(-1.1, 0.5), rng.randf() * TAU, rng.randf() * TAU)).scaled(Vector3.ONE * rng.randf_range(0.55, 1.25))
			xs.append(Transform3D(b, q + Vector3(rng.randfn(0, 0.045), rng.randfn(0.01, 0.035), rng.randfn(0, 0.045))))
	mm.instance_count = xs.size()
	for i in xs.size():
		mm.set_instance_transform(i, xs[i])
		mm.set_instance_color(i, Color(1, 1, 1).lerp(Color(1.0, 0.72, 0.74), rng.randf() * 0.6) * rng.randf_range(0.8, 1.1))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	hold.add_child(mi)
	_screens.append([mi, hold.global_position, tall * 0.42, tall])
	# petals on the snow under it
	for i in 90:
		var a := rng.randf() * TAU
		var r := absf(rng.randfn(0.0, 0.9)) + 0.15
		xs[i] = Transform3D(Basis.from_euler(Vector3(-PI * 0.5 + rng.randfn(0, 0.12), rng.randf() * TAU, 0)).scaled(Vector3.ONE * 0.45), Vector3(sin(a) * r, 0.02, cos(a) * r))
	var fallen := MultiMesh.new()
	fallen.transform_format = MultiMesh.TRANSFORM_3D
	fallen.mesh = quad
	fallen.instance_count = 90
	for i in 90:
		fallen.set_instance_transform(i, xs[i])
	var on := MultiMeshInstance3D.new()
	on.multimesh = fallen
	on.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hold.add_child(on)


## A stone lantern with its flame.
func lantern(at_: Vector3, energy := 1.0, tall := 1.55) -> void:
	var hold := prop("slamp", at_, tall, 0.0, Color(0.92, 0.93, 0.96), 0.36)
	if hold == null:
		return
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(2.6, 1.35, 0.50)
	var b := BoxMesh.new()
	b.size = Vector3(0.30, 0.20, 0.30) * tall / 1.55
	b.material = m
	var mi := MeshInstance3D.new()
	mi.mesh = b
	mi.position.y = tall * 0.585
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hold.add_child(mi)
	_lamp(hold.global_position + Vector3(0, tall * 0.62, 0.0), Color(1.0, 0.62, 0.30), 1.0 * energy, 2.6 + 1.3 * energy, false)


## Broken steel lying about: `n` pieces of blade in drifts, and among them bits of burnt brick. `where` says how thick it lies (0..1) at x, z.
func shards(half: Vector2, n: int, seed_: int, where: Callable) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var steel := StandardMaterial3D.new()
	steel.albedo_color = Color(0.38, 0.40, 0.45)
	steel.metallic = 0.25
	steel.roughness = 0.34
	steel.vertex_color_use_as_albedo = true
	var brick := stone(Color(0.62, 0.50, 0.46), 0.8)
	for kind in 4:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		if kind < 3:
			# a length of blade, diamond in section, snapped at one end or at both
			var l: float = [0.55, 0.34, 0.20][kind]
			var w: float = [0.030, 0.034, 0.028][kind]
			var a := [Vector3(-w, 0, 0), Vector3(0, 0.010, 0.03), Vector3(w, 0, 0.05), Vector3(0, -0.010, 0.01)]
			var b := [Vector3(-w * 0.8, 0, l * 0.88), Vector3(0, 0.008, l), Vector3(w * 0.8, 0, l * 0.80), Vector3(0, -0.008, l * 0.9)]
			for i in 4:
				var k := (i + 1) % 4
				for v: Vector3 in [a[i], b[i], b[k], a[i], b[k], a[k]]:
					st.set_uv(Vector2(v.x, v.z) * 4.0)
					st.add_vertex(v)
		else:
			var c := BoxMesh.new()
			c.size = Vector3(0.11, 0.06, 0.08)
			st.append_from(c, 0, Transform3D.IDENTITY)
		if kind < 3:
			st.generate_normals()
		var at_: Array[Transform3D] = []
		var hue: Array[Color] = []
		var heap := Vector2.ZERO
		for i in n / (4 if kind < 3 else 9):
			if i % 7 == 0:
				heap = Vector2(rng.randf_range(-half.x, half.x), rng.randf_range(-half.y, half.y))
			var p := heap + Vector2(rng.randfn(0, 0.55), rng.randfn(0, 0.42))
			if rng.randf() > float(where.call(p.x, p.y)):
				continue
			var turn := Basis.from_euler(Vector3(rng.randfn(0, 0.10), rng.randf() * TAU, rng.randfn(0, 0.35 if kind < 3 else 0.6)))
			at_.append(Transform3D(turn.scaled(Vector3.ONE * rng.randf_range(0.75, 1.35)), Vector3(p.x, rise(p.x, p.y) + 0.018, p.y)))
			var g := rng.randf_range(0.55, 1.15)
			hue.append(Color(g * 0.72, g * 0.52, g * 0.42) if rng.randf() < 0.25 else Color(g, g, g * 1.04))
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = st.commit()
		mm.instance_count = at_.size()
		for i in at_.size():
			mm.set_instance_transform(i, at_[i])
			mm.set_instance_color(i, hue[i])
		var m := MultiMeshInstance3D.new()
		m.multimesh = mm
		m.material_override = steel if kind < 3 else brick
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ground.add_child(m)
