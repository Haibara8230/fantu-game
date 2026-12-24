class_name Hero
extends Node3D
## 沈砚. Moves with the feet, strikes toward the pointer. What a move is worth stands in Book.

const LIFE := 0.24         # how long blade light hangs in the air
const SPEED := 3.63        # the pace the run was captured at, so the feet hold the ground

var world: Node3D
var fight: Fight
var body: Node3D
var anim: AnimationPlayer
var skel: Skeleton3D
var hp := 1860.0
var ghost := 1.0
var qi := 100.0
var will := 0.0            # 剑意, fills by striking, spent on 万剑归宗
var dead := false
var safe := 0.0            # seconds during which nothing can touch him
var cool := {}
var facing := 0.6
var aim := Vector3(0, 0, 1)   # a point on the ground
var script_dir := Vector3.INF # set by the capture and test drivers instead of keys
var busy := 0.0            # until another move may follow
var hold := 0.0            # until the feet are free
var move := {}
var slip := Vector3.ZERO
var _done := false
var _t := 0.0
var _next := ""            # one move remembered while the last one ends
var _next_for := 0.0
var _rewarded := false
var _gift := 0.0           # 借势: seconds during which 断岳 is free
var _steps := 1            # 踏雪无痕: spare dodges
var _strokes := 0
var _foot := 0
var _yaw := 0.6
var _defied := false
var _shaded := false        # 灰伞 has opened in this fight
var _seen := 0.0
var _drift := Vector3.ZERO
var _mat: StandardMaterial3D
var _trail: ImmediateMesh
var _hist: Array = []
var _glow: OmniLight3D
var _vel := 0.0


func _ready() -> void:
	hp = Me.s.hp
	body = (load("res://art/hero.glb") as PackedScene).instantiate()
	add_child(body)
	anim = body.find_children("*", "AnimationPlayer", true, false)[0]
	skel = body.find_children("*", "Skeleton3D", true, false)[0]
	for n in ["idle", "run"]:
		anim.get_animation(n).loop_mode = Animation.LOOP_LINEAR
	var mi := body.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	var m := StandardMaterial3D.new()
	m.albedo_texture = load("res://art/hero_c.png")
	m.normal_enabled = true
	m.normal_texture = load("res://art/hero_n.png")
	m.normal_scale = 0.8
	m.roughness_texture = load("res://art/hero_mr.png")
	m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
	m.metallic_texture = load("res://art/hero_mr.png")
	m.metallic_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_BLUE
	m.metallic = 1.0
	m.metallic_specular = 0.35
	m.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.set_surface_override_material(0, m)
	_mat = m
	m.emission_enabled = true
	m.emission = Color.BLACK
	var steel := StandardMaterial3D.new()
	steel.albedo_color = Color(0.72, 0.80, 0.86)
	steel.metallic = 0.35
	steel.roughness = 0.28
	steel.emission_enabled = true
	steel.emission = Color(0.20, 0.55, 0.68)
	steel.emission_energy_multiplier = 0.35
	mi.set_surface_override_material(1, steel)
	mi.extra_cull_margin = 2.0
	mi.layers = 3
	_trail = ImmediateMesh.new()
	var t := MeshInstance3D.new()
	t.mesh = _trail
	t.top_level = true
	t.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var sm := ShaderMaterial.new()
	sm.shader = load("res://trail.gdshader")
	sm.set_shader_parameter("streak", load("res://art/streak.png"))
	t.material_override = sm
	t.extra_cull_margin = 100.0
	add_child(t)
	_glow = OmniLight3D.new()
	_glow.light_color = Color(0.35, 0.86, 1.0)
	_glow.omni_range = 4.5
	_glow.light_energy = 0.0
	_glow.shadow_enabled = true
	_glow.light_volumetric_fog_energy = 0.25
	_glow.top_level = true
	add_child(_glow)
	anim.play("idle")


