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
var will := 0.0            # 剑意, fills by striking, spent on 神通
var veiled := false        # 无影: he has just moved, and the next blow lands harder
var lull := 0.0            # just after a 神通 the will comes back slowly, or it would pay for the next one by itself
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
var ward := 0.0            # 不动如山: seconds during which blows are answered
var _answered := false
var _rings: Orbit
var _defied := false
var relic: Relic            # what hangs behind his shoulder, or null
var seat: Seated           # while he sits on the ground
var _shaded := false        # 灰伞 has opened in this fight
var _seen := 0.0
var _drift := Vector3.ZERO
var _mat: StandardMaterial3D
var _trail: ImmediateMesh
var _ribbon: ShaderMaterial
var _hue := "?"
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
	_ribbon = sm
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


## Ask for a move by its key. Returns true if it started; a press that comes a little early is kept.
func act(slot: String) -> bool:
	if dead or world.quiet() or (world.peace and slot != "dodge") or not Me.knows(slot):
		return false
	if is_instance_valid(seat):
		seat.up()
		return false
	var art := Me.art(slot)
	var k := art
	if slot == "slash":
		var last: String = move.get("id", "") if busy > -0.30 else ""
		k = {"slash1": "slash2", "slash2": "slash3"}.get(last, "slash1")
	var m: Dictionary = Book.MOVES[k].duplicate()
	m["id"] = k
	m["slot"] = slot
	if busy > 0.0 and not (slot == "dodge" and _done):
		_next = slot
		_next_for = 0.22
		return false
	var free := slot == "cleave" and _gift > 0.0
	if slot == "dodge" and Me.has("twice") and float(cool.get(slot, 0.0)) > 0.0 and _steps > 0:
		_steps -= 1
		cool[slot] = 0.0
	if free:
		_gift = 0.0
	elif float(cool.get(slot, 0.0)) > 0.0 or qi < float(m.get("cost", 0.0)) or will < float(m.get("will", 0.0)):
		return false
	if not free:
		qi -= float(m.get("cost", 0.0))
	if m.has("will"):
		will -= float(m.will)
		lull = 4.5
	fight.hud.did(slot)
	var deep := Arts.force(Me.d.arts, art)
	cool[slot] = float(m.get("cool", 0.0)) * float(Me.s.haste) / (deep if slot == "dodge" else 1.0)
	if slot == "slash":
		var bent: Dictionary = Arts.ALL[art]
		m.power = float(m.power) * float(bent.power) * deep
		if m.has("wave"):
			m.wave = float(m.wave) * float(bent.power) * deep
		m.rate = float(m.rate) * float(bent.rate)
		m.at = float(m.at) / float(bent.rate)
		m.next = float(m.next) / float(bent.rate)
		if art == "blaze":
			m["fire"] = 3.0
	elif m.has("power"):
		m.power = float(m.power) * deep * float(Me.s.get(slot, 1.0))
	move = m
	_t = 0.0
	_done = slot == "dodge"
	busy = m.next
	hold = m.next
	_next = ""
	anim.stop(true)
	anim.play(m.clip, 0.06, m.rate)
	if slot == "dodge":
		_step_aside(k, m)
		return true
	var to := aim - position
	if Vector2(to.x, to.z).length() > 0.25:
		facing = atan2(to.x, to.z)
	# a sword stroke leans toward whoever is nearly in front
	if slot == "slash":
		var f := fight.target(position, facing)
		if f:
			var v := f.position - position
			if v.length() < 3.6 and absf(angle_difference(facing, atan2(v.x, v.z))) < 0.7:
				facing = atan2(v.x, v.z)
		slip = Vector3(sin(facing), 0, cos(facing)) * float(m.step)
		fight.snd.play("whoosh", -5.0, {"slash1": 1.1, "slash2": 0.95, "slash3": 0.78}[k] * float(Arts.ALL[art].rate))
	elif slot == "cleave":
		slip = Vector3(sin(facing), 0, cos(facing)) * float(m.step)
		fight.snd.play("draw", -4.0)
	return true


