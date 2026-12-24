class_name Person
extends Node3D
## Someone to talk to. The figure is one solid piece; breathing and turning are done by the shader and the body's yaw.

var who := ""
var world: Node3D
var body: Node3D
var home := 0.0            # where the face points when nobody is near
var tall := 1.7
var _mat: ShaderMaterial
var _was := Vector3.INF     # where he stood a moment ago: whoever is moved by the story also moves his legs
var _walk := 0.0
var _pace := 0.0
var _skin: ShaderMaterial

const LIKE := {"sweeper": "taoist", "oldtao": "taoist", "mom": "liu", "knock": "man", "servant": "granny", "queue": "xiaoman", "redpaper": "elder", "guest": "zu", "dust": "hero", "walker": "man", "w2": "liu", "w3": "granny"}        # the same face under another name
const PAPER := ["mom", "knock", "servant", "redpaper"]      # they came back, and are made of paper


static func make(w: Node3D, id: String, at: Vector3, tall: float, face := 0.0) -> Person:
	var p := Person.new()
	p.who = id
	p.world = w
	p.home = deg_to_rad(face)
	w.add_child(p)
	p.global_position = at
	if ResourceLoader.exists("res://art/%s.glb" % LIKE.get(id, id)):
		p._live(tall)
	elif ResourceLoader.exists("res://art/people/%s.glb" % LIKE.get(id, id)):
		p._dress(tall)
	else:
		p.body = Node3D.new()
		p.add_child(p.body)
	if id in PAPER:
		p.pale()
	return p


## A figure with limbs: it stands and breathes by its own clip.
func _live(tall: float) -> void:
	body = Node3D.new()
	add_child(body)
	var g := (load("res://art/%s.glb" % LIKE.get(who, who)) as PackedScene).instantiate() as Node3D
	body.add_child(g)
	var m := g.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	m.layers = 3
	g.scale = Vector3.ONE * tall / m.mesh.get_aabb().size.y
	var an: AnimationPlayer = g.find_children("*", "AnimationPlayer", true, false)[0]
	an.get_animation("idle").loop_mode = Animation.LOOP_LINEAR
	an.play("idle")
	an.seek(randf() * 2.0)
	body.rotation.y = home
	if LIKE.get(who, who) == "elder" or who == "father":
		_skin = ShaderMaterial.new()
		_skin.shader = load("res://fx/foe.gdshader")
		_skin.set_shader_parameter("noise", Fx.noise())
		_skin.set_shader_parameter("grain", 0.12)
		if who == "father":
			var was := m.mesh.surface_get_material(0) as StandardMaterial3D
			_skin.set_shader_parameter("painted", 1.0)
			_skin.set_shader_parameter("cloth", was.albedo_texture)
			_skin.set_shader_parameter("bumps", was.normal_texture)
			_skin.set_shader_parameter("grain", 0.0)
			_skin.set_shader_parameter("ember", Color(1.0, 0.45, 0.10))
		elif who == "redpaper":
			_skin.set_shader_parameter("tint", Vector3(2.4, 2.1, 2.0))
		m.set_surface_override_material(0, _skin)


## Turns a figure into one made of paper: white, a little lit from within, without a shadow.
func pale() -> void:
	if _mat:
		_mat.set_shader_parameter("paper", 1.0)
	for m: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Someone whose shadow is gone.
func shadeless() -> void:
	for m: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Only for those with a skin: how much of him is burning, how much has gone.
func scorch(heat: float, gone: float) -> void:
	_skin.set_shader_parameter("heat", heat)
	_skin.set_shader_parameter("gone", gone)


func _dress(tall_: float) -> void:
	tall = tall_
	var src := (load("res://art/people/%s.glb" % LIKE.get(who, who)) as PackedScene).instantiate()
	var from := src.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	var box := from.mesh.get_aabb()
	var k := tall / box.size.y
	body = Node3D.new()
	add_child(body)
	var m := MeshInstance3D.new()
	m.mesh = from.mesh
	m.scale = Vector3.ONE * k
	m.position = -Vector3(0, box.position.y, 0) * k
	m.rotation.y = 0.0
	var was := from.get_active_material(0) as StandardMaterial3D
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://fx/sway.gdshader")
	_mat.set_shader_parameter("cloth", was.albedo_texture)
	_mat.set_shader_parameter("bumps", was.normal_texture)
	_mat.set_shader_parameter("low", box.position.y)
	_mat.set_shader_parameter("tall", box.size.y)
	_mat.set_shader_parameter("beat", randf() * TAU)
	_mat.set_shader_parameter("mid", Vector2(box.get_center().x, box.get_center().z))
	m.material_override = _mat
	m.layers = 3
	body.add_child(m)
	src.free()
	body.rotation.y = home


## Legs follow the way that was covered.
func _tread(delta: float) -> void:
	if _mat == null or delta <= 0.0:
		return
	var way := 0.0 if _was == Vector3.INF else Vector2(global_position.x - _was.x, global_position.z - _was.z).length()
	_was = global_position
	if way > 0.5:
		way = 0.0                # put somewhere else, not walked
	if way < 0.0001 and _walk < 0.001:
		return
	_walk = move_toward(_walk, clampf(way / delta / 0.6, 0.0, 1.0), delta * 4.0)
	_pace = fposmod(_pace + way / (0.78 * tall) * TAU, TAU)
	_mat.set_shader_parameter("walk", _walk)
	_mat.set_shader_parameter("pace", _pace)


func _process(delta: float) -> void:
	_tread(delta)
	var d: Vector3 = world.hero.global_position - global_position
	var want := atan2(d.x, d.z) if d.length() < 2.8 else home
	body.rotation.y = lerp_angle(body.rotation.y, want, 1.0 - exp(-delta * 4.0))