## Ask for a move. Returns true if it started; a press that comes a little early is kept.
func act(n: String) -> bool:
	if dead or world.quiet() or (world.peace and n != "dodge") or not Me.knows(n):
		return false
	var k := n
	if n == "slash":
		var last: String = move.get("name", "") if busy > -0.30 else ""
		k = {"流云": "slash2", "回风": "slash3"}.get(last, "slash1")
	var m: Dictionary = Book.MOVES[k]
	if busy > 0.0 and not (n == "dodge" and _done):
		_next = n
		_next_for = 0.22
		return false
	var free := k == "cleave" and _gift > 0.0
	if k == "dodge" and Me.has("twice") and float(cool.get(k, 0.0)) > 0.0 and _steps > 0:
		_steps -= 1
		cool[k] = 0.0
	if free:
		_gift = 0.0
	elif float(cool.get(k, 0.0)) > 0.0 or qi < float(m.get("cost", 0.0)) or will < float(m.get("will", 0.0)):
		return false
	if not free:
		qi -= float(m.get("cost", 0.0))
	will -= float(m.get("will", 0.0))
	cool[k] = float(m.get("cool", 0.0)) * float(Me.s.haste)
	move = m
	_t = 0.0
	_done = k == "dodge"
	busy = m.next
	hold = m.next
	_next = ""
	anim.stop(true)
	anim.play(m.clip, 0.06, m.rate)
	if k == "dodge":
		var d := _wish()
		if d.length() < 0.1:
			d = Vector3(sin(facing), 0, cos(facing))
		facing = atan2(d.x, d.z)
		slip = d.normalized() * 9.5
		safe = m.safe
		_rewarded = false
		if Me.has("shade"):
			fight.shade(position, body)
		fight.snd.play("cloth", -4.0, 1.2)
		fight.snd.play("whoosh", -12.0, 0.9)
		Fx.dust(world, position, 6, 0.5, 1.4)
		return true
	var to := aim - position
	if Vector2(to.x, to.z).length() > 0.25:
		facing = atan2(to.x, to.z)
	# a sword stroke leans toward whoever is nearly in front
	if k.begins_with("slash"):
		var f := fight.target(position, facing)
		if f:
			var v := f.position - position
			if v.length() < 3.6 and absf(angle_difference(facing, atan2(v.x, v.z))) < 0.7:
				facing = atan2(v.x, v.z)
		slip = Vector3(sin(facing), 0, cos(facing)) * float(m.step)
		fight.snd.play("whoosh", -5.0, {"slash1": 1.1, "slash2": 0.95, "slash3": 0.78}[k])
	elif k == "cleave":
		slip = Vector3(sin(facing), 0, cos(facing)) * float(m.step)
		fight.snd.play("draw", -4.0)
	return true


func _release() -> void:
	var ahead := Vector3(sin(facing), 0, cos(facing))
	match move.name:
		"流云", "回风", "旋雪":
			if move.has("spin"):
				fight.shake(0.05)
				Fx.dust(world, position, 10, 1.2, 2.2)
			var stroke := move.duplicate()
			stroke.power = float(move.power) * float(Me.s.slash)
			if fight.sweep(stroke, facing) > 0:
				qi = minf(Me.s.qi, qi + float(move.gain))
			_strokes += 1
			if move.has("wave"):
				var far := Me.has("wave")
				_send(float(move.wave) * (1.5 if far else 1.0) * float(Me.s.slash), 1.3 if far else 1.0, 1.6)
			if Me.has("triple") and _strokes % 3 == 0:
				for a: float in [-0.45, 0.0, 0.45]:
					_send(0.6 * float(Me.s.slash), 0.8, 1.0, false, a)
		"飞剑诀":
			fight.snd.play("qi", -5.0)
			var used: Array = []
			var many := 9 if Me.has("nine") else int(move.count)
			for i in many:
				var s := FlySword.new()
				s.fight = fight
				s.heading = facing
				s.power = float(move.power) * float(Me.s.rain)
				s.push = move.push
				s.again = 1 if Me.has("return") else 0
				s.wait = 0.24 + i * 0.055
				var u := (i - (many - 1) / 2.0)
				var side := Vector3(ahead.z, 0, -ahead.x)
				s.spot = side * u * 0.42 - ahead * 0.55 + Vector3(0, 1.75 - absf(u) * 0.16, 0)
				var f := fight.target(position, facing, used)
				if f == null and not used.is_empty():
					used.clear()
					f = fight.target(position, facing)
				s.mark = f
				if f:
					used.append(f)
				world.add_child(s)
				s.global_position = position + s.spot
		"断岳":
			fight.snd.play("boom", -4.0)
			fight.shake(0.12)
			_send(float(move.power) * float(Me.s.cleave), 1.75, move.push, true)
			if Me.has("split"):
				for i in 3:
					fight.crack(position + ahead * (1.6 + 1.5 * i), 0.18 + 0.16 * i)
			Fx.dust(world, position + ahead * 0.8, 12, 0.8, 2.6)
		"万剑归宗":
			var to := aim - position
			to.y = 0.0
			var s := SwordStorm.new()
			s.fight = fight
			s.move = move.duplicate()
			s.move.power = float(move.power) * float(Me.s.array)
			if Me.has("grand"):
				s.move.radius = float(move.radius) * 1.3
				s.move.count = int(move.count) + 12
			world.add_child(s)
			s.global_position = world.hold_in(position + to.limit_length(6.0), 0.0)
			fight.hud.title("万剑归宗")


