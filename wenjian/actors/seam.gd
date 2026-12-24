class_name Seam
extends Foe
## 纸衣娘. Keeps away from the sword and works with her hands: silver needles, red threads drawn across the ground,
## paper children, lamps that fall. Twice she folds three more of herself, and only one of the four has a shadow.

const TAUT := 1.05          # seconds a thread is seen before it bites
const HIDE := 6.5           # seconds the four stand there

var wait := 1.4
var lines: Array = []       # threads on their way: [seconds left, a point on it, direction]
var _folds := 0
var _done := false
var _next := ""
var _last := ""
var _halo: OmniLight3D
var _wrist: MeshInstance3D


func _dress(mi: MeshInstance3D) -> void:
	paint(mi)
	_gone = 0.0
	mat.set_shader_parameter("flash_colour", Color(0.65, 0.55, 0.50))
	_halo = OmniLight3D.new()
	_halo.light_color = Color(1.0, 0.72, 0.50)
	_halo.omni_range = 3.6
	_halo.position = Vector3(0, 1.5, 0.4)
	body.add_child(_halo)
	# what gives her away among the four: one red thread that goes up into the dark
	_wrist = _thread(Vector3.ZERO, Vector3.UP, 7.0)
	remove_child(_wrist)
	add_child(_wrist)
	_wrist.position = Vector3(0.3, 4.4, 0)
	_wrist.visible = false


## A taut red line of the given length through `mid` along `dir`.
func _thread(mid: Vector3, dir: Vector3, length: float) -> MeshInstance3D:
	var c := CylinderMesh.new()
	c.top_radius = 0.012
	c.bottom_radius = 0.012
	c.height = length
	c.radial_segments = 5
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(1.8, 0.10, 0.08)
	c.material = m
	var mi := MeshInstance3D.new()
	mi.mesh = c
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	mi.set_as_top_level(dir != Vector3.UP)
	if dir != Vector3.UP:
		mi.global_transform = Transform3D(Basis(Quaternion(Vector3.UP, dir)), mid)
	return mi


func _think(delta: float) -> void:
	var d := to_hero()
	var far := d.length()
	_halo.light_energy = move_toward(_halo.light_energy, (2.8 if state == "cast" else 0.6) * float(fight.world.gleam), delta * 7.0)
	match state:
		"enter":
			face_hero(6.0, delta)
			if t > 1.0:
				go("walk")
		"walk":
			wait -= delta
			face_hero(6.0, delta)
			var n := d.normalized()
			var step := Vector3.ZERO
			if far > 6.2:
				step = n
			elif far < 3.6:
				step = -n
			if step != Vector3.ZERO:
				position += step * float(data.run) * delta
				_clip("run", 0.6)
			else:
				_clip("idle", 1.0)
			if wait <= 0.0:
				_choose(far)
		"cast":
			face_hero(3.0, delta)
			if not _done and t > 0.50:
				_done = true
				call("_" + _next)
			if t > (1.1 if _next != "threads" else TAUT + 0.6):
				_rest()
		"step":
			_gone = clampf(1.0 - absf(t - 0.32) / 0.32, 0.0, 1.0)
			mat.set_shader_parameter("gone", _gone)
			if t > 0.32 and not _done:
				_done = true
				position = fight.world.open_spot()
				Paper.scraps(fight.world, chest(), 14)
			if t > 0.7:
				_gone = 0.0
				wait = 0.1
				go("walk")
		"fold":
			face_hero(8.0, delta)
			_wrist.visible = t > 2.4
			if t > HIDE:
				for f: Foe in _doubles() + [self]:
					for i in 3:
						Dart.shoot(fight, self, f.position + f.ahead() * 0.6 + Vector3(0, 1.1, 0), f.facing + (i - 1) * 0.16, 11.0, true)
				fight.snd.play("whoosh", -2.0, 1.8)
				_unfold()
				_rest()
		"hurt":
			if t > (2.2 if _last == "fold" else 0.5):
				_last = ""
				_rest()


func _clip(n: String, rate: float) -> void:
	if anim.current_animation != n:
		anim.play(n, 0.25, rate)


func _rest() -> void:
	wait = randf_range(0.7, 1.5) * lerpf(0.55, 1.0, hp / full)
	go("walk")


func _doubles() -> Array:
	return fight.foes.filter(func(f: Foe) -> bool: return is_instance_valid(f) and f is Fold and not f.dead)


func _choose(far: float) -> void:
	_done = false
	if (_folds == 0 and hp < full * 0.66) or (_folds == 1 and hp < full * 0.33):
		_fold()
		return
	if far < 2.4 and randf() < 0.6:
		go("step")
		fight.snd.play("leaf", -2.0, 1.4)
		return
	var may := ["needles", "threads", "lamps"]
	if fight.foes.size() < 3:
		may.append("children")
	may.erase(_last)
	_next = may[randi() % may.size()]
	_last = _next
	anim.stop()
	anim.play("cast" if _next != "needles" else "slash2", 0.12, 0.9)
	fight.snd.play("qi", -6.0, 1.3)
	go("cast")


func _needles() -> void:
	_volley(5 if hp > full * 0.5 else 7)
	if hp < full * 0.5:
		fight.later(0.38, func() -> void:
			if not dead:
				_volley(6))


