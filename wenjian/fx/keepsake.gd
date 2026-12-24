class_name Keepsake
extends Node3D
## 河灯 (改命): the lamp a fallen foe leaves behind. Walk over it.

var fight: Fight
var _t := 0.0


static func leave(f: Fight, at: Vector3) -> void:
	var k := Keepsake.new()
	k.fight = f
	f.world.add_child(k)
	k.global_position = Vector3(at.x, 0.0, at.z)


func _ready() -> void:
	var g := (load("res://art/props/rlamp.glb") as PackedScene).instantiate() as Node3D
	var m := g.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	var box := m.mesh.get_aabb()
	var k := 0.5 / box.size.x
	g.scale = Vector3.ONE * k
	g.position.y = -box.position.y * k
	add_child(g)
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.62, 0.30)
	l.light_energy = 1.4 * float(fight.world.gleam)
	l.omni_range = 2.2
	l.position.y = 0.4
	add_child(l)
	var q := QuadMesh.new()
	q.size = Vector2.ONE * 0.8
	q.material = Fx.glow_mat(Color(1.0, 0.5, 0.2))
	(q.material as StandardMaterial3D).billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	var s := MeshInstance3D.new()
	s.mesh = q
	s.position.y = 0.25
	add_child(s)


func _process(delta: float) -> void:
	_t += delta
	scale = Vector3.ONE * maxf(0.01, smoothstep(0.0, 0.4, _t) * smoothstep(9.0, 8.0, _t))
	var d := fight.hero.global_position - global_position
	d.y = 0.0
	if _t > 0.5 and d.length() < 0.9 and not fight.hero.dead:
		fight.hero.heal(0.05)
		fight.hero.will = minf(100.0, fight.hero.will + 5.0)
		Fx.burst(fight.world, global_position + Vector3(0, 0.3, 0), Color(2.0, 1.1, 0.4), 16, 2.0, 0.6, 0.05, Vector3.UP, 50, 1.0)
		fight.snd.play("shard", -12.0, 1.8)
		queue_free()
	elif _t > 9.0:
		queue_free()
