class_name Mate
extends Node3D
## 同行的人. Walks beside the hero and fights in his own way: 陆沉舟 darts, 沈怀璧 freezes and shelters, 纸衣娘 binds from
## afar, 血衣客 drags them together. Nothing strikes him; what he is worth stands in Bond.

const CUT := [["slash1", 0.86, 0.46, 0.76], ["slash2", 0.92, 0.42, 0.74], ["slash1", 0.80, 0.56, 1.00]]     # clip, rate, blow, end
const SPEED := {"lu": 5.6, "umb": 4.4, "seam": 4.0, "elder": 3.0}
const TINT := {"lu": Color(0.35, 0.65, 1.0), "umb": Color(0.80, 0.90, 1.0), "seam": Color(1.0, 0.30, 0.22), "elder": Color(1.0, 0.42, 0.16)}
const WAIT := {"lu": 8.0, "umb": 9.0, "seam": 9.0, "elder": 11.0}        # between two of what only he can do

var fight: Fight
var id := ""
var body: Node3D
var anim: AnimationPlayer
var mat: ShaderMaterial
var facing := 0.0
var state := "walk"          # walk, cut, dash, cast, slip
var t := 0.0
var cool := 3.0
var _rest := 0.4
var _shelter := 0.0          # until the umbrella may be opened again
var _mark: Foe
var _n := 0
var _done := false
var _next := ""
var _to := Vector3.ZERO
var _dir := Vector3.FORWARD
var _side := 1.0
var _gone := 1.0
var _tall := 1.8
var _umb: Umbrella
var seat: Seated
var _path: Array[Vector3] = []
var _after := Vector3.ZERO
var _by := Vector3.INF       # what he sits before
var _hush := 0.0
var _speaking := {}


static func join(f: Fight, who: String) -> Mate:
	var m := Mate.new()
	m.fight = f
	m.id = who
	f.world.add_child(m)
	m.position = f.world.hold_in(f.hero.position + Vector3(-1.4, 0, 0.9), 0.35)
	f.mate = m
	return m


func _ready() -> void:
	var d: Dictionary = Book.FOES[id]
	_tall = d.tall
	body = (load("res://art/%s.glb" % d.model) as PackedScene).instantiate()
	add_child(body)
	anim = body.find_children("*", "AnimationPlayer", true, false)[0]
	for n: String in ["idle", "run", "walk"]:
		if anim.has_animation(n):
			anim.get_animation(n).loop_mode = Animation.LOOP_LINEAR
	var mi := body.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	mat = ShaderMaterial.new()
	mat.shader = load("res://fx/foe.gdshader")
	mat.set_shader_parameter("noise", Fx.noise())
	var was := mi.mesh.surface_get_material(0) as StandardMaterial3D
	if id != "elder":
		mat.set_shader_parameter("painted", 1.0)
		mat.set_shader_parameter("cloth", was.albedo_texture)
		mat.set_shader_parameter("grain", 0.0)
		if was.normal_texture:
			mat.set_shader_parameter("bumps", was.normal_texture)
	mi.set_surface_override_material(0, mat)
	mi.layers = 3
	mi.extra_cull_margin = 1.0
	if id == "umb":
		_umb = Umbrella.new()
		body.add_child(_umb)
		_shoulder()
	anim.play("idle")
	facing = fight.hero.facing


func _shoulder() -> void:
	_umb.position = Vector3(0.22, 0.98, -0.02)
	_umb.rotation_degrees = Vector3(-42, 0, -20)


func chest() -> Vector3:
	return global_position + Vector3(0, _tall * 0.55, 0)


func ahead() -> Vector3:
	return Vector3(sin(facing), 0, cos(facing))


func go(s: String) -> void:
	state = s
	t = 0.0
	_done = false


func say(when: String, sure := false) -> void:
	if not sure and (_hush > 0.0 or fight.hud.muttering()):
		return
	var all: Array = Bond.SAYS[id][when]
	var i: int = _speaking.get(when, randi() % all.size())
	_speaking[when] = i + 1
	_hush = 9.0
	fight.hud.mutter(self, all[i % all.size()], _tall + 0.32)


