class_name Person
extends Node3D
## Someone to talk to. The figure is one solid piece; breathing and turning are done by the shader and the body's yaw.

var who := ""
var world: Node3D
var body: Node3D
var home := 0.0            # where the face points when nobody is near
var _mat: ShaderMaterial

const LIKE := {"sweeper": "taoist"}        # the same face under another name


static func make(w: Node3D, id: String, at: Vector3, tall: float, face := 0.0) -> Person:
	var p := Person.new()
	p.who = id
	p.world = w
	p.home = deg_to_rad(face)
	w.add_child(p)
	p.global_position = at
	if ResourceLoader.exists("res://art/%s.glb" % id) and id in Book.FOES and id != "elder":
		p._live(tall)
	elif ResourceLoader.exists("res://art/people/%s.glb" % LIKE.get(id, id)):
		p._dress(tall)
	else:
		p.body = Node3D.new()
		p.add_child(p.body)
	return p


## A figure with limbs: it stands and breathes by its own clip.
func _live(tall: float) -> void:
	body = Node3D.new()
	add_child(body)
	var g := (load("res://art/%s.glb" % who) as PackedScene).instantiate() as Node3D
	body.add_child(g)
	var m := g.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	m.layers = 3
	g.scale = Vector3.ONE * tall / m.mesh.get_aabb().size.y
	var an: AnimationPlayer = g.find_children("*", "AnimationPlayer", true, false)[0]
	an.get_animation("idle").loop_mode = Animation.LOOP_LINEAR
	an.play("idle")
	body.rotation.y = home


func _dress(tall: float) -> void:
	var src := (load("res://art/people/%s.glb" % LIKE.get(who, who)) as PackedScene).instantiate()
	var from := src.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	var box := from.mesh.get_aabb()
	var k := tall / box.size.y
	body = Node3D.new()
	add_child(body)
	var m := MeshInstance3D.new()
	m.mesh = from.mesh
	m.scale = Vector3.ONE * k
	m.position = -Vector3(box.get_center().x, box.position.y, box.get_center().z) * k
	m.rotation.y = 0.0
	var was := from.get_active_material(0) as StandardMaterial3D
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://fx/sway.gdshader")
	_mat.set_shader_parameter("cloth", was.albedo_texture)
	_mat.set_shader_parameter("bumps", was.normal_texture)
	_mat.set_shader_parameter("low", box.position.y)
	_mat.set_shader_parameter("tall", box.size.y)
	_mat.set_shader_parameter("beat", randf() * TAU)
	m.material_override = _mat
	m.layers = 3
	body.add_child(m)
	src.free()
	body.rotation.y = home


func _process(delta: float) -> void:
	var d: Vector3 = world.hero.global_position - global_position
	var want := atan2(d.x, d.z) if d.length() < 2.8 else home
	body.rotation.y = lerp_angle(body.rotation.y, want, 1.0 - exp(-delta * 4.0))
