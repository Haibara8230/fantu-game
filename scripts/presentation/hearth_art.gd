extends RefCounted
## Fire, smoke and sparks in the flat outlined style, for brewing and smithing (rite.gd). Presentation only.
const INK := Color("#3a1712")
const LAYERS := [[1.0, Color("#d8502c")], [0.7, Color("#f0953c")], [0.4, Color("#fbe08a")]]

## One tongue of fire standing on `foot`, leaning and flickering by `clock`; `seed_value` keeps neighbours apart.
static func tongue(on: CanvasItem, foot: Vector2, wide: float, tall: float, clock: float, seed_value: float, alpha: float = 1.0) -> void:
	var lick := 0.82 + 0.14 * sin(clock * 9.0 + seed_value * 2.7) + 0.08 * sin(clock * 17.0 + seed_value * 5.1)
	var lean := (sin(clock * 5.3 + seed_value * 1.9) * 0.22 + sin(clock * 11.0 + seed_value) * 0.08) * wide
	for index: int in LAYERS.size():
		var part: float = LAYERS[index][0]
		var half := wide * 0.5 * part
		var high := tall * lick * lerpf(1.0, 0.78, float(index) / 2.0) * lerpf(1.0, part, 0.55)
		var tip := foot + Vector2(lean * (1.0 - index * 0.2), -high)
		var points := PackedVector2Array()
		for step: int in 11:
			points.append((foot + Vector2(-half * 0.35, 0)).bezier_interpolate(foot + Vector2(-half * 1.9, -high * 0.12), foot + Vector2(-half * 0.25 + lean * 0.3, -high * 0.55), tip, step / 10.0))
		for step: int in range(1, 11):
			points.append(tip.bezier_interpolate(foot + Vector2(half * 0.45 + lean * 0.5, -high * 0.5), foot + Vector2(half * 1.9, -high * 0.12), foot + Vector2(half * 0.35, 0), step / 10.0))
		if Geometry2D.triangulate_polygon(points).is_empty():
			continue
		on.draw_colored_polygon(points, Color(LAYERS[index][1], alpha))
		if index == 0:
			points.append(points[0])
			on.draw_polyline(points, Color(INK, alpha), maxf(1.5, wide * 0.035), true)

## A curl of smoke or steam grown to `way` (0..1).
static func puff(on: CanvasItem, at: Vector2, wide: float, way: float, color: Color) -> void:
	var fade := sin(clampf(way, 0.0, 1.0) * PI) * color.a
	for lump: Array in [[Vector2(-0.32, 0.08), 0.32], [Vector2(0.3, 0.05), 0.34], [Vector2(0.0, -0.18), 0.42], [Vector2(0.02, 0.16), 0.36]]:
		on.draw_circle(at + Vector2(lump[0]) * wide, float(lump[1]) * wide, Color(color, fade * 0.55))

## Sparks flung from `at` a moment `age` ago (seconds).
static func sparks(on: CanvasItem, at: Vector2, unit: float, age: float, seed_value: int, count: int = 18) -> void:
	if age < 0.0 or age > 0.75:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	for index: int in count:
		var angle := rng.randf_range(-PI * 0.96, -PI * 0.04)
		var speed := rng.randf_range(150.0, 420.0)
		var life := rng.randf_range(0.3, 0.75)
		if age > life:
			continue
		var now := at + Vector2(cos(angle) * speed * age, sin(angle) * speed * age + 520.0 * age * age) * unit
		var before := maxf(0.0, age - 0.035)
		var tail := at + Vector2(cos(angle) * speed * before, sin(angle) * speed * before + 520.0 * before * before) * unit
		on.draw_line(tail, now, Color("#f79a3c") if index % 3 else Color("#fbe08a"), rng.randf_range(2.0, 4.0) * unit * (1.0 - age / life * 0.6), true)
