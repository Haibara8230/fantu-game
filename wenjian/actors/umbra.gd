class_name Umbra
extends Duelist
## 沈怀璧. His brother's sword, and an umbrella. When the ash falls there is one dry place, and it is under that umbrella.

const ASH := 3.0            # seconds from the warning to the fall
const DRY := 1.55           # metres from the umbrella's foot

var umb: Umbrella
var dry := Vector3.INF      # where the umbrella stands while ash falls
var _fell_n := 0
var _next := ""


func _dress(mi: MeshInstance3D) -> void:
	steel = Color(0.78, 0.88, 1.0)
	super(mi)
	umb = Umbrella.new()
	body.add_child(umb)
	_shoulder()


func _choose(far: float) -> void:
	var part := hp / full
	if (_fell_n == 0 and part < 0.70) or (_fell_n == 1 and part < 0.42) or (_fell_n == 2 and part < 0.18):
		_ash()
		return
	var r := randf()
	if far > 4.5 or r < 0.30:
		_blades()
	elif r < 0.52:
		_ring()
	elif r < 0.68:
		_step()
	else:
		super(far)


func _more(delta: float, _far: float) -> void:
	match state:
		"cast":
			face_hero(4.0, delta)
			if not _done and t > 0.50:
				_done = true
				if _next == "blades":
					var n := 3 if hp > full * 0.5 else 5
					for i in n:
						Orb.throw(fight, self, position + ahead() * 0.7 + Vector3(0, 1.05, 0), facing + (i - (n - 1) / 2.0) * 0.27, 6.4, true)
				else:
					for i in 8:
						var a := TAU * i / 8.0 + facing
						fight.eruption(self, position + Vector3(sin(a), 0, cos(a)) * 2.7, 1.05, 0.72 + 0.05 * i, 1.1, true)
			if t > 1.15:
				_rest(0.6, 1.3)
		"step":
			_gone = clampf(1.0 - absf(t - 0.3) / 0.3, 0.0, 1.0)
			mat.set_shader_parameter("gone", _gone)
			umb.visible = _gone < 0.5
			if t > 0.3 and not _done:
				_done = true
				var h := fight.hero
				position = fight.world.hold_in(h.position - Vector3(sin(h.facing), 0, cos(h.facing)) * 1.8, 0.4)
				var v := to_hero()
				facing = atan2(v.x, v.z)
				_snow(18)
			if t > 0.62:
				_n = 0
				_cut()
		"ash":
			if t < ASH:
				if fmod(t, 0.12) < delta:
					var a := randf() * TAU
					Fx.burst(fight.world, dry + Vector3(sin(a), 0, cos(a)) * randf_range(1.8, 7.5) + Vector3(0, 4.0, 0), Color(0.42, 0.40, 0.42), 14, 1.6, 1.3, 0.09, Vector3.DOWN, 40, -3.0)
			elif not _done:
				_done = true
				_fall()
			if t > ASH + 1.0:
				_take_back()
				_rest(0.5, 1.0)


## Laid on his shoulder, so that the sword arm is free and his face can be seen.
func _shoulder() -> void:
	umb.position = Vector3(0.22, 0.98, -0.02)
	umb.rotation_degrees = Vector3(-42, 0, -20)


func _blades() -> void:
	_next = "blades"
	_cast()


func _ring() -> void:
	_next = "ring"
	_cast()


func _cast() -> void:
	_done = false
	anim.stop()
	anim.play("cast", 0.10, 1.05)
	go("cast")
	fight.snd.play("ice", -4.0, 0.8)


func _step() -> void:
	_done = false
	go("step")
	_snow(26)
	fight.snd.play("qi", -8.0, 1.6)


func _snow(n: int) -> void:
	Fx.burst(fight.world, chest(), Color(1.1, 1.3, 1.6), n, 2.6, 0.9, 0.07, Vector3.UP, 180, -1.0)


## The umbrella is thrown to an open place, never right beside the hero.
func _ash() -> void:
	_fell_n += 1
	_done = false
	var h := fight.hero.position
	dry = h
	for i in 24:
		var a := randf() * TAU
		var p: Vector3 = fight.world.hold_in(h + Vector3(sin(a), 0, cos(a)) * randf_range(3.0, 4.6), 0.8)
		if p.distance_to(h) > 2.6 and p.distance_to(position) > 1.5 and p.distance_to(h) < 5.2:
			dry = p
			break
	dry.y = 0.0
	umb.reparent(fight.world)
	var tw := umb.create_tween()
	tw.set_parallel()
	tw.tween_property(umb, "global_position", dry + Vector3(0, 0.62, 0), 0.45).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(umb, "global_rotation", Vector3(0.10, 0.6, 0.06), 0.45)
	umb.shine(true)
	anim.play("cast", 0.15, 0.55)
	go("ash")
	fight.snd.play("bell", -2.0, 0.6)
	fight.hud.say("灰要落下来了。——到伞下去。")
	Fx.warn(fight.world, dry, Vector2.ONE * DRY * 2.0, ASH, false, 0.0, Color(0.30, 0.95, 0.65))


func _fall() -> void:
	fight.snd.play("boom", 0.0, 0.6)
	fight.shake(0.22)
	for i in 14:
		var a := TAU * i / 14.0
		Fx.burst(fight.world, dry + Vector3(sin(a), 0, cos(a)) * (2.6 + 2.0 * (i % 3)) + Vector3(0, 0.3, 0), Color(0.55, 0.50, 0.50), 26, 4.5, 0.9, 0.12, Vector3.UP, 70, -3.0)
	var d := fight.hero.position - dry
	if Vector2(d.x, d.z).length() > DRY + 0.1:
		fight.hero.safe = 0.0
		fight.hurt_hero(self, 2.3, fight.hero.position + Vector3(0.1, 0, 0))


func _take_back() -> void:
	dry = Vector3.INF
	umb.shine(false)
	umb.reparent(body)
	_shoulder()


func lure() -> Vector3:
	return dry if state == "ash" and t < ASH + 0.05 else Vector3.INF


func _stagger() -> void:
	if state in ["cast", "step", "ash"]:
		return
	super()


func take(b: Dictionary, from: Vector3, force: float, heavy := false) -> bool:
	if state == "ash":
		b = {"amount": roundf(float(b.amount) * 0.35), "crit": false}
	return super(b, from, force, heavy)


## Beaten: the umbrella rolls away in the snow.
func _die(away: Vector3) -> void:
	if umb.get_parent() == body:
		umb.reparent(fight.world)
	umb.shine(false)
	var to := position + Vector3(1.5, 0, 0.7)
	var tw := umb.create_tween()
	tw.set_parallel()
	tw.tween_property(umb, "global_position", Vector3(to.x, 0.42, to.z), 0.8).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	tw.tween_property(umb, "global_rotation", Vector3(1.1, 0.8, 0.5), 0.8)
	super(away)
