class_name Founder
extends Duelist
## 祖师, who has no shadow. He fights with a closed hand and a black umbrella, and he knows that others have one:
## he nails it to the ground (影钉), he calls those he has borrowed, and he opens the umbrella over the whole sky (天黑),
## when there is one patch of light left and it does not stand still.

const AIM := 0.60           # the mark follows the shadow this long
const NAIL := 0.52          # and then lies still this long
const LONG := 4.0
const NIGHT := 9.0
const LIGHT := 1.75         # how wide the patch of light is

var umb: Umbrella
var _nights := 0
var _dark := 0.0            # seconds of night left
var _bite := 0.0
var _spot: SpotLight3D
var _ring: MeshInstance3D
var _to := Vector3.ZERO
var _left := 0              # nails still to come
var _pinned := Vector3.ZERO # where the last mark was laid
var _way := Vector3.BACK    # where shadows point here


func _dress(mi: MeshInstance3D) -> void:
	steel = Color(0.80, 0.86, 1.0)
	super(mi)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	umb = Umbrella.new()
	umb.black = true
	body.add_child(umb)
	umb.position = Vector3(0.22, 1.00, -0.02)
	umb.rotation_degrees = Vector3(-42, 0, -20)
	for m: MeshInstance3D in umb.find_children("*", "MeshInstance3D", true, false):
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for l: Node in fight.world.get_children():
		if l is DirectionalLight3D and l.shadow_enabled:
			var v := -(l as DirectionalLight3D).global_basis.z
			_way = Vector3(v.x, 0, v.z).normalized()


func _think(delta: float) -> void:
	super(delta)
	if _dark > 0.0:
		_night(delta)


func _choose(far: float) -> void:
	var part := hp / full
	if _dark <= 0.0 and ((_nights == 0 and part < 0.72) or (_nights == 1 and part < 0.40) or (_nights == 2 and part < 0.15)):
		_nightfall()
		return
	var r := randf()
	if r < 0.34:
		_aim(1 if part > 0.7 else (2 if part > 0.4 else 3))
	elif r < 0.52 and _mine().size() < (1 if part > 0.6 else 2):
		_borrow()
	else:
		super(far)


func _mine() -> Array:
	return fight.foes.filter(func(f: Foe) -> bool: return is_instance_valid(f) and f is Gloom and not f.dead)


func _more(delta: float, _far: float) -> void:
	match state:
		"aim":
			face_hero(6.0, delta)
			if t > AIM and not _done:
				_done = true
				_pinned = fight.hero.position
				Fx.warn(fight.world, _pinned - _way * 0.5, Vector2(1.15, LONG), NAIL, true, atan2(_way.x, _way.z), Color(0.10, 0.14, 0.40))
				fight.snd.play("draw", -8.0, 1.5)
			if t > AIM + NAIL:
				_drive()
				_left -= 1
				if _left > 0:
					_done = false
					t = AIM * 0.45
				else:
					_rest(0.6, 1.3)
		"call":
			face_hero(4.0, delta)
			if t > 0.55 and not _done:
				_done = true
				var h := fight.hero.position
				var g := fight.spawn("gloom", fight.world.hold_in(h + _way * 1.9, 0.4))
				g.strengthen(full / float(data.hp) * 0.8, atk / float(data.atk) * 0.8)
				fight.hud.word(h + Vector3(0, 2.0, 0), "影子站起来了")
				fight.snd.play("cloth", 0.0, 0.6)
			if t > 1.1:
				_rest(0.4, 0.9)
		"night":
			umb.position.y = lerpf(1.0, 1.75, smoothstep(0.0, 0.7, t))
			umb.rotation_degrees = Vector3(-42, 0, -20) * (1.0 - smoothstep(0.0, 0.7, t))
			if t > 0.9 and not _done:
				_done = true
				_dark = NIGHT
			if t > 1.5:
				umb.position.y = 1.0
				umb.rotation_degrees = Vector3(-42, 0, -20)
				_rest(0.4, 0.8)


# ---------------------------------------------------------------- 影钉

func _aim(n: int) -> void:
	_left = n
	_done = false
	anim.stop()
	anim.play("cast", 0.10, 1.0)
	go("aim")
	fight.snd.play("qi", -5.0, 0.7)


## Whoever still stands where his shadow was marked is struck through it.
func _drive() -> void:
	var a := _pinned - _way * 0.5
	for i in 5:
		_spike(a + _way * (0.4 + i * 0.8) + Vector3(randf_range(-0.2, 0.2), 0, randf_range(-0.2, 0.2)))
	fight.snd.play("clang", -4.0, 0.6)
	fight.shake(0.09)
	var d := fight.hero.position - a
	var along := d.dot(_way)
	if along > -0.1 and along < LONG and (d - _way * along).length() < 0.66:
		fight.hurt_hero(self, 1.15, position)


