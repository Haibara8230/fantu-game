class_name Bot
extends Node
## Plays the fight by itself, for tests and films. `skill` 0..1 is how reliably it reads the warnings.

var fight: Fight
var skill := 0.8
var _side := 1.0
var _t := 0.0
var _read := {}


func _process(delta: float) -> void:
	var h := fight.hero
	_t += delta
	if fight.world.ordeal and not fight.world.ordeal.over and _weather(h, fight.world.ordeal):
		return
	if fight.state == "roam" and fight.foes.is_empty() and not h.dead:
		return
	if h.dead or not fight.state in ["fight", "roam"]:
		h.script_dir = Vector3.ZERO
		return
	for q in fight.foes:
		var dry: Vector3 = q.lure()
		if dry != Vector3.INF and skill > 0.15:
			var go := dry - h.position
			go.y = 0.0
			h.script_dir = go.normalized() if go.length() > 0.6 else Vector3.ZERO
			return
	if h.hp < float(Me.s.hp) * 0.4 and skill > 0.3:
		h.pill()
	if fmod(_t, 2.3) < delta:
		_side = -_side
		dress_up()
	var away := _danger(h)
	if away != Vector3.ZERO:
		h.script_dir = away
		if h.act("dodge"):
			return
	var f := fight.target(h.position, h.facing)
	if f and fight.lamp and fight.lamp.alight and skill > 0.3:
		for q in fight.foes:                # whoever stands nearest to the lamp comes first
			if q.astray() and q.position.distance_to(fight.lamp.position) < 2.6 and (not f.astray() or q.position.distance_to(h.position) < f.position.distance_to(h.position)):
				f = q
	if f == null:
		h.script_dir = (Vector3(0, 0, 0.6) - h.position) * Vector3(1, 0, 1) if h.position.length() > 1.5 else Vector3.ZERO
		return
	var d := f.position - h.position
	d.y = 0.0
	h.aim = f.position
	if (f.data.get("boss", false) or fight.foes.size() >= 2) and d.length() < 6.0 and f.state != "enter" and h.act("relic"):
		pass
	elif h.will >= 100.0 and (f.data.get("boss", false) or fight.foes.size() >= 2) and f.state != "enter":
		h.act("array")
	elif h.qi > 40.0 and d.length() < 5.5 and h.act("cleave"):
		pass
	elif d.length() < 7.0 and f.state != "enter" and h.qi > 25.0 and h.act("rain"):
		pass
	elif d.length() < 2.5:
		h.act("slash")
	var n := d.normalized()
	if away == Vector3.ZERO:
		h.script_dir = n if d.length() > 1.9 else Vector3(n.z, 0, -n.x) * _side * 0.8


## Under the thunder: out of the circles, into the one quiet spot, and every blow against the last stroke.
func _weather(h: Hero, w: Tempest) -> bool:
	if w.left > 0.0:
		h.script_dir = Vector3.ZERO
		h.aim = h.position + Vector3(0, 0, 1)
		if skill > 0.25 or fmod(_t, 1.4) < 0.7:
			for s: String in ["array", "relic", "cleave", "rain", "slash"]:
				if h.act(s):
					break
		return true
	if w.haven != Vector3.INF and _sees(hash(w.haven)):
		var go := w.haven - h.position
		go.y = 0.0
		h.script_dir = go.normalized() if go.length() > 0.4 else Vector3.ZERO
		return true
	var push := Vector3.ZERO
	for q: Array in w.spots:
		var d: Vector3 = h.position - q[1]
		d.y = 0.0
		if q[3] != "eye" and d.length() < float(q[2]) + 0.45 and _sees(int(q[4])):
			push += (d.normalized() if d.length() > 0.05 else Vector3.RIGHT) / maxf(0.2, q[0])
			if q[0] < 0.25 and d.length() < float(q[2]):
				h.script_dir = d.normalized()
				h.act("dodge")
	if push != Vector3.ZERO:
		h.script_dir = push.normalized()
		return true
	if fight.foes.is_empty():
		h.script_dir = Vector3.ZERO
	return fight.foes.is_empty()


## Wears whatever counts for more, and tries every new book as soon as it is read. Players choose for themselves.
static func dress_up() -> void:
	if Me.d.arts.known.size() != int(Me.get_meta("read", 0)):
		Me.set_meta("read", Me.d.arts.known.size())
		for slot: String in Arts.SLOTS:
			var ids := Arts.of(slot).filter(func(id: String) -> bool: return Arts.layer(Me.d.arts, id) > 0)
			if not ids.is_empty():
				Arts.choose(Me.d.arts, ids[randi() % ids.size()])
	for i in range(Me.d.gear.bag.size() - 1, -1, -1):
		var it: Dictionary = Me.d.gear.bag[i]
		if Gear.score(it) > Gear.score(Me.d.gear.on.get(it.slot, {})):
			Me.wear(i)


## Which way to jump, or zero when nothing threatens. Each threat is read once: seen or missed.
func _danger(h: Hero) -> Vector3:
	for f in fight.foes:
		if f is Wolf and f.state == "leap" and f.t > 0.26 and f.t < 0.6 and f.to_hero().length() < 4.0:
			if _sees(f.get_instance_id() * 7 + int(fight.clock)):
				var n := f.to_hero().normalized()
				return Vector3(n.z, 0, -n.x) * _side
		if f is Wraith and f.state == "cut" and f.t > 0.38 and f.t < 0.62 and f.to_hero().length() < 2.7 and _sees(f.get_instance_id() * 5 + int(fight.clock)):
			return f.to_hero().normalized()
	for f in fight.foes:
		var v := f.threat()
		if v != Vector3.ZERO and _sees(f.get_instance_id() * 3 + int(fight.clock * 1.25)):
			return v
	for o in fight.orbs:
		var d := h.position - o.position
		d.y = 0.0
		if d.length() < 1.5 and d.dot(o.vel) > 0.0 and _sees(o.get_instance_id()):
			var n := o.vel.normalized()
			return Vector3(n.z, 0, -n.x) * _side
	for q: Array in fight._queue:
		var d: Vector3 = h.position - q[2]
		if q[0] < 0.4 and d.length() < float(q[3]) + 0.2 and _sees(hash(q[2])):
			return d.normalized() if d.length() > 0.05 else Vector3.RIGHT
	return Vector3.ZERO


func _sees(key: int) -> bool:
	if not _read.has(key):
		_read[key] = randf() < skill
	return _read[key]
