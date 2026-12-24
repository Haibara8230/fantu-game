class_name Weather
extends Node3D
## Another hour or another sky laid over a place that was lit for its story. Only the light, the air and the rain change.

## key light: from, colour, energy; answer from the other side: colour, energy; background, ambient, its strength, air, density, exposure, saturation, how green the grass is
const SKIES := {
	"day": {"from": Vector3(-6.4, 8.6, 5.0), "key": Color(1.0, 0.93, 0.80), "power": 2.3, "fill": Color(0.66, 0.78, 1.0), "back": 0.34, "far": Color(0.56, 0.68, 0.76), "air": Color(0.62, 0.72, 0.86), "lift": 0.62, "mist": Color(0.58, 0.67, 0.72), "thick": 0.0040, "shut": 0.90, "rich": 1.06, "green": 1.0},
	"dusk": {"from": Vector3(-9.0, 4.4, 3.2), "key": Color(1.0, 0.74, 0.50), "power": 2.5, "fill": Color(0.55, 0.62, 1.0), "back": 0.36, "far": Color(0.46, 0.37, 0.37), "air": Color(0.56, 0.60, 0.84), "lift": 0.72, "mist": Color(0.50, 0.40, 0.38), "thick": 0.0035, "shut": 0.98, "rich": 0.98, "green": 0.7},
	"night": {"from": Vector3(-7.0, 9.0, 3.0), "key": Color(0.64, 0.78, 1.0), "power": 1.25, "fill": Color(0.45, 0.60, 1.0), "back": 0.26, "far": Color(0.030, 0.042, 0.068), "air": Color(0.42, 0.54, 0.80), "lift": 0.40, "mist": Color(0.055, 0.080, 0.125), "thick": 0.0050, "shut": 1.02, "rich": 0.84, "green": 0.0},
	"rain": {"from": Vector3(-4.0, 9.0, 4.0), "key": Color(0.74, 0.84, 0.94), "power": 1.9, "fill": Color(0.55, 0.68, 0.85), "back": 0.34, "far": Color(0.105, 0.130, 0.155), "air": Color(0.54, 0.64, 0.76), "lift": 1.05, "mist": Color(0.150, 0.185, 0.215), "thick": 0.0100, "shut": 1.10, "rich": 0.88, "green": 0.35},
	"fog": {"from": Vector3(-5.0, 8.0, 4.0), "key": Color(0.92, 0.94, 0.96), "power": 2.0, "fill": Color(0.75, 0.82, 0.92), "back": 0.30, "far": Color(0.46, 0.50, 0.53), "air": Color(0.68, 0.74, 0.80), "lift": 0.66, "mist": Color(0.40, 0.445, 0.475), "thick": 0.0130, "shut": 1.0, "rich": 0.90, "green": 0.6},
}
## the sea of clouds below the high places: lit, between, in shade
const CLOUDS := {
	"day": [Color(0.96, 0.97, 1.0), Color(0.60, 0.68, 0.80), Color(0.34, 0.43, 0.58)],
	"dusk": [Color(1.0, 0.74, 0.56), Color(0.50, 0.38, 0.44), Color(0.22, 0.20, 0.32)],
	"night": [Color(0.50, 0.555, 0.63), Color(0.115, 0.145, 0.195), Color(0.045, 0.058, 0.080)],
	"rain": [Color(0.36, 0.41, 0.46), Color(0.15, 0.18, 0.21), Color(0.075, 0.092, 0.11)],
	"fog": [Color(0.74, 0.78, 0.81), Color(0.50, 0.55, 0.58), Color(0.34, 0.38, 0.41)],
}
const MUCH := {"terrace": 1.5, "pool day": 0.58, "pool dusk": 0.78, "pass dusk": 0.85, "pass night": 0.50, "yard night": 0.62, "ferry": 0.62, "ferry dusk": 0.80, "home rain": 0.8}
const REACH := Vector3(11.0, 0.5, 9.0)

var stage: Stage
var _drops: Array[GPUParticles3D] = []
var _flash := 6.0
var _key: DirectionalLight3D
var _power := 0.0


static func over(s: Stage, kind: String) -> void:
	if not SKIES.has(kind):
		return
	var q: Dictionary = SKIES[kind]
	var e := s.env
	e.background_color = q.far
	e.ambient_light_color = q.air
	e.ambient_light_energy = q.lift
	e.fog_light_color = q.mist
	e.fog_density = q.thick
	e.fog_height_density = 0.0
	e.volumetric_fog_density = 0.012 if kind == "fog" else 0.0035
	e.tonemap_exposure = q.shut
	e.adjustment_saturation = q.rich
	var suns := s.get_children().filter(func(n: Node) -> bool: return n is DirectionalLight3D)
	var w := Weather.new()
	for i in suns.size():
		var l: DirectionalLight3D = suns[i]
		if l.light_cull_mask == 2:                 # the one only people feel
			l.light_energy = 0.42 if kind in ["day", "dusk"] else 0.70
		elif l.shadow_enabled:
			l.light_color = q.key
			l.light_energy = q.power
			l.look_at_from_position(q.from, Vector3.ZERO, Vector3.UP)
			w._key = l
			w._power = q.power
		else:
			l.light_color = q.fill
			l.light_energy = q.back
	s.gleam = maxf(s.gleam, 0.6) if kind in ["day", "dusk", "fog"] else s.gleam
	for m: Node in s.find_children("*", "MultiMeshInstance3D", true, false):
		var sm := (m as MultiMeshInstance3D).material_override as ShaderMaterial
		if sm and sm.shader and sm.shader.resource_path == "res://grass.gdshader":
			sm.set_shader_parameter("day", q.green)
	for m: Node in s.find_children("*", "MeshInstance3D", true, false):
		var sm := (m as MeshInstance3D).material_override as ShaderMaterial
		if sm and sm.shader and sm.shader.resource_path == "res://clouds.gdshader":
			for i in 3:
				sm.set_shader_parameter(["lit", "mid", "shade"][i], CLOUDS[kind][i])
	var place := (s.get_script() as Script).resource_path.get_file().get_basename()
	var much: float = MUCH.get(place + " " + kind, MUCH.get(place, 1.0))      # snow needs less, dark stone more
	if w._key:
		w._power *= much
		w._key.light_energy = w._power
	e.ambient_light_energy *= lerpf(1.0, much, 0.6)
	w.stage = s
	s.add_child(w)
	if kind == "rain":
		w._rain()


