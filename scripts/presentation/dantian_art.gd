extends RefCounted
## What the 丹田 and what is built in it look like, drawn for the 筑基 stage, the breakthrough's staged moment
## and the page after it (founding_scene.gd, rite.gd, ceremony_scene.gd): the great round glass with its
## 灵液, and the lotus terrace (道台) the 灵液 sets into. Flat colours and clear outlines. Presentation only.
const LIQUID := Color("#7fc8d8")
const DEEP := Color("#2f7f96")
const GOLD := Color("#ffe5a4")
const INK := Color("#1c2b29")
const PRESSED := Color("#d9655a")
## The terrace by the grade of what was laid: 下品, 中品, 上品, 无瑕.
const GRADES := [Color("#9fb4a8"), Color("#7fcdb4"), Color("#f0cf7c"), Color("#f0a35c")]

static func grade_color(grade: int) -> Color:
	return GRADES[clampi(grade, 0, GRADES.size() - 1)]

## The glass filled to `share`, its rim in `rim`, glowing in `glow` (`warmth` 0..1); `alpha` for all of it.
static func glass(on: CanvasItem, middle: Vector2, radius: float, share: float, clock: float, rim: Color, glow: Color, warmth: float, alpha: float = 1.0) -> void:
	var unit := radius / 208.0
	for ring: int in 4:
		on.draw_circle(middle, radius + (8.0 + ring * 9.0) * unit, Color(glow, (0.05 + 0.045 * warmth) * alpha))
	on.draw_circle(middle, radius, Color(0.03, 0.08, 0.1, 0.62 * alpha))
	if share > 0.01:
		liquid(on, middle, radius, share, clock * 0.8 + 1.7, 5.0 * unit, Color(DEEP, 0.75 * alpha))
		liquid(on, middle, radius, share, clock, 4.0 * unit, Color(LIQUID, 0.62 * alpha))
		# Motes rising through it.
		for index: int in 14:
			var way := fposmod(clock * (0.05 + 0.012 * (index % 4)) + index * 0.137, 1.0)
			var at := middle + Vector2(sin(index * 2.4) * 0.72 * radius, radius - way * 2.0 * radius * share)
			if at.distance_to(middle) < radius - 8.0 * unit:
				on.draw_circle(at, (1.6 + index % 3) * unit, Color(1, 1, 1, 0.34 * sin(way * PI) * alpha))
	on.draw_arc(middle, radius, 0.0, TAU, 96, Color(rim, alpha), 3.0 * unit, true)
	on.draw_arc(middle, radius + 7.0 * unit, 0.0, TAU, 96, Color(rim, 0.3 * alpha), 1.2 * unit, true)

## The 灵液 up to `share` of the glass: a surface with slow waves, closed by the glass below it.
static func liquid(on: CanvasItem, middle: Vector2, radius: float, share: float, phase: float, wave: float, color: Color) -> void:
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
		on.draw_colored_polygon(points, color)
		if surface.size() > 2:
			on.draw_polyline(surface, Color(1, 1, 1, 0.45 * color.a), 2.0 * radius / 208.0, true)

