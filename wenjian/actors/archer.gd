class_name Archer
extends Foe
## 山匪弩手. Keeps his distance and shows a thin line before every shot. Jumps back when you reach him.
## Under half health he looses three at once.

const NEAR := 4.4
const FAR := 6.6
const AIM := 0.80
const LINE := 9.0

var wait := 1.0
var _hop := 0.0
var _side := 1.0
var _dir := Vector3.FORWARD
var _shots: Array = []      # headings of the bolts about to leave
var _bow: Node3D


func _dress(mi: MeshInstance3D) -> void:
	paint(mi)
	mat.set_shader_parameter("tint", Vector3(1.45, 1.4, 1.35))
	_bow = hold_thing("res://art/props/xbow.glb", 0.62)
	_side = 1.0 if randf() < 0.5 else -1.0


## The bow lies along where he looks, wherever the hand has gone.
func _carry() -> void:
	var up := 0.0 if state == "cut" else -0.45
	var at := hand()
	if state == "cut":
		at = position + ahead() * 0.42 + Vector3(0, 1.28, 0)
	_bow.global_position = at + ahead().rotated(Vector3.UP, 0.0) * 0.10
	# the model points along +X with its limbs up and down: X goes forward, the limbs go sideways
	var x := (ahead() + Vector3.UP * up).normalized()
	var y := Vector3.UP.cross(x).normalized()
	_bow.global_basis = Basis(x, y, x.cross(y)).scaled(Vector3.ONE * 0.62)


func _think(delta: float) -> void:
	var d := to_hero()
	var far := d.length()
	_hop -= delta
	match state:
		"enter":
			face_hero(8.0, delta)
			if t > 0.7:
				go("walk")
		"walk":
			wait -= delta
			face_hero(8.0, delta)
			var n := d.normalized()
			var go_ := Vector3(n.z, 0, -n.x) * _side * 0.55
			if far > FAR:
				go_ += n
			elif far < NEAR:
				go_ -= n * 1.1
			var was := position
			position += go_.limit_length(1.0) * float(data.run) * delta
			var held: Vector3 = fight.world.hold_in(position, data.radius)
			if held.distance_to(position) > 0.001:
				_side = -_side
			if anim.current_animation != "run":
				anim.play("run", 0.2, 0.75)
			if far < 2.3 and _hop <= 0.0:
				_leap_back(-n)
			elif wait <= 0.0 and far < LINE and fight.may_attack(self):
				_aim()
			position = held if held.distance_to(was) < 1.0 else position
		"cut":
			if not _shots.is_empty() and t > AIM:
				for h: float in _shots:
					Dart.shoot(fight, self, position + Vector3(sin(h), 0, cos(h)) * 0.7 + Vector3(0, 1.05, 0), h)
				_shots = []
				push = -ahead() * 1.4
				fight.snd.play("whoosh", -5.0, 1.9)
				fight.snd.play("rock", -16.0, 2.2)
				Fx.dust(fight.world, position + ahead() * 0.5, 3, 0.4, 1.0)
			if t > AIM + 0.45:
				wait = randf_range(1.1, 2.1)
				_side = -_side
				go("walk")
		"back":
			if t > 0.42:
				wait = minf(wait, 0.25)
				go("walk")
		"hurt":
			if t > 0.45:
				wait = maxf(wait, 0.4)
				go("walk")
	_carry()


func _aim() -> void:
	var d := to_hero()
	facing = atan2(d.x, d.z)
	_shots = [facing]
	if hp < full * 0.5:
		_shots = [facing - 0.24, facing, facing + 0.24]
	for h: float in _shots:
		Fx.warn(fight.world, position, Vector2(0.34, LINE), AIM, true, h, Color(1.0, 0.42, 0.08))
	anim.stop()
	anim.play("cast", 0.12, 0.7)
	go("cut")


func _leap_back(away: Vector3) -> void:
	_hop = 4.5
	push = away * 9.0
	anim.stop()
	anim.play("dodge", 0.05, 1.2)
	Fx.dust(fight.world, position, 5, 0.6, 1.4)
	fight.snd.play("whoosh", -10.0, 1.2)
	go("back")


func threat() -> Vector3:
	if state != "cut" or _shots.is_empty() or t < AIM - 0.12:
		return Vector3.ZERO
	var d := to_hero()
	for h: float in _shots:
		var line := Vector3(sin(h), 0, cos(h))
		if (d - line * d.dot(line)).length() < 0.5:
			var s := Vector3(line.z, 0, -line.x)
			return s if d.dot(s) >= 0.0 else -s
	return Vector3.ZERO
