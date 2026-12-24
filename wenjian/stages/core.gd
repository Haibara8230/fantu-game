extends Snow
## 炉心: a round room of burnt brick, its walls covered with tallies scratched by a fingernail. In the middle a boy sits and counts.

const R := 8.2
const RING := 10.6
const BOY := Vector2(0.0, 0.2)
const HIM := Vector2(0.0, -3.0)

var _dawn := -1.0
var _kid: Person
var _glows: Array[ShaderMaterial] = []
var _shaft: SpotLight3D
var _said := 1
var _tick := 0.0
var _suns: Array[DirectionalLight3D] = []
var _floor: ShaderMaterial
var _door: MeshInstance3D


func _build() -> void:
	peace = true
	place = "炉心"
	cam_dist = 21.0
	gleam = 0.8
	_light()
	var m := lay(52, 46, Vector2(0, -3.0), "pave", 0.4)
	m.set_shader_parameter("damp", 0.0)
	m.set_shader_parameter("moss", 0.0)
	m.set_shader_parameter("dirt", 0.7)
	for q: Array in [["snow", Color(0.160, 0.158, 0.172)], ["wet", Vector3(0.27, 0.26, 0.27)], ["ember", 1.0]]:
		m.set_shader_parameter(q[0], q[1])
	_floor = m
	_walls()
	_way()
	shards(Vector2(R, R), 560, 22, func(x: float, z: float) -> float: return smoothstep(3.0, 7.5, Vector2(x, z).length()) * float(Vector2(x, z).length() < R + 1.2))
	mist(Vector3(0, 0, -1.0), Vector3(24, 0.8, 24), Color(0.62, 0.62, 0.70), 0.12)
	prints()
	falling(260, Vector3(0.08, 0, 0.05), Color(0.50, 0.44, 0.42), 0.8)
	motes(Vector3(0, 0.4, 0), Color(1.0, 0.42, 0.10), 110, 5.0, 0.035, Vector2(0.4, 1.4), 0.0, 8.0)
	hero.position = at(0.0, 6.0)


func at(x: float, z: float, y := 0.0) -> Vector3:
	return ground.to_global(Vector3(x, y, z))


## Where he sits: the lord of this place looks for it.
func heart() -> Vector3:
	return at(BOY.x, BOY.y)


func swept(x: float, z: float) -> float:
	var r := Vector2(x, z).length()
	var torn := 0.5 + 0.5 * sin(atan2(x, z) * 3.0 + 1.3) * sin(atan2(x, z) * 7.0 + r * 0.8)
	var ring := smoothstep(2.2, 0.3, absf(r - 4.7)) * 0.62 * smoothstep(0.15, 0.6, torn)
	return clampf(maxf(ring, smoothstep(2.2, 1.0, Vector2(x - BOY.x, z - BOY.y).length()) * 0.9) + 0.20 + 0.16 * sin(x * 1.3 + z * 0.8) * sin(z * 0.9 - x * 0.5), 0.0, 0.92)


func hot(x: float, z: float) -> float:
	return smoothstep(2.6, 7.6, Vector2(x, z).length())


func rise(x: float, z: float) -> float:
	var r := Vector2(x, z).length() - R - 0.9
	return maxf(0.0, r) * (0.30 if z < 4.0 else -0.35)


func inside(p: Vector3) -> Vector3:
	var l := ground.to_local(p)
	var v := Vector2(l.x, l.z)
	if v.length() > R:
		v = v.normalized() * R
	return ground.to_global(Vector3(v.x, l.y, v.y))


func _look() -> Vector3:
	var l := ground.to_local(hero.position)
	return at(clampf(l.x * 0.72, -4.6, 4.6), clampf(l.z * 0.62 - 1.2, -4.4, 3.4))


func _light() -> void:
	_sky()
	env.background_color = Color(0.030, 0.012, 0.010)
	env.ambient_light_color = Color(0.70, 0.64, 0.70)
	env.ambient_light_energy = 0.60
	env.fog_light_color = Color(0.090, 0.032, 0.020)
	env.fog_density = 0.006
	env.fog_height_density = 0.0
	env.volumetric_fog_enabled = true
	env.volumetric_fog_density = 0.008
	env.volumetric_fog_albedo = Color(1.0, 0.82, 0.70)
	env.tonemap_exposure = 1.08
	_suns.append(sun(Vector3(-3.0, 8.0, -4.0), Color(1.0, 0.66, 0.44), 1.7, true))
	_suns.append(sun(Vector3(5, 7, 7), Color(0.55, 0.64, 0.92), 0.85))
	sun(Vector3(3, 6, 8), Color(1.0, 0.93, 0.88), 0.95, false, 2)
	# the only light from above falls on him
	_shaft = SpotLight3D.new()
	_shaft.light_color = Color(1.0, 0.82, 0.58)
	_shaft.light_energy = 9.0
	_shaft.spot_range = 14.0
	_shaft.spot_angle = 13.0
	_shaft.spot_angle_attenuation = 0.7
	_shaft.light_volumetric_fog_energy = 2.4
	_shaft.shadow_enabled = false
	add_child(_shaft)
	_shaft.position = at(BOY.x, BOY.y, 11.0)
	_shaft.rotation_degrees.x = -90


