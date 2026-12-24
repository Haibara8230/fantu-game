class_name ArtsPage
extends RefCounted
## The page of arts: a row for each key, what is known of it, and what the chosen one does. Menu draws it and passes the input on.

const R := 44.0

var menu: Menu
var row := 0
var at := 0                 # which in the row
var _pics := {}
var _spots: Array = []      # [Rect2, row, index]
var _no := 0.0              # says that now is not the time


func _init(m: Menu) -> void:
	menu = m


func ready() -> void:
	at = Arts.of(Arts.SLOTS[row]).find(Me.art(Arts.SLOTS[row]))
	_no = 0.0


func _id() -> String:
	return Arts.of(Arts.SLOTS[row])[at]


func input(e: InputEvent) -> void:
	if e is InputEventMouseMotion:
		for s: Array in _spots:
			if s[0].has_point(e.position) and (row != s[1] or at != s[2]):
				row = s[1]
				at = s[2]
				menu.world.fight.snd.play("cloth", -18.0, 1.6)
	elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		for s: Array in _spots:
			if s[0].has_point(e.position):
				row = s[1]
				at = s[2]
				_take()
				return
	elif e is InputEventKey and e.pressed:
		match e.physical_keycode:
			KEY_LEFT, KEY_A: at = maxi(0, at - 1)
			KEY_RIGHT, KEY_D: at = mini(Arts.of(Arts.SLOTS[row]).size() - 1, at + 1)
			KEY_UP, KEY_W, KEY_DOWN, KEY_S:
				row = posmod(row + (1 if e.physical_keycode in [KEY_DOWN, KEY_S] else -1), Arts.SLOTS.size())
				at = mini(at, Arts.of(Arts.SLOTS[row]).size() - 1)
			KEY_ENTER, KEY_KP_ENTER, KEY_SPACE: _take()


func _take() -> void:
	if Arts.layer(Me.d.arts, _id()) == 0 or Me.art(Arts.SLOTS[row]) == _id():
		return
	if not menu.world.fight.foes.is_empty() or menu.world.fight.state == "fight":
		_no = 2.0
		menu.world.fight.snd.play("clang", -16.0, 0.6)
		return
	Arts.choose(Me.d.arts, _id())
	Me.write()
	menu.world.fight.snd.play("draw", -8.0, 1.1)


func picture(id: String) -> Texture2D:
	var n: String = Arts.ALL[id].icon
	if not _pics.has(n):
		_pics[n] = load("res://ui/%s.png" % n)
	return _pics[n]


