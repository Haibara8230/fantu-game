class_name Menu
extends Control
## Title, pause, settings, and the choice after a breakthrough. Draws itself; keys and mouse both work.

signal chosen(id: String)

const GOLD := Color(0.88, 0.74, 0.46)
const PALE := Color(0.90, 0.93, 0.93)

var world: Node3D
var page := ""              # "", title, pause, settings, choose, rise
var at := 0
var cards: Array = []
var _items: Array = []      # [id, text]
var _back := "title"
var _t := 0.0
var _font: Font
var _brush: Font
var _pics := {}
var _worn: GearPage
var _road: TripPage
var _arts: ArtsPage
var _hold: HoldPage
var _leaf := 0              # of the page "self": 0 the man, 1 his arts, 2 what he wears, 3 what he carries
var _spots: Array[Rect2] = []


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS
	_worn = GearPage.new(self)
	_road = TripPage.new(self)
	_hold = HoldPage.new(self)
	_arts = ArtsPage.new(self)
	_font = load("res://ui/LXGWWenKaiLite-Medium.ttf")
	_brush = load("res://ui/MaShanZheng.ttf")


func open(p: String) -> void:
	page = p
	at = 0
	if world.fight and world.fight.hud:
		world.fight.hud.queue_redraw()
	_t = 0.0
	match p:
		"title":
			var tale: Dictionary = Me.peek("tale")
			var tried: Dictionary = Me.peek("trial")
			_items = []
			if Tale.may_turn(tale):
				_items.append(["tale_on", Tale.TITLES[int(tale.chapter)]])
			elif tale.place != "" and not tale.flags.has("ch%d_done" % int(tale.chapter)):
				_items.append(["tale", "续前缘"])
			if tale.flags.has("ch4_done"):
				_items.append(["hold", "沈家剑阁"])
			if tale.flags.has("ch1_done"):
				_items.append(["trip", "云游　第%s程%s" % [Hud.han(int(tale.trip.done) + 1), "　续" if tale.trip.on else ""]])
			if tale.place == "" and int(tale.chapter) == 1:
				_items.append(["tale_new", "第一章　旧账"])
			_items.append(["chapters", "选章"])
			if int(tried.trial) > 0 or int(tried.level) > 0:
				_items.append(["go", "试剑　续第%s问" % Hud.han(int(tried.trial) + 1)])
			_items.append(["fresh", "试剑　从头"])
			_items.append_array([["settings", "设置"], ["quit", "离开"]])
		"pause":
			_items = [["resume", "继续"], ["settings", "设置"], ["leave", "回标题"], ["quit", "离开"]]
			get_tree().paused = true
		"settings":
			_items = [["music", ""], ["volume", ""], ["full", ""], ["fine", ""], ["ease", ""], ["shake", ""], ["figures", ""], ["teach", ""], ["back", "返回"]]
		"chapters":
			_items = []
			var at_: Dictionary = Me.peek("tale")
			for i in range(1, Lore.CHAPTERS + 1):
				var was: Dictionary = Me.lying(Me.MARK % i)
				_items.append(["at_%d" % i, "%s　　%s" % [Tale.TITLES[i - 1], "从头" if i == 1 else (Realm.title(was.level) if not was.is_empty() else "借一身行装")]])
				if at_.place != "" and int(at_.chapter) == i:
					at = i - 1
			var last: Dictionary = Me.lying(Me.LAST)
			if not last.is_empty():
				_items.append(["last", "回到先前　　第%s章　%s" % [Hud.han(int(last.chapter)), Realm.title(last.level)]])
			_items.append(["home", "返回"])
		"trip":
			_items = []
			_road.ready()
		"self":
			_items = []
			_arts.ready()
			world.fight.hud.did("self")
			get_tree().paused = true
		"choose":
			_items = cards.map(func(c: String) -> Array: return [c, ""])
		"":
			get_tree().paused = false


## What can be done at one part of the house.
func house(part: String) -> void:
	_hold.ready(part)
	open("hold")


func offer(three: Array) -> void:
	cards = three
	open("choose")


func _process(delta: float) -> void:
	_t += delta / maxf(Engine.time_scale, 0.05)
	queue_redraw()


