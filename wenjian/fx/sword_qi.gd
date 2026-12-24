class_name SwordQi
extends Node3D
## A crescent of sword light that leaves the blade and skims over the stone.

const REACH := 6.5
const SPEED := 15.0

var heading := 0.0
var fight: Fight
var power := 0.7
var push := 1.6
var big := 1.0
var heavy := false
var fire := 0.0             # seconds of burning it leaves
var _hit: Array = []
var gone := 0.0
var _mat: ShaderMaterial
var _light: OmniLight3D


func _ready() -> void:
	rotation.y = heading
	scale = Vector3.ONE * big
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://qi.gdshader")
	_mat.set_shader_parameter("streak", load("res://art/streak.png"))
	if fire > 0.0:
		_mat.set_shader_parameter("tint", Vector3(0.75, 0.20, 0.04))
		_mat.set_shader_parameter("edge_tint", Vector3(1.5, 0.80, 0.30))
	for k in 2:
		var q := QuadMesh.new()
		q.size = Vector2(2.5, 2.2) * (1.0 if k == 0 else 0.82)
		var m := MeshInstance3D.new()
		m.mesh = q
		m.material_override = _mat
		# the quad lies down, its top edge toward +Z, tipped a little like a real cut
		m.basis = Basis(Vector3.UP, PI) * Basis(Vector3.RIGHT, -PI / 2.0)
		m.rotate_object_local(Vector3.UP, 0.30 if k == 0 else -0.12)
		m.position = Vector3(0, 0.05 * k, -0.2 * k)
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)
	_light = OmniLight3D.new()
	_light.light_color = Color(0.35, 0.86, 1.0) if fire <= 0.0 else Color(1.0, 0.45, 0.15)
	_light.omni_range = 3.6
	_light.light_volumetric_fog_energy = 0.3
	add_child(_light)


func _process(delta: float) -> void:
	gone += SPEED * delta
	position += Vector3(sin(heading), 0, cos(heading)) * SPEED * delta
	var u := clampf(gone / (REACH * big), 0.0, 1.0)
	if fight:
		for f in fight.foes.duplicate():
			if f in _hit or not is_instance_valid(f):
				continue
			if Vector2(f.position.x - position.x, f.position.z - position.z).length() < 0.95 * big + float(f.data.radius):
				_hit.append(f)
				if fight.strike(f, power, push, heavy) and fire > 0.0:
					f.burn(fire)
		for o in fight.orbs.duplicate():
			if o.position.distance_to(position) < 1.1 * big:
				o.burst()
	_mat.set_shader_parameter("life", u)
	_light.light_energy = 3.0 * (1.0 - u) * (float(get_parent().gleam) if get_parent() is Stage else 1.0)
	if u >= 1.0:
		queue_free()
