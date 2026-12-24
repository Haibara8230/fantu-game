class_name Slit
## A straight cut left hanging in the air: thin as a hair, widest in the middle.

static func open(world: Node3D, a: Vector3, b: Vector3, wide: float) -> void:
	var cam := world.get_viewport().get_camera_3d()
	var side := (b - a).cross(cam.global_basis.z).normalized() if cam else Vector3.UP
	for k in 2:
		var im := ImmediateMesh.new()
		var m := MeshInstance3D.new()
		m.mesh = im
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		mat.disable_fog = true
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mat.albedo_color = Color(1.6, 2.4, 2.6) if k == 0 else Color(0.10, 0.50, 0.62)
		m.material_override = mat
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		world.add_child(m)
		var w := wide * (0.22 if k == 0 else 1.0)
		im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		for i in 17:
			var u := i / 16.0
			var q := a.lerp(b, u)
			var h := w * pow(sin(PI * u), 0.6) * 0.5
			im.surface_add_vertex(q - side * h)
			im.surface_add_vertex(q + side * h)
		im.surface_end()
		var t := m.create_tween()
		t.tween_property(mat, "albedo_color", Color(0, 0, 0), 0.34).set_ease(Tween.EASE_IN)
		t.tween_callback(m.queue_free)
	Fx.light(world, (a + b) * 0.5, Color(0.4, 0.9, 1.0), 3.0, a.distance_to(b), 0.25)
