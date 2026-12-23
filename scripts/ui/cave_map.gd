extends Control
## The rooms of a cave as they lie in the rock (cave_view.gd): what was entered is carved out and lit by a
## torch, what is only seen from a doorway is a dark hollow with a question over it, passages run between.
## A guardian stands in its room, a chest waits where something was left, the player where they went last.
const ArtLibrary = preload("res://scripts/ui/art_library.gd")
const Scenery = preload("res://scripts/ui/scenery.gd")
const UiSkin = preload("res://scripts/ui/ui_skin.gd")
const ROCK := Color("#20292b")
const SEAM := Color("#2e393b")
const EDGE := Color("#0b1011")
const RIM := Color("#8a7a58")
const FLOOR := Color("#6a5a42")
const HOLLOW := Color("#141a1c")
const ROOM := Vector2(43, 25)
## What a room may be furnished with, one word each (data/art.json cave_rooms).
const PROPS := ["door", "vents", "ore", "bones", "lava", "lamps", "glyphs", "furnace", "drip", "shelf", "swords", "seal", "array", "steps", "herbs", "pool", "seat", "mirror", "crates", "table", "planks", "stele", "mire", "banners", "trees", "blood"]
const STONE := Color("#a39a86")
const DARK := Color("#57503f")
const BRONZE := Color("#7f9a7a")
const WOOD := Color("#9a6b3b")
signal picked(room_id: String)
## Each: {"id", "at" (shares of the map), "prop" (one of PROPS), "entered", "guard" (an enemy id or ""), "chest", "gleam"}.
var rooms: Array = []
## Each: [from id, to id].
var passages: Array = []
var tall := 190.0
var chosen := ""
var stands := ""
var alive := true
var time := 0.0
var _light: GradientTexture2D
var _wait := 0.0

func _ready() -> void:
	name = "CaveMap"
	custom_minimum_size.y = tall
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	clip_contents = true
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_light = Scenery._round(0.4, 0.45)
	set_process(alive)
	resized.connect(queue_redraw)

func _process(delta: float) -> void:
	time += delta
	_wait += delta
	if _wait > 0.05:
		_wait = 0.0
		queue_redraw()

func at(room_id: String) -> Vector2:
	for room: Dictionary in rooms:
		if room.id == room_id:
			return place(room.at)
	return Vector2.ZERO

## The map's shares kept clear of the edges, with room for the names below the rooms.
func place(share: Vector2) -> Vector2:
	return Vector2(lerpf(ROOM.x + 14.0, size.x - ROOM.x - 14.0, clampf((share.x - 0.08) / 0.86, 0.0, 1.0)), lerpf(ROOM.y + 8.0, size.y - ROOM.y - 22.0, clampf((share.y - 0.14) / 0.76, 0.0, 1.0)))

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		for room: Dictionary in rooms:
			if ((event.position - place(room.at)) / (ROOM * 1.15)).length() <= 1.0:
				accept_event()
				picked.emit(str(room.id))
				return

## An uneven hollow, the same each time for the same room.
static func hollow(room_id: String, center: Vector2, grown: float) -> PackedVector2Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(room_id)
	var outline := PackedVector2Array()
	for step: int in 16:
		var way := Vector2.from_angle(TAU * step / 16.0)
		outline.append(center + way * ROOM * rng.randf_range(0.86, 1.08) + way * grown)
	return outline

