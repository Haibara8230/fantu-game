extends Control
## Beside the page of a breakthrough's outcome (event_view.gd render_ceremony): the player still in the room of
## the retreat, on the terrace now laid under them with light about it, or before the cracked 丹田 when it
## failed. Where the staged moment before it (rite.gd) leaves off. Presentation only.
const ArtLibrary = preload("res://scripts/ui/art_library.gd")
const DantianArt = preload("res://scripts/presentation/dantian_art.gd")
const Rite = preload("res://scripts/presentation/rite.gd")
## Where the figure's square stands: the middle of its foot and its side, as parts of the screen's height.
const SEAT := Vector2(0.222, 0.9)
const SIDE := 0.517
var failed := false
var tint := DantianArt.GOLD
var _figure: TextureRect
var _time := 0.0

static func render(ui, layer: Control) -> void:
	var scene := new()
	scene.name = "CeremonyScene"
	scene.failed = bool(ui.ceremony.get("failed", false))
	if int(ui.ceremony.get("grade", -1)) >= 0 and int(ui.ceremony.get("realm", 0)) == 1:
		scene.tint = DantianArt.grade_color(int(ui.ceremony.grade))
	scene.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scene.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(scene)

func _ready() -> void:
	_figure = TextureRect.new()
	_figure.name = "CeremonyFigure"
	_figure.texture = ArtLibrary.texture(ArtLibrary.ui_art("rite_meditation"))
	_figure.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_figure.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_figure.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_figure.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_figure.modulate = Color(0.68, 0.7, 0.74) if failed else Color.WHITE
	add_child(_figure)

func _process(delta: float) -> void:
	_time += delta
	var side := size.y * SIDE
	var foot := Vector2(size.x * SEAT.x, size.y * SEAT.y)
	if not failed:
		foot.y -= side * (Rite.LIFT + 0.006 * sin(_time * 1.2))
	_figure.size = Vector2(side, side)
	_figure.position = foot - Vector2(side * 0.5, side)
	_figure.pivot_offset = Vector2(side * 0.5, side)
	_figure.scale = Vector2(1.0, 1.0 + 0.008 * sin(_time * 1.5))
	queue_redraw()

func _draw() -> void:
	var unit := size.y / 720.0
	var foot := Vector2(size.x * SEAT.x, size.y * SEAT.y)
	var heart := foot - Vector2(0, size.y * SIDE * 0.5)
	draw_set_transform(foot + Vector2(0, -6.0 * unit), 0.0, Vector2(1.0, 0.2))
	draw_circle(Vector2.ZERO, 200.0 * unit, Color(0.03, 0.05, 0.06, 0.45))
	draw_set_transform(Vector2.ZERO)
	if failed:
		var middle := Vector2(foot.x, size.y * 0.44)
		DantianArt.glass(self, middle, 208.0 * unit, 0.06, _time * 0.4, Color("#9b8f86"), DantianArt.PRESSED, 0.0, 0.8)
		DantianArt.cracks(self, middle, 208.0 * unit, 1.0, 0.75)
		return
	# Light standing up from the terrace, and motes going up in it.
	DantianArt.rays(self, heart, 380.0 * unit, 14, _time * 0.09, 0.07, Color(tint, 0.4))
	for ring: int in 3:
		draw_arc(heart, (178.0 + ring * 34.0 + 5.0 * sin(_time * 1.4 - ring)) * unit, 0.0, TAU, 96, Color(tint, 0.34 - ring * 0.09), 2.0 * unit, true)
	DantianArt.terrace(self, foot - Vector2(0, size.y * SIDE * Rite.TERRACE), size.y * SIDE * Rite.WIDE, tint, _time)
	for index: int in 20:
		var way := fposmod(_time * (0.06 + 0.02 * (index % 3)) + index * 0.217, 1.0)
		var at := foot + Vector2(sin(index * 2.7 + way * 2.0) * 200.0, -30.0 - way * 470.0) * unit
		draw_circle(at, (1.6 + index % 3) * unit, Color(tint.lightened(0.3), 0.75 * sin(way * PI)))