func _send(power: float, big: float, push: float, heavy := false, turn := 0.0) -> void:
	var q := SwordQi.new()
	q.heading = facing + turn
	q.fight = fight
	q.power = power
	q.push = push
	q.big = big
	q.heavy = heavy
	world.add_child(q)
	q.global_position = position + Vector3(sin(facing), 0, cos(facing)) * 0.7 + Vector3(0, 0.75, 0)


## 回春丹.
func pill() -> bool:
	var n := int(Me.d.bag.get("pill", 0))
	if n <= 0 or dead or hp >= float(Me.s.hp):
		return false
	Me.d.bag.pill = n - 1
	heal(0.40)
	fight.snd.play("bell", -10.0, 1.7)
	return true


func heal(part: float) -> void:
	hp = minf(Me.s.hp, hp + float(Me.s.hp) * part)
	Fx.burst(world, position + Vector3(0, 0.9, 0), Color(0.5, 1.8, 0.9), 14, 1.6, 0.7, 0.05, Vector3.UP, 60, 1.0)


func take(b: Dictionary, from: Vector3) -> void:
	hp = maxf(0.0, hp - float(b.amount))
	if hp <= 0.0 and Me.has("defy") and not _defied:
		_defied = true
		hp = float(Me.s.hp) * 0.3
		safe = 1.6
		fight.hud.title("逆命")
		Fx.burst(world, position + Vector3(0, 1, 0), Color(2.6, 1.6, 0.5), 50, 6.0, 0.8, 0.07, Vector3.UP, 180, 0.0)
	_seen = -0.4
	_mat.emission = Color(1.0, 0.25, 0.15)
	var away := position - from
	away.y = 0.0
	slip = away.normalized() * 3.2
	safe = maxf(safe, 0.45)
	if hp > 0.0 and hp < float(Me.s.hp) * 0.5 and Me.has("ash") and not _shaded:
		_shaded = true
		safe = maxf(safe, 3.0)
		fight.hud.title("灰伞")
		Fx.burst(world, position + Vector3(0, 2.2, 0), Color(1.5, 1.6, 1.7), 70, 2.4, 2.6, 0.05, Vector3.DOWN, 80, -0.6)
	if hp <= 0.0:
		dead = true
		anim.play("dodge", 0.1, 0.35)


func dodge_reward() -> bool:
	if move.get("clip", "") != "dodge" or _rewarded:
		return false
	_rewarded = true
	if Me.has("borrow"):
		_gift = 2.5
		cool["cleave"] = 0.0
	return true


## Where he is heading, in metres a second. Enemies aim ahead with it.
func drift() -> Vector3:
	return _drift


func _wish() -> Vector3:
	if world.quiet():
		return Vector3.ZERO
	if script_dir != Vector3.INF:
		return script_dir
	var d := Vector3.ZERO
	d.x = float(Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT)) - float(Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT))
	d.z = float(Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN)) - float(Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP))
	return d


func _unhandled_input(e: InputEvent) -> void:
	if script_dir != Vector3.INF:
		return
	if e is InputEventMouseButton and e.pressed:
		if e.button_index == MOUSE_BUTTON_LEFT:
			act("slash")
		elif e.button_index == MOUSE_BUTTON_RIGHT:
			act("cleave")
	elif e is InputEventKey and e.pressed and not e.echo:
		match e.physical_keycode:
			KEY_J: act("slash")
			KEY_K: act("cleave")
			KEY_Q: act("rain")
			KEY_R: act("array")
			KEY_SPACE: act("dodge")
			KEY_F: pill()


