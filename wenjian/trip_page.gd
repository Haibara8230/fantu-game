class_name TripPage
extends RefCounted
## The map of a walk (云游): nine stages from left to right, the ways between them, and the choice of the next one.

const GOLD := Color(0.93, 0.78, 0.48)
const PALE := Color(0.90, 0.93, 0.93)
const TINT := {"fight": Color(0.80, 0.80, 0.78), "elite": Color(0.95, 0.36, 0.26), "tide": Color(0.96, 0.58, 0.24), "event": Color(0.52, 0.80, 0.96), "rest": Color(0.52, 0.86, 0.58), "market": Color(0.96, 0.80, 0.40), "boss": Color(0.98, 0.28, 0.20)}

var m: Menu
var at := 0                 # which of the open ones
var _rows: Array = []
var _open: Array = []
var _spots: Array[Rect2] = []
var _pic: Texture2D
var _t := 0.0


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
