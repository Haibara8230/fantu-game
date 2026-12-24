class_name Imp
extends Foe
## 小妖. They come by the dozen and fall to a stroke or two. One picture in one piece, moved by the shader; four natures:
## egui 饿鬼 bites, shanxiao 山魈 jumps on him from afar, yong 陶俑 is slow and pokes with its spear, huoya 火鸦 flies round him and dives.

const RAGE := Color(1.0, 0.16, 0.05)

static var _meshes := {}

var _way := ""
var _pace := randf() * TAU
var _wait := randf_range(0.3, 1.4)
var _dir := Vector3.FORWARD
var _hit := false
var _from := Vector3.ZERO
var _to := Vector3.ZERO
var _turn := 1.0 if randf() < 0.5 else -1.0
var _lost := 0.0            # how long he has been out of reach
var _fast := randf_range(0.86, 1.18)


func _ready() -> void:
	_way = data.way
	if not _meshes.has(kind):
		var from := (load("res://art/imps/%s.glb" % data.model) as PackedScene).instantiate()
		_meshes[kind] = (from.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh
		from.free()
	var mesh: Mesh = _meshes[kind]
	var box := mesh.get_aabb()
	body = Node3D.new()
	add_child(body)
	anim = AnimationPlayer.new()
	add_child(anim)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	var k: float = float(data.tall) / box.size.y * randf_range(0.90, 1.10)
	mi.scale = Vector3.ONE * k
	mi.rotation_degrees.y = float(data.get("yaw", 0.0))
	mi.position = -Vector3(0, box.position.y, 0) * k
	body.add_child(mi)
	mat = ShaderMaterial.new()
	mat.shader = load("res://fx/foe.gdshader")
	mat.set_shader_parameter("noise", Fx.noise())
	mi.set_surface_override_material(0, mat)
	mi.layers = 3
	mi.extra_cull_margin = 1.0
	paint(mi)
	mat.set_shader_parameter("low", box.position.y)
	mat.set_shader_parameter("tall", box.size.y)
	mat.set_shader_parameter("stir", 2.0 if _way == "dive" else (0.45 if _way == "poke" else 1.0))
	mat.set_shader_parameter("tint", data.get("tint", Vector3.ONE))
	mat.set_shader_parameter("edge", data.get("edge", Vector3(0.10, 0.05, 0.04)))
	mat.set_shader_parameter("flash_colour", Color(1.0, 0.85, 0.7))
	wings = _way == "dive"
	if wings:
		mat.set_shader_parameter("coal", 3.0)
		body.position.y = 1.15


func _think(delta: float) -> void:
	var far := to_hero().length()
	_wait -= delta
	_lost = _lost + delta if far > 5.5 and state == "walk" else 0.0
	if _lost > 3.5:
		# a gap or a corner between them: it goes to earth and comes up nearer
		_lost = 0.0
		_gone = 1.0
		position = open_place()
		go("enter")
	mat.set_shader_parameter("pace", _pace)
	match state:
		"enter":
			face_hero(12.0, delta)
			_pace += delta * 9.0
			if t > 0.5:
				go("walk")
		"walk":
			_walk(far, delta)
		"cut":
			_cut(delta)
		"rest":
			_pace += delta * 3.0
			if t > 0.45:
				go("walk")
		"hurt":
			body.scale = body.scale.lerp(Vector3.ONE, minf(1.0, delta * 12.0))
			if t > 0.22:
				go("walk")


func _walk(far: float, delta: float) -> void:
	body.scale = body.scale.lerp(Vector3.ONE, minf(1.0, delta * 10.0))
	var run: float = float(data.run) * _fast
	_pace += delta * (11.0 if _way == "dive" else 4.4 * run / float(data.tall))
	if _way == "dive":
		body.position.y = move_toward(body.position.y, 1.15 + 0.12 * sin(_pace * 0.3), delta * 2.0)
		var n := to_hero().normalized()
		var v := Vector3(n.z, 0, -n.x) * _turn + n * clampf(far - 3.8, -1.0, 1.0)
		position += v.normalized() * run * delta
		facing = lerp_angle(facing, atan2(v.x, v.z), 1.0 - exp(-delta * 6.0))
		if _wait < 0.0 and far < 5.5 and fight.may_swarm(self):
			_dir = n
			_begin(0.0, Vector2(0.9, 6.2))
		return
	face_hero(7.0, delta)
	if far > float(data.near) * 0.8:
		position += ahead() * run * delta * (0.75 + 0.35 * absf(sin(_pace)))
	if _wait > 0.0 or not fight.may_swarm(self):
		return
	if _way == "leap" and far > 2.0 and far < 5.2:
		_from = position
		_to = fight.world.hold_in(quarry() + (Vector3.ZERO if astray() else fight.hero.drift() * 0.25), data.radius)
		Fx.warn(fight.world, _to, Vector2.ONE * 1.9, 0.72, false, 0.0, RAGE)
		_begin(0.72)
	elif far < float(data.near):
		_dir = to_hero().normalized()
		_begin(0.0, Vector2(0.8, 2.7) if _way == "poke" else Vector2.ZERO)


func _begin(_seconds := 0.0, lane := Vector2.ZERO) -> void:
	_hit = false
	go("cut")
	facing = atan2(to_hero().x, to_hero().z)
	if lane != Vector2.ZERO:
		Fx.warn(fight.world, position, lane, 0.55, true, atan2(_dir.x, _dir.z), RAGE)


func _cut(delta: float) -> void:
	match _way:
		"bite":
			# down, then at the throat
			if t < 0.34:
				body.scale = Vector3(1.12, 0.80, 1.12)
				_flash = maxf(_flash, 0.5 * t / 0.34)
			else:
				body.scale = Vector3(0.94, 1.08, 1.10)
				position += _dir * 6.5 * delta
				_strike(1.0, 0.5)
				if t > 0.52:
					_end()
		"leap":
			if t < 0.20:
				body.scale = Vector3(1.15, 0.72, 1.15)
			elif t < 0.72:
				var k := (t - 0.20) / 0.52
				body.scale = Vector3(0.95, 1.08, 0.95)
				position = _from.lerp(_to, k)
				body.position.y = 2.1 * 4.0 * k * (1.0 - k)
			else:
				position = _to
				body.position.y = 0.0
				Fx.burst(fight.world, position + Vector3(0, 0.1, 0), Color(0.5, 0.45, 0.4), 10, 3.0, 0.4, 0.07)
				_strike(1.05, 0.75)
				_end()
		"poke":
			if t < 0.55:
				body.rotation.x = -0.16 * t / 0.55
			else:
				body.rotation.x = 0.22
				if not _hit:
					var d := to_hero()
					var u := d.dot(_dir)
					if u > -0.2 and u < 2.7 and (d - _dir * u).length() < 0.62:
						_strike(9.0, 0.9)
				if t > 0.85:
					body.rotation.x = 0.0
					_end()
		"dive":
			if t < 0.55:
				_pace += delta * 16.0
				body.position.y = move_toward(body.position.y, 1.7, delta * 1.4)
				facing = atan2(_dir.x, _dir.z)
			else:
				body.position.y = move_toward(body.position.y, 0.35, delta * 7.0)
				position += _dir * 10.5 * delta
				_strike(0.95, 0.7)
				if t > 1.12:
					_end()


func _strike(reach: float, power: float) -> void:
	if not _hit and to_hero().length() < reach:
		_hit = true
		if astray():
			prey.struck(power, position)
		else:
			fight.hurt_hero(self, power, position)


func _end() -> void:
	_wait = randf_range(0.9, 2.2)
	_turn = -_turn if randf() < 0.4 else _turn
	go("rest")


func threat() -> Vector3:
	if state != "cut" or astray():
		return Vector3.ZERO
	var d := to_hero()
	match _way:
		"bite":
			return d.normalized() if t > 0.20 and t < 0.40 and d.length() < 1.7 else Vector3.ZERO
		"leap":
			var q := fight.hero.position - _to
			return (q.normalized() if q.length() > 0.05 else Vector3.RIGHT) if t > 0.45 and q.length() < 1.15 else Vector3.ZERO
	var u := d.dot(_dir)
	var side := Vector3(_dir.z, 0, -_dir.x)
	return side * (1.0 if d.dot(side) >= 0.0 else -1.0) if t > 0.34 and t < 0.75 and u > -0.2 and u < (6.0 if _way == "dive" else 2.8) and (d - _dir * u).length() < 0.75 else Vector3.ZERO


func _stagger() -> void:
	if _way == "leap" and state == "cut" and t > 0.2:
		return
	body.scale = Vector3(1.15, 0.85, 1.15)
	body.rotation.x = 0.0
	go("hurt")


func _die(away: Vector3) -> void:
	fire = 0.0
	dead = true
	hp = 0.0
	push += away.normalized() * 5.0
	go("dead")
	t = 0.9
	_gone = 0.15
	Fx.burst(fight.world, chest(), data.get("blood", Color(1.5, 0.16, 0.08)), 14, 4.5, 0.5, 0.07)
	fell.emit(self)


func _process(delta: float) -> void:
	super(delta)
	if dead:
		_gone = minf(1.0, _gone + delta * 1.6)          # there are many; none lies about for long
		body.rotation.x = lerpf(body.rotation.x, -1.2, minf(1.0, delta * 7.0))
