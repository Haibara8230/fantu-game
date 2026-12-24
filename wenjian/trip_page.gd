class_name TripPage
extends RefCounted
## The map of a walk (云游): nine stages from left to right, the ways between them, and the choice of the next one.

const GOLD := Color(0.93, 0.78, 0.48)
const PALE := Color(0.90, 0.93, 0.93)
const TINT := {"fight": Color(0.80, 0.80, 0.78), "elite": Color(0.95, 0.36, 0.26), "tide": Color(0.96, 0.58, 0.24), "guard": Color(1.0, 0.74, 0.36), "event": Color(0.52, 0.80, 0.96), "rest": Color(0.52, 0.86, 0.58), "market": Color(0.96, 0.80, 0.40), "boss": Color(0.98, 0.28, 0.20)}

var m: Menu
var at := 0                 # which of the open ones
var _rows: Array = []
var _open: Array = []
var _spots: Array[Rect2] = []
var _pic: Texture2D
var _t := 0.0
var _who := Rect2()         # where the companion is shown
var _faces := {}


func _init(menu: Menu) -> void:
	m = menu


func ready() -> void:
	var t: Dictionary = Me.d.trip
	_rows = Trip.map(t.seed, t.done)
	_open = Trip.open(t, _rows)
	at = _open.size() / 2
	_t = 0.0
	if _pic == null and ResourceLoader.exists("res://ui/map.jpg"):
		_pic = load("res://ui/map.jpg")


func _place(q: Dictionary, full: Vector2) -> Vector2:
	return Vector2(190.0 + float(q.row) / (Trip.ROWS - 1) * (full.x - 400.0), 235.0 + float(q.x) * (full.y - 540.0))


func input(e: InputEvent) -> void:
	if _open.is_empty():
		return
	if _may_ask() and (e is InputEventKey and e.pressed and not e.echo and e.physical_keycode in [KEY_Q, KEY_TAB] or e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT and _who.has_point(e.position)):
		Bond.ask_next(Me.d)
		Me.refresh()
		Me.write()
		m.world.fight.snd.play("cloth", -10.0, 1.2)
		return
	if e is InputEventMouseMotion:
		for i in _spots.size():
			if _spots[i].has_point(e.position) and at != i:
				at = i
				m.world.fight.snd.play("cloth", -18.0, 1.6)
	elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		for i in _spots.size():
			if _spots[i].has_point(e.position):
				at = i
				go()
				return
	elif e is InputEventKey and e.pressed and not e.echo:
		match e.physical_keycode:
			KEY_UP, KEY_W, KEY_LEFT, KEY_A: at = posmod(at - 1, _open.size())
			KEY_DOWN, KEY_S, KEY_RIGHT, KEY_D: at = posmod(at + 1, _open.size())
			KEY_1, KEY_2, KEY_3, KEY_4:
				if e.physical_keycode - KEY_1 < _open.size():
					at = e.physical_keycode - KEY_1
			KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_E: go()
			KEY_T:
				if Me.ready_to_rise():
					m.page = ""
					m.world.sit()
			KEY_ESCAPE:
				if m.world.trip:
					m.page = ""
					m.world.go("terrace")
				else:
					m.open("title")


## Who comes along is settled before the first step.
func _may_ask() -> bool:
	return (Me.d.trip.trail as Array).is_empty() and not Bond.may(Me.d).is_empty()


## Sets out for the chosen place.
func go() -> void:
	if _t < 0.35:
		return
	Me.d.trip.next = _open[at]
	Me.write()
	m.world.fight.snd.play("draw", -8.0)
	var n := Trip.here(Me.d.trip)
	m.page = ""
	m.world.go(n.place, {"trip": true})


