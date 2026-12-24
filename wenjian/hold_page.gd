class_name HoldPage
extends RefCounted
## What can be done at one part of the house: raise it a level, and use it. Menu draws it and passes the input on.

const TALL := 74.0

var menu: Menu
var part := "hall"
var at := 0                 # 0 is building; then the offers
var _spots: Array = []      # [Rect2, index]
var _word := ""
var _word_t := 9.0
var _rng := RandomNumberGenerator.new()


func _init(m: Menu) -> void:
	menu = m
	_rng.randomize()


func ready(p: String) -> void:
	part = p
	at = 0 if Hold.hinder(Me.d, p) == "" or Hold.level(Me.d, p) == 0 else 1
	_word = ""
	_word_t = 9.0


func _offers() -> Array:
	return Hold.offers(Me.d, part)


func input(e: InputEvent) -> void:
	var n := _offers().size() + 1
	if e is InputEventMouseMotion:
		for s: Array in _spots:
			if s[0].has_point(e.position) and at != s[1]:
				at = s[1]
				menu.world.fight.snd.play("cloth", -18.0, 1.6)
	elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		for s: Array in _spots:
			if s[0].has_point(e.position):
				at = s[1]
				_do()
				return
	elif e is InputEventKey and e.pressed:
		match e.physical_keycode:
			KEY_UP, KEY_W: at = posmod(at - 1, n)
			KEY_DOWN, KEY_S: at = posmod(at + 1, n)
			KEY_LEFT, KEY_A: at = 0
			KEY_RIGHT, KEY_D: at = maxi(1, at) if n > 1 else 0
			KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
				if not e.echo:
					_do()


func _say(w: String, good: bool) -> void:
	_word = w
	_word_t = 0.0
	menu.world.fight.snd.play("bell" if good else "clang", -8.0 if good else -18.0, 1.4 if good else 0.6)


func _do() -> void:
	if at == 0:
		var no := Hold.hinder(Me.d, part)
		if no != "":
			_say(no, false)
			return
		Hold.build(Me.d, part)
		Me.refresh()
		Me.write()
		menu.world.fight.snd.play("boom", -6.0, 1.2)
		menu.open("")
		menu.world.raised(part)
		return
	var o: Array = _offers()
	if at > o.size():
		return
	var q: Dictionary = o[at - 1]
	if q.no != "":
		_say(q.no, false)
		return
	var w := Hold.act(Me.d, part, q.id, _rng)
	Me.refresh()
	Me.write()
	menu.world.hero.hp = minf(menu.world.hero.hp, Me.s.hp)
	if part == "yard":
		menu.open("")
		menu.world.think_of(q.id)
		return
	_say(w, true)
	at = mini(at, _offers().size())


