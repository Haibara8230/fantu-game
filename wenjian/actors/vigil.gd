class_name Vigil
extends Node3D
## 守灯: a lamp that nobody watched. It burns until morning or until those who come for it have put it out. It cannot do anything itself.

signal out

const TALL := 1.75
const WARM := Color(1.0, 0.62, 0.28)

var fight: Fight
var full := 20.0
var life := 20.0            # in blows of ordinary strength
var alight := true
var hit := 9.0              # seconds since it was last struck
var _flame: MeshInstance3D
var _light: OmniLight3D
var _sparks: GPUParticles3D
var _k := 0.0               # how high the flame stands now
var _base: Node3D


static func light(f: Fight, at: Vector3, strength: float) -> Vigil:
	var v := Vigil.new()
	v.fight = f
	v.full = strength
	v.life = strength
	f.world.add_child(v)
	v.global_position = at
	v._build()
	return v


func _build() -> void:
	var w: Node3D = fight.world
	_base = w.prop("vigil", w.ground.to_local(global_position), TALL, 20.0, Color(1.05, 1.0, 0.92), 0.36)
	var top := TALL * 0.90
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for q: Array in [[0.0, 0.52, 0.62, 1.0, 0.13], [-0.11, 0.26, 0.34, 0.7, 0.52], [0.12, 0.24, 0.30, 0.7, 0.83]]:
		var x: float = q[0]
		var half: float = q[1] * 0.5
		for c: Array in [[-1, 0], [1, 0], [1, 1], [-1, 0], [1, 1], [-1, 1]]:
			st.set_color(Color(q[3], q[4], 0))
			st.set_uv(Vector2(c[0] * 0.5 + 0.5, 1.0 - c[1]))
			st.add_vertex(Vector3(x + c[0] * half, c[1] * float(q[2]), 0))
	var m := ShaderMaterial.new()
	m.shader = load("res://fx/flame.gdshader")
	_flame = MeshInstance3D.new()
	_flame.mesh = st.commit()
	_flame.material_override = m
	_flame.position.y = top
	_flame.extra_cull_margin = 1.0
	_flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_flame)
	_light = OmniLight3D.new()
	_light.light_color = WARM
	_light.omni_range = 9.5
	_light.omni_attenuation = 1.1
	_light.light_specular = 0.4
	_light.position = Vector3(0, top + 0.75, 0.35)
	add_child(_light)
	_sparks = w.motes(global_position + Vector3(0, top + 0.2, 0), Color(1.0, 0.55, 0.16), 16, 2.2, 0.035, Vector2(0.4, 1.0), 0.10)


func share() -> float:
	return clampf(life / full, 0.0, 1.0)


func struck(power: float, from: Vector3) -> void:
	if not alight:
		return
	life -= power
	hit = 0.0
	var way := global_position - from
	way.y = 0.0
	Fx.burst(fight.world, global_position + Vector3(0, TALL * 0.8, 0), Color(2.4, 1.1, 0.3), 12, 3.4, 0.5, 0.05, way.normalized() + Vector3.UP, 50)
	fight.snd.play("clang", -12.0, 0.75)
	if life <= 0.0:
		life = 0.0
		alight = false
		_sparks.emitting = false
		Fx.burst(fight.world, global_position + Vector3(0, TALL, 0), Color(0.40, 0.40, 0.44), 40, 1.6, 1.8, 0.16, Vector3.UP, 40, 0.6)
		fight.snd.play("fire", -2.0, 0.55)
		out.emit()


## Morning: everything that came in the dark is burnt away by one breath of light.
func dawn() -> void:
	var at := global_position + Vector3(0, TALL, 0)
	Fx.light(fight.world, at, Color(1.0, 0.78, 0.45), 9.0, 14.0, 1.2)
	Fx.star(fight.world, at, Color(2.6, 1.8, 0.8), 4.0, 0.5)
	Fx.burst(fight.world, at, Color(2.4, 1.4, 0.4), 90, 9.0, 1.1, 0.07, Vector3.UP, 180, -1.0)
	fight.snd.play("bell", -2.0, 0.9)
	fight.shake(0.12)


func _process(delta: float) -> void:
	hit += delta
	_k = move_toward(_k, (0.45 + 0.55 * share()) if alight else 0.0, delta * (0.9 if alight else 4.0))
	var low := 1.0 - 0.45 * exp(-hit * 5.0)
	_flame.scale = Vector3.ONE * maxf(0.001, _k * low * 1.15)
	_flame.visible = _k > 0.01
	# the lower it is, the less steady
	var t := Time.get_ticks_msec() * 0.001
	var shiver := 0.05 * sin(t * 8.0) + (1.0 - share()) * 0.16 * sin(t * 21.0) * sin(t * 3.3)
	_light.light_energy = (4.2 if fight.world is Snow else 6.5) * _k * low * (1.0 + shiver)
