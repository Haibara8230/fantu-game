class_name Wolf
extends Foe
## Circles, waits for its turn, crouches, springs. The crouch is the player's warning.

const SPRING := 0.38        # when the leap clip leaves the ground
const LAND := 0.70
const LEAP := 5.0           # metres covered

var side := 1.0
var wait := 1.5
var _dir := Vector3.ZERO
var _bit := false
var _again := 0


func _dress(mi: MeshInstance3D) -> void:
	side = 1.0 if randf() > 0.5 else -1.0
	wait = randf_range(0.2, 1.4)
	mat.set_shader_parameter("tint", Vector3(0.92, 0.95, 1.05) * randf_range(0.75, 1.0))
	mat.set_shader_parameter("grain", 0.42)
	mat.set_shader_parameter("pelt", 1.0)
	mat.set_shader_parameter("edge", Vector3(0.05, 0.075, 0.11))
	var eye := StandardMaterial3D.new()
	eye.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	eye.albedo_color = Color(5.0, 0.5, 0.2) if kind == "alpha" else Color(0.9, 4.6, 1.2)
	mi.set_surface_override_material(1, eye)
	body.scale = Vector3.ONE * float(data.get("size", randf_range(0.95, 1.08)))
	if kind == "alpha":
		mat.set_shader_parameter("tint", Vector3(0.62, 0.60, 0.66))
		mat.set_shader_parameter("saddle", Color(0.055, 0.05, 0.06))
		mat.set_shader_parameter("belly", Color(0.30, 0.17, 0.13))
		mat.set_shader_parameter("edge", Vector3(0.22, 0.05, 0.03))


func _think(delta: float) -> void:
	var d := to_hero()
	var far := d.length()
	match state:
		"enter":
			if fight.state == "roam" or fight.world.place != "":
				# out of the trees and onto the way
				var in_: Vector3 = fight.world.inside(position)
				var to := (fight.hero.position if in_.distance_to(position) < 0.05 else in_) - position
				facing = atan2(to.x, to.z)
				_run(delta, 1.0)
				if in_.distance_to(position) < 0.05 and t > 0.5:
					go("circle")
				return
			# comes up the stairs at a run
			var goal := Vector3.ZERO - position
			facing = atan2(goal.x, goal.z)
			_run(delta, 1.0)
			var l: Vector3 = fight.world.ground.to_local(global_position)
			position.y = -maxf(0.0, maxf(absf(l.x), absf(l.z)) - 5.55) * 0.515
			if absf(l.x) < 4.6 and absf(l.z) < 4.6:
				position.y = 0.0
				go("circle")
		"circle":
			wait -= delta
			face_hero(6.0, delta)
			if far > 5.5:
				_run(delta, 1.0)
			else:
				# sideways round the hero, easing toward a comfortable distance
				var n := d / maxf(far, 0.01)
				var around := Vector3(n.z, 0, -n.x) * side
				var v := (around + n * clampf((far - 3.6) * 0.8, -1.0, 1.0)).normalized()
				facing = lerp_angle(facing, atan2(v.x, v.z), 0.35)
				position += v * float(data.prowl) * 1.15 * delta
				if anim.current_animation != "prowl":
					anim.play("prowl", 0.2)
				if wait <= 0.0 and far < 5.2 and fight.may_attack(self):
					_spring(n)
		"leap":
			if t < SPRING:
				if t < SPRING * 0.45:
					face_hero(9.0, delta)
					_dir = ahead()
				else:
					facing = atan2(_dir.x, _dir.z)
			elif t < LAND:
				position += _dir * LEAP / (LAND - SPRING) * delta
				if not _bit and far < 0.5 + float(data.radius):
					_bit = true
					if fight.hurt_hero(self, 1.0, position):
						push = -_dir * 3.0
			elif t - delta < LAND:
				Fx.dust(fight.world, position, 8)
				fight.snd.play("thud", -9.0)
			if t > 1.10:
				# the king springs again at once, up to three times
				if kind == "alpha" and _again < 2:
					_again += 1
					_spring(to_hero().normalized())
				else:
					_again = 0
					_rest()
		"hurt":
			if t > 0.42:
				_rest()


func _spring(n: Vector3) -> void:
	_dir = n
	_bit = false
	anim.stop()
	anim.play("leap", 0.08)
	go("leap")
	fight.snd.play("growl", -7.0, 0.8 if kind == "alpha" else 1.15)
	Fx.warn(fight.world, position, Vector2(1.1 * float(data.get("size", 1.0)), LEAP + 0.6), SPRING, true, atan2(n.x, n.z))


## Once in the air nothing short of a heavy blow stops it.
func _stagger() -> void:
	if state == "leap" and t > SPRING * 0.5 or state == "enter":
		return
	super()


func _rest() -> void:
	wait = randf_range(0.7, 1.9)
	side = 1.0 if randf() > 0.5 else -1.0
	go("circle")


func _run(delta: float, k: float) -> void:
	if anim.current_animation != "run":
		anim.play("run", 0.12)
	position += ahead() * float(data.run) * k * delta


func _die(away: Vector3) -> void:
	super(away)
	fight.snd.play("growl", -5.0, 1.5)