func _walls() -> void:
	var brick := StandardMaterial3D.new()
	brick.albedo_texture = _tex("pave_c.jpg")
	brick.albedo_color = Color(0.62, 0.54, 0.52)
	brick.normal_enabled = true
	brick.normal_texture = _tex("pave_n.jpg")
	brick.roughness = 0.85
	brick.uv1_triplanar = true
	brick.uv1_scale = Vector3.ONE * 0.36
	# a wall that goes round from east over north to west; towards us it is broken down
	var sides := 40
	var tall := 7.4
	var st := SurfaceTool.new()
	var marks := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	marks.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in sides:
		var pts: Array = []
		for k in 2:
			var a := lerpf(-2.05, 2.05, (i + k) / float(sides))
			var edge := absf(a) / 2.05
			var h := tall * (1.0 - 0.80 * pow(edge, 4.0)) + 0.5 * sin(a * 9.0) * edge
			pts.append([Vector3(sin(a), 0, -cos(a)), h, a])
		for q: Array in [[0, 0.0, 1, 0.0, 1, 1.0], [0, 0.0, 1, 1.0, 0, 1.0]]:
			for c in 3:
				var p: Array = pts[q[c * 2]]
				var v: float = q[c * 2 + 1]
				var dir: Vector3 = p[0]
				st.set_normal(-dir)
				st.set_uv(Vector2(float(p[2]) * RING, 1.0 - v))
				st.set_uv(Vector2(float(p[2]) * 4.0, 1.0 - v))
				st.add_vertex(dir * RING + Vector3(0, -0.6 + v * (float(p[1]) + 0.6), 0))
				marks.set_normal(-dir)
				marks.set_uv(Vector2(float(p[2]) * RING / 7.2, 1.0 - v * float(p[1]) / 3.6))
				marks.add_vertex(dir * (RING - 0.03) + Vector3(0, v * float(p[1]), 0))
	st.generate_tangents()
	var wall := MeshInstance3D.new()
	wall.mesh = st.commit()
	brick.cull_mode = BaseMaterial3D.CULL_DISABLED
	wall.material_override = brick
	ground.add_child(wall)
	var s := ShaderMaterial.new()
	s.shader = load("res://fx/tally.gdshader")
	s.set_shader_parameter("marks", _tex("tally.png"))
	s.set_shader_parameter("noise", _tex("cloud.png"))
	_glows.append(s)
	var on := MeshInstance3D.new()
	on.mesh = marks.commit()
	on.material_override = s
	on.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ground.add_child(on)
	# iron hoops, and fire behind the lowest bricks
	for a: float in [-1.5, -0.75, 0.0, 0.75, 1.5]:
		_lamp(at(sin(a) * 9.4, -cos(a) * 9.4, 0.7), Color(1.0, 0.50, 0.18), 1.8, 5.5, false)
	for q: Array in [[-1.72, 2.2], [1.78, 2.0], [-2.25, 1.4], [2.3, 1.6]]:
		var a: float = q[0]
		prop("swords", Vector3(sin(a) * 9.6, 0.1, -cos(a) * 9.6), q[1], a * 80.0, Color(0.62, 0.58, 0.58), 0.0)
	for a: float in [-0.42, 0.42]:
		prop("anvil", Vector3(sin(a) * 9.1, 0, -cos(a) * 9.1), 1.15, rad_to_deg(-a) + 90.0, Color(1.0, 0.95, 0.95), 0.0)


func _opened(_layer: CanvasLayer) -> void:
	_kid = person("boysit", at(BOY.x, BOY.y), 0.86, 180.0)
	var p := person("dust", at(HIM.x, HIM.y), 1.80, 180.0)
	_char(p)
	spot("marks", at(6.6, -4.2), 1.5, "墙")
	fight.cleared.connect(func() -> void:
		peace = true
		fight.snd.music("calm", -20.0)
		soon("core_after", 2.0))


## He is the hero himself, burnt.
func _char(p: Person) -> void:
	for m: MeshInstance3D in p.find_children("*", "MeshInstance3D", true, false):
		var s := ShaderMaterial.new()
		s.shader = load("res://fx/foe.gdshader")
		for q: Array in [["noise", Fx.noise()], ["painted", 1.0], ["cloth", load("res://art/hero_c.png")], ["tint", Vector3(0.11, 0.095, 0.09)], ["split", 1.0], ["edge", Vector3(0.30, 0.10, 0.03)], ["grain", 0.1]]:
			s.set_shader_parameter(q[0], q[1])
		m.set_surface_override_material(0, s)