func _input(e: InputEvent) -> void:
	if page == "":
		if e is InputEventKey and e.pressed and not e.echo and world.fight.state in ["fight", "roam"] and not world._leaving:
			if e.physical_keycode == KEY_ESCAPE:
				open("pause")
				get_viewport().set_input_as_handled()
			elif e.physical_keycode in [KEY_C, KEY_TAB] and not world.talk.busy():
				open("self")
				get_viewport().set_input_as_handled()
		return
	if page in ["choose"] and _t < 0.7:
		return
	if page == "hold":
		get_viewport().set_input_as_handled()
		if e is InputEventKey and e.pressed and not e.echo and e.physical_keycode in [KEY_ESCAPE, KEY_E]:
			open("")
		else:
			_hold.input(e)
		return
	if page == "trip":
		get_viewport().set_input_as_handled()
		_road.input(e)
		return
	if page == "self":
		get_viewport().set_input_as_handled()
		if e is InputEventKey and e.pressed and not e.echo and e.physical_keycode in [KEY_C, KEY_TAB, KEY_ESCAPE]:
			open("")
		elif e is InputEventKey and e.pressed and not e.echo and e.physical_keycode in [KEY_Q, KEY_E]:
			_turn_leaf(posmod(_leaf + (1 if e.physical_keycode == KEY_E else -1), 4))
		elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT and _spots.any(func(r: Rect2) -> bool: return r.has_point(e.position)):
			_turn_leaf(_spots.find_custom(func(r: Rect2) -> bool: return r.has_point(e.position)))
		elif _leaf == 1:
			_arts.input(e)
		elif _leaf == 2:
			_worn.input(e)
		return
	if e is InputEventMouseMotion:
		for i in _spots.size():
			if _spots[i].has_point(e.position) and at != i:
				at = i
				world.fight.snd.play("cloth", -18.0, 1.6)
	elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		for i in _spots.size():
			if _spots[i].has_point(e.position):
				at = i
				_press(1)
				break
		get_viewport().set_input_as_handled()
	elif e is InputEventKey and e.pressed:
		var n := maxi(1, _items.size())
		match e.physical_keycode:
			KEY_UP, KEY_W: at = posmod(at - 1, n)
			KEY_DOWN, KEY_S: at = posmod(at + 1, n)
			KEY_LEFT, KEY_A:
				if page == "choose": at = posmod(at - 1, n)
				elif page == "settings": _press(-1)
			KEY_RIGHT, KEY_D:
				if page == "choose": at = posmod(at + 1, n)
				elif page == "settings": _press(1)
			KEY_1, KEY_2, KEY_3:
				if page == "choose" and e.physical_keycode - KEY_1 < n:
					at = e.physical_keycode - KEY_1
			KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
				if not e.echo:
					_press(1)
			KEY_ESCAPE:
				if page == "pause": open("")
				elif page == "settings":
					_keep()
					open(_back)
				elif page == "chapters": open("title")
		get_viewport().set_input_as_handled()


func _keep() -> void:
	Me.write()
	Me.write_own()


func _turn_leaf(n: int) -> void:
	if n != _leaf:
		_leaf = n
		_arts.ready()
		world.fight.snd.play("cloth", -12.0, 1.3)


