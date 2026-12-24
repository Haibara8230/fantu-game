class_name Bolt
## 引雷: a jagged line from the sky, gone in a blink.

static func fall(world: Node3D, at: Vector3) -> void:
	for k in 2:
		var im := ImmediateMesh.new()
		var m := MeshInstance3D.new()
		m.mesh = im
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mat.albedo_color = Color(3.0, 3.4, 4.5) if k == 0 else Color(0.35, 0.45, 1.0)
		m.material_override = mat
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		world.add_child(m)
		var w := 0.035 if k == 0 else 0.16
		im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		var p := at + Vector3(randf_range(-1.2, 1.2), 9.0, -0.8)
		for i in 15:
			var u := i / 14.0
			var q := p.lerp(at, u)
			if i > 0 and i < 14:
				q += Vector3(randf_range(-0.35, 0.35), 0, randf_range(-0.2, 0.2))
			im.surface_add_vertex(q - Vector3(w, 0, 0))
			im.surface_add_vertex(q + Vector3(w, 0, 0))
		im.surface_end()
		var t := m.create_tween()
		t.tween_property(mat, "albedo_color", Color(0, 0, 0), 0.22).set_ease(Tween.EASE_IN)
		t.tween_callback(m.queue_free)
	Fx.light(world, at + Vector3(0, 1, 0), Color(0.6, 0.7, 1.0), 9.0, 7.0, 0.25)
	Fx.burst(world, at + Vector3(0, 0.1, 0), Color(1.4, 1.7, 3.0), 24, 6.0, 0.4, 0.05, Vector3.UP, 70)


## 掌心雷: from one body to the next, seen from where the camera stands.
static func link(world: Node3D, a: Vector3, b: Vector3) -> void:
	var cam := world.get_viewport().get_camera_3d()
	var side := (b - a).cross(cam.global_basis.z).normalized() if cam else Vector3.UP
	for k in 3:
		var im := ImmediateMesh.new()
		var m := MeshInstance3D.new()
		m.mesh = im
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mat.albedo_color = [Color(2.6, 2.6, 4.0), Color(0.40, 0.35, 1.2), Color(1.0, 0.9, 2.2)][k]
		m.material_override = mat
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		world.add_child(m)
		var w: float = [0.030, 0.13, 0.014][k]
		var wild := a.distance_to(b) * (0.05 if k < 2 else 0.11)
		im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		var n := 12
		for i in n + 1:
			var u := float(i) / n
			var q := a.lerp(b, u) + Vector3(0, 0.35 * sin(PI * u), 0)
			if i > 0 and i < n:
				q += side * randf_range(-wild, wild) + Vector3(0, randf_range(-wild, wild), 0)
			im.surface_add_vertex(q - side * w)
			im.surface_add_vertex(q + side * w)
		im.surface_end()
		var t := m.create_tween()
		t.tween_property(mat, "albedo_color", Color(0, 0, 0), 0.26).set_ease(Tween.EASE_IN)
		t.tween_callback(m.queue_free)