func _process(delta: float) -> void:
	t += delta
	cool -= delta
	_rest -= delta
	_shelter -= delta
	_hush -= delta
	if state != "slip":
		_gone = maxf(0.0, _gone - delta * 1.8)
	mat.set_shader_parameter("gone", _gone)
	if _umb and _umb.get_parent() == body:
		_umb.visible = _gone < 0.5
	if is_instance_valid(seat):
		facing = lerp_angle(facing, atan2(_by.x - position.x, _by.z - position.z), 1.0 - exp(-delta * 4.0))
	elif not _path.is_empty():
		_go_over(delta)
	elif fight.world.quiet() or fight.hero.dead:
		_clip("idle")
		var h := fight.hero.position - position
		facing = lerp_angle(facing, atan2(h.x, h.z), 1.0 - exp(-delta * 4.0))
	else:
		_live(delta)
		position = fight.world.hold_in(position, 0.35)
	body.rotation.y = lerp_angle(body.rotation.y, facing, 1.0 - exp(-delta * 13.0))


## Gets up, goes round to another place, and sits down again.
func move_over(path: Array[Vector3], by: Vector3) -> void:
	seat.up()
	seat.tree_exited.connect(func() -> void: _path = path)
	_after = by


func _go_over(delta: float) -> void:
	var d := _path[0] - position
	d.y = 0.0
	if d.length() < 0.08:
		_path.pop_front()
		if _path.is_empty():
			sit_down(_after)
		return
	position += d.normalized() * minf(1.5 * delta, d.length())
	facing = lerp_angle(facing, atan2(d.x, d.z), 1.0 - exp(-delta * 9.0))
	_clip("walk" if anim.has_animation("walk") else "run", 0.5)


## By the fire. He looks at `at`.
func sit_down(at: Vector3) -> void:
	_by = at
	var with: Array[Node3D] = []
	if _umb:
		with.append(_umb)
	seat = Seated.down(self, body, anim, false, with, id != "lu", id == "lu")


func _live(delta: float) -> void:
	var hero := fight.hero
	if hero.hp < float(Me.s.hp) * 0.42 and not fight.foes.is_empty():
		if id == "umb" and _shelter <= 0.0 and state == "walk":
			_open_over()
		else:
			say("low")
	match state:
		"walk": _walk(delta)
		"cut":
			var c: Array = CUT[_n]
			if t < 0.2:
				_face_mark(9.0, delta)
				position += ahead() * 2.0 * delta
			if _n == 2 and t > 0.40 and t < 0.76:
				facing += TAU / 0.36 * delta
			if not _done and t > float(c[2]):
				_done = true
				_slash()
			if t > float(c[3]):
				if _n < (2 if id == "lu" else 1) and _alive() and _far() < 2.6:
					_n += 1
					_cut()
				else:
					_rest = randf_range(0.5, 1.1) if id == "lu" else randf_range(0.8, 1.6)
					go("walk")
		"dash":
			if t < 0.32:
				_face_mark(14.0, delta)
				_dir = ahead()
				_to = position
			elif t < 0.48:
				position += _dir * 6.0 / 0.16 * delta
			elif not _done:
				_done = true
				_run_through(_to, position)
			if t > 0.95:
				_rest = 0.3
				go("walk")
		"cast":
			_face_mark(6.0, delta)
			if not _done and t > 0.42:
				_done = true
				call("_" + _next)
			if t > 0.95:
				_rest = {"needles": 0.7, "burst": 1.1}.get(_next, 0.6)
				go("walk")
		"slip":
			_gone = clampf(1.0 - absf(t - 0.22) / 0.22, 0.0, 1.0)
			if t > 0.22 and not _done:
				_done = true
				position = fight.world.hold_in(_to, 0.35)
			if t > 0.44:
				_gone = 0.0
				if _next == "join":
					_strike_with_him()
				go("walk")


func _alive() -> bool:
	return is_instance_valid(_mark) and not _mark.dead


func _far() -> float:
	return Vector2(_mark.position.x - position.x, _mark.position.z - position.z).length() - float(_mark.data.radius)