func _press(way: int) -> void:
	if at >= _items.size():
		return
	var id: String = _items[at][0]
	world.fight.snd.play("draw" if page == "choose" else "cloth", -8.0)
	match page:
		"choose":
			page = ""
			chosen.emit(id)
			return
		"settings":
			match id:
				"music", "volume":
					Me.d[id] = clampf(snappedf(float(Me.d[id]) + 0.1 * way, 0.1), 0.0, 1.0)
					world.fight.snd.levels()
				"full":
					Me.d.full = not Me.d.full
					DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if Me.d.full else DisplayServer.WINDOW_MODE_WINDOWED)
				"fine", "ease":
					Me.d[id] = posmod(int(Me.d[id]) + way, 3)
					Fine.apply(world, Me.d.fine)
				"shake", "figures":
					Me.d[id] = not Me.d[id]
				"teach":
					Me.d.learnt = [] if not Me.d.learnt.is_empty() else Lessons.ALL.keys()
				"back":
					_keep()
					open(_back)
			return
	match id:
		"tale":
			Me.use("tale")
			world.go(Me.d.place, {"tale": true})
			page = ""
		"chapters":
			open("chapters")
		"home":
			open("title")
		"last":
			var was: Dictionary = Me.lying(Me.LAST)
			Me.take_up(was)
			world.go(Me.d.place if Me.d.place != "" else Tale.OPENS[int(Me.d.chapter) - 1], {"tale": true})
			page = ""
		"at_1", "at_2", "at_3", "at_4", "at_5", "at_6":
			world.go(Tale.open_at(int(id.trim_prefix("at_"))), {"tale": true})
			page = ""
		"tale_on":
			Me.use("tale")
			world.go(Tale.turn_page(), {"tale": true})
			page = ""
		"hold":
			Me.use("tale")
			world.go("hold", {"tale": true})
			page = ""
		"trip":
			Me.use("tale")
			if not Me.d.trip.on:
				Trip.start(Me.d, randi() % 1000000)
				Me.write()
			var n := Trip.here(Me.d.trip)
			if n.is_empty():
				open("trip")
			else:
				world.go(n.place, {"trip": true})
				page = ""
		"tale_new":
			Me.use("tale")
			Me.begin_again()
			world.go("town", {"tale": true})
			page = ""
		"go":
			Me.use("trial")
			world.enter(int(Me.d.trial) + 1)
		"fresh":
			Me.use("trial")
			Me.begin_again()
			world.enter(1)
		"settings":
			_back = page
			open("settings")
		"resume":
			open("")
		"leave":
			get_tree().paused = false
			Engine.time_scale = 1.0
			Me.next = {}
			get_tree().reload_current_scene()
		"quit":
			get_tree().quit()


func _text(s: String, p: Vector2, size: float, c: Color, f: Font = null, mid := true, edge := 0.14) -> void:
	f = f if f else _font
	var w := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, int(size)).x
	var q := p - Vector2(w * 0.5 if mid else 0.0, -size * 0.35)
	draw_string_outline(f, q, s, HORIZONTAL_ALIGNMENT_LEFT, -1, int(size), int(maxf(3.0, size * edge)), Color(0.02, 0.03, 0.04, c.a * 0.8))
	draw_string(f, q, s, HORIZONTAL_ALIGNMENT_LEFT, -1, int(size), c)


func _draw() -> void:
	_spots.clear()
	if page == "":
		return
	var full := get_viewport_rect().size
	var a := smoothstep(0.0, 0.5, _t)
	match page:
		"title":
			_shade(full, 0.0)
			for i in 2:
				_text("问剑"[i], Vector2(270, 250 + i * 215), 230, Color(0.93, 0.95, 0.95, a), _brush, true, 0.05)
			_seal(Vector2(400, 560), a)
			_list(Vector2(270, 660), a)
			_text("%s　最远 第%s问" % [Realm.title(Me.d.level), Hud.han(int(Me.d.best))] if int(Me.d.best) > 0 else "败者留剑，胜者留名", Vector2(270, full.y - 62), 20, Color(PALE, 0.6 * a))
		"pause", "settings":
			draw_rect(Rect2(Vector2.ZERO, full), Color(0.01, 0.015, 0.02, 0.62 * a))
			_text("暂歇" if page == "pause" else "设置", Vector2(full.x * 0.5, full.y * 0.27), 96, Color(PALE, a), _brush, true, 0.06)
			if page == "settings":
				_items[0][1] = "音乐　%d" % roundi(float(Me.d.music) * 10)
				_items[1][1] = "音效　%d" % roundi(float(Me.d.volume) * 10)
				_items[2][1] = "全屏　" + ("开" if Me.d.full else "关")
				_items[3][1] = "画质　" + Fine.NAMES[Me.d.fine]
				_items[4][1] = "难度　" + String(Me.EASE[Me.d.ease][0])
				_items[5][1] = "震屏　" + ("开" if Me.d.shake else "关")
				_items[6][1] = "伤害数字　" + ("开" if Me.d.figures else "关")
				_items[7][1] = "按键提示　" + ("学过了，再来一遍" if not Me.d.learnt.is_empty() else "开")
				var tell: Dictionary = {"fine": "机器带不动时往下调：流畅、均衡、精细", "ease": "只管故事和云游里挨打有多疼。试剑人人一样", "teach": "第一次用到哪个键，屏幕下方会说一声"}
				if at < _items.size() and tell.has(_items[at][0]):
					_text(tell[_items[at][0]], Vector2(full.x * 0.5, full.y * 0.94), 22, Color(PALE, 0.75 * a))
			_list(Vector2(full.x * 0.5, full.y * (0.45 if page == "pause" else 0.40)), a)
			if page == "pause":
				var got := (Me.d.boons as Array).map(func(b: String) -> String: return Boons.ALL[b].name)
				_text("　".join(got) if not got.is_empty() else "尚未改命", Vector2(full.x * 0.5, full.y * 0.86), 21, Color(GOLD, a))
		"chapters":
			draw_rect(Rect2(Vector2.ZERO, full), Color(0.01, 0.015, 0.02, 0.70 * a))
			_text("选章", Vector2(full.x * 0.5, full.y * 0.22), 96, Color(PALE, a), _brush, true, 0.06)
			_list(Vector2(full.x * 0.5, full.y * 0.38), a)
			_text("现在的进度会另存一份，随时可以“回到先前”。没读到的章节，借你一身合适的行装。", Vector2(full.x * 0.5, full.y * 0.94), 22, Color(PALE, 0.75 * a))
		"trip":
			_road.draw(full, a)
		"hold":
			_hold.draw(full, a)
		"self":
			_self(full, a)
		"choose":
			draw_rect(Rect2(Vector2.ZERO, full), Color(0.01, 0.015, 0.02, 0.66 * a))
			_text(Realm.title(Me.d.level), Vector2(full.x * 0.5, full.y * 0.13), 84, Color(GOLD, a), _brush, true, 0.06)
			_text("逆天改命，三者取一", Vector2(full.x * 0.5, full.y * 0.215), 26, Color(PALE, a))
			for i in cards.size():
				_card(i, Vector2(full.x * 0.5 + (i - (cards.size() - 1) / 2.0) * 390.0, full.y * 0.56 + 40.0 * (1.0 - smoothstep(0.15 * i, 0.15 * i + 0.45, _t))), smoothstep(0.15 * i, 0.15 * i + 0.4, _t))


