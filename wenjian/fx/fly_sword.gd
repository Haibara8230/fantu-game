class_name FlySword
extends Node3D
## One of the swords called by 飞剑诀: hangs behind the shoulder, then finds its mark.

var fight: Fight
var mark: Foe
var spot := Vector3.ZERO    # where it waits, relative to the hero
var wait := 0.3
var heading := 0.0
var power := 0.6
var push := 1.0
var again := 0
var _vel := Vector3.ZERO
var _t := 0.0
var _loose := 0.0
var _blade: Node3D


func _ready() -> void:
	_blade = Fx.blade(self, 0.62)
	_blade.scale = Vector3.ONE * 0.01


func _process(delta: float) -> void:
	_t += delta
	var dir := Vector3(sin(heading), 0, cos(heading))
	if _t < wait:
		_blade.scale = Vector3.ONE * minf(1.0, _t * 7.0)
		global_position = global_position.lerp(fight.hero.position + spot, 1.0 - exp(-delta * 12.0))
		_point(dir + Vector3.DOWN * 0.25)
		return
	if _vel == Vector3.ZERO:
		_vel = (spot * Vector3(1, 0.3, 1)).normalized() * 5.0 + dir * 12.0
		fight.snd.play("whoosh", -10.0, 1.5)
	_loose -= delta
	if _loose > 0.0:
		pass
	elif is_instance_valid(mark) and not mark.dead:
		var to := mark.chest() - global_position
		_vel = _vel.lerp(to.normalized() * 24.0, 1.0 - exp(-delta * 11.0))
		if to.length() < 0.55:
			fight.strike(mark, power, push)
			if again <= 0:
				_end()
				return
			again -= 1
			_t = wait
			_vel = _vel.normalized().rotated(Vector3.UP, randf_range(-0.9, 0.9)) * 17.0 + Vector3.UP * 4.0
			_loose = 0.22
	else:
		mark = fight.target(global_position, heading)
		_vel = _vel.lerp((dir + Vector3.DOWN * 0.08) * 22.0, 1.0 - exp(-delta * 4.0))
	global_position += _vel * delta
	_point(_vel)
	if _t > wait + 1.1 or global_position.y < 0.05:
		if global_position.y < 0.1:
			Fx.burst(fight.world, global_position, Color(0.8, 1.9, 2.2), 8, 3.0, 0.3, 0.04)
		_end()


func _point(v: Vector3) -> void:
	var y := -v.normalized()
	var x := y.cross(Vector3.UP)
	x = Vector3.RIGHT if x.length() < 0.01 else x.normalized()
	global_basis = Basis(x, y, x.cross(y))


func _end() -> void:
	Fx.light(fight.world, global_position, Color(0.4, 0.9, 1.0), 1.6, 2.4, 0.15)
	queue_free()