func draw(full: Vector2, a: float) -> void:
	_t += 0.016
	_spots.clear()
	m.draw_rect(Rect2(Vector2.ZERO, full), Color(0.012, 0.016, 0.024, a))
	if _pic:
		var k := maxf(full.x / _pic.get_width(), full.y / _pic.get_height())
		var s := _pic.get_size() * k
		m.draw_texture_rect(_pic, Rect2((full - s) * 0.5, s), false, Color(0.62, 0.62, 0.66, a))
	for i in 10:
		m.draw_rect(Rect2(Vector2(i * 14.0, i * 14.0), full - Vector2(i * 28.0, i * 28.0)), Color(0.01, 0.014, 0.02, 0.085 * (10 - i) * a), false, 14.0)
	var t: Dictionary = Me.d.trip
	m._text("云游　第%s程" % Hud.han(int(t.done) + 1), Vector2(110, 96), 64, Color(GOLD, a), m._brush, false, 0.06)
	var done: int = t.trail.size()
	# the ways
	for r in _rows.size() - 1:
		for i in _rows[r].size():
			var q: Dictionary = _rows[r][i]
			for k: int in q.to:
				var walked: bool = r + 1 < done and t.trail[r] == i and t.trail[r + 1] == k
				var may: bool = r == done - 1 and t.trail[r] == i
				_way(_place(q, full), _place(_rows[r + 1][k], full), Color(GOLD, 0.95 * a) if walked else (Color(GOLD, 0.75 * a) if may else Color(PALE, (0.10 if r < done - 1 else 0.26) * a)), walked)
	# the places
	for r in _rows.size():
		for i in _rows[r].size():
			var q: Dictionary = _rows[r][i]
			var p := _place(q, full)
			var been: bool = r < done and t.trail[r] == i
			var can: int = _open.find(i) if r == done else -1
			var on := can >= 0 and can == at
			var big := 44.0 if q.kind == "boss" else 31.0
			var c: Color = TINT[q.kind]
			var v := 1.0 if can >= 0 or been else (0.28 if r < done else 0.72)
			if can >= 0:
				_spots.append(Rect2(p - Vector2(52, 52), Vector2(104, 104)))
				var beat := 0.5 + 0.5 * sin(m._t * 3.4 + i)
				for g in 4:
					m.draw_arc(p, big + 6.0 + g * 3.0 + (4.0 if on else 0.0), 0, TAU, 48, Color(c if on else GOLD, a * (0.42 if on else 0.16 + 0.12 * beat) * (1.0 - g / 4.0)), 3.0, true)
			m.draw_circle(p, big + (4.0 if on else 0.0), Color(0.03, 0.036, 0.045, 0.94 * a))
			m.draw_arc(p, big + (4.0 if on else 0.0), 0, TAU, 56, Color(GOLD if been else c, v * a), 3.0 if on else 2.0, true)
			m._text(Trip.KINDS[q.kind][0], p - Vector2(0, 1), (54.0 if q.kind == "boss" else 38.0) + (5.0 if on else 0.0), Color(c.lerp(Color.WHITE, 0.25 if on else 0.0), v * a * (0.55 if been else 1.0)), m._brush, true, 0.05)
			if been:
				m.draw_line(p + Vector2(-big * 0.5, big * 0.4), p + Vector2(big * 0.55, -big * 0.45), Color(GOLD, 0.8 * a), 3.0, true)
	if _open.is_empty():
		return
	_company(full, a)
	# what is known about the chosen one
	var n: Dictionary = _rows[done][_open[at]]
	var y := full.y - 190.0
	m.draw_polygon(PackedVector2Array([Vector2(0, y - 60), Vector2(full.x, y - 60), Vector2(full.x, full.y), Vector2(0, full.y)]), PackedColorArray([Color(0.01, 0.014, 0.02, 0), Color(0.01, 0.014, 0.02, 0), Color(0.01, 0.014, 0.02, 0.94 * a), Color(0.01, 0.014, 0.02, 0.94 * a)]))
	m._text(n.name, Vector2(110, y + 38), 54, Color(PALE, a), m._brush, false, 0.05)
	m._text(Trip.SKY_NAME[Trip.sky(n)], Vector2(130 + 56 * (n.name as String).length(), y + 44), 24, Color(0.66, 0.80, 0.92, 0.9 * a), null, false)
	m._text(Trip.KINDS[n.kind][1], Vector2(110, y + 96), 28, Color(TINT[n.kind], a), null, false)
	m._text(Trip.KINDS[n.kind][2], Vector2(260 if n.kind != "boss" else 320, y + 96), 24, Color(PALE, 0.8 * a), null, false)
	var x := full.x * 0.52
	m._text("气血　%d%%" % roundi(float(t.hp) * 100.0), Vector2(x, y + 36), 24, Color(PALE, a), null, false)
	m.draw_rect(Rect2(x, y + 58, 260, 7), Color(1, 1, 1, 0.12 * a))
	m.draw_rect(Rect2(x, y + 58, 260 * float(t.hp), 7), Color(0.76, 0.16, 0.12, a))
	m._text("灵石　%d　　回春丹　%d　　%s" % [int(Me.d.bag.get("stone", 0)), int(Me.d.bag.get("pill", 0)), Realm.title(Me.d.level)], Vector2(x, y + 96), 22, Color(GOLD, a), null, false)
	m._text("回车 动身　　Esc 回标题" + ("　　T 打坐突破" if Me.ready_to_rise() else ""), Vector2(full.x - 330, y + 38), 22, Color(PALE, 0.75 * a))