## Cracks across the glass, grown to `way` (0..1).
static func cracks(on: CanvasItem, middle: Vector2, radius: float, way: float, alpha: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var hit := middle + Vector2(-0.18, -0.3) * radius
	for crack: int in 9:
		var angle := crack * TAU / 9.0 + rng.randf_range(-0.25, 0.25)
		var points := PackedVector2Array([hit])
		for step: int in [2, 7, 3, 6, 2, 7, 4, 7, 3][crack]:
			var next := points[-1] + Vector2(cos(angle), sin(angle)) * radius * rng.randf_range(0.14, 0.3) * way
			if next.distance_to(middle) > radius:
				break
			points.append(next)
			angle += rng.randf_range(-0.5, 0.5)
		if points.size() > 1:
			on.draw_polyline(points, Color(INK, 0.8 * alpha), 6.0 * radius / 208.0)
			on.draw_polyline(points, Color("#f3d9cf", alpha), 2.4 * radius / 208.0)

## The lotus terrace, its top at `top` and `wide` across, in the colour of its grade.
static func terrace(on: CanvasItem, top: Vector2, wide: float, tint: Color, clock: float, alpha: float = 1.0) -> void:
	if wide < 8.0:
		return
	var half := wide * 0.5
	for ring: int in 4:
		_oval(on, top + Vector2(0, wide * 0.06), Vector2(half * (1.12 + ring * 0.09), half * (0.36 + ring * 0.05)), Color(tint, 0.09 * alpha))
	var line := maxf(1.5, wide / 190.0)
	var dark := tint.darkened(0.42)
	# The petals behind, the slab they hold, then those in front.
	_petals(on, top + Vector2(0, wide * 0.055), half, tint.darkened(0.25), line, alpha, false)
	_oval(on, top + Vector2(0, wide * 0.05), Vector2(half * 0.93, half * 0.25), Color(dark, alpha), Color(INK, alpha), line)
	_oval(on, top, Vector2(half * 0.93, half * 0.23), Color(tint.lightened(0.12), alpha), Color(INK, alpha), line)
	_oval(on, top, Vector2(half * 0.76, half * 0.175), Color(tint, alpha), Color(dark, alpha), line * 0.7)
	# A light going round the slab.
	for mark: int in 12:
		var angle := mark * TAU / 12.0
		var lit := pow(0.5 + 0.5 * cos(angle - clock * 1.3), 4.0)
		var at := top + Vector2(cos(angle) * half * 0.845, sin(angle) * half * 0.202)
		on.draw_circle(at, line * (1.3 + lit), Color(1, 1, 0.92, (0.35 + 0.6 * lit) * alpha))
	_petals(on, top + Vector2(0, wide * 0.055), half, tint, line, alpha, true)

static func _petals(on: CanvasItem, middle: Vector2, half: float, tint: Color, line: float, alpha: float, front: bool) -> void:
	# A row between the others first, darker, then the row that lies over it.
	for row: int in 2:
		var count := 8 - row
		var order: Array = range(count)
		# From the sides toward the middle, so that the middle one lies on top.
		order.sort_custom(func(a: int, b: int) -> bool: return absf(a - (count - 1) * 0.5) > absf(b - (count - 1) * 0.5))
		for index: int in order:
			var angle := lerpf(PI * 0.97, PI * 0.03, (index + 0.5) / float(count))
			if not front:
				angle = -angle
			var root := middle + Vector2(cos(angle) * half * 0.8, sin(angle) * half * 0.17)
			var out := Vector2(cos(angle) * 1.1, 0.62 if front else -0.5)
			var tip := root + out * half * (0.32 if front else 0.2) + Vector2(cos(angle) * half * 0.05, -half * 0.05)
			var side := Vector2(half * (0.13 + 0.12 * absf(sin(angle))), 0.0).rotated((cos(angle) * -0.7) if front else (cos(angle) * 0.7))
			var points := PackedVector2Array()
			for step: int in 11:
				points.append((root - side * 0.8).bezier_interpolate(root - side * 1.35 + out * half * 0.14, tip - side * 0.62 - out * half * 0.05, tip, step / 10.0))
			for step: int in range(1, 11):
				points.append(tip.bezier_interpolate(tip + side * 0.62 - out * half * 0.05, root + side * 1.35 + out * half * 0.14, root + side * 0.8, step / 10.0))
			if Geometry2D.triangulate_polygon(points).is_empty():
				continue
			var fill := tint.darkened(0.2) if row == 0 else tint
			on.draw_colored_polygon(points, Color(fill, alpha))
			points.append(points[0])
			on.draw_polyline(points, Color(INK, alpha), line, true)
			for vein: float in [-0.34, 0.0, 0.34]:
				on.draw_line(root + side * vein + out * half * 0.05, (root + side * vein * 0.8).lerp(tip, 0.7), Color(fill.lightened(0.4), 0.7 * alpha), line * 0.8, true)

## Beams of light standing round `heart`, fading out at `far`.
static func rays(on: CanvasItem, heart: Vector2, far: float, count: int, turn: float, wide: float, color: Color) -> void:
	for ray: int in count:
		var angle := ray * TAU / count + turn
		var spread := wide * (1.0 + 0.4 * sin(ray * 2.3 + turn * 4.0))
		var reach := far * (0.85 + 0.15 * sin(ray * 1.7))
		var none := Color(color, 0.0)
		on.draw_polygon(PackedVector2Array([heart, heart + Vector2(cos(angle - spread), sin(angle - spread)) * reach, heart + Vector2(cos(angle + spread), sin(angle + spread)) * reach]), PackedColorArray([color, none, none]))

static func _oval(on: CanvasItem, middle: Vector2, reach: Vector2, fill: Color, edge: Color = Color.TRANSPARENT, line: float = 0.0) -> void:
	var points := PackedVector2Array()
	for step: int in 48:
		var angle := step * TAU / 48.0
		points.append(middle + Vector2(cos(angle) * reach.x, sin(angle) * reach.y))
	on.draw_colored_polygon(points, fill)
	if line > 0.0:
		points.append(points[0])
		on.draw_polyline(points, edge, line, true)
