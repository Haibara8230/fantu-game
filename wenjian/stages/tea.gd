extends Snow
## 官道茶棚: a thatched shed beside the highway in the thirteenth day of rain. Mud, ruts full of water, a cart nobody drives.

const W := 9.6
const N := -4.0
const S := 4.6
const SHED := Vector2(0.6, -6.6)
const TABLE := Vector2(-1.7, -3.0)

var _cart: Node3D
var _off := -1.0             # seconds since the cart set out


func _build() -> void:
	peace = true
	sky = "rain"
	place = "官道茶棚"
	cam_dist = 19.5
	gleam = 0.8
	daylight = 0.25
	ground.rotation_degrees.y = -4
	_light()
	var m := lay(62, 40, Vector2(0, -2.0), "stone", 0.4)
	m.set_shader_parameter("snow", Color(0.185, 0.205, 0.105))
	m.set_shader_parameter("meadow", 1.0)
	m.set_shader_parameter("mud", 1.0)
	m.set_shader_parameter("wet", Vector3(0.36, 0.33, 0.28))
	_road()
	_shed()
	_things()
	_green()
	hero.position = at(-6.4, 1.8)


func at(x: float, z: float, y := 0.0) -> Vector3:
	return ground.to_global(Vector3(x, y, z))


## Never quite stone: earth where wheels go, and a floor of beaten earth round the shed.
func swept(x: float, z: float) -> float:
	var mid := 1.6 + 0.5 * sin(x * 0.21)
	var road_ := smoothstep(2.9, 1.5, absf(z - mid))
	var rut := maxf(smoothstep(0.34, 0.0, absf(z - mid - 0.8)), smoothstep(0.34, 0.0, absf(z - mid + 0.8)))
	var floor_ := smoothstep(1.0, 0.6, Vector2((x - SHED.x + 0.5) / 5.6, (z - SHED.y - 1.4) / 4.0).length())
	return clampf(maxf(road_ * (0.27 + 0.07 * rut), floor_ * 0.33), 0.0, 0.40)


func rise(x: float, z: float) -> float:
	var mid := 1.6 + 0.5 * sin(x * 0.21)
	var out := maxf(N - 4.6 - z, z - S - 1.0)
	var bank := (0.35 * sin(x * 0.4 + 1.0) + 0.24 * minf(out, 9.0)) * smoothstep(0.0, 1.6, out) if z < 0.0 else -smoothstep(0.0, 5.0, out) * 0.9
	var rut := maxf(smoothstep(0.26, 0.0, absf(z - mid - 0.8)), smoothstep(0.26, 0.0, absf(z - mid + 0.8)))
	return bank - 0.055 * rut


func inside(p: Vector3) -> Vector3:
	var l := ground.to_local(p)
	l.x = clampf(l.x, -W, W)
	l.z = clampf(l.z, N, S)
	return ground.to_global(l)


func _look() -> Vector3:
	var l := ground.to_local(hero.position)
	return at(clampf(l.x * 0.84, -6.4, 6.4), l.z * 0.62 - 1.5)


## Only what Weather leaves alone; the rest comes with the rain.
func _light() -> void:
	_sky()
	env.volumetric_fog_enabled = true
	sun(Vector3(-5.0, 8.6, 4.0), Color(0.80, 0.86, 0.94), 1.7, true)
	sun(Vector3(6, 7, 6), Color(0.56, 0.68, 0.85), 0.34)
	sun(Vector3(3, 6, 8), Color(1.0, 0.97, 0.94), 0.70, false, 2)


func _road() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	for i in 26:
		var x := rng.randf_range(-19.0, 19.0)
		var mid := 1.6 + 0.5 * sin(x * 0.21)
		var z := mid + (0.8 if i % 2 == 0 else -0.8) + rng.randf_range(-0.2, 0.2) if i < 18 else rng.randf_range(-2.6, 4.0)
		_puddle(Vector3(x, 0.012 + 0.0006 * i, z), Vector2(rng.randf_range(1.6, 3.6), rng.randf_range(0.6, 1.1)))
	_puddle(Vector3(-4.6, 0.030, 2.3), Vector2(3.8, 2.0))
	_puddle(Vector3(4.4, 0.031, 0.4), Vector2(3.2, 1.7))


