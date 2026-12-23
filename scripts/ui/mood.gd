extends Control
## What somebody feels while saying a line (scenes.json `mood`), beside the head of their standing figure
## (event_view.gd): a drop of sweat, a vein, a puff of breath, drawn here; and the small move that goes
## with it. Without a mood the one speaking only stirs a little. The move plays once, when the line comes.
const KINDS := ["sweat", "angry", "shy", "laugh", "sigh", "startle", "think", "glad", "down"]
const INK := Color("#2a2025")
var kind := ""
var head: Array = [0.5, 0.2, 0.03, 0.2]
## Which way the figure looks on the screen: 1 to the right.
var facing := 1
## Seconds since the line came; past the move for a line already told.
var time := 0.0
var rest := Vector2.ZERO

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	name = "Mood"

func _process(delta: float) -> void:
	time += delta
	var picture: Control = get_parent()
	var move := _move()
	picture.offset_left = -240.0 + move.x
	picture.offset_right = 240.0 + move.x
	picture.offset_top = move.y
	picture.offset_bottom = move.y
	queue_redraw()

## The figure's shift from where it stands.
func _move() -> Vector2:
	var hop := func(from: float, long: float, high: float) -> float:
		return -sin(clampf((time - from) / long, 0.0, 1.0) * PI) * high
	match kind:
		"laugh":
			return Vector2(0.0, hop.call(0.0, 0.18, 9.0) + hop.call(0.2, 0.18, 9.0) + hop.call(0.4, 0.18, 6.0))
		"glad":
			return Vector2(0.0, hop.call(0.0, 0.26, 14.0))
		"startle":
			return Vector2(-facing * 10.0 * ease(clampf(time / 0.12, 0.0, 1.0), 0.4), hop.call(0.0, 0.22, 20.0))
		"angry":
			return Vector2(sin(time * 62.0) * 5.0 * maxf(0.0, 1.0 - time / 0.4), 0.0)
		"sweat", "shy":
			return Vector2(-facing * 9.0 * smoothstep(0.0, 0.35, time), 0.0)
		"sigh", "down":
			return Vector2(0.0, 10.0 * smoothstep(0.0, 0.7, time))
	return Vector2(0.0, hop.call(0.0, 0.24, 5.0))