func _live(delta: float) -> void:
	if _dawn >= 0.0:
		_dawn += delta
		var k := smoothstep(0.0, 5.0, _dawn)
		env.background_color = Color(0.030, 0.012, 0.010).lerp(Color(0.52, 0.42, 0.31), k)
		env.fog_light_color = Color(0.090, 0.032, 0.020).lerp(Color(0.52, 0.42, 0.31), k)
		env.ambient_light_energy = lerpf(0.60, 0.72, k)
		_suns[0].light_color = Color(1.0, 0.66, 0.44).lerp(Color(1.0, 0.90, 0.74), k)
		_suns[0].light_energy = lerpf(1.7, 3.0, k)
		_glows[0].set_shader_parameter("lit", 1.0 - k)
		_floor.set_shader_parameter("ember", 1.0 - k)
		for l in embers:
			l.set_meta("e", 1.8 * (1.0 - k))
		var open := smoothstep(0.2, 1.8, _dawn)
		_door.scale = Vector3(0.1 + 0.9 * open, 0.05 + 0.95 * open, 1.0)
		_shaft.light_energy = lerpf(9.0, 3.0, k)
		_ghost(k)
		if _dawn > 3.2:                    # and he follows
			var on := at(0.0, -7.4) - hero.position
			on.y = 0.0
			hero.script_dir = on.normalized() * 0.55 if on.length() > 0.4 else Vector3.ZERO
		if _kid and Me.d.flags.has("c6_count"):
			var d := at(0.6, -8.0) - _kid.global_position
			if _dawn > 0.8 and d.length() > 0.1:
				_kid.global_position += d.normalized() * minf(d.length(), 2.2 * delta)
				_kid.home = atan2(d.x, d.z)
		return
	_tick -= delta
	if trip or ordeal or _tick > 0.0 or talk.busy() or not fight.foes.is_empty() or fight.state != "roam" or _kid == null or Me.d.flags.has("ch6_done"):
		return
	_tick = 1.5
	fight.hud.word(at(BOY.x, BOY.y, 1.5), Hud.count(_said))
	_said += 1


## The gap in the north wall through which the morning comes.
func _way() -> void:
	var q := QuadMesh.new()
	q.size = Vector2(2.2, 3.2)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(2.2, 1.9, 1.35)
	q.material = m
	_door = MeshInstance3D.new()
	_door.mesh = q
	_door.position = Vector3(0, 1.5, -RING + 0.12)
	_door.scale = Vector3(0.1, 0.05, 1.0)
	_door.visible = false
	_door.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ground.add_child(_door)


## What is left of him goes home inside the one who can walk.
func _ghost(k: float) -> void:
	for f in get_children():
		if f is Dust and f.visible:
			f.mat.set_shader_parameter("split", 1.0 - 0.8 * k)
			if _dawn > 2.0:
				for i in 5:
					fight.later(0.16 * i, func() -> void: Fx.burst(self, f.position.lerp(hero.position, 0.22 * i) + Vector3(0, 1.0, 0), Color(2.6, 1.1, 0.35), 26, 1.4, 1.3, 0.05, Vector3.UP, 180, 0.4))
				f.visible = false


func _begin() -> void:
	Me.use("tale")
	Me.d.place = "core"
	Me.write()
	fight.state = "roam"
	fight.snd.music("calm", -20.0)
	fight.hud.title(place)
	soon("core", 2.2)


func _told(to: String) -> void:
	match to:
		"@fight_core":
			for p in people:
				if p.who == "dust":
					p.visible = false
					solids = solids.filter(func(s: Vector3) -> bool: return Vector2(s.x - p.global_position.x, s.y - p.global_position.z).length() > 0.1)
			peace = false
			fight.ambush(["dust"], [at(HIM.x, HIM.y)])
			fight.hud.say("尘：“你会的，我都会。”")
		"@end":
			_close()
		_:
			super(to)


func _close() -> void:
	_dawn = 0.0
	_door.visible = true
	fight.state = "roam"
	var count: bool = Me.d.flags.has("c6_count")
	fight.snd.play("bell", -2.0, 0.8)
	if _kid:
		if count:
			var from := _kid.global_position
			people.erase(_kid)
			_kid.queue_free()
			_kid = Person.make(self, "boy", from, 1.26, 180.0)
		else:
			_kid.visible = false
	Me.write()
	await get_tree().create_timer(8.0).timeout
	var tail := "那天早上，沈家剑阁的人听见有人在院子里跑。左脚比右脚重。出来一看，只有你一个人，满身是灰，在笑。" if count else "柳三娘说，那天早上你一个人喝了两碗汤。有一点咸。"
	fight.hud.close_chapter("第六章　数到一千　完", tail, "hold")


func _retry() -> void:
	go("core", {"tale": true})
