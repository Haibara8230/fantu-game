class_name Campfire
extends Node3D
## A small fire inside a ring of stones. It catches, and then it lasts as long as anyone sits by it.

var _light: OmniLight3D
var _fire: MeshInstance3D
var _w: Stage
var _mate: Mate
var _heard := ""
var _k := 0.0
var _power := 4.6


static func light(w: Stage, at: Vector3) -> Campfire:
	var c := Campfire.new()
	w.add_child(c)
	c.global_position = at
	c._build(w)
	w.solids.append(Vector3(at.x, at.z, 0.45))
	return c


func _build(w: Stage) -> void:
	_w = w
	_power = 2.4 if w is Snow else 4.6
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i in 9:
		var a := TAU * i / 9.0 + rng.randf_range(-0.1, 0.1)
		var s := rng.randf_range(0.8, 1.25)
		var m := w.block(Vector3(0.20, 0.13, 0.15) * s, Vector3(sin(a), 0, cos(a)) * 0.42 + Vector3(0, 0.04, 0), w.stone(Color(0.40, 0.37, 0.36), 0.8), self, 0.045)
		m.rotation = Vector3(rng.randf_range(-0.2, 0.2), a + rng.randf_range(-0.3, 0.3), rng.randf_range(-0.2, 0.2))
	var bark := StandardMaterial3D.new()
	bark.albedo_texture = w._tex("plank_c.jpg")
	bark.albedo_color = Color(0.15, 0.10, 0.075)
	bark.roughness = 0.95
	bark.emission_enabled = true
	bark.emission = Color(0.16, 0.025, 0.0)
	for i in 6:
		var c := CylinderMesh.new()
		c.top_radius = 0.028
		c.bottom_radius = 0.042
		c.height = 0.52
		c.radial_segments = 7
		var m := MeshInstance3D.new()
		m.mesh = c
		m.material_override = bark
		var a := TAU * i / 6.0 + 0.3
		# leaning together over the middle
		var top := Vector3(-sin(a) * 0.05, 0.36, -cos(a) * 0.05)
		var foot := Vector3(sin(a) * 0.27, 0.02, cos(a) * 0.27)
		m.position = (top + foot) * 0.5
		m.quaternion = Quaternion(Vector3.UP, (top - foot).normalized())
		add_child(m)
	_fire = Fx.blaze(Vector2(0.80, 0.84), 0.66, 0.9)
	_fire.position.y = 0.10
	add_child(_fire)
	_light = OmniLight3D.new()
	_light.light_color = Color(1.0, 0.56, 0.22)
	_light.omni_range = 7.5
	_light.omni_attenuation = 1.1
	_light.light_specular = 0.4
	_light.shadow_enabled = true
	_light.shadow_blur = 1.6
	_light.position = Vector3(0, 0.95, 0)
	add_child(_light)
	w.motes(global_position + Vector3(0, 0.5, 0), Color(1.6, 0.62, 0.18), 22, 2.8, 0.035, Vector2(0.5, 1.3), 0.16)
	w.motes(global_position + Vector3(0, 1.0, 0), Color(0.085, 0.08, 0.085), 12, 4.0, 0.7, Vector2(0.35, 0.7), 0.10)


## Everyone has his own way of sitting there, and what is said by the fire may change it.
func seat(m: Mate) -> void:
	_mate = m
	var at := Vector3(1.05, 0, -0.42)
	var by := global_position
	if m.id == "umb" and not "umb_f0" in Me.d.mates.said:
		at = Vector3(1.75, 0, -0.95)                  # where the light hardly reaches, with his back to it
		by = global_position + Vector3(6.0, 0, -4.0)
	m.position = _w.hold_in(global_position + at, 0.35)
	m.facing = atan2(by.x - m.position.x, by.z - m.position.z)
	m.sit_down(by)


func _listen() -> void:
	var now: String = _w.talk.node
	if now == _heard or not is_instance_valid(_mate):
		return
	var was := _heard
	_heard = now
	if was == "umb_f0":                               # half a step nearer
		var t := _mate.create_tween()
		t.tween_property(_mate, "position", _w.hold_in(global_position + Vector3(1.45, 0, -0.72), 0.35), 1.2).set_trans(Tween.TRANS_SINE)
	elif was == "umb_f2":                             # to his left, where his father used to walk
		var round_: Array[Vector3] = []
		for p: Vector3 in [Vector3(1.0, 0, -1.3), Vector3(0.1, 0, -1.55), Vector3(-0.85, 0, -1.40)]:
			round_.append(_w.hold_in(global_position + p, 0.35))
		_mate.move_over(round_, global_position)


func _process(delta: float) -> void:
	_listen()
	_k = move_toward(_k, 1.0, delta * 0.8)
	var t := Time.get_ticks_msec() * 0.001
	_fire.scale = Vector3.ONE * maxf(0.01, smoothstep(0.0, 1.0, _k))
	_light.light_energy = _power * _k * (1.0 + 0.10 * sin(t * 9.0) + 0.06 * sin(t * 23.0))