func _rain() -> void:
	# wet things shine
	var env := stage.env
	env.ssr_enabled = true
	env.ssr_max_steps = 32
	env.ssr_fade_in = 0.1
	env.ssr_fade_out = 2.5
	for m: MeshInstance3D in stage.ground.find_children("*", "MeshInstance3D", true, false):
		for k in m.get_surface_override_material_count():
			var mat := m.get_active_material(k) as StandardMaterial3D
			if mat and mat.shading_mode != BaseMaterial3D.SHADING_MODE_UNSHADED and not mat.has_meta("wet"):
				mat.set_meta("wet", true)
				mat.roughness *= 0.55
				mat.metallic_specular = 0.6
	for q: Array in [[1500, Vector2(0.011, 0.62), 0.34, REACH], [260, Vector2(0.018, 0.95), 0.5, Vector3(8, 0.5, 6)]]:
		var p := GPUParticles3D.new()
		p.amount = q[0]
		p.lifetime = 0.62
		p.preprocess = 1.0
		p.local_coords = false
		p.visibility_aabb = AABB(Vector3(-16, -14, -16), Vector3(32, 28, 32))
		var pm := ParticleProcessMaterial.new()
		pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
		pm.emission_box_extents = q[3]
		pm.direction = Vector3(0.13, -1.0, 0.03)
		pm.spread = 1.2
		pm.initial_velocity_min = 13.5
		pm.initial_velocity_max = 16.5
		pm.gravity = Vector3.ZERO
		pm.scale_min = 0.7
		pm.scale_max = 1.2
		p.process_material = pm
		p.transform_align = GPUParticles3D.TRANSFORM_ALIGN_Z_BILLBOARD_Y_TO_VELOCITY
		var quad := QuadMesh.new()
		quad.size = q[1]
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_color = Color(0.72, 0.82, 0.92, q[2])
		m.albedo_texture = stage._tex("dot.png")
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		quad.material = m
		p.draw_pass_1 = quad
		add_child(p)
		_drops.append(p)
	# where they land
	var s := GPUParticles3D.new()
	s.amount = 420
	s.lifetime = 0.34
	s.local_coords = false
	s.visibility_aabb = AABB(Vector3(-14, -1, -14), Vector3(28, 3, 28))
	var sp := ParticleProcessMaterial.new()
	sp.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	sp.emission_box_extents = Vector3(10.5, 0.0, 7.5)
	sp.gravity = Vector3.ZERO
	sp.initial_velocity_min = 0.0
	sp.initial_velocity_max = 0.0
	var grow := CurveTexture.new()
	var c := Curve.new()
	c.add_point(Vector2(0, 0.15))
	c.add_point(Vector2(1, 1.0))
	grow.curve = c
	sp.scale_curve = grow
	sp.scale_min = 0.6
	sp.scale_max = 1.3
	var fade := GradientTexture1D.new()
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(1, 1, 1, 0.8), Color(1, 1, 1, 0)])
	fade.gradient = g
	sp.color_ramp = fade
	s.process_material = sp
	var ring := TorusMesh.new()
	ring.inner_radius = 0.052
	ring.outer_radius = 0.066
	ring.rings = 14
	ring.ring_segments = 3
	var rm := StandardMaterial3D.new()
	rm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rm.vertex_color_use_as_albedo = true
	rm.albedo_color = Color(0.62, 0.74, 0.86, 0.55)
	ring.material = rm
	s.draw_pass_1 = ring
	s.position.y = 0.02
	add_child(s)
	_drops.append(s)
	stage.fight.snd.under("rain", -9.0)


func _process(delta: float) -> void:
	for i in _drops.size():
		var f := stage.focus
		_drops[i].position = Vector3(f.x - (0.6 if i < 2 else 0.0), 7.4 if i < 2 else 0.02, f.z + 0.5)
	if _drops.is_empty() or _key == null:
		return
	# far away, now and then, lightning
	_flash -= delta
	if _flash < 0.0:
		_flash = randf_range(9.0, 20.0)
		stage.fight.later(randf_range(0.5, 1.4), func() -> void: stage.fight.snd.play("boom", -20.0, 0.45))
		var t := create_tween()
		for v: float in [3.2, 0.6, 2.4, 1.0]:
			t.tween_property(_key, "light_energy", _power * v, 0.05)
