class_name Still
extends Foe
## Something that is struck but never moves or strikes: a locked stand of lamps, a flame that feeds the old man.

var _home := Vector3.INF
var _light: OmniLight3D
var _mesh: MeshInstance3D


func _ready() -> void:
	body = Node3D.new()
	add_child(body)
	anim = AnimationPlayer.new()
	add_child(anim)
	mat = ShaderMaterial.new()
	mat.shader = load("res://fx/foe.gdshader")
	mat.set_shader_parameter("noise", Fx.noise())
	var src := (load("res://art/%s.glb" % data.model) as PackedScene).instantiate()
	var from := src.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	var box := from.mesh.get_aabb()
	var k: float = data.tall / box.size.y
	_mesh = MeshInstance3D.new()
	_mesh.mesh = from.mesh
	_mesh.scale = Vector3.ONE * k
	_mesh.position = -Vector3(box.get_center().x, box.position.y, box.get_center().z) * k
	paint(_mesh)
	mat.set_shader_parameter("coal", 5.0)
	mat.set_shader_parameter("flash_colour", Color(0.45, 0.30, 0.16))
	mat.set_shader_parameter("ember", Color(1.0, 0.40, 0.08))
	_mesh.set_surface_override_material(0, mat)
	body.add_child(_mesh)
	src.free()
	_light = OmniLight3D.new()
	_light.light_color = Color(1.0, 0.58, 0.24)
	_light.omni_range = 4.6
	_light.position = Vector3(0, float(data.tall) * 0.75, 0.5)
	add_child(_light)
	facing = 0.0
	_gone = 0.0 if kind == "lock" else 1.0
	go("stand")


func _process(delta: float) -> void:
	if _home == Vector3.INF:
		_home = position
	super(delta)
	position = _home
	push = Vector3.ZERO
	_light.light_energy = 0.0 if dead else (1.5 + 0.25 * sin(t * 9.0 + _home.x)) * maxf(0.5, float(fight.world.gleam))


func _stagger() -> void:
	pass


func _die(away: Vector3) -> void:
	super(away)
	Fx.burst(fight.world, chest(), Color(2.6, 1.2, 0.3), 50, 4.6, 0.9, 0.07, Vector3.UP, 110, -7.0)
	fight.snd.play("clang", 2.0, 0.6)
	fight.snd.play("shard", -2.0, 0.7)