## 身法: a step, a leap over the space between, or none at all.
func _step_aside(k: String, m: Dictionary) -> void:
	_rewarded = false
	veiled = Me.has("still")
	if Me.has("shade"):
		fight.shade(position, body)
	if k == "guard":
		ward = m.ward
		_answered = false
		slip = Vector3.ZERO
		fight.snd.play("clang", -12.0, 0.7)
		_wall()
		return
	var d := _wish()
	if d.length() < 0.1:
		d = Vector3(sin(facing), 0, cos(facing))
	d = d.normalized()
	facing = atan2(d.x, d.z)
	safe = m.safe
	fight.snd.play("cloth", -4.0, 1.2)
	fight.snd.play("whoosh", -12.0, 0.9)
	if k == "dodge":
		slip = d * 9.5
		Fx.dust(world, position, 6, 0.5, 1.4)
		return
	var was := position
	position = world.hold_in(position + d * float(m.reach))
	slip = d * 1.5
	var n := 9
	for i in n:
		var at := was.lerp(position, float(i) / (n - 1))
		Fx.burst(world, at + Vector3(0, 0.9, 0), Color(0.7, 1.5, 2.0) * (0.4 + 0.6 * i / n), 7, 0.9, 0.42, 0.06, Vector3.UP, 180, 0.6)
	Fx.star(world, was + Vector3(0, 0.9, 0), Color(0.5, 1.1, 1.5), 1.1, 0.2)
	Fx.star(world, position + Vector3(0, 0.9, 0), Color(0.7, 1.5, 1.8), 1.3, 0.2)


## Eight swords of light stand round him for as long as he holds.
func _wall() -> void:
	for i in 8:
		var a := TAU * i / 8.0
		var b := Fx.blade(world, 0.62, Color(0.90, 0.62, 0.20))
		b.global_position = position + Vector3(sin(a), 0, cos(a)) * 0.95
		b.rotation.y = a
		var s: ShaderMaterial = b.get_meta("mat")
		var t := b.create_tween()
		t.tween_property(b, "scale", Vector3.ONE, 0.08).from(Vector3(1, 0.05, 1))
		t.tween_interval(0.34)
		t.tween_method(func(v: float) -> void: s.set_shader_parameter("power", v), 1.0, 0.0, 0.18)
		t.tween_callback(b.queue_free)


## A blow met the wall: once in every stand it is given back to all around.
func parry(_from: Vector3) -> void:
	if dodge_reward():
		fight.tally.dodged += 1
	if _answered:
		return
	_answered = true
	will = minf(100.0, will + 12.0)
	fight.hud.word(position + Vector3(0, 2.0, 0), "还")
	var n := Nova.at(fight, position, 3.4, float(move.get("power", 2.2)), 6.0)
	n.tint = Color(0.70, 0.40, 0.10)
	n.edge = Color(1.5, 1.1, 0.5)
	n.seconds = 0.26
	fight.snd.play("clang", -1.0, 0.8)
	fight.snd.play("bell", -8.0, 1.2)
	fight.shake(0.14)
	fight.stop(0.06)


