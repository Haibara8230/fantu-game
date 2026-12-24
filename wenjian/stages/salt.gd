extends Stage
## 无影原: a white land under a finger of water, no wall, no hill, and three hundred people with their backs turned.
## Nobody here has a shadow but the hero, and whoever stood up out of a shadow. (天门, heaven.gd, is the far end of it.)

const W := 9.2
const N := -4.6
const S := 5.0
const CROWD := 4

var _salt: ShaderMaterial
var _steps: Array = []                   # rings on the water: Vector4(x, z, age, strength)
var _tread := 0.0
var _rows: Array[MultiMesh] = []
var _stand: Array[Array] = []            # for each mesh the places of its people, in world space


func _build() -> void:
	peace = true
	place = "无影原"
	cam_dist = 20.0
	gleam = 0.35
	ground.rotation_degrees.y = 4
	_light()
	_land()
	_place()
	for m: GeometryInstance3D in ground.find_children("*", "GeometryInstance3D", true, false):
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF        # not even the trees have one


func _place() -> void:
	prop("whitetree", Vector3(-10.6, 0, -1.6), 5.4, 30.0, Color(0.95, 0.95, 0.96), 0.5)
	prop("whitetree", Vector3(12.4, 0, 2.6), 4.4, 160.0, Color(0.95, 0.95, 0.96), 0.5)
	hero.position = at(-1.0, 4.0)
	if trip:
		return
	var at_: Array[Transform3D] = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	for r in 15:
		for c in 20:
			var x := (c - 9.5) * 1.62 + rng.randf_range(-0.10, 0.10)
			at_.append(Transform3D(Basis(Vector3.UP, PI + rng.randf_range(-0.06, 0.06)), Vector3(x, 0, -5.8 - r * 1.75 + rng.randf_range(-0.1, 0.1))))
	crowd(at_)


func at(x: float, z: float, y := 0.0) -> Vector3:
	return ground.to_global(Vector3(x, y, z))


func inside(p: Vector3) -> Vector3:
	var l := ground.to_local(p)
	l.x = clampf(l.x, -W, W)
	l.z = clampf(l.z, N, S)
	return ground.to_global(l)


func _look() -> Vector3:
	var l := ground.to_local(hero.position)
	return at(clampf(l.x * 0.84, -6.4, 6.4), l.z * 0.62 - 1.6)


## The light comes from where they are all looking, low; so the one shadow points back the way he came.
func _light() -> void:
	_sky()
	env.background_color = Color(0.80, 0.76, 0.74)
	env.ambient_light_color = Color(0.68, 0.75, 0.86)
	env.ambient_light_energy = 0.70
	env.fog_light_color = Color(0.80, 0.76, 0.74)
	env.fog_density = 0.0075
	env.fog_height_density = 0.0
	env.volumetric_fog_enabled = false
	env.tonemap_exposure = 0.88
	env.adjustment_contrast = 1.14
	env.adjustment_saturation = 1.12
	sun(Vector3(-4.6, 4.6, -6.0), Color(1.0, 0.88, 0.72), 1.9, true)
	sun(Vector3(5, 7, 8), Color(0.72, 0.82, 1.0), 0.42)
	sun(Vector3(3, 6, 8), Color(1.0, 0.97, 0.94), 0.85, false, 2)


func _land() -> void:
	var pm := PlaneMesh.new()
	pm.size = Vector2(220, 220)
	_salt = ShaderMaterial.new()
	_salt.shader = load("res://fx/salt.gdshader")
	_salt.set_shader_parameter("noise", _tex("cloud.png"))
	var m := MeshInstance3D.new()
	m.mesh = pm
	m.material_override = _salt
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.layers = Mirror.WATER
	ground.add_child(m)
	Mirror.under(self, _salt)
	for i in 6:
		_steps.append(Vector4(0, 0, 9, 0))


## People by the hundred, in four likenesses. The places are in ground space.
func crowd(where: Array[Transform3D]) -> void:
	var mine: Array = [[], [], [], []]
	for i in where.size():
		(mine[[0, 3, 1, 3, 2, 3, 0, 3][(i * 5 + i / 7) % 8]] as Array).append(where[i])
	for band in 5:
		_band(mine, band)


