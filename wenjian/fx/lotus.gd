class_name Lotus
extends Node3D
## 火莲诀: a bud on the ground opens, and everything over it is thrown up in flames.

const OPEN := 0.55

static var _leaf: ArrayMesh

var fight: Fight
var radius := 2.3
var power := 2.6
var _t := 0.0
var _done := false
var _mat: ShaderMaterial
var _petals: Array = []     # [node, ring]


func _ready() -> void:
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://fx/petal.gdshader")
	for ring in 3:
		var n: int = [7, 9, 11][ring]
		for i in n:
			var hold := Node3D.new()
			hold.rotation.y = TAU * (i + 0.5 * (ring % 2)) / n
			var tip := MeshInstance3D.new()
			tip.mesh = _petal()
			tip.material_override = _mat
			tip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			tip.scale = Vector3.ONE * radius * [0.46, 0.60, 0.72][ring]
			hold.add_child(tip)
			add_child(hold)
			_petals.append([tip, ring])
	Fx.warn(fight.world, global_position, Vector2.ONE * radius * 2.0, OPEN, false, 0.0, Color(1.0, 0.36, 0.08))
	Fx.light(fight.world, global_position, Color(1.0, 0.45, 0.12), 2.6, 4.5, OPEN + 0.5)


static func _petal() -> ArrayMesh:
	if _leaf:
		return _leaf
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows := 8
	for i in rows:
		for side: float in [-1.0, 1.0]:
			var q: Array = []
			for k in [i, i + 1]:
				var u := float(k) / rows
				var wide := 0.30 * pow(sin(PI * pow(u, 0.72)), 0.8) if k < rows else 0.0
				var mid := Vector3(0, 0.30 * u * u, u)
				q.append([mid, Color(u, 0, 0)])
				q.append([mid + Vector3(side * wide, 0.10 * sin(PI * u), 0), Color(u, 1, 0)])
			for v: int in [0, 1, 3, 0, 3, 2]:
				st.set_color(q[v][1])
				st.add_vertex(q[v][0])
	_leaf = st.commit()
	return _leaf


func _process(delta: float) -> void:
	_t += delta
	var u := smoothstep(0.0, OPEN, _t)
	for q: Array in _petals:
		var ring: int = q[1]
		# from a closed bud to flat, the outer ring first
		var open := clampf(u * 1.35 - 0.15 * (2 - ring), 0.0, 1.0)
		(q[0] as Node3D).rotation.x = lerpf(-1.45, -0.95 + 0.38 * ring, open * open)
	scale = Vector3.ONE * (0.25 + 0.75 * u + (0.35 * smoothstep(OPEN, OPEN + 0.35, _t)))
	_mat.set_shader_parameter("power", (0.4 + 0.6 * u) * (1.0 - smoothstep(OPEN + 0.10, OPEN + 0.50, _t)) + (1.6 * (1.0 - smoothstep(OPEN, OPEN + 0.22, _t)) if _done else 0.0))
	if _t > OPEN and not _done:
		_done = true
		for f in fight.foes.duplicate():
			if is_instance_valid(f) and not f.dead and Vector2(f.position.x - global_position.x, f.position.z - global_position.z).length() < radius + float(f.data.radius):
				if fight.strike(f, power, 3.0, true, global_position):
					f.burn(4.0)
		Fx.burst(fight.world, global_position + Vector3(0, 0.3, 0), Color(2.6, 0.9, 0.2), 70, 8.0, 0.8, 0.09, Vector3.UP, 60, -4.0)
		Fx.burst(fight.world, global_position + Vector3(0, 0.2, 0), Color(1.6, 0.35, 0.08), 36, 3.0, 1.5, 0.05, Vector3.UP, 40, 1.5)
		Fx.light(fight.world, global_position, Color(1.0, 0.45, 0.12), 7.0, 6.0, 0.45)
		Fx.dust(fight.world, global_position, 10, 1.0, 2.6)
		fight.snd.play("boom", -6.0, 1.1)
		fight.shake(0.12)
	if _t > OPEN + 0.7:
		queue_free()
