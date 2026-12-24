extends Node3D
## 问剑台, built from separate solid pieces under one set of lights.
## Everything here is placed in metres; the terrace is a square turned 45 degrees to the camera.

const HALF := 5.5
const CAM_PITCH := 31.0
const CAM_FOV := 24.0
const CAM_DIST := 17.5

var terrace: Node3D
var hero: Hero
var cam: Camera3D
var focus := Vector3.ZERO
var solids: Array[Vector3] = []   # x, z, radius in world space
var embers: Array[OmniLight3D] = []
var ring_light: OmniLight3D
var fight: Fight
var menu: Menu
var jolt := 0.0             # camera shake, metres
var surge := 0.0            # how strongly the formation answers a great move
var _glow_mat: ShaderMaterial
var shot := ""
var _t := 0.0


func _ready() -> void:
	terrace = Node3D.new()
	terrace.rotation_degrees.y = 45
	add_child(terrace)
	_sky_and_lights()
	_floor()
	_walls_and_stairs()
	_props()
	_plants()
	_clouds()
	_air()
	fight = Fight.new()
	fight.world = self
	fight.snd = Snd.new()
	fight.hud = Hud.new()
	fight.hud.fight = fight
	var layer := CanvasLayer.new()
	layer.add_child(fight.hud)
	hero = Hero.new()
	hero.world = self
	hero.fight = fight
	fight.hero = hero
	fight.add_child(fight.snd)
	add_child(fight)
	menu = Menu.new()
	menu.world = self
	menu.chosen.connect(_chose)
	layer.add_child(menu)
	add_child(layer)
	hero.position = Vector3(-3.4, 0, 1.6)
	add_child(hero)
	cam = Camera3D.new()
	cam.fov = CAM_FOV
	cam.near = 2.0
	cam.far = 160.0
	add_child(cam)
	cam.make_current()
	focus = hero.position
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		var c: Node = load("res://capture.gd").new()
		c.set("world", self)
		c.set("args", args)
		add_child(c)
	elif Me.next.has("trial"):
		enter(Me.next.trial)
	else:
		menu.open("title")
		fight.snd.music("calm", -12.0)
	_move_camera(1.0)


func _process(delta: float) -> void:
	_t += delta
	for i in embers.size():
		var l := embers[i]
		l.light_energy = float(l.get_meta("e")) * (0.86 + 0.09 * sin(_t * 9.0 + i * 2.1) + 0.07 * sin(_t * 17.0 + i))
	surge = move_toward(surge, 0.0, delta * 0.8)
	jolt = move_toward(jolt, 0.0, delta * 0.45)
	ring_light.light_energy = 1.15 + 0.25 * sin(_t * 1.3) + 3.0 * surge
	_glow_mat.set_shader_parameter("power", 1.0 + 2.2 * surge)
	_move_camera(1.0 - exp(-delta * 4.0))


func _move_camera(k: float) -> void:
	if cam.has_meta("fixed"):
		return
	if menu.page == "title" or menu.page == "settings" and fight.state == "still":
		aim(Vector3(-2.6 + 0.5 * sin(_t * 0.11), 1.2, -0.4), 27.0 + 0.8 * sin(_t * 0.07))
		focus = Vector3(0, 0, -4)
		return
	focus = focus.lerp(hero.position * Vector3(0.88, 0, 0.88), k)
	aim(focus + Vector3(0, 0.7, 0), CAM_DIST)
	if jolt > 0.0:
		cam.position += cam.global_basis * Vector3(sin(_t * 71.0), sin(_t * 93.0 + 1.0), 0) * jolt


func aim(at: Vector3, dist: float) -> void:
	var p := deg_to_rad(CAM_PITCH)
	cam.position = at + Vector3(0, sin(p), cos(p)) * dist
	cam.look_at(at, Vector3.UP)


# ---------------------------------------------------------------- light

