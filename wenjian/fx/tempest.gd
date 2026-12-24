class_name Tempest
extends Node3D
## 天劫 as it happens: the sky closes, the thunder comes in rounds (Ordeal.ROUNDS), and the last stroke has to be cut down.

const BLUE := Color(0.45, 0.55, 1.0)
const FIRE := Color(1.0, 0.52, 0.18)
const LAST := 6.5                    # seconds the last stroke gathers

var stage: Stage
var fight: Fight
var hero: Hero
var level := 3
var hits := 0
var left := 0.0                      # of the last stroke; 0 when it is not here
var spots: Array = []                # [time left, centre, radius, kind, its own number]: what is about to be struck
var haven := Vector3.INF             # the one place the eye of the storm leaves alone
var over := false
var _rounds: Array = []
var _what := ""
var _n := 0
var _wait := 2.4
var _t := 0.0
var _gather := 0.0
var _mind: Foe
var _was := {}
var _disc: MeshInstance3D
var _skin: ShaderMaterial
var _core: MeshInstance3D
var _core_mat: ShaderMaterial
var _tint := BLUE


static func begin(s: Stage) -> Tempest:
	var w := Tempest.new()
	w.stage = s
	w.fight = s.fight
	w.hero = s.hero
	w.level = int(Me.d.level)
	s.add_child(w)
	return w


func _ready() -> void:
	_tint = FIRE if level == 7 else BLUE
	_rounds = Ordeal.ROUNDS[level].duplicate(true)
	_was = {"peace": stage.peace, "dist": stage.cam_dist, "state": fight.state, "night": stage.night, "air": stage.env.ambient_light_color, "sat": stage.env.adjustment_saturation}
	stage.peace = false
	fight.state = "roam"
	hero.hp = Me.s.hp
	hero.qi = Me.s.qi
	hero.sit_down(hero.position + Vector3(0.12, 0, 1.0), true)          # he was sitting when it found him
	fight.hud.title(Ordeal.NAMES[level])
	fight.hud.say(Ordeal.OPENS[level])
	fight.snd.music("battle")
	fight.snd.play("far", 0.0)
	var p := PlaneMesh.new()
	p.size = Vector2.ONE * 30.0
	_skin = ShaderMaterial.new()
	_skin.shader = load("res://fx/storm.gdshader")
	_skin.set_shader_parameter("noise", Fx.noise())
	_skin.set_shader_parameter("vein", _tint)
	_disc = MeshInstance3D.new()
	_disc.mesh = p
	_disc.material_override = _skin
	_disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_disc.position = Vector3(hero.position.x, 0.05, hero.position.z)
	add_child(_disc)
	var t := create_tween().set_parallel()
	t.tween_method(stage._set_night, stage.night, 0.72, 1.8)
	t.tween_property(stage, "cam_dist", float(_was.dist) + 3.0, 1.8).set_trans(Tween.TRANS_SINE)
	t.tween_property(stage.env, "ambient_light_color", Color(0.50, 0.46, 0.86) if _tint == BLUE else Color(0.80, 0.52, 0.46), 1.8)
	t.tween_method(func(v: float) -> void: _skin.set_shader_parameter("strength", v), 0.0, 1.0, 1.8)


