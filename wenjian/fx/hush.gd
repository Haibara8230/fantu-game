class_name Hush
extends Node3D
## 雪落无声: for a while it snows round the hero. Whoever stands in it slows down, and now and then a sword of ice finds them.

var fight: Fight
var radius := 5.4
var power := 0.42
var life := 8.0
var _t := 0.0
var _next := 0.4
var _air: Array = []        # [blade, foe, place, time left]
var _snow: GPUParticles3D
var _ring: ShaderMaterial


func _ready() -> void:
	_snow = GPUParticles3D.new()
	_snow.amount = 260
	_snow.lifetime = 2.2
	_snow.local_coords = false
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
	pm.emission_ring_axis = Vector3.UP
	pm.emission_ring_radius = radius
	pm.emission_ring_inner_radius = 0.0
	pm.emission_ring_height = 0.6
	pm.direction = Vector3(0.2, -1, 0)
	pm.spread = 10.0
	pm.initial_velocity_min = 1.2
	pm.initial_velocity_max = 2.2
	pm.gravity = Vector3.ZERO
	pm.color_ramp = Fx._fade()
	pm.scale_min = 0.5
	pm.scale_max = 1.4
	_snow.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2.ONE * 0.09
	q.material = Fx.glow_mat(Color(0.9, 1.3, 1.7))
	_snow.draw_pass_1 = q
	_snow.position.y = 3.6
	_snow.visibility_aabb = AABB(Vector3(-8, -5, -8), Vector3(16, 7, 16))
	add_child(_snow)
	var p := PlaneMesh.new()
	p.size = Vector2.ONE * radius * 2.0
	var m := MeshInstance3D.new()
	m.mesh = p
	_ring = ShaderMaterial.new()
	_ring.shader = load("res://fx/nova.gdshader")
	_ring.set_shader_parameter("noise", Fx.noise())
	_ring.set_shader_parameter("tint", Vector3(0.05, 0.13, 0.22))
	_ring.set_shader_parameter("edge", Vector3(0.35, 0.60, 0.85))
	m.material_override = _ring
	m.position.y = 0.04
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	fight.snd.play("bell", -4.0, 1.4)


func _process(delta: float) -> void:
	_t += delta
	position = fight.hero.position
	var a := smoothstep(0.0, 0.5, _t) * (1.0 - smoothstep(life - 0.6, life, _t))
	_ring.set_shader_parameter("grow", smoothstep(0.0, 0.6, _t))
	_ring.set_shader_parameter("fade", a)
	_snow.emitting = _t < life - 1.0
	var inside := fight.foes.filter(func(f: Foe) -> bool: return is_instance_valid(f) and not f.dead and Vector2(f.position.x - position.x, f.position.z - position.z).length() < radius + float(f.data.radius))
	for f: Foe in inside:
		f.chill = maxf(f.chill, 0.4)
	if _t > _next and _t < life - 0.3 and not inside.is_empty():
		_next = _t + 0.36
		var f: Foe = inside.pick_random()
		var b := Fx.blade(fight.world, 0.85, Color(0.35, 0.62, 0.95))
		b.global_position = f.position + Vector3(-0.6, 7.0, -0.4)
		b.rotation.y = randf() * TAU
		_air.append([b, f, f.position, 0.20])
	for q: Array in _air.duplicate():
		q[3] -= delta
		if is_instance_valid(q[1]):
			q[2] = (q[1] as Foe).position
		if q[3] > 0.0:
			q[0].global_position = q[0].global_position.lerp(q[2], minf(1.0, delta / (q[3] + delta)))
			continue
		_air.erase(q)
		q[0].queue_free()
		if is_instance_valid(q[1]):
			fight.strike(q[1], power, 0.3)
		Fx.burst(fight.world, q[2] + Vector3(0, 0.4, 0), Color(1.0, 1.6, 2.2), 14, 4.0, 0.45, 0.05, Vector3.UP, 80)
		fight.snd.play("shard", -11.0, 1.3)
	if _t > life or fight.hero.dead:
		for q: Array in _air:
			q[0].queue_free()
		queue_free()
