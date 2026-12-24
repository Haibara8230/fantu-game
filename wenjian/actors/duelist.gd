class_name Duelist
extends Foe
## 陆沉舟. Three cuts in a row, a long thrust, and a guard: whoever strikes the guard gets the thrust back.
## He yields; he is never killed.

const REACH := 2.45
const CUT := [["slash1", 0.80, 0.50, 0.86], ["slash2", 0.85, 0.46, 0.84], ["slash1", 0.72, 0.62, 1.15]]     # clip, rate, blow, end
const THRUST := 0.62        # the lane shows this long
const FAR := 6.0

var wait := 1.0
var steel := Color(0.35, 0.65, 1.0)
var _n := 0
var _done := false
var _dir := Vector3.FORWARD
var _side := 1.0
var _shine: OmniLight3D


func _dress(mi: MeshInstance3D) -> void:
	paint(mi)
	_gone = 0.0        # he was standing there all along
	for k in range(1, mi.mesh.get_surface_count()):
		var m := mi.mesh.surface_get_material(k)
		mi.set_surface_override_material(k, m)
	_shine = OmniLight3D.new()
	_shine.light_color = steel
	_shine.light_energy = 0.0
	_shine.omni_range = 3.0
	_shine.position = Vector3(0, 1.2, 0.5)
	body.add_child(_shine)


func _think(delta: float) -> void:
	var d := to_hero()
	var far := d.length()
	_shine.light_energy = move_toward(_shine.light_energy, 2.6 * float(fight.world.gleam) if state in ["guard", "thrust"] else 0.0, delta * 9.0)
	match state:
		"enter":
			face_hero(8.0, delta)
			if t > 1.2:
				go("walk")
		"walk":
			wait -= delta
			face_hero(7.0, delta)
			var n := d / maxf(far, 0.01)
			var v := Vector3.ZERO
			if far > 3.4:
				v = n
			elif wait > 0.0:
				v = Vector3(n.z, 0, -n.x) * _side * 0.55 - n * (0.5 if far < 2.2 else 0.0)
			else:
				v = n * 0.9
			position += v * float(data.run) * delta
			var clip := "run" if v.length() > 0.7 else "idle"
			if anim.current_animation != clip:
				anim.play(clip, 0.18)
			if wait <= 0.0 and fight.may_attack(self):
				_choose(far)
		"cut":
			var c: Array = CUT[_n]
			if t < 0.22:
				face_hero(6.0, delta)
			if _n == 2 and t > 0.45 and t < 0.85:
				facing += TAU / 0.40 * delta        # all the way round
			if not _done and t > float(c[2]):
				_done = true
				_slash()
			if t > float(c[3]):
				if _n < 2 and far < REACH + 1.6 and (_n == 0 or hp < full * 0.75):
					_n += 1
					_cut()
				else:
					_rest(0.7, 1.5)
		"thrust":
			if t < THRUST * 0.5:
				face_hero(10.0, delta)
				_dir = ahead()
			elif t > THRUST and t < THRUST + 0.20:
				position += _dir * (FAR - 1.2) / 0.20 * delta
				if not _done and far < 1.05:
					_done = true
					fight.hurt_hero(self, 1.25, position)
			if t > THRUST + 0.62:
				_rest(0.6, 1.2)
		"guard":
			face_hero(12.0, delta)
			if t > 1.25:
				_rest(0.2, 0.6)
		"hurt":
			if t > 0.45:
				_rest(0.2, 0.7)
		_:
			_more(delta, far)


## For those who know more than he does.
func _more(_delta: float, _far: float) -> void:
	pass


func _choose(far: float) -> void:
	var r := randf()
	if far > 3.6:
		_thrust()
	elif r < 0.62:
		_n = 0
		_cut()
	elif r < 0.84:
		_guard()
	else:
		_thrust()


func _rest(a: float, b: float) -> void:
	wait = randf_range(a, b) * lerpf(0.65, 1.0, hp / full)
	_side = 1.0 if randf() < 0.5 else -1.0
	go("walk")


func _cut() -> void:
	_done = false
	var c: Array = CUT[_n]
	anim.stop()
	anim.play(c[0], 0.10, c[1])
	go("cut")
	push = ahead() * (3.2 if _n > 0 else 2.0)
	Fx.warn(fight.world, position + ahead() * (1.1 if _n < 2 else 0.0), Vector2.ONE * (2.6 if _n < 2 else 5.0), c[2], false, 0.0, Color(steel, 1.0).darkened(0.1))


func _slash() -> void:
	fight.snd.play("whoosh", -4.0, [1.0, 0.9, 0.7][_n])
	Fx.burst(fight.world, position + ahead() * 1.2 + Vector3(0, 1.0, 0), Color(0.7, 1.3, 2.2), 16, 5.0, 0.3, 0.05, ahead(), 70)
	if Book.in_sweep(position, facing, fight.hero.position, 0.28, REACH, 130.0 if _n < 2 else 360.0):
		fight.hurt_hero(self, [0.80, 0.80, 1.15][_n], position)


func _thrust() -> void:
	_done = false
	face_hero(60.0, 0.1)
	_dir = ahead()
	anim.stop()
	anim.play("slash2", 0.10, 0.52)
	go("thrust")
	fight.snd.play("draw", -6.0, 1.2)
	Fx.warn(fight.world, position, Vector2(1.0, FAR), THRUST, true, atan2(_dir.x, _dir.z), Color(steel, 1.0))


func _guard() -> void:
	_done = false
	anim.play("idle", 0.10)
	go("guard")
	fight.snd.play("draw", -8.0, 0.8)
	Fx.warn(fight.world, position, Vector2.ONE * 2.0, 1.2, false, 0.0, Color(0.85, 0.90, 1.0))


func take(b: Dictionary, from: Vector3, force: float, heavy := false) -> bool:
	if state == "guard" and not heavy:
		Fx.star(fight.world, chest() + ahead() * 0.5, Color(1.2, 1.6, 2.4), 1.6)
		fight.snd.play("clang", 0.0)
		fight.hud.word(chest() + Vector3(0, 0.7, 0), "架")
		if t > 0.12:
			_thrust()
		return false
	if state == "kneel":
		return false
	return super(b, from, force, heavy)


func threat() -> Vector3:
	var h := fight.hero.position
	if state == "cut" and not _done and t > float(CUT[_n][2]) - 0.24 and to_hero().length() < REACH + 0.3:
		return to_hero().normalized()
	if state == "thrust" and t > THRUST - 0.14 and t < THRUST + 0.1:
		var d := h - position
		if d.dot(_dir) > 0.0 and d.dot(_dir) < FAR and (d - _dir * d.dot(_dir)).length() < 0.9:
			return Vector3(_dir.z, 0, -_dir.x) * (1.0 if d.dot(Vector3(_dir.z, 0, -_dir.x)) >= 0.0 else -1.0)
	return Vector3.ZERO


func _stagger() -> void:
	if state in ["thrust", "guard"] or state == "cut" and _n == 2:
		return
	super()


func _die(away: Vector3) -> void:
	if fight.trial > 0 or fight.world.trip or not data.get("boss", false):
		super(away)        # up here it is only his shadow
	else:
		give_in()