func _process(delta: float) -> void:
	if over:
		return
	if hero.hp <= 1.0:
		_fail()
		return
	if _t < 1.7 and _t + delta >= 1.7:
		hero.get_up()
	_t += delta
	_disc.position = _disc.position.lerp(Vector3(hero.position.x, 0.05, hero.position.z), 1.0 - exp(-delta * 1.2))
	for q: Array in spots.duplicate():
		q[0] -= delta
		if q[0] <= 0.0:
			spots.erase(q)
			_hit(q)
	if randf() < delta * 0.55:
		_far_off()
	if left > 0.0:
		_last(delta)
		return
	if is_instance_valid(_mind) and not _mind.dead:
		if randf() < delta * 0.35:
			_mark(hero.position + hero.drift() * 0.4, 1.15, 0.95, "aim")
		return
	_wait -= delta
	if _wait > 0.0:
		return
	if _n <= 0:
		haven = Vector3.INF
		if not spots.is_empty():
			return
		var q: Array = _rounds.pop_front()
		_what = q[0]
		_n = q[1]
	_n -= 1
	match _what:
		"aim":
			_mark(hero.position + hero.drift() * randf_range(0.1, 0.6), 1.25, 0.90, "aim")
			_wait = 0.78 if _n > 0 else 1.3
		"rain":
			var o := hero.position
			_mark(o, 1.25, 1.05, "rain")
			var a := randf() * TAU
			for i in 9:
				a += TAU / 9.0 * randf_range(0.85, 1.15)
				_mark(o + Vector3(sin(a), 0, cos(a)) * randf_range(2.1, 5.2), 1.25, 1.05 + 0.03 * i, "rain")
			_wait = 1.5
		"march":
			var a := randf() * TAU
			var v := Vector3(sin(a), 0, cos(a))
			for i in 8:
				_mark(hero.position + v * (i * 1.55 - 4.6), 1.05, 0.80 + 0.13 * i, "march")
			_wait = 1.25
		"eye":
			var a := randf() * TAU
			haven = stage.hold_in(hero.position + Vector3(sin(a), 0, cos(a)) * 3.0, 0.8)
			Fx.warn(stage, haven, Vector2.ONE * 3.0, 1.75, false, 0.0, Color(0.12, 0.85, 0.70))
			Fx.warn(stage, hero.position, Vector2.ONE * 17.0, 1.75, false, 0.0, Color(_tint.r, _tint.g, _tint.b) * 0.45)
			spots.append([1.75, hero.position, 8.5, "eye", randi()])
			_wait = 2.5
		"mind":
			_meet()
			_wait = 1.0
		"blade":
			left = Ordeal.thick(level)
			_gather = 0.0
			fight.hud.title("迎雷")
			fight.hud.say("最后一道躲不开。出剑，把它削薄。")
			fight.snd.play("far", 2.0, 1.2)
			_pillar()


func _mark(at: Vector3, r: float, wait: float, kind: String) -> void:
	var p := Vector3(at.x, 0, at.z)
	Fx.warn(stage, p, Vector2.ONE * r * 2.0, wait, false, 0.0, Color(0.42, 0.50, 1.0) if _tint == BLUE else Color(1.0, 0.34, 0.06))
	spots.append([wait, p, r, kind, randi()])


func _hit(q: Array) -> void:
	var at: Vector3 = q[1]
	var here := Vector2(hero.position.x - at.x, hero.position.z - at.z).length()
	if q[3] == "eye":
		for i in 14:
			var a := i * TAU / 14.0 + randf() * 0.3
			var p := at + Vector3(sin(a), 0, cos(a)) * randf_range(1.5, 7.5)
			if p.distance_to(haven) > 1.8:
				Bolt.fall(stage, p, 0.9, _tint)
		fight.snd.play("thunder", 0.0, 0.85)
		fight.shake(0.20)
		if Vector2(hero.position.x - haven.x, hero.position.z - haven.z).length() > 1.5 and here < float(q[2]):
			_struck("eye", at)
		return
	Bolt.fall(stage, at, 1.0, _tint)
	Fx.dust(stage, at, 6, 0.8, 2.4)
	_scorch(at, q[2])
	fight.snd.play("thunder", -6.0, randf_range(0.95, 1.3))
	fight.shake(0.07)
	for f in fight.foes.duplicate():
		if is_instance_valid(f) and not f.dead and Vector2(f.position.x - at.x, f.position.z - at.z).length() < float(q[2]):
			fight.strike(f, 1.4, 1.0, true, at)
	if here < float(q[2]) + 0.1:
		_struck(q[3], at)


func _struck(kind: String, from: Vector3) -> void:
	if fight.smite(Ordeal.share(Me.d, kind), from):
		hits += 1


## A burnt star that cools and is gone.
func _scorch(at: Vector3, r: float) -> void:
	var m := Fx.warn(stage, at, Vector2.ONE * r * 1.7, 0.02, false, 0.0, Color(_tint.r, _tint.g, _tint.b) * 0.8)
	m.global_position.y = 0.03