## Who he is now: picture, stage, numbers, what fate gave him, what he carries.
func _self(full: Vector2, a: float) -> void:
	draw_rect(Rect2(Vector2.ZERO, full), Color(0.012, 0.018, 0.026, 0.88 * a))
	for i in 4:
		var r := Rect2(full.x * 0.5 - 350 + i * 180, 42, 160, 52)
		_spots.append(r)
		_text(["人物", "功法", "行装", "行囊"][i], r.get_center(), 34, Color(GOLD if i == _leaf else PALE, a if i == _leaf else 0.5 * a), _brush, true, 0.05)
		if i == _leaf:
			draw_line(Vector2(r.position.x + 20, r.end.y + 4), Vector2(r.end.x - 20, r.end.y + 4), Color(GOLD, 0.8 * a), 2.0)
	_text("Q / E 翻页　C 合上", Vector2(full.x - 150, 68), 20, Color(PALE, 0.6 * a))
	if _leaf == 1:
		_arts.draw(full, a)
		return
	if _leaf == 2:
		_worn.draw(full, a)
		return
	if _pics.get("shen") == null:
		_pics["shen"] = load("res://ui/faces/shen.png") if ResourceLoader.exists("res://ui/faces/shen.png") else load("res://ui/face.png")
	var pic: Texture2D = _pics["shen"]
	var h := full.y * 0.86
	var w := h * pic.get_width() / pic.get_height()
	draw_texture_rect(pic, Rect2(40.0 - 30.0 * (1.0 - a), full.y - h, w, h), false, Color(1, 1, 1, a))
	var x := full.x * 0.42
	if _leaf == 3:
		_bag(x, full, a)
		return
	_text("沈砚", Vector2(x, 176), 84, Color(PALE, a), _brush, false, 0.05)
	_text(Realm.title(Me.d.level), Vector2(x + 212, 186), 34, Color(GOLD, a), null, false)
	var need := Realm.need(Me.d.level)
	var part := clampf(float(Me.d.xp) / need, 0.0, 1.0)
	draw_rect(Rect2(x, 238, 520, 8), Color(1, 1, 1, 0.10 * a))
	draw_rect(Rect2(x, 238, 520 * part, 8), Color(0.80, 0.62, 0.26, a))
	_text("修为 %d / %d" % [int(Me.d.xp), need] if not Realm.is_last(Me.d.level) else "修为圆满", Vector2(x + 545, 242), 20, Color(PALE, 0.8 * a), null, false)
	var stats := [["气血", "%d" % Me.s.hp], ["攻击", "%d" % Me.s.atk], ["护体", "%d" % Me.s.guard], ["会心", "%d%%" % roundi(Me.s.crit * 100.0)], ["回气", "%.1f" % Me.s.qi_regen]]
	for i in stats.size():
		var p := Vector2(x + i * 172.0, 292)
		_text(stats[i][0], p, 20, Color(PALE, 0.6 * a), null, false)
		_text(stats[i][1], p + Vector2(0, 38), 34, Color(PALE, a), null, false)
	var past := PackedStringArray()
	for l: int in Ordeal.NAMES:
		if Me.d.ordeal.marks.has(str(l)):
			past.append("%s %s" % [(Ordeal.NAMES[l] as String).substr(0, 2), Ordeal.GRACE[int(Me.d.ordeal.marks[str(l)])]])
	if not past.is_empty():
		_text("渡劫　" + "　".join(past), Vector2(x + 545, 206), 18, Color(GOLD, 0.85 * a), null, false)
	_rule(x, 386, full.x - 90.0, "改命", a)
	if (Me.d.boons as Array).is_empty():
		_text("命数未改。", Vector2(x, 436), 22, Color(PALE, 0.55 * a), null, false)
	var two := (full.x - 90.0 - x) * 0.5
	var rows := ceili((Me.d.boons as Array).size() / 2.0)
	var high := minf(64.0, (full.y - 470.0) / maxf(1.0, rows))
	for i in (Me.d.boons as Array).size():
		var b: Dictionary = Boons.ALL[Me.d.boons[i]]
		var p := Vector2(x + (i % 2) * two, 436.0 + (i / 2) * high)
		_text(b.name, p, 26, Color((Boons.TINT[b.grade] as Color).lerp(Color.WHITE, 0.2), a), null, false)
		_text(b.text, p + Vector2(0, 26), 16, Color(PALE, 0.62 * a), null, false)


