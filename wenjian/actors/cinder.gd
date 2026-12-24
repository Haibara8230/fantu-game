class_name Cinder
extends Foe
## 灰人. Someone the ash has kept. Rises out of the ground, comes on without a sound, claws, leaps when far.
## Falls apart where it dies, and the place burns a moment later.

const REACH := 1.9
const BLOW := 0.56          # seconds from the start of the clip to the claws
const LEAP := 0.60          # the lane shows this long
const FAR := 4.2

var wait := 0.9
var _done := false
var _dir := Vector3.FORWARD
var _glow: OmniLight3D


func _dress(mi: MeshInstance3D) -> void:
	paint(mi)
	mat.set_shader_parameter("coal", 9.0)
	mat.set_shader_parameter("tint", Vector3(1.9, 1.75, 1.7))
	mat.set_shader_parameter("flash_colour", Color(0.90, 0.50, 0.25))
	mat.set_shader_parameter("ember", Color(1.0, 0.30, 0.06))
	for k in range(1, mi.mesh.get_surface_count()):
		mi.set_surface_override_material(k, mi.mesh.surface_get_material(k))
	_glow = OmniLight3D.new()
	_glow.light_color = Color(1.0, 0.42, 0.14)
	_glow.light_energy = 2.0 * float(fight.world.gleam)
	_glow.omni_range = 2.8
	_glow.position = Vector3(0, 0.9, 0.25)
	body.add_child(_glow)
	body.position.y = -1.9
	fight.snd.play("leaf", -4.0, 0.6)


func _think(delta: float) -> void:
	var d := to_hero()
	var far := d.length()
	_glow.light_energy = (2.1 + 0.6 * sin(t * 7.0 + position.x)) * float(fight.world.gleam)
	match state:
		"enter":
			face_hero(4.0, delta)
			body.position.y = -1.9 * (1.0 - smoothstep(0.0, 0.95, t))
			if fmod(t, 0.16) < delta:
				Fx.burst(fight.world, position + Vector3(0, 0.05, 0), Color(0.40, 0.36, 0.35), 8, 1.8, 0.7, 0.09, Vector3.UP, 60, -4.0)
			if t > 1.0:
				body.position.y = 0.0
				go("walk")
		"walk":
			wait -= delta
			face_hero(5.0, delta)
			if far > REACH * 0.75:
				position += ahead() * float(data.run) * delta
				if anim.current_animation != "run":
					anim.play("run", 0.25, 0.62)
			elif anim.current_animation != "idle":
				anim.play("idle", 0.25)
			if wait <= 0.0 and fight.may_attack(self):
				if far < REACH:
					_claw()
				elif far > 2.9 and far < FAR + 0.4 and randf() < delta * 1.6:
					_spring()
		"cut":
			if t < 0.25:
				face_hero(5.0, delta)
			if not _done and t > BLOW:
				_done = true
				fight.snd.play("whoosh", -7.0, 0.75)
				Fx.burst(fight.world, position + ahead() * 1.1 + Vector3(0, 0.9, 0), Color(2.4, 0.7, 0.15), 12, 4.0, 0.4, 0.05, ahead(), 60)
				if Book.in_sweep(position, facing, fight.hero.position, 0.28, REACH + 0.25, 140.0):
					fight.hurt_hero(self, 0.9, position)
			if t > 1.0:
				wait = randf_range(0.7, 1.6)
				go("walk")
		"leap":
			if t < LEAP * 0.5:
				face_hero(9.0, delta)
				_dir = ahead()
			elif t > LEAP and t < LEAP + 0.24:
				position += _dir * (FAR - 0.6) / 0.24 * delta
				if not _done and far < 0.95:
					_done = true
					fight.hurt_hero(self, 1.05, position)
			if t > LEAP + 0.75:
				wait = randf_range(0.8, 1.6)
				go("walk")
		"hurt":
			if t > 0.4:
				wait = maxf(wait, 0.3)
				go("walk")


func _claw() -> void:
	_done = false
	anim.stop()
	anim.play("slash1", 0.10, 0.74)
	go("cut")
	Fx.warn(fight.world, position + ahead() * 0.9, Vector2.ONE * 2.4, BLOW, false, 0.0, Color(0.95, 0.35, 0.05))


func _spring() -> void:
	_done = false
	face_hero(60.0, 0.1)
	_dir = ahead()
	anim.stop()
	anim.play("dodge", 0.12, 0.7)
	go("leap")
	Fx.warn(fight.world, position, Vector2(0.9, FAR), LEAP, true, atan2(_dir.x, _dir.z), Color(0.95, 0.35, 0.05))


func threat() -> Vector3:
	var d := to_hero()
	if state == "cut" and not _done and t > BLOW - 0.22 and d.length() < REACH + 0.45:
		return d.normalized()
	if state == "leap" and not _done and t > LEAP - 0.14 and t < LEAP + 0.12:
		var along := d.dot(_dir)
		if along > 0.0 and along < FAR and (d - _dir * along).length() < 0.9:
			var s := Vector3(_dir.z, 0, -_dir.x)
			return s if d.dot(s) >= 0.0 else -s
	return Vector3.ZERO


func _stagger() -> void:
	if state == "leap":
		return
	super()


func _die(away: Vector3) -> void:
	super(away)
	Fx.dust(fight.world, position, 18, 1.2, 2.0)
	Fx.burst(fight.world, chest(), Color(0.32, 0.29, 0.29), 40, 3.0, 1.2, 0.13, Vector3.UP, 120, -5.0)
	fight.eruption(self, position, 1.25, 0.95, 0.6)
	fight.snd.play("leaf", 2.0, 0.5)