func _sky_and_lights() -> void:
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.040, 0.055, 0.078)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.50, 0.56, 0.64)
	e.ambient_light_energy = 0.30
	e.tonemap_mode = Environment.TONE_MAPPER_ACES
	e.tonemap_exposure = 1.0
	e.tonemap_white = 6.0
	e.ssao_enabled = true
	e.ssao_radius = 0.7
	e.ssao_intensity = 2.6
	e.ssao_power = 1.6
	e.ssil_enabled = true
	e.ssil_radius = 3.0
	e.ssil_intensity = 0.9
	e.glow_enabled = true
	e.glow_intensity = 0.55
	e.glow_strength = 1.0
	e.glow_bloom = 0.04
	e.glow_hdr_threshold = 1.0
	e.set_glow_level(1, 0.6)
	e.set_glow_level(2, 0.8)
	e.set_glow_level(4, 0.7)
	e.fog_enabled = true
	e.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	e.fog_light_color = Color(0.055, 0.080, 0.120)
	e.fog_density = 0.0006
	e.fog_height = -2.4
	e.fog_height_density = 0.10
	e.volumetric_fog_enabled = true
	e.volumetric_fog_density = 0.0045
	e.volumetric_fog_albedo = Color(0.72, 0.82, 0.95)
	e.volumetric_fog_length = 48.0
	e.volumetric_fog_anisotropy = 0.35
	e.volumetric_fog_ambient_inject = 0.0
	e.adjustment_enabled = true
	e.adjustment_contrast = 1.10
	e.adjustment_saturation = 1.0
	var we := WorldEnvironment.new()
	we.environment = e
	add_child(we)
	var moon := DirectionalLight3D.new()
	moon.light_color = Color(0.93, 0.96, 1.0)
	moon.light_energy = 2.6
	moon.light_angular_distance = 0.7
	moon.shadow_enabled = true
	moon.shadow_blur = 1.1
	moon.shadow_bias = 0.045
	moon.shadow_normal_bias = 1.7
	moon.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	moon.directional_shadow_max_distance = 40.0
	moon.light_volumetric_fog_energy = 0.7
	add_child(moon)
	moon.look_at_from_position(Vector3(-9.5, 9.5, -2.6), Vector3.ZERO, Vector3.UP)
	# a faint answer from the camera's side, so faces are never lost
	var fill := DirectionalLight3D.new()
	fill.light_color = Color(0.66, 0.78, 1.0)
	fill.light_energy = 0.60
	fill.light_specular = 0.2
	add_child(fill)
	fill.look_at_from_position(Vector3(5, 7, 9), Vector3.ZERO, Vector3.UP)
	# a soft light only the people feel, so that they stand out from the stone
	var lead := DirectionalLight3D.new()
	lead.light_color = Color(0.95, 0.96, 1.0)
	lead.light_energy = 0.75
	lead.light_specular = 0.15
	lead.light_cull_mask = 2
	lead.light_volumetric_fog_energy = 0.0
	add_child(lead)
	lead.look_at_from_position(Vector3(-5, 6, 8), Vector3.ZERO, Vector3.UP)
	ring_light = OmniLight3D.new()
	ring_light.light_color = Color(0.22, 0.80, 1.0)
	ring_light.omni_range = 5.2
	ring_light.omni_attenuation = 1.3
	ring_light.position = Vector3(0, 0.32, 0)
	ring_light.light_specular = 0.4
	add_child(ring_light)


func _lamp(at: Vector3, colour: Color, energy: float, reach: float, shadow := true) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = colour
	l.light_energy = energy
	l.omni_range = reach
	l.omni_attenuation = 1.4
	l.shadow_enabled = shadow
	l.shadow_blur = 1.5
	l.light_volumetric_fog_energy = 1.2
	l.set_meta("e", energy)
	add_child(l)
	l.global_position = at
	embers.append(l)
	return l


# ---------------------------------------------------------------- stone

func _tex(n: String) -> Texture2D:
	return load("res://art/" + n) as Texture2D


var _rock_mat: StandardMaterial3D

func stone(tint := Color(1, 1, 1), size := 0.42) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = _tex("stone_c.jpg")
	m.albedo_color = tint
	m.normal_enabled = true
	m.normal_texture = _tex("stone_n.jpg")
	m.normal_scale = 1.1
	m.roughness = 0.86
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE * size
	return m


func block(size: Vector3, at: Vector3, mat: Material, parent: Node3D = null, bevel := 0.025) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = _bevelled(size, bevel)
	mi.material_override = mat
	mi.position = at
	(parent if parent else terrace).add_child(mi)
	return mi


