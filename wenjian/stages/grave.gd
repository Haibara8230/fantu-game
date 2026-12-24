extends Snow
## 剑冢: the inside of the furnace, much larger than it should be. Ash, a red sky, and every sword that ever broke.
## Far off a child is counting.

const W := 9.6
const N := -5.4
const S := 4.8
const HOLE := Vector2(0.4, -5.6)

var _said := 503
var _tick := 0.0
var _lit: OmniLight3D


func _build() -> void:
	peace = true
	faded = ["bigsword"]
	place = "炉膛"
	cam_dist = 20.5
	gleam = 0.7
	ground.rotation_degrees.y = -5
	_light()
	var m := lay(84, 66, Vector2(0, -9.0), "pave", 0.45)
	m.set_shader_parameter("damp", 0.0)
	m.set_shader_parameter("moss", 0.0)
	m.set_shader_parameter("dirt", 0.7)
	for q: Array in [["snow", Color(0.245, 0.250, 0.265)], ["wet", Vector3(0.42, 0.39, 0.38)], ["ember", 0.8], ["combed", 0.7]]:
		m.set_shader_parameter(q[0], q[1])
	_swords()
	_things()
	shards(Vector2(W + 3.0, 5.6), 1000, 21, func(x: float, z: float) -> float: return 0.0 if Vector2(x - HOLE.x, z - HOLE.y).length() < 1.4 else 0.35 + 0.65 * smoothstep(1.0, 3.5, absf(z - 0.6)))
	mist(Vector3(0, 0, -5.0), Vector3(60, 1.0, 30), Color(0.62, 0.62, 0.70), 0.13)
	prints()
	falling(520, Vector3(0.25, 0, -0.15), Color(0.42, 0.38, 0.37), 0.8)
	motes(Vector3(0, 0.6, -1.0), Color(1.0, 0.40, 0.08), 150, 5.5, 0.035, Vector2(0.4, 1.5), 0.0, 0.0, Vector3(16.0, 0.6, 9.0))
	hero.position = at(-6.6, 3.4)


func at(x: float, z: float, y := 0.0) -> Vector3:
	return ground.to_global(Vector3(x, y, z))


func swept(x: float, z: float) -> float:
	# where people walked once there is something hard under the ash
	return clampf(0.50 * smoothstep(1.6, 0.2, absf(z - 0.9 - 1.3 * sin(x * 0.32))) + 0.10 * sin(x * 0.9 + z), 0.0, 0.6)


func hot(x: float, z: float) -> float:
	return clampf(0.10 + smoothstep(5.0, 11.0, Vector2(x * 0.7, z + 0.6).length()) * 0.8, 0.0, 1.0)


func rise(x: float, z: float) -> float:
	var out := maxf(absf(x) - W - 0.8, maxf(N - 0.9 - z, (z - S - 0.6) * 0.5))
	if out <= 0.0:
		return 0.0
	if z > S:
		return -smoothstep(0.0, 7.0, out) * 1.6
	var dune := 0.9 * sin(x * 0.23 + z * 0.11) + 0.6 * sin(z * 0.31 - x * 0.13 + 1.0)
	return smoothstep(0.0, 7.0, out) * (0.8 + dune) + 0.10 * out * smoothstep(8.0, 30.0, out)


func inside(p: Vector3) -> Vector3:
	var l := ground.to_local(p)
	l.x = clampf(l.x, -W, W)
	l.z = clampf(l.z, N + 0.6, S)
	return ground.to_global(l)


func _look() -> Vector3:
	var l := ground.to_local(hero.position)
	return at(clampf(l.x * 0.84, -6.4, 6.4), l.z * 0.62 - 1.6)


func _light() -> void:
	_sky()
	env.background_color = Color(0.300, 0.110, 0.062)
	env.ambient_light_color = Color(0.72, 0.66, 0.72)
	env.ambient_light_energy = 0.62
	env.fog_light_color = Color(0.300, 0.110, 0.062)
	env.fog_density = 0.0095
	env.fog_height_density = 0.0
	env.volumetric_fog_density = 0.0
	env.volumetric_fog_albedo = Color(1.0, 0.70, 0.55)
	env.tonemap_exposure = 1.05
	sun(Vector3(-5.0, 5.0, -5.0), Color(1.0, 0.68, 0.46), 2.3, true)
	sun(Vector3(5, 7, 7), Color(0.60, 0.68, 0.92), 0.9)
	sun(Vector3(3, 6, 8), Color(1.0, 0.92, 0.86), 0.90, false, 2)