## Lightning behind everything: the whole place starts for a moment.
func _far_off() -> void:
	var e := stage.env
	var was := (stage._by_day.far as Color).lerp(Color(0.012, 0.014, 0.024), stage.night)
	var t := create_tween()
	for k: float in [0.55, 0.1, 0.35, 0.0]:
		t.tween_property(e, "background_color", was.lerp(Color(0.55, 0.60, 1.0) if _tint == BLUE else Color(1.0, 0.62, 0.42), k), 0.05)
	fight.later(randf_range(0.2, 0.7), func() -> void: fight.snd.play("far", -9.0, randf_range(0.85, 1.1)))


## 心魔: himself, about as strong as he is.
func _meet() -> void:
	fight.plan = {"hp": 1.0, "atk": 1.0, "waves": [], "extra": 0}
	_mind = fight.spawn("dust", stage.hold_in(hero.position + Vector3(0, 0, -3.4), 0.5))
	_mind.data = _mind.data.duplicate()
	_mind.data.merge({"name": "心魔", "stage": Realm.title(level), "xp": 0, "guard": 0.0, "hollow": true}, true)
	_mind.fell.connect(func(f: Foe) -> void:
		Fx.burst(stage, f.chest(), Color(2.4, 0.8, 0.2), 90, 4.0, 1.4, 0.07, Vector3.UP, 120, 0.8)
		fight.later(0.7, func() -> void:
			if is_instance_valid(f):
				Fx.burst(stage, f.chest(), Color(0.5, 0.5, 0.6), 60, 2.0, 1.6, 0.06, Vector3.UP, 120, 0.6)
				f.queue_free()))
	_mind.full = float(Me.s.atk) * (34.0 + 3.0 * (level - 11))
	_mind.hp = _mind.full
	_mind.atk = float(Me.s.guard) + float(Me.s.hp) * 0.085 * (1.0 - 0.15 * mini(int(Me.d.ordeal.lost), 4))
	fight.hud.say(["“你数到一千了吗？”", "“都是因为你。”", "“换我来，会比你好。”"][randi() % 3])


# ---------------------------------------------------------------- the last stroke

func _pillar() -> void:
	var c := CylinderMesh.new()
	c.top_radius = 0.5
	c.bottom_radius = 0.5
	c.height = 16.0
	c.cap_top = false
	c.cap_bottom = false
	_core = MeshInstance3D.new()
	_core.mesh = c
	_core_mat = ShaderMaterial.new()
	_core_mat.shader = load("res://fx/pillar.gdshader")
	_core_mat.set_shader_parameter("noise", Fx.noise())
	_core_mat.set_shader_parameter("tint", _tint)
	_core.material_override = _core_mat
	_core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_core)


func _last(delta: float) -> void:
	_gather += delta
	var k := _gather / LAST
	var part := clampf(left / Ordeal.thick(level), 0.0, 1.0)
	# it comes down on him slowly, wherever he goes
	_core.position = Vector3(hero.position.x, 8.0 + lerpf(9.5, 2.6, k), hero.position.z)
	var w := lerpf(0.35, 2.2, part) * (1.0 + 0.07 * sin(_t * 31.0))
	_core.scale = Vector3(w, 1.0, w)
	_core_mat.set_shader_parameter("hot", k)
	if randf() < delta * (4.0 + 7.0 * k):
		var a := randf() * TAU
		var o := hero.position + Vector3(sin(a), 0, cos(a)) * randf_range(1.4, 4.0)
		Bolt.link(stage, _core.position - Vector3(0, 7.4, 0), o, _tint)
		fight.snd.play("zap", -15.0 + 6.0 * k)
	fight.shake(0.02 + 0.05 * k)
	if _gather >= LAST:
		_land()


