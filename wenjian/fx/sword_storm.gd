class_name SwordStorm
extends Node3D
## 万剑归宗: a ring of light opens on the stone, and swords come down inside it.

var fight: Fight
var move: Dictionary
var _t := 0.0
var _next := 0
var _air: Array = []        # [blade, landing place, time left]


func _ready() -> void:
	var r: float = move.radius
	Fx.warn(fight.world, global_position, Vector2.ONE * r * 2.1, 0.5, false, 0.0, Color(0.10, 0.62, 0.85))
	fight.snd.play("bell", -4.0)
	fight.world.surge = 1.0


func _process(delta: float) -> void:
	_t += delta
	var n: int = move.count
	fight.world.surge = maxf(fight.world.surge, 1.0 if _next < n else 0.0)
	while _next < n and _t > 0.42 + _next * 0.052:
		var a := _next * 2.399963
		var rr: float = float(move.radius) * 0.92 * sqrt((_next + 0.5) / n)
		var at := global_position + Vector3(sin(a) * rr, 0, cos(a) * rr)
		var b := Fx.blade(fight.world, 1.15)
		b.global_position = at + Vector3(-0.9, 9.0, -0.5)
		b.rotation = Vector3(randf_range(-0.06, 0.06), randf() * TAU, 0.10)
		_air.append([b, at, 0.17])
		_next += 1
		if _next % 4 == 0:
			fight.snd.play("whoosh", -8.0, 1.3)
	for q: Array in _air.duplicate():
		var b: Node3D = q[0]
		q[2] -= delta
		if q[2] > 0.0:
			b.global_position = b.global_position.lerp(q[1], minf(1.0, delta / (q[2] + delta)))
		else:
			_air.erase(q)
			b.global_position = q[1] + Vector3(0, -0.12, 0)
			_strike(b, q[1])
	if _next >= n and _air.is_empty():
		queue_free()


func _strike(b: Node3D, at: Vector3) -> void:
	fight.around(at, 0.95, move.power, move.push)
	Fx.burst(fight.world, at + Vector3(0, 0.08, 0), Color(0.8, 1.9, 2.2), 12, 4.5, 0.35, 0.05, Vector3.UP, 60)
	Fx.light(fight.world, at, Color(0.4, 0.9, 1.0), 2.4, 3.0, 0.22)
	Fx.dust(fight.world, at, 4, 0.6, 1.6)
	fight.snd.play("rock", -9.0, 1.1)
	fight.shake(0.06)
	var m: ShaderMaterial = b.get_meta("mat")
	m.set_shader_parameter("tail", 0.0)
	var t := b.create_tween()
	t.tween_interval(0.35)
	t.tween_method(func(v: float) -> void: m.set_shader_parameter("power", v), 1.0, 0.0, 0.45)
	t.tween_callback(b.queue_free)