func draw(full: Vector2, a: float) -> void:
	_spots.clear()
	_word_t += 0.016
	var d: Dictionary = Hold.PARTS[part]
	var l := Hold.level(Me.d, part)
	menu.draw_rect(Rect2(Vector2.ZERO, full), Color(0.012, 0.018, 0.026, 0.80 * a))
	var x := full.x * 0.5 - 800.0
	menu._text(d.name, Vector2(x, 160), 92, Color(Menu.PALE, a), menu._brush, false, 0.05)
	for i in Hold.TOP:
		var q := Vector2(x + 330 + i * 40, 168)
		menu.draw_colored_polygon(PackedVector2Array([q + Vector2(-13, 0), q + Vector2(0, -13), q + Vector2(13, 0), q + Vector2(0, 13)]), Color(Menu.GOLD, a) if i < l else Color(Menu.PALE, 0.15 * a))
	menu._text("灵石 %d" % Hold.stones(Me.d), Vector2(full.x * 0.5 + 640, 160), 28, Color(Menu.GOLD, a), null, false)
	# what each level brings
	for i in Hold.TOP:
		var y := 262.0 + i * 128.0
		var lit := i < l
		menu._text(["一重", "二重", "三重"][i], Vector2(x, y), 32, Color(Menu.GOLD if lit else Menu.PALE, (1.0 if lit else 0.4) * a), menu._brush, false, 0.05)
		var s: String = d.gives[i]
		var row := 0
		while s != "":
			var n := mini(17, s.length())
			if n < s.length() and s[n] in "，。：、":
				n += 1
			menu._text(s.left(n), Vector2(x + 96, y - 4 + row * 32), 22, Color(Menu.PALE, (0.92 if lit else 0.5) * a), null, false)
			s = s.substr(n)
			row += 1
	var no := Hold.hinder(Me.d, part)
	var r := Rect2(x, 680, 470, 84)
	_spots.append([r, 0])
	_box(r, at == 0, no == "", a)
	if l < Hold.TOP:
		menu._text(d.verb if l == 0 else "再修一重", r.position + Vector2(28, 42), 30, Color(Menu.GOLD if no == "" else Menu.PALE, (1.0 if no == "" else 0.5) * a), null, false)
		menu._text("%d 灵石" % Hold.COST[l], Vector2(r.end.x - 130, r.position.y + 42), 24, Color(Menu.PALE, (0.95 if no == "" else 0.5) * a), null, false)
		if no != "":
			menu._text(no, Vector2(x + 4, r.end.y + 30), 20, Color(0.95, 0.60, 0.48, a), null, false)
	else:
		menu._text("都修好了", r.get_center(), 28, Color(Menu.GOLD, 0.8 * a))
	# what can be done here
	var o := _offers()
	var left := x + 560.0
	if o.is_empty():
		menu._text("如今这里什么都做不了。" if l == 0 else "身上还没有可以拿来炼的东西。", Vector2(left + 500, 460), 26, Color(Menu.PALE, 0.55 * a))
	var two := o.size() > 9
	var wide := 506.0 if two else 1040.0
	for i in o.size():
		var q: Dictionary = o[i]
		var b := Rect2(left + (i % 2) * (wide + 20) if two else left, 230 + (i / 2 if two else i) * (TALL + 8), wide, TALL)
		_spots.append([b, i + 1])
		_box(b, at == i + 1, q.no == "", a)
		var k: float = (1.0 if q.no == "" else 0.5) * a
		var tint := Menu.PALE
		if part == "books" or (q.id as String).begins_with("temper "):
			var art := (q.id as String).trim_prefix("temper ")
			tint = (Boons.TINT[Arts.ALL[art].grade] as Color).lerp(Color.WHITE, 0.25)
			menu.draw_texture_rect(menu._arts.picture(art), Rect2(b.position + Vector2(10, 7), Vector2(60, 60)), false, Color(1, 1, 1, k))
		elif part == "forge":
			var it: Dictionary = Me.d.gear.on[(q.id as String).get_slice(" ", 1)]
			tint = (Boons.TINT[it.grade] as Color).lerp(Color.WHITE, 0.2)
			menu.draw_texture_rect(menu._worn.picture(it), Rect2(b.position + Vector2(10, 7), Vector2(60, 60)), false, Color(1, 1, 1, k))
		var in_ := 90.0 if part in ["books", "forge"] else 28.0
		menu._text(q.name, b.position + Vector2(in_, 25), 26, Color(tint, k), null, false)
		menu._text(q.text, b.position + Vector2(in_, 54), 18, Color(Menu.PALE, 0.72 * k), null, false)
		if int(q.cost) > 0:
			menu._text("%d 灵石" % q.cost, Vector2(b.end.x - 110, b.position.y + 38), 21, Color(Menu.GOLD, k), null, false)
		elif part == "yard" and q.id in Me.d.hold.beaten:
			menu._text("胜", Vector2(b.end.x - 60, b.position.y + 38), 34, Color(Menu.GOLD, k), menu._brush)
	if part == "forge" and at > 0 and at <= o.size() and not (o[at - 1].id as String).begins_with("temper "):
		_mods(Me.d.gear.on[(o[at - 1].id as String).get_slice(" ", 1)], Vector2(left, full.y - 128), a)
	if _word_t < 3.0:
		menu._text(_word, Vector2(full.x * 0.5, full.y - 176), 34, Color(Menu.GOLD, a * smoothstep(3.0, 2.2, _word_t)), menu._brush, true, 0.06)
	menu._text("左键 / 回车 选定　Esc 离开", Vector2(full.x * 0.5, full.y - 48), 20, Color(Menu.PALE, 0.6 * a))


## The thing on the anvil, as it is now.
func _mods(it: Dictionary, p: Vector2, a: float) -> void:
	var x := p.x
	for k: String in it.mods:
		menu._text(Gear.line(k, it.mods[k]), Vector2(x, p.y), 21, Color(Menu.GOLD if k == Gear.MAIN[it.slot] else Menu.PALE, 0.9 * a), null, false)
		x += 230.0
	if it.boon != "":
		menu._text("附 " + Boons.ALL[it.boon].name, Vector2(x, p.y), 21, Color((Boons.TINT[Boons.ALL[it.boon].grade] as Color).lerp(Color.WHITE, 0.2), a), null, false)


func _box(r: Rect2, on: bool, may: bool, a: float) -> void:
	menu.draw_rect(r, Color(0.045, 0.06, 0.075, 0.9 * a))
	menu.draw_rect(r, Color(Menu.GOLD, a) if on else Color(Menu.PALE, (0.22 if may else 0.10) * a), false, 2.0 if on else 1.0)
