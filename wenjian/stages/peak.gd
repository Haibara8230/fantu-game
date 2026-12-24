extends Snow
## 山顶: a round of broken paving above the clouds, a pit on its northern side, a stone sword through the pit.

const R := 8.4
const PIT := Vector2(0.0, -6.6)
const HOLE := 2.9

var _old: Foe
var _fire: Array[OmniLight3D] = []
var _hot := 1.0             # the fire below: 1 burning, more when the sword breaks, 0 out
var _to := 1.0
var _sword: Node3D
var _day := 0.0
var _suns: Array[DirectionalLight3D] = []
var _core: ShaderMaterial
var _earth: ShaderMaterial


func _build() -> void:
	peace = true
	place = "山顶"
	cam_dist = 20.0
	gleam = 0.75
	_light()
	_earth = lay(44, 40, Vector2(0, -4.0), "pave", 0.4)
	_earth.set_shader_parameter("damp", 0.0)
	_earth.set_shader_parameter("moss", 0.0)
	_earth.set_shader_parameter("dirt", 0.7)
	for q: Array in [["snow", Color(0.215, 0.195, 0.190)], ["rocky", 1.0], ["wet", Vector3(0.37, 0.355, 0.35)], ["ember", 1.0], ["own_cut", 1.0], ["cut", _tex("stone_c.jpg")],
			["cut_n", _tex("stone_n.jpg")], ["seal", _tex("floor_c.jpg")], ["seal_n", _tex("floor_n.jpg")], ["seal_at", Vector3(0.0, 1.3, 5.0)]]:
		_earth.set_shader_parameter(q[0], q[1])
	_pit()
	_things()
	_sea()
	prints()
	falling(760, Vector3(0.35, 0, -0.25), Color(0.55, 0.52, 0.52), 0.8)
	hero.position = at(0.0, 6.2)


func at(x: float, z: float, y := 0.0) -> Vector3:
	return ground.to_global(Vector3(x, y, z))


func swept(x: float, z: float) -> float:
	var r := Vector2(x, z).length()
	var mid := Vector2(x, z - 1.3).length()
	var disc := smoothstep(5.6, 3.6, mid) * 0.95
	return clampf(maxf(maxf(disc, 0.24 + 0.30 * smoothstep(1.0, 0.0, absf(r - 6.6))), smoothstep(HOLE + 2.6, HOLE, Vector2(x, z).distance_to(PIT))), 0.0, 0.95)


## The hill is splitting from the pit outwards; the figure in the middle still holds.
func hot(x: float, z: float) -> float:
	var d := Vector2(x, z).distance_to(PIT)
	return maxf(smoothstep(3.4, 5.6, Vector2(x, z - 1.3).length()), smoothstep(6.5, 4.0, d))


func rise(x: float, z: float) -> float:
	var n := 0.4 * (sin(x * 1.1 + z * 0.8) + sin(x * 0.7 - z * 1.6))
	var p := Vector2(x, z).distance_to(PIT)
	if p < HOLE + 0.6 * sin(atan2(z - PIT.y, x) * 5.0) * 0.4:
		return -minf((HOLE - p) * 4.0 + 0.4, 3.6)
	var r := minf(Vector2(x, z).length() - R - 0.5, p - HOLE - 1.5)
	if r > 0.0:
		return -minf(r * 4.5, 13.0) - n * minf(r, 1.0)
	return 0.0


func inside(p: Vector3) -> Vector3:
	var l := ground.to_local(p)
	var v := Vector2(l.x, l.z)
	if v.length() > R - 0.4:
		v = v.normalized() * (R - 0.4)
	var d := v - PIT
	if d.length() < HOLE + 0.7:
		v = PIT + d.normalized() * (HOLE + 0.7) if d.length() > 0.01 else PIT + Vector2(0, HOLE + 0.7)
	return ground.to_global(Vector3(v.x, l.y, v.y))


func _look() -> Vector3:
	var l := ground.to_local(hero.position)
	return at(clampf(l.x * 0.75, -5.0, 5.0), clampf(l.z * 0.7 - 1.6, -5.0, 3.4))


func _light() -> void:
	_sky()
	env.background_color = Color(0.040, 0.050, 0.075)
	env.ambient_light_color = Color(0.47, 0.50, 0.63)
	env.ambient_light_energy = 0.34
	env.fog_light_color = Color(0.085, 0.085, 0.110)
	env.fog_density = 0.003
	env.volumetric_fog_density = 0.010
	env.volumetric_fog_albedo = Color(0.95, 0.86, 0.80)
	env.tonemap_exposure = 1.05
	_suns.append(sun(Vector3(-7.0, 7.0, 3.0), Color(0.60, 0.74, 1.0), 1.15, true))
	_suns.append(sun(Vector3(5, 4, -7), Color(1.0, 0.46, 0.18), 0.55))
	_suns.append(sun(Vector3(3, 6, 8), Color(0.95, 0.95, 1.0), 0.75, false, 2))