func _draw() -> void:
	if kind.is_empty():
		return
	var texture: Texture2D = (get_parent() as TextureRect).texture
	var tall := minf(size.y, size.x * texture.get_height() / texture.get_width())
	var wide := tall * texture.get_width() / texture.get_height()
	var corner := (size - Vector2(wide, tall)) * 0.5
	var middle := Vector2(float(head[0]) if facing > 0 else 1.0 - float(head[0]), float(head[3])) * Vector2(wide, tall) + corner
	var half := Vector2(float(head[1]) * wide, (float(head[3]) - float(head[2])) * tall)
	# It springs up, a little past its size and back.
	var grown := clampf((time - 0.08) / 0.2, 0.0, 1.0)
	var unit := tall * 0.052 * (grown * (1.0 + 0.7 * sin(grown * PI)))
	if unit <= 0.1:
		return
	var front := middle + Vector2(facing * (half.x + unit * 1.1), -half.y * 0.62)
	var back := middle + Vector2(-facing * (half.x + unit * 0.9), -half.y * 0.5)
	match kind:
		"sweat":
			_drop(back + Vector2(0, unit * 0.35 * sin(time * 2.4)), unit * 1.05)
		"angry":
			_vein(back + Vector2(0, -unit * 0.3), unit * (1.0 + 0.09 * sin(time * 9.0)))
		"shy":
			for index: int in 3:
				var at := middle + Vector2(facing * half.x * 0.16 + (index - 1) * unit * 0.26, half.y * 0.1)
				draw_line(at + Vector2(unit * 0.08, -unit * 0.15), at + Vector2(-unit * 0.08, unit * 0.15), Color("#e0705f", 0.75 * grown), unit * 0.09, true)
			_drop(back, unit * 0.7)
		"laugh":
			for index: int in 3:
				var way := Vector2.from_angle(-PI * 0.5 + facing * (0.35 + index * 0.42))
				var near := middle + way * (half.y + unit * (0.5 + 0.16 * sin(time * 8.0)))
				_stroke(near, near + way * unit * 0.95, unit * 0.2, Color("#f3cf6b"))
		"startle":
			for index: int in 3:
				var way := Vector2.from_angle(-PI * 0.5 + facing * (0.3 + index * 0.4))
				var side := way.orthogonal() * unit * 0.24
				var near := middle + way * (half.y + unit * 0.45)
				_shape(PackedVector2Array([near, near + way * unit * 1.3 + side, near + way * unit * 1.3 - side]), Color("#fff6da"))
		"think":
			var bubble := front + Vector2(facing * unit * 0.7, -unit * 0.5 + unit * 0.1 * sin(time * 2.0))
			_round(front + Vector2(-facing * unit * 0.35, unit * 0.6), unit * 0.2, Color("#f4f0e4"))
			var oval := PackedVector2Array()
			for step: int in 28:
				oval.append(bubble + Vector2(cos(TAU * step / 28.0) * unit * 1.25, sin(TAU * step / 28.0) * unit * 0.74))
			_shape(oval, Color("#f4f0e4"))
			for index: int in 3:
				if time > 0.35 + index * 0.28:
					draw_circle(bubble + Vector2((index - 1) * unit * 0.58, 0), unit * 0.15, INK)
		"glad":
			for spark: Array in [[Vector2(0, 0), 0.85, 0.0], [Vector2(0.95, 0.75), 0.5, 1.4], [Vector2(-0.15, 1.35), 0.4, 2.6]]:
				var reach := unit * float(spark[1]) * (0.82 + 0.18 * sin(time * 5.0 + float(spark[2])))
				var star := PackedVector2Array()
				for step: int in 8:
					star.append(front + Vector2(spark[0].x * facing, spark[0].y) * unit + Vector2.from_angle(TAU * step / 8.0) * reach * (1.0 if step % 2 == 0 else 0.3))
				_shape(star, Color("#f7dc83"))
		"sigh":
			# A breath let out, drifting off and gone.
			var gone := fmod(maxf(0.0, time - 0.1), 2.6) / 2.6
			var mouth := middle + Vector2(facing * (half.x + unit * (0.3 + gone * 1.5)), half.y * (0.45 - gone * 0.2))
			var pale := Color("#f0f4f2")
			for puff: Array in [[Vector2(0, 0), 0.5], [Vector2(0.55, -0.18), 0.4], [Vector2(0.5, 0.25), 0.32]]:
				var at := mouth + Vector2(puff[0].x * facing, puff[0].y) * unit
				draw_circle(at, unit * float(puff[1]) * (0.7 + gone * 0.5) * (1.0 - smoothstep(0.72, 1.0, gone)) + 2.4 * float(gone < 0.98), INK)
			for puff: Array in [[Vector2(0, 0), 0.5], [Vector2(0.55, -0.18), 0.4], [Vector2(0.5, 0.25), 0.32]]:
				var at := mouth + Vector2(puff[0].x * facing, puff[0].y) * unit
				draw_circle(at, unit * float(puff[1]) * (0.7 + gone * 0.5) * (1.0 - smoothstep(0.72, 1.0, gone)), pale)
		"down":
			# Lines coming down before the brow.
			for index: int in 4:
				var at := front + Vector2(facing * (index * unit * 0.62 - unit * 0.5), -unit * 0.7)
				_stroke(at, at + Vector2(0, unit * (2.0 - 0.38 * index) * smoothstep(0.1, 0.6, time) + 0.1), unit * 0.13, Color("#7f9bb4"))

func _shape(points: PackedVector2Array, colour: Color) -> void:
	var ring := points.duplicate()
	ring.append(points[0])
	draw_polyline(ring, INK, 5.0, true)
	draw_colored_polygon(points, colour)

func _round(at: Vector2, reach: float, colour: Color) -> void:
	draw_circle(at, reach + 2.4, INK)
	draw_circle(at, reach, colour)

func _stroke(from: Vector2, to: Vector2, thick: float, colour: Color) -> void:
	for layer: Array in [[INK, 2.5], [colour, 0.0]]:
		draw_line(from, to, layer[0], thick + float(layer[1]) * 2.0, true)
		draw_circle(from, thick * 0.5 + float(layer[1]), layer[0])
		draw_circle(to, thick * 0.5 + float(layer[1]), layer[0])

func _drop(at: Vector2, unit: float) -> void:
	var points := PackedVector2Array([at + Vector2(0, -unit * 1.15)])
	for step: int in 17:
		points.append(at + Vector2(0, unit * 0.1) + Vector2.from_angle(-0.55 + (PI + 1.1) * step / 16.0) * unit * 0.55)
	_shape(points, Color("#a9d8ee"))
	draw_circle(at + Vector2(-unit * 0.18, unit * 0.12), unit * 0.13, Color(1, 1, 1, 0.9))

func _vein(at: Vector2, unit: float) -> void:
	# Four bent strokes, their backs to one another.
	for pass_: int in 2:
		for index: int in 4:
			var turn := PI * 0.5 * index + PI * 0.25
			var line := PackedVector2Array()
			for step: int in 7:
				line.append(at + Vector2.from_angle(turn) * unit * 1.25 + Vector2.from_angle(turn + PI - 0.7 + 1.4 * step / 6.0) * unit * 0.72)
			draw_polyline(line, INK if pass_ == 0 else Color("#d8493c"), unit * 0.24 + (5.0 if pass_ == 0 else 0.0), true)
