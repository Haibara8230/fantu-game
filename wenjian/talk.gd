class_name Talk
extends Control
## The conversation box: portrait, name, words written out, answers.

signal ended(to: String)          # "@wood" and the like, or ""

const GOLD := Color(0.88, 0.74, 0.46)
const PALE := Color(0.90, 0.93, 0.93)

var world: Node3D
var node := ""
var line := 0
var at := 0
var asking := false
var _t := 0.0
var _shown := 0.0
var _open := 0.0
var _asks: Array = []
var _spots: Array[Rect2] = []
var _font: Font
var _brush: Font
var _faces := {}
var _gains: Array[String] = []
var _gain_t := 99.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_font = load("res://ui/LXGWWenKaiLite-Medium.ttf")
	_brush = load("res://ui/MaShanZheng.ttf")


func busy() -> bool:
	return node != ""


func begin(who: String) -> void:
	_go(Tale.start(who))


func _go(id: String) -> void:
	id = Tale.toss(id)
	if id == "" or id.begins_with("@"):
		node = ""
		_open = 0.0
		ended.emit(id)
		return
	node = id
	line = 0
	at = 0
	asking = false
	_shown = 0.0


func _said() -> Array:
	return Tale.node(node).say[line]


func _next() -> void:
	var n: Dictionary = Tale.node(node)
	if asking:
		var a: Array = _asks[at]
		Tale.answer(a)
		_go(a[1])
		return
	if _shown < (_said()[1] as String).length():
		_shown = 999.0
		return
	if line + 1 < n.say.size():
		line += 1
		_shown = 0.0
		return
	var got := Tale.settle(node)
	var h: Hero = world.hero
	if n.has("heal"):
		h.heal(n.heal)
		got.append("气血　+%d%%" % roundi(float(n.heal) * 100.0))
	if n.has("hurt"):
		h.hp = maxf(1.0, h.hp - float(Me.s.hp) * float(n.hurt))
		got.append("气血　−%d%%" % roundi(float(n.hurt) * 100.0))
	if not got.is_empty():
		_gains = got
		_gain_t = 0.0
		world.fight.snd.play("bell", -10.0, 1.5)
	_asks = n.get("ask", []).filter(func(a: Array) -> bool: return Tale.holds(a[2] if a.size() > 2 else {}))
	if _asks.is_empty():
		_go(n.get("to", ""))
	else:
		asking = true
		at = 0


func _process(delta: float) -> void:
	_t += delta
	_gain_t += delta
	_open = move_toward(_open, 1.0 if busy() else 0.0, delta * 5.0)
	if busy():
		_shown += delta * 34.0
	queue_redraw()


func _input(e: InputEvent) -> void:
	if not busy() or world.menu.page != "":
		return
	if e is InputEventKey and e.pressed:
		match e.physical_keycode:
			KEY_E, KEY_SPACE, KEY_ENTER, KEY_KP_ENTER, KEY_J:
				if not e.echo:
					_next()
			KEY_UP, KEY_W:
				at = posmod(at - 1, maxi(1, _asks.size()))
			KEY_DOWN, KEY_S:
				at = posmod(at + 1, maxi(1, _asks.size()))
			KEY_1, KEY_2, KEY_3:
				if asking and e.physical_keycode - KEY_1 < _asks.size():
					at = e.physical_keycode - KEY_1
					_next()
			KEY_ESCAPE:
				return
		get_viewport().set_input_as_handled()
	elif e is InputEventMouseMotion and asking:
		for i in _spots.size():
			if _spots[i].has_point(e.position):
				at = i
	elif e is InputEventMouseButton:
		if e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			if not asking:
				_next()
			else:
				for i in _spots.size():
					if _spots[i].has_point(e.position):
						at = i
						_next()
						break
		get_viewport().set_input_as_handled()


func _face(who: String) -> Texture2D:
	if not _faces.has(who):
		var p := "res://ui/faces/%s.png" % {"guest": "zu", "zhou": "man"}.get(who, who)
		_faces[who] = load(p) if ResourceLoader.exists(p) else null
	return _faces[who]


func _put(s: String, p: Vector2, size_: int, c: Color, f: Font = null) -> void:
	f = f if f else _font
	draw_string_outline(f, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size_, int(maxf(3.0, size_ * 0.16)), Color(0.02, 0.03, 0.04, c.a * 0.75))
	draw_string(f, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size_, c)


