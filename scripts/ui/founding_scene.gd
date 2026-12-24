extends Control
## 筑基 as it is seen (founding.gd): the player sits in the room of the retreat, and behind them hangs the
## 丹田, a great round glass that fills with 灵液 toward the grade lines. The qi held floats along its rim;
## spent on a 秘术 it flies in, let go it drifts off; at a round's end the 灵压 closes on the glass and shakes
## it. The screen is drawn anew after every step, so what is under way is kept in `shown` (main.gd
## founding_shown) and goes on from there. Presentation only.
const ArtLibrary = preload("res://scripts/ui/art_library.gd")
const Founding = preload("res://scripts/core/founding.gd")
const UiSkin = preload("res://scripts/ui/ui_skin.gd")
const LIQUID := Color("#7fc8d8")
const DEEP := Color("#2f7f96")
const GOLD := Color("#ffe5a4")
const LINE := Color("#b8a765")
const PRESSED := Color("#d9655a")
const RADIUS := 208.0
const MIDDLE := Vector2(0.222, 0.44)
const FLIGHT := 0.75
const PULSE := 0.7
const FLOAT := 1.5

var shown: Dictionary = {}
var liquid := 0
var top := 175
var lines: Array = []
var names: Array = []
var orbs: Array = []
var chosen: Array = []
var hues := {}
var low := false
var cue := Callable()
var _front: Control
var _figure: TextureRect
var _icons := {}

static func render(ui, layer: Control) -> void:
	var session = ui.session
	var f: Dictionary = session.founding
	var rules: Dictionary = Founding.data(session)
	var grades: Array = session.content.rules.breakthrough.grades
	var scene := new()
	scene.name = "FoundingScene"
	scene.liquid = int(f.liquid)
	scene.lines = rules.grades.duplicate()
	scene.top = maxi(int(rules.grades.back()) + int(rules.goal) / 4, int(f.liquid))
	for index: int in rules.grades.size():
		scene.names.append(str(grades[index].name))
	scene.orbs = f.orbs.duplicate()
	scene.chosen = ui.forming_payment.duplicate()
	scene.low = int(f.essence) * 100 < int(f.most) * 40
	for element: String in session.content.technique_data.elements:
		scene.hues[element] = Color(str(session.content.element_info(element).color))
	var heard := _follow(ui.founding_shown, f)
	if not heard.is_empty():
		ui.audio.cue(heard)
	scene.cue = ui.audio.cue
	scene.shown = ui.founding_shown
	scene.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scene.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(scene)

## Takes in what changed since the stage was last drawn, as things to be seen happening; returns what is
## heard of it ("" for nothing).
static func _follow(seen: Dictionary, f: Dictionary) -> String:
	if seen.is_empty():
		seen.merge({"level": 0.0, "liquid": int(f.liquid), "essence": int(f.essence), "round": int(f.round), "orbs": f.orbs.duplicate(), "flights": [], "floats": [], "pulse": -1.0, "strain": 0, "clock": 0.0})
		for element: String in f.orbs:
			seen.flights.append({"element": element, "age": 0.0, "way": "in"})
		return "qi_transfer"
	var gone: Array = seen.orbs.duplicate()
	for element: String in f.orbs:
		gone.erase(element)
	var come: Array = f.orbs.duplicate()
	for element: String in seen.orbs:
		come.erase(element)
	var more := int(f.liquid) - int(seen.liquid)
	var mended := int(f.essence) - int(seen.essence)
	var spent: bool = more > 0 or mended > 0 or (not come.is_empty() and int(f.round) == int(seen.round))
	for element: String in gone:
		seen.flights.append({"element": element, "age": 0.0, "way": "spent" if spent else "off"})
	for element: String in come:
		seen.flights.append({"element": element, "age": 0.0, "way": "in"})
	if more != 0:
		seen.floats.append({"text": "灵液 %+d" % more, "age": 0.0, "at": "level", "color": GOLD})
	if mended != 0:
		seen.floats.append({"text": "真元 %+d" % mended, "age": 0.0, "at": "heart", "color": Color("#8fd0c4") if mended > 0 else PRESSED})
	var heard := "" if gone.is_empty() and come.is_empty() else ("qi_transfer" if spent or gone.is_empty() else "qi_dissolve")
	if int(f.round) > int(seen.round):
		seen.pulse = 0.0
		seen.strain = -mini(0, mended)
		heard = "guard"
	seen.merge({"liquid": int(f.liquid), "essence": int(f.essence), "round": int(f.round), "orbs": f.orbs.duplicate()}, true)
	return heard

