class_name Seated
extends Node
## Sitting on the ground, for every figure with the swordsman's bones (they have no parents, so each is simply put where it belongs).
## The legs are crossed, the skirt lies over the knees, the sword beside him on the right.

const LOW := 0.145           # how high the hip joints are when one sits

var body: Node3D
var skel: Skeleton3D
var anim: AnimationPlayer
var carried: Array[Node3D] = []      # what hangs on the body besides bones, and has to come down with it
var k := 0.0
var want := 1.0
var seconds := 0.9
var lap := false             # the sword lies across his knees
var _from: Array[Transform3D] = []
var _to: Array[Transform3D] = []
var _chest: Array[int] = []
var _was: Array[Vector3] = []
var _fell := 0.76
var _t := 0.0
var _blade := -1             # when it hangs in the air


## `lotus`: hands in the lap and not on the knees; `long`: a robe down to
## the heels, whose hem is tucked under.
static func down(host: Node, body_: Node3D, anim_: AnimationPlayer, lotus := false, carried_: Array[Node3D] = [], long := false, lap_ := false) -> Seated:
	var s := body_.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var n := Seated.new()
	n.body = body_
	n.skel = s
	n.anim = anim_
	n.carried = carried_
	n.lap = lap_
	host.add_child(n)
	if s.find_bone("skirt55") < 0:
		n._settle()
	else:
		n._measure(lotus, long)
	return n


func up() -> void:
	if want > 0.0:
		seconds = 0.5
	want = 0.0


func _measure(lotus: bool, long: bool) -> void:
	for i in skel.get_bone_count():
		_from.append(_now(i))
	# the figure as it stands at ease is what the new places are reckoned from
	anim.play("idle")
	anim.seek(0.0, true)
	var at := {}
	for i in skel.get_bone_count():
		_to.append(_now(i))
		at[skel.get_bone_name(i)] = i
	var P := func(n: String) -> Vector3: return _to[at[n]].origin
	var was := {}
	for n: String in at:
		was[n] = P.call(n)
	_fell = (was.LeftUpLeg.y + was.RightUpLeg.y) * 0.5 - LOW
	var fell := Vector3(0, -_fell, 0)
	for i in _to.size():
		_to[i].origin += fell
	var size: float = was.Hips.y / 0.93
	for s: float in [1.0, -1.0]:
		var side := "Left" if s > 0.0 else "Right"
		# thigh, shin, foot
		var hip: Vector3 = was[side + "UpLeg"] + fell
		var knee: Vector3 = hip + Vector3(0.78 * s, -0.08, 0.62).normalized() * (was[side + "Leg"] as Vector3).distance_to(was[side + "UpLeg"])
		var shin := Vector3(-0.96 * s, -0.10, 0.16 if s > 0.0 else -0.12).normalized()
		var foot := knee + shin * (was[side + "Foot"] as Vector3).distance_to(was[side + "Leg"])
		_bend(at[side + "UpLeg"], was[side + "Leg"] - was[side + "UpLeg"], knee - hip, hip)
		_bend(at[side + "Leg"], was[side + "Foot"] - was[side + "Leg"], shin, knee)
		var toe := Vector3(-0.75 * s, -0.05, 0.55).normalized()
		_bend(at[side + "Foot"], was[side + "ToeBase"] - was[side + "Foot"], toe, foot)
		_bend(at[side + "ToeBase"], was[side + "ToeBase"] - was[side + "Foot"], toe, foot + toe * 0.12)
		# arms
		var a: Vector3 = was[side + "Arm"] + fell
		var upper := Vector3(0.22 * s, -0.94, 0.22 if lotus else 0.30).normalized()
		var elbow := a + upper * (was[side + "ForeArm"] as Vector3).distance_to(was[side + "Arm"])
		var fore := (Vector3(-0.62 * s, -0.40, 0.66) if lotus else Vector3(0.26 * s, -0.42, 0.86)).normalized()
		var hand := elbow + fore * (was[side + "Hand"] as Vector3).distance_to(was[side + "ForeArm"])
		_bend(at[side + "Arm"], was[side + "ForeArm"] - was[side + "Arm"], upper, a)
		_bend(at[side + "ForeArm"], was[side + "Hand"] - was[side + "ForeArm"], fore, elbow)
		_bend(at[side + "Hand"], was[side + "Hand"] - was[side + "ForeArm"], fore, hand)
	# the skirt: fourteen strips of four, from the waist out over the knees and down to the ground
	for c in 14:
		var top: Vector3 = was["skirt%d" % (c * 4)]
		var out := Vector3(top.x, 0, top.z - 0.05).normalized()
		var front := smoothstep(-0.7, 0.25, out.z)
		var line: Array[Vector3] = []
		for r in 4:
			var far: float = [0.15, lerpf(0.23, 0.31, front), lerpf(0.33, 0.46, front), lerpf(0.42, 0.57, front)][r]
			var high: float = [LOW + 0.09, lerpf(0.13, 0.215, front), lerpf(0.055, 0.165, front), lerpf(0.03, 0.055, front)][r]
			line.append(out * far * size + Vector3(0, high * size, 0.05))
		for r in 4:
			var b: String = "skirt%d" % (c * 4 + r)
			var before: Vector3 = was["skirt%d" % (c * 4 + mini(r + 1, 3))] - was["skirt%d" % (c * 4 + mini(r, 2))]
			var after := line[mini(r + 1, 3)] - line[mini(r, 2)]
			if long and r == 3:
				after = -out - Vector3(0, 0.12, 0)
			_bend(at[b], before, after, line[r])
	# across the knees, upright in the air behind him, or beside him: its blade runs along the bone's y
	if at.has("Sword") and lap:
		_bend(at.Sword, _to[at.Sword].basis.y, Vector3(-1.0, 0.0, 0.12), Vector3(0.52, 0.27, 0.24) * size)
	elif at.has("Sword") and lotus:
		_blade = at.Sword
		_bend(_blade, _to[_blade].basis.y, Vector3(0.0, -1.0, 0.0), Vector3(0.0, 1.78, -0.42) * size)
	elif at.has("Sword"):
		var i: int = at.Sword
		_bend(i, _to[i].basis.y, Vector3(0.16, 0.0, 1.0), Vector3(-0.66, 0.035, -0.45) * size)
	for n: String in ["LowerBack", "Spine", "Spine1", "Neck", "Head"]:
		_chest.append(at[n])
	for c in carried:
		_was.append(c.position)