func _puddle(p: Vector3, size: Vector2) -> void:
	var q := PlaneMesh.new()
	q.size = size
	var s := ShaderMaterial.new()
	s.shader = load("res://fx/puddle.gdshader")
	s.set_shader_parameter("noise", _tex("cloud.png"))
	var m := MeshInstance3D.new()
	m.mesh = q
	m.material_override = s
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.position = p
	ground.add_child(m)


func _shed() -> void:
	prop("teashed", Vector3(SHED.x, 0, SHED.y), 4.5, 0.0, Color(0.92, 0.90, 0.88))
	prop("teatable", Vector3(TABLE.x, 0, TABLE.y), 1.15, 8.0, Color(0.92, 0.90, 0.88), 0.72)
	prop("teatable", Vector3(3.6, 0, -2.8), 1.15, -12.0, Color(0.92, 0.90, 0.88), 0.72)
	prop("jars", Vector3(4.8, 0, -4.4), 0.9, 40.0, Color(0.9, 0.9, 0.9), 0.5)
	prop("wood", Vector3(-3.6, 0, -5.6), 0.95, 60.0, Color(0.85, 0.83, 0.8), 0.6)
	prop("banner", Vector3(-4.6, 0, -4.4), 3.4, 10.0, Color(0.9, 0.86, 0.82), 0.2)
	_lamp(at(SHED.x + 0.6, SHED.y + 0.6, 1.2), Color(1.0, 0.50, 0.20), 2.6, 4.6, false)
	_lamp(at(SHED.x - 1.2, SHED.y + 2.2, 2.7), Color(1.0, 0.70, 0.40), 2.0, 5.6, true)
	motes(Vector3(SHED.x + 0.6, 1.6, SHED.y + 0.8), Color(0.30, 0.30, 0.32), 14, 3.4, 0.55, Vector2(0.3, 0.7), 0.16)


func _things() -> void:
	var w := Color(0.86, 0.86, 0.86)
	_cart = prop("oxcart", Vector3(6.6, 0, 3.0), 1.95, 8.0, w, 1.1)
	prop("mile", Vector3(-8.6, 0, -1.2), 1.75, 14.0, w, 0.4)
	prop("wayshrine", Vector3(8.6, 0, -2.2), 1.35, -20.0, Color(0.50, 0.52, 0.50), 0.5)
	_lamp(at(8.4, -1.7, 0.7), Color(1.0, 0.62, 0.28), 0.5, 3.2, false)
	for q: Array in [["willow", -12.8, -4.6, 7.2, 30.0], ["fir2", -8.4, -9.4, 6.4, 0.0], ["fir2", 7.4, -10.0, 7.0, 60.0], ["willow", 12.6, -5.8, 6.8, 200.0], ["fir", -14.6, -9.6, 9.5, 20.0], ["fir", 13.6, -11.0, 9.0, 80.0], ["fir2", 3.4, -13.0, 7.4, 140.0], ["fir2", -3.6, -13.4, 6.6, 200.0]]:
		prop(q[0], Vector3(q[1], rise(q[1], q[2]) - 0.06, q[2]), q[3], q[4], Color(0.66, 0.74, 0.66))
	for q: Array in [["boulder", -10.8, 5.4, 0.9], ["boulder", 11.4, 4.8, 1.1], ["fern", -7.4, -4.6, 0.7], ["fern", 6.4, -5.0, 0.75], ["fern", 10.4, -3.4, 0.7], ["fern", -10.6, -2.8, 0.8], ["stump", -6.2, -5.8, 0.8]]:
		prop(q[0], Vector3(q[1], minf(0.0, rise(q[1], q[2])), q[2]), q[3], q[1] * 50.0, Color(0.72, 0.76, 0.72))