## A box whose edges are cut, so that the moon has something to catch.
func _bevelled(s: Vector3, b: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var h := s * 0.5
	b = minf(b, minf(h.x, minf(h.y, h.z)) * 0.6)
	var i := h - Vector3.ONE * b
	var quad := func(a: Vector3, c: Vector3, d: Vector3, e: Vector3) -> void:
		var n := (c - a).cross(d - a).normalized()
		var mid := (a + c + d + e) / 4.0
		var pts := [a, c, d, a, d, e]
		if n.dot(mid) > 0.0:
			pts = [a, d, c, a, e, d]
		else:
			n = -n
		for p: Vector3 in pts:
			st.set_normal(n)
			st.add_vertex(p)
	for ax in 3:
		var u := (ax + 1) % 3
		var v := (ax + 2) % 3
		for sg: float in [-1.0, 1.0]:
			var q: Array[Vector3] = []
			for uv: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				var p := Vector3.ZERO
				p[ax] = sg * h[ax]
				p[u] = uv.x * i[u]
				p[v] = uv.y * i[v]
				q.append(p)
			quad.call(q[0], q[1], q[2], q[3])
			for sv: float in [-1.0, 1.0]:
				var e: Array[Vector3] = []
				for w: Vector2 in [Vector2(0, -1), Vector2(0, 1), Vector2(1, 1), Vector2(1, -1)]:
					var p := Vector3.ZERO
					p[ax] = sg * (h[ax] if w.x < 0.5 else i[ax])
					p[u] = sv * (i[u] if w.x < 0.5 else h[u])
					p[v] = w.y * i[v]
					e.append(p)
				quad.call(e[0], e[1], e[2], e[3])
	return st.commit()


func _floor() -> void:
	var pm := PlaneMesh.new()
	pm.size = Vector2(HALF * 2, HALF * 2)
	var m := StandardMaterial3D.new()
	m.albedo_texture = _tex("floor_c.jpg")
	m.normal_enabled = true
	m.normal_texture = _tex("floor_n.jpg")
	m.normal_scale = 1.0
	m.orm_texture = null
	m.ao_enabled = true
	m.ao_texture = _tex("floor_orm.jpg")
	m.ao_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
	m.ao_light_affect = 0.55
	m.roughness_texture = _tex("floor_orm.jpg")
	m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
	m.metallic_specular = 0.45
	m.albedo_color = Color(0.40, 0.395, 0.385)
	var f := MeshInstance3D.new()
	f.mesh = pm
	f.material_override = m
	terrace.add_child(f)
	var g := MeshInstance3D.new()
	g.mesh = pm
	var sm := ShaderMaterial.new()
	sm.shader = load("res://floor_glow.gdshader")
	sm.set_shader_parameter("mask", _tex("floor_glow.png"))
	_glow_mat = sm
	g.material_override = sm
	g.position.y = 0.006
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	terrace.add_child(g)


func _walls_and_stairs() -> void:
	var a := stone(Color(0.62, 0.66, 0.70))
	var dark := stone(Color(0.40, 0.43, 0.47), 0.3)
	var tread := [stone(Color(0.86, 0.88, 0.90), 0.9), stone(Color(0.70, 0.73, 0.76), 0.9), stone(Color(0.98, 0.98, 0.96), 0.9)]
	var riser := stone(Color(0.10, 0.105, 0.115), 0.6)
	# the terrace is a stack: coping, a recessed course, a wide foot
	block(Vector3(11.36, 0.20, 11.36), Vector3(0, -0.115, 0), a, null, 0.04)
	block(Vector3(11.0, 0.16, 11.0), Vector3(0, -0.28, 0), dark)
	block(Vector3(11.2, 0.10, 11.2), Vector3(0, -0.40, 0), a)
	for i in 4:
		var r := Node3D.new()
		r.rotation_degrees.y = 90 * i
		terrace.add_child(r)
		# big rough blocks below
		var rng := RandomNumberGenerator.new()
		rng.seed = 11 + i
		for c in 3:
			var xx := -5.5
			while xx < 5.45:
				var w := minf(rng.randf_range(0.7, 1.5), 5.5 - xx)
				if 5.5 - xx - w < 0.5:
					w = 5.5 - xx
				var out := rng.randf_range(-0.03, 0.05)
				var shade_ := rng.randf_range(0.80, 1.1)
				var mm := a if shade_ > 0.95 else dark
				block(Vector3(w - 0.02, 0.50, 0.5), Vector3(xx + w / 2, -0.71 - c * 0.52, 5.24 + out - c * 0.02), mm, r, 0.045)
				xx += w
	block(Vector3(10.2, 6, 10.2), Vector3(0, -3.6, 0), dark)
	# two flights of steps, on the two sides that face the camera
	for s in 2:
		var g := Node3D.new()
		g.rotation_degrees.y = 0.0 if s == 0 else -90.0
		terrace.add_child(g)
		for k in 30:
			var y := -0.17 * (k + 1)
			var rr := RandomNumberGenerator.new()
			rr.seed = k * 7 + s
			var split := rr.randf_range(-0.8, 0.8)
			for p: Array in ([[-1.5, split], [split, 1.5]] if rr.randf() < 0.22 else [[-1.5, 1.5]]):
				var w2: float = p[1] - p[0]
				block(Vector3(w2 - 0.012, 0.045, 0.36), Vector3((p[0] + p[1]) / 2.0, y - 0.0225 + rr.randf_range(-0.006, 0.006), HALF + 0.22 + k * 0.33), tread[rr.randi() % 3], g, 0.018)
			block(Vector3(3.0, 0.6, 0.33), Vector3(0, y - 0.345, HALF + 0.215 + k * 0.33), riser, g, 0.006)
		for sx: float in [-1.0, 1.0]:
			var slope := block(Vector3(0.30, 0.22, 11.2), Vector3(sx * 1.67, -2.42, HALF + 5.08), a, g, 0.04)
			slope.rotation.x = atan2(0.17, 0.33)
			var under := block(Vector3(0.24, 0.8, 11.1), Vector3(sx * 1.67, -2.88, HALF + 4.94), dark, g, 0.02)
			under.rotation.x = atan2(0.17, 0.33)


# ---------------------------------------------------------------- props

var _cache := {}

## Puts a model down with its foot on the ground, `tall` metres high. `at` is in terrace space.
func prop(n: String, at: Vector3, tall: float, turn := 0.0, tint := Color(1, 1, 1), radius := 0.0, parent: Node3D = null, lean := Vector3.ZERO, thin := 1.0) -> Node3D:
	if not _cache.has(n):
		var ps := load("res://art/props/%s.glb" % n) as PackedScene
		var root := ps.instantiate()
		var mi := root.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
		_cache[n] = [mi.mesh, mi.get_active_material(0)]
		root.free()
	var mesh: Mesh = _cache[n][0]
	var box := mesh.get_aabb()
	var hold := Node3D.new()
	hold.position = at
	hold.rotation_degrees = Vector3(lean.x, turn, lean.z)
	(parent if parent else terrace).add_child(hold)
	var m := MeshInstance3D.new()
	m.mesh = mesh
	var k := tall / box.size.y
	m.scale = Vector3(k, k, k * thin)
	m.position = -Vector3(box.get_center().x, box.position.y, box.get_center().z * thin) * k
	var mat := (_cache[n][1] as StandardMaterial3D).duplicate() as StandardMaterial3D
	mat.albedo_color = tint
	mat.cull_mode = BaseMaterial3D.CULL_BACK
	if ResourceLoader.exists("res://art/%s_e.png" % n):
		mat.emission_enabled = true
		mat.emission = Color.WHITE
		mat.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
		mat.emission_texture = _tex(n + "_e.png")
		mat.emission_energy_multiplier = 4.5
	m.set_surface_override_material(0, mat)
	if mesh.get_surface_count() > 1:
		m.set_surface_override_material(1, stone(Color(0.62, 0.62, 0.62), 0.8))
	hold.add_child(m)
	if radius > 0.0:
		var w := hold.global_position
		solids.append(Vector3(w.x, w.z, radius))
	return hold


func _props() -> void:
	var grey := Color(0.66, 0.72, 0.78)
	var st := stone(Color(0.62, 0.66, 0.70))
	for c: Array in [[-1, -1, 200.0], [1, -1, 250.0], [1, 1, 20.0], [-1, 1, 110.0]]:
		var p := Vector3(c[0] * 4.95, 0, c[1] * 4.95)
		block(Vector3(1.12, 0.16, 1.12), p + Vector3(0, 0.08, 0), st, null, 0.04)
		block(Vector3(0.94, 0.12, 0.94), p + Vector3(0, 0.21, 0), st, null, 0.03)
		if c[0] == -1 and c[1] == 1:
			# this one was cut through; its upper half lies where it fell
			prop("stump", p + Vector3(0, 0.26, 0), 1.52, c[2], grey, 0.62)
			prop("fallen", Vector3(-3.75, 0.33, 3.95), 2.42, -24.0, grey, 0.0, null, Vector3(0, 0, -87))
			for k: float in [0.3, 1.0, 1.7]:
				var w := terrace.to_global(Vector3(-3.75, 0, 3.95) + Vector3(cos(deg_to_rad(24.0)), 0, sin(deg_to_rad(24.0))) * k)
				solids.append(Vector3(w.x, w.z, 0.36))
		else:
			prop("pillar", p + Vector3(0, 0.26, 0), 3.9, c[2], grey, 0.62)
	# the stele stands against the north-east side and looks at the formation
	block(Vector3(1.3, 0.18, 2.2), Vector3(4.55, 0.09, 0), st, null, 0.05)
	prop("stele", Vector3(4.6, 0.18, 0), 3.7, -90, grey, 1.05, null, Vector3.ZERO, 0.52)
	var words := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.62, 1.86)
	words.mesh = q
	var wm := StandardMaterial3D.new()
	wm.albedo_texture = _tex("words.png")
	wm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	wm.emission_enabled = true
	wm.emission_texture = _tex("words.png")
	wm.emission = Color(1.0, 0.13, 0.05)
	wm.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	wm.emission_energy_multiplier = 1.5
	wm.albedo_color = Color(0.75, 0.10, 0.05)
	words.material_override = wm
	words.position = Vector3(4.6 - 0.292, 2.02, 0)
	words.rotation_degrees.y = -90
	words.name = "words"
	terrace.add_child(words)
	prop("ding", Vector3(0.0, 0, -4.35), 1.25, 0, Color(0.85, 0.95, 0.92), 0.62)
	for l: Array in [[-3.3, -4.75], [3.3, -4.75], [4.75, -3.3], [4.75, 3.3], [-4.75, -2.6], [2.6, 4.75]]:
		prop("lantern", Vector3(l[0], 0, l[1]), 1.12, 15.0, grey, 0.28)
		_lamp(terrace.to_global(Vector3(l[0], 0.72, l[1])), Color(1.0, 0.62, 0.27), 2.1, 3.4, false)
	_lamp(terrace.to_global(Vector3(0, 1.35, -4.35)), Color(1.0, 0.40, 0.13), 3.2, 5.0)
	prop("beast", Vector3(2.05, 0, 4.85), 1.25, 0, Color(0.98, 1.02, 1.06), 0.45)
	prop("beast", Vector3(-2.05, 0, 4.85), 1.25, 0, Color(0.98, 1.02, 1.06), 0.45)
	prop("beast", Vector3(-4.85, 0, 2.05), 1.25, -90, Color(0.98, 1.02, 1.06), 0.45)
	prop("beast", Vector3(-4.85, 0, -2.05), 1.25, -90, Color(0.98, 1.02, 1.06), 0.45)
	# balustrades on every side that is not a stair
	for r: Array in [[-3.2, -5.3, 0], [-1.2, -5.3, 0], [1.2, -5.3, 0], [3.2, -5.3, 0], [5.3, -3.2, 90], [5.3, -1.4, 90], [5.3, 1.4, 90], [5.3, 3.2, 90], [-3.4, 5.3, 0], [3.4, 5.3, 0], [-5.3, 3.4, 90], [-5.3, -3.4, 90]]:
		prop("rail", Vector3(r[0], 0, r[1]), 0.86, r[2], grey)
	# blades left behind by those who lost
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for s: Array in [[-3.9, -3.2], [-3.3, -3.7], [-2.6, -3.5], [-3.7, -2.4], [3.6, -3.9], [2.9, -3.6], [3.9, 2.6], [3.4, 3.7], [2.7, 3.9], [-4.4, 3.3], [-4.0, 2.7], [-1.2, 4.5], [1.6, -4.4], [-1.7, -4.3]]:
		var two := rng.randf() > 0.6
		prop("sword2" if two else "sword1", Vector3(s[0], -0.28, s[1]), rng.randf_range(1.25, 1.6), rng.randf_range(0, 360), Color(0.8, 0.8, 0.85), 0.0, null, Vector3(rng.randf_range(-13, 13), 0, rng.randf_range(-13, 13)))
	if ResourceLoader.exists("res://art/props/rubble.glb"):
		for s: Array in [[-3.0, 1.7, 0.20], [2.4, -3.0, 0.16], [3.7, 1.9, 0.22], [-1.9, -4.7, 0.2], [4.3, 4.0, 0.26]]:
			prop("rubble", Vector3(s[0], -0.02, s[1]), s[2] * 0.8, rng.randf_range(0, 360), Color(0.46, 0.36, 0.40))
	_chain(terrace.to_global(Vector3(-5.05, 1.7, 4.7)), terrace.to_global(Vector3(-7.6, -0.9, 1.75)))
	_chain(terrace.to_global(Vector3(-4.7, 1.7, 5.05)), terrace.to_global(Vector3(-1.75, -0.9, 7.6)))
	_chain(terrace.to_global(Vector3(4.7, 1.7, 5.05)), terrace.to_global(Vector3(1.75, -0.9, 7.6)))
	_chain(terrace.to_global(Vector3(-5.05, 1.7, -4.7)), terrace.to_global(Vector3(-7.6, -0.9, -1.75)))
	# the cliff underneath, and lonely peaks in the clouds
	if ResourceLoader.exists("res://art/props/rock1.glb"):
		for i in 26:
			var side := i % 4
			var u := rng.randf_range(-5.6, 5.6)
			var d := rng.randf_range(5.2, 6.4)
			if (side == 0 or side == 3) and absf(u) < 2.4:
				u = signf(u) * rng.randf_range(2.6, 5.6)
			var at := [Vector3(u, 0, d), Vector3(d, 0, u), Vector3(u, 0, -d), Vector3(-d, 0, u)][side] as Vector3
			at.y = rng.randf_range(-6.8, -5.0)
			prop("rock1" if rng.randf() > 0.5 else "rock2", at, rng.randf_range(4.0, 5.6), rng.randf_range(0, 360), Color(0.62, 0.66, 0.72))
		for p: Array in [[-13, -9, 9.0], [-9.5, -13, 7.5], [13.5, -10, 10.0], [16, -3, 7.0], [-17, 0, 8.0], [2, -18, 9.0], [10, -17, 8.0], [-12, 8, 5.5], [13, 8, 5.0]]:
			prop("rock1" if int(p[0]) % 2 == 0 else "rock2", Vector3(p[0], -8.5, p[1]), p[2], rng.randf_range(0, 360), Color(0.5, 0.55, 0.63), 0.0, self)
	if ResourceLoader.exists("res://art/props/pine.glb"):
		for p: Array in [[-6.4, -5.6, 3.2, -1.1], [6.7, -4.2, 2.9, -1.4], [-7.0, 4.9, 2.5, -1.7], [5.2, 6.9, 2.3, -2.0]]:
			prop("pine", Vector3(p[0], p[3], p[1]), p[2], rng.randf_range(0, 360), Color(0.50, 0.46, 0.40))
		for p: Array in [[-13, -9, 0.2], [13.5, -10, 1.1], [2, -18, 0.2]]:
			prop("pine", Vector3(p[0], p[2], p[1]), 2.6, rng.randf_range(0, 360), Color(0.42, 0.42, 0.40), 0.0, self)


