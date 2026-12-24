class_name Orbit
extends Node3D
## 护身剑轮: swords circling the hero, cutting whoever comes near.

const FAR := 1.65
const TURN := 5.2

var fight: Fight
var many := 6
var power := 0.5
var again := 0.45           # seconds before the same foe is cut again
var life := 6.0
var _t := 0.0
var _last := {}
var _blades: Array[Node3D] = []


func _ready() -> void:
	for i in many:
		var b := Fx.blade(self, 0.72)
		b.scale = Vector3.ONE * 0.01
		_blades.append(b)


func _process(delta: float) -> void:
	_t += delta
	var h := fight.hero
	position = h.position
	var out := smoothstep(0.0, 0.35, _t) * (1.0 - smoothstep(life - 0.3, life, _t))
	for i in many:
		var a := _t * TURN + TAU * i / many
		var b := _blades[i]
		b.position = Vector3(sin(a), 0, cos(a)) * FAR * out + Vector3(0, 0.85 + 0.12 * sin(_t * 3.0 + i), 0)
		# the point leads, a little outward
		var y := -(Vector3(cos(a), 0, -sin(a)) + Vector3(sin(a), 0, cos(a)) * 0.35).normalized()
		var x := y.cross(Vector3.UP).normalized()
		b.basis = Basis(x, y, x.cross(y)).scaled(Vector3.ONE * maxf(0.01, out))
	for f in fight.foes.duplicate():
		if not is_instance_valid(f) or f.dead or _t - float(_last.get(f, -9.0)) < again:
			continue
		if Vector2(f.position.x - position.x, f.position.z - position.z).length() < FAR + 0.45 + float(f.data.radius):
			_last[f] = _t
			if fight.strike(f, power, 0.9):
				fight.snd.play("shard", -14.0, 1.5)
	for o in fight.orbs.duplicate():
		if o.position.distance_to(position + Vector3(0, 0.8, 0)) < FAR + 0.3:
			o.burst()
			fight.snd.play("shard", -8.0, 1.2)
	if _t > life or h.dead:
		queue_free()
