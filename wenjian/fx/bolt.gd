class_name Bolt
## Lightning: a jagged line with branches, a white core in a wide glow, that flickers twice and is gone.

static func fall(world: Node3D, at: Vector3, big := 1.0, tint := Color(0.45, 0.55, 1.0)) -> void:
	var from := at + Vector3(randf_range(-2.0, 2.0) * big, 13.0, -2.0)
	_strike(world, from, at, big, tint, 0.0)
	_strike(world, from + Vector3(randf_range(-0.5, 0.5), 0, 0), at, big * 0.8, tint, 0.09)
	Fx.light(world, at + Vector3(0, 1.2, 0), tint.lerp(Color.WHITE, 0.3), 9.0 * big, 8.0 * big, 0.28)
	Fx.burst(world, at + Vector3(0, 0.1, 0), Color(tint.r * 3.0, tint.g * 3.0, tint.b * 3.0), int(24 * big), 6.0 * big, 0.45, 0.05, Vector3.UP, 72)


static func _strike(world: Node3D, from: Vector3, to: Vector3, big: float, tint: Color, wait: float) -> void:
	var n := 18
	var line := PackedVector3Array()
	var off := 0.0
	for i in n + 1:
		var u := float(i) / n
		off = off * 0.55 + (0.62 if i % 2 else -0.62) * randf_range(0.15, 1.0) * big + randf_range(-0.25, 0.25) * big
		line.append(from.lerp(to, u) + Vector3(off * sin(PI * minf(u * 1.15, 1.0)), 0, 0))
	line[n] = to
	_ribbon(world, line, 0.024 * big, Color(1.5, 1.5, 1.5) + tint * 1.4, wait, false)
	_ribbon(world, line, 0.30 * big, Color(tint.r, tint.g, tint.b) * 0.42, wait, true)
	for b in 3:
		var i := randi_range(5, n - 4)
		var limb := PackedVector3Array([line[i]])
		var way := Vector3(signf(randf() - 0.5) * randf_range(0.5, 0.9), -0.75, 0.0)
		for k in 5:
			limb.append(limb[k] + way * randf_range(0.25, 0.5) * big + Vector3(randf_range(-0.2, 0.2), 0, 0) * big)
		_ribbon(world, limb, 0.016 * big, Color(1.2, 1.2, 1.2) + tint * 1.4, wait, false)
		_ribbon(world, limb, 0.13 * big, Color(tint.r, tint.g, tint.b) * 0.4, wait, true)


## A strip along the points, turned to the camera. Soft: fades to its edges.
static func _ribbon(world: Node3D, line: PackedVector3Array, half: float, colour: Color, wait: float, soft: bool, life := 0.20) -> void:
	var cam := world.get_viewport().get_camera_3d()
	var eye := cam.global_basis.z if cam else Vector3.BACK
	var im := ImmediateMesh.new()
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	var last := line.size() - 1
	for i in last + 1:
		var d := line[mini(i + 1, last)] - line[maxi(i - 1, 0)]
		var side := d.cross(eye).normalized() * half * (1.0 - 0.5 * absf(float(i) / last - 0.4))
		im.surface_set_uv(Vector2(0.5, 0.0))
		im.surface_add_vertex(line[i] - side)
		im.surface_set_uv(Vector2(0.5, 1.0))
		im.surface_add_vertex(line[i] + side)
	im.surface_end()
	var m := MeshInstance3D.new()
	m.mesh = im
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.disable_fog = true
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.disable_fog = true
	mat.albedo_color = colour
	if soft:
		mat.albedo_texture = Fx.dot()
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.visible = wait <= 0.0
	world.add_child(m)
	var t := m.create_tween()
	if wait > 0.0:
		t.tween_interval(wait)
		t.tween_callback(m.show)
	t.tween_property(mat, "albedo_color", Color(colour.r, colour.g, colour.b, 0.0), life).set_ease(Tween.EASE_IN)
	t.tween_callback(m.queue_free)


## 掌心雷: from one body to the next, seen from where the camera stands.
static func link(world: Node3D, a: Vector3, b: Vector3, tint := Color(0.55, 0.45, 1.4)) -> void:
	var cam := world.get_viewport().get_camera_3d()
	var side := (b - a).cross(cam.global_basis.z).normalized() if cam else Vector3.UP
	var wild := a.distance_to(b) * 0.055
	for k in 2:
		var line := PackedVector3Array()
		for i in 13:
			var u := i / 12.0
			var q := a.lerp(b, u) + Vector3(0, 0.35 * sin(PI * u), 0)
			if i > 0 and i < 12:
				q += side * randf_range(-wild, wild) * (1.0 + k) + Vector3(0, randf_range(-wild, wild), 0)
			line.append(q)
		_ribbon(world, line, 0.030 if k == 0 else 0.013, Color(1.6, 1.6, 1.6) + tint * 1.6, 0.0, false, 0.26)
		if k == 0:
			_ribbon(world, line, 0.30, tint, 0.0, true, 0.26)
