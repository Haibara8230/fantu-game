class_name Hero
extends Node3D
## 沈砚. WASD / arrows to run, J or left mouse to strike, space to slip away.

const LIFE := 0.24
const SPEED := 3.63      # the pace the run was captured at, so the feet hold the ground

var world: Node3D
var body: Node3D
var anim: AnimationPlayer
var skel: Skeleton3D
var facing := 0.6
var script_dir := Vector3.INF   # set by the capture script instead of keys
var busy := 0.0
var combo := 0
var slip := Vector3.ZERO
var _trail: ImmediateMesh
var _hist: Array = []
var _glow: OmniLight3D
var _vel := 0.0
var _was := false
var _wave_in := 0.0


func _ready() -> void:
	body = (load("res://art/hero.glb") as PackedScene).instantiate()
	add_child(body)
	anim = body.find_children("*", "AnimationPlayer", true, false)[0]
	skel = body.find_children("*", "Skeleton3D", true, false)[0]
	for n in ["idle", "run"]:
		anim.get_animation(n).loop_mode = Animation.LOOP_LINEAR
	var mi := body.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	var m := StandardMaterial3D.new()
	m.albedo_texture = load("res://art/hero_c.png")
	m.normal_enabled = true
	m.normal_texture = load("res://art/hero_n.png")
	m.normal_scale = 0.8
	m.roughness_texture = load("res://art/hero_mr.png")
	m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
	m.metallic_texture = load("res://art/hero_mr.png")
	m.metallic_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_BLUE
	m.metallic = 1.0
	m.metallic_specular = 0.35
	m.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.set_surface_override_material(0, m)
	var steel := StandardMaterial3D.new()
	steel.albedo_color = Color(0.72, 0.80, 0.86)
	steel.metallic = 0.35
	steel.roughness = 0.28
	steel.emission_enabled = true
	steel.emission = Color(0.20, 0.55, 0.68)
	steel.emission_energy_multiplier = 0.35
	mi.set_surface_override_material(1, steel)
	mi.extra_cull_margin = 2.0
	mi.layers = 3
	_trail = ImmediateMesh.new()
	var t := MeshInstance3D.new()
	t.mesh = _trail
	t.top_level = true
	t.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var sm := ShaderMaterial.new()
	sm.shader = load("res://trail.gdshader")
	sm.set_shader_parameter("streak", load("res://art/streak.png"))
	t.material_override = sm
	t.extra_cull_margin = 100.0
	add_child(t)
	_glow = OmniLight3D.new()
	_glow.light_color = Color(0.35, 0.86, 1.0)
	_glow.omni_range = 4.5
	_glow.light_energy = 0.0
	_glow.shadow_enabled = true
	_glow.light_volumetric_fog_energy = 0.25
	_glow.top_level = true
	add_child(_glow)
	anim.play("idle")


func strike() -> void:
	if busy > 0.28:
		return
	combo = 1 - combo if busy > 0.0 else 0
	var n := "slash1" if combo == 0 else "slash2"
	anim.play(n, 0.06)
	busy = anim.get_animation(n).length


func dodge(d: Vector3) -> void:
	if slip.length() > 0.1:
		return
	anim.play("dodge", 0.05)
	busy = anim.get_animation("dodge").length
	slip = d.normalized() * 9.0


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		strike()
	elif e is InputEventKey and e.pressed and not e.echo:
		if e.physical_keycode == KEY_J:
			strike()
		elif e.physical_keycode == KEY_SPACE:
			dodge(Vector3(sin(facing), 0, cos(facing)))
		elif e.physical_keycode == KEY_ESCAPE:
			get_tree().quit()


func _process(delta: float) -> void:
	var d := Vector3.ZERO
	if script_dir != Vector3.INF:
		d = script_dir
	else:
		d.x = float(Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT)) - float(Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT))
		d.z = float(Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN)) - float(Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP))
	busy = maxf(0.0, busy - delta)
	var go := d.length() > 0.1 and busy <= 0.0
	_vel = move_toward(_vel, 1.0 if go else 0.0, delta * (7.0 if go else 9.0))
	if go:
		facing = lerp_angle(facing, atan2(d.x, d.z), 1.0 - exp(-delta * 12.0))
	var step := Vector3(sin(facing), 0, cos(facing)) * SPEED * _vel * delta if busy <= 0.0 else Vector3.ZERO
	step += slip * delta
	slip = slip.move_toward(Vector3.ZERO, delta * 30.0)
	position = world.hold_in(position + step)
	body.rotation.y = facing
	if busy <= 0.0:
		if _vel > 0.25 and anim.current_animation != "run":
			anim.play("run", 0.16)
		elif _vel <= 0.25 and anim.current_animation != "idle":
			anim.play("idle", 0.22)
		anim.speed_scale = maxf(0.6, _vel) if anim.current_animation == "run" else 1.0
	else:
		anim.speed_scale = 1.0
	_sweep(delta)


## Light left in the air by the blade itself, and thrown on whatever is near.
func _sweep(delta: float) -> void:
	var g := skel.global_transform * skel.get_bone_global_pose(skel.find_bone("Sword"))
	var y := g.basis.y.normalized()
	var now := Time.get_ticks_msec()
	var live := (anim.current_animation == "slash1" and anim.current_animation_position > 0.20 and anim.current_animation_position < 0.56) or (anim.current_animation == "slash2" and anim.current_animation_position > 0.17 and anim.current_animation_position < 0.58)
	_hist.push_front([g.origin + y * 0.30, g.origin + y * 1.55, live, 0.0])
	for h: Array in _hist:
		h[3] += delta
	while _hist.size() > 0 and _hist[-1][3] > LIFE:
		_hist.pop_back()
	_trail.clear_surfaces()
	var pts := _hist.filter(func(h: Array) -> bool: return h[2])
	_glow.light_energy = move_toward(_glow.light_energy, 2.2 if live else 0.0, delta * (40.0 if live else 14.0))
	_glow.global_position = g.origin + y * 0.8
	if live and not _was and anim.current_animation == "slash2":
		_wave_in = 0.16
	_was = live
	if _wave_in > 0.0:
		_wave_in -= delta
		if _wave_in <= 0.0:
			var q := SwordQi.new()
			q.heading = facing
			get_parent().add_child(q)
			q.global_position = global_position + Vector3(sin(facing), 0, cos(facing)) * 0.7 + Vector3(0, 0.75, 0)
	if pts.size() < 3:
		return
	_trail.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	var n := pts.size()
	var sub := 5
	for i in (n - 1) * sub + 1:
		var u := float(i) / sub
		var k := mini(int(u), n - 2)
		var f := u - k
		var a: Array = pts[maxi(k - 1, 0)]
		var b: Array = pts[k]
		var c: Array = pts[k + 1]
		var e: Array = pts[mini(k + 2, n - 1)]
		var p0 := (b[0] as Vector3).cubic_interpolate(c[0], a[0], e[0], f)
		var p1 := (b[1] as Vector3).cubic_interpolate(c[1], a[1], e[1], f)
		var age: float = lerpf(b[3], c[3], f)
		var w := clampf(1.0 - age / LIFE, 0.0, 1.0)
		_trail.surface_set_color(Color(1, 1, 1, w))
		_trail.surface_set_uv(Vector2(w, 0))
		_trail.surface_add_vertex(p0)
		_trail.surface_set_color(Color(1, 1, 1, w))
		_trail.surface_set_uv(Vector2(w, 1))
		_trail.surface_add_vertex(p1)
	_trail.surface_end()
