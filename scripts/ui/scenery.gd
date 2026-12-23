extends Control
## What moves in a painted place: smoke over the roofs, light on the water, falling water, lanterns, birds,
## drifting mist, and what the season lets fall. Laid on the backdrop's own picture, by its file name
## (data/art.json `scenery`, all places as shares of the picture); a picture not named there stays still.
const Calendar = preload("res://scripts/core/calendar.gd")
const KINDS := ["smoke", "water", "falls", "glow", "birds", "mist", "leaves"]
## Frames a second: slow things need no more.
const RATE := 30.0
## What falls by the month: [colour, count, how it falls]. Months not named let nothing fall.
const SEASONS := {
	2: ["#f3c3cd", 14, "petal"], 3: ["#f3c3cd", 20, "petal"],
	9: ["#d59a45", 10, "leaf"], 10: ["#c97a38", 14, "leaf"],
	11: ["#ffffff", 120, "snow"], 12: ["#ffffff", 230, "snow"],
}
var backdrop: TextureRect
## The picture itself, where it is not shown by a backdrop (a spot's banner, landscape.gd).
var art: Texture2D
## Whether the picture is stretched to the layer (the duel stage) and does not merely cover it.
var stretched := false
var enabled := true
var month := 1
var time := 0.0
var _wait := 0.0
var _plans := {}
var _plan := {}
var _soft: GradientTexture2D
var _firm: GradientTexture2D
var _frame := Rect2()
## How thick a stroke is here: finer in a small banner than over the whole screen.
var _fine := 1.0

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	name = "Scenery"
	_soft = _round(0.45, 0.55)
	_firm = _round(0.62, 0.92)

## A round spot, `strength` strong as far as `reach` of the way out and gone at the edge.
static func _round(reach: float, strength: float) -> GradientTexture2D:
	var ramp := Gradient.new()
	ramp.set_color(0, Color(1, 1, 1, 1))
	ramp.add_point(reach, Color(1, 1, 1, strength))
	ramp.set_color(ramp.get_point_count() - 1, Color(1, 1, 1, 0))
	var spot := GradientTexture2D.new()
	spot.gradient = ramp
	spot.fill = GradientTexture2D.FILL_RADIAL
	spot.fill_from = Vector2(0.5, 0.5)
	spot.fill_to = Vector2(1.0, 0.5)
	spot.width = 128
	spot.height = 128
	return spot

## Fits the layer to the picture now shown.
func follow(plans: Dictionary, day: int) -> void:
	_plans = plans
	month = Calendar.month(day)
	var shown: bool = enabled and _picture() != null and (backdrop == null or backdrop.visible)
	_plan = _plans.get(_picture().resource_path.get_file().get_basename(), {}) if shown else {}
	visible = not _plan.is_empty()
	set_process(visible)
	queue_redraw()

func _picture() -> Texture2D:
	return backdrop.texture if backdrop != null else art

func plan() -> Dictionary:
	return _plan

func _process(delta: float) -> void:
	time += delta
	_wait += delta
	if _wait >= 1.0 / RATE:
		_wait = 0.0
		queue_redraw()

## A steady number from 0 to 1 for the `index`-th thing.
static func _of(index: int, salt: int) -> float:
	return float(absi(hash(Vector2i(index, salt))) % 10007) / 10007.0

func _at(x: float, y: float) -> Vector2:
	return _frame.position + Vector2(x, y) * _frame.size

func _blob(at: Vector2, reach: Vector2, colour: Color, firm: bool = false) -> void:
	draw_texture_rect(_firm if firm else _soft, Rect2(at - reach, reach * 2.0), false, colour)

