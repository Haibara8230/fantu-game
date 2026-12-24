class_name Trance
extends Node3D
## 打坐突破: he sits down, the air of the place runs together in him, a lotus of light opens under him and carries him up.
## `risen` comes at the moment it breaks through, `over` a little later, when the cards may be shown.

signal risen
signal over

const MOTES := 64
const TAIL := 14
const HUE := [Color(0.30, 0.95, 0.80), Color(1.00, 0.66, 0.22), Color(1.00, 0.42, 0.14), Color(0.62, 0.45, 1.00), Color(0.95, 0.88, 0.70)]      # by great realm

var stage: Stage
var hero: Hero
var great := false
var seconds := 1.8
var _from := Vector3.ZERO
var _to := Vector3.ZERO
var _t := 0.0
var through := false          # the moment itself has come
var _said := false
var _tint := Color.WHITE
var _mat: ShaderMaterial
var _petals: Array = []        # [node, ring]
var _bloom: Node3D
var _air: MultiMesh
var _paths: Array[Vector4] = []        # start angle, distance, height, when
var _light: OmniLight3D
var _pillar: MeshInstance3D


static func begin(s: Stage, great_: bool) -> Trance:
	var n := Trance.new()
	n.stage = s
	n.hero = s.hero
	n.great = great_
	n.seconds = 3.2 if great_ else 1.9
	n._tint = HUE[clampi((int(Me.d.level) + (1 if great_ else 0)) / 4, 0, 4)]
	s.add_child(n)
	n._from = Vector3(s.hero.position.x, 0, s.hero.position.z)
	n._to = s.room_to_sit(4.5 if great_ else 3.0)
	n._to.y = 0.0
	n.global_position = n._from
	n._build()
	return n


func _build() -> void:
	hero.sit_down(hero.position + Vector3(0.12, 0, 1.0), true)
	_bloom = Node3D.new()
	add_child(_bloom)
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://fx/petal.gdshader")
	var c := Vector3(_tint.r, _tint.g, _tint.b)
	_mat.set_shader_parameter("root", c.lerp(Vector3.ONE, 0.25) * 1.1)
	_mat.set_shader_parameter("tip", c * c * 0.9)
	_mat.set_shader_parameter("rim", c.lerp(Vector3.ONE, 0.45) * 1.5)
	_mat.set_shader_parameter("power", 0.0)
	for ring in (3 if great else 2):
		var n: int = [8, 10, 13][ring]
		for i in n:
			var hold := Node3D.new()
			hold.rotation.y = TAU * (i + 0.5 * (ring % 2)) / n
			var leaf := MeshInstance3D.new()
			leaf.mesh = Lotus._petal()
			leaf.material_override = _mat
			leaf.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			leaf.scale = Vector3.ONE * [0.78, 1.02, 1.30][ring]
			leaf.position.z = 0.22
			hold.add_child(leaf)
			_bloom.add_child(hold)
			_petals.append([leaf, ring])
	var q := QuadMesh.new()
	q.size = Vector2.ONE * 0.09
	_air = MultiMesh.new()
	_air.transform_format = MultiMesh.TRANSFORM_3D
	_air.use_colors = true
	_air.mesh = q
	_air.instance_count = MOTES * TAIL
	var m := MultiMeshInstance3D.new()
	m.multimesh = _air
	m.material_override = Fx.glow_mat(Color.WHITE)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.custom_aabb = AABB(Vector3(-8, -1, -8), Vector3(16, 8, 16))
	add_child(m)
	for i in MOTES:
		_paths.append(Vector4(randf() * TAU, randf_range(2.6, 6.4), randf_range(0.05, 2.6), randf()))
	_light = OmniLight3D.new()
	_light.light_color = _tint
	_light.omni_range = 5.5 if great else 4.0
	_light.light_energy = 0.0
	_light.position.y = 0.35
	add_child(_light)
	if great:
		var y := CylinderMesh.new()
		y.top_radius = 0.95
		y.bottom_radius = 0.75
		y.height = 11.0
		y.cap_top = false
		y.cap_bottom = false
		var s := ShaderMaterial.new()
		s.shader = load("res://fx/pillar.gdshader")
		s.set_shader_parameter("noise", Fx.noise())
		s.set_shader_parameter("tint", _tint)
		_pillar = MeshInstance3D.new()
		_pillar.mesh = y
		_pillar.material_override = s
		_pillar.position.y = 5.5
		_pillar.rotation.x = PI                       # it runs upward here
		_pillar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_pillar.visible = false
		add_child(_pillar)
	stage.fight.snd.play("cloth", -8.0, 0.8)
	stage.fight.snd.play("bell", -13.0, 0.5)