## Iron links hanging between two points.
func _chain(a: Vector3, b: Vector3) -> void:
	var tor := TorusMesh.new()
	tor.inner_radius = 0.045
	tor.outer_radius = 0.078
	tor.rings = 14
	tor.ring_segments = 7
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.20, 0.15, 0.12)
	m.metallic = 0.55
	m.roughness = 0.6
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = tor
	var sag := 0.55
	var at := func(u: float) -> Vector3: return a.lerp(b, u) - Vector3(0, sag * 4.0 * u * (1.0 - u), 0)
	var n := int(a.distance_to(b) * 1.08 / 0.135)
	mm.instance_count = n
	for i in n:
		var u := (i + 0.5) / n
		var along: Vector3 = (at.call(u + 0.01) - at.call(u - 0.01)).normalized()
		var side := along.cross(Vector3.UP).normalized()
		var up := side.cross(along)
		if i % 2 == 0:
			var h := side
			side = up
			up = -h
		mm.set_instance_transform(i, Transform3D(Basis(along * 1.35, up, side * 0.85), at.call(u)))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = m
	add_child(mi)


func _plants() -> void:
	var blade := SurfaceTool.new()
	blade.begin(Mesh.PRIMITIVE_TRIANGLES)
	for v: Array in [[-0.012, 0.0], [0.012, 0.0], [0.010, 0.09], [-0.012, 0.0], [0.010, 0.09], [-0.006, 0.09], [-0.006, 0.09], [0.010, 0.09], [0.020, 0.17]]:
		blade.set_uv(Vector2(0.5, v[1] / 0.17))
		blade.set_normal(Vector3.UP)
		blade.add_vertex(Vector3(v[0], v[1], (v[1] as float) * (v[1] as float) * 1.4))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = blade.commit()
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	var xs: Array[Transform3D] = []
	for c in 420:
		var e := rng.randi() % 4
		var u := rng.randf_range(-5.2, 5.2)
		var d := 5.35 - absf(rng.randfn(0.0, 0.30))
		if rng.randf() < 0.08:
			d = rng.randf_range(3.5, 5.0)
		if (e == 0 or e == 3) and absf(u) < 1.6:
			continue
		var o := [Vector3(u, 0, d), Vector3(d, 0, u), Vector3(u, 0, -d), Vector3(-d, 0, u)][e] as Vector3
		for k in rng.randi_range(8, 26):
			var s := rng.randf_range(0.5, 1.35)
			var b := Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, rng.randf_range(-0.1, 0.55))
			xs.append(Transform3D(b.scaled(Vector3(s, s, s)), o + Vector3(rng.randfn(0, 0.07), 0, rng.randfn(0, 0.07))))
	mm.instance_count = xs.size()
	for i in xs.size():
		mm.set_instance_transform(i, xs[i])
		mm.set_instance_color(i, Color(rng.randf(), 0, 0))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	var sm := ShaderMaterial.new()
	sm.shader = load("res://grass.gdshader")
	mi.material_override = sm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	terrace.add_child(mi)


