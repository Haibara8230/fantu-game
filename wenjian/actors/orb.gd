class_name Orb
extends Node3D
## A slow ball of blood light. A sword can cut it.

var fight: Fight
var owner_foe: Foe
var vel := Vector3.ZERO
var life := 0.0
var cold := false           # a blade of snow instead of blood


static func throw(f: Fight, who: Foe, at: Vector3, heading: float, speed: float, snow := false) -> void:
	var o := Orb.new()
	o.fight = f
	o.owner_foe = who
	o.cold = snow
	o.vel = Vector3(sin(heading), 0, cos(heading)) * speed
	f.world.add_child(o)
	o.global_position = at
	f.orbs.append(o)


func _ready() -> void:
	var s := SphereMesh.new()
	s.radius = 0.19
	s.height = 0.38
	var m := ShaderMaterial.new()
	m.shader = load("res://fx/orb.gdshader")
	m.set_shader_parameter("noise", Fx.noise())
	if cold:
		m.set_shader_parameter("cold", 1.0)
	s.material = m
	var mi := MeshInstance3D.new()
	mi.mesh = s
	add_child(mi)
	var l := OmniLight3D.new()
	l.light_color = Color(0.6, 0.85, 1.0) if cold else Color(1.0, 0.16, 0.08)
	l.light_energy = 1.6 * float(fight.world.gleam)
	l.omni_range = 2.6
	add_child(l)
	var p := GPUParticles3D.new()
	p.amount = 26
	p.lifetime = 0.55
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = 0.12
	pm.gravity = Vector3(0, 0.5, 0)
	pm.initial_velocity_max = 0.3
	pm.scale_min = 0.3
	pm.scale_max = 1.0
	pm.color_ramp = Fx._fade()
	p.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2.ONE * 0.22
	q.material = Fx.glow_mat(Color(0.5, 0.8, 1.1) if cold else Color(1.3, 0.09, 0.05))
	p.draw_pass_1 = q
	add_child(p)


func _process(delta: float) -> void:
	life += delta
	position += vel * delta
	var d := fight.hero.position - position
	if Vector2(d.x, d.z).length() < 0.48 and fight.hurt_hero(owner_foe, 0.8, position):
		burst()
	elif life > 2.6 or fight.world.blocked(position):
		burst()


func burst() -> void:
	Fx.burst(fight.world, global_position, Color(1.0, 1.7, 2.3) if cold else Color(2.4, 0.2, 0.1), 18, 3.2, 0.4, 0.06)
	Fx.light(fight.world, global_position, Color(0.6, 0.85, 1.0) if cold else Color(1, 0.2, 0.1), 2.0, 2.6, 0.2)
	fight.orbs.erase(self)
	queue_free()