func _ready() -> void:
	for element: String in hues:
		_icons[element] = ArtLibrary.ui_icon("orbs/" + element)
	_figure = TextureRect.new()
	_figure.name = "FoundingFigure"
	_figure.texture = ArtLibrary.texture(ArtLibrary.ui_art("rite_meditation"))
	_figure.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_figure.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_figure.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_figure.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_figure)
	_front = Control.new()
	_front.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_front.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_front.draw.connect(_draw_front)
	add_child(_front)

func _process(delta: float) -> void:
	shown.clock = float(shown.clock) + delta
	# The 灵液 rises a moment after the qi has flown in.
	var goal := float(liquid)
	var waiting: bool = shown.flights.any(func(flight: Dictionary) -> bool: return flight.way == "spent" and float(flight.age) < FLIGHT * 0.7)
	if not waiting:
		var before := float(shown.level)
		shown.level = move_toward(float(shown.level), goal, delta * maxf(18.0, absf(goal - float(shown.level)) * 3.0))
		if cue.is_valid() and lines.any(func(line: Variant) -> bool: return before < float(line) and float(shown.level) >= float(line)):
			cue.call("surge")
	for list: String in ["flights", "floats"]:
		for item: Dictionary in shown[list]:
			item.age = float(item.age) + delta
	shown.flights = shown.flights.filter(func(flight: Dictionary) -> bool: return float(flight.age) < FLIGHT)
	shown.floats = shown.floats.filter(func(words: Dictionary) -> bool: return float(words.age) < FLOAT)
	if float(shown.pulse) >= 0.0:
		shown.pulse = float(shown.pulse) + delta
		if float(shown.pulse) > PULSE:
			shown.pulse = -1.0
	var side := 372.0 * _unit()
	var foot := Vector2(size.x * MIDDLE.x, size.y * 0.915) + _shake()
	_figure.size = Vector2(side, side)
	_figure.position = foot - Vector2(side * 0.5, side)
	_figure.pivot_offset = Vector2(side * 0.5, side)
	_figure.scale = Vector2(1.0, 1.0 + 0.008 * sin(float(shown.clock) * 1.5))
	queue_redraw()
	_front.queue_redraw()

func _unit() -> float:
	return size.y / 720.0

func _middle() -> Vector2:
	return Vector2(size.x * MIDDLE.x, size.y * MIDDLE.y) + _shake()

## The heart of the 丹田, below the breast of the one sitting.
func _heart() -> Vector2:
	return Vector2(size.x * MIDDLE.x, size.y * 0.7) + _shake()

func _shake() -> Vector2:
	var at := float(shown.get("pulse", -1.0))
	if at < 0.0:
		return Vector2.ZERO
	var force := minf(7.0, 2.0 + float(shown.strain)) * (1.0 - at / PULSE) * _unit()
	return Vector2(sin(at * 71.0), cos(at * 57.0)) * force

func _share(value: float) -> float:
	return clampf(value / float(maxi(1, top)), 0.0, 1.0)

