class_name Relic
extends Node3D
## 法宝: the treasure that hangs in the air behind his shoulder and goes out when it is called. One node for one treasure;
## it does its own work and then comes back. What it is worth stands in Book.MOVES, what it is called in Arts.ALL.

const TALL := {"seal": 0.40, "gourd": 0.46, "mirror": 0.50, "qlamp": 0.52, "rbell": 0.42, "rope": 0.40}      # metres, when at rest
const TINT := {"seal": Color(0.30, 0.95, 0.62), "gourd": Color(0.72, 0.40, 1.0), "mirror": Color(0.60, 0.85, 1.2), "qlamp": Color(0.25, 1.0, 0.72), "rbell": Color(1.0, 0.72, 0.30), "rope": Color(1.0, 0.78, 0.28)}

var fight: Fight
var id := ""
var move := {}
var _model: Node3D          # its feet at the origin, one metre tall
var _spin := 0.0
var _t := 0.0
var _out := false           # it is at work
var _from := Vector3.ZERO
var _to := Vector3.ZERO
var _step := 0
var _tick := 0.0
var _full := 0              # what the gourd has swallowed
var _mats: Array = []
var _shapes: Array = []     # what it has laid on the ground or in the air for the time being
var _glow: OmniLight3D
var _show := 0.0


static func bring(f: Fight, which: String) -> Relic:
	var r := Relic.new()
	r.fight = f
	r.id = which
	f.world.add_child(r)
	r.position = f.hero.position + Vector3(0, 1.6, 0)
	return r


func _ready() -> void:
	_model = Node3D.new()
	add_child(_model)
	var g := (load("res://art/relics/%s.glb" % id) as PackedScene).instantiate() as Node3D
	var m := g.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	var box := m.mesh.get_aabb()
	var k := 1.0 / maxf(box.size.y, box.size.x if id == "rope" else 0.0)
	g.scale = Vector3.ONE * k
	g.position = -(box.position + box.size * Vector3(0.5, 0.0, 0.5)) * k
	var skin := (m.get_active_material(0) as StandardMaterial3D).duplicate() as StandardMaterial3D
	skin.emission_enabled = true
	skin.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	skin.emission_texture = skin.albedo_texture
	skin.emission = Color.WHITE
	skin.emission_energy_multiplier = 0.45        # it is never quite dark, whatever the night
	m.set_surface_override_material(0, skin)
	_mats.append(skin)
	_model.add_child(g)
	_glow = OmniLight3D.new()
	_glow.light_color = TINT[id]
	_glow.omni_range = 2.4
	_glow.light_energy = 0.0
	_glow.light_volumetric_fog_energy = 0.3
	add_child(_glow)            # not on the model: a light that is scaled lights the mist in a box
	_model.scale = Vector3.ONE * 0.01


func busy() -> bool:
	return _out


func leave() -> void:
	_clear()
	set_process(false)
	queue_free()


func _exit_tree() -> void:
	_shapes.clear()


func _clear() -> void:
	for s: Node in _shapes:
		if is_instance_valid(s):
			s.queue_free()
	_shapes.clear()


## Sends it out. `at` is where the pointer lies.
func call_out(m: Dictionary, at: Vector3) -> void:
	_clear()
	move = m
	_out = true
	_t = 0.0
	_step = 0
	_tick = 0.0
	_full = 0
	_from = position
	var to := at - fight.hero.position
	to.y = 0.0
	_to = fight.world.hold_in(fight.hero.position + to.limit_length(float(m.get("far", 6.5))), 0.0)
	Fx.star(fight.world, position + Vector3(0, 0.2, 0), TINT[id] * 1.6, 1.0, 0.22)
	fight.snd.play("qi", -6.0, 1.25)
	fight.hud.word(fight.hero.position + Vector3(0, 2.1, 0), Arts.ALL[id].name)