func _process(delta: float) -> void:
	_t += delta
	var k := clampf(_t / seconds, 0.0, 1.0)
	var after := maxf(0.0, _t - seconds)
	var fade := 1.0 - smoothstep(0.35, 1.5, after)
	# up he goes, and down again when it is over
	var up := (0.52 if great else 0.28) * smoothstep(0.25, 1.0, k) * (1.0 - smoothstep(0.9, 1.8, after)) + 0.02 * sin(_t * 2.1) * smoothstep(0.5, 1.0, k) * fade
	hero.body.position.y = up
	if k < 1.0:                                       # he drifts to where there is room
		var y := hero.position.y
		position = _from.lerp(_to, smoothstep(0.08, 0.62, k))
		hero.position = Vector3(position.x, y, position.z)
	_bloom.position.y = maxf(0.03, up - 0.06)
	_bloom.rotation.y = _t * 0.16
	stage.close = lerpf(1.0, 0.52 if great else 0.66, smoothstep(0.0, 1.0, k)) if after <= 0.0 else lerpf(stage.close, 1.0, 1.0 - exp(-delta * 1.6))
	for q: Array in _petals:
		var ring: int = q[1]
		var open := clampf(smoothstep(0.15, 1.0, k) * 1.3 - 0.14 * (2 - ring), 0.0, 1.0)
		(q[0] as Node3D).rotation.x = lerpf(-1.4, -0.72 + 0.32 * ring, open) + 0.25 * smoothstep(0.0, 0.8, after)
	_bloom.scale = Vector3.ONE * (0.2 + 0.8 * smoothstep(0.1, 0.9, k) + 0.5 * smoothstep(0.0, 1.4, after))
	_mat.set_shader_parameter("power", (smoothstep(0.1, 0.8, k) * 0.75 + 0.8 * exp(-after * 5.0) * float(through)) * fade)
	_light.light_energy = (2.2 * k * k + 5.0 * exp(-after * 4.0) * float(through)) * fade
	_motes(k, fade)
	if _pillar and through:
		_pillar.visible = after < 1.3
		var w := smoothstep(0.0, 0.12, after) * (1.0 - smoothstep(0.4, 1.3, after))
		_pillar.scale = Vector3(maxf(0.02, w), 1.0, maxf(0.02, w))
		(_pillar.material_override as ShaderMaterial).set_shader_parameter("hot", 1.0 - smoothstep(0.0, 0.9, after))
	if k >= 1.0 and not through:
		through = true
		risen.emit()
	if after > (1.0 if great else 0.6) and not _said:
		_said = true
		over.emit()
	if _said and after > 1.9 and stage.menu.page != "choose":
		stage.close = 1.0 if absf(stage.close - 1.0) < 0.02 else stage.close
		hero.body.position.y = 0.0
		hero.get_up()
		if stage.close == 1.0:
			queue_free()


## Everything drifts in on its own turn, faster the nearer it comes, and is gone in him.
func _motes(k: float, fade: float) -> void:
	var middle := Vector3(0, 0.62 + hero.body.position.y, 0)
	for i in MOTES:
		var p := _paths[i]
		for j in TAIL:
			var u := (_t * 0.62 + p.w * 1.6 - j * 0.0028) - 0.35
			u = clampf(u, 0.0, 9.0)
			var turn := floorf(u)
			u -= turn
			var alive := turn * 1.0 / 0.62 < seconds and k < 1.0
			var r := p.y * (1.0 - u * u)
			var a := p.x + turn * 2.4 + 2.6 * u * u
			var at := Vector3(sin(a) * r, lerpf(p.z, middle.y, smoothstep(0.2, 1.0, u)), cos(a) * r)
			var s := (1.0 - 0.062 * j) * (0.6 + 0.8 * fposmod(p.w * 7.0, 1.0))
			_air.set_instance_transform(i * TAIL + j, Transform3D(Basis().scaled(Vector3.ONE * s), at))
			var b := smoothstep(0.0, 0.2, u) * (1.0 - smoothstep(0.90, 1.0, u)) * (1.0 - 0.068 * j) * fade * float(alive) * smoothstep(0.0, 0.12, k)
			_air.set_instance_color(i * TAIL + j, Color(_tint.r * 1.9, _tint.g * 1.9, _tint.b * 1.9, b))