## Hundreds of blades, thick in the distance, thin where one walks.
func _swords() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 37
	for k in 2:
		var ps := load("res://art/props/sword%d.glb" % (k + 1)) as PackedScene
		var root := ps.instantiate()
		var from := root.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
		var box := from.mesh.get_aabb()
		var mat := (from.get_active_material(0) as StandardMaterial3D).duplicate() as StandardMaterial3D
		mat.albedo_color = Color(1.0, 0.95, 0.93)
		mat.metallic = 0.35
		mat.roughness = 0.42
		mat.metallic_texture = null
		mat.roughness_texture = null
		var at_: Array[Transform3D] = []
		for i in 620:
			var x := rng.randf_range(-36.0, 36.0)
			var z := -4.0 - 34.0 * pow(rng.randf(), 1.3) if i % 5 else rng.randf_range(-6.0, S + 1.0)
			if absf(x) < W + 0.6 and z > N - 0.6:
				if rng.randf() < 0.55:
					continue
				if absf(z - 0.6) < 3.6 and absf(x) < W - 1.0:
					continue
			if Vector2(x - HOLE.x, z - HOLE.y).length() < 4.6:
				continue
			var tall := rng.randf_range(1.2, 2.1) * (1.0 if z > -14.0 else 1.5)
			var s := tall / box.size.y
			var b := Basis.from_euler(Vector3(rng.randfn(0, 0.22), rng.randf() * TAU, rng.randfn(0, 0.22))).scaled(Vector3.ONE * s)
			at_.append(Transform3D(b, Vector3(x, rise(x, z) - tall * rng.randf_range(0.05, 0.24), z)) * Transform3D(Basis(), -Vector3(box.get_center().x, box.position.y, box.get_center().z)))
		scatter(from.mesh, mat, at_)
		root.free()


func _things() -> void:
	var w := Color(0.95, 0.90, 0.88)
	for q: Array in [[-10.4, -6.6, 6.4, 20.0], [11.2, -7.6, 8.6, 200.0], [-19.0, -17.0, 13.0, 60.0], [20.0, -21.0, 16.0, 130.0], [-7.0, -26.0, 14.0, 250.0], [6.6, -15.0, 7.0, 300.0]]:
		prop("bigsword", Vector3(q[0], rise(q[0], q[1]) - 0.3, q[1]), q[2], q[3], w, q[2] * 0.14)
		_lamp(at(q[0], q[1] + 1.2, rise(q[0], q[1]) + 0.8), Color(1.0, 0.34, 0.09), 2.4, float(q[2]) * 0.7, false)
	for q: Array in [[-5.4, -4.9, 1.9, 0.0], [6.2, -4.7, 2.2, 90.0], [9.4, 1.6, 1.5, 30.0], [-9.6, 1.0, 1.6, 200.0], [13.6, -3.4, 2.6, 140.0], [-14.2, -4.0, 2.8, 70.0]]:
		prop("swords", Vector3(q[0], rise(q[0], q[1]) - 0.08, q[1]), q[2], q[3], w, q[2] * 0.36)
	prop("anvil", Vector3(-2.9, -0.10, -4.6), 1.5, 24.0, Color(0.8, 0.76, 0.76), 0.95)
	_ring()
	_lit = _lamp(at(HOLE.x, HOLE.y - 3.4, 3.4), Color(1.0, 0.58, 0.24), 5.0, 9.0, false)
	# what he left lying here: a wooden sword, a bowl, a board without a name
	var old := StandardMaterial3D.new()
	old.albedo_texture = _tex("plank_c.jpg")
	old.albedo_color = Color(0.95, 0.80, 0.62)
	old.roughness = 0.9
	block(Vector3(0.07, 0.05, 0.62), Vector3(-6.0, 0.05, 1.2), old, null, 0.015).rotation_degrees = Vector3(6, 40, 0)
	block(Vector3(0.07, 0.05, 0.40), Vector3(-5.5, 0.04, 1.5), old, null, 0.015).rotation_degrees = Vector3(0, 95, 4)
	block(Vector3(0.22, 0.05, 0.05), Vector3(-6.17, 0.07, 1.0), old, null, 0.012).rotation_degrees = Vector3(6, 40, 0)
	var bowl := SphereMesh.new()
	bowl.radius = 0.17
	bowl.height = 0.17
	bowl.is_hemisphere = true
	var glaze := StandardMaterial3D.new()
	glaze.albedo_color = Color(0.72, 0.76, 0.80)
	glaze.roughness = 0.25
	glaze.cull_mode = BaseMaterial3D.CULL_DISABLED
	bowl.material = glaze
	var bi := MeshInstance3D.new()
	bi.mesh = bowl
	bi.position = Vector3(6.4, 0.15, 1.4)
	bi.rotation_degrees.z = 171
	ground.add_child(bi)
	block(Vector3(0.22, 0.62, 0.05), Vector3(1.6, 0.26, 2.3), old, null, 0.015).rotation_degrees = Vector3(-10, 18, 7)
	for q: Array in [[-5.9, 1.3], [6.4, 1.4], [1.6, 2.3]]:
		_lamp(at(q[0], q[1], 0.9), Color(0.62, 0.80, 1.0), 0.9, 2.4, false)


