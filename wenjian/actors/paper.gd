class_name Paper
extends Foe
## 纸人. Hops straight at you, stops, and burns. The fire does not ask whose side anyone is on.
## Struck down in time it is only paper. Set alight, it starts to burn at once.

const FUSE := 0.85
const ROUND := 1.55

var _spent := false
var _beat := randf()


func _dress(mi: MeshInstance3D) -> void:
	paint(mi)
	mat.set_shader_parameter("ember", Color(1.0, 0.42, 0.08))
	mat.set_shader_parameter("flash_colour", Color(1.0, 0.85, 0.7))


func _think(delta: float) -> void:
	var far := to_hero().length()
	match state:
		"enter":
			face_hero(12.0, delta)
			body.scale = Vector3.ONE * lerpf(0.2, 1.0, smoothstep(0.0, 0.45, t))
			if t > 0.5:
				body.scale = Vector3.ONE
				go("walk")
		"walk":
			face_hero(6.0, delta)
			_beat += delta * 2.6
			var up := absf(sin(_beat * PI))
			body.position.y = up * 0.26
			body.rotation.z = 0.10 * sin(_beat * PI)
			position += ahead() * float(data.run) * (0.35 + up) * delta
			if anim.current_animation != "run":
				anim.play("run", 0.1, 0.6)
			if far < 1.15 or fire > 0.0:
				_light()
		"cut":
			var k := t / FUSE
			body.position.y = move_toward(body.position.y, 0.0, delta * 2.0)
			body.rotation.z = 0.07 * sin(t * 46.0) * k
			mat.set_shader_parameter("heat", 0.4 + 2.2 * k)
			if t > FUSE:
				_burst()
		"hurt":
			if t > 0.3:
				go("walk")


func _light() -> void:
	anim.play("idle", 0.1)
	Fx.warn(fight.world, position, Vector2.ONE * ROUND * 2.0, FUSE, false, 0.0, Color(1.0, 0.42, 0.06))
	fight.snd.play("leaf", -3.0, 1.6)
	go("cut")


func _burst() -> void:
	_spent = true
	var at := position
	hp = 0.0
	_die(Vector3.ZERO)
	visible = false
	Fx.burst(fight.world, at + Vector3(0, 0.6, 0), Color(2.6, 0.9, 0.2), 46, 6.0, 0.6, 0.09, Vector3.UP, 120, -3.0)
	Fx.light(fight.world, at + Vector3(0, 0.6, 0), Color(1.0, 0.5, 0.15), 4.5, 4.2, 0.35)
	scraps(fight.world, at + Vector3(0, 0.7, 0), 26)
	fight.snd.play("boom", -7.0, 1.5)
	fight.shake(0.08)
	if to_hero().length() < ROUND + 0.1:
		fight.hurt_hero(self, 1.1, at)
	for f: Foe in fight.foes.duplicate():
		if is_instance_valid(f) and f != self and not f.dead and f.position.distance_to(at) < ROUND + 0.3:
			f.take({"amount": roundf(atk * 2.4), "crit": false}, at, 3.0)
			if f is Paper and not f.dead:
				f.burn(0.6)


## Bits of coloured paper, slow to come down.
static func scraps(world: Node3D, at: Vector3, count: int) -> void:
	for c: Color in [Color(0.62, 0.07, 0.05), Color(0.80, 0.76, 0.68)]:
		var p := GPUParticles3D.new()
		p.amount = maxi(1, count / 2)
		p.lifetime = 1.8
		p.one_shot = true
		p.explosiveness = 0.95
		var pm := ParticleProcessMaterial.new()
		pm.direction = Vector3.UP
		pm.spread = 80.0
		pm.initial_velocity_min = 1.2
		pm.initial_velocity_max = 3.4
		pm.damping_min = 1.5
		pm.damping_max = 3.0
		pm.gravity = Vector3(0, -1.5, 0)
		pm.angle_max = 360.0
		pm.angular_velocity_min = -260.0
		pm.angular_velocity_max = 260.0
		pm.scale_min = 0.5
		pm.scale_max = 1.3
		pm.turbulence_enabled = true
		pm.turbulence_noise_strength = 1.2
		p.process_material = pm
		var q := QuadMesh.new()
		q.size = Vector2(0.10, 0.07)
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		q.material = m
		p.draw_pass_1 = q
		world.add_child(p)
		p.global_position = at
		p.emitting = true
		p.finished.connect(p.queue_free)


func threat() -> Vector3:
	if state == "cut" and t > FUSE - 0.42 and to_hero().length() < ROUND + 0.2:
		var d := to_hero()
		return d.normalized() if d.length() > 0.05 else Vector3.RIGHT
	return Vector3.ZERO


func _stagger() -> void:
	if state != "cut":
		super()


func _die(away: Vector3) -> void:
	super(away)
	body.position.y = 0.0
	if not _spent:
		scraps(fight.world, chest(), 18)
		fight.snd.play("leaf", 0.0, 1.4)
