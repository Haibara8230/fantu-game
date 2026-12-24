class_name Elder
extends Foe
## 血衣客. Keeps his distance; three kinds of blood art, and wolves when he bleeds.

var wait := 1.4
var called := 0
var _done := false
var _near := 0.0
var _next := ""


func _dress(mi: MeshInstance3D) -> void:
	mat.set_shader_parameter("tint", Vector3(1.0, 1.0, 1.0))
	mat.set_shader_parameter("grain", 0.12)
	var tip := OmniLight3D.new()
	tip.light_color = Color(1.0, 0.18, 0.10)
	tip.light_energy = 1.1
	tip.omni_range = 2.6
	tip.position = Vector3(0, 1.2, 0.35)
	body.add_child(tip)
	mi.name = "body"


func _think(delta: float) -> void:
	var d := to_hero()
	var far := d.length()
	_near = _near + delta if far < 2.4 else maxf(0.0, _near - delta)
	match state:
		"enter":
			face_hero(8.0, delta)
			if t > 1.6:
				go("stand")
		"stand":
			wait -= delta
			face_hero(5.0, delta)
			var n := d / maxf(far, 0.01)
			var v := Vector3(n.z, 0, -n.x) * 0.6 * signf(sin(_seen * 0.4) + 0.01)
			if far < 4.2:
				v -= n
			elif far > 6.5:
				v += n
			# he likes the middle of the stone, where there is room to work
			var out := Vector3(position.x, 0, position.z)
			if out.length() > 3.2:
				v -= out.normalized() * (out.length() - 3.2) * 1.6
			if v.length() > 0.2:
				position += v.normalized() * float(data.walk) * delta
				if anim.current_animation != "walk":
					anim.play("walk", 0.3)
			if _near > 1.7:
				_vanish()
			elif wait <= 0.0:
				_choose()
		"cast":
			face_hero(3.0, delta)
			if not _done and t > 0.50:
				_done = true
				_release()
			if t > 1.25:
				wait = lerpf(1.6, 0.7, 1.0 - hp / full)
				go("stand")
		"summon":
			if not _done and t > 0.75:
				_done = true
				fight.call_wolves(2)
			if t > 1.9:
				go("stand")
		"mist":
			if t > 0.42 and not _done:
				_done = true
				var a := randf() * TAU
				var at := fight.hero.position + Vector3(sin(a), 0, cos(a)) * 5.0
				at = at.limit_length(3.8)
				if at.distance_to(fight.hero.position) < 3.2:
					at = -fight.hero.position.normalized() * 2.6
				position = fight.world.hold_in(at, 0.9)
				Fx.burst(fight.world, chest(), Color(1.8, 0.10, 0.06), 30, 3.0, 0.6, 0.09, Vector3.UP, 180, 1.0)
			_gone = clampf(1.0 - absf(t - 0.42) / 0.42, 0.0, 1.0)
			mat.set_shader_parameter("gone", _gone)
			if t > 0.9:
				wait = 0.15
				go("stand")
		"hurt":
			if t > 0.5:
				wait = minf(wait, 0.5)
				go("stand")


func _choose() -> void:
	var part := hp / full
	_done = false
	if (called == 0 and part < 0.66) or (called == 1 and part < 0.30):
		called += 1
		anim.play("summon", 0.12)
		fight.snd.play("howl", -8.0, 0.8)
		fight.hud.say("血衣客：“去，撕了他。”")
		go("summon")
		return
	_next = ["fan", "pool", "fan", "rain"].pick_random() if part < 0.66 else ["fan", "pool"].pick_random()
	anim.play("cast", 0.10)
	fight.snd.play("blood", -5.0)
	go("cast")


func _release() -> void:
	var a := facing
	match _next:
		"fan":
			var n := 3 if hp > full * 0.5 else 5
			for i in n:
				Orb.throw(fight, self, position + ahead() * 0.7 + Vector3(0, 1.05, 0), a + (i - (n - 1) / 2.0) * 0.30, 5.6)
		"pool":
			for i in 3:
				fight.eruption(self, fight.hero.position + fight.hero.drift() * 0.35 * i, 1.25, 0.95 + i * 0.32, 1.25)
		"rain":
			for i in 9:
				var r := sqrt(randf()) * 4.2
				var g := randf() * TAU
				fight.eruption(self, fight.world.hold_in(Vector3(sin(g) * r, 0, cos(g) * r), 0.0), 1.05, 0.9 + i * 0.13, 1.1)


func _vanish() -> void:
	_near = 0.0
	_done = false
	fight.snd.play("blood", -6.0, 1.3)
	Fx.burst(fight.world, chest(), Color(1.8, 0.10, 0.06), 40, 3.5, 0.7, 0.09, Vector3.UP, 180, 1.0)
	go("mist")


## In the story he is beaten, not dead: what follows is a conversation.
func _die(away: Vector3) -> void:
	if not fight.plan.get("story", false) or fight.world.trip:
		super(away)
		return
	dead = true
	hp = 1.0
	go("kneel")
	anim.play("die", 0.1, 0.8)
	fight.later(0.75, func() -> void: anim.pause())
	fell.emit(self)


func finish() -> void:
	anim.play()
	go("dead")
	Fx.burst(fight.world, chest(), Color(2.4, 0.15, 0.08), 50, 5.0, 0.9, 0.07)


func fade_out() -> void:
	go("dead")
	t = 0.9


func _stagger() -> void:
	if state in ["mist", "summon"]:
		return
	super()
