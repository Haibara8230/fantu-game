class_name Giant
extends Node3D
## 天外一剑: one sword, very large, that comes down slowly and all at once.

const WAIT := 0.85

var fight: Fight
var radius := 2.7
var power := 9.0
var _t := 0.0
var _done := false
var _blade: Node3D
var _mat: StandardMaterial3D
var _body: MeshInstance3D


func _ready() -> void:
	_blade = _sword()
	fight.world.add_child(_blade)
	_blade.global_position = global_position + Vector3(-2.2, 15.0, -3.0)
	_blade.rotation = Vector3(0.05, 0.5, 0.06)
	Fx.warn(fight.world, global_position, Vector2.ONE * radius * 2.0, WAIT, false, 0.0, Color(0.95, 0.70, 0.22))
	fight.snd.play("bell", -2.0, 0.6)


## The iron sword of the terrace, four metres of it, lit from within.
func _sword() -> Node3D:
	var root := (load("res://art/props/sword1.glb") as PackedScene).instantiate()
	var was := root.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	_body = MeshInstance3D.new()
	_body.mesh = was.mesh
	_mat = (was.get_active_material(0) as StandardMaterial3D).duplicate()
	_mat.albedo_color = Color(1.5, 1.25, 0.85)
	_mat.emission_enabled = true
	_mat.emission = Color(1.0, 0.66, 0.24)
	_mat.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	_mat.emission_texture = _mat.albedo_texture
	_mat.emission_energy_multiplier = 3.0
	_mat.rim_enabled = true
	_mat.rim = 1.0
	_body.set_surface_override_material(0, _mat)
	root.free()
	var box := _body.mesh.get_aabb()
	var k := 4.3 / box.size.y
	_body.scale = Vector3.ONE * k
	_body.position = -Vector3(box.get_center().x, box.position.y, box.get_center().z) * k
	var hold := Node3D.new()
	hold.add_child(_body)
	return hold


func _process(delta: float) -> void:
	_t += delta
	var u := clampf(_t / WAIT, 0.0, 1.0)
	if not _done:
		# hangs, then drops
		var y := lerpf(15.0, 8.5, smoothstep(0.0, 0.6, u)) if u < 0.72 else lerpf(8.5, 0.0, pow((u - 0.72) / 0.28, 2.0))
		_blade.global_position = global_position + Vector3(-2.2, 0, -3.0) * (y / 15.0) + Vector3(0, y - 0.5, 0)
	if u >= 1.0 and not _done:
		_done = true
		fight.around(global_position, radius, power, 5.0)
		var n := Nova.at(fight, global_position, radius * 2.1, power * 0.22, 6.0)
		n.seconds = 0.45
		n.tint = Color(0.75, 0.42, 0.10)
		n.edge = Color(1.4, 1.1, 0.6)
		for i in 9:
			var a := TAU * i / 9.0 + 0.2
			var at := global_position + Vector3(sin(a), 0, cos(a)) * radius * 0.72
			Fx.burst(fight.world, at, Color(2.2, 1.5, 0.6), 14, 7.0, 0.7, 0.07, Vector3(sin(a) * 0.5, 1, cos(a) * 0.5), 22, -9.0)
		Fx.burst(fight.world, global_position + Vector3(0, 0.3, 0), Color(2.6, 2.0, 1.0), 90, 10.0, 0.9, 0.09, Vector3.UP, 75, -8.0)
		Fx.dust(fight.world, global_position, 22, 1.6, 4.5)
		Fx.light(fight.world, global_position, Color(1.0, 0.78, 0.35), 11.0, 10.0, 0.6)
		fight.snd.play("boom", 2.0, 0.6)
		fight.snd.play("rock", 0.0, 0.6)
		fight.shake(0.34)
		fight.stop(0.09)
		var body := _body
		var mat := _mat
		var t := _blade.create_tween()
		t.tween_property(mat, "emission_energy_multiplier", 1.2, 0.5).from(9.0)
		t.tween_interval(0.5)
		t.tween_property(body, "transparency", 1.0, 0.7)
		t.tween_callback(_blade.queue_free)
	if _t > WAIT + 0.2:
		queue_free()


func _exit_tree() -> void:
	if not _done and is_instance_valid(_blade):
		_blade.queue_free()
