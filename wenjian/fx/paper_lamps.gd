class_name PaperLamps
extends Node3D
## White paper lanterns on strings. All of one set change colour together.

var _at: Array[Transform3D] = []
var _skin: ShaderMaterial
var _glow: StandardMaterial3D
var _wire: ImmediateMesh
var _now := Color(1.0, 0.80, 0.56)
var _want := Color(1.0, 0.80, 0.56)
var lights: Array[OmniLight3D] = []


func _init() -> void:
	_wire = ImmediateMesh.new()
	var w := StandardMaterial3D.new()
	w.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	w.albedo_color = Color(0.03, 0.03, 0.035)
	var mi := MeshInstance3D.new()
	mi.mesh = _wire
	mi.material_override = w
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


## A string from a to b with n lanterns, hanging `sag` metres deep in the middle.
func string(a: Vector3, b: Vector3, n: int, sag := 0.6, size := 1.0) -> void:
	var line := func(k: float) -> Vector3: return a.lerp(b, k) - Vector3(0, sag * 4.0 * k * (1.0 - k), 0)
	_wire.surface_begin(Mesh.PRIMITIVE_LINES)
	for i in 14:
		_wire.surface_add_vertex(line.call(i / 14.0))
		_wire.surface_add_vertex(line.call((i + 1) / 14.0))
	_wire.surface_end()
	for i in n:
		one(line.call((i + 0.5) / n) - Vector3(0, 0.20 * size, 0), size * (0.92 + 0.16 * absf(sin(i * 2.7))))


func one(p: Vector3, size := 1.0) -> void:
	_at.append(Transform3D(Basis(Vector3.UP, p.x * 3.1).scaled(Vector3.ONE * size), p))


## Call once every lantern has been hung.
func done() -> void:
	var ball := SphereMesh.new()
	ball.radius = 0.15
	ball.height = 0.36
	ball.radial_segments = 16
	ball.rings = 10
	_skin = ShaderMaterial.new()
	_skin.shader = load("res://fx/lantern.gdshader")
	_put(ball, _skin)
	var cap := CylinderMesh.new()
	cap.top_radius = 0.055
	cap.bottom_radius = 0.055
	cap.height = 0.40
	cap.radial_segments = 8
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.07, 0.05, 0.05)
	_put(cap, dark)
	var q := QuadMesh.new()
	q.size = Vector2.ONE * 1.15
	_glow = Fx.glow_mat(Color.WHITE)
	_glow.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	_glow.billboard_keep_scale = true
	_put(q, _glow)
	_paint()


func _put(mesh: Mesh, m: Material) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = _at.size()
	for i in _at.size():
		mm.set_instance_transform(i, _at[i])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


func turn(c: Color) -> void:
	_want = c


func _paint() -> void:
	_skin.set_shader_parameter("light", Vector3(_now.r, _now.g, _now.b))
	_glow.albedo_color = Color(_now.r, _now.g, _now.b) * 0.20
	for l in lights:
		l.light_color = _now


func _process(delta: float) -> void:
	if _now.is_equal_approx(_want):
		return
	_now = _now.lerp(_want, 1.0 - exp(-delta * 2.6))
	_paint()
