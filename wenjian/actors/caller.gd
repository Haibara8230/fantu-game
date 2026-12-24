class_name Caller
extends Foe
## 幡使. Stands well back and swings the flag: paper men come out of the ground, or three blood lights fly.
## Cut him down and every paper man he brought falls with him.

const NEAR := 4.8
const FAR := 6.8
const MOST := 6             # paper men he has in him

var wait := 0.8
var _left := MOST
var _slip := 3.0
var _done := false
var _what := ""
var _flag: Node3D
var _glow: OmniLight3D
var _sway := randf() * 9.0


func _dress(mi: MeshInstance3D) -> void:
	paint(mi)
	mat.set_shader_parameter("tint", Vector3(1.9, 1.7, 1.9))
	_flag = hold_thing("res://art/props/soulflag.glb", 2.5)
	for side: float in [1.0, -1.0]:
		var w := Label3D.new()
		w.text = "招\n魂"
		w.font = load("res://ui/MaShanZheng.ttf")
		w.font_size = 96
		w.pixel_size = 0.00092
		w.line_spacing = -14.0
		w.outline_size = 0
		w.shaded = true
		w.double_sided = false
		w.modulate = Color(0.42, 0.05, 0.04)
		w.position = Vector3(0.0, 0.17, 0.036 * side)
		w.rotation.y = 0.0 if side > 0.0 else PI
		_flag.add_child(w)
	_glow = OmniLight3D.new()
	_glow.light_color = Color(0.45, 1.0, 0.55)
	_glow.omni_range = 3.0
	_glow.light_energy = 0.0
	add_child(_glow)


func _carry(delta: float) -> void:
	_sway += delta
	var up := smoothstep(0.0, 0.5, t) * (1.0 - smoothstep(0.95, 1.4, t)) if state == "cut" else 0.0
	_flag.global_position = hand() + Vector3(0, 0.42 + 0.35 * up, 0)
	_flag.rotation = Vector3(0.06 * sin(_sway * 1.3) + 0.22 * up * sin(t * 9.0), fight.world.cam.global_rotation.y + 0.45 * sin(_sway * 0.5), 0.05 * sin(_sway * 0.9))
	_glow.position = Vector3(0, 2.2, 0)
	_glow.light_energy = (0.5 + 3.0 * up) * float(fight.world.gleam)


func _think(delta: float) -> void:
	var d := to_hero()
	var far := d.length()
	_slip -= delta
	match state:
		"enter":
			face_hero(8.0, delta)
			if t > 0.8:
				go("walk")
		"walk":
			wait -= delta
			face_hero(6.0, delta)
			var n := d.normalized()
			var step := Vector3.ZERO
			if far > FAR:
				step = n
			elif far < NEAR:
				step = -n
			if step != Vector3.ZERO:
				position += step * float(data.run) * delta
				if anim.current_animation != "run":
					anim.play("run", 0.25, 0.5)
			elif anim.current_animation != "idle":
				anim.play("idle", 0.3)
			if far < 2.6 and _slip <= 0.0:
				_done = false
				fight.snd.play("blood", -9.0, 1.5)
				go("slip")
			elif wait <= 0.0 and fight.may_attack(self):
				_swing()
		"cut":
			face_hero(4.0, delta)
			if not _done and t > 0.75:
				_done = true
				if _what == "call":
					_call()
				else:
					_throw()
			if t > 1.4:
				wait = randf_range(1.6, 2.6)
				go("walk")
		"slip":
			_gone = clampf(1.0 - absf(t - 0.3) / 0.3, 0.0, 1.0)
			mat.set_shader_parameter("gone", _gone)
			if t > 0.3 and not _done:
				_done = true
				position = fight.world.open_spot()
				var v := to_hero()
				facing = atan2(v.x, v.z)
				body.rotation.y = facing
			if t > 0.65:
				_slip = 6.0
				wait = minf(wait, 0.6)
				go("walk")
		"hurt":
			if t > 0.45:
				wait = maxf(wait, 0.5)
				go("walk")
	_carry(delta)


func _papers() -> Array:
	return fight.foes.filter(func(f: Foe) -> bool: return is_instance_valid(f) and f is Paper and not f.dead)


func _swing() -> void:
	_done = false
	_what = "call" if _left > 0 and _papers().size() < 2 else "throw"
	anim.stop()
	anim.play("cast", 0.15, 0.8)
	fight.snd.play("blood", -8.0, 0.7)
	Fx.warn(fight.world, position, Vector2.ONE * 1.9, 0.75, false, 0.0, Color(0.20, 0.95, 0.40))
	go("cut")


func _call() -> void:
	for i in mini(2, _left):
		_left -= 1
		var a := facing + (0.9 if i == 0 else -0.9)
		var at: Vector3 = fight.world.hold_in(position + Vector3(sin(a), 0, cos(a)) * 1.5, 0.3)
		Fx.burst(fight.world, at + Vector3(0, 0.2, 0), Color(0.5, 1.7, 0.7), 22, 2.6, 0.7, 0.06, Vector3.UP, 40, 1.0)
		Paper.scraps(fight.world, at + Vector3(0, 0.4, 0), 12)
		fight.spawn("paper", at)
	fight.snd.play("leaf", 0.0, 1.3)


func _throw() -> void:
	for k in 3:
		Orb.throw(fight, self, position + ahead() * 0.6 + Vector3(0, 1.05, 0), facing + (k - 1) * 0.34, 4.4)
	fight.snd.play("blood", -5.0, 1.1)


func _stagger() -> void:
	if state == "slip":
		return
	super()


func _die(away: Vector3) -> void:
	super(away)
	Fx.burst(fight.world, chest(), Color(0.5, 1.7, 0.7), 40, 3.0, 1.1, 0.07, Vector3.UP, 120, 1.0)
	_glow.queue_free()
	if fight.foes.any(func(f: Foe) -> bool: return is_instance_valid(f) and f is Caller and not f.dead):
		return
	for p: Paper in _papers():
		p.hp = 0.0
		p._die(Vector3.ZERO)