func draw(full: Vector2, a: float) -> void:
	_spots.clear()
	_no = maxf(0.0, _no - 0.016)
	var left := full.x * 0.5 - 800.0
	var high := minf(168.0, (full.y - 230.0) / Arts.SLOTS.size())
	for i in Arts.SLOTS.size():
		var slot: String = Arts.SLOTS[i]
		var y := 196.0 + i * high
		menu._text(Arts.SLOT_NAME[slot][0], Vector2(left, y - 12), 36, Color(Menu.GOLD, a if i == row else 0.6 * a), menu._brush, false, 0.05)
		menu._text(Arts.SLOT_NAME[slot][1], Vector2(left, y + 24), 18, Color(Menu.PALE, 0.55 * a), null, false)
		menu.draw_line(Vector2(left, y + high * 0.5), Vector2(left + 860.0, y + high * 0.5), Color(Menu.PALE, 0.07 * a), 1.0)
		var ids := Arts.of(slot)
		for k in ids.size():
			var c := Vector2(left + 220.0 + k * minf(170.0, 640.0 / maxf(1.0, ids.size() - 1.0)), y - 12)
			_spots.append([Rect2(c - Vector2.ONE * (R + 10), Vector2.ONE * (R + 10) * 2.0), i, k])
			_one(ids[k], c, a, i == row and k == at, Me.art(slot) == ids[k])
	var id := _id()
	var art: Dictionary = Arts.ALL[id]
	var deep := Arts.layer(Me.d.arts, id)
	var tint := (Boons.TINT[art.grade] as Color).lerp(Color.WHITE, 0.2)
	var p := Vector2(left + 960.0, 172.0)
	var box := Rect2(p, Vector2(640.0, full.y - 300.0))
	menu.draw_rect(box, Color(0.03, 0.042, 0.055, 0.82 * a))
	menu.draw_rect(box, Color(tint, 0.45 * a), false, 1.5)
	menu.draw_texture_rect(picture(id), Rect2(p + Vector2(36, 34), Vector2(148, 148)), false, Color(1, 1, 1, a) if deep > 0 else Color(0.10, 0.12, 0.14, a))
	menu._text(art.name if deep > 0 else "？？？", p + Vector2(216, 74), 52, Color(tint, a), menu._brush, false, 0.05)
	menu._text("%s · %s" % [Boons.GRADE[art.grade], Arts.SLOT_NAME[art.slot][0]], p + Vector2(218, 122), 21, Color(Menu.PALE, 0.65 * a), null, false)
	for i in Arts.TOP:
		var q := p + Vector2(226 + i * 30, 160)
		menu.draw_colored_polygon(PackedVector2Array([q + Vector2(-9, 0), q + Vector2(0, -9), q + Vector2(9, 0), q + Vector2(0, 9)]), Color(Menu.GOLD, a) if i < deep else Color(Menu.PALE, 0.15 * a))
	var y := p.y + 232.0
	if deep == 0:
		for s: String in (["还没有得到这一件。", "领头的那些人，身上多半带着。"] if art.slot == "relic" else ["还没有读到这一本。", "拦路的人、难缠的东西身上会有，", "云游路上的市集也卖。"]):
			menu._text(s, Vector2(p.x + 40, y), 23, Color(Menu.PALE, 0.7 * a), null, false)
			y += 38.0
		return
	var s: String = art.text
	while s != "":
		menu._text(s.left(24), Vector2(p.x + 40, y), 23, Color(Menu.PALE, 0.92 * a), null, false)
		s = s.substr(24)
		y += 36.0
	y += 26.0
	for l: Array in _facts(id, deep):
		menu._text(l[0], Vector2(p.x + 40, y), 21, Color(Menu.PALE, 0.55 * a), null, false)
		menu._text(l[1], Vector2(p.x + 220, y), 23, Color(Menu.PALE, 0.95 * a), null, false)
		y += 38.0
	y += 14.0
	menu._text(("再得一件，更进一重：%s" if art.slot == "relic" else "再得一本，更进一重：%s") % ("间隔更短。" if art.slot == "dodge" else "威力加一成二。") if deep < Arts.TOP else "已到尽处。", Vector2(p.x + 40, y), 19, Color(Menu.GOLD, 0.8 * a), null, false)
	var hint := "正在用" if Me.art(art.slot) == id else "左键 换上"
	if _no > 0.0:
		hint = "交手的时候换不了。"
	menu._text(hint, Vector2(box.get_center().x, box.end.y - 38), 24, Color(Color(0.95, 0.55, 0.45) if _no > 0.0 else Menu.GOLD, a))


func _facts(id: String, deep: int) -> Array:
	var out := []
	if Arts.ALL[id].slot == "slash":
		return [["每一剑", "%d%%" % roundi(100.0 * float(Arts.ALL[id].power) * Arts.force(Me.d.arts, id))], ["出手", "%d%%" % roundi(100.0 * float(Arts.ALL[id].rate))]]
	var m: Dictionary = Book.MOVES[id]
	if m.has("power"):
		var n := int(m.get("count", 1))
		out.append(["威力", "攻击的 %d%%%s" % [roundi(100.0 * float(m.power) * Arts.force(Me.d.arts, id)), "　×%d" % n if n > 1 else ""]])
	if m.has("cost"):
		out.append(["真气", "%d" % m.cost])
	if m.has("will"):
		out.append(["剑意", "攒满"])
	else:
		out.append(["间隔", "%.1f 息" % (float(m.cool) * float(Me.s.haste) / (Arts.force(Me.d.arts, id) if Arts.ALL[id].slot == "dodge" else 1.0))])
	return out


func _one(id: String, c: Vector2, a: float, on: bool, used: bool) -> void:
	var art: Dictionary = Arts.ALL[id]
	var deep := Arts.layer(Me.d.arts, id)
	menu.draw_circle(c, R + 3, Color(0.02, 0.03, 0.035, 0.9 * a))
	menu.draw_texture_rect(picture(id), Rect2(c - Vector2.ONE * R, Vector2.ONE * R * 2.0), false, Color(1, 1, 1, a) if deep > 0 else Color(0.09, 0.11, 0.13, a))
	if deep == 0:
		menu._text("？", c, 40, Color(Menu.PALE, 0.35 * a), menu._brush)
	if used:
		menu.draw_arc(c, R + 6, 0, TAU, 64, Color(Menu.GOLD, a), 4.0, true)
	if on:
		menu.draw_arc(c, R + 12, 0, TAU, 64, Color(Menu.PALE, 0.75 * a), 2.0, true)
	menu._text(art.name if deep > 0 else "未得", c + Vector2(0, R + 22), 19, Color((Boons.TINT[art.grade] as Color).lerp(Color.WHITE, 0.25), (1.0 if deep > 0 else 0.4) * a))