func _clouds() -> void:
	var p := PlaneMesh.new()
	p.size = Vector2(240, 240)
	var m := MeshInstance3D.new()
	m.mesh = p
	var s := ShaderMaterial.new()
	s.shader = load("res://clouds.gdshader")
	s.set_shader_parameter("noise", _tex("cloud.png"))
	s.render_priority = -9
	m.material_override = s
	m.position.y = -2.0
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)


func _air() -> void:
	# sparks over the censer, motes over the formation
	for k in 2:
		var p := GPUParticles3D.new()
		var pm := ParticleProcessMaterial.new()
		var q := QuadMesh.new()
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.albedo_texture = _tex("dot.png")
		mat.vertex_color_use_as_albedo = true
		pm.gravity = Vector3(0.05, 0.12, 0)
		pm.turbulence_enabled = true
		pm.turbulence_noise_strength = 0.35
		pm.turbulence_noise_scale = 2.0
		pm.scale_min = 0.4
		pm.scale_max = 1.2
		var fade := GradientTexture1D.new()
		var gr := Gradient.new()
		gr.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
		gr.offsets = PackedFloat32Array([0, 0.25, 1])
		fade.gradient = gr
		pm.color_ramp = fade
		if k == 0:
			p.amount = 46
			p.lifetime = 2.4
			q.size = Vector2.ONE * 0.035
			mat.albedo_color = Color(3.2, 1.15, 0.3)
			pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
			pm.emission_sphere_radius = 0.24
			pm.direction = Vector3.UP
			pm.spread = 16
			pm.initial_velocity_min = 0.35
			pm.initial_velocity_max = 0.95
			p.position = Vector3(0, 1.0, -4.35)
		else:
			p.amount = 90
			p.lifetime = 6.0
			q.size = Vector2.ONE * 0.026
			mat.albedo_color = Color(0.5, 1.7, 2.0)
			pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
			pm.emission_ring_axis = Vector3.UP
			pm.emission_ring_radius = 3.0
			pm.emission_ring_inner_radius = 0.6
			pm.emission_ring_height = 0.05
			pm.direction = Vector3.UP
			pm.spread = 10
			pm.initial_velocity_min = 0.10
			pm.initial_velocity_max = 0.34
		q.material = mat
		p.draw_pass_1 = q
		p.process_material = pm
		p.preprocess = 5.0
		terrace.add_child(p)