func _spike(at: Vector3) -> void:
	var c := CylinderMesh.new()
	c.top_radius = 0.0
	c.bottom_radius = 0.10
	c.height = 1.5
	c.radial_segments = 5
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.015, 0.016, 0.022)
	m.roughness = 0.25
	c.material = m
	var n := MeshInstance3D.new()
	n.mesh = c
	fight.world.add_child(n)
	n.global_position = Vector3(at.x, -0.9, at.z)
	n.rotation = Vector3(randf_range(-0.2, 0.2), 0, randf_range(-0.2, 0.2))
	var tw := n.create_tween()
	tw.tween_property(n, "global_position:y", 0.62, 0.07)
	tw.tween_interval(0.35)
	tw.tween_property(n, "global_position:y", -0.9, 0.25)
	tw.tween_callback(n.queue_free)


func _borrow() -> void:
	_done = false
	anim.stop()
	anim.play("cast", 0.10, 0.9)
	go("call")
	fight.snd.play("qi", -4.0, 0.5)


# ---------------------------------------------------------------- 天黑

func _nightfall() -> void:
	_nights += 1
	_done = false
	anim.stop()
	anim.play("cast", 0.12, 0.6)
	go("night")
	fight.snd.play("bell", 0.0, 0.5)
	fight.hud.say("伞撑开了。天黑了。——待在光里。")
	var h := fight.hero.position
	_to = h
	_spot = SpotLight3D.new()
	_spot.light_color = Color(1.0, 0.93, 0.78)
	_spot.light_energy = 0.0
	_spot.spot_range = 12.0
	_spot.spot_angle = rad_to_deg(atan(LIGHT / 8.0)) + 1.0
	_spot.spot_angle_attenuation = 0.25
	_spot.shadow_enabled = true
	fight.world.add_child(_spot)
	_spot.global_position = h + Vector3(0, 8.0, 0)
	_spot.rotation = Vector3(-PI * 0.5, 0, 0)
	_ring = Fx.warn(fight.world, h, Vector2.ONE * LIGHT * 2.0, NIGHT + 1.0, false, 0.0, Color(0.30, 0.23, 0.10))
	_bite = 1.0


func _night(delta: float) -> void:
	_dark -= delta
	var k := minf(1.0, minf((NIGHT - _dark) * 2.0, maxf(0.0, _dark) * 1.5))
	fight.world.night = k
	_spot.light_energy = 9.0 * k
	var at := Vector3(_spot.global_position.x, 0, _spot.global_position.z)
	if at.distance_to(_to) < 0.3:
		for i in 12:
			var a := randf() * TAU
			_to = fight.world.hold_in(at + Vector3(sin(a), 0, cos(a)) * randf_range(2.6, 4.2), 1.2)
			_to.y = 0.0
			if _to.distance_to(at) > 2.0:
				break
	at = at.move_toward(_to, delta * (1.15 + 0.25 * _nights))
	_spot.global_position = at + Vector3(0, 8.0, 0)
	fight.world.patch = Vector3(at.x, at.z, LIGHT)
	if is_instance_valid(_ring):
		_ring.global_position = at + Vector3(0, 0.02, 0)
	_bite -= delta
	if _bite <= 0.0:
		_bite = 0.75
		var d := fight.hero.position - at
		if Vector2(d.x, d.z).length() > LIGHT + 0.1 and k > 0.6:
			fight.hero.safe = 0.0
			fight.hurt_hero(self, 0.42, fight.hero.position + Vector3(0.1, 0, 0))
			Fx.burst(fight.world, fight.hero.position + Vector3(0, 0.1, 0), Color(0.03, 0.03, 0.06), 20, 2.4, 0.7, 0.12, Vector3.UP, 40)
	if _dark <= 0.0:
		_daybreak()


func _daybreak() -> void:
	if _nights == 0:
		return
	_dark = 0.0
	fight.world.night = 0.0
	fight.world.patch = Vector3(0, 0, -1)
	if is_instance_valid(_spot):
		_spot.queue_free()
	if is_instance_valid(_ring):
		_ring.queue_free()


func lure() -> Vector3:
	if _dark <= 0.4 or not is_instance_valid(_spot):
		return Vector3.INF
	var at := Vector3(_spot.global_position.x, 0, _spot.global_position.z)
	return at if at.distance_to(fight.hero.position * Vector3(1, 0, 1)) > LIGHT * 0.72 else Vector3.INF


func threat() -> Vector3:
	if state == "aim" and _done and t > AIM + 0.12:
		var d := fight.hero.position - _pinned
		var side := Vector3(_way.z, 0, -_way.x)
		if absf(d.dot(side)) < 0.8:
			return side * (1.0 if d.dot(side) >= 0.0 else -1.0)
	return super()


func _stagger() -> void:
	if state in ["aim", "call", "night"]:
		return
	super()


func _die(away: Vector3) -> void:
	_daybreak()
	for f: Gloom in _mine():
		f.hp = 0.0
		f._die(Vector3.ZERO)
	umb.visible = false
	super(away)