func _green() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	var xs: Array[Transform3D] = []
	for i in 760:
		var x := rng.randf_range(-19.0, 19.0)
		var z := rng.randf_range(-12.0, 8.6)
		if swept(x, z) > 0.10 or Vector2((x - SHED.x) / 4.0, (z - SHED.y) / 3.0).length() < 1.0:
			continue
		tuft(xs, Vector3(x, rise(x, z), z), rng, 0.10, 1.15)
	grass(xs)


func _opened(_layer: CanvasLayer) -> void:
	person("cha", at(1.9, -4.0), 1.64, -10.0)
	person("pei", at(-5.4, -2.2), 1.78, 60.0)
	if not Me.d.flags.has("c5_tea"):
		_sitter()
	else:
		person("guest", at(-0.4, 2.0), 1.84, 200.0)
		_umbrella()
	for q: Array in [["walker", 7.9, 1.0, 1.72, 60.0], ["w2", 5.6, 4.3, 1.66, 100.0], ["w3", 3.2, 3.6, 1.60, 30.0]]:
		if Me.d.flags.has("c5_tea"):
			break
		var p := person(q[0], at(q[1], q[2]), q[3], q[4])
		p.shadeless()
	spot("mile", at(-8.6, -0.2), 1.3)
	spot("wayside", at(8.2, -1.2), 1.3)
	spot("cart", at(6.0, 1.6), 1.4)
	if Me.d.flags.has("c5_tea") and _cart:
		_cart.visible = false
	fight.cleared.connect(func() -> void:
		peace = true
		fight.snd.music("calm", -16.0)
		soon("tea_after", 1.6))


func _sitter() -> void:
	var p := person("guest", at(TABLE.x - 0.2, TABLE.y - 0.95), 1.84, 0.0)
	p.shadeless()


func _umbrella() -> void:
	var p := people[-1]
	p.shadeless()
	var u := Umbrella.new()
	u.black = true
	p.body.add_child(u)
	u.position = Vector3(0.42, 1.28, 0.12)
	u.rotation_degrees = Vector3(0, 0, -10)
	p.shadeless()


func _begin() -> void:
	Me.use("tale")
	Me.d.place = "tea"
	Me.write()
	fight.state = "roam"
	fight.snd.music("calm", -18.0)
	fight.hud.title(place)
	if not Me.d.flags.has("c5_begun"):
		soon("tea", 2.0)


func _live(delta: float) -> void:
	if _off < 0.0 or not is_instance_valid(_cart):
		return
	_off += delta
	_cart.position.x += delta * minf(2.2, _off * 0.8)
	_cart.position.y = 0.02 * sin(_off * 11.0)
	if _off > 8.0:
		_cart.visible = false
		_off = -1.0


func _drop_solid(p: Vector3) -> void:
	solids = solids.filter(func(s: Vector3) -> bool: return Vector2(s.x - p.x, s.y - p.z).length() > 0.1)


func _told(to: String) -> void:
	if to != "@fight_tea":
		super(to)
		if to == "" and _off < 0.0 and Me.d.flags.has("c5_tea") and _cart and _cart.visible:
			_wake()
		return
	peace = false
	for p in people:
		if p.who == "guest":
			p.visible = false
			_drop_solid(p.global_position)
	fight.stage({"hp": 1.0, "atk": 1.0, "extra": 0, "story": true, "road": true, "waves": [
		["影子站起来了。", ["gloom", "gloom"]],
		["凳子底下还有。", ["gloom", "gloom", "gloom"]]]})


## Their shadows are back: the driver runs, the others go home.
func _wake() -> void:
	_off = 0.0
	_drop_solid(_cart.global_position)
	fight.snd.play("step", 0.0, 0.7)
	for p in people.duplicate():
		if p.who in ["walker", "w2", "w3"]:
			_drop_solid(p.global_position)
			p.visible = false
		elif p.who == "guest":
			people.erase(p)
			p.queue_free()
	person("guest", at(-0.4, 2.0), 1.84, 200.0)
	_umbrella()


func _retry() -> void:
	go("tea", {"tale": true})
