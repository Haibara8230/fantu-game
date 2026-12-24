class_name Passer
extends Person
## Someone with somewhere to be: walks a round of points, waits where the round says so, gives way to the hero.

var round_: Array = []          # [world place, seconds to stand there]
var speed := 0.95
var lines: Array = []           # what is said in passing, one at a time
var after: Node3D               # someone to run after, instead of the round
var _to := 0
var _wait := 0.0
var _hush := 0.0
var _said := 0
var _held := 0.0                 # how long the way has been taken


static func set_out(w: Node3D, id: String, tall_: float, round_: Array, speed_ := 0.95) -> Passer:
	var p := Passer.new()
	p.who = id
	p.world = w
	p.speed = speed_
	p.round_ = round_
	w.add_child(p)
	p.global_position = round_[0][0]
	if ResourceLoader.exists("res://art/people/%s.glb" % LIKE.get(id, id)):
		p._dress(tall_)
	else:
		p.body = Node3D.new()
		p.add_child(p.body)
	if id == "scholar":
		p._mat.set_shader_parameter("tint", Color(0.66, 0.72, 0.74))
	p._to = 1 % round_.size()
	p._hush = randf_range(2.0, 9.0)
	return p


## Somewhere along the round already, so that not everybody starts at the corner.
func ahead(share: float) -> Passer:
	_to = int(share * round_.size()) % round_.size()
	var a: Vector3 = round_[_to][0]
	_to = (_to + 1) % round_.size()
	global_position = a.lerp(round_[_to][0], fposmod(share * round_.size(), 1.0))
	return self


func _process(delta: float) -> void:
	if _mat == null:
		return
	var h: Vector3 = world.hero.global_position - global_position
	h.y = 0.0
	var goal: Vector3 = round_[_to][0]
	var quick := speed
	if is_instance_valid(after):
		goal = after.global_position
		if goal.distance_to(global_position) < 1.2:
			quick *= 0.45
	var d := goal - global_position
	d.y = 0.0
	var go := true
	if _wait > 0.0:
		_wait -= delta
		go = false
	elif d.length() < 0.12 and not is_instance_valid(after):
		_wait = float(round_[_to][1])
		_to = (_to + 1) % round_.size()
		go = false
	var near := h.length()
	# the way is taken: stand and look, and step back if he keeps coming
	if world.talk.busy() and near < 3.0:
		go = false
	elif go and near < 1.3 and h.dot(d) > 0.0:
		_held += delta
		if _held < 1.3:
			go = false
		else:
			# round him, on whichever side is nearer to the way
			var side := 1.0 if h.cross(d).y > 0.0 else -1.0
			d = d.length() * h.normalized().rotated(Vector3.UP, side * 1.65)
	else:
		_held = maxf(0.0, _held - delta * 0.5)
	if near < 0.62:
		global_position = world.inside(global_position - h.normalized() * delta * 1.6)
	_walk = move_toward(_walk, 1.0 if go else 0.0, delta * 4.0)
	if go:
		var step := d.normalized() * minf(quick * _walk * delta, d.length())
		global_position = world.inside(global_position + step)
	_pace = fposmod(_pace + quick * _walk * delta / (0.78 * tall) * TAU, TAU)
	_mat.set_shader_parameter("walk", _walk)
	_mat.set_shader_parameter("pace", _pace)
	var want := body.rotation.y
	if go and d.length() > 0.05:
		want = atan2(d.x, d.z)
	elif near < 2.6:
		want = atan2(h.x, h.z)
	elif _wait > 0.0 and round_[posmod(_to - 1, round_.size())].size() > 2:
		want = float(round_[posmod(_to - 1, round_.size())][2])
	body.rotation.y = lerp_angle(body.rotation.y, want, 1.0 - exp(-delta * 6.0))
	_hush -= delta
	if _hush < 0.0 and near < 4.6 and not lines.is_empty() and not world.talk.busy() and not world.fight.hud.muttering():
		world.fight.hud.mutter(self, lines[_said % lines.size()], tall + 0.32)
		_said += 1
		_hush = randf_range(11.0, 20.0)