func _face_mark(rate: float, delta: float) -> void:
	if _alive():
		var d := _mark.position - position
		facing = lerp_angle(facing, atan2(d.x, d.z), 1.0 - exp(-delta * rate))


## 陆沉舟 looks for the one that stands alone; the others help where the hero is.
func _choose() -> void:
	_mark = null
	var best := 1e9
	for f in fight.foes:
		if not is_instance_valid(f) or f.dead or f.position.distance_to(fight.hero.position) > 10.0:
			continue
		var s := f.position.distance_to(position)
		if id == "lu":
			s = s * 0.6 + maxf(0.0, 4.0 - f.position.distance_to(fight.hero.position)) * 0.5
		if s < best:
			best = s
			_mark = f


func _walk(delta: float) -> void:
	var hero := fight.hero
	if not _alive() or t > 2.5:
		_choose()
		t = 0.0
	var goal := hero.position + Vector3(cos(hero.facing) * 1.3 * _side, 0, -sin(hero.facing) * 1.3 * _side) - Vector3(sin(hero.facing), 0, cos(hero.facing)) * 1.0
	var reach := 0.45
	if position.distance_to(hero.position) > 9.0:
		_slip_to(goal, "")
		return
	if _alive():
		goal = _mark.position
		reach = float(_mark.data.radius) + {"lu": 1.25, "umb": 1.35, "seam": 4.6, "elder": 4.0}[id]
		if cool <= 0.0 and _own():
			return
		if _far() < reach + 0.25 and _rest <= 0.0:
			if id in ["lu", "umb"]:
				_n = 0
				_cut()
			else:
				_cast("needles" if id == "seam" else "burst")
			return
	var d := goal - position
	d.y = 0.0
	var far := d.length()
	var v := Vector3.ZERO
	if far > reach:
		v = d / far * minf(SPEED[id], maxf(1.2, (far - reach) * 2.4 + 0.6))
	elif _alive() and id in ["seam", "elder"] and far < 2.6:
		v = -d / maxf(far, 0.01) * 2.0
	elif _alive():
		v = Vector3(d.z, 0, -d.x).normalized() * 0.7 * _side
	# not through him
	var off := position - hero.position
	off.y = 0.0
	if off.length() < 0.8:
		v += off.normalized() * 2.0
	position += v * delta
	if v.length() > 0.9:
		_clip("run", clampf(v.length() / 4.2, 0.6, 1.3))
	else:
		_clip("idle")
	if _alive():
		_face_mark(8.0, delta)
	elif v.length() > 0.5:
		facing = lerp_angle(facing, atan2(v.x, v.z), 1.0 - exp(-delta * 8.0))
	else:
		facing = lerp_angle(facing, hero.facing, 1.0 - exp(-delta * 2.0))


func _clip(n: String, rate := 1.0) -> void:
	if n == "run" and not anim.has_animation("run"):
		n = "walk"
	if anim.current_animation != n:
		anim.play(n, 0.2)
	anim.speed_scale = rate


func _hit(f: Foe, power: float, push: float, heavy := false) -> void:
	fight.mate_hit(self, f, power, push, heavy)


func _cut() -> void:
	var c: Array = CUT[_n]
	anim.stop()
	anim.speed_scale = 1.0
	anim.play(c[0], 0.08, c[1])
	go("cut")


func _slash() -> void:
	fight.snd.play("whoosh", -9.0, [1.15, 1.05, 0.85][_n])
	var a := position + Vector3(0, 1.0, 0) + ahead() * 0.9
	var s := Vector3(ahead().z, 0, -ahead().x)
	Slit.open(fight.world, a - s * 1.1 + Vector3(0, 0.35 if _n == 0 else -0.3, 0), a + s * 1.1 + Vector3(0, -0.3 if _n == 0 else 0.35, 0), 0.10)
	for f in fight.foes.duplicate():
		if is_instance_valid(f) and not f.dead and Book.in_sweep(position, facing, f.position, f.data.radius, 2.3, 130.0 if _n < 2 else 360.0):
			_hit(f, [0.85, 0.85, 1.25][_n], 1.6)
			if id == "umb":
				f.chill = maxf(f.chill, 1.6)