func _process(delta: float) -> void:
	_t += delta
	var h := fight.hero
	if _out:
		call("_" + id, delta)
	else:
		# at rest: behind the right shoulder, rising and falling a little
		var side := Vector3(cos(h.facing), 0, -sin(h.facing)) * -0.62 - Vector3(sin(h.facing), 0, cos(h.facing)) * 0.42
		var want := h.position + side + Vector3(0, 1.42 + 0.07 * sin(_t * 1.9), 0)
		position = position.lerp(want, 1.0 - exp(-delta * 5.5))
		_spin += delta * 0.8
		_model.rotation = Vector3(0, _spin, 0)
		_size(TALL[id], delta, 7.0)
	var seen: bool = _out or not (fight.world.peace or fight.world.quiet() or h.dead)
	_show = move_toward(_show, 1.0 if seen else 0.0, delta * 3.0)
	_model.visible = _show > 0.01
	var ready: bool = _out or float(h.cool.get("relic", 0.0)) <= 0.0
	_mats[0].emission_energy_multiplier = lerpf(_mats[0].emission_energy_multiplier, 0.42 if _out else (0.50 if ready else 0.10), 1.0 - exp(-delta * 6.0))
	_glow.light_energy = (1.6 if _out else (0.5 if ready else 0.0)) * _show * float(fight.world.gleam)


func _size(want: float, delta: float, rate: float) -> void:
	var s := lerpf(_model.scale.x, want * maxf(_show, 0.02), 1.0 - exp(-delta * rate))
	_model.scale = Vector3.ONE * maxf(s, 0.004)


func _home() -> void:
	_out = false
	_t = 0.0
	_clear()


## Something flat on the ground that turns, `r` metres out from its middle.
func _whirl(at: Vector3, r: float, tint: Vector3, edge: Vector3, turn: float) -> ShaderMaterial:
	var s := ShaderMaterial.new()
	s.shader = load("res://fx/swirl.gdshader")
	for q: Array in [["noise", Fx.noise()], ["tint", tint], ["edge", edge], ["turn", turn]]:
		s.set_shader_parameter(q[0], q[1])
	var p := PlaneMesh.new()
	p.size = Vector2.ONE * r * 2.0
	var m := MeshInstance3D.new()
	m.mesh = p
	m.material_override = s
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fight.world.add_child(m)
	m.global_position = Vector3(at.x, 0.05, at.z)
	_shapes.append(m)
	return s


# ---------------------------------------------------------------- each does its own work

## 镇山印: rises, grows to the size of a cart, and comes down.
func _seal(delta: float) -> void:
	const UP := 0.42
	const FALL := 0.13
	var top := _to + Vector3(0, 5.6, 0)
	if _step == 0:
		_step = 1
		Fx.warn(fight.world, _to, Vector2.ONE * float(move.radius) * 2.0, UP + 0.12 + FALL, false, 0.0, Color(0.10, 0.85, 0.45))
	_spin = lerp_angle(_spin, 0.35, 1.0 - exp(-delta * 8.0))
	_model.rotation = Vector3(0, _spin, 0)
	if _t < UP + 0.12:
		position = _from.lerp(top, smoothstep(0.0, UP, _t))
		_size(2.5, delta, 9.0)
	elif _step == 1:
		position = top.lerp(_to, minf(1.0, (_t - UP - 0.12) / FALL))
		if _t > UP + 0.12 + FALL:
			_step = 2
			position = _to
			for f in fight.foes.duplicate():
				if is_instance_valid(f) and f.position.distance_to(_to) < float(move.radius) + float(f.data.radius):
					if fight.strike(f, move.power, move.push, true, _to):
						f.bind(1.5)
			for o in fight.orbs.duplicate():
				if Vector2(o.position.x - _to.x, o.position.z - _to.z).length() < float(move.radius):
					o.burst()
			var n := Nova.at(fight, _to, float(move.radius) * 1.35, 0.0, 0.0)
			n.empty = true
			n.tint = Color(0.10, 0.55, 0.30)
			n.edge = Color(0.8, 1.2, 0.7)
			n.seconds = 0.24
			Fx.dust(fight.world, _to, 26, 1.7, 5.0)
			Fx.burst(fight.world, _to + Vector3(0, 0.2, 0), Color(0.4, 2.0, 1.0), 40, 8.0, 0.6, 0.07, Vector3.UP, 82, -8.0)
			Fx.light(fight.world, _to + Vector3(0, 1.0, 0), Color(0.4, 1.0, 0.6), 6.0, 6.0, 0.4)
			fight.snd.play("boom", 0.0, 0.62)
			fight.snd.play("rock", -1.0, 0.7)
			fight.snd.play("bell", -9.0, 0.6)
			fight.shake(0.30)
			fight.stop(0.08)
	elif _t > 1.35:
		_home()