## Three rows at a time: the far ones get by with fewer corners.
func _band(all: Array, band: int) -> void:
	for k in CROWD:
		var path := "res://art/people/crowd%d.glb" % (k + 1)
		if not ResourceLoader.exists(path):
			continue
		var src := (load(path) as PackedScene).instantiate()
		var from := src.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
		var box := from.mesh.get_aabb()
		var tall: float = [1.48, 1.72, 1.36, 1.76][k]
		var z := tall / box.size.y
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.mesh = from.mesh
		var mine: Array = (all[k] as Array).filter(func(o: Transform3D) -> bool: return clampi(int((-o.origin.z - 5.0) / 5.25), 0, 4) == band)
		if mine.is_empty():
			src.free()
			continue
		mm.instance_count = mine.size()
		var fit := Transform3D(Basis().scaled(Vector3.ONE * z), -Vector3(box.get_center().x, box.position.y, box.get_center().z) * z)
		var at_: Array = []
		for i in mm.instance_count:
			var o: Transform3D = mine[i]
			var size := 0.95 + 0.10 * fposmod(sin(i * 12.9 + k) * 43758.5, 1.0)
			at_.append(o * Transform3D(Basis().scaled(Vector3.ONE * size), Vector3.ZERO) * fit)
			mm.set_instance_transform(i, at_[i])
			mm.set_instance_custom_data(i, Color(fposmod(i * 0.618, 1.0), 0.0, fposmod(i * 0.377, 1.0), 0))
		var s := ShaderMaterial.new()
		s.shader = load("res://fx/crowd.gdshader")
		s.set_shader_parameter("cloth", (from.get_active_material(0) as StandardMaterial3D).albedo_texture)
		s.set_shader_parameter("noise", Fx.noise())
		s.set_shader_parameter("low", box.position.y)
		s.set_shader_parameter("tall", box.size.y)
		var n := MultiMeshInstance3D.new()
		n.multimesh = mm
		n.material_override = s
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.extra_cull_margin = 1.5
		ground.add_child(n)
		_rows.append(mm)
		_stand.append(at_)
		src.free()


func _nightly(k: float) -> void:
	_salt.set_shader_parameter("night", k)


func _live(delta: float) -> void:
	_tread -= delta
	var v := hero.position - (get_meta("was", hero.position) as Vector3)
	set_meta("was", hero.position)
	if _tread <= 0.0 and v.length() > delta * 0.8:
		_tread = 0.27
		_steps.pop_back()
		_steps.push_front(Vector4(hero.position.x, hero.position.z, 0.0, 1.0))
	for i in _steps.size():
		_steps[i].z += delta
	_salt.set_shader_parameter("steps", _steps)
	_salt.set_shader_parameter("lit", patch)


# ---------------------------------------------------------------- the story

func _opened(_layer: CanvasLayer) -> void:
	person("xing", at(-4.6, -2.6), 1.50, 180.0)
	person("cook", at(4.8, -2.8), 1.74, 180.0)
	person("shoe", at(1.2, 0.4), 1.36, 180.0)
	for p in people:
		p.shadeless()
	spot("rows", at(-0.8, N), 1.3)
	spot("path", at(7.6, N + 0.2), 1.6, "往前")
	fight.cleared.connect(func() -> void:
		peace = true
		fight.snd.music("calm", -16.0)
		soon("salt_after", 1.6))


func _begin() -> void:
	Me.use("tale")
	Me.d.place = "salt"
	Me.write()
	fight.state = "roam"
	fight.snd.music("calm", -20.0)
	fight.hud.title(place)
	if not Me.d.flags.has("c5_there"):
		soon("salt", 2.4)


func _told(to: String) -> void:
	if to != "@fight_salt":
		super(to)
		return
	peace = false
	fight.stage({"hp": 1.0, "atk": 1.0, "extra": 0, "story": true, "road": true, "waves": [
		["黑的东西，从水底下浮上来了。", ["gloom", "gloom", "gloom"]],
		["它们不认得人，只认得影子。", ["gloom", "gloom", "caller"]],
		["最后一片。", ["gloom", "gloom", "gloom", "gloom"]]]})


func _retry() -> void:
	go("salt", {"tale": true})