## A move let go under it takes something off.
func cut(slot: String) -> void:
	if left <= 0.0 or over:
		return
	var off := float(Ordeal.CUTS.get(slot, 0.0))
	if off <= 0.0:
		return
	left = maxf(0.001, left - off)
	var foot := _core.position.y - 8.0
	var o := hero.position + Vector3(0, maxf(foot, 2.0), 0)
	for i in 1 + int(off * 8.0):
		var v := Vector3(randf_range(-1.0, 1.0), randf_range(-0.5, 0.5), 0).normalized() * (1.0 + off * 4.0)
		var p := o + Vector3(0, randf_range(0.0, 1.6), 0)
		Slit.open(stage, p - v, p + v, 0.10 + off * 0.4)
	Fx.burst(stage, o, Color(_tint.r, _tint.g, _tint.b) * 3.0, 16 + int(off * 60.0), 6.0, 0.6, 0.06, Vector3.UP, 180, -4.0)
	fight.snd.play("clang", -9.0, 0.7 + (1.0 - left) * 0.6)
	if left <= 0.01:
		_land()


func _land() -> void:
	var rest := left / Ordeal.thick(level)
	left = 0.0
	_core.queue_free()
	fight.snd.play("thunder", 3.0, 0.7)
	fight.shake(0.30)
	var gold := Color(1.0, 0.78, 0.34)
	for i in 5:
		Bolt.fall(stage, hero.position + Vector3(randf_range(-0.3, 0.3), 0, randf_range(-0.2, 0.2)), 1.7, _tint if rest > 0.02 else gold)
	if rest > 0.02:
		hero.safe = 0.0
		hero.ward = 0.0
		_struck_by_the_last(rest)
	if not over:
		_stand(gold)


func _struck_by_the_last(rest: float) -> void:
	if fight.smite(Ordeal.share(Me.d, "blade") * rest, hero.position + Vector3(0, 0, -1.0)):
		if rest > 0.25:
			hits += 1
	if hero.hp <= 1.0:
		_fail()


# ---------------------------------------------------------------- how it ends

func _stand(gold: Color) -> void:
	over = true
	var g := Ordeal.stood(Me.d, hits)
	fight.hud.title("渡劫")
	fight.hud.say("云散了。%s，气血与攻击从此多 %d%%。" % [Ordeal.GRACE[g], roundi(100.0 * float(Ordeal.GIFT[g]))])
	fight.snd.play("ascend", -2.0)
	Fx.warn(stage, hero.position, Vector2.ONE * 9.0, 1.4, false, 0.0, Color(0.85, 0.62, 0.20))
	Fx.burst(stage, hero.position + Vector3(0, 0.3, 0), Color(2.6, 1.9, 0.7), 160, 7.0, 1.8, 0.06, Vector3.UP, 60, 1.5)
	Fx.light(stage, hero.position + Vector3(0, 1.5, 0), gold, 8.0, 12.0, 2.2)
	fight.later(1.9, func() -> void: _clear(true))


func _fail() -> void:
	over = true
	if is_instance_valid(_core):
		_core.queue_free()
	left = 0.0
	spots.clear()
	for f in fight.foes.duplicate():
		if is_instance_valid(f) and not f.dead:
			f.queue_free()
	fight.foes.clear()
	fight.hud.boss = null
	var off := Ordeal.thrown(Me.d)
	hero.safe = 9.0
	fight.hud.title("雷散了")
	fight.hud.say("还差一口气。修为散去 %d，养好了再来，云会薄一些。" % off)
	fight.later(2.4, func() -> void: _clear(false))


func _clear(won: bool) -> void:
	hero.safe = 0.0
	var t := create_tween().set_parallel()
	t.tween_method(stage._set_night, stage.night, float(_was.night), 1.4)
	t.tween_property(stage, "cam_dist", _was.dist, 1.4).set_trans(Tween.TRANS_SINE)
	t.tween_property(stage.env, "ambient_light_color", _was.air, 1.4)
	t.tween_method(func(v: float) -> void: _skin.set_shader_parameter("strength", v), 1.0, 0.0, 1.4)
	t.chain().tween_callback(queue_free)
	stage.peace = _was.peace
	fight.state = _was.state
	stage.ordeal = null
	fight.snd.music("calm", -15.0)
	Me.refresh()
	Me.write()
	stage.after_ordeal(won)