## The ring of bricks in which he sits, seen from outside: round, broken along the top, with a hole for a child.
func _ring() -> void:
	const FAR := 4.6
	var brick := ShaderMaterial.new()
	brick.shader = load("res://fx/kiln.gdshader")
	brick.set_shader_parameter("noise", _tex("cloud.png"))
	brick.set_shader_parameter("grit", _tex("stone_c.jpg"))
	brick.set_shader_parameter("grit_n", _tex("stone_n.jpg"))
	var mid := Vector3(HOLE.x, 0, HOLE.y - FAR + 0.3)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sides := 72
	var rng := RandomNumberGenerator.new()
	rng.seed = 6
	var tops: Array[float] = []
	for i in sides + 1:
		tops.append(3.3 + 0.35 * sin(i * 0.41) + 0.25 * sin(i * 1.13) + rng.randf_range(-0.16, 0.16))
	tops[sides] = tops[0]
	for i in sides:
		var a := TAU * i / sides
		var b := TAU * (i + 1) / sides
		var gap := minf(absf(wrapf((a + b) * 0.5, -PI, PI)), 9.0) < 0.085
		var low := 0.92 if gap else -0.5
		for face: Array in [[FAR, FAR, low, 0.0, 1.0], [FAR, FAR - 0.7, 0.0, 1.0, 1.0], [FAR - 0.7, FAR - 0.7, low, 0.0, -1.0]]:
			var flat: bool = face[0] != face[1]
			var p := [
				Vector3(sin(a) * face[0], tops[i] if flat else low, cos(a) * face[0]), Vector3(sin(b) * face[0], tops[i + 1] if flat else low, cos(b) * face[0]),
				Vector3(sin(b) * face[1], tops[i + 1], cos(b) * face[1]), Vector3(sin(a) * face[1], tops[i], cos(a) * face[1])]
			for c: int in [0, 1, 2, 0, 2, 3]:
				var v: Vector3 = p[c]
				var on := a if c in [0, 3] else b
				st.set_normal(Vector3.UP if flat else Vector3(sin(on), 0, cos(on)) * float(face[4]))
				st.set_color(Color.WHITE if float(face[4]) > 0.0 else Color.BLACK)
				st.set_uv(Vector2((on if i < sides / 2 else on - TAU) * FAR, v.y + (FAR - Vector2(v.x, v.z).length() if flat else 0.0)))
				st.add_vertex(v)
	st.generate_tangents()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = brick
	mi.position = mid
	ground.add_child(mi)
	# lintel over the hole, light and dark behind it
	block(Vector3(1.15, 0.20, 0.5), Vector3(HOLE.x, 1.0, HOLE.y + 0.12), stone(Color(0.50, 0.42, 0.40), 0.7), null, 0.05)
	for s: float in [-1.0, 1.0]:
		block(Vector3(0.18, 1.0, 0.44), Vector3(HOLE.x + s * 0.48, 0.45, HOLE.y + 0.12), stone(Color(0.46, 0.39, 0.37), 0.7), null, 0.05)
	var in_ := ShaderMaterial.new()
	in_.shader = load("res://fx/hearth.gdshader")
	in_.set_shader_parameter("noise", _tex("cloud.png"))
	var fire := MeshInstance3D.new()
	var pane := QuadMesh.new()
	pane.size = Vector2(0.86, 1.0)
	fire.mesh = pane
	fire.material_override = in_
	fire.position = Vector3(HOLE.x, 0.44, HOLE.y - 0.35)
	ground.add_child(fire)
	# the light it throws on the ash, sparks over the broken rim, and blades that were driven into the bricks
	var spill := _lamp(at(HOLE.x, HOLE.y + 2.2, 0.5), Color(1.0, 0.45, 0.14), 2.6, 4.4, false)
	spill.name = "spill"
	motes(mid + Vector3(0, 3.0, 0), Color(1.0, 0.46, 0.10), 110, 3.4, 0.05, Vector2(0.9, 2.6), 0.0, 0.0, Vector3(3.6, 0.4, 3.6))
	for q: Array in [[0.62, 1.9, 1.7, -0.5], [-0.55, 1.2, 1.5, 0.3], [-1.05, 2.3, 1.9, -0.35], [1.12, 1.3, 1.6, 0.5], [0.33, 2.7, 1.4, 0.15], [-0.30, 2.35, 1.3, 0.6]]:
		var n := Vector3(sin(q[0]), 0, cos(q[0]))
		var s := prop("sword1", mid + n * (FAR + float(q[2]) * 0.72) + Vector3(0, float(q[1]) + float(q[3]) * 0.8, 0), q[2], 0.0, Color(0.95, 0.88, 0.85))
		if s:
			# the hilt stands away from the wall
			var y := (n + Vector3(0, q[3], 0)).normalized()
			var x := y.cross(Vector3.UP).normalized()
			s.basis = Basis(x, y, x.cross(y))
			s.position = mid + n * (FAR - 0.22) + Vector3(0, q[1], 0)
	_lamp(at(HOLE.x, HOLE.y + 0.9, 0.6), Color(1.0, 0.56, 0.22), 2.2, 3.4, false)
	for i in 46:
		var a := rng.randf_range(-1.5, 1.5)
		var r := FAR + 0.15 + absf(rng.randfn(0.0, 0.75))
		if absf(a) > 0.2:
			block(Vector3(0.42, 0.20, 0.26) * rng.randf_range(0.7, 1.3), mid + Vector3(sin(a) * r, 0.06, cos(a) * r), stone(Color(0.46, 0.39, 0.37), 0.7), null, 0.04).rotation_degrees = Vector3(rng.randf_range(-20, 20), rng.randf() * 360.0, rng.randf_range(-20, 20))


