class_name Hud
extends Control
## Everything flat on the screen. Drawn at 1920x1080 and scaled by the window.

const GOLD := Color(0.86, 0.72, 0.44)
const PALE := Color(0.90, 0.93, 0.93)
const SKILLS := [["slash", "左键", 52.0], ["rain", "Q", 52.0], ["cleave", "右键", 52.0], ["dodge", "空格", 52.0], ["relic", "E", 52.0], ["array", "R", 66.0]]

var fight: Fight
var boss: Foe
var clean := false          # pictures of the scene without the interface
var _font: Font
var _brush: Font
var _tex := {}
var _mutters: Array = []    # [who, text, height, age]
var _nums: Array = []       # [world place, text, colour, size, age, sideways, row]
var _say := ""
var _say_t := 99.0
var _title := ""
var _title_t := 99.0
var _end := 0               # 0 none, 1 won, 2 lost
var _end_t := 0.0
var _close: Array = []
var _got: Array = []        # [item, word, age]
var _hurt := 0.0
var _lesson := ""           # shown now
var _lesson_t := 0.0
var _rest := {}             # lesson: seconds until it may be said again
var _strokes := 0
var _from := Vector3.INF


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_font = load("res://ui/LXGWWenKaiLite-Medium.ttf")
	_brush = load("res://ui/MaShanZheng.ttf")
	_tex["face"] = load("res://ui/face.png")
	for id: String in Arts.ALL:
		_tex[id] = load("res://ui/%s.png" % Arts.ALL[id].icon)


func number(at: Vector3, amount: float, crit: bool, mine := false, other := false) -> void:
	if _nums.size() > 26 and not mine and not crit:
		return
	if not Me.d.figures:
		_hurt = 1.0 if mine else _hurt
		return
	var c := Color(1.0, 0.36, 0.28) if mine else (Color(1.0, 0.80, 0.30) if crit else PALE)
	if other:
		_nums.append([at, str(int(amount)), Color(0.62, 0.78, 0.95, 0.9), 25.0, 0.0, randf_range(-1, 1), _row(at)])
		return
	_nums.append([at, str(int(amount)), c, 46.0 if crit else (38.0 if mine else 31.0), 0.0, randf_range(-1, 1), _row(at)])
	if mine:
		_hurt = 1.0


## Numbers that rise from one spot stand on rows of their own; a later one starts lower, so it never catches up.
func _row(at: Vector3) -> int:
	var used := _nums.filter(func(n: Array) -> bool: return n[4] < 0.72 and (n[0] as Vector3).distance_to(at) < 1.3).map(func(n: Array) -> int: return n[6])
	for r in 5:
		if not r in used:
			return r
	return randi() % 5


func word(at: Vector3, s: String) -> void:
	_nums.append([at, s, Color(0.55, 0.95, 1.0), 38.0, 0.0, 0.0, _row(at)])


## Said in passing by somebody in the street, over his head. `tall`: how high that is.
func mutter(who: Node3D, s: String, tall: float) -> void:
	_mutters = [[who, s, tall, 0.0]]


func muttering() -> bool:
	return not _mutters.is_empty()


## Something new to wear, shown for a while at the right edge.
func got(it: Dictionary, how: String) -> void:
	_got.append([it, how, 0.0])


func say(s: String) -> void:
	_say = s
	_say_t = 0.0


func title(s: String) -> void:
	_title = s
	_title_t = 0.0


func finish(won: bool) -> void:
	_end = 1 if won else 2
	_end_t = 0.0


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo and _end > 0 and _end_t > 0.8:
		if e.physical_keycode in [KEY_ENTER, KEY_SPACE, KEY_KP_ENTER]:
			get_viewport().set_input_as_handled()
			if _end == 3:
				Me.next = {} if _close[2] == "" else {"stage": _close[2], "tale": true}
				get_tree().reload_current_scene()
				return
			fight.world.after(_end == 1)
		elif e.physical_keycode == KEY_ESCAPE:
			Me.next = {}
			Engine.time_scale = 1.0
			get_tree().reload_current_scene()
	elif e is InputEventMouseButton and e.pressed and _end in [1, 2] and _end_t > 2.0:
		fight.world.after(_end == 1)


## The last page of a chapter; any key goes back to the title.
func close_chapter(name_: String, line_: String, then_ := "") -> void:
	_close = [name_, line_, then_]
	_end = 3
	_end_t = 0.0