## What he carries, one thing to a line.
func _bag(x: float, full: Vector2, a: float) -> void:
	_rule(x, 150, full.x - 90.0, "行囊", a)
	var all := []
	if Me.d.flags.has("mended"):
		all.append(["问尘", "家传的剑。老秦接回了三寸。攻击加一成五。"])
	if Me.d.flags.has("sealed") and not all.is_empty():
		all[0] = ["无名剑", "问尘留在山上了。老秦赊的，不许断。攻击加一成五。"]
	for q: Array in Tale.BLADES:
		if Me.d.flags.has(q[0]):
			all.append([q[1], "父亲没打完的剑，名字是你起的。%s。" % q[2]])
	for k: String in Lore.ITEMS:
		var n := int(Me.d.bag.get(k, 0))
		if n > 0:
			all.append([Lore.ITEMS[k][0] + (" ×%d" % n if n > 1 else ""), Lore.ITEMS[k][1]])
	if all.is_empty():
		_text("空的。", Vector2(x, 214), 22, Color(PALE, 0.55 * a), null, false)
	for i in all.size():
		var p := Vector2(x, 214.0 + i * minf(76.0, (full.y - 280.0) / all.size()))
		_text(all[i][0], p, 28, Color(GOLD, a), null, false)
		_text(all[i][1], p + Vector2(0, 30), 18, Color(PALE, 0.7 * a), null, false)


func _rule(x: float, y: float, to: float, word: String, a: float) -> void:
	_text(word, Vector2(x, y), 30, Color(GOLD, a), _brush, false, 0.05)
	draw_line(Vector2(x + 84, y), Vector2(to, y), Color(GOLD, 0.3 * a), 1.0)


## The left of the screen darkens under the title.
func _shade(full: Vector2, _x: float) -> void:
	var c0 := Color(0.01, 0.015, 0.022, 0.82)
	var c1 := Color(0.01, 0.015, 0.022, 0.0)
	draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(900, 0), Vector2(900, full.y), Vector2(0, full.y)]), PackedColorArray([c0, c1, c1, c0]))


func _seal(p: Vector2, a: float) -> void:
	draw_rect(Rect2(p - Vector2(27, 27), Vector2(54, 54)), Color(0.68, 0.13, 0.09, 0.95 * a))
	_text("旧账", p, 22, Color(0.96, 0.90, 0.82, a), _brush, true, 0.0)