func _volley(n: int) -> void:
	for i in n:
		Dart.shoot(fight, self, position + ahead() * 0.7 + Vector3(0, 1.1, 0), facing + (i - (n - 1) / 2.0) * 0.22, 9.5, true)
	fight.snd.play("shard", -6.0, 2.0)


## Threads that all pass close to him. Between them there is room, but not much.
func _threads() -> void:
	_draw_lines(4)
	if hp < full * 0.5:
		fight.later(0.7, func() -> void:
			if not dead:
				_draw_lines(3))
	fight.hud.say("红线一根一根绷紧了。")


func _draw_lines(n: int) -> void:
	var from := randf() * PI
	for i in n:
		var a := from + PI * i / n + randf_range(-0.12, 0.12)
		var dir := Vector3(sin(a), 0, cos(a))
		var side := Vector3(dir.z, 0, -dir.x)
		var mid := fight.hero.position + side * randf_range(-0.9, 0.9)
		var q := [TAUT, mid, dir]
		lines.append(q)
		Fx.warn(fight.world, mid - dir * 8.0, Vector2(0.62, 16.0), TAUT, true, atan2(dir.x, dir.z), Color(1.0, 0.05, 0.05))
		var line := _thread(mid + Vector3(0, 0.55, 0), dir, 17.0)
		fight.later(TAUT, func() -> void:
			lines.erase(q)
			if is_instance_valid(line):
				var tw := line.create_tween()
				tw.tween_property(line, "scale", Vector3(9.0, 1.0, 9.0), 0.05)
				tw.tween_property(line, "scale", Vector3(0.01, 1.0, 0.01), 0.16)
				tw.tween_callback(line.queue_free)
			if dead:
				return
			fight.snd.play("clang", -10.0, 1.9)
			var d := fight.hero.position - mid
			if absf(d.dot(side)) < 0.42:
				fight.hurt_hero(self, 1.0, fight.hero.position - side * signf(d.dot(side) + 0.001)))


func _children() -> void:
	for i in 3 if hp > full * 0.5 else 4:
		var a := facing + (i - 1.0) * 0.9
		var at: Vector3 = fight.world.hold_in(position + Vector3(sin(a), 0, cos(a)) * 1.7, 0.3)
		Paper.scraps(fight.world, at + Vector3(0, 0.4, 0), 12)
		var p := fight.spawn("paper", at)
		p.strengthen(full / float(data.hp), atk / float(data.atk) * 2.4)
	fight.snd.play("leaf", 1.0, 1.3)


## Lamps let go from the mast: first where he stands, then where he may run.
func _lamps() -> void:
	var h := fight.hero.position
	fight.eruption(self, h, 1.35, 0.95, 1.0)
	for i in 7 if hp > full * 0.5 else 10:
		var a := randf() * TAU
		fight.eruption(self, fight.world.hold_in(h + Vector3(sin(a), 0, cos(a)) * randf_range(1.9, 4.6), 0.2), 1.05, 1.15 + 0.13 * i, 0.9)


func _fold() -> void:
	_folds += 1
	_last = "fold"
	var h := fight.hero.position
	var from := randf() * TAU
	var mine := randi() % 4
	Paper.scraps(fight.world, chest(), 30)
	for i in 4:
		var a := from + TAU * i / 4.0
		var at: Vector3 = fight.world.hold_in(h + Vector3(sin(a), 0, cos(a)) * 3.5, 0.5)
		if i == mine:
			position = at
		else:
			var f := fight.spawn("fold", at)
			f.strengthen(full / float(data.hp), atk / float(data.atk) * 3.0)
	var v := to_hero()
	facing = atan2(v.x, v.z)
	body.rotation.y = facing
	anim.stop()
	anim.play("cast", 0.15, 0.35)
	go("fold")
	fight.snd.play("leaf", 2.0, 0.9)
	fight.hud.say("四个她，只有一个有影子。")


func _unfold() -> void:
	_wrist.visible = false
	for f: Fold in _doubles():
		f.away()


func take(b: Dictionary, from: Vector3, force: float, heavy := false) -> bool:
	var was := state
	var hit := super(b, from, force * 0.5, heavy)
	if hit and was == "fold" and not dead:
		_unfold()
		fight.hud.say("找着了。")
		anim.stop()
		anim.play("dodge", 0.1, 0.4)
		go("hurt")
	return hit


func threat() -> Vector3:
	for q: Array in lines:
		var side := Vector3(q[2].z, 0, -q[2].x)
		var d: float = (fight.hero.position - q[1]).dot(side)
		if absf(d) < 0.55 and is_instance_valid(self):
			return side * (signf(d) if d != 0.0 else 1.0)
	return Vector3.ZERO


func _stagger() -> void:
	if state in ["cast", "step", "fold", "hurt"]:
		return
	super()


func _die(away: Vector3) -> void:
	_unfold()
	for f in fight.foes.duplicate():
		if is_instance_valid(f) and f is Paper and not f.dead:
			f.hp = 0.0
			f._die(Vector3.ZERO)
	if fight.world.trip or fight.trial > 0:
		super(away)
	else:
		give_in()
		_gone = 0.0
		mat.set_shader_parameter("gone", 0.0)
		_halo.light_energy = 0.4