func clear() -> void:
	_end = 0
	boss = null


## He has done what a lesson speaks of.
func did(id: String) -> void:
	if Lessons.off or not Lessons.ALL.has(id) or id in Me.d.learnt:
		return
	if id == "slash":
		_strokes += 1
		if _strokes < 4:
			return
	Me.d.learnt.append(id)
	Me.write_own()
	if _lesson == id:
		_lesson = ""


func _teach(real: float) -> void:
	for k: String in _rest:
		_rest[k] -= real
	var w: Node3D = fight.world
	var h := fight.hero
	if Lessons.off or not fight.state in ["fight", "roam"] or w.quiet() or h.dead:
		return
	if _from == Vector3.INF:
		_from = h.position
	elif h.position.distance_to(_from) > 2.5:
		did("walk")
	_lesson_t += real
	var st := {"foes": fight.foes.size(), "near": not w.near.is_empty(), "qi": h.qi, "will": h.will if Me.knows("array") else 0.0, "hp": h.hp / float(Me.s.hp),
		"pill": int(Me.d.bag.get("pill", 0)), "threat": fight.foes.any(func(f: Foe) -> bool: return f.threat() != Vector3.ZERO), "sit": w.may_sit(),
		"relic": Me.knows("relic") and float(h.cool.get("relic", 0.0)) <= 0.0,
		"new": not Me.d.gear.on.is_empty() or not Me.d.arts.known.is_empty()}
	if _lesson != "":
		if _lesson_t > Lessons.LASTS:
			_rest[_lesson] = Lessons.PAUSE
			_lesson = ""
		elif st.foes == 0 if _lesson == "dodge" else not Lessons.fits(_lesson, st, Me.d.learnt):      # the red light is gone sooner than one can read
			_lesson = ""
		return
	var resting := (Me.d.learnt as Array) + _rest.keys().filter(func(k: String) -> bool: return _rest[k] > 0.0)
	_lesson = Lessons.now(st, resting)
	_lesson_t = 0.0