## What only he can do. False when there is no use for it now.
func _own() -> bool:
	match id:
		"lu":
			if _far() < 1.2 or _far() > 5.5:
				return false
			go("dash")
			anim.stop()
			anim.speed_scale = 1.0
			anim.play("slash2", 0.08, 0.72)
			fight.snd.play("draw", -10.0, 1.3)
			Fx.warn(fight.world, position, Vector2(0.8, 6.0), 0.32, true, atan2((_mark.position - position).x, (_mark.position - position).z), Color(0.20, 0.55, 0.85))
		"umb":
			if _far() > 2.0:
				return false
			_cast("frost")
		"seam":
			if _near(position, 7.5).size() < 2:
				return false
			_cast("bind")
		"elder":
			if _near(_mark.position, 4.5).size() < 2:
				return false
			_cast("drag")
	cool = float(WAIT[id]) * (0.75 if Bond.tier(Me.d, id) >= 2 else 1.0)
	return true


func _near(p: Vector3, r: float) -> Array[Foe]:
	return fight.foes.filter(func(f: Foe) -> bool: return is_instance_valid(f) and not f.dead and f.position.distance_to(p) < r)


func _cast(what: String) -> void:
	_next = what
	anim.stop()
	anim.speed_scale = 1.0
	anim.play("cast", 0.10, 1.15)
	go("cast")


## 陆沉舟: a thrust that ends behind them.
func _run_through(a: Vector3, b: Vector3) -> void:
	Slit.open(fight.world, a + Vector3(0, 1.0, 0), b + Vector3(0, 1.0, 0), 0.26)
	fight.snd.play("clang", -8.0, 1.2)
	for f in fight.foes.duplicate():
		if is_instance_valid(f) and not f.dead and Geometry3D.get_closest_point_to_segment(f.position, a, b).distance_to(f.position) < 0.8 + float(f.data.radius):
			_hit(f, 2.1, 2.0, true)


## 沈怀璧: the snow stands still around him.
func _frost() -> void:
	fight.snd.play("ice", -5.0)
	Fx.warn(fight.world, position, Vector2.ONE * 6.0, 0.25, false, 0.0, Color(0.50, 0.80, 1.0))
	Fx.burst(fight.world, position + Vector3(0, 0.3, 0), Color(1.1, 1.4, 1.8), 60, 6.0, 0.9, 0.06, Vector3.UP, 80, -3.0)
	for f in _near(position, 3.1):
		_hit(f, 1.3, 2.5, true)
		f.chill = 3.0


## Snow does not fall under it, and neither does anything else.
func _open_over() -> void:
	_shelter = 26.0
	say("low", true)
	fight.snd.play("bell", -6.0, 0.9)
	var hero := fight.hero
	hero.safe = maxf(hero.safe, 2.4)
	hero.heal(0.12)
	Fx.warn(fight.world, hero.position, Vector2.ONE * 2.6, 2.2, false, 0.0, Color(0.30, 0.95, 0.65))
	_umb.reparent(hero)
	_umb.shine(true)
	var tw := _umb.create_tween().set_parallel()
	tw.tween_property(_umb, "position", Vector3(0, 1.35, 0), 0.25)
	tw.tween_property(_umb, "rotation", Vector3(0.08, 0, 0.06), 0.25)
	fight.later(2.5, func() -> void:
		if is_instance_valid(_umb) and is_inside_tree():
			_umb.shine(false)
			_umb.reparent(body)
			_shoulder())


## 纸衣娘: three needles, each on its own thread.
func _needles() -> void:
	var all := _near(position, 8.0)
	all.sort_custom(func(a: Foe, b: Foe) -> bool: return a.position.distance_to(position) < b.position.distance_to(position))
	fight.snd.play("string", -13.0, 1.5)
	for i in 3:
		var f: Foe = _mark if i == 0 or all.is_empty() else all[i % all.size()]
		if not is_instance_valid(f) or f.dead:
			continue
		fight.thread(chest() + ahead() * 0.4 + Vector3(0, 0.2, 0), f.chest())
		_hit(f, 0.62, 0.6)


