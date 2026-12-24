class_name Gloom
extends Wraith
## 无主的影子. A shadow that has forgotten whose it was. It slides flat along the ground, where a sword does little to it,
## stands up beside whoever has a body, cuts, and lies down again.

const RISE := 0.55

var _flat := 1.0            # 1 lying on the ground, 0 upright
var _stood := 0.0           # seconds since it got up


func _dress(mi: MeshInstance3D) -> void:
	mat.set_shader_parameter("painted", 1.0)
	mat.set_shader_parameter("cloth", load("res://art/hero_c.png"))
	mat.set_shader_parameter("tint", Vector3(0.012, 0.013, 0.018))
	mat.set_shader_parameter("ember", Color(0.10, 0.12, 0.20))
	mat.set_shader_parameter("flash_colour", Color(0.9, 0.95, 1.0))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for k in range(1, mi.mesh.get_surface_count()):
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = Color(0.01, 0.01, 0.014)
		mi.set_surface_override_material(k, m)
	_gone = 0.0
	_lay()


func _lay() -> void:
	# lying down his height points the way he goes; what was front to back becomes next to nothing
	body.rotation.x = PI * 0.5 * _flat
	body.scale.z = lerpf(1.0, 0.012, minf(1.0, _flat * 1.6))
	body.position.y = 0.03 * _flat
	mat.set_shader_parameter("edge", Vector3(0.30, 0.36, 0.52) * (1.0 - _flat))


func _think(delta: float) -> void:
	var far := to_hero().length()
	match state:
		"enter":
			face_hero(8.0, delta)
			if t > 0.7:
				_sink()
		"flat":
			_flat = move_toward(_flat, 1.0, delta * 3.0)
			face_hero(4.0, delta)
			position += ahead() * float(data.run) * 1.5 * delta
			anim.speed_scale = 0.0
			if far < 1.7 and _flat >= 1.0 or t > 5.0:
				_done = false
				go("rise")
				Fx.warn(fight.world, position + ahead() * 0.9, Vector2.ONE * 2.6, RISE, false, 0.0, Color(0.16, 0.20, 0.42))
				fight.snd.play("cloth", -6.0, 0.7)
		"rise":
			_flat = clampf(1.0 - (t - 0.25) / (RISE - 0.25), 0.0, 1.0)
			if t > RISE:
				_flat = 0.0
				fight.snd.play("whoosh", -7.0, 0.7)
				Fx.burst(fight.world, position + Vector3(0, 0.4, 0), Color(0.05, 0.06, 0.10), 18, 3.0, 0.5, 0.10, Vector3.UP, 60)
				if (fight.hero.position - position - ahead() * 0.9).length() < 1.3:
					fight.hurt_hero(self, 0.7, position)
				wait = 0.35
				_stood = 0.0
				go("walk")
		_:
			_stood += delta
			mat.set_shader_parameter("frost", minf(chill, 0.6) * 0.2)
			super(delta)
			if state == "walk" and _stood > 5.2:
				_sink()
	_lay()


func _sink() -> void:
	anim.play("idle", 0.1)
	go("flat")


## It does not blink away like the swordsmen of the terrace; it lies down.
func _slip() -> void:
	_sink()


func take(b: Dictionary, from: Vector3, force: float, heavy := false) -> bool:
	if state == "flat" or state == "rise" and t < 0.25:
		return super({"amount": maxf(1.0, roundf(float(b.amount) * 0.25)), "crit": false}, from, 0.0)
	return super(b, from, force, heavy)


func _stagger() -> void:
	if state in ["flat", "rise"]:
		return
	super()


func chest() -> Vector3:
	return global_position + Vector3(0, lerpf(float(data.tall) * 0.55, 0.25, _flat), 0)


func threat() -> Vector3:
	if state == "rise" and t > RISE - 0.2 and to_hero().length() < 2.3:
		return to_hero().normalized()
	return Vector3.ZERO
