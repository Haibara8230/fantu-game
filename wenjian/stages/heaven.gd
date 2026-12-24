extends "res://stages/salt.gd"
## 天门: the gate at the end of the road. It is very high, there is a line of light between its doors, and the line is painted.

const GATE := Vector2(0.0, -8.4)
const HIM := Vector2(0.0, -3.4)

var _close_t := -1.0
var _truth := true
var _beam: MeshInstance3D
var _glow: OmniLight3D


func _place() -> void:
	place = "天门"
	cam_dist = 22.0
	var at_: Array[Transform3D] = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i in 300:
		var side := -1.0 if i % 2 == 0 else 1.0
		var c := (i / 2) % 10
		var r := (i / 2) / 10
		var p := Vector3(side * (11.4 + c * 1.5) + rng.randf_range(-0.1, 0.1), 0, -8.0 + r * 1.25 + rng.randf_range(-0.1, 0.1))
		var v := Vector3(GATE.x, 0, GATE.y - 2.0) - p
		at_.append(Transform3D(Basis(Vector3.UP, atan2(v.x, v.z)), p))
	if not trip:
		crowd(at_)
	prop("tianmen", Vector3(GATE.x, 0, GATE.y), 9.6, 0.0, Color(1.0, 1.0, 1.0))
	var st := StandardMaterial3D.new()
	st.albedo_color = Color(0.70, 0.73, 0.78)
	st.roughness = 0.55
	st.normal_enabled = true
	st.normal_texture = _tex("stone_n.jpg")
	st.normal_scale = 0.35
	st.uv1_triplanar = true
	st.uv1_scale = Vector3.ONE * 0.4
	for i in 3:
		block(Vector3(10.4 - i * 1.1, 0.16, 0.7), Vector3(GATE.x, 0.08 + 0.16 * i, GATE.y + 3.0 - i * 0.66), st, null, 0.03)
	# the line of light
	var q := QuadMesh.new()
	q.size = Vector2(0.07, 3.7)
	_beam = MeshInstance3D.new()
	_beam.mesh = q
	_beam.material_override = Fx.glow_mat(Color(2.6, 2.2, 1.5))
	(_beam.material_override as StandardMaterial3D).billboard_mode = BaseMaterial3D.BILLBOARD_DISABLED
	_beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_beam.position = Vector3(GATE.x, 2.2, GATE.y + 1.25)
	ground.add_child(_beam)
	_glow = _lamp(at(GATE.x, GATE.y + 2.2, 1.6), Color(1.0, 0.86, 0.60), 1.6, 6.0, false)
	_glow.light_specular = 0.0
	hero.position = at(-1.6, 3.6)


func _look() -> Vector3:
	var l := ground.to_local(hero.position)
	return at(clampf(l.x * 0.80, -6.0, 6.0), l.z * 0.60 - 2.9)


func _opened(_layer: CanvasLayer) -> void:
	var p := person("zu", at(HIM.x, HIM.y), 1.84, 180.0)
	p.shadeless()
	var u := Umbrella.new()
	u.black = true
	add_child(u)
	u.position = at(1.7, HIM.y - 0.9, 0.55)
	u.rotation_degrees = Vector3(-66, 24, 8)
	p.set_meta("umb", u)
	for m: MeshInstance3D in u.find_children("*", "MeshInstance3D", true, false):
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fight.cleared.connect(func() -> void:
		peace = true
		fight.snd.music("calm", -18.0)
		soon("zu_after", 1.9))


func _begin() -> void:
	Me.use("tale")
	Me.d.place = "heaven"
	Me.write()
	fight.state = "roam"
	fight.snd.music("calm", -20.0)
	fight.hud.title(place)
	soon("heaven", 2.2)


func _told(to: String) -> void:
	match to:
		"@fight_zu":
			var p := people[0]
			p.visible = false
			(p.get_meta("umb") as Node3D).visible = false
			solids = solids.filter(func(s: Vector3) -> bool: return Vector2(s.x - p.global_position.x, s.y - p.global_position.z).length() > 0.1)
			peace = false
			fight.ambush(["zu"], [p.global_position])
			fight.hud.say("祖师：“你的影子，借我一用。”")
		"@end":
			_close()
		_:
			super(to)


func _live(delta: float) -> void:
	super(delta)
	if _close_t >= 0.0:
		_close_t += delta
		_leave()


## Dust on the wind, row after row; or one by one through the door that was cut open for them.
func _leave() -> void:
	for k in _rows.size():
		var mm := _rows[k]
		for i in mm.instance_count:
			var o: Transform3D = _stand[k][i]
			var late := 0.4 + 5.0 * fposmod(i * 0.618 + k * 0.29, 1.0)
			var was := mm.get_instance_custom_data(i)
			if _truth:
				was.g = clampf((_close_t - late) / 2.6, 0.0, 1.0)
			else:
				var from := o.origin
				var to := Vector3(GATE.x, from.y, GATE.y + 1.5)
				var u := clampf((_close_t - late * 0.8) * 2.4 / from.distance_to(to), 0.0, 1.0)
				o.origin = from.lerp(to, u) + Vector3(0, 0.03 * absf(sin(_close_t * 7.0 + i)) * float(u > 0.0 and u < 1.0), 0)
				mm.set_instance_transform(i, o)
				was.g = smoothstep(0.86, 1.0, u)
			mm.set_instance_custom_data(i, was)
	if not _truth:
		var k := smoothstep(0.0, 1.4, _close_t)
		_beam.scale = Vector3(1.0 + 30.0 * k, 1.0 + 0.12 * k, 1.0)
		_glow.light_energy = 1.6 + 5.0 * k
		_glow.set_meta("e", _glow.light_energy)


func _close() -> void:
	_truth = Me.d.flags.has("c5_truth")
	_close_t = 0.0
	fight.snd.play("bell" if _truth else "clang", -2.0, 0.6)
	if not _truth:
		surge = 1.0
		shake_()
	Me.write()
	await get_tree().create_timer(8.5).timeout
	var tail := "玄霄山的崖壁上，多了三百个名字。最早的那一个，后面改刻了三个字：对不住。" if _truth else "那年冬天，官道上有个撑破伞的老人，帮人背行李。背得很慢，走一步，响一声。"
	fight.hud.close_chapter("第五章　无影　完", tail, "hold")


func shake_() -> void:
	fight.shake(0.2)


func _retry() -> void:
	go("heaven", {"tale": true})