## Keeps a walker on the stone and out of the pillars.
func hold_in(p: Vector3, r := 0.28) -> Vector3:
	var l := terrace.to_local(p)
	var lim := HALF - 0.62
	l.x = clampf(l.x, -lim, lim)
	l.z = clampf(l.z, -lim, lim)
	p = terrace.to_global(l)
	for s in solids:
		var d := Vector2(p.x - s.x, p.z - s.y)
		if d.length() < s.z + r:
			d = d.normalized() * (s.z + r) if d.length() > 0.001 else Vector2(0, s.z + r)
			p.x = s.x + d.x
			p.z = s.y + d.y
	p.y = 0.0
	return p


## Does something flying at chest height run into a pillar or leave the stone?
func blocked(p: Vector3) -> bool:
	var l := terrace.to_local(p)
	if absf(l.x) > HALF + 1.0 or absf(l.z) > HALF + 1.0:
		return true
	for s in solids:
		if s.z > 0.4 and Vector2(p.x - s.x, p.z - s.y).length() < s.z * 0.8:
			return true
	return false


## The point on the stone under the pointer.
func under_mouse() -> Vector3:
	var m := get_viewport().get_mouse_position()
	var from := cam.project_ray_origin(m)
	var dir := cam.project_ray_normal(m)
	return from + dir * (from.y / maxf(-dir.y, 0.05))