func _draw() -> void:
	var full := get_viewport_rect().size
	_spots.clear()
	if _gain_t < 3.2:
		var g := smoothstep(0.0, 0.3, _gain_t) * (1.0 - smoothstep(2.6, 3.2, _gain_t))
		for i in _gains.size():
			var w := _font.get_string_size(_gains[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x
			var y := full.y * 0.30 + i * 58.0 - 14.0 * smoothstep(0.0, 0.5, _gain_t)
			_band(Vector2(full.x * 0.5, y - 10.0), 250.0, 24.0, Color(0.05, 0.05, 0.05, 0.75 * g))
			_put(_gains[i], Vector2((full.x - w) * 0.5, y), 30, Color(GOLD, g))
	if not busy():
		return
	var a := _open
	var s := _said()
	var who: String = s[0]
	var top := full.y - 290.0 + 40.0 * (1.0 - a)
	var c0 := Color(0.012, 0.018, 0.026, 0.0)
	var c1 := Color(0.012, 0.018, 0.026, 0.93 * a)
	draw_polygon(PackedVector2Array([Vector2(0, top - 70), Vector2(full.x, top - 70), Vector2(full.x, top + 60), Vector2(0, top + 60)]), PackedColorArray([c0, c0, c1, c1]))
	draw_rect(Rect2(0, top + 60, full.x, full.y - top - 60), c1)
	var left := 300.0
	var pic := _face(who) if who != "" else null
	if pic:
		var h := 620.0
		var w := h * pic.get_width() / pic.get_height()
		var right := who == "shen"
		var x := full.x - w - 70.0 if right else 60.0
		draw_texture_rect(pic, Rect2(x, full.y - h + 30.0 * (1.0 - a), w, h), false, Color(1, 1, 1, a))
		left = 60.0 + w + 30.0 if not right else 300.0
	var y := top + 96.0
	if who != "":
		_put(Lore.NAMES[who], Vector2(left, y), 46, Color(GOLD, a), _brush)
		draw_line(Vector2(left, y + 18), Vector2(left + 300, y + 18), Color(GOLD, 0.35 * a), 1.0)
	var words := (s[1] as String).substr(0, int(_shown))
	var per := int((full.x - left - (560.0 if pic and who == "shen" else 260.0)) / 33.0)
	var ink := Color(PALE, a) if who != "" else Color(0.72, 0.78, 0.82, a)
	var row := 0
	while words != "":
		var n := mini(per, words.length())
		if n < words.length() and words[n] in "，。、？！…”":
			n += 1
		_put(words.substr(0, n), Vector2(left, y + 74 + row * 46), 32, ink)
		words = words.substr(n)
		row += 1
	if asking:
		var w := 560.0
		var x := full.x * 0.5 - w * 0.5 + 200.0
		var y0 := top - 70.0 - _asks.size() * 66.0
		for i in _asks.size():
			var r := Rect2(x, y0 + i * 66.0, w, 56.0)
			_spots.append(r)
			var on := i == at
			_band(r.get_center(), w * 0.5, 27.0, Color(0.10, 0.13, 0.15, 0.95) if on else Color(0.03, 0.04, 0.05, 0.86))
			if on:
				draw_polyline(PackedVector2Array([r.position + Vector2(14, 1), r.position + Vector2(w - 14, 1)]), Color(GOLD, 0.8), 1.5)
				draw_polyline(PackedVector2Array([r.position + Vector2(14, 55), r.position + Vector2(w - 14, 55)]), Color(GOLD, 0.8), 1.5)
			_put(_asks[i][0], r.position + Vector2(44, 38), 28, GOLD if on else PALE)
	elif _shown >= (s[1] as String).length():
		var p := Vector2(full.x - 120.0, full.y - 52.0 + 5.0 * sin(_t * 4.0))
		draw_colored_polygon(PackedVector2Array([p + Vector2(-11, -7), p + Vector2(11, -7), p + Vector2(0, 8)]), Color(GOLD, 0.9))


## A strip with pointed ends.
func _band(c: Vector2, w: float, h: float, col: Color) -> void:
	draw_colored_polygon(PackedVector2Array([c + Vector2(-w, 0), c + Vector2(-w + h * 0.6, -h), c + Vector2(w - h * 0.6, -h), c + Vector2(w, 0), c + Vector2(w - h * 0.6, h), c + Vector2(-w + h * 0.6, h)]), col)
