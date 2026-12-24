class_name Mirror
extends SubViewport
## A second camera under the water that looks up at the same world. What it sees goes to `on` as the texture "glass".
## Whatever lies on layer 20 (the water itself) is left out.

const WATER := 1 << 19

var _eye: Camera3D
var _world: Node3D
var _level := 0.0
var only_near := Vector3.INF     # the water is small: look only while the camera's middle is close to it
var reach := 15.0


## `level`: how high the water lies.
static func under(w: Node3D, on: ShaderMaterial, level := 0.0, share := 0.5) -> Mirror:
	var m := Mirror.new()
	m._world = w
	m._level = level
	m.transparent_bg = true
	m.msaa_3d = Viewport.MSAA_DISABLED
	m.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	m.set_meta("share", share)
	w.add_child(m)
	on.set_shader_parameter("glass", m.get_texture())
	on.set_shader_parameter("clear", 1.0)
	return m


func _ready() -> void:
	_eye = Camera3D.new()
	_eye.cull_mask = 0xFFFFF & ~WATER
	# its own plain air: no fog, no glow, a clear background, or the picture would hide the sky in the water
	var e := Environment.new()
	e.background_mode = Environment.BG_CLEAR_COLOR
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_eye.environment = e
	add_child(_eye)
	process_priority = 100


func _process(_delta: float) -> void:
	var c := _world.get_viewport().get_camera_3d()
	if c == null:
		return
	if only_near != Vector3.INF:
		var f: Vector3 = _world.focus
		var on := Vector2(f.x - only_near.x, f.z - only_near.z).length() < reach
		render_target_update_mode = SubViewport.UPDATE_ALWAYS if on else SubViewport.UPDATE_DISABLED
		if not on:
			return
	var full := Vector2(_world.get_viewport().get_visible_rect().size)
	var s := Vector2i(full * float(get_meta("share")))
	if size != s:
		size = s
	_eye.fov = c.fov
	_eye.near = 0.5
	_eye.far = 70.0
	var p := c.global_position
	var b := c.global_basis
	# the whole world is turned over at the water; the picture comes out upside down and the shader turns it back
	_eye.global_transform = Transform3D(Basis(Vector3(b.x.x, -b.x.y, b.x.z), -Vector3(b.y.x, -b.y.y, b.y.z), Vector3(b.z.x, -b.z.y, b.z.z)), Vector3(p.x, 2.0 * _level - p.y, p.z))
	var e: Environment = _world.env
	_eye.environment.ambient_light_color = e.ambient_light_color
	_eye.environment.ambient_light_energy = e.ambient_light_energy