func _draw() -> void:
	var unit := _unit()
	var middle := _middle()
	var radius := RADIUS * unit
	var clock := float(shown.clock)
	var level := float(shown.level)
	var reached := lines.filter(func(line: Variant) -> bool: return level >= float(line)).size()
	# A soft shadow on the floor.
	draw_set_transform(Vector2(middle.x, size.y * 0.885), 0.0, Vector2(1.0, 0.2))
	draw_circle(Vector2.ZERO, 175.0 * unit, Color(0.03, 0.05, 0.06, 0.4))
	draw_set_transform(Vector2.ZERO)
	# The glass, its glow the warmer the further the 灵液 has come.
	var glow := GOLD if reached > 0 else LIQUID
	for ring: int in 4:
		draw_circle(middle, radius + (8.0 + ring * 9.0) * unit, Color(glow, 0.05 + 0.015 * reached))
	draw_circle(middle, radius, Color(0.03, 0.08, 0.1, 0.62))
	var share := _share(level)
	if share > 0.01:
		_draw_liquid(middle, radius, share, clock * 0.8 + 1.7, 5.0 * unit, Color(DEEP, 0.75))
		_draw_liquid(middle, radius, share, clock, 4.0 * unit, Color(LIQUID, 0.62))
		# Motes rising through it.
		for index: int in 14:
			var way := fposmod(clock * (0.05 + 0.012 * (index % 4)) + index * 0.137, 1.0)
			var across := sin(index * 2.4) * 0.72
			var at := middle + Vector2(across * radius, radius - way * 2.0 * radius * share)
			if at.distance_to(middle) < radius - 8.0 * unit:
				draw_circle(at, (1.6 + index % 3) * unit, Color(1, 1, 1, 0.34 * sin(way * PI)))
	for index: int in lines.size():
		var y := middle.y + radius - 2.0 * radius * _share(float(lines[index]))
		var half := sqrt(maxf(0.0, radius * radius - pow(y - middle.y, 2.0)))
		var met := index < reached
		draw_dashed_line(Vector2(middle.x - half, y), Vector2(middle.x + half, y), Color(GOLD if met else LINE, 0.95 if met else 0.6), (2.5 if met else 1.5) * unit, 7.0 * unit)
		var words := "%s %d" % [names[index], int(lines[index])]
		# In the middle of its line, clear of the qi along the rim.
		var at := Vector2(middle.x - half, y - 6.0 * unit)
		draw_string_outline(UiSkin.title_font(), at, words, HORIZONTAL_ALIGNMENT_CENTER, 2.0 * half, int(16 * unit), int(5 * unit), Color(0.02, 0.06, 0.07, 0.8))
		draw_string(UiSkin.title_font(), at, words, HORIZONTAL_ALIGNMENT_CENTER, 2.0 * half, int(16 * unit), GOLD if met else Color("#cfc9ac"))
	# The rim: steady, or trembling red while the 真元 runs low.
	var rim := Color("#d8cfa8") if not low else Color("#d8cfa8").lerp(PRESSED, 0.55 + 0.45 * sin(clock * 5.0))
	draw_arc(middle, radius, 0.0, TAU, 96, rim, 3.0 * unit, true)
	draw_arc(middle, radius + 7.0 * unit, 0.0, TAU, 96, Color(rim, 0.3), 1.2 * unit, true)
	# The 灵压 closing in at the round's end.
	var pressed := float(shown.pulse)
	if pressed >= 0.0:
		var near := pressed / PULSE
		for ring: int in 3:
			var out := clampf(1.0 - near * 1.4 + ring * 0.18, 0.0, 1.0)
			draw_arc(middle, radius + 150.0 * out * unit, 0.0, TAU, 96, Color(PRESSED, 0.75 * (1.0 - out) * (1.0 - near * 0.5)), (5.0 - ring) * unit, true)

## The 灵液 up to `share` of the glass: a surface with slow waves, closed by the glass below it.
func _draw_liquid(middle: Vector2, radius: float, share: float, phase: float, wave: float, color: Color) -> void:
	var from := asin(clampf(1.0 - 2.0 * share, -1.0, 1.0))
	var half := cos(from) * radius
	var y := middle.y + sin(from) * radius
	var points := PackedVector2Array()
	if half > 4.0:
		for step: int in range(1, 32):
			var along := float(step) / 32.0
			points.append(Vector2(middle.x - half + 2.0 * half * along, y + (sin(along * 9.0 + phase * 2.1) + 0.6 * sin(along * 17.0 - phase * 2.9)) * wave * sin(along * PI) * minf(1.0, half / radius * 1.4)))
	var surface := points.duplicate()
	for step: int in 49:
		var angle := lerpf(from, PI - from, float(step) / 48.0)
		points.append(middle + Vector2(cos(angle), sin(angle)) * radius)
	if points.size() > 3 and not Geometry2D.triangulate_polygon(points).is_empty():
		draw_colored_polygon(points, color)
		if surface.size() > 2:
			draw_polyline(surface, Color(1, 1, 1, 0.45 * color.a), 2.0 * _unit(), true)

## Where the qi at `index` of `count` floats: along the rim, over the head of the one sitting.
func _berth(index: int, count: int) -> Vector2:
	var angle := lerpf(PI * 1.12, PI * 1.88, 0.5 if count < 2 else float(index) / float(count - 1))
	return _middle() + Vector2(cos(angle), sin(angle)) * (RADIUS + 4.0 + 5.0 * sin(float(shown.clock) * 1.7 + index * 1.3)) * _unit()