## A figure in a robe without legs: it sinks into its own hem, which spreads on the ground, and the staff is laid down.
func _settle() -> void:
	for i in skel.get_bone_count():
		_from.append(_now(i))
	anim.play("idle")
	anim.seek(0.0, true)
	_fell = 0.60
	for i in skel.get_bone_count():
		var t := _now(i)
		var n := skel.get_bone_name(i)
		t.origin.y -= _fell
		if n.begins_with("hem"):
			var out: Vector3 = {"hemF": Vector3(0, 0, 1), "hemB": Vector3(0, 0, -1), "hemL": Vector3(1, 0, 0), "hemR": Vector3(-1, 0, 0)}[n]
			t.basis = Basis(Vector3.UP.cross(out).normalized(), -0.95) * t.basis
			t.origin = Vector3(out.x * 0.16, 0.30, out.z * 0.16)
		elif n == "staff":
			t.basis = Basis(Quaternion(Vector3.UP, Vector3(0.45, 0.0, 1.0).normalized())) * t.basis
			t.origin = Vector3(-0.78, 0.05, -0.55)
		_to.append(t)
	for n: String in ["sp", "neck"]:
		_chest.append(skel.find_bone(n))
	for c in carried:
		_was.append(c.position)


func _now(i: int) -> Transform3D:
	return Transform3D(Basis(skel.get_bone_pose_rotation(i)), skel.get_bone_pose_position(i))


func _bend(i: int, before: Vector3, after: Vector3, place: Vector3) -> void:
	_to[i] = Transform3D(Basis(Quaternion(before.normalized(), after.normalized())) * _to[i].basis, place)


func _process(delta: float) -> void:
	_t += delta
	k = move_toward(k, want, delta / seconds)
	if k <= 0.0 and want <= 0.0:
		for i in carried.size():
			if is_instance_valid(carried[i]):
				carried[i].position = _was[i]
		anim.play("idle", 0.2)
		queue_free()
		return
	if anim.is_playing():
		anim.pause()
	var u := smoothstep(0.0, 1.0, k)
	for i in _to.size():
		var t := _to[i]
		skel.set_bone_pose_position(i, _from[i].origin.lerp(t.origin, u))
		skel.set_bone_pose_rotation(i, _from[i].basis.get_rotation_quaternion().slerp(t.basis.get_rotation_quaternion(), u))
	# he breathes
	var up_ := 0.004 * sin(_t * 1.7)
	for n in _chest.size():
		var i: int = _chest[n]
		skel.set_bone_pose_position(i, skel.get_bone_pose_position(i) + Vector3(0, up_ * (n + 1) * 0.4, 0))
	if _blade >= 0:
		skel.set_bone_pose_position(_blade, skel.get_bone_pose_position(_blade) + Vector3(0, 0.035 * sin(_t * 1.3) * u, 0))
	for i in carried.size():
		if is_instance_valid(carried[i]):
			carried[i].position = _was[i] - Vector3(0, _fell * u, 0)