func _pit() -> void:
	var pm := PlaneMesh.new()
	pm.size = Vector2.ONE * (HOLE * 2.3)
	_core = ShaderMaterial.new()
	_core.shader = load("res://fx/magma.gdshader")
	_core.set_shader_parameter("noise", _tex("cloud.png"))
	var mi := MeshInstance3D.new()
	mi.mesh = pm
	mi.material_override = _core
	mi.position = Vector3(PIT.x, -1.5, PIT.y)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ground.add_child(mi)
	for q: Array in [[0.0, 1.5, -0.5, 6.5, 8.5], [-1.6, 1.4, 0.3, 2.4, 5.0], [1.6, 1.4, 0.3, 2.4, 5.0]]:
		var l := _lamp(at(PIT.x + q[0], PIT.y + q[1], q[2]), Color(1.0, 0.40, 0.12), q[3], q[4], q[3] > 5.0)
		l.set_meta("full", q[3])
		l.light_volumetric_fog_energy = 0.0
		l.light_specular = 0.0
		_fire.append(l)
	motes(Vector3(PIT.x, -0.6, PIT.y), Color(1.0, 0.40, 0.09), 160, 4.5, 0.05, Vector2(1.0, 2.6), 0.0, 2.2).name = "sparks"
	# the rim: stones set on edge
	var st := stone(Color(0.44, 0.42, 0.42), 0.6)
	for i in 22:
		var a := TAU * i / 22.0
		var b := block(Vector3(0.78, 0.34 + 0.12 * (i % 3), 0.42), Vector3(PIT.x + sin(a) * (HOLE + 0.32), 0.08, PIT.y + cos(a) * (HOLE + 0.32)), st, null, 0.06)
		b.rotation.y = a
		b.rotation.x = 0.06 * (i % 4) - 0.1


func _things() -> void:
	var w := Color(0.72, 0.72, 0.75)
	if ResourceLoader.exists("res://art/props/gsword.glb"):
		_sword = prop("gsword", Vector3(PIT.x, -3.1, PIT.y), 10.6, 0.0, Color(0.70, 0.70, 0.74))
	if ResourceLoader.exists("res://art/props/column.glb"):
		for q: Array in [[-7.0, -3.4, 2.6, 0.0], [7.0, -3.4, 3.4, 80.0], [-7.9, 1.6, 1.9, 200.0], [7.8, 2.0, 2.3, 130.0]]:
			prop("column", Vector3(q[0], -0.05, q[1]), q[2], q[3], w, 0.55)
	if ResourceLoader.exists("res://art/props/banner.glb"):
		for q: Array in [[-4.4, -7.4, 14.0], [4.4, -7.4, -14.0]]:
			prop("banner", Vector3(q[0], 0, q[1]), 3.9, q[2], w, 0.3)
	if ResourceLoader.exists("res://art/props/furnace.glb"):
		prop("furnace", Vector3(-5.9, 0, -4.7), 1.7, 20.0, w, 0.7)
		prop("furnace", Vector3(5.9, 0, -4.7), 1.7, -20.0, w, 0.7)
		for s: float in [-1.0, 1.0]:
			_lamp(at(s * 5.7, -4.0, 0.9), Color(1.0, 0.48, 0.16), 1.6, 3.2, false)
	for q: Array in [[-3.4, 5.9], [3.6, 5.7], [-6.4, 4.2], [6.5, 4.0]]:
		lantern(Vector3(q[0], 0, q[1]), 0.9, 1.35)
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	for i in 30:
		var a := TAU * i / 30.0
		var g := rng.randf_range(0.40, 0.56)
		var r := R + rng.randf_range(0.2, 1.0)
		if Vector2(sin(a) * r, cos(a) * r).distance_to(PIT) < HOLE + 0.8:
			continue
		prop(["rock1", "rock2"][i % 2], Vector3(sin(a) * r, rng.randf_range(-6.4, -5.3), cos(a) * r), rng.randf_range(4.2, 5.4), rng.randf_range(0, 360), Color(g, g * 1.02, g * 1.06))
	for i in 9:
		var a := -1.3 + 2.6 * i / 8.0 + PI
		prop(["rock1", "rock2"][i % 2], Vector3(PIT.x + sin(a) * (HOLE + 1.9), rng.randf_range(-3.2, -2.2), PIT.y + cos(a) * (HOLE + 1.9)), rng.randf_range(3.4, 5.0), rng.randf_range(0, 360), Color(0.42, 0.42, 0.45))
	for i in 9:
		var a := rng.randf() * TAU
		prop("sword2" if i % 2 else "sword1", Vector3(sin(a) * rng.randf_range(6.4, 7.6), -0.28, absf(cos(a)) * 5.0 - 1.0), 1.3, rng.randf_range(0, 360), Color(0.6, 0.58, 0.58), 0.0, null, Vector3(rng.randf_range(-14, 14), 0, rng.randf_range(-14, 14)))


