class_name Nova
extends Node3D
## A ring that runs outward from a point and strikes each foe once as it passes.

var fight: Fight
var radius := 4.0
var seconds := 0.32
var power := 1.0
var push := 4.0
var chill := 0.0
var fire := 0.0
var dull := 0.0             # seconds during which whoever it touched strikes weaker
var empty := false          # only to be seen
var tint := Color(0.10, 0.55, 0.75)
var edge := Color(0.7, 1.0, 1.1)
var _t := 0.0
var _hit: Array = []
var _mat: ShaderMaterial


static func at(f: Fight, where: Vector3, r: float, pow_: float, push_: float) -> Nova:
	var n := Nova.new()
	n.fight = f
	n.radius = r
	n.power = pow_
	n.push = push_
	n.position = Vector3(where.x, 0.0, where.z)
	f.world.add_child.call_deferred(n)
	return n


func _ready() -> void:
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://fx/nova.gdshader")
	_mat.set_shader_parameter("noise", Fx.noise())
	_mat.set_shader_parameter("tint", Vector3(tint.r, tint.g, tint.b))
	_mat.set_shader_parameter("edge", Vector3(edge.r, edge.g, edge.b))
	for k in 2:
		var p := PlaneMesh.new()
		p.size = Vector2.ONE * radius * 2.0 * (1.0 if k == 0 else 0.94)
		var m := MeshInstance3D.new()
		m.mesh = p
		m.material_override = _mat
		m.position.y = 0.05 if k == 0 else 0.30
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)
	Fx.light(fight.world, global_position + Vector3(0, 0.6, 0), Color(tint.r, tint.g, tint.b) * 3.0, 3.0, radius * 1.4, seconds * 1.6)


func _process(delta: float) -> void:
	_t += delta
	var u := clampf(_t / seconds, 0.0, 1.0)
	var r := 1.0 - (1.0 - u) * (1.0 - u)
	_mat.set_shader_parameter("grow", r)
	_mat.set_shader_parameter("fade", 1.0 - smoothstep(seconds, seconds * 1.8, _t))
	if _t < seconds * 1.1 and not empty:
		for f in fight.foes.duplicate():
			if f in _hit or not is_instance_valid(f) or f.dead:
				continue
			if Vector2(f.position.x - position.x, f.position.z - position.z).length() < radius * r + float(f.data.radius):
				_hit.append(f)
				if fight.strike(f, power, push, true, position):
					f.chill = maxf(f.chill, chill)
					f.dull = maxf(f.dull, dull)
					if fire > 0.0:
						f.burn(fire)
		for o in fight.orbs.duplicate():
			if o.position.distance_to(position) < radius * r:
				o.burst()
	if _t > seconds * 1.8:
		queue_free()