func _draw_front() -> void:
	var unit := _unit()
	var heart := _heart()
	var clock := float(shown.clock)
	# The heart of it, beating.
	_front.draw_circle(heart, (15.0 + 3.0 * sin(clock * 2.2)) * unit, Color(LIQUID, 0.22))
	_front.draw_circle(heart, 6.0 * unit, Color(1, 1, 1, 0.42))
	var held := chosen.duplicate()
	var arriving: Array = shown.flights.filter(func(flight: Dictionary) -> bool: return flight.way == "in")
	var seats: Array = []
	for index: int in range(orbs.size() - 1, -1, -1):
		var element := str(orbs[index])
		var at := _berth(index, orbs.size())
		var picked: bool = element in held
		if picked:
			held.erase(element)
			at = at.lerp(_middle(), 0.2)
		var fade := 1.0
		var coming: Array = arriving.filter(func(flight: Dictionary) -> bool: return str(flight.element) == element and not flight in seats)
		if not coming.is_empty():
			seats.append(coming[0])
			var way := ease(clampf(float(coming[0].age) / FLIGHT, 0.0, 1.0), 0.35)
			at = (at + (at - _middle()).normalized() * 150.0 * unit).lerp(at, way)
			fade = way
		_orb(at, element, 36.0 if picked else 31.0, fade, picked)
	for flight: Dictionary in shown.flights:
		if flight.way == "in":
			continue
		var way := clampf(float(flight.age) / FLIGHT, 0.0, 1.0)
		var place: int = shown.flights.find(flight)
		var start := _berth(place, maxi(2, shown.flights.size()))
		if flight.way == "spent":
			var bend := (start + heart) * 0.5 + Vector2(60.0 * (1.0 if place % 2 else -1.0), -20.0) * unit
			var along := ease(way, 1.8)
			var at := start.lerp(bend, along).lerp(bend.lerp(heart, along), along)
			for tail: int in 4:
				var behind := clampf(along - 0.05 * (tail + 1), 0.0, 1.0)
				_front.draw_circle(start.lerp(bend, behind).lerp(bend.lerp(heart, behind), behind), (9.0 - tail * 2.0) * unit, Color(hues.get(flight.element, LIQUID), 0.3 - 0.06 * tail))
			_orb(at, str(flight.element), 31.0 * (1.0 - 0.45 * way), 1.0, true)
			if way > 0.85:
				_front.draw_circle(heart, (20.0 + 200.0 * (way - 0.85)) * unit, Color(hues.get(flight.element, LIQUID), 0.35 * (1.0 - (way - 0.85) / 0.15)))
		else:
			_orb(start + (start - _middle()).normalized() * 120.0 * way * unit, str(flight.element), 31.0, 1.0 - way, false)
	for index: int in shown.floats.size():
		var words: Dictionary = shown.floats[index]
		var way := float(words.age) / FLOAT
		var middle := _middle()
		var at := heart + Vector2(60.0, -10.0) * unit
		if words.at == "level":
			at = Vector2(middle.x + 40.0 * unit, middle.y + (RADIUS - 2.0 * RADIUS * _share(float(shown.level))) * unit - 14.0 * unit)
		at.y -= 46.0 * way * unit
		var color := Color(words.color, clampf(2.4 * (1.0 - way), 0.0, 1.0))
		_front.draw_string_outline(UiSkin.title_font(), at, str(words.text), HORIZONTAL_ALIGNMENT_LEFT, -1, int(24 * unit), int(7 * unit), Color(0.02, 0.05, 0.06, color.a * 0.85))
		_front.draw_string(UiSkin.title_font(), at, str(words.text), HORIZONTAL_ALIGNMENT_LEFT, -1, int(24 * unit), color)

func _orb(at: Vector2, element: String, wide: float, alpha: float, lit: bool) -> void:
	var span := wide * _unit()
	_front.draw_circle(at, span * 0.72, Color(hues.get(element, LIQUID), (0.42 if lit else 0.2) * alpha))
	var icon: Texture2D = _icons.get(element)
	if icon != null:
		_front.draw_texture_rect(icon, Rect2(at - Vector2(span, span) * 0.5, Vector2(span, span)), false, Color(1, 1, 1, alpha))
	else:
		_front.draw_circle(at, span * 0.5, Color(hues.get(element, LIQUID), alpha))