func _release() -> void:
	if world.ordeal:
		world.ordeal.cut(move.slot)
	var ahead := Vector3(sin(facing), 0, cos(facing))
	var wide := 1.3 if move.slot == "array" and Me.has("grand") else 1.0
	match move.slot:
		"slash": _stroke()
		"relic":
			_carry()
			relic.call_out(move, aim)
		"rain":
			_spell(1.0)
			if Me.has("return") and move.id != "rain":
				var m := move
				fight.later(0.7, func() -> void:
					if not dead:
						_spell(0.6, m))
		"cleave":
			_great(ahead)
			if Me.has("split"):
				for i in 3:
					fight.crack(position + ahead * (1.6 + 1.5 * i), 0.18 + 0.16 * i)
		"array":
			fight.hud.title(move.name)
			if fight.mate:
				fight.mate.together()
			var to := aim - position
			to.y = 0.0
			var there: Vector3 = world.hold_in(position + to.limit_length(6.0), 0.0)
			match move.id:
				"array":
					var s := SwordStorm.new()
					s.fight = fight
					s.move = move.duplicate()
					s.move.radius = float(move.radius) * wide
					s.move.count = int(move.count) + (12 if wide > 1.0 else 0)
					world.add_child(s)
					s.global_position = there
				"giant":
					var g := Giant.new()
					g.fight = fight
					g.power = move.power
					g.radius = float(move.radius) * wide
					g.position = there
					world.add_child(g)
				"dragon":
					var g := Dragon.new()
					g.fight = fight
					g.heading = facing
					g.power = move.power
					g.big = wide
					g.reach = float(move.reach)
					g.position = position + ahead * 0.6
					world.add_child(g)
					fight.snd.play("howl", -9.0, 0.55)
					fight.snd.play("boom", -8.0, 0.8)
				"hush":
					var g := Hush.new()
					g.fight = fight
					g.power = move.power
					g.radius = float(move.radius) * wide
					world.add_child(g)


## The treasure he has chosen is the one that hangs there.
func _carry() -> void:
	var id := Me.art("relic")
	if is_instance_valid(relic):
		if relic.id == id or relic.busy() and move.get("slot", "") != "relic":
			return
		relic.leave()
	relic = Relic.bring(fight, id) if id != "" else null


## The left key.
func _stroke() -> void:
	var fire := float(move.get("fire", 0.0))
	if fire > 0.0 or Me.art("slash") == "blaze":
		fight.snd.play("fire", -13.0, 1.25)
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
		_send(float(move.wave) * (1.5 if far else 1.0) * float(Me.s.slash), 1.3 if far else 1.0, 1.6, false, 0.0, fire)
	if Me.has("triple") and _strokes % 3 == 0:
		for a: float in [-0.45, 0.0, 0.45]:
			_send(0.6 * float(Me.s.slash), 0.8, 1.0, false, a, fire)
	if Me.art("slash") == "ripple" and _strokes % 3 == 0:
		Nova.at(fight, position, 3.3, 0.5 * Arts.force(Me.d.arts, "ripple") * float(Me.s.slash), 5.0)
		fight.snd.play("whoosh", -6.0, 0.6)


## 灵技. `part` is less than one when it comes again by itself.
func _spell(part: float, m := move) -> void:
	var ahead := Vector3(sin(facing), 0, cos(facing))
	var more := Me.has("nine")
	fight.snd.play("qi", -5.0)
	match m.id:
		"rain":
			var used: Array = []
			var many := 9 if more else int(m.count)
			for i in many:
				var s := FlySword.new()
				s.fight = fight
				s.heading = facing
				s.power = m.power
				s.push = m.push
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
		"orbit":
			if is_instance_valid(_rings):
				_rings.queue_free()
			_rings = Orbit.new()
			_rings.fight = fight
			_rings.many = 9 if more else int(m.count)
			_rings.again = 0.33 if more else 0.45
			_rings.power = m.power
			_rings.life = 6.0 if part >= 1.0 else 8.5
			world.add_child(_rings)
		"lotus":
			var to := aim - position
			to.y = 0.0
			var there: Vector3 = world.hold_in(position + to.limit_length(7.0), 0.0)
			for i in 3 if more else 1:
				var l := Lotus.new()
				l.fight = fight
				l.power = float(m.power) * part * (1.0 if i == 0 else 0.5)
				l.radius = float(m.radius) * (1.0 if i == 0 else 0.62)
				var a := facing + (0.0 if i == 0 else (PI * 0.5 if i == 1 else -PI * 0.5))
				l.position = world.hold_in(there + (Vector3.ZERO if i == 0 else Vector3(sin(a), 0, cos(a)) * 2.4), 0.0)
				world.add_child(l)
		"chain":
			_leap(int(m.count) + (3 if more else 0), float(m.power) * part * (1.25 if world.sky == "rain" else 1.0), position + Vector3(0, 1.1, 0) + ahead * 0.5, null, {})


