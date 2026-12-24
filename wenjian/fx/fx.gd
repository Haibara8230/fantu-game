class_name Fx
## Short-lived light, dust and marks. Every function puts something into the world that cleans itself up.

static var _dot: Texture2D
static var _noise: Texture2D


static func dot() -> Texture2D:
	if _dot == null:
		_dot = load("res://art/dot.png")
	return _dot


static func noise() -> Texture2D:
	if _noise == null:
		_noise = load("res://art/cloud.png")
	return _noise


## Sparks thrown from a point.
static func burst(world: Node3D, at: Vector3, colour: Color, count := 18, speed := 4.0, life := 0.45, size := 0.05, dir := Vector3.UP, spread := 80.0, gravity := -6.0) -> void:
	var p := GPUParticles3D.new()
	p.amount = count
	p.lifetime = life
	p.one_shot = true
	p.explosiveness = 0.95
	var pm := ParticleProcessMaterial.new()
	pm.direction = dir
	pm.spread = spread
	pm.initial_velocity_min = speed * 0.35
	pm.initial_velocity_max = speed
	pm.gravity = Vector3(0, gravity, 0)
	pm.damping_min = 2.0
	pm.damping_max = 5.0
	pm.scale_min = 0.4
	pm.scale_max = 1.3
	pm.color_ramp = _fade()
	p.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2.ONE * size
	q.material = glow_mat(colour)
	p.draw_pass_1 = q
	world.add_child(p)
	p.global_position = at
	p.emitting = true
	_end(p, life + 0.3)


## Pale dust that rolls out along the ground.
static func dust(world: Node3D, at: Vector3, count := 10, size := 0.7, speed := 1.6) -> void:
	var p := GPUParticles3D.new()
	p.amount = count
	p.lifetime = 0.9
	p.one_shot = true
	p.explosiveness = 0.9
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3.UP
	pm.spread = 85
	pm.flatness = 0.8
	pm.initial_velocity_min = speed * 0.4
	pm.initial_velocity_max = speed
	pm.gravity = Vector3(0, 0.25, 0)
	pm.damping_min = 1.5
	pm.damping_max = 2.5
	pm.scale_min = 0.6
	pm.scale_max = 1.4
	pm.angle_min = 0
	pm.angle_max = 360
	pm.color_ramp = _fade()
	p.process_material = pm
	var m := StandardMaterial3D.new()
	m.albedo_texture = dot()
	m.albedo_color = Color(0.40, 0.44, 0.50, 0.17)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.proximity_fade_enabled = true
	m.proximity_fade_distance = 0.3
	var q := QuadMesh.new()
	q.size = Vector2.ONE * size
	q.material = m
	p.draw_pass_1 = q
	world.add_child(p)
	p.global_position = at + Vector3(0, 0.12, 0)
	p.emitting = true
	_end(p, 1.3)


## The star that shows where a blow landed.
static func star(world: Node3D, at: Vector3, colour: Color, size := 1.0, life := 0.14) -> void:
	for k in 2:
		var m := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(1.9, 0.10) * size if k == 0 else Vector2(0.75, 0.75) * size
		var mat := glow_mat(colour)
		mat.billboard_mode = BaseMaterial3D.BILLBOARD_DISABLED
		mat.no_depth_test = true
		q.material = mat
		m.mesh = q
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		world.add_child(m)
		m.global_position = at
		var cam := world.get_viewport().get_camera_3d()
		if cam:
			m.global_basis = cam.global_basis * Basis(Vector3.BACK, randf_range(-0.9, 0.9))
		var t := m.create_tween().set_parallel()
		t.tween_property(m, "scale", Vector3(1.5, 0.2, 1) if k == 0 else Vector3.ONE * 0.3, life).set_ease(Tween.EASE_IN)
		t.tween_property(mat, "albedo_color", Color(colour, 0.0), life)
		t.chain().tween_callback(m.queue_free)
	light(world, at, colour, 3.0 * size, 3.2, life * 1.6)


