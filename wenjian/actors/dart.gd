class_name Dart
extends Orb
## A crossbow bolt: quick, straight, and a sword can knock it down.

const SPEED := 15.0

var silver := false         # a needle instead of a bolt


static func shoot(f: Fight, who: Foe, at: Vector3, heading: float, speed := SPEED, needle := false) -> void:
	var o := Dart.new()
	o.fight = f
	o.owner_foe = who
	o.vel = Vector3(sin(heading), 0, cos(heading)) * speed
	o.silver = needle
	f.world.add_child(o)
	o.global_position = at
	o.rotation.y = heading
	f.orbs.append(o)


func _ready() -> void:
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.20, 0.13, 0.08)
	if silver:
		wood.albedo_color = Color(0.85, 0.88, 0.95)
		wood.metallic = 0.8
		wood.roughness = 0.25
	_part(0.012, 0.012, 0.62, 0.0, wood)
	var iron := StandardMaterial3D.new()
	iron.albedo_color = Color(0.75, 0.62, 0.45)
	iron.metallic = 0.7
	iron.roughness = 0.35
	iron.emission_enabled = true
	iron.emission = Color(1.0, 0.45, 0.12)
	iron.emission_energy_multiplier = 1.6
	if silver:
		iron.emission = Color(0.9, 0.95, 1.0)
	_part(0.0, 0.034, 0.13, 0.36, iron)
	# the air it leaves behind
	var q := QuadMesh.new()
	q.size = Vector2(0.09, 1.7)
	var glow := Fx.glow_mat(Color(0.9, 0.16, 0.12) if silver else Color(1.1, 0.55, 0.20))
	glow.billboard_mode = BaseMaterial3D.BILLBOARD_DISABLED
	glow.cull_mode = BaseMaterial3D.CULL_DISABLED
	q.material = glow
	for a: float in [0.0, PI * 0.5]:
		var m := MeshInstance3D.new()
		m.mesh = q
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.basis = Basis(Vector3.BACK, a) * Basis(Vector3.RIGHT, PI * 0.5)
		m.position.z = -0.7
		add_child(m)


func _part(top: float, foot: float, length: float, at: float, m: Material) -> void:
	var c := CylinderMesh.new()
	c.top_radius = top
	c.bottom_radius = foot
	c.height = length
	c.radial_segments = 6
	c.material = m
	var mi := MeshInstance3D.new()
	mi.mesh = c
	mi.rotation.x = PI * 0.5
	mi.position.z = at
	add_child(mi)


func burst() -> void:
	Fx.burst(fight.world, global_position, Color(1.6, 0.8, 0.3), 9, 3.0, 0.3, 0.04)
	fight.snd.play("shard", -14.0, 1.7)
	fight.orbs.erase(self)
	queue_free()