## 紫金葫芦: hangs mouth down over a whirl, draws everything in, and gives it back all at once.
func _gourd(delta: float) -> void:
	const LASTS := 2.3
	var reach := float(move.radius)
	var over := _to + Vector3(0, 2.7, 0)
	if _step == 0:
		_step = 1
		_whirl(_to, reach, Vector3(0.12, 0.035, 0.28), Vector3(0.9, 0.52, 0.18), 1.0)
		fight.snd.play("blood", -8.0, 0.7)
	if _step == 1:
		position = position.lerp(over, 1.0 - exp(-delta * 9.0))
		_size(1.35, delta, 8.0)
		_spin += delta * 5.0
		var lean := smoothstep(0.05, 0.35, _t) * PI * 0.80
		_model.rotation = Vector3(lean, _spin, 0)
		_model.position = Vector3(0, 0.6 * smoothstep(0.05, 0.35, _t), 0)
		var force := smoothstep(0.1, 0.5, _t)
		(_shapes[0].material_override as ShaderMaterial).set_shader_parameter("power", force * 0.9)
		for f in fight.foes:
			if f.dead or f.state == "enter":
				continue
			var v := _to - f.position
			v.y = 0.0
			if v.length() < reach + 0.8 and v.length() > 0.5:
				f.position += v.normalized() * minf(v.length() - 0.5, (0.7 if f.data.get("boss", false) else 3.4) * force * delta)
		for o in fight.orbs.duplicate():
			if Vector2(o.position.x - _to.x, o.position.z - _to.z).length() < reach:
				_full += 1
				o.burst()
		_tick -= delta
		if _tick <= 0.0 and _t > 0.3:
			_tick = 0.30
			for f in fight.foes.duplicate():
				if is_instance_valid(f) and Vector2(f.position.x - _to.x, f.position.z - _to.z).length() < reach:
					fight.strike(f, float(move.bite) * float(move.power), 0.0)
			for i in 5:
				var a := randf() * TAU
				var p := _to + Vector3(sin(a), 0, cos(a)) * reach * randf_range(0.5, 1.0)
				Fx.burst(fight.world, p + Vector3(0, 0.2, 0), Color(1.1, 0.6, 1.9), 4, 5.0, 0.55, 0.06, (over - p).normalized(), 8, 0.0)
		if _t > LASTS:
			_step = 2
			var n := Nova.at(fight, _to, reach * 1.15, float(move.power) * (1.0 + 0.12 * mini(_full, 6)), 6.0)
			n.tint = Color(0.40, 0.16, 0.72)
			n.edge = Color(1.4, 1.0, 0.5)
			n.seconds = 0.30
			Fx.burst(fight.world, _to + Vector3(0, 0.5, 0), Color(1.4, 0.8, 2.2), 60, 9.0, 0.7, 0.07, Vector3.UP, 85, -3.0)
			fight.snd.play("boom", -2.0, 0.9)
			fight.snd.play("whoosh", -3.0, 0.6)
			fight.shake(0.16)
			_model.position = Vector3.ZERO
			_home()