static func light(world: Node3D, at: Vector3, colour: Color, energy: float, reach: float, life: float) -> void:
	var l := OmniLight3D.new()
	l.light_color = Color(colour.r, colour.g, colour.b) / maxf(1.0, maxf(colour.r, maxf(colour.g, colour.b)))
	l.light_energy = energy * (world.gleam if world is Stage else 1.0)
	l.omni_range = reach
	l.light_volumetric_fog_energy = 0.2
	world.add_child(l)
	l.global_position = at + Vector3(0, 0.25, 0)
	var t := l.create_tween()
	t.tween_property(l, "light_energy", 0.0, life)
	t.tween_callback(l.queue_free)


## A mark on the ground that warns, then vanishes. Returns it so that its owner can move or end it.
static func warn(world: Node3D, at: Vector3, size: Vector2, seconds: float, lane := false, heading := 0.0, tint := Color(0.95, 0.045, 0.02)) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var p := PlaneMesh.new()
	p.size = size
	m.mesh = p
	var s := ShaderMaterial.new()
	s.shader = load("res://fx/ring.gdshader")
	s.set_shader_parameter("noise", noise())
	s.set_shader_parameter("shape", 1 if lane else 0)
	s.set_shader_parameter("tint", tint)
	m.material_override = s
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.add_child(m)
	m.global_position = Vector3(at.x, 0.02, at.z)
	if lane:
		# the lane starts at `at`; its far end lies toward the heading
		m.rotation.y = heading + PI
		m.global_position += Vector3(sin(heading), 0, cos(heading)) * size.y * 0.5
	var t := m.create_tween()
	t.tween_method(func(v: float) -> void: s.set_shader_parameter("fill", v), 0.0, 1.0, seconds)
	t.tween_method(func(v: float) -> void: s.set_shader_parameter("fade", v), 1.0, 0.0, 0.18)
	t.tween_callback(m.queue_free)
	return m


## A blade of light. Its point looks along -Y of the node, so a node with no turn is a sword falling straight down.
static func blade(world: Node3D, length := 1.5, tint := Color(0.16, 0.72, 0.90)) -> Node3D:
	var n := Node3D.new()
	var s := ShaderMaterial.new()
	s.shader = load("res://fx/sword.gdshader")
	s.set_shader_parameter("tint", tint)
	for k in 2:
		var q := QuadMesh.new()
		q.size = Vector2(length * 0.20, length * 2.0)
		var m := MeshInstance3D.new()
		m.mesh = q
		m.material_override = s
		m.position.y = length
		m.basis = Basis(Vector3.UP, PI * 0.5 * k) * Basis(Vector3.BACK, PI)
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.add_child(m)
	n.set_meta("mat", s)
	world.add_child(n)
	return n


## A fire that stands where it is, `size` wide and tall, turned to the eye. `wide` is how broad its foot is in that.
static func blaze(size: Vector2, wide := 0.62, quick := 1.0) -> MeshInstance3D:
	var q := QuadMesh.new()
	q.size = size
	q.center_offset = Vector3(0, size.y * 0.5, 0)
	var s := ShaderMaterial.new()
	s.shader = load("res://fx/blaze.gdshader")
	s.set_shader_parameter("noise", noise())
	s.set_shader_parameter("wide", wide)
	s.set_shader_parameter("quick", quick)
	s.set_shader_parameter("beat", randf() * 9.0)
	var m := MeshInstance3D.new()
	m.mesh = q
	m.material_override = s
	m.extra_cull_margin = 1.0
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return m


static func glow_mat(colour: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = dot()
	m.albedo_color = colour
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.disable_fog = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	return m


static func _fade() -> GradientTexture1D:
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.8), Color(1, 1, 1, 0)])
	g.offsets = PackedFloat32Array([0, 0.4, 1])
	var t := GradientTexture1D.new()
	t.gradient = g
	return t


static func _end(n: Node, seconds: float) -> void:
	var t := n.create_tween()
	t.tween_interval(seconds)
	t.tween_callback(n.queue_free)