## 掌心雷 goes on to whoever is near and has been struck least; a man alone is struck three times and no more.
func _leap(left: int, power: float, from: Vector3, was: Foe, seen: Dictionary) -> void:
	var best: Foe = null
	var score := 1e9
	for f in fight.foes:
		if f.dead or f.state == "enter" or int(seen.get(f, 0)) >= 3:
			continue
		var d := f.position.distance_to(from * Vector3(1, 0, 1))
		if d > (8.0 if was == null else 5.5):
			continue
		var s := d + 6.0 * int(seen.get(f, 0)) + (3.0 if f == was else 0.0)
		if was == null:
			s += absf(angle_difference(facing, atan2(f.position.x - position.x, f.position.z - position.z))) * 3.0
		if s < score:
			score = s
			best = f
	if best == null:
		return
	seen[best] = int(seen.get(best, 0)) + 1
	Bolt.link(world, from if was != best else from + Vector3(randf_range(-0.6, 0.6), 2.0, 0), best.chest())
	Fx.light(world, best.chest(), Color(0.6, 0.6, 1.0), 4.0, 4.0, 0.2)
	fight.snd.play("zap", -8.0)
	fight.strike(best, power, 1.0)
	if left > 1:
		var at := best.chest()
		fight.later(0.09, func() -> void:
			_leap(left - 1, power * 0.92, at, best if is_instance_valid(best) else null, seen))


## 绝技.
func _great(ahead: Vector3) -> void:
	match move.id:
		"cleave":
			fight.snd.play("boom", -4.0)
			fight.shake(0.12)
			_send(move.power, 1.75, move.push, true)
			Fx.dust(world, position + ahead * 0.8, 12, 0.8, 2.6)
		"moon":
			fight.snd.play("boom", -7.0, 1.3)
			fight.snd.play("ice", -3.0, 0.9)
			fight.shake(0.10)
			var n := Nova.at(fight, position, move.radius, move.power, move.push)
			n.seconds = 0.38
			n.chill = 3.0
			n.tint = Color(0.12, 0.34, 0.75)
			n.edge = Color(0.9, 1.15, 1.5)
			Fx.burst(world, position + Vector3(0, 0.5, 0), Color(0.9, 1.4, 2.0), 50, 8.0, 0.7, 0.05, Vector3.UP, 88, -1.0)
		"waves":
			var m := move
			for i in 3:
				var go := func() -> void:
					if dead:
						return
					fight.snd.play("whoosh", -3.0, 0.9 - 0.1 * i)
					fight.shake(0.06)
					_send(m.power, 1.15 + 0.30 * i, m.push, i == 2)
				if i == 0:
					go.call()
				else:
					fight.later(0.17 * i, go)
		"pierce":
			var was := position
			position = world.hold_in(position + ahead * float(move.reach))
			safe = maxf(safe, 0.34)
			slip = ahead * 1.2
			var far := position - was
			fight.snd.play("whoosh", -1.0, 1.5)
			fight.snd.play("clang", -10.0, 1.4)
			fight.shake(0.08)
			_line(was, position, float(move.power), 0.0)
			_line(was, position, float(move.power) * 0.85, 0.42)
			for i in 8:
				Fx.dust(world, was + far * i / 7.0, 2, 0.4, 1.2)


