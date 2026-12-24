class_name Umbrella
extends Node3D
## A white oiled-paper umbrella, much mended. The node's origin is where the hand holds it.

const R := 0.78
const RIBS := 20
const TOP := 0.92

var black := false          # the other one: new, and nobody ever had to mend it
var _glow: OmniLight3D


func _ready() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in RIBS:
		for r in 4:
			var q := []
			for c: Vector2 in [Vector2(i, r), Vector2(i + 1, r), Vector2(i + 1, r + 1), Vector2(i, r + 1)]:
				var a := TAU * c.x / RIBS
				var u := c.y / 4.0
				# paper sags a little between ribs and droops at the rim
				var p := Vector3(sin(a) * u * R, TOP - 0.30 * pow(u, 1.35), cos(a) * u * R)
				q.append([p, Vector2(0.5 + 0.49 * u * sin(a), 0.5 + 0.49 * u * cos(a))])
			for k: int in [0, 2, 1, 0, 3, 2]:
				st.set_uv(q[k][1])
				st.add_vertex(q[k][0])
	st.generate_normals()
	var paper := StandardMaterial3D.new()
	if black:
		paper.albedo_color = Color(0.022, 0.024, 0.032)
	else:
		paper.albedo_texture = load("res://art/umbrella_c.png")
	paper.cull_mode = BaseMaterial3D.CULL_DISABLED
	paper.roughness = 0.35 if black else 0.7
	paper.backlight_enabled = not black
	paper.backlight = Color(0.35, 0.34, 0.30)
	var m := MeshInstance3D.new()
	m.mesh = st.commit()
	m.material_override = paper
	add_child(m)
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.09, 0.07, 0.06) if black else Color(0.42, 0.29, 0.15)
	wood.roughness = 0.6
	_stick(Vector3(0, -0.32, 0), Vector3(0, TOP + 0.05, 0), 0.014, wood)
	for i in RIBS:
		var a := TAU * i / RIBS
		_stick(Vector3(0, TOP - 0.36, 0), Vector3(sin(a) * R * 0.55, TOP - 0.145, cos(a) * R * 0.55), 0.004, wood)
	_glow = OmniLight3D.new()
	_glow.light_color = Color(0.75, 1.0, 0.88)
	_glow.light_energy = 0.0
	_glow.omni_range = 3.2
	_glow.position.y = 0.4
	add_child(_glow)


func _stick(a: Vector3, b: Vector3, r: float, mat: Material) -> void:
	var c := CylinderMesh.new()
	c.top_radius = r
	c.bottom_radius = r
	c.height = a.distance_to(b)
	c.radial_segments = 6
	var m := MeshInstance3D.new()
	m.mesh = c
	m.material_override = mat
	add_child(m)
	m.position = (a + b) * 0.5
	var y := (b - a).normalized()
	var x := y.cross(Vector3.FORWARD if absf(y.z) < 0.9 else Vector3.RIGHT).normalized()
	m.basis = Basis(x, y, x.cross(y))


func shine(on: bool) -> void:
	create_tween().tween_property(_glow, "light_energy", 1.2 if on else 0.0, 0.4)
