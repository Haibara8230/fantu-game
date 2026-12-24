class_name Loot
extends Node3D
## Something left behind: a pillar of light in the colour of its worth, which comes to the hero by itself.

const REST := 0.9

var fight: Fight
var item: Dictionary
var _t := 0.0
var _beam: ShaderMaterial
var _gem: MeshInstance3D
var _light: OmniLight3D


static func drop(f: Fight, it: Dictionary, at: Vector3) -> void:
	var l := Loot.new()
	l.fight = f
	l.item = it
	f.world.add_child(l)
	l.global_position = Vector3(at.x, 0.0, at.z)


func _ready() -> void:
	var c: Color = Boons.TINT[item.grade]
	var high := 1.6 + 0.5 * float(item.grade)
	for i in 2:
		var q := QuadMesh.new()
		q.size = Vector2(0.55, high)
		var m := MeshInstance3D.new()
		m.mesh = q
		if _beam == null:
			_beam = ShaderMaterial.new()
			_beam.shader = load("res://fx/beam.gdshader")
			_beam.set_shader_parameter("tint", c)
			_beam.set_shader_parameter("noise", Fx.noise())
		m.material_override = _beam
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.position.y = high * 0.5
		m.rotation.y = PI * 0.5 * i + 0.4
		add_child(m)
	var g := PrismMesh.new()
	g.size = Vector3(0.16, 0.22, 0.16)
	var gm := StandardMaterial3D.new()
	gm.albedo_color = c
	gm.emission_enabled = true
	gm.emission = c
	gm.emission_energy_multiplier = 1.8
	g.material = gm
	_gem = MeshInstance3D.new()
	_gem.mesh = g
	_gem.position.y = 0.5
	add_child(_gem)
	_light = OmniLight3D.new()
	_light.light_color = c
	_light.light_energy = 1.6 * float(fight.world.gleam)
	_light.omni_range = 2.6
	_light.position.y = 0.6
	add_child(_light)
	Fx.burst(fight.world, global_position + Vector3(0, 0.4, 0), Color(c.r, c.g, c.b) * 2.0, 26, 3.2, 0.7, 0.05)
	fight.snd.play("bell", -14.0 + 1.5 * float(item.grade), 1.9 - 0.12 * float(item.grade))


func _process(delta: float) -> void:
	_t += delta
	_gem.rotation.y += delta * 2.6
	_gem.position.y = 0.5 + 0.08 * sin(_t * 3.0)
	_beam.set_shader_parameter("power", smoothstep(0.0, 0.25, _t) * (1.0 - smoothstep(REST, REST + 0.35, _t)))
	if _t < REST:
		return
	var to: Vector3 = fight.hero.global_position - global_position
	to.y = 0.0
	global_position += to.normalized() * minf(to.length(), (4.0 + 22.0 * (_t - REST)) * delta)
	if to.length() < 0.45:
		Me.receive(item, fight.hud)
		Fx.burst(fight.world, fight.hero.global_position + Vector3(0, 1.0, 0), (Boons.TINT[item.grade] as Color) * 2.0, 18, 2.4, 0.5, 0.05)
		fight.snd.play("shard", -8.0, 1.5)
		queue_free()


## Leaving the place before it arrived does not lose it.
func _exit_tree() -> void:
	if not is_queued_for_deletion() and _t < 900.0 and is_instance_valid(fight):
		Me.receive(item, null)