## A cut along the whole of a line, now or in a moment.
func _line(a: Vector3, b: Vector3, power: float, wait: float) -> void:
	var cut := func() -> void:
		var v := b - a
		var l := maxf(v.length(), 0.01)
		for f in fight.foes.duplicate():
			if not is_instance_valid(f) or f.dead:
				continue
			var u := clampf((f.position - a).dot(v) / (l * l), 0.0, 1.0)
			if f.position.distance_to(a + v * u) < 0.95 + float(f.data.radius):
				fight.strike(f, power, 0.8, wait > 0.0, a + v * u)
		Slit.open(world, a + Vector3(0, 0.95, 0), b + Vector3(0, 0.95, 0), 0.30 if wait > 0.0 else 0.16)
		if wait > 0.0:
			fight.snd.play("shard", -3.0, 0.8)
			fight.shake(0.08)
	if wait <= 0.0:
		cut.call()
	else:
		fight.later(wait, cut)


func _send(power: float, big: float, push: float, heavy := false, turn := 0.0, fire := 0.0) -> void:
	var q := SwordQi.new()
	q.heading = facing + turn
	q.fight = fight
	q.power = power
	q.push = push
	q.big = big
	q.heavy = heavy
	q.fire = fire
	world.add_child(q)
	q.global_position = position + Vector3(sin(facing), 0, cos(facing)) * 0.7 + Vector3(0, 0.75, 0)


## 回春丹.
## Down on the ground, facing `at`; `lotus` with his hands in his lap.
func sit_down(at: Vector3, lotus := false) -> void:
	if is_instance_valid(seat) or dead:
		return
	var d := at - position
	facing = atan2(d.x, d.z)
	seat = Seated.down(self, body, anim, lotus)


func get_up() -> void:
	if is_instance_valid(seat):
		seat.up()


func pill() -> bool:
	var n := int(Me.d.bag.get("pill", 0))
	if n <= 0 or dead or hp >= float(Me.s.hp):
		return false
	Me.d.bag.pill = n - 1
	fight.hud.did("pill")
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
	if hp <= 0.0 and fight.mate and fight.mate.stands_in():
		hp = float(Me.s.hp) * 0.3
		safe = 1.6
	if world.ordeal:
		hp = maxf(1.0, hp)               # the thunder throws him back, it does not kill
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
	if move.get("slot", "") != "dodge" or _rewarded:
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
			KEY_E:
				if world.near.is_empty() and act("relic"):
					get_viewport().set_input_as_handled()
			KEY_F: pill()


func _process(delta: float) -> void:
	_t += delta
	_carry()
	busy -= delta
	hold = maxf(0.0, hold - delta)
	safe = maxf(0.0, safe - delta)
	ward = maxf(0.0, ward - delta)
	lull = maxf(0.0, lull - delta)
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
	if Me.has("bowl") and _seen > 5.0:                     # 两副碗
		hp = minf(Me.s.hp, hp + float(Me.s.hp) * 0.02 * delta)
	if is_instance_valid(seat):
		if _wish().length() > 0.1 and not world.quiet():
			seat.up()
		_vel = 0.0
		_yaw = lerp_angle(_yaw, facing, 1.0 - exp(-delta * 8.0))
		body.rotation.y = _yaw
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
	var art := Me.art("slash") if move.get("slot", "slash") == "slash" else ""
	if art != _hue:
		_hue = art
		var c: Array = {"blaze": [Vector3(0.85, 0.24, 0.05), Vector3(1.5, 0.75, 0.28), Color(1.0, 0.50, 0.18)], "ripple": [Vector3(0.06, 0.34, 0.80), Vector3(0.65, 0.95, 1.25), Color(0.35, 0.65, 1.0)]}.get(art, [Vector3(0.10, 0.50, 0.66), Vector3(0.55, 0.95, 1.0), Color(0.35, 0.86, 1.0)])
		_ribbon.set_shader_parameter("tint", c[0])
		_ribbon.set_shader_parameter("edge_tint", c[1])
		_glow.light_color = c[2]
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