## 照骨镜: turns its face to the enemy; whatever stands in its light goes stiff with cold.
func _mirror(delta: float) -> void:
	const LASTS := 1.7
	var h := fight.hero
	var to := h.aim - h.position
	to.y = 0.0
	if to.length() < 0.3:
		to = Vector3(sin(h.facing), 0, cos(h.facing))
	var want := atan2(to.x, to.z)
	if _step == 0:
		_step = 1
		_spin = want
		var s := ShaderMaterial.new()
		s.shader = load("res://fx/ray.gdshader")
		s.set_shader_parameter("noise", Fx.noise())
		for k in 1:
			var q := PlaneMesh.new()
			q.size = Vector2(float(move.wide) * 2.0, float(move.reach))
			var m := MeshInstance3D.new()
			m.mesh = q
			m.material_override = s
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			fight.world.add_child(m)
			_shapes.append(m)
		fight.snd.play("ice", -3.0, 0.8)
		fight.snd.play("bell", -10.0, 1.6)
	_spin = lerp_angle(_spin, want, 1.0 - exp(-delta * 6.0))
	var way := Vector3(sin(_spin), 0, cos(_spin))
	position = position.lerp(h.position + way * 0.75 + Vector3(0, 0.95, 0), 1.0 - exp(-delta * 14.0))
	_model.rotation = Vector3(0, _spin, 0)
	_size(1.05, delta, 9.0)
	var power := smoothstep(0.12, 0.30, _t) * (1.0 - smoothstep(LASTS - 0.2, LASTS, _t))
	for m: MeshInstance3D in _shapes:
		m.global_position = h.position + way * (0.9 + float(move.reach) * 0.5) + Vector3(0, 0.55, 0)
		m.rotation = Vector3(0, _spin + PI, 0)
	(_shapes[0].material_override as ShaderMaterial).set_shader_parameter("power", power)
	_tick -= delta
	if _tick <= 0.0 and power > 0.5:
		_tick = 0.16
		for f in fight.foes.duplicate():
			if is_instance_valid(f) and _lit(f.position, way, float(f.data.radius)):
				if fight.strike(f, move.power, 0.25):
					f.chill = maxf(f.chill, 2.6)
					_tally(f)
		for o in fight.orbs.duplicate():
			if _lit(o.position, way, 0.2):
				o.burst()
		var u := randf_range(1.5, float(move.reach) - 1.0)
		Fx.burst(fight.world, h.position + way * u + Vector3(0, 0.6, 0), Color(0.9, 1.4, 2.0), 6, 1.6, 0.6, 0.05, way, 60, 0.0)
	if _t > LASTS:
		_home()


## A second in the light is enough to freeze him where he stands.
func _tally(f: Foe) -> void:
	var n := int(f.get_meta("lit", 0)) + 1
	if n >= 5:
		n = 0
		if f.bind(1.2):
			Fx.burst(fight.world, f.chest(), Color(0.9, 1.5, 2.2), 22, 2.6, 0.7, 0.07, Vector3.UP, 180, 0.0)
			fight.snd.play("ice", -8.0, 1.3)
	f.set_meta("lit", n)


func _lit(p: Vector3, way: Vector3, r: float) -> bool:
	var v := p - fight.hero.position
	v.y = 0.0
	var on := v.dot(way)
	return on > 0.0 and on < float(move.reach) + 0.6 and (v - way * on).length() < float(move.wide) * lerpf(0.5, 0.9, clampf(on / 3.0, 0.0, 1.0)) + r


## 青鹤灯: set down on the ground. Inside its ring he mends and they burn.
func _qlamp(delta: float) -> void:
	const LASTS := 7.0
	var r := float(move.radius)
	if _step == 0:
		_step = 1
		_whirl(_to, r, Vector3(0.04, 0.30, 0.19), Vector3(0.45, 1.25, 0.80), 0.0)
		fight.snd.play("fire", -6.0, 0.8)
	position = position.lerp(_to, 1.0 - exp(-delta * 8.0))
	_model.rotation = Vector3(0, lerp_angle(_model.rotation.y, 0.5, 1.0 - exp(-delta * 6.0)), 0)
	_size(1.85, delta, 8.0)
	var power := smoothstep(0.1, 0.5, _t) * (1.0 - smoothstep(LASTS - 0.5, LASTS, _t))
	(_shapes[0].material_override as ShaderMaterial).set_shader_parameter("power", power * (0.9 + 0.1 * sin(_t * 9.0)))
	var h := fight.hero
	if h.position.distance_to(_to) < r and not h.dead:
		h.hp = minf(Me.s.hp, h.hp + float(Me.s.hp) * 0.024 * delta)
		h.qi = minf(Me.s.qi, h.qi + 3.0 * delta)
	_tick -= delta
	if _tick <= 0.0 and power > 0.5:
		_tick = 0.6
		if h.position.distance_to(_to) < r:
			Fx.burst(fight.world, h.position + Vector3(0, 0.3, 0), Color(0.5, 1.9, 1.1), 7, 1.4, 0.8, 0.05, Vector3.UP, 40, 1.4)
		for f in fight.foes.duplicate():
			if is_instance_valid(f) and f.position.distance_to(_to) < r + float(f.data.radius):
				if fight.strike(f, move.power, 0.0):
					f.burn(0.9)
		Fx.burst(fight.world, _to + Vector3(0, 1.45, 0), Color(0.3, 2.0, 1.2), 5, 0.9, 0.7, 0.07, Vector3.UP, 30, 1.6)
	if _t > LASTS:
		_home()