func _draw() -> void:
	if _plan.is_empty() or _picture() == null:
		return
	# The picture covers the screen, its middle in the middle.
	var picture := _picture().get_size()
	var scale_ := maxf(size.x / picture.x, size.y / picture.y)
	_frame = Rect2(Vector2.ZERO, size) if stretched else Rect2((size - picture * scale_) * 0.5, picture * scale_)
	_fine = clampf(_frame.size.y / 720.0, 0.3, 1.0)
	for bank: Array in _plan.get("mist", []):
		_mist(bank)
	for sheet: Array in _plan.get("water", []):
		_water(sheet)
	for fall: Array in _plan.get("falls", []):
		_falls(fall)
	for index: int in _plan.get("smoke", []).size():
		_smoke(_plan.smoke[index], index)
	for index: int in _plan.get("glow", []).size():
		_glow(_plan.glow[index], index)
	if _plan.has("birds"):
		_birds(_plan.birds)
	if _plan.has("leaves"):
		_falling(str(_plan.leaves[0]), int(_plan.leaves[1]), "leaf", 1)
	# Under a roof or underground nothing falls (`"indoors": true`).
	if SEASONS.has(month) and not bool(_plan.get("indoors", false)):
		var season: Array = SEASONS[month]
		_falling(str(season[0]), int(season[1]), str(season[2]), 2)

## [y, height, strength, from, to]: a bank of mist going slowly by between two sides.
func _mist(bank: Array) -> void:
	for index: int in 6:
		var pace := 0.004 + 0.004 * _of(index, 31)
		var way := fposmod(_of(index, 32) + time * pace, 1.0)
		var x := lerpf(bank[3], bank[4], way)
		var fade := smoothstep(0.0, 0.2, way) * (1.0 - smoothstep(0.8, 1.0, way))
		var tall := float(bank[1]) * _frame.size.y * (0.7 + 0.6 * _of(index, 33))
		_blob(_at(x, float(bank[0]) + (_of(index, 34) - 0.5) * float(bank[1])), Vector2(tall * 3.2, tall), Color(1, 1, 1, float(bank[2]) * fade))

## [left, top, right, bottom, how many]: light catching on the ripples.
func _water(sheet: Array) -> void:
	for index: int in int(sheet[4]):
		var turn := time * (0.22 + 0.2 * _of(index, 41)) + _of(index, 42)
		var round_ := int(turn)
		var part := turn - round_
		# Each shines once, then again somewhere else.
		var x := lerpf(sheet[0], sheet[2], _of(index * 131 + round_, 43))
		var down := _of(index * 131 + round_, 44)
		var y := lerpf(sheet[1], sheet[3], down)
		var long := _frame.size.x * lerpf(0.006, 0.016, down) * (0.6 + 0.4 * sin(part * PI))
		var at := _at(x, y) + Vector2(sin(time * 0.8 + index) * 3.0, 0.0)
		var thick := lerpf(1.0, 2.4, down) * _fine
		draw_colored_polygon(PackedVector2Array([at - Vector2(long, 0), at + Vector2(-long * 0.2, -thick), at + Vector2(long, 0), at + Vector2(long * 0.2, thick)]), Color(1, 1, 1, 0.75 * sin(part * PI)))

## [left, top, right, bottom]: streaks running down a fall.
func _falls(fall: Array) -> void:
	var wide := (float(fall[2]) - float(fall[0])) * _frame.size.x
	var count := maxi(3, int(wide / 7.0))
	for index: int in count:
		var part := fposmod(time * (0.35 + 0.25 * _of(index, 51)) + _of(index, 52), 1.0)
		var x := lerpf(fall[0], fall[2], (index + _of(index, 53)) / count)
		var long := (float(fall[3]) - float(fall[1])) * 0.24
		var top := lerpf(float(fall[1]), float(fall[3]) - long, part)
		draw_line(_at(x, top), _at(x, top + long), Color(1, 1, 1, 0.4 * sin(part * PI)), 1.8 * maxf(_fine, 0.6), true)