func _bind() -> void:
	fight.snd.play("string", -6.0, 0.8)
	var all := _near(position, 7.5).slice(0, 5 if Bond.tier(Me.d, id) >= 2 else 4)
	for i in all.size():
		var f: Foe = all[i]
		if not is_instance_valid(f) or f.dead:
			continue
		fight.thread(f.chest(), (all[(i + 1) % all.size()] as Foe).chest() if all.size() > 1 else chest())
		fight.thread(chest(), f.chest())
		f.chill = 3.5
		_hit(f, 0.9, 0.0, true)


## 血衣客: it opens under them.
func _burst() -> void:
	if _alive():
		_open_under(_mark.position, 1.5, 1.35, 0.35)


func _drag() -> void:
	if not _alive():
		return
	var o := _mark.position
	fight.snd.play("blood", -6.0, 0.8)
	for f in _near(o, 5.0):
		var d := o - f.position
		d.y = 0.0
		f.push = d.normalized() * minf(d.length() * 2.6, 9.0)
		fight.thread(f.chest(), o + Vector3(0, 0.4, 0))
	_open_under(o, 2.3, 2.0, 0.6)


func _open_under(o: Vector3, r: float, power: float, wait: float) -> void:
	Fx.warn(fight.world, o, Vector2.ONE * r * 2.0, wait, false, 0.0, Color(0.10, 0.62, 0.85))
	fight.later(wait, func() -> void:
		if not is_inside_tree():
			return
		Fx.burst(fight.world, o + Vector3(0, 0.1, 0), Color(2.4, 0.62, 0.12), 44, 7.0, 0.6, 0.09, Vector3.UP, 24, -9.0)
		Fx.light(fight.world, o, Color(1, 0.45, 0.12), 4.0, 3.6, 0.3)
		fight.snd.play("boom", -11.0, 1.3)
		for f in _near(o, r + 0.3):
			_hit(f, power, 1.5, true)
			f.burn(2.0))


func _slip_to(p: Vector3, then_: String) -> void:
	_to = p
	_next = then_
	go("slip")
	fight.snd.play("qi", -14.0, 1.6)


## 合剑: the hero has let go of everything he has, and so does he.
func together() -> void:
	if Bond.tier(Me.d, id) < 2:
		return
	if not _alive():
		_choose()
	if not _alive():
		return
	say("join", true)
	_slip_to(_mark.position - ahead() * 1.2, "join")


func _strike_with_him() -> void:
	var o := _mark.position if _alive() else position + ahead()
	facing = atan2(o.x - position.x, o.z - position.z)
	anim.stop()
	anim.speed_scale = 1.0
	anim.play("cast" if id in ["seam", "elder"] else "slash2", 0.05, 1.2)
	fight.hud.word(o + Vector3(0, 2.4, 0), "合剑")
	fight.snd.play("clang", -3.0, 0.8)
	fight.shake(0.10)
	for a: float in [0.6, -0.7, 1.9]:
		var v := Vector3(sin(facing + a), 0.25 * signf(a), cos(facing + a)) * 3.0
		Slit.open(fight.world, o + Vector3(0, 1.0, 0) - v, o + Vector3(0, 1.0, 0) + v, 0.30)
	for f in _near(o, 3.4):
		_hit(f, 3.0, 4.0, true)


## 替你挡一次. True when the blow that would have ended him went elsewhere.
func stands_in() -> bool:
	if Bond.tier(Me.d, id) < 3 or Me.d.mates.used:
		return false
	Me.d.mates.used = true
	position = fight.world.hold_in(fight.hero.position + Vector3(sin(fight.hero.facing), 0, cos(fight.hero.facing)) * 0.8, 0.35)
	_gone = 0.0
	facing = fight.hero.facing
	say("save", true)
	fight.hud.title(Bond.MATES[id].name)
	Fx.burst(fight.world, chest(), TINT[id] * 2.4, 60, 6.0, 0.9, 0.07, Vector3.UP, 180, 0.0)
	fight.snd.play("bell", 0.0, 0.7)
	for f in _near(position, 3.0):
		_hit(f, 1.0, 7.0, true)
	return true