## 落魄钟: hangs over his head and is struck three times. Who has heard it strikes weaker.
func _rbell(delta: float) -> void:
	const TOLLS := [0.40, 1.10, 1.80]
	var h := fight.hero
	position = position.lerp(h.position + Vector3(0, 2.75, 0), 1.0 - exp(-delta * 10.0))
	_size(1.5, delta, 8.0)
	_spin = lerp_angle(_spin, 0.0, 1.0 - exp(-delta * 6.0))
	var since: float = _t - TOLLS[_step - 1] if _step > 0 else 9.0
	_model.rotation = Vector3(0.22 * sin(since * 14.0) * exp(-since * 3.0), _spin, 0.10 * sin(since * 11.0) * exp(-since * 3.0))
	if _step < 3 and _t >= TOLLS[_step]:
		_step += 1
		var n := Nova.at(fight, h.position, float(move.radius), move.power, move.push)
		n.tint = Color(0.26, 0.14, 0.03)
		n.edge = Color(0.85, 0.55, 0.20)
		n.seconds = 0.42
		n.dull = 5.0
		h.safe = maxf(h.safe, 0.30)
		fight.snd.play("bell", 0.0, 0.62 - 0.05 * _step)
		fight.snd.play("boom", -9.0, 0.7)
		Fx.star(fight.world, position + Vector3(0, 0.5, 0), Color(1.6, 1.1, 0.4), 1.5, 0.2)
		fight.shake(0.10)
	if _t > 2.35:
		_home()


## 捆仙索: runs from one to the next and leaves each of them tied.
func _rope(delta: float) -> void:
	if _step == 0:
		_step = 1
		_spin = 0.0
	_size(0.02, delta, 14.0)
	position = position.lerp(fight.hero.position + Vector3(0, 1.3, 0), 1.0 - exp(-delta * 8.0))
	_tick -= delta
	var most := int(move.count)
	if _tick <= 0.0 and _step <= most:
		_tick = 0.11
		var last: Vector3 = get_meta("last", fight.hero.position + Vector3(0, 1.2, 0)) if _step > 1 else fight.hero.position + Vector3(0, 1.2, 0)
		var seen: Array = get_meta("seen", []) if _step > 1 else []
		var best: Foe = null
		var score := 1e9
		for f in fight.foes:
			if f.dead or f.state == "enter" or f in seen:
				continue
			var d := f.position.distance_to(_to if _step == 1 else last * Vector3(1, 0, 1))
			if d < (7.0 if _step == 1 else 6.0) and d < score:
				score = d
				best = f
		if best == null:
			_step = most + 1
		else:
			seen.append(best)
			set_meta("seen", seen)
			set_meta("last", best.chest())
			Coil.run(fight.world, last, best.chest())
			fight.snd.play("whoosh", -8.0, 1.3 + 0.08 * _step)
			if fight.strike(best, move.power, 0.4, false, last * Vector3(1, 0, 1)) and best.bind(float(move.hold)):
				Coil.tie(best)
			_step += 1
	if _t > 0.9:
		_home()
