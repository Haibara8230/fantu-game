class_name Wraith
extends Foe
## 剑客残魂. Walks straight up, marks the ground in front, cuts twice. Sometimes slips behind you.

const REACH := 2.3

var wait := 0.8
var _cuts := 0
var _done := false


func _dress(mi: MeshInstance3D) -> void:
	mat.shader = load("res://fx/wraith.gdshader")
	mat.set_shader_parameter("noise", Fx.noise())
	mat.set_shader_parameter("cloth", load("res://art/hero_c.png"))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for k in range(1, mi.mesh.get_surface_count()):
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.disable_fog = true
		m.albedo_color = Color(0.9, 0.55, 1.6)
		mi.set_surface_override_material(k, m)
	var l := OmniLight3D.new()
	l.light_color = Color(0.6, 0.35, 1.0)
	l.light_energy = 0.9
	l.omni_range = 2.6
	l.position.y = 1.0
	body.add_child(l)


func _think(delta: float) -> void:
	var d := to_hero()
	var far := d.length()
	match state:
		"enter":
			face_hero(8.0, delta)
			if t > 0.8:
				go("walk")
		"walk":
			wait -= delta
			face_hero(7.0, delta)
			if far > REACH * 0.80:
				position += ahead() * float(data.run) * (1.0 if far > 3.5 else 0.6) * delta
				if anim.current_animation != "run":
					anim.play("run", 0.15)
			elif anim.current_animation != "idle":
				anim.play("idle", 0.2)
			if wait <= 0.0 and far < REACH and fight.may_attack(self):
				_cuts = 2
				_cut()
			elif wait < -1.0 and far > 4.5 and randf() < delta * 0.6:
				_slip()
		"cut":
			if t < 0.30:
				face_hero(5.0, delta)
			if not _done and t > 0.62:
				_done = true
				fight.snd.play("whoosh", -6.0, 0.8)
				Fx.burst(fight.world, position + ahead() * 1.2 + Vector3(0, 0.9, 0), Color(1.2, 0.6, 2.2), 14, 5.0, 0.3, 0.05, ahead(), 60)
				if Book.in_sweep(position, facing, fight.hero.position, 0.28, REACH, 130.0):
					fight.hurt_hero(self, 0.85, position)
			if t > 1.0:
				_cuts -= 1
				if _cuts > 0 and far < REACH + 1.2:
					_cut()
				else:
					wait = randf_range(0.8, 1.8)
					go("walk")
		"slip":
			_gone = clampf(1.0 - absf(t - 0.3) / 0.3, 0.0, 1.0)
			mat.set_shader_parameter("gone", _gone)
			if t > 0.3 and not _done:
				_done = true
				var behind := fight.hero.position - Vector3(sin(fight.hero.facing), 0, cos(fight.hero.facing)) * 1.7
				position = fight.world.hold_in(behind, 0.4)
				var v := to_hero()
				facing = atan2(v.x, v.z)
			if t > 0.65:
				wait = 0.1
				go("walk")
		"hurt":
			if t > 0.45:
				wait = maxf(wait, 0.3)
				go("walk")


## The blow comes 0.62 seconds after the mark appears.
func _cut() -> void:
	_done = false
	anim.stop()
	anim.play("slash1" if _cuts == 2 else "slash2", 0.12, 0.62)
	go("cut")
	Fx.warn(fight.world, position + ahead() * 1.15, Vector2.ONE * 2.4, 0.62, false, 0.0, Color(0.42, 0.08, 0.95))
	push = ahead() * 1.6


func _slip() -> void:
	_done = false
	go("slip")
	fight.snd.play("blood", -9.0, 1.7)


func _stagger() -> void:
	if state == "slip":
		return
	super()


func _die(away: Vector3) -> void:
	super(away)
	anim.speed_scale = 1.0
