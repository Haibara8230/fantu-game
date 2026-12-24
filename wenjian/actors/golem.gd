class_name Golem
extends Foe
## 石傀. Slow. Lifts both fists and brings them down, or sweeps the whole front. Little can stagger it.

const SLAM := 0.88          # seconds from the start of the clip to the blow
const SWEEP := 0.80
const REACH := 3.1

var wait := 1.0
var _done := false


func _dress(mi: MeshInstance3D) -> void:
	paint(mi)
	mat.set_shader_parameter("rune", 5.0)
	mat.set_shader_parameter("tint", Vector3(0.92, 0.71, 0.68))
	mat.set_shader_parameter("flash_colour", Color(1.0, 0.85, 0.6))
	var l := OmniLight3D.new()
	l.light_color = Color(0.3, 0.85, 1.0)
	l.light_energy = 0.7
	l.omni_range = 2.4
	l.position = Vector3(0, 1.7, 0.55)
	body.add_child(l)


func _think(delta: float) -> void:
	var far := to_hero().length()
	match state:
		"enter":
			if t > 1.1:
				go("walk")
		"walk":
			wait -= delta
			face_hero(3.2, delta)
			if far > 1.9:
				position += ahead() * float(data.run) * delta
				if anim.current_animation != "run":
					anim.play("run", 0.25)
			elif anim.current_animation != "idle":
				anim.play("idle", 0.3)
			if wait <= 0.0 and far < REACH and fight.may_attack(self):
				_swing(randf() < 0.55)
		"slam", "cut":
			var at := SLAM if state == "slam" else SWEEP
			if t < 0.35:
				face_hero(3.0, delta)
			if not _done and t > at:
				_done = true
				_land()
			if t > (1.7 if state == "slam" else 1.4):
				wait = randf_range(0.7, 1.5)
				go("walk")
		"hurt":
			if t > 0.6:
				wait = maxf(wait, 0.4)
				go("walk")


func _swing(both: bool) -> void:
	_done = false
	anim.stop()
	anim.play("slash1" if both else "slash2", 0.12)
	go("slam" if both else "cut")
	fight.snd.play("rock", -8.0, 0.6)
	if both:
		Fx.warn(fight.world, position + ahead() * 1.7, Vector2.ONE * 3.3, SLAM)
	else:
		Fx.warn(fight.world, position + ahead() * 0.5, Vector2.ONE * 4.6, SWEEP, false, 0.0, Color(0.95, 0.35, 0.03))


func _land() -> void:
	var hit := position + ahead() * 1.7
	if state == "slam":
		Fx.dust(fight.world, hit, 16, 1.2, 3.2)
		Fx.burst(fight.world, hit + Vector3(0, 0.1, 0), Color(0.75, 0.85, 1.0), 36, 6.0, 0.6, 0.07, Vector3.UP, 60)
		fight.snd.play("boom", -4.0, 0.8)
		fight.shake(0.16)
		var d := fight.hero.position - hit
		if Vector2(d.x, d.z).length() < 1.65:
			fight.hurt_hero(self, 1.35, position)
	else:
		fight.snd.play("whoosh", -2.0, 0.55)
		fight.shake(0.05)
		if Book.in_sweep(position, facing, fight.hero.position, 0.28, 2.75, 200.0):
			fight.hurt_hero(self, 0.95, position)


func threat() -> Vector3:
	if _done or not state in ["slam", "cut"]:
		return Vector3.ZERO
	var left := (SLAM if state == "slam" else SWEEP) - t
	if left > 0.26:
		return Vector3.ZERO
	var from := position + ahead() * (1.7 if state == "slam" else 0.0)
	var d := fight.hero.position - from
	d.y = 0.0
	return (d.normalized() if d.length() > 0.1 else ahead()) if d.length() < (1.9 if state == "slam" else 2.9) else Vector3.ZERO


func _stagger() -> void:
	if state in ["slam", "cut"]:
		return
	super()


func _die(away: Vector3) -> void:
	super(away)
	Fx.dust(fight.world, position, 26, 1.6, 3.0)
	for i in 5:
		Fx.burst(fight.world, position + Vector3(0, 0.4 + 0.4 * i, 0), Color(0.30, 0.34, 0.34), 18, 3.4, 0.9, 0.16, Vector3.UP, 120, -12.0)
	fight.snd.play("rock", 2.0, 0.6)
	fight.shake(0.15)
