class_name Money
## 纸钱: white and yellow paper coins, lying where they fell and still coming down.

static var _tex: ImageTexture


static func _coin() -> ImageTexture:
	if _tex == null:
		var im := Image.create(64, 64, true, Image.FORMAT_RGBA8)
		for y in 64:
			for x in 64:
				var p := Vector2(x - 31.5, y - 31.5)
				var a := clampf(30.5 - p.length(), 0.0, 1.0) * (1.0 - clampf(8.5 - maxf(absf(p.x), absf(p.y)), 0.0, 1.0))
				var g := 0.86 + 0.14 * sin(p.x * 0.35 + p.y * 0.2)
				if absf(p.length() - 25.0) < 0.9:
					g *= 0.80
				im.set_pixel(x, y, Color(g, g, g, a))
		im.generate_mipmaps()
		_tex = ImageTexture.create_from_image(im)
	return _tex


static func _paper() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = _coin()
	m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	m.alpha_scissor_threshold = 0.45
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = 0.9
	m.backlight_enabled = true
	m.backlight = Color(0.25, 0.23, 0.20)
	return m


## `where` answers whether a coin may lie at x, z. Coins gather in drifts.
static func strew(to: Node3D, middle: Vector3, half: Vector2, n: int, seed_: int, where: Callable, size := 0.115) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var q := QuadMesh.new()
	q.size = Vector2.ONE * size
	q.orientation = PlaneMesh.FACE_Y
	q.material = _paper()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = q
	var xs: Array[Transform3D] = []
	var heap := Vector2.ZERO
	for i in n:
		if i % 9 == 0:
			heap = Vector2(rng.randf_range(-half.x, half.x), rng.randf_range(-half.y, half.y))
		var p := heap + Vector2(rng.randfn(0.0, 0.42), rng.randfn(0.0, 0.32))
		if not where.call(middle.x + p.x, middle.z + p.y):
			continue
		var b := Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, rng.randf_range(-0.28, 0.28))
		xs.append(Transform3D(b, middle + Vector3(p.x, 0.014 + rng.randf() * 0.02, p.y)))
	mm.instance_count = xs.size()
	for i in xs.size():
		mm.set_instance_transform(i, xs[i])
		mm.set_instance_color(i, Color(0.70, 0.55, 0.27) if rng.randf() < 0.4 else Color(0.64, 0.62, 0.56) * rng.randf_range(0.75, 1.0))
	var m := MultiMeshInstance3D.new()
	m.multimesh = mm
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	to.add_child(m)


## A few that are still in the air.
static func fall(to: Node3D, middle: Vector3, half: Vector2, n := 26, high := 5.0) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = n
	p.lifetime = 9.0
	p.preprocess = 9.0
	p.visibility_aabb = AABB(Vector3(-half.x - 2, -high - 1, -half.y - 2), Vector3(half.x * 2 + 4, high + 3, half.y * 2 + 4))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(half.x, 0.4, half.y)
	pm.gravity = Vector3.ZERO
	pm.direction = Vector3(0.25, -1, 0.05)
	pm.spread = 16
	pm.initial_velocity_min = high / 9.0
	pm.initial_velocity_max = high / 7.0
	pm.particle_flag_rotate_y = true
	pm.angle_min = 0
	pm.angle_max = 360
	pm.angular_velocity_min = -130
	pm.angular_velocity_max = 130
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 0.6
	pm.turbulence_noise_scale = 1.6
	pm.color = Color(0.70, 0.66, 0.56)
	p.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2.ONE * 0.11
	q.material = _paper()
	p.draw_pass_1 = q
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.position = middle + Vector3(0, high, 0)
	to.add_child(p)
	return p