func _opened(_layer: CanvasLayer) -> void:
	spot("y1", at(-5.9, 1.4), 1.25)
	spot("y2", at(6.4, 1.6), 1.25)
	spot("y3", at(1.6, 2.5), 1.25)
	spot("deep", at(HOLE.x, N + 0.9), 1.5, "往前")
	fight.cleared.connect(func() -> void:
		peace = true
		fight.snd.music("calm", -18.0)
		soon("grave_after", 1.6))


func _live(delta: float) -> void:
	_tick -= delta
	if trip or ordeal or _tick > 0.0 or talk.busy() or not fight.foes.is_empty() or fight.state != "roam":
		return
	_tick = 2.1
	_lit.light_energy *= 1.1
	fight.hud.word(at(HOLE.x, HOLE.y - 0.6, 2.4), Hud.count(_said))
	_said = _said + 1 if _said < 999 else 1


func _begin() -> void:
	Me.use("tale")
	Me.d.place = "grave"
	Me.write()
	fight.state = "roam"
	fight.snd.music("calm", -18.0)
	fight.hud.title(place)
	if not Me.d.flags.has("c6_there"):
		soon("grave", 2.4)


func _told(to: String) -> void:
	if to != "@fight_grave":
		super(to)
		return
	peace = false
	fight.stage({"hp": 1.0, "atk": 1.0, "extra": 0, "story": true, "road": true, "fit": {"gloom": [1.5, 1.25], "cinder": [2.6, 2.1], "golem": [3.6, 3.3], "wraith": [8.0, 5.0], "yong": [11.0, 6.0]}, "waves": [
		["守冢的兵先醒了。土里站起来一个，又一个。", [], {"say": "", "kinds": ["yong"], "many": 34, "most": 15, "lords": []}],
		["十岁的你，十三岁的你，十七岁的你。", ["gloom", "gloom", "wraith"]],
		["每一个都说：别去，回去。", ["cinder", "cinder", "gloom", "wraith"]],
		["最后一个，是昨天夜里的你。", ["golem", "gloom", "gloom"]]]})


func _retry() -> void:
	go("grave", {"tale": true})