func _sea() -> void:
	var p := PlaneMesh.new()
	p.size = Vector2(260, 260)
	var m := MeshInstance3D.new()
	m.mesh = p
	var s := ShaderMaterial.new()
	s.shader = load("res://clouds.gdshader")
	s.set_shader_parameter("noise", _tex("cloud.png"))
	s.set_shader_parameter("open", 1.0)
	s.set_shader_parameter("lit", Color(0.42, 0.43, 0.49))
	s.render_priority = -9
	m.material_override = s
	m.position.y = -3.6
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	for q: Array in [[-17, -14, 11.0], [16, -17, 13.0], [-24, -2, 10.0], [23, -5, 11.0], [-13, 13, 6.5], [15, 12, 7.0], [3, -26, 12.0]]:
		prop("crag" if ResourceLoader.exists("res://art/props/crag.glb") else "rock1", Vector3(q[0], -11.5, q[1]), q[2] * 1.25, q[0] * 31.0, Color(0.46, 0.49, 0.55))


func _opened(_layer: CanvasLayer) -> void:
	person("xie", at(0.0, -2.3), 1.86, 0.0)
	var t := person("taoist", at(-2.9, 4.6), 1.70, 150.0, false)
	t.visible = false
	var u := person("umb", at(3.0, 4.4), 1.82, 200.0, false)
	u.visible = false
	fight.cleared.connect(func() -> void:
		peace = true
		_to = 1.9
		jolt = 0.3
		fight.snd.play("rock", 2.0, 0.5)
		fight.snd.music("calm", -14.0)
		soon("xie_after", 2.0))


func _who(id: String) -> Person:
	for p in people:
		if p.who == id:
			return p
	return null


func _live(delta: float) -> void:
	_hot = move_toward(_hot, _to, delta * 0.45)
	for l in _fire:
		l.set_meta("e", float(l.get_meta("full")) * _hot)
	_core.set_shader_parameter("heat", _hot)
	_earth.set_shader_parameter("ember", maxf(0.002, _hot))
	if _day > 0.0:
		_dawn(delta)
	if talk.node in ["xie_after", "close_1", "seal_1", "let_1"]:
		_come("taoist", -2.3)
		if talk.node != "xie_after":
			_come("umb", 2.3)


## Someone is there all at once, a little to one side of him.
func _come(id: String, side: float) -> void:
	var p := _who(id)
	if p.visible:
		return
	p.visible = true
	p.global_position = hold_in(hero.position + Vector3(side, 0, 0.7))
	if p.global_position.distance_to(hero.position) < 1.2:
		p.global_position = hold_in(hero.position + Vector3(-side * 0.4, 0, 1.9))
	Fx.dust(self, p.global_position, 10, 0.8, 1.2)


## The ash turns to snow and the sun comes up.
func _dawn(delta: float) -> void:
	_day = minf(1.0, _day + delta * 0.16)
	var k := smoothstep(0.0, 1.0, _day)
	env.background_color = Color(0.040, 0.050, 0.075).lerp(Color(0.62, 0.62, 0.68), k)
	env.ambient_light_color = Color(0.47, 0.50, 0.63).lerp(Color(0.62, 0.70, 0.86), k)
	env.ambient_light_energy = lerpf(0.34, 0.55, k)
	env.fog_light_color = Color(0.085, 0.085, 0.110).lerp(Color(0.66, 0.62, 0.64), k)
	_suns[1].light_color = Color(1.0, 0.46, 0.18).lerp(Color(1.0, 0.74, 0.50), k)
	_suns[1].light_energy = lerpf(0.55, 2.1, k)
	for p in _flakes:
		var m := (p.draw_pass_1 as QuadMesh).material as StandardMaterial3D
		m.albedo_color = Color(0.44, 0.42, 0.42, 0.85).lerp(Color(1.0, 1.0, 1.0, 0.95), k)


func _begin() -> void:
	Me.use("tale")
	Me.d.place = "peak"
	Me.write()
	fight.state = "roam"
	fight.snd.music("calm", -18.0)
	fight.hud.title(place)
	soon("peak", 2.0)


func _told(to: String) -> void:
	match to:
		"@fight_xie":
			var p := _who("xie")
			p.visible = false
			solids = solids.filter(func(s: Vector3) -> bool: return Vector2(s.x - p.global_position.x, s.y - p.global_position.z).length() > 0.1)
			peace = false
			fight.ambush(["xie"], [p.global_position])
			_old = fight.foes[-1]
			fight.hud.say("谢掌门：“别怕。只是睡一觉。”")
		"@end":
			_close()
		_:
			super(to)


func _close() -> void:
	_to = 0.0
	_day = 0.001
	fight.snd.play("bell", 0.0, 0.6)
	var sparks := ground.get_node_or_null("sparks") as GPUParticles3D
	if sparks:
		sparks.emitting = false
	Me.write()
	await get_tree().create_timer(6.5).timeout
	fight.hud.close_chapter("第三章　封山　完", "问尘留在山上。落在肩上的，是雪。" if Me.d.flags.has("sealed") else "雪夜里贴着山石，听得见有人扫灰。")


func _retry() -> void:
	go("peak", {"tale": true})
