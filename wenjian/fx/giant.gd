class_name Giant
extends Node3D
## 天外一剑: one sword, very large, that comes down slowly and all at once.

const WAIT := 0.85

var fight: Fight
var radius := 2.7
var power := 9.0
var _t := 0.0
var _done := false
var _blade: Node3D
var _tint := Color(0.85, 0.62, 0.22)


func _ready() -> void:
	_blade = Fx.blade(fight.world, 3.4, _tint)
	_blade.global_position = global_position + Vector3(-2.2, 15.0, -3.0)
	_blade.rotation = Vector3(0.05, 0.5, 0.06)
	_blade.scale = Vector3(1.9, 1.0, 1.9)
	Fx.warn(fight.world, global_position, Vector2.ONE * radius * 2.0, WAIT, false, 0.0, Color(0.95, 0.70, 0.22))
	fight.snd.play("bell", -2.0, 0.6)


func _process(delta: float) -> void:
	_t += delta
	var u := clampf(_t / WAIT, 0.0, 1.0)
	if not _done:
		# hangs, then drops
		var y := lerpf(15.0, 8.5, smoothstep(0.0, 0.6, u)) if u < 0.72 else lerpf(8.5, 0.0, pow((u - 0.72) / 0.28, 2.0))
		_blade.global_position = global_position + Vector3(-2.2, 0, -3.0) * (y / 15.0) + Vector3(0, y - 0.5, 0)
	if u >= 1.0 and not _done:
		_done = true
		fight.around(global_position, radius, power, 5.0)
		var n := Nova.at(fight, global_position, radius * 2.1, power * 0.22, 6.0)
		n.seconds = 0.45
		n.tint = Color(0.75, 0.42, 0.10)
		n.edge = Color(1.4, 1.1, 0.6)
		for i in 9:
			var a := TAU * i / 9.0 + 0.2
			var at := global_position + Vector3(sin(a), 0, cos(a)) * radius * 0.72
			Fx.burst(fight.world, at, Color(2.2, 1.5, 0.6), 14, 7.0, 0.7, 0.07, Vector3(sin(a) * 0.5, 1, cos(a) * 0.5), 22, -9.0)
		Fx.burst(fight.world, global_position + Vector3(0, 0.3, 0), Color(2.6, 2.0, 1.0), 90, 10.0, 0.9, 0.09, Vector3.UP, 75, -8.0)
		Fx.dust(fight.world, global_position, 22, 1.6, 4.5)
		Fx.light(fight.world, global_position, Color(1.0, 0.78, 0.35), 11.0, 10.0, 0.6)
		fight.snd.play("boom", 2.0, 0.6)
		fight.snd.play("rock", 0.0, 0.6)
		fight.shake(0.34)
		fight.stop(0.09)
		var m: ShaderMaterial = _blade.get_meta("mat")
		m.set_shader_parameter("tail", 0.0)
		var t := _blade.create_tween()
		t.tween_interval(0.7)
		t.tween_method(func(v: float) -> void: m.set_shader_parameter("power", v), 1.0, 0.0, 0.8)
		t.tween_callback(_blade.queue_free)
	if _t > WAIT + 0.2:
		queue_free()


func _exit_tree() -> void:
	if not _done and is_instance_valid(_blade):
		_blade.queue_free()
