class_name Dragon
extends Node3D
## 青龙出海: sword intent in the shape of a dragon. It winds out along the ground, turns, and comes back through the same foes.

const LONG := 5.2           # metres of body
const SPEED := 11.5

var fight: Fight
var heading := 0.0
var power := 0.9
var reach := 9.0
var big := 1.0
var _t := 0.0
var _way := 0.0             # metres gone
var _from := Vector3.ZERO
var _path: Array[Vector3] = []
var _last := {}
var _body: ImmediateMesh
var _mat: ShaderMaterial
var _head: MeshInstance3D
var _light: OmniLight3D
var _spark := 0.0


func _ready() -> void:
	_from = global_position
	_body = ImmediateMesh.new()
	var m := MeshInstance3D.new()
	m.mesh = _body
	m.top_level = true
	m.extra_cull_margin = 100.0
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://fx/dragon.gdshader")
	m.material_override = _mat
	add_child(m)
	_head = MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(2.3, 2.3) * big
	var hm := StandardMaterial3D.new()
	hm.albedo_texture = load("res://art/dragon.png")
	hm.albedo_color = Color(1.05, 1.2, 1.15)
	hm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	hm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	hm.disable_fog = true
	hm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	hm.cull_mode = BaseMaterial3D.CULL_DISABLED
	hm.no_depth_test = false
	q.material = hm
	_head.mesh = q
	_head.top_level = true
	_head.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_head)
	_light = OmniLight3D.new()
	_light.light_color = Color(0.35, 1.0, 0.85)
	_light.omni_range = 5.5
	_light.top_level = true
	add_child(_light)


## Where the head is after `s` metres: out along the heading, round, and back beside its own track.
func _at(s: float) -> Vector3:
	var u := s / reach
	var out := sin(clampf(u, 0.0, 2.0) * PI * 0.5) * reach
	var ahead := Vector3(sin(heading), 0, cos(heading))
	var side := Vector3(ahead.z, 0, -ahead.x)
	return _from + ahead * out + side * (sin(s * 1.25) * 0.95 + (1.2 * smoothstep(0.8, 1.2, u) - 0.6)) + Vector3(0, 1.05 + 0.55 * sin(s * 1.1), 0)


func _process(delta: float) -> void:
	_t += delta
	_way += SPEED * delta
	var whole := reach * 2.0
	var end := smoothstep(whole, whole + LONG, _way)
	var tip := _at(minf(_way, whole))
	var pts: Array[Vector3] = []
	var n := 34
	var out := minf(LONG * big, _way)             # as much of it as has come out
	for i in n + 1:
		pts.append(_at(clampf(_way - out * i / n, 0.0, whole)))
	_draw(pts, 1.0 - end)
	var cam := get_viewport().get_camera_3d()
	var dir := tip - _at(minf(_way, whole) - 0.5)
	if cam and dir.length() > 0.001:
		var x := (dir - cam.global_basis.z * dir.dot(cam.global_basis.z)).normalized()
		var y := cam.global_basis.z.cross(x)
		if y.dot(cam.global_basis.y) < 0.0:
			y = -y
		_head.global_basis = Basis(x, y, cam.global_basis.z)
		_head.global_position = tip + x * 0.55 * big + cam.global_basis.z * 0.3
	(_head.mesh.material as StandardMaterial3D).albedo_color.a = 1.0 - end
	_light.global_position = tip
	_light.light_energy = 3.4 * (1.0 - end) * float(fight.world.gleam)
	if _way < whole:
		_spark -= delta
		if _spark <= 0.0:
			_spark = 0.08
			Fx.burst(fight.world, tip, Color(0.5, 1.9, 1.5), 7, 2.5, 0.6, 0.05, Vector3.UP, 180, 0.0)
		for f in fight.foes.duplicate():
			if not is_instance_valid(f) or f.dead or _t - float(_last.get(f, -9.0)) < 0.26:
				continue
			var d := Vector2(f.position.x - tip.x, f.position.z - tip.z)
			if d.length() < 1.75 * big + float(f.data.radius):
				_last[f] = _t
				if fight.strike(f, power, 0.0, true):
					var flat := Vector3(dir.x, 0, dir.z).normalized()
					f.push += (flat * 5.0 + (tip - f.position) * Vector3(1, 0, 1) * 1.5) * (0.35 if f.data.get("boss", false) else 1.0)
					fight.shake(0.06)
		for o in fight.orbs.duplicate():
			if o.position.distance_to(tip) < 1.8 * big:
				o.burst()
	if end >= 1.0:
		queue_free()


func _draw(pts: Array[Vector3], a: float) -> void:
	_body.clear_surfaces()
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	_mat.set_shader_parameter("power", a)
	_body.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	var n := pts.size()
	for i in n:
		var d := pts[maxi(0, i - 1)] - pts[mini(n - 1, i + 1)]
		var s := d.cross(cam.global_basis.z)
		s = s.normalized() if s.length() > 0.0001 else Vector3.UP
		var u := float(i) / (n - 1)
		var w := 0.40 * big * (0.75 + 0.25 * sin(minf(1.0, u * 4.0) * PI * 0.5)) * pow(1.0 - u, 0.55)
		_body.surface_set_color(Color(1, 1, 1, 1.0 - u * 0.6))
		_body.surface_set_uv(Vector2(u * LONG, 0))
		_body.surface_add_vertex(pts[i] - s * w)
		_body.surface_set_color(Color(1, 1, 1, 1.0 - u * 0.6))
		_body.surface_set_uv(Vector2(u * LONG, 1))
		_body.surface_add_vertex(pts[i] + s * w)
	_body.surface_end()