func _tunnel(from: Vector2, to: Vector2, wide: float, color: Color) -> void:
	var bend := (to - from).orthogonal() * 0.1
	var middle := (from + to) / 2.0 + bend
	var way := PackedVector2Array()
	for step: int in 13:
		var t := step / 12.0
		way.append(from.lerp(middle, t).lerp(middle.lerp(to, t), t))
	draw_polyline(way, color, wide, true)

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), ROCK)
	# Seams in the rock.
	for line: int in 9:
		var seam := PackedVector2Array()
		for step: int in 15:
			var x := size.x * step / 14.0
			seam.append(Vector2(x, size.y * (line + 0.4) / 9.0 + sin(x * 0.013 + line * 1.9) * 9.0 + sin(x * 0.05 + line) * 2.5))
		draw_polyline(seam, SEAM, 2.0, true)
	var known := {}
	for room: Dictionary in rooms:
		known[room.id] = room
	# Edges first, then floors, so rooms and passages open into one another.
	for pass_: int in 3:
		var grown: float = [5.0, 2.5, 0.0][pass_]
		for pair: Array in passages:
			var lit: bool = known[pair[0]].entered and known[pair[1]].entered
			_tunnel(place(known[pair[0]].at), place(known[pair[1]].at), 13.0 + grown * 2.0, [EDGE, RIM if lit else Color(RIM, 0.35), FLOOR.darkened(0.25) if lit else HOLLOW][pass_])
		for room: Dictionary in rooms:
			draw_colored_polygon(hollow(room.id, place(room.at), grown), [EDGE, RIM if room.entered else RIM.darkened(0.55), FLOOR if room.entered else HOLLOW][pass_])
	var font: Font = UiSkin.title_font()
	for room: Dictionary in rooms:
		var center := place(room.at)
		if room.entered:
			var flicker := 0.3 + (0.05 * sin(time * 2.1 + center.x) + 0.03 * sin(time * 7.7 + center.y) if alive else 0.0)
			draw_texture_rect(_light, Rect2(center - ROOM * 1.5, ROOM * 3.0), false, Color(1.0, 0.76, 0.38, flicker))
			_prop(str(room.prop), center + Vector2(6 if room.id == stands else 0, -2))
			if room.gleam:
				_gleam(center + Vector2(ROOM.x * 0.45, -ROOM.y * 0.3))
			if room.chest:
				_chest(center + Vector2(ROOM.x * 0.42, ROOM.y * 0.28))
			if not str(room.guard).is_empty():
				_figure(ArtLibrary.actor_frame(str(room.guard), "idle"), center + Vector2(17, ROOM.y * 0.72), 44.0, false)
		else:
			var wide := font.get_string_size("？", HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x
			draw_string(font, center + Vector2(-wide * 0.5, 8), "？", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color("#a99a78"))
		if room.id == chosen:
			var ring := hollow(room.id, center, 7.0)
			ring.append(ring[0])
			draw_polyline(ring, Color("#f0cd7c"), 2.5, true)
	if known.has(stands):
		_figure(ArtLibrary.actor_frame("hero", "idle"), place(known[stands].at) + Vector2(-ROOM.x * 0.4, ROOM.y * 0.75), 54.0, true)

func _shape(points: Array, color: Color) -> void:
	var outline := PackedVector2Array(points)
	draw_colored_polygon(outline, color)
	outline.append(outline[0])
	draw_polyline(outline, EDGE, 1.6, true)

func _block(corner: Vector2, span: Vector2, color: Color) -> void:
	_shape([corner, corner + Vector2(span.x, 0), corner + span, corner + Vector2(0, span.y)], color)

func _oval(center: Vector2, reach: Vector2, color: Color) -> void:
	var points: Array = []
	for step: int in 20:
		points.append(center + Vector2.from_angle(TAU * step / 20.0) * reach)
	_shape(points, color)

func _sword(foot: Vector2, lean: float, tone: Color) -> void:
	var up := Vector2(lean, -1.0).normalized()
	var side := up.orthogonal()
	draw_line(foot, foot + up * 20.0, EDGE, 5.4, true)
	draw_line(foot, foot + up * 19.0, tone, 3.2, true)
	draw_line(foot + up * 13.0 - side * 4.0, foot + up * 13.0 + side * 4.0, Color("#c9a45a"), 2.6, true)

## What stands in a room, flat and outlined, a hand high.
func _prop(kind: String, c: Vector2) -> void:
	match kind:
		"door":
			_block(c + Vector2(-13, -15), Vector2(26, 27), STONE)
			_block(c + Vector2(-8, -9), Vector2(16, 21), DARK)
			draw_line(c + Vector2(0, -9), c + Vector2(0, 12), EDGE, 1.4)
		"vents":
			for x: float in [-13.0, 1.0, 14.0]:
				draw_line(c + Vector2(x - 5, 9), c + Vector2(x + 5, 6), Color("#e0703a"), 3.0, true)
				var drift := sin(time * 1.6 + x) * 2.5 if alive else 0.0
				draw_polyline(PackedVector2Array([c + Vector2(x, 4), c + Vector2(x + 3 + drift, -4), c + Vector2(x - 2 + drift, -12)]), Color(0.95, 0.9, 0.82, 0.4), 2.5, true)
		"ore":
			for spot: Vector2 in [Vector2(-14, 3), Vector2(-2, -6), Vector2(11, 1)]:
				_shape([c + spot + Vector2(-6, 6), c + spot + Vector2(-3, -7), c + spot + Vector2(2, -9), c + spot + Vector2(6, 6)], Color("#d5643a"))
				draw_line(c + spot + Vector2(-1, -5), c + spot + Vector2(1, 4), Color("#f3a566"), 1.6, true)
		"bones":
			_oval(c + Vector2(0, 5), Vector2(19, 8), DARK)
			for bone: Vector2 in [Vector2(-9, 3), Vector2(7, 6), Vector2(1, 0)]:
				draw_line(c + bone - Vector2(6, 2), c + bone + Vector2(6, 2), EDGE, 5.0, true)
				draw_line(c + bone - Vector2(6, 2), c + bone + Vector2(6, 2), Color("#e4dcc4"), 2.8, true)
			_oval(c + Vector2(-3, -6), Vector2(5, 4.5), Color("#e4dcc4"))
		"lava", "pool", "mire", "blood":
			var water: Color = {"lava": Color("#e06a2c"), "pool": Color("#5fa6b4"), "mire": Color("#5d7d3e"), "blood": Color("#9c2f30")}[kind]
			_oval(c + Vector2(0, 4), Vector2(23, 10), STONE.darkened(0.25))
			_oval(c + Vector2(0, 4), Vector2(18, 7), water)
			var sway := sin(time * 1.3) * 2.0 if alive else 0.0
			draw_line(c + Vector2(-9 + sway, 2), c + Vector2(1 + sway, 2), water.lightened(0.45), 1.6, true)
			draw_line(c + Vector2(0 - sway, 6), c + Vector2(9 - sway, 6), water.lightened(0.45), 1.6, true)
		"lamps":
			for x: float in [-15.0, 15.0]:
				_block(c + Vector2(x - 4, -13), Vector2(8, 25), STONE)
				_block(c + Vector2(x - 6, -16), Vector2(12, 4), STONE)
			_oval(c + Vector2(0, 8), Vector2(8, 4), DARK)
		"glyphs":
			_block(c + Vector2(-21, -14), Vector2(42, 15), STONE.darkened(0.2))
			for x: float in [-15.0, -7.5, 0.0, 7.5, 15.0]:
				draw_line(c + Vector2(x, -11), c + Vector2(x, -2), DARK, 1.8)
				draw_line(c + Vector2(x - 2, -8), c + Vector2(x + 2, -8), DARK, 1.8)
		"furnace":
			for x: float in [-7.0, 7.0]:
				_block(c + Vector2(x - 2, 6), Vector2(4, 7), BRONZE.darkened(0.3))
			_oval(c + Vector2(0, 1), Vector2(13, 9), BRONZE)
			_block(c + Vector2(-9, -10), Vector2(18, 4), BRONZE.lightened(0.15))
			_oval(c + Vector2(0, -13), Vector2(3, 2.5), BRONZE)
			_oval(c + Vector2(0, 2), Vector2(5, 3), Color("#3a2418"))
		"drip":
			for spike: Vector2 in [Vector2(-14, -4), Vector2(-5, 1), Vector2(5, -5), Vector2(14, 0)]:
				_shape([c + Vector2(spike.x - 4, -17), c + Vector2(spike.x + 4, -17), c + spike], STONE)
			var fall := fmod(time * 9.0, 11.0) if alive else 5.0
			draw_circle(c + Vector2(-5, 2 + fall * 0.8), 1.8, Color("#cfeee6"))
			_oval(c + Vector2(-3, 12), Vector2(12, 3.5), Color("#cfeee6"))
		"shelf":
			_block(c + Vector2(-17, -16), Vector2(34, 28), WOOD.darkened(0.2))
			for y: float in [-13.0, 0.0]:
				draw_rect(Rect2(c + Vector2(-14, y), Vector2(28, 9)), EDGE)
				for index: int in 5:
					if (index + int(y)) % 4 != 0:
						draw_rect(Rect2(c + Vector2(-13 + index * 5.4, y + 1.5), Vector2(4, 7.5)), [Color("#d9c48e"), Color("#7fb59c"), Color("#c78a5a")][index % 3])
		"swords":
			_sword(c + Vector2(-13, 9), -0.3, Color("#a8764f"))
			_sword(c + Vector2(-3, 12), 0.05, Color("#cfd6d2"))
			_sword(c + Vector2(6, 8), 0.35, Color("#a8764f"))
			_sword(c + Vector2(14, 11), -0.1, Color("#b3b7ae"))
		"seal":
			_block(c + Vector2(-13, -15), Vector2(26, 27), DARK)
			for lean: float in [-1.0, 1.0]:
				draw_line(c + Vector2(-13 * lean, -15), c + Vector2(13 * lean, 12), Color("#e4cf8a"), 3.0, true)
			_block(c + Vector2(-4, -7), Vector2(8, 11), Color("#c9503c"))
		"array":
			var glow := 0.75 + (0.2 * sin(time * 1.8) if alive else 0.0)
			for ring: float in [1.0, 0.62]:
				draw_set_transform(c + Vector2(0, 2), 0.0, Vector2(1.0, 0.5))
				draw_arc(Vector2.ZERO, 23.0 * ring, 0, TAU, 32, EDGE, 5.0, true)
				draw_arc(Vector2.ZERO, 23.0 * ring, 0, TAU, 32, Color(0.62, 0.93, 0.84, glow), 2.4, true)
			for step: int in 6:
				draw_line(Vector2.from_angle(TAU * step / 6.0) * 14.0, Vector2.from_angle(TAU * step / 6.0) * 23.0, Color(0.62, 0.93, 0.84, glow), 2.0, true)
			draw_set_transform(Vector2.ZERO)
		"steps":
			for step: int in 4:
				_block(c + Vector2(-19 + step * 4, 7 - step * 6), Vector2(38 - step * 8, 6), STONE.lightened(0.05 * step))
		"herbs":
			_oval(c + Vector2(0, 9), Vector2(20, 5), Color("#4a3a28"))
			for x: float in [-13.0, 0.0, 13.0]:
				for lean: float in [-6.0, 0.0, 6.0]:
					draw_line(c + Vector2(x, 9), c + Vector2(x + lean, -4 - (3 if lean == 0.0 else 0)), EDGE, 4.4, true)
					draw_line(c + Vector2(x, 9), c + Vector2(x + lean, -4 - (3 if lean == 0.0 else 0)), Color("#7dae5c"), 2.4, true)
				draw_circle(c + Vector2(x, -8), 3.6, EDGE)
				draw_circle(c + Vector2(x, -8), 2.4, Color("#e0694f"))
		"seat":
			_oval(c + Vector2(0, 9), Vector2(14, 4.5), Color("#b89a5c"))
			_shape([c + Vector2(-11, 7), c + Vector2(-5, -5), c + Vector2(5, -5), c + Vector2(11, 7)], Color("#8d8a7c"))
			_oval(c + Vector2(0, -9), Vector2(5, 5), Color("#e4dcc4"))
			draw_circle(c + Vector2(-2, -9), 1.2, EDGE)
			draw_circle(c + Vector2(2, -9), 1.2, EDGE)
		"mirror":
			_oval(c + Vector2(0, -2), Vector2(14, 16), Color("#b99a55"))
			_oval(c + Vector2(0, -2), Vector2(10.5, 12.5), Color("#a9cfd6"))
			draw_line(c + Vector2(-4, 3), c + Vector2(4, -9), Color("#eef8f6"), 2.0, true)
		"crates":
			_block(c + Vector2(-18, -1), Vector2(16, 13), WOOD)
			_block(c + Vector2(1, 1), Vector2(17, 11), WOOD.darkened(0.12))
			_block(c + Vector2(-9, -13), Vector2(15, 12), WOOD.lightened(0.08))
			for corner: Vector2 in [Vector2(-18, 5), Vector2(1, 6), Vector2(-9, -7)]:
				draw_line(c + corner, c + corner + Vector2(15.5, 0), EDGE, 1.2)
		"table":
			for x: float in [-13.0, 13.0]:
				_block(c + Vector2(x - 2, 0), Vector2(4, 12), WOOD.darkened(0.25))
			_block(c + Vector2(-18, -4), Vector2(36, 5), WOOD)
			_shape([c + Vector2(-5, -10), c + Vector2(5, -10), c + Vector2(3, -4), c + Vector2(-3, -4)], Color("#d9d2bd"))
		"planks":
			for row: int in 3:
				_shape([c + Vector2(-21 + row * 3, -9 + row * 7), c + Vector2(17 + row * 3, -12 + row * 7), c + Vector2(18 + row * 3, -7 + row * 7), c + Vector2(-20 + row * 3, -4 + row * 7)], WOOD.darkened(0.08 * row))
		"stele":
			for stone: Vector2 in [Vector2(-14, 2), Vector2(12, 1), Vector2(-1, 6)]:
				_shape([c + stone + Vector2(-6, 7), c + stone + Vector2(-6, -10), c + stone + Vector2(-3, -14), c + stone + Vector2(3, -14), c + stone + Vector2(6, -10), c + stone + Vector2(6, 7)], STONE)
				draw_line(c + stone + Vector2(0, -9), c + stone + Vector2(0, 2), DARK, 1.6)
		"banners":
			for x: float in [-14.0, 0.0, 14.0]:
				var flap := sin(time * 1.7 + x) * 1.6 if alive else 0.0
				draw_line(c + Vector2(x, 12), c + Vector2(x, -17), EDGE, 3.0)
				_shape([c + Vector2(x, -16), c + Vector2(x + 11, -14 + flap), c + Vector2(x + 7, -9 + flap), c + Vector2(x + 11, -4 + flap), c + Vector2(x, -5)], Color("#a8483a"))
		"trees":
			for x: float in [-14.0, 0.0, 14.0]:
				_block(c + Vector2(x - 2, -2), Vector2(4, 14), Color("#6b4331"))
				_oval(c + Vector2(x, -7), Vector2(8, 8), Color("#9a4a38"))

func _figure(frame: Dictionary, foot: Vector2, height: float, look_right: bool) -> void:
	if frame.is_empty():
		return
	var region: Rect2 = frame.region
	var span := Vector2(region.size.x * height / region.size.y, height)
	draw_set_transform(foot, 0.0, Vector2(1.0, 0.3))
	draw_circle(Vector2.ZERO, span.x * 0.3, Color(0, 0, 0, 0.35))
	draw_set_transform(foot, 0.0, Vector2(-1.0 if bool(frame.faces_right) != look_right else 1.0, 1.0))
	draw_texture_rect_region(frame.texture, Rect2(Vector2(-span.x / 2.0, -span.y), span), region)
	draw_set_transform(Vector2.ZERO)

func _chest(center: Vector2) -> void:
	draw_rect(Rect2(center + Vector2(-9, -6), Vector2(18, 13)), EDGE)
	draw_rect(Rect2(center + Vector2(-7.5, -4.5), Vector2(15, 4)), Color("#b07a3c"))
	draw_rect(Rect2(center + Vector2(-7.5, 0.5), Vector2(15, 5)), Color("#8f5f2c"))
	draw_rect(Rect2(center + Vector2(-2, -2), Vector2(4, 5)), Color("#f0cd7c"))

## Something the 神识 made out behind the wall.
func _gleam(center: Vector2) -> void:
	var reach := 6.0 + (1.6 * sin(time * 2.6) if alive else 0.0)
	draw_colored_polygon(PackedVector2Array([center + Vector2(0, -reach), center + Vector2(1.8, -1.8), center + Vector2(reach, 0), center + Vector2(1.8, 1.8), center + Vector2(0, reach), center + Vector2(-1.8, 1.8), center + Vector2(-reach, 0), center + Vector2(-1.8, -1.8)]), Color("#a8f0dc"))
