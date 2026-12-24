class_name GearPage
extends RefCounted
## The page of things worn and carried. Menu draws it and passes the input on.

const COLS := 6
const CELL := 104.0

var menu: Menu
var at := 0                 # which of the carried
var melting := -1           # asked to melt this one; a second press does it
var _pics := {}
var _spots: Array = []      # [Rect2, "bag" or slot, index]


func _init(m: Menu) -> void:
	menu = m


func _bag() -> Array:
	return Me.d.gear.bag


func input(e: InputEvent) -> void:
	var n := _bag().size()
	if e is InputEventMouseMotion:
		for s: Array in _spots:
			if s[0].has_point(e.position) and str(s[1]) == "bag" and at != s[2]:
				at = s[2]
				melting = -1
	elif e is InputEventMouseButton and e.pressed:
		for s: Array in _spots:
			if s[0].has_point(e.position):
				if s[1] == "bag":
					at = s[2]
					if e.button_index == MOUSE_BUTTON_LEFT:
						_wear()
					elif e.button_index == MOUSE_BUTTON_RIGHT:
						_melt()
				elif e.button_index == MOUSE_BUTTON_LEFT:
					Me.take_off(s[1])
					menu.world.fight.snd.play("cloth", -8.0)
				return
	elif e is InputEventKey and e.pressed and n > 0:
		var was := at
		match e.physical_keycode:
			KEY_LEFT, KEY_A: at = maxi(0, at - 1)
			KEY_RIGHT, KEY_D: at = mini(n - 1, at + 1)
			KEY_UP, KEY_W: at = at - COLS if at >= COLS else at
			KEY_DOWN, KEY_S: at = mini(n - 1, at + COLS)
			KEY_ENTER, KEY_KP_ENTER, KEY_SPACE: _wear()
			KEY_X, KEY_DELETE: _melt()
		if at != was:
			melting = -1


func _wear() -> void:
	if at < _bag().size():
		Me.wear(at)
		melting = -1
		at = mini(at, maxi(0, _bag().size() - 1))
		menu.world.fight.snd.play("cloth", -6.0)
		menu.world.hero.hp = minf(menu.world.hero.hp, Me.s.hp)


## Good things are asked about twice.
func _melt() -> void:
	if at >= _bag().size():
		return
	if int(_bag()[at].grade) >= 2 and melting != at:
		melting = at
		return
	Me.melt(at)
	melting = -1
	at = mini(at, maxi(0, _bag().size() - 1))
	menu.world.fight.snd.play("shard", -8.0, 0.8)


func draw(full: Vector2, a: float) -> void:
	_spots.clear()
	var left := full.x * 0.5 - 760.0
	var worn: Dictionary = Me.d.gear.on
	menu._text("佩戴", Vector2(left, 190), 30, Color(Menu.GOLD, a), menu._brush, false, 0.05)
	for i in 4:
		var slot: String = Gear.SLOTS[i]
		var r := Rect2(left, 224 + i * 156.0, 128, 128)
		_spots.append([r, slot, 0])
		var it: Dictionary = worn.get(slot, {})
		_icon(r, it, a, false)
		if it.is_empty():
			menu._text(Gear.SLOT_NAME[slot], r.get_center(), 24, Color(Menu.PALE, 0.35 * a))
		else:
			menu._text(Gear.title(it), Vector2(r.end.x + 18, r.position.y + 26), 25, Color(_tint(it), a), null, false)
			var y := r.position.y + 58
			for k: String in it.mods:
				if y < r.end.y:
					menu._text(Gear.line(k, it.mods[k]), Vector2(r.end.x + 18, y), 16, Color(Menu.PALE, 0.72 * a), null, false)
				y += 23
	var x := left + 440.0
	menu._text("行囊　%d / %d" % [_bag().size(), Gear.FULL], Vector2(x, 190), 30, Color(Menu.GOLD, a), menu._brush, false, 0.05)
	for i in Gear.FULL:
		var r := Rect2(x + (i % COLS) * (CELL + 10), 224 + (i / COLS) * (CELL + 10), CELL, CELL)
		_spots.append([r, "bag", i])
		_icon(r, _bag()[i] if i < _bag().size() else {}, a, i == at and i < _bag().size())
	if _bag().is_empty():
		menu._text("还没有多余的东西。妖物和对手身上会有。", Vector2(x + 340, 450), 22, Color(Menu.PALE, 0.55 * a))
	elif at < _bag().size():
		var it: Dictionary = _bag()[at]
		_card(Vector2(x + COLS * (CELL + 10) + 26, 224), it, "", a)
		if worn.has(it.slot):
			_card(Vector2(x, 224 + 4 * (CELL + 10) + 20), worn[it.slot], "身上的", a)
		var hint := "左键 换上　右键 炼化（修为 +%d）" % Gear.MELT[it.grade]
		if melting == at:
			hint = "再按一次右键，炼化 %s" % Gear.title(it)
		menu._text(hint, Vector2(x + 340, full.y - 100), 21, Color(Color(0.95, 0.5, 0.35) if melting == at else Menu.PALE, 0.85 * a))


