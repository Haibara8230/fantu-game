class_name Critter
extends Node3D
## Hens, a cat, a dog, ducks. Nobody can talk to them. They have small plans of their own and keep out from underfoot.

## height in metres, yaw of the model, speed walking and running, four legs, height of the hips
const KINDS := {
	"hen": [0.42, 0.0, 0.42, 2.3, false, 0.30],
	"cat": [0.46, 0.0, 0.0, 0.0, true, 0.0],
	"dog": [0.66, 0.0, 1.25, 3.0, true, 0.40],
	"duck": [0.36, 0.0, 0.32, 0.9, false, 0.0]}

var kind := ""
var world: Node3D
var home := Vector3.ZERO
var reach := 1.6
var round_: Array = []           # a dog has a round, like people
var friend: Node3D               # or somebody it keeps close to
var _mesh: MeshInstance3D
var _mat: ShaderMaterial
var _goal := Vector3.ZERO
var _wait := 0.0
var _walk := 0.0
var _pace := 0.0
var _dip := 0.0
var _to := 0
var _t := randf() * 50.0
var _fright := 0.0


static func put(w: Node3D, kind_: String, at: Vector3, reach_ := 1.6) -> Critter:
	var c := Critter.new()
	c.kind = kind_
	c.world = w
	c.home = at
	c.reach = reach_
	c._goal = at
	w.add_child(c)
	c.global_position = at
	c.rotation.y = randf() * TAU
	c._dress()
	return c


func _dress() -> void:
	var path := "res://art/people/%s.glb" % kind
	if not ResourceLoader.exists(path):
		return
	var src := (load(path) as PackedScene).instantiate()
	var from := src.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	var box := from.mesh.get_aabb()
	var was := from.get_active_material(0) as StandardMaterial3D
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://fx/sway.gdshader")
	for q: Array in [["cloth", was.albedo_texture], ["bumps", was.normal_texture], ["low", box.position.y], ["tall", box.size.y], ["beat", _t],
			["mid", Vector2(box.get_center().x, box.get_center().z)], ["turn", KINDS[kind][1]], ["four", 1.0 if KINDS[kind][4] else 0.0], ["hip", KINDS[kind][5]], ["arm", 9.0]]:
		_mat.set_shader_parameter(q[0], q[1])
	if kind == "dog":
		_mat.set_shader_parameter("tint", Color(0.80, 0.78, 0.74))
	var k: float = KINDS[kind][0] / box.size.y
	_mesh = MeshInstance3D.new()
	_mesh.mesh = from.mesh
	_mesh.scale = Vector3.ONE * k
	_mesh.position.y = -box.position.y * k
	_mesh.material_override = _mat
	add_child(_mesh)
	src.free()


func _process(delta: float) -> void:
	if _mesh == null:
		return
	_t += delta
	var h: Vector3 = world.hero.global_position - global_position
	h.y = 0.0
	match kind:
		"cat":
			# it only turns its whole attention to whoever comes near
			if h.length() < 3.0:
				rotation.y = lerp_angle(rotation.y, atan2(h.x, h.z), 1.0 - exp(-delta * 2.0))
			return
		"duck":
			position.y = home.y + 0.012 * sin(_t * 1.7)
			_mesh.rotation = Vector3(0.05 * sin(_t * 1.3), 0, 0.05 * sin(_t * 1.9))
	if kind == "hen" and h.length() < 1.5 and _fright <= 0.0:
		_fright = 0.9
		_wait = 0.0
		_goal = global_position - h.normalized().rotated(Vector3.UP, randf_range(-0.7, 0.7)) * 2.2
		if (_goal - home).length() > reach * 2.0:
			_goal = home + (_goal - home).normalized().rotated(Vector3.UP, 1.4) * reach
		_goal.y = home.y
	_fright -= delta
	if is_instance_valid(friend):
		var off := friend.global_position - global_position
		off.y = 0.0
		if off.length() > 2.8:
			_goal = friend.global_position - off.normalized() * 1.5
			_goal.y = home.y
			_wait = 0.0
			_fright = 0.1 if off.length() > 5.0 else 0.0
	var d := _goal - global_position
	d.y = 0.0
	var go := _wait <= 0.0
	if not go:
		_wait -= delta
	elif d.length() < 0.12:
		go = false
		if is_instance_valid(friend):
			_goal = global_position
			_wait = 0.4
		elif kind == "dog" and not round_.is_empty():
			_wait = float(round_[_to][1])
			_to = (_to + 1) % round_.size()
			_goal = round_[_to][0]
		else:
			_wait = randf_range(1.4, 5.0)
			_goal = home + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * reach
	_walk = move_toward(_walk, 1.0 if go else 0.0, delta * 5.0)
	var quick: float = KINDS[kind][3] if _fright > 0.0 else KINDS[kind][2]
	if go:
		var step := d.normalized() * minf(quick * delta, d.length())
		global_position += step
		rotation.y = lerp_angle(rotation.y, atan2(d.x, d.z), 1.0 - exp(-delta * (9.0 if _fright > 0.0 else 4.0)))
	_pace = fposmod(_pace + quick * delta / (1.1 * float(KINDS[kind][0])) * TAU, TAU)
	if kind == "duck":
		return
	_mat.set_shader_parameter("walk", _walk)
	_mat.set_shader_parameter("pace", _pace)
	if kind == "hen":
		# peck, peck, look up
		var peck := 0.0
		if not go and _wait > 0.6:
			peck = 0.75 * maxf(0.0, sin(_t * 9.0)) * smoothstep(-0.1, 0.3, sin(_t * 1.7))
		_dip = lerpf(_dip, peck, 1.0 - exp(-delta * 22.0))
		_mesh.rotation.x = _dip