## The one who comes along: face, how close they are, and what he does.
func _company(full: Vector2, a: float) -> void:
	var id: String = Me.d.mates.with
	if id == "" and not _may_ask():
		return
	var at_ := Vector2(full.x - 620, 60)
	_who = Rect2(at_ - Vector2(20, 14), Vector2(550, 136))
	var hot := _may_ask()
	m.draw_rect(_who, Color(0.02, 0.026, 0.036, 0.72 * a))
	m.draw_rect(_who, Color(GOLD, (0.55 + 0.25 * sin(m._t * 3.0) if hot else 0.22) * a), false, 1.5)
	var c := at_ + Vector2(48, 54)
	m.draw_circle(c, 47, Color(0.10, 0.14, 0.17, a))
	if id == "":
		m._text("独", c, 50, Color(PALE, 0.6 * a), m._brush)
		m._text("一个人走", at_ + Vector2(118, 30), 36, Color(PALE, a), m._brush, false, 0.05)
		m._text("路上清静，也没有人替你看着背后。", at_ + Vector2(118, 72), 19, Color(PALE, 0.75 * a), null, false)
	else:
		if not _faces.has(id):
			_faces[id] = Hud.round_face(load("res://ui/faces/%s.png" % id))
		m.draw_texture_rect(_faces[id], Rect2(c - Vector2.ONE * 45, Vector2.ONE * 90), false, Color(1, 1, 1, a))
		var k := Bond.tier(Me.d, id)
		m._text(Bond.MATES[id].name, at_ + Vector2(118, 22), 36, Color(PALE, a), m._brush, false, 0.05)
		m._text(Bond.TIERS[k], at_ + Vector2(136 + 34 * (Bond.MATES[id].name as String).length(), 26), 20, Color(GOLD, a), null, false)
		for i in 4:
			var q := at_ + Vector2(410 + i * 24, 26)
			m.draw_colored_polygon(PackedVector2Array([q + Vector2(-8, 0), q + Vector2(0, -8), q + Vector2(8, 0), q + Vector2(0, 8)]), Color(GOLD, a) if i <= k else Color(PALE, 0.16 * a))
		var way: String = Bond.MATES[id].way
		m._text(way.substr(0, 21), at_ + Vector2(118, 56), 18, Color(PALE, 0.8 * a), null, false)
		m._text(way.substr(21), at_ + Vector2(118, 80), 18, Color(PALE, 0.8 * a), null, false)
		var has: Array[String] = []
		for i in range(1, k + 1):
			has.append(Bond.MATES[id].gift if i == 1 else Bond.BRINGS[i])
		m._text("　".join(has) if k > 0 else "再走近些：" + String(Bond.MATES[id].gift), at_ + Vector2(118, 106), 17, Color(GOLD, (0.95 if k > 0 else 0.5) * a), null, false)
	if hot:
		m._text("Q 换人", _who.position + Vector2(_who.size.x - 78, _who.size.y + 20), 19, Color(PALE, 0.7 * a), null, false)


## A brush line between two places, bent a little, dotted where nobody has walked.
func _way(from: Vector2, to: Vector2, c: Color, whole: bool) -> void:
	var bend := Vector2(0, (to.y - from.y) * 0.18 + 12.0 * sin(from.y))
	var pts := PackedVector2Array()
	for i in 25:
		var u := i / 24.0
		pts.append(from.lerp(to, u) + bend * sin(u * PI) * (0.5 - u) * 2.0)
	var l := 0.0
	for i in 24:
		var u := i / 24.0
		var far := minf(pts[i].distance_to(from), pts[i + 1].distance_to(to))
		if far > 40.0 and (whole or i % 2 == 0):
			m.draw_line(pts[i], pts[i + 1], c, 3.5 if whole else 2.5, true)
		l += u
