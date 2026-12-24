class_name RiverLamps
extends Node3D
## 河灯: paper lotus lamps drifting on the water, each with its glow and a pool of warm light under it.
## They wander slowly along +x and come round again on the other side.

var wide := 30.0
var deep := 10.0
var speed := 0.16
var keep := Callable()       # may a lamp float at (x, z)? empty means anywhere
var warm := 1.0
var _x: Array[Vector4] = []  # x, z, size, phase
var _lamps := MultiMesh.new()
var _glow := MultiMesh.new()
var _pool := MultiMesh.new()
var _mat: StandardMaterial3D
var _glows: StandardMaterial3D
var _pools: StandardMaterial3D
var _t := 0.0


static func lay(where: Node3D, at: Vector3, size: Vector2, count: int, seed_ := 1, may := Callable()) -> RiverLamps:
	var r := RiverLamps.new()
	r.wide = size.x
	r.deep = size.y
	r.keep = may
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var tries := 0
	while r._x.size() < count and tries < count * 30:
		tries += 1
		var q := Vector4(rng.randf_range(-0.5, 0.5) * size.x, rng.randf_range(-0.5, 0.5) * size.y, rng.randf_range(0.75, 1.2), rng.randf() * TAU)
		if r._x.any(func(o: Vector4) -> bool: return Vector2(o.x - q.x, o.y - q.y).length() < 0.55):
			continue
		r._x.append(q)
	where.add_child(r)
	r.position = at
	return r


func _ready() -> void:
	var src := (load("res://art/props/rlamp.glb") as PackedScene).instantiate()
	var from := src.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	var box := from.mesh.get_aabb()
	var k := 0.46 / maxf(box.size.x, box.size.z)
	_mat = (from.get_active_material(0) as StandardMaterial3D).duplicate()
	_mat.metallic = 0.0
	_mat.metallic_texture = null
	_mat.roughness = 0.9
	_mat.emission_enabled = true
	_mat.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	_mat.emission_texture = _mat.albedo_texture
	_mat.emission = Color(1.0, 0.62, 0.40)
	_mat.emission_energy_multiplier = 1.15
	_put(_lamps, from.mesh, _mat)
	set_meta("k", k)
	set_meta("low", -box.position.y * k)
	src.free()
	var q := QuadMesh.new()
	q.size = Vector2.ONE * 0.62
	_glows = Fx.glow_mat(Color(1.15, 0.55, 0.20))
	_glows.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	_glows.billboard_keep_scale = true
	_put(_glow, q, _glows)
	var p := PlaneMesh.new()
	p.size = Vector2(1.7, 1.7)
	_pools = Fx.glow_mat(Color(0.42, 0.17, 0.055))
	_pools.billboard_mode = BaseMaterial3D.BILLBOARD_DISABLED
	_put(_pool, p, _pools)
	_move(0.0)


func _put(mm: MultiMesh, mesh: Mesh, m: Material) -> void:
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = _x.size()
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-wide, -1, -deep), Vector3(wide * 2, 3, deep * 2))
	add_child(mi)


## 1 warm, 0 out.
func dim(v: float) -> void:
	warm = v
	_mat.emission_energy_multiplier = 1.15 * v
	_glows.albedo_color = Color(1.15, 0.55, 0.20) * v
	_pools.albedo_color = Color(0.42, 0.17, 0.055) * v


func _process(delta: float) -> void:
	_move(delta)


func _move(delta: float) -> void:
	_t += delta
	var k: float = get_meta("k")
	var low: float = get_meta("low")
	for i in _x.size():
		var q := _x[i]
		var x := fposmod(q.x + _t * speed * (0.8 + 0.4 * sin(q.w)) + wide * 0.5, wide) - wide * 0.5
		var z := q.y + 0.18 * sin(_t * 0.23 + q.w * 3.0)
		var y := 0.018 * sin(_t * 1.3 + q.w * 5.0)
		var edge := smoothstep(0.0, 1.5, wide * 0.5 - absf(x))
		if keep.is_valid() and not keep.call(x, z):
			edge = 0.0
		var s := q.z * edge
		var b := Basis.from_euler(Vector3(0.06 * sin(_t * 1.1 + q.w), q.w + _t * 0.05, 0.06 * sin(_t * 0.9 + q.w * 2.0)))
		_lamps.set_instance_transform(i, Transform3D(b.scaled(Vector3.ONE * k * maxf(s, 0.001)), Vector3(x, y + low * s - 0.03, z)))
		var f := s * (0.9 + 0.1 * sin(_t * 7.0 + q.w * 9.0))
		_glow.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * maxf(f, 0.001)), Vector3(x, y + 0.20, z)))
		_pool.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(maxf(f, 0.001), 1, maxf(f, 0.001) * 1.5)), Vector3(x, 0.012, z + 0.10)))