## Key caps and a few words, above the skills.
func _draw_lesson(full: Vector2) -> void:
	if _lesson == "" or fight.world.quiet() or _end > 0:
		return
	var q: Array = Lessons.ALL[_lesson]
	var a := smoothstep(0.0, 0.35, _lesson_t) * smoothstep(Lessons.LASTS, Lessons.LASTS - 0.8, _lesson_t)
	var size := 27
	var wide := 24.0 + _font.get_string_size(q[1], HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var caps := []
	for k: String in q[0]:
		var l := maxf(44.0, _font.get_string_size(k, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x + 26.0)
		caps.append([k, l])
		wide += l + 8.0
	var y := full.y - 218.0
	var x := full.x * 0.5 - wide * 0.5
	draw_polygon(PackedVector2Array([Vector2(x - 130, y - 34), Vector2(x - 20, y - 34), Vector2(x + wide + 20, y - 34), Vector2(x + wide + 130, y - 34), Vector2(x + wide + 130, y + 34), Vector2(x + wide + 20, y + 34), Vector2(x - 20, y + 34), Vector2(x - 130, y + 34)]),
		PackedColorArray([Color(0, 0, 0, 0), Color(0.02, 0.03, 0.04, 0.74 * a), Color(0.02, 0.03, 0.04, 0.74 * a), Color(0, 0, 0, 0), Color(0, 0, 0, 0), Color(0.02, 0.03, 0.04, 0.74 * a), Color(0.02, 0.03, 0.04, 0.74 * a), Color(0, 0, 0, 0)]))
	for c: Array in caps:
		var r := Rect2(x, y - 21, c[1], 40)
		draw_rect(Rect2(r.position + Vector2(0, 4), r.size), Color(0, 0, 0, 0.5 * a))
		draw_rect(r, Color(0.13, 0.16, 0.18, 0.95 * a))
		draw_rect(r, Color(GOLD, a * (0.65 + 0.35 * sin(_lesson_t * 4.0))), false, 2.0)
		_text(c[0], r.get_center(), 24, Color(PALE, a))
		x += float(c[1]) + 8.0
	_text(q[1], Vector2(x + 16, y), size, Color(PALE, a), false)


## 迎雷: how much of the last stroke is still there, and how long until it falls.
func _last_stroke(full: Vector2, w: Tempest) -> void:
	var x := full.x * 0.5 - 330.0
	_text("天雷", Vector2(full.x * 0.5 - 40, 40), 32, PALE)
	_text("%.1f" % maxf(0.0, Tempest.LAST - w._gather), Vector2(full.x * 0.5 + 34, 43), 22, GOLD)
	var k := w.left / Ordeal.thick(w.level)
	_bar(Vector2(x, 66), Vector2(660, 15), k, k, Color(0.42, 0.50, 1.0) if w.level != 7 else Color(1.0, 0.46, 0.12))


## 守灯: how long until morning, and how much of the lamp is left.
func _vigil(full: Vector2, cam: Camera3D) -> void:
	if fight.lamp == null or not fight.plan.has("guard") or _end > 0:
		return
	var q: Dictionary = fight.plan.guard
	var k := fight.lamp.share()
	_text("守灯", Vector2(full.x * 0.5 - 74, 44), 34, PALE)
	_text("天亮还有 %d 息" % ceili(q.left), Vector2(full.x * 0.5 + 54, 46), 24, GOLD)
	var c := Color(0.95, 0.62, 0.20) if k > 0.35 or fmod(_say_t, 0.5) < 0.25 else Color(0.90, 0.20, 0.12)
	_bar(Vector2(full.x * 0.5 - 220, 68), Vector2(440, 12), k, k, c)
	if fight.lamp.hit < 2.5 or k < 0.35:
		var p := cam.unproject_position(fight.lamp.global_position + Vector3(0, Vigil.TALL + 0.75, 0))
		_bar(p - Vector2(50, 0), Vector2(100, 9), k, k, c)


## How many are still coming, and how many fell in one breath.
func _flood(full: Vector2) -> void:
	var left := fight.flood_left()
	if left > 0 and _end == 0 and not (is_instance_valid(boss) and not boss.dead):
		_text("兽潮", Vector2(full.x * 0.5 - 62, 44), 34, PALE)
		_text("还有 %d" % left, Vector2(full.x * 0.5 + 42, 46), 24, GOLD)
		var many := float(fight.plan.tide.many)
		_bar(Vector2(full.x * 0.5 - 220, 68), Vector2(440, 10), minf(1.0, left / many), minf(1.0, left / many), Color(0.86, 0.42, 0.12))
	if fight.streak < 5 or fight.streak_t > Fight.STREAK or _end > 0:
		return
	var a := 1.0 - smoothstep(Fight.STREAK - 0.8, Fight.STREAK, fight.streak_t)
	var grow := 1.0 + 0.45 * maxf(0.0, 1.0 - fight.streak_t * 7.0)
	var at := Vector2(full.x - 220, full.y * 0.36)
	var hot := clampf(fight.streak / 50.0, 0.0, 1.0)
	draw_string_outline(_brush, at - Vector2(_brush.get_string_size(str(fight.streak), HORIZONTAL_ALIGNMENT_LEFT, -1, int(92 * grow)).x, -24), str(fight.streak), HORIZONTAL_ALIGNMENT_LEFT, -1, int(92 * grow), 12, Color(0.02, 0.03, 0.04, 0.8 * a))
	draw_string(_brush, at - Vector2(_brush.get_string_size(str(fight.streak), HORIZONTAL_ALIGNMENT_LEFT, -1, int(92 * grow)).x, -24), str(fight.streak), HORIZONTAL_ALIGNMENT_LEFT, -1, int(92 * grow), Color(PALE.lerp(Color(1.0, 0.62, 0.20), hot), a))
	draw_string_outline(_brush, at + Vector2(12, 24), "连斩", HORIZONTAL_ALIGNMENT_LEFT, -1, 44, 9, Color(0.02, 0.03, 0.04, 0.8 * a))
	draw_string(_brush, at + Vector2(12, 24), "连斩", HORIZONTAL_ALIGNMENT_LEFT, -1, 44, Color(GOLD, a))


## The way a child counts, up to a thousand: 503 -> 五百零三, 310 -> 三百一十
static func count(n: int) -> String:
	if n < 100:
		return han(n)
	if n >= 1000:
		return "一千"
	const D := "零一二三四五六七八九"
	var out := D[n / 100] + "百"
	var ten := n / 10 % 10
	if n % 100 == 0:
		return out
	out += D[ten] + ("十" if ten > 0 else "")
	return out + (D[n % 10] if n % 10 > 0 else "")


## 1 -> 一, 12 -> 十二, 25 -> 二十五
static func han(n: int) -> String:
	const D := "零一二三四五六七八九"
	if n < 10:
		return D[maxi(n, 0)]
	if n < 100:
		return ("" if n < 20 else D[n / 10]) + "十" + ("" if n % 10 == 0 else D[n % 10])
	return str(n)


func _process(delta: float) -> void:
	var real := delta / maxf(Engine.time_scale, 0.05)
	_say_t += real
	_title_t += real
	_end_t += real
	_teach(real)
	var away: bool = is_instance_valid(fight.world.trance) and not fight.world.trance.through
	modulate.a = move_toward(modulate.a, 0.0 if away else 1.0, real * 2.5)
	_hurt = move_toward(_hurt, 0.0, real * 2.2)
	for n: Array in _nums:
		n[4] += real
	for q: Array in _got:
		q[2] += real
	_got = _got.filter(func(q: Array) -> bool: return q[2] < 4.5)
	_nums = _nums.filter(func(n: Array) -> bool: return n[4] < 0.95)
	for n: Array in _mutters:
		n[3] += delta
	_mutters = _mutters.filter(func(n: Array) -> bool: return is_instance_valid(n[0]) and n[3] < 3.4)
	queue_redraw()


func _text(s: String, at: Vector2, size: float, c: Color, mid := true, edge := 0.16) -> void:
	var w := _font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, int(size)).x
	var p := at - Vector2(w * 0.5 if mid else 0.0, -size * 0.35)
	draw_string_outline(_font, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, int(size), int(maxf(3.0, size * edge)), Color(0.02, 0.03, 0.04, c.a * 0.85))
	draw_string(_font, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, int(size), c)


func _glyph(s: String, at: Vector2, size: float, c: Color) -> void:
	var keep := _font
	_font = _brush
	_text(s, at, size, c, true, 0.05)
	_font = keep


## A bar with cut ends, a dark bed and a late, pale part.
func _bar(at: Vector2, size: Vector2, v: float, late: float, c: Color) -> void:
	var k := size.y * 0.55
	var shape := func(x0: float, x1: float, grow: float) -> PackedVector2Array:
		return PackedVector2Array([at + Vector2(x0 - grow, size.y * 0.5), at + Vector2(x0 + k, -grow), at + Vector2(x1 - k, -grow), at + Vector2(x1 + grow, size.y * 0.5), at + Vector2(x1 - k, size.y + grow), at + Vector2(x0 + k, size.y + grow)])
	draw_colored_polygon(shape.call(0.0, size.x, 3.0), Color(0.72, 0.59, 0.34, 0.75))
	draw_colored_polygon(shape.call(0.0, size.x, 1.0), Color(0.045, 0.055, 0.065, 0.95))
	for q: Array in [[late, Color(0.85, 0.80, 0.66, 0.9)], [v, c]]:
		var w: float = size.x * clampf(q[0], 0.0, 1.0)
		if w > k * 2.0 + 1.0:
			draw_colored_polygon(shape.call(0.0, w, 0.0), q[1])
	var top: float = size.x * clampf(v, 0.0, 1.0)
	if top > k * 2.0 + 2.0:
		draw_line(at + Vector2(k, size.y * 0.24), at + Vector2(top - k, size.y * 0.24), Color(1, 1, 1, 0.28), size.y * 0.16)


func _draw() -> void:
	if clean or fight.state == "still" or fight.world.menu.page in ["self", "trip"]:
		return
	var h := fight.hero
	var cam := get_viewport().get_camera_3d()
	if h == null or cam == null:
		return
	var full := get_viewport_rect().size
	if _hurt > 0.0 or h.hp < float(Me.s.hp) * 0.3:
		var a := maxf(_hurt * 0.42, 0.20 + 0.08 * sin(Time.get_ticks_msec() * 0.006) if h.hp < float(Me.s.hp) * 0.3 else 0.0)
		for i in 14:
			var g := i * 9.0
			draw_rect(Rect2(Vector2(g, g), full - Vector2(g, g) * 2.0), Color(0.62, 0.02, 0.01, a * pow(1.0 - i / 14.0, 2.0)), false, 9.0)
	# small bars over wounded creatures
	for f in fight.foes:
		if not is_instance_valid(f) or f.dead or f.data.get("boss", false) or f.hp >= f.full:
			continue
		var p := cam.unproject_position(f.global_position + Vector3(0, float(f.data.tall) + 0.25, 0))
		_bar(p - Vector2(42, 0), Vector2(84, 7), f.hp / f.full, f.ghost, Color(0.80, 0.16, 0.11))
	for n: Array in _nums:
		var u: float = n[4] / 0.95
		var p := cam.unproject_position(n[0]) + Vector2(n[5] * (22.0 + 52.0 * u), -92.0 * (1.0 - pow(1.0 - u, 2.6)) + 34.0 * n[6] - 40.0)
		var grow := 1.0 + 0.55 * maxf(0.0, 1.0 - u * 9.0)
		_text(n[1], p, n[3] * grow, Color(n[2], 1.0 - smoothstep(0.62, 1.0, u)))
	if fight.world.talk.busy():
		return
	for n: Array in _mutters:
		if not is_instance_valid(n[0]):
			continue
		var a := smoothstep(0.0, 0.3, n[3]) * (1.0 - smoothstep(2.8, 3.4, n[3]))
		var p := cam.unproject_position((n[0] as Node3D).global_position + Vector3(0, n[2], 0)) - Vector2(0, 18)
		var w := get_theme_default_font().get_string_size(n[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x + 30.0
		draw_rect(Rect2(p.x - w * 0.5, p.y - 19, w, 38), Color(0.02, 0.03, 0.04, 0.50 * a))
		_text(n[1], p, 24, Color(PALE, a))
	_found(full)
	if fight.state == "fight":
		_twists(full)
	_self(h)
	_beside()
	_draw_lesson(full)
	if not fight.world.peace and not fight.world.talk.busy():
		_skills(h, full)
	if Me.course == "tale":
		_tale(full, cam)
	if is_instance_valid(boss) and not boss.dead:
		var x := full.x * 0.5 - 330.0
		var l := _font.get_string_size(boss.data.name, HORIZONTAL_ALIGNMENT_LEFT, -1, 32).x
		var r := _font.get_string_size(boss.data.stage, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
		_text(boss.data.name, Vector2(full.x * 0.5 - (l + r + 16.0) * 0.5, 40), 32, PALE, false)
		_text(boss.data.stage, Vector2(full.x * 0.5 + (l - r + 16.0) * 0.5, 44), 20, GOLD, false)
		_bar(Vector2(x, 66), Vector2(660, 15), boss.hp / boss.full, boss.ghost, Color(0.74, 0.11, 0.08))
	_flood(full)
	_vigil(full, cam)
	if fight.world.ordeal and fight.world.ordeal.left > 0.0:
		_last_stroke(full, fight.world.ordeal)
	if _say_t < 4.2 and _end == 0:
		var a := smoothstep(0.0, 0.35, _say_t) * (1.0 - smoothstep(3.5, 4.2, _say_t))
		var y := full.y * 0.80 - 64.0
		draw_rect(Rect2(full.x * 0.5 - 420, y - 26, 840, 52), Color(0.02, 0.03, 0.04, 0.62 * a))
		_text(_say, Vector2(full.x * 0.5, y), 27, Color(PALE, a))
	if _title_t < 1.5:
		var a := smoothstep(0.0, 0.10, _title_t) * (1.0 - smoothstep(1.0, 1.5, _title_t))
		for i in _title.length():
			_glyph(_title[i], Vector2(full.x * 0.5 + (i - (_title.length() - 1) / 2.0) * (124.0 + _title_t * 14.0), full.y * 0.24), 128, Color(0.86, 0.98, 1.0, a))
	if _end > 0:
		_over(full)


## What is different about this trial, under the top edge.
func _twists(full: Vector2) -> void:
	var ids: Array = fight.plan.get("twists", [])
	for i in ids.size():
		var q: Array = Book.TWISTS[ids[i]]
		var fresh := 1.0 - smoothstep(2.0, 5.0, fight.clock)
		var p := Vector2(full.x - 60.0, 60.0 + i * 44.0 + (50.0 if fight.world.trip else 0.0))
		var l := _font.get_string_size(q[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
		draw_polygon(PackedVector2Array([Vector2(p.x - l - 190, p.y - 20), Vector2(full.x, p.y - 20), Vector2(full.x, p.y + 20), Vector2(p.x - l - 190, p.y + 20)]), PackedColorArray([Color(0, 0, 0, 0), Color(0.02, 0.03, 0.04, 0.62), Color(0.02, 0.03, 0.04, 0.62), Color(0, 0, 0, 0)]))
		_text(q[1], Vector2(p.x - l, p.y), 20, PALE, false)
		_text(q[0], Vector2(p.x - l - 68, p.y), 24, Color(0.95, 0.45, 0.35).lerp(Color.WHITE, 0.5 * fresh), false)


func _found(full: Vector2) -> void:
	for i in _got.size():
		var it: Dictionary = _got[i][0]
		var u: float = _got[i][2]
		var a := smoothstep(0.0, 0.25, u) * (1.0 - smoothstep(3.9, 4.5, u))
		var p := Vector2(full.x - 400.0 + 60.0 * (1.0 - smoothstep(0.0, 0.3, u)), full.y * 0.46 + i * 96.0)
		var c: Color = Boons.TINT[it.grade]
		draw_polygon(PackedVector2Array([p, p + Vector2(420, 0), p + Vector2(420, 84), p + Vector2(0, 84)]), PackedColorArray([Color(0.02, 0.03, 0.04, 0.85 * a), Color(0.02, 0.03, 0.04, 0.55 * a), Color(0.02, 0.03, 0.04, 0.55 * a), Color(0.02, 0.03, 0.04, 0.85 * a)]))
		var n: String = it.art if it.has("art") else "%s%d" % [it.slot, Gear.tier(it)]
		if not _tex.has(n):
			_tex[n] = load("res://ui/gear/%s.jpg" % n)
		draw_texture_rect(_tex[n], Rect2(p + Vector2(6, 6), Vector2(72, 72)), false, Color(1, 1, 1, a))
		draw_rect(Rect2(p + Vector2(6, 6), Vector2(72, 72)), Color(c, a), false, 2.0)
		_text(("法宝 · " if Arts.ALL[it.art].slot == "relic" else "秘籍 · ") + Arts.ALL[it.art].name if it.has("art") else Gear.title(it), p + Vector2(94, 28), 25, Color(c.lerp(Color.WHITE, 0.2), a), false)
		_text("%s　%s" % [Boons.GRADE[it.grade], _got[i][1]], p + Vector2(94, 60), 18, Color(PALE, 0.75 * a), false)


func _self(h: Hero) -> void:
	var c := Vector2(92, 92)
	draw_circle(c, 63, Color(0.03, 0.04, 0.05, 0.9))
	draw_circle(c, 59, Color(0.13, 0.19, 0.22))
	draw_texture_rect(_tex.face, Rect2(c - Vector2.ONE * 56, Vector2.ONE * 112), false)
	draw_arc(c, 59, 0, TAU, 72, GOLD, 4.0, true)
	draw_arc(c, 64, 0, TAU, 72, Color(GOLD, 0.35), 1.5, true)
	_text("沈砚", Vector2(166, 42), 30, PALE, false)
	_text(Realm.title(Me.d.level), Vector2(240, 46), 20, GOLD, false)
	_bar(Vector2(160, 66), Vector2(330, 20), h.hp / float(Me.s.hp), h.ghost, Color(0.72, 0.13, 0.10))
	_text("%d / %d" % [int(h.hp), int(Me.s.hp)], Vector2(325, 76), 16, Color(1, 1, 1, 0.92))
	_bar(Vector2(160, 96), Vector2(270, 12), h.qi / float(Me.s.qi), 0.0, Color(0.17, 0.52, 0.72))
	_text("真气", Vector2(450, 102), 16, Color(PALE, 0.75), false)


## The same picture cut to a circle.
static func round_face(tex: Texture2D) -> Texture2D:
	var im := tex.get_image()
	if im == null:
		return tex
	if im.is_compressed():
		im.decompress()
	im.convert(Image.FORMAT_RGBA8)
	im.resize(192, 192, Image.INTERPOLATE_LANCZOS)
	for y in 192:
		for x in 192:
			var c := im.get_pixel(x, y)
			c.a *= clampf(95.0 - Vector2(x - 95.5, y - 95.5).length(), 0.0, 1.0)
			im.set_pixel(x, y, c)
	im.generate_mipmaps()
	return ImageTexture.create_from_image(im)


## Whoever walks beside him: a small face, and round it how soon he may do what only he can.
func _beside() -> void:
	var w := fight.mate
	if w == null or not is_instance_valid(w):
		return
	if not _tex.has("mate"):
		_tex["mate"] = round_face(load("res://ui/faces/%s.png" % w.id))
	var c := Vector2(62, 262)
	draw_circle(c, 34, Color(0.03, 0.04, 0.05, 0.9))
	draw_texture_rect(_tex.mate, Rect2(c - Vector2.ONE * 31, Vector2.ONE * 62), false)
	draw_arc(c, 34, 0, TAU, 48, Color(PALE, 0.22), 2.0, true)
	var k := clampf(1.0 - w.cool / float(Mate.WAIT[w.id]), 0.0, 1.0)
	draw_arc(c, 34, -PI * 0.5, -PI * 0.5 + TAU * k, 48, Color(Mate.TINT[w.id], 0.95), 3.0, true)
	_text(Bond.MATES[w.id].name, Vector2(108, 253), 22, PALE, false)
	_text(Bond.TIERS[Bond.tier(Me.d, w.id)], Vector2(108, 278), 16, GOLD, false)


func _skills(h: Hero, full: Vector2) -> void:
	var x := full.x * 0.5 - (312.0 if Me.knows("relic") else 250.0)
	for s: Array in SKILLS:
		if not Me.knows(s[0]):
			continue
		var art := Me.art(s[0])
		var r: float = s[2]
		x += r
		var c := Vector2(x, full.y - 92.0)
		var m: Dictionary = Book.MOVES["slash1" if s[0] == "slash" else art]
		var wait: float = h.cool.get(s[0], 0.0)
		var poor: bool = h.qi < float(m.get("cost", 0.0)) or h.will < float(m.get("will", 0.0))
		draw_circle(c, r + 3, Color(0.02, 0.03, 0.035, 0.85))
		draw_texture_rect(_tex[art], Rect2(c - Vector2.ONE * r, Vector2.ONE * r * 2), false, Color(0.38, 0.42, 0.44) if poor or wait > 0.0 else Color(0.92, 0.95, 0.95))
		if wait > 0.0 and float(m.get("cool", 0.0)) > 0.0:
			var u := minf(wait / float(m.cool), 0.99)
			var pts := PackedVector2Array([c])
			for i in 33:
				var a := -PI * 0.5 - TAU * u * i / 32.0
				pts.append(c + Vector2(cos(a), sin(a)) * (r - 3))
			if u > 0.04:
				draw_colored_polygon(pts, Color(0.01, 0.02, 0.03, 0.62))
			if float(m.cool) > 1.2:
				_text("%.1f" % wait, c, 26, PALE)
		if s[0] == "array":
			draw_arc(c, r + 6, -PI * 0.5, -PI * 0.5 + TAU, 80, Color(0.05, 0.07, 0.08, 0.9), 7.0, true)
			if h.will > 1.0:
				draw_arc(c, r + 6, -PI * 0.5, -PI * 0.5 + TAU * h.will / 100.0, 80, Color(0.35, 0.90, 1.0) if h.will < 100.0 else Color(0.85, 1.0, 1.0), 5.0, true)
			if h.will >= 100.0:
				draw_arc(c, r + 13 + 3.0 * sin(Time.get_ticks_msec() * 0.006), 0, TAU, 80, Color(0.45, 0.95, 1.0, 0.45), 2.0, true)
		_text(s[1], c + Vector2(0, r + 18), 18, Color(PALE, 0.85))
		x += r + 18.0


## Goals, the hint over whoever is near, and what is in the bag.
func _tale(full: Vector2, cam: Camera3D) -> void:
	var w: Node3D = fight.world
	if w.talk.busy() or _end > 0:
		return
	var y := 60.0
	var mark := Tale.first(Tale.book().GOALS)
	if w.trip:
		mark = "云游　第%s程　%s / %s" % [han(int(Me.d.trip.done) + 1), han(mini(Me.d.trip.trail.size() + 1, Trip.ROWS)), han(Trip.ROWS)]
	for q: Array in [[mark, PALE, 24]] + (Tale.book().SIDE as Array).filter(func(s: Array) -> bool: return Tale.holds(s[0])).map(func(s: Array) -> Array: return [s[1], Color(0.70, 0.78, 0.80), 21]):
		var s: String = q[0]
		var l := _font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, q[2]).x
		var x := full.x - 60.0 - l
		draw_polygon(PackedVector2Array([Vector2(x - 110, y - 21), Vector2(full.x, y - 21), Vector2(full.x, y + 21), Vector2(x - 110, y + 21)]), PackedColorArray([Color(0, 0, 0, 0), Color(0.02, 0.03, 0.04, 0.66), Color(0.02, 0.03, 0.04, 0.66), Color(0, 0, 0, 0)]))
		var g := Vector2(x - 24, y)
		draw_colored_polygon(PackedVector2Array([g + Vector2(-7, 0), g + Vector2(0, -7), g + Vector2(7, 0), g + Vector2(0, 7)]), GOLD)
		_text(s, Vector2(x, y), q[2], q[1], false)
		y += 50.0
	if Me.d.flags.has("smith_asked") and not Me.d.flags.has("mended"):
		_text("妖狼牙　%d / 3" % mini(3, int(Me.d.bag.get("fang", 0))), Vector2(full.x - 60 - 150, y), 21, GOLD, false)
	if not w.near.is_empty():
		var p := cam.unproject_position(w.near.at)
		var word := "E　" + String(w.near.word)
		var l := _font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x
		draw_rect(Rect2(p.x - l * 0.5 - 18, p.y - 21, l + 36, 42), Color(0.02, 0.03, 0.04, 0.78))
		draw_rect(Rect2(p.x - l * 0.5 - 18, p.y - 21, l + 36, 42), Color(GOLD, 0.55), false, 1.5)
		_text(word, p, 24, PALE)
	var low: Array[String] = []
	if int(Me.d.bag.get("stone", 0)) > 0:
		low.append("灵石　%d" % int(Me.d.bag.stone))
	if int(Me.d.bag.get("pill", 0)) > 0:
		low.append("F　回春丹 ×%d" % int(Me.d.bag.pill))
	if w.may_sit():
		low.append("T　打坐突破")
	for i in low.size():
		_text(low[i], Vector2(178, 134 + i * 34), 22, GOLD, false)


func _over(full: Vector2) -> void:
	if _end == 3:
		var b := smoothstep(0.3, 2.2, _end_t)
		draw_rect(Rect2(Vector2.ZERO, full), Color(0.008, 0.011, 0.016, 0.94 * b))
		_glyph(_close[0], full * 0.5 - Vector2(0, 60), 96, Color(0.92, 0.80, 0.48, b))
		_text(_close[1], full * 0.5 + Vector2(0, 50), 28, Color(PALE, smoothstep(1.6, 2.8, _end_t)))
		_text("回车 回标题" if _close[2] == "" else "回车 回剑阁", Vector2(full.x * 0.5, full.y - 90), 22, Color(PALE, 0.7 * smoothstep(2.6, 3.4, _end_t)))
		return
	var a := smoothstep(0.5, 1.6, _end_t)
	draw_rect(Rect2(Vector2.ZERO, full), Color(0.01, 0.015, 0.02, 0.55 * a))
	var c := full * 0.5 - Vector2(0, 90)
	_glyph("胜" if _end == 1 else "败", c - Vector2(0, 40), 210, Color(0.92, 0.80, 0.48, a) if _end == 1 else Color(0.74, 0.18, 0.13, a))
	_text("" if fight.trial == 0 and _end == 1 else "第%s问，过。" % han(fight.trial) if _end == 1 else ("这一程到此为止。修为、行装都还在。" if fight.world.trip else "剑还在手里，人已经站不起来了。"), c + Vector2(0, 118), 28, Color(PALE, a))
	var y: Dictionary = fight.tally
	var part := minf(1.0, float(Me.d.xp) / Realm.need(Me.d.level))
	_text("%s　修为 +%d" % [Realm.title(Me.d.level), fight.gained], c + Vector2(0, 172), 24, Color(PALE, a))
	if a > 0.5:
		_bar(c + Vector2(-210, 196), Vector2(420, 12), part, 0.0, Color(0.80, 0.62, 0.26))
	_text("用时 %d 秒　　出手命中 %d　　会心 %d　　闪过 %d　　受伤 %d" % [int(fight.clock), y.hits, y.crits, y.dodged, int(y.taken)], c + Vector2(0, 244), 21, Color(GOLD, a))
	_text(("回车 " + ("突破" if Me.ready_to_rise() else "下一问") if _end == 1 else ("回车 回去养伤" if fight.world.trip else "回车 再战")) + "　　Esc 回标题", c + Vector2(0, 300), 22, Color(PALE, a * 0.8))
