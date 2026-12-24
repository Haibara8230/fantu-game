class_name Foe
extends Node3D
## What every enemy shares: a body, health, being struck, pushed back and burning away.

signal fell(foe: Foe)

var fight: Fight
var kind := ""
var data: Dictionary
var hp := 1.0
var full := 1.0
var atk := 1.0
var chill := 0.0            # seconds of frost left
var fire := 0.0             # seconds it goes on burning
var bound := 0.0            # seconds it cannot stir
var dull := 0.0             # seconds during which its blows are weaker
var prey: Vigil              # what it has come for, if not for him
var _sear := 0.0
var ghost := 1.0            # the pale part of the health bar, which follows late
var facing := 0.0
var state := "enter"
var t := 0.0                # seconds in this state
var push := Vector3.ZERO
var poise := 0
var dead := false
var body: Node3D
var anim: AnimationPlayer
var mat: ShaderMaterial
var _flash := 0.0
var _gone := 1.0
var _seen := 0.0
var _skel: Skeleton3D
var _palm := -1
var _held: Array[MeshInstance3D] = []
var _hemmed := 0.0           # seconds a lord has been held in a corner
var _gone_out := false


func setup(f: Fight, k: String) -> void:
	fight = f
	kind = k
	data = Book.FOES[k]
	hp = data.hp
	full = hp
	atk = data.atk
	poise = data.poise


func strengthen(more_hp: float, more_atk: float) -> void:
	full = roundf(float(data.hp) * more_hp)
	hp = full
	atk = float(data.atk) * more_atk


func _ready() -> void:
	body = (load("res://art/%s.glb" % data.model) as PackedScene).instantiate()
	add_child(body)
	anim = body.find_children("*", "AnimationPlayer", true, false)[0]
	for n: String in ["idle", "prowl", "run", "walk"]:
		if anim.has_animation(n):
			anim.get_animation(n).loop_mode = Animation.LOOP_LINEAR
	var mi := body.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	mat = ShaderMaterial.new()
	mat.shader = load("res://fx/foe.gdshader")
	mat.set_shader_parameter("noise", Fx.noise())
	mi.set_surface_override_material(0, mat)
	mi.layers = 3
	mi.extra_cull_margin = 1.0
	_dress(mi)
	anim.play("idle")
	anim.seek(randf() * 3.0)


func _dress(_mi: MeshInstance3D) -> void:
	pass


func _process(delta: float) -> void:
	t += delta
	_seen += delta
	_flash = move_toward(_flash, 0.0, delta * 7.0)
	mat.set_shader_parameter("flash", _flash)
	ghost = move_toward(ghost, hp / full, delta * 0.45) if _seen > 0.0 else ghost
	if dead:
		if t > 1.0 and state != "kneel":
			_gone = minf(1.0, _gone + delta * 0.9)
			mat.set_shader_parameter("gone", _gone)
			if _gone >= 1.0:
				queue_free()
	else:
		if _gone > 0.0:
			_gone = maxf(0.0, _gone - delta * 1.6)
			mat.set_shader_parameter("gone", _gone)
		chill = maxf(0.0, chill - delta)
		_smoulder(delta)
		dull = maxf(0.0, dull - delta)
		bound = maxf(0.0, bound - delta)
		var pace := 0.0 if bound > 0.0 else (0.68 if chill > 0.0 else 1.0) * (1.2 if fight.twist("swift") else 1.0)
		anim.speed_scale = pace
		mat.set_shader_parameter("frost", minf(chill, 0.6))
		if bound > 0.0:
			t -= delta
		elif state == "slip":
			_leave()
		else:
			_think(delta * pace)
			if data.get("boss", false):
				_hem(delta)
	for m in _held:
		m.transparency = _gone
	push = push.move_toward(Vector3.ZERO, delta * 14.0)
	position += push * delta
	if not dead and state != "enter" and not wings:
		position = fight.world.hold_in(position, data.radius)
	body.rotation.y = lerp_angle(body.rotation.y, facing, 1.0 - exp(-delta * 14.0))


## Something in the right hand. It fades with the rest of him.
func hold_thing(path: String, size: float) -> Node3D:
	_skel = body.find_children("*", "Skeleton3D", true, false)[0]
	_palm = _skel.find_bone("RightHand")
	var n := (load(path) as PackedScene).instantiate() as Node3D
	n.scale = Vector3.ONE * size
	add_child(n)
	for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		_held.append(m)
		m.layers = 3
	return n


var wings := false          # not bound to the ground


func hand() -> Vector3:
	return (_skel.global_transform * _skel.get_bone_global_pose(_palm)).origin


## Held where it stands. False when nothing can hold it now: it is in the middle of something, or has no body to hold.
func bind(seconds: float) -> bool:
	if dead or state == "enter" or fight.world.ordeal:
		return false
	if state != "hurt":
		_stagger()
	if state != "hurt":
		return false
	bound = maxf(bound, seconds * (0.40 if data.get("boss", false) else 1.0))
	return true


func burn(seconds: float) -> void:
	fire = maxf(fire, seconds * (0.5 if fight.world.sky == "rain" else 1.0))


## Fire bites twice a second.
func _smoulder(delta: float) -> void:
	mat.set_shader_parameter("heat", minf(1.0, fire * 1.5))
	if fire <= 0.0:
		return
	fire -= delta
	_sear -= delta
	if _sear <= 0.0:
		_sear = 0.5
		fight.sear(self)