func _list(p: Vector2, a: float) -> void:
	var wide := 250.0 if page == "chapters" else 178.0
	for i in _items.size():
		var c := p + Vector2(0, i * 58)
		var on := i == at
		_spots.append(Rect2(c - Vector2(wide + 12.0, 27), Vector2(wide * 2.0 + 24.0, 54)))
		if on:
			for s: float in [-1.0, 1.0]:
				draw_colored_polygon(PackedVector2Array([c + Vector2(s * wide, 0), c + Vector2(s * (wide - 12.0), -6), c + Vector2(s * (wide - 24.0), 0), c + Vector2(s * (wide - 12.0), 6)]), Color(GOLD, a))
		_text(_items[i][1], c, 32 if on else 28, Color(GOLD if on else PALE, a * (1.0 if on else 0.75)))


func _card(i: int, c: Vector2, a: float) -> void:
	var b: Dictionary = Boons.ALL[cards[i]]
	var on := i == at
	var tint: Color = Boons.TINT[b.grade]
	var half := Vector2(166, 236) * (1.05 if on else 1.0)
	_spots.append(Rect2(c - half, half * 2.0))
	var k := 22.0
	var shape := func(g: float) -> PackedVector2Array:
		var h := half + Vector2(g, g)
		return PackedVector2Array([c + Vector2(-h.x + k, -h.y), c + Vector2(h.x - k, -h.y), c + Vector2(h.x, -h.y + k), c + Vector2(h.x, h.y - k), c + Vector2(h.x - k, h.y), c + Vector2(-h.x + k, h.y), c + Vector2(-h.x, h.y - k), c + Vector2(-h.x, -h.y + k)])
	if on:
		for g in 6:
			draw_polyline(_closed(shape.call(5.0 + g * 3.0)), Color(tint, a * 0.16 * (1.0 - g / 6.0)), 4.0, true)
	draw_colored_polygon(shape.call(0.0), Color(0.045, 0.058, 0.068, 0.96 * a))
	draw_polyline(_closed(shape.call(-2.0)), Color(tint, a * (1.0 if on else 0.55)), 2.5, true)
	draw_polyline(_closed(shape.call(-10.0)), Color(GOLD, a * 0.28), 1.0, true)
	_text(Boons.GRADE[b.grade], c + Vector2(0, -half.y + 42), 22, Color(tint, a))
	_text(b.name, c + Vector2(0, -half.y + 118), 62 if String(b.name).length() < 5 else 52, Color(tint.lerp(Color.WHITE, 0.45), a), _brush, true, 0.05)
	draw_line(c + Vector2(-96, -66), c + Vector2(96, -66), Color(GOLD, 0.4 * a), 1.0)
	if b.move == "":
		draw_arc(c + Vector2(0, 136), 58, 0, TAU, 64, Color(tint, a * 0.8), 2.0, true)
		draw_arc(c + Vector2(0, 136), 51, 0, TAU, 64, Color(GOLD, a * 0.35), 1.0, true)
		_text("命", c + Vector2(0, 134), 72, Color(tint.lerp(Color.WHITE, 0.35), a * (0.95 if on else 0.6)), _brush, true, 0.03)
	else:
		draw_texture_rect(_arts.picture(Me.art({"左键": "slash", "Q": "rain", "右键": "cleave", "空格": "dodge", "R": "array"}[b.move])), Rect2(c + Vector2(-62, 74), Vector2(124, 124)), false, Color(tint.lerp(Color.WHITE, 0.35), a * (0.95 if on else 0.6)))
	_text(b.move if b.move != "" else "通用", c + Vector2(0, -34), 20, Color(GOLD, a * 0.9))
	var s: String = b.text
	var wide := ceili(s.length() / float(ceili(s.length() / 11.0)))      # lines of about equal length
	var line := 0
	while s != "":
		var n := mini(wide, s.length())
		if n < s.length() and s[n] in "，。、":
			n += 1
		_text(s.substr(0, n), c + Vector2(0, 14 + line * 34), 23, Color(PALE, a))
		s = s.substr(n)
		line += 1
	_text(str(i + 1), c + Vector2(0, half.y - 22), 18, Color(PALE, a * 0.45))


func _closed(p: PackedVector2Array) -> PackedVector2Array:
	p.append(p[0])
	return p