## [x, y, size]: smoke going up from a roof, bending with the wind and thinning out.
func _smoke(source: Array, salt: int) -> void:
	var unit := float(source[2]) * _frame.size.y
	for index: int in 9:
		var part := fposmod(time * 0.075 + index / 9.0, 1.0)
		var sway := sin(time * 0.5 + part * 4.0 + salt) * unit * 0.35 * part
		var at := _at(source[0], source[1]) + Vector2(part * part * unit * 2.8 + sway, -part * unit * 5.6)
		var reach := unit * (0.28 + part * 0.95)
		_blob(at, Vector2(reach, reach), Color(0.94, 0.95, 0.96, 0.62 * smoothstep(0.0, 0.08, part) * (1.0 - part)), true)

## [x, y, size, colour]: a flame behind paper, never quite steady.
func _glow(lamp: Array, salt: int) -> void:
	var reach := float(lamp[2]) * _frame.size.y
	var colour := Color(str(lamp[3]))
	colour.a = 0.34 + 0.1 * sin(time * 1.7 + salt * 2.1) + 0.05 * sin(time * 7.3 + salt)
	_blob(_at(lamp[0], lamp[1]), Vector2(reach, reach), colour)

## [top, bottom, how many]: far birds crossing, a flock now and then.
func _birds(band: Array) -> void:
	var round_ := int(time / 46.0)
	var part := fposmod(time, 46.0) / 34.0
	if part > 1.0:
		return
	var left := round_ % 2 == 1
	var lead := Vector2(lerpf(-0.1, 1.15, part), lerpf(band[0], band[1], _of(round_, 61)) + sin(time * 0.35) * 0.012)
	for index: int in int(band[2]):
		var place := lead - Vector2((index + 1) / 2 * 0.02 + _of(index, 62) * 0.006, (index + 1) / 2 * 0.013 * (1 if index % 2 == 0 else -1))
		if left:
			place.x = 1.0 - place.x
		var at := _at(place.x, place.y)
		# A few beats, then it glides.
		var beat := time * 6.5 + index * 0.9
		var lift := sin(beat) if fposmod(beat, TAU * 5.0) < TAU * 3.0 else 0.35
		var wing := _frame.size.y * (0.0078 + 0.0018 * _of(index, 63))
		for side: float in [-1.0, 1.0]:
			draw_polyline(PackedVector2Array([at, at + Vector2(side * wing * 0.55, -wing * (0.2 + 0.42 * lift)), at + Vector2(side * wing * 1.25, -wing * 0.5 * lift)]), Color(0.16, 0.2, 0.24, 0.75), 2.0 * maxf(_fine, 0.45), true)

func _falling(colour_name: String, count: int, manner: String, salt: int) -> void:
	var colour := Color(colour_name)
	for index: int in count:
		var near := 0.5 + 0.5 * _of(index, 71 + salt)
		var part := fposmod(time * (0.035 if manner != "snow" else 0.05) * (0.6 + near * 0.7) + _of(index, 72 + salt), 1.0)
		var drift := sin(time * (0.5 + _of(index, 73 + salt)) + index) * 0.012
		var at := _at(fposmod(_of(index, 74 + salt) * 1.3 + part * (0.22 if manner != "snow" else 0.08), 1.3) - 0.15 + drift, part * 1.1 - 0.05)
		var unit := _frame.size.y * 0.0062 * near
		colour.a = 0.9 * near * smoothstep(0.0, 0.08, part) * (1.0 - smoothstep(0.86, 1.0, part))
		if manner == "snow":
			_blob(at, Vector2(unit, unit) * 1.3, colour, true)
			continue
		# A flat thing turning over as it comes down.
		var along := Vector2.from_angle(time * (0.7 + _of(index, 75 + salt)) + index) * unit * (1.5 if manner == "leaf" else 1.1)
		var across := along.orthogonal() * 0.55 * (0.35 + 0.65 * absf(sin(time * 1.6 + index * 1.3)))
		draw_colored_polygon(PackedVector2Array([at - along, at + across - along * 0.1, at + along, at - across - along * 0.1]), colour)