## How many of the eight ways out of a place are open.
func room(p: Vector3) -> int:
	var n := 0
	for i in 8:
		var q := p + Vector3(sin(TAU * i / 8.0), 0, cos(TAU * i / 8.0)) * 1.7
		n += int(fight.world.hold_in(q, data.radius).distance_to(Vector3(q.x, 0, q.z)) < 0.5)
	return n


## A lord who has been held in a corner for a while is suddenly not there: he steps out into the open.
func _hem(delta: float) -> void:
	_hemmed = _hemmed + delta if to_hero().length() < 3.2 and room(position) < 5 else maxf(0.0, _hemmed - delta * 0.5)
	if _hemmed > 3.0 and state == "walk":
		_hemmed = 0.0
		_gone_out = false
		go("slip")
		fight.snd.play("qi", -6.0, 1.4)


func _leave() -> void:
	mat.set_shader_parameter("gone", clampf(1.0 - absf(t - 0.35) / 0.35, 0.0, 1.0))
	if t > 0.35 and not _gone_out:
		_gone_out = true
		Fx.burst(fight.world, chest(), Color(0.5, 0.48, 0.50), 30, 3.0, 0.9, 0.12, Vector3.UP, 180, -2.0)
		position = open_place()
		facing = atan2(to_hero().x, to_hero().z)
		Fx.burst(fight.world, chest(), Color(0.5, 0.48, 0.50), 30, 3.0, 0.9, 0.12, Vector3.UP, 180, -2.0)
	if t > 0.75:
		mat.set_shader_parameter("gone", 0.0)
		go("walk")


## The most open ground a few steps from the sword.
func open_place() -> Vector3:
	var best := position
	var most := -1.0
	for i in 24:
		var a := randf() * TAU
		var p: Vector3 = fight.world.hold_in(quarry() + Vector3(sin(a), 0, cos(a)) * randf_range(3.5, 7.0), data.radius)
		var s := room(p) + minf(p.distance_to(quarry()), 5.0) * 0.9
		if s > most:
			most = s
			best = p
	return best


func _think(_delta: float) -> void:
	pass


## A figure that brings its own picture instead of coloured corners.
func paint(mi: MeshInstance3D) -> void:
	var was := mi.mesh.surface_get_material(0) as StandardMaterial3D
	mat.set_shader_parameter("painted", 1.0)
	mat.set_shader_parameter("cloth", was.albedo_texture)
	mat.set_shader_parameter("grain", 0.0)
	if was.normal_texture:
		mat.set_shader_parameter("bumps", was.normal_texture)


## Which way the hero should jump now, or zero. Only the test player asks.
func threat() -> Vector3:
	return Vector3.ZERO


## A place the hero must reach, or INF. Only the test player asks.
func lure() -> Vector3:
	return Vector3.INF


## Beaten, not dead: he stands there, and what follows is a conversation.
func give_in() -> void:
	dead = true
	hp = 1.0
	fire = 0.0
	mat.set_shader_parameter("heat", 0.0)
	mat.set_shader_parameter("frost", 0.0)
	go("kneel")
	anim.play("idle", 0.4)
	fell.emit(self)


func go(s: String) -> void:
	state = s
	t = 0.0


## True while it is after the lamp.
func astray() -> bool:
	return is_instance_valid(prey) and prey.alight


## Where the one stands that it is after.
func quarry() -> Vector3:
	return prey.position if astray() else fight.hero.position


func to_hero() -> Vector3:
	var d := quarry() - position
	d.y = 0.0
	return d


func face_hero(rate: float, delta: float) -> void:
	var d := to_hero()
	facing = lerp_angle(facing, atan2(d.x, d.z), 1.0 - exp(-delta * rate))


func ahead() -> Vector3:
	return Vector3(sin(facing), 0, cos(facing))


func chest() -> Vector3:
	return global_position + Vector3(0, float(data.tall) * 0.55, 0)


## Struck. Returns false when there was nothing left to strike.
func take(b: Dictionary, from: Vector3, force: float, heavy := false) -> bool:
	if dead or state == "enter" and t < 0.2:
		return false
	hp -= b.amount
	if prey and randf() < 0.6:         # whoever struck it matters more now
		prey = null
	_flash = 1.0
	_seen = -0.35
	var away := position - from
	away.y = 0.0
	push += away.normalized() * force * (0.35 if data.get("boss", false) else 1.0)
	fight.hud.number(chest() + Vector3(randf_range(-0.25, 0.25), 0.5, 0), b.amount, b.crit, false, b.get("mate", false))
	if hp <= 0.0:
		_die(away)
		return true
	if force == 0.0 and not heavy:
		return true
	poise -= 2 if heavy else 1
	if poise <= 0:
		poise = data.poise
		_stagger()
	return true


func _stagger() -> void:
	anim.stop()
	anim.play("hurt" if anim.has_animation("hurt") else "dodge", 0.04)
	go("hurt")


func _die(away: Vector3) -> void:
	fire = 0.0
	dead = true
	hp = 0.0
	push += away.normalized() * 2.5
	if anim.has_animation("die"):
		anim.play("die", 0.05)
	go("dead")
	if not anim.has_animation("die"):
		t = 0.85
	Fx.burst(fight.world, chest(), Color(2.4, 0.25, 0.12), 34, 5.5, 0.7, 0.06)
	fell.emit(self)
