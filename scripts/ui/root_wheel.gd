extends Control
## 灵根 (welcome_screen.gd): the five elements set in a ring, each feeding the next; the chosen ones lit,
## and the strand between two chosen neighbours with them.
const UiSkin = preload("res://scripts/ui/ui_skin.gd")
## Each feeds the one after it: 木 火 土 金 水.
const RING := ["wood", "fire", "earth", "metal", "water"]
const COLOURS := {"metal": Color("#cdb566"), "wood": Color("#5fa066"), "water": Color("#4a86bd"), "fire": Color("#d0583a"), "earth": Color("#a97845")}
const NATURE := {"metal": "主锋锐", "wood": "主生发", "water": "主绵长", "fire": "主爆烈", "earth": "主厚重"}
## The ring's half width and a seat's width; the pages with more above them take it smaller.
var reach := 132.0
var seat_size := 86.0
var roots: Array = []
var time := 0.0

func _init(small: bool = false) -> void:
	if small:
		reach = 104.0
		seat_size = 74.0
	custom_minimum_size = Vector2(reach * 2.0 + seat_size + 44.0, reach * 1.81 + seat_size + 26.0)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

## The ring's middle: its lowest seats hang less far below than the top one stands above.
func middle() -> Vector2:
	return Vector2(custom_minimum_size.x * 0.5, seat_size * 0.5 + 13.0 + reach)

func seat(element: String) -> Vector2:
	return middle() + Vector2.from_angle(-PI * 0.5 + TAU * RING.find(element) / 5.0) * reach

func _process(delta: float) -> void:
	time += delta
	if not roots.is_empty():
		queue_redraw()

## The button standing for an element, in its place on the ring.
func add(button: Button, element: String) -> void:
	var on: bool = element in roots
	var colour: Color = COLOURS[element]
	button.custom_minimum_size = Vector2(seat_size, seat_size)
	button.size = Vector2(seat_size, seat_size)
	button.position = seat(element) - Vector2(seat_size, seat_size) * 0.5
	button.tooltip_text = NATURE[element]
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "focus", "disabled"]:
		var disc := StyleBoxFlat.new()
		disc.set_corner_radius_all(int(seat_size * 0.5))
		disc.corner_detail = 16
		disc.bg_color = colour if on else colour.lerp(Color("#16282c"), 0.72 if state != "hover" else 0.5)
		disc.border_color = Color("#f4dfa0") if on else colour.lerp(Color("#16282c"), 0.3)
		disc.set_border_width_all(4 if on else 2)
		disc.set_expand_margin_all(0.0)
		button.add_theme_stylebox_override(state, disc)
	button.add_theme_font_override("font", UiSkin.title_font())
	button.add_theme_font_size_override("font_size", int(seat_size * 0.46))
	for part: String in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color", "font_disabled_color"]:
		button.add_theme_color_override(part, Color("#fffaf0") if on else colour.lerp(Color.WHITE, 0.25))
	add_child(button)

func _draw() -> void:
	var hub := middle()
	draw_arc(hub, reach, 0.0, TAU, 96, Color("#5d7a6f", 0.55), 2.0, true)
	# What overcomes what, faint: every other one.
	for index: int in 5:
		draw_line(seat(RING[index]), seat(RING[(index + 2) % 5]), Color("#5d7a6f", 0.22), 1.5, true)
	for index: int in 5:
		var from: String = RING[index]
		var to: String = RING[(index + 1) % 5]
		var start := -PI * 0.5 + TAU * index / 5.0 + 0.36
		var end := -PI * 0.5 + TAU * (index + 1) / 5.0 - 0.36
		var lit: bool = from in roots and to in roots
		var colour := Color("#5d7a6f")
		if lit:
			colour = COLOURS[from].lerp(COLOURS[to], 0.5).lightened(0.25)
			draw_arc(hub, reach, start, end, 24, Color(colour, 0.95), 5.0, true)
			var at := hub + Vector2.from_angle(lerpf(start, end, fposmod(time * 0.55 + index * 0.2, 1.0))) * reach
			draw_circle(at, 5.0, Color("#fff4cf"))
		# The head of the strand points to what is fed.
		var tip := hub + Vector2.from_angle(end) * reach
		var way := Vector2.from_angle(end + PI * 0.5)
		draw_colored_polygon(PackedVector2Array([tip + way * 7.0, tip - way * 6.0 + way.orthogonal() * 7.0, tip - way * 6.0 - way.orthogonal() * 7.0]), colour)
	for element: String in roots:
		draw_arc(seat(element), seat_size * 0.5 + 7.0 + sin(time * 2.0) * 1.5, 0.0, TAU, 48, Color(COLOURS[element].lightened(0.3), 0.5), 3.0, true)