# ---------------------------------------------------------------- the run of trials

func enter(n: int) -> void:
	Me.next = {}
	menu.open("")
	hero.script_dir = Vector3.INF if OS.get_cmdline_user_args().is_empty() else hero.script_dir
	fight.hud.clear()
	fight.begin(n)


## The result has been read. Rise if there is enough 修为, otherwise straight on.
func after(won: bool) -> void:
	if menu.page != "":
		return
	if not won:
		Me.next = {"trial": fight.trial}
		Engine.time_scale = 1.0
		get_tree().reload_current_scene()
		return
	fight.hud.clear()
	if Me.ready_to_rise():
		surge = 2.0
		fight.snd.play("bell", -2.0, 0.8)
		Fx.burst(self, hero.position + Vector3(0, 0.3, 0), Color(2.4, 1.9, 0.8), 80, 4.0, 1.4, 0.06, Vector3.UP, 30, 2.0)
		Fx.warn(self, hero.position, Vector2.ONE * 5.0, 1.2, false, 0.0, Color(0.85, 0.62, 0.20))
		Me.rise("")
		var rng := RandomNumberGenerator.new()
		rng.randomize()
		var three := Boons.offer(Me.d.boons, Me.d.level, rng)
		if not three.is_empty():
			menu.offer(three)
			return
	_go_on()


func _chose(id: String) -> void:
	Me.rise_boon(id)
	fight.hud.title(Boons.ALL[id].name)
	_go_on()


func _go_on() -> void:
	hero.hp = minf(Me.s.hp, hero.hp + float(Me.s.hp) * 0.5)
	hero.ghost = hero.hp / float(Me.s.hp)
	hero.qi = Me.s.qi
	fight.again(fight.trial + 1)