func _process(delta: float) -> void:
	_t += delta
	busy -= delta
	hold = maxf(0.0, hold - delta)
	safe = maxf(0.0, safe - delta)
	_gift = maxf(0.0, _gift - delta)
	if float(cool.get("dodge", 0.0)) <= 0.0:
		_steps = 1
	_next_for -= delta
	_seen += delta
	_mat.emission = _mat.emission.lerp(Color.BLACK, 1.0 - exp(-delta * 9.0))
	if _seen > 0.0:
		ghost = move_toward(ghost, hp / float(Me.s.hp), delta * 0.5)
	for k: String in cool:
		cool[k] = maxf(0.0, cool[k] - delta)
	if dead:
		slip = slip.move_toward(Vector3.ZERO, delta * 12.0)
		position = world.hold_in(position + slip * delta)
		body.rotation.x = lerpf(body.rotation.x, -1.45, 1.0 - exp(-delta * 4.0))
		_sweep(delta)
		return
	qi = minf(Me.s.qi, qi + float(Me.s.qi_regen) * (0.5 if fight.twist("dry") else 1.0) * delta)
	if script_dir == Vector3.INF:
		if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and busy <= 0.0:
			act("slash")
		aim = world.under_mouse()
	if not _done and busy > 0.0 and _t >= float(move.at):
		_done = true
		_release()
	if busy <= 0.0 and _next != "" and _next_for > 0.0:
		act(_next)
	var d := _wish()
	var go := d.length() > 0.1 and hold <= 0.0
	_vel = move_toward(_vel, 1.0 if go else 0.0, delta * (7.0 if go else 9.0))
	if go:
		facing = lerp_angle(facing, atan2(d.x, d.z), 1.0 - exp(-delta * 13.0))
	var step := Vector3(sin(facing), 0, cos(facing)) * SPEED * float(Me.s.speed) * _vel * delta if hold <= 0.0 else Vector3.ZERO
	step += slip * delta
	slip = slip.move_toward(Vector3.ZERO, delta * (30.0 if move.get("clip", "") == "dodge" else 9.0))
	var was := position
	position = world.hold_in(position + step)
	_drift = _drift.lerp((position - was) / maxf(delta, 0.0001), 1.0 - exp(-delta * 8.0))
	_yaw = lerp_angle(_yaw, facing, 1.0 - exp(-delta * 28.0))
	# 旋雪: one whole turn on the heel while the blade is out
	var u := clampf((_t - 0.10) / float(move.spin), 0.0, 1.0) if move.has("spin") and busy > 0.0 else 0.0
	body.rotation.y = _yaw - TAU * smoothstep(0.0, 1.0, u)
	if hold <= 0.0:
		var free := anim.current_animation in ["run", "idle", ""] or _vel > 0.25
		if _vel > 0.25:
			if anim.current_animation != "run":
				anim.play("run", 0.14)
			anim.speed_scale = maxf(0.6, _vel) * float(Me.s.speed)
			# a foot comes down twice in every round of the run
			var foot := int((anim.current_animation_position / anim.current_animation_length + 0.12) * 2.0) % 2
			if foot != _foot:
				_foot = foot
				fight.snd.play(world.tread, -15.0)
		elif free and anim.current_animation != "idle":
			anim.play("idle", 0.22)
			anim.speed_scale = 1.0
	else:
		anim.speed_scale = 1.0
	_sweep(delta)


## Light left in the air by the blade itself, and thrown on whatever is near.
func _sweep(delta: float) -> void:
	var g := skel.global_transform * skel.get_bone_global_pose(skel.find_bone("Sword"))
	var y := g.basis.y.normalized()
	var live := (move.has("spin") and busy > 0.0 and _t > 0.10 and _t < 0.56) or (anim.current_animation == "slash1" and anim.current_animation_position > 0.20 and anim.current_animation_position < 0.56) or (anim.current_animation == "slash2" and anim.current_animation_position > 0.17 and anim.current_animation_position < 0.58)
	_hist.push_front([g.origin + y * 0.30, g.origin + y * 1.55, live, 0.0])
	for h: Array in _hist:
		h[3] += delta
	while _hist.size() > 0 and _hist[-1][3] > LIFE:
		_hist.pop_back()
	_trail.clear_surfaces()
	var pts := _hist.filter(func(h: Array) -> bool: return h[2])
	_glow.light_energy = move_toward(_glow.light_energy, 2.2 * float(world.gleam) if live else 0.0, delta * (40.0 if live else 14.0))
	_glow.global_position = g.origin + y * 0.8
	if pts.size() < 3:
		return
	_trail.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	var n := pts.size()
	var sub := 5
	for i in (n - 1) * sub + 1:
		var u := float(i) / sub
		var k := mini(int(u), n - 2)
		var f := u - k
		var a: Array = pts[maxi(k - 1, 0)]
		var b: Array = pts[k]
		var c: Array = pts[k + 1]
		var e: Array = pts[mini(k + 2, n - 1)]
		var p0 := (b[0] as Vector3).cubic_interpolate(c[0], a[0], e[0], f)
		var p1 := (b[1] as Vector3).cubic_interpolate(c[1], a[1], e[1], f)
		var age: float = lerpf(b[3], c[3], f)
		var w := clampf(1.0 - age / LIFE, 0.0, 1.0)
		_trail.surface_set_color(Color(1, 1, 1, w))
		_trail.surface_set_uv(Vector2(w, 0))
		_trail.surface_add_vertex(p0)
		_trail.surface_set_color(Color(1, 1, 1, w))
		_trail.surface_set_uv(Vector2(w, 1))
		_trail.surface_add_vertex(p1)
	_trail.surface_end()
