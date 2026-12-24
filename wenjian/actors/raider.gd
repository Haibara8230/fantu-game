class_name Raider
extends Duelist
## 血衣人. One of those who came that night. Two quick cuts, a long thrust; no guard, and no name.


func _dress(mi: MeshInstance3D) -> void:
	steel = Color(1.0, 0.10, 0.06)
	super(mi)
	mat.set_shader_parameter("tint", Vector3(1.0, 0.85, 0.85))
	mat.set_shader_parameter("edge", Vector3(0.20, 0.03, 0.02))
	mat.set_shader_parameter("ember", Color(1.0, 0.08, 0.04))


func _choose(far: float) -> void:
	if far > 3.4 or randf() < 0.22:
		_thrust()
	else:
		_n = 0
		_cut()


func _rest(a: float, b: float) -> void:
	super(a + 0.7, b + 1.5)