func _tint(it: Dictionary) -> Color:
	return (Boons.TINT[it.grade] as Color).lerp(Color.WHITE, 0.15)


func _icon(r: Rect2, it: Dictionary, a: float, on: bool) -> void:
	menu.draw_rect(r, Color(0.04, 0.055, 0.07, 0.85 * a))
	if not it.is_empty():
		var c: Color = Boons.TINT[it.grade]
		menu.draw_texture_rect(picture(it), r.grow(-3), false, Color(1, 1, 1, a))
		# worth shows as light from below
		var lo := Color(c, 0.42 * a)
		menu.draw_polygon(PackedVector2Array([r.position + Vector2(3, r.size.y * 0.5), Vector2(r.end.x - 3, r.position.y + r.size.y * 0.5), r.end - Vector2(3, 3), Vector2(r.position.x + 3, r.end.y - 3)]), PackedColorArray([Color(c, 0.0), Color(c, 0.0), lo, lo]))
		menu.draw_rect(r, Color(c, a), false, 2.0)
	else:
		menu.draw_rect(r, Color(Menu.PALE, 0.14 * a), false, 1.0)
	if on:
		menu.draw_rect(r.grow(4), Color(Menu.GOLD, a), false, 2.0)


func picture(it: Dictionary) -> Texture2D:
	var n := "%s%d" % [it.slot, Gear.tier(it)]
	if not _pics.has(n):
		_pics[n] = load("res://ui/gear/%s.jpg" % n)
	return _pics[n]


func _card(p: Vector2, it: Dictionary, head: String, a: float) -> void:
	var small := head != ""
	var w := 674.0 if small else 372.0
	var h := 176.0 if small else 446.0
	menu.draw_rect(Rect2(p, Vector2(w, h)), Color(0.03, 0.042, 0.055, 0.85 * a))
	menu.draw_rect(Rect2(p, Vector2(w, h)), Color(_tint(it), 0.5 * a), false, 1.5)
	menu._text(Gear.title(it), p + Vector2(20, 34), 28, Color(_tint(it), a), null, false)
	menu._text("%s · %s%s" % [Boons.GRADE[it.grade], Gear.SLOT_NAME[it.slot], "　" + head if small else ""], p + Vector2(20, 68), 18, Color(Menu.PALE, 0.6 * a), null, false)
	var i := 0
	var other: Dictionary = Me.d.gear.on.get(it.slot, {})
	for k: String in it.mods:
		var q := p + (Vector2(20 + (i % 2) * 320, 104 + (i / 2) * 32) if small else Vector2(20, 112 + i * 36))
		var c: Color = Menu.PALE
		if not small and not other.is_empty():
			var d := float(it.mods[k]) - float(other.mods.get(k, 0.0))
			c = Color(0.60, 0.92, 0.62) if d > 0.05 else (Color(0.95, 0.55, 0.45) if d < -0.05 else c)
		menu._text(Gear.line(k, it.mods[k]), q, 20, Color(c, (1.0 if i == 0 else 0.85) * a), null, false)
		i += 1
	if it.boon != "":
		var b: Dictionary = Boons.ALL[it.boon]
		var q := p + (Vector2(340, 34) if small else Vector2(20, 128 + i * 36))
		menu._text("附 " + b.name, q, 23, Color((Boons.TINT[b.grade] as Color).lerp(Color.WHITE, 0.2), a), null, false)
		if not small:
			var s: String = b.text
			var row := 0
			while s != "":
				menu._text(s.left(18), q + Vector2(0, 32 + row * 26), 17, Color(Menu.PALE, 0.72 * a), null, false)
				s = s.substr(18)
				row += 1
