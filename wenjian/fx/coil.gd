class_name Coil
extends Node3D
## Golden rope: a length of it flung from one place to another, and the turns of it that hold somebody.

static var _mat: StandardMaterial3D

var _who: Foe
var _t := 0.0


static func gold() -> StandardMaterial3D:
	if _mat == null:
		_mat = StandardMaterial3D.new()
		_mat.albedo_color = Color(0.95, 0.68, 0.22)
		_mat.metallic = 0.75
		_mat.roughness = 0.32
		_mat.emission_enabled = true
		_mat.emission = Color(1.0, 0.62, 0.15)
		_mat.emission_energy_multiplier = 1.5
	return _mat


## One throw, sagging a little, gone in a moment.
static func run(world: Node3D, a: Vector3, b: Vector3) -> void:
	var n := 14
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var c := CylinderMesh.new()
	c.top_radius = 0.028
	c.bottom_radius = 0.028
	c.height = 1.0
	c.radial_segments = 6
	c.rings = 1
	c.material = gold()
	mm.mesh = c
	mm.instance_count = n
	var side := (b - a).cross(Vector3.UP).normalized() * 0.16
	var at := func(u: float) -> Vector3: return a.lerp(b, u) + side * sin(u * TAU * 1.5) * sin(u * PI) + Vector3(0, 0.35 * sin(u * PI), 0)
	for i in n:
		var p: Vector3 = at.call(float(i) / n)
		var q: Vector3 = at.call(float(i + 1) / n)
		var d := q - p
		if d.length() < 0.001:
			d = Vector3(0, 0.001, 0)
		mm.set_instance_transform(i, Transform3D(Basis(Quaternion(Vector3.UP, d.normalized())) * Basis.from_scale(Vector3(1, d.length() * 1.06, 1)), (p + q) * 0.5))
	var m := MultiMeshInstance3D.new()
	m.multimesh = mm
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.add_child(m)
	var t := m.create_tween()
	t.tween_interval(0.16)
	t.tween_property(m, "transparency", 1.0, 0.28)
	t.tween_callback(m.queue_free)
	for i in 5:
		Fx.burst(world, at.call(i / 4.0), Color(2.0, 1.3, 0.4), 4, 1.2, 0.4, 0.04)


## Three turns round somebody, for as long as he is held.
static func tie(f: Foe) -> void:
	var c := Coil.new()
	c._who = f
	f.add_child(c)


func _ready() -> void:
	var r := maxf(0.30, float(_who.data.radius) * 0.95)
	var high := float(_who.data.tall)
	for i in 3:
		var tor := TorusMesh.new()
		tor.inner_radius = r - 0.028
		tor.outer_radius = r + 0.028
		tor.rings = 28
		tor.ring_segments = 6
		tor.material = gold()
		var m := MeshInstance3D.new()
		m.mesh = tor
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.position.y = high * (0.36 + 0.13 * i)
		m.rotation = Vector3(0.20 * (1.0 if i % 2 == 0 else -1.0), i * 1.3, 0.12)
		add_child(m)


func _process(delta: float) -> void:
	_t += delta
	var gone := not is_instance_valid(_who) or _who.dead or _who.bound <= 0.0
	scale = Vector3.ONE * (1.0 + 0.9 * (1.0 - smoothstep(0.0, 0.14, _t)))
	rotation.y += delta * 0.7
	if gone:
		Fx.burst(_who.fight.world, _who.chest(), Color(2.0, 1.3, 0.4), 14, 2.4, 0.5, 0.04)
		queue_free()
