extends Control
## The room a scroll is opened in: sitting to retreat, lighting a furnace, at the smith's anvil. The room's
## own picture fills the screen; on its left the player sits on the cushion with qi drawn to them, or the
## furnace stands over its fire, and the scroll keeps to the right. Presentation only.
const ArtLibrary = preload("res://scripts/ui/art_library.gd")
const SCREENS := ["retreat", "alchemy", "forge"]
## What the spot's actions are called for each screen, to find the room when none was turned to.
const ACTIONS := {"retreat": "cultivate", "alchemy": "alchemy", "forge": "forge"}
const MOTES := 26
var kind := "retreat"
var tint := Color("#8fd0c4")
var colors: Array[Color] = []
var _figure: TextureRect
var _time := 0.0
var _rng := RandomNumberGenerator.new()
var _motes: Array[Dictionary] = []

## The picture of the room: the spot turned to, else the one here where this is done, else the place.
static func picture(ui, screen: String) -> Texture2D:
	var session = ui.session
	var here := str(session.player.location)
	var chosen := ArtLibrary.texture(ArtLibrary.scene_path(here, ui.selected_spot)) if not ui.selected_spot.is_empty() else null
	if chosen != null:
		return chosen
	for spot: Dictionary in session.content.locations[here].spots:
		if str(ACTIONS.get(screen, "")) in spot.actions and session.spot_open(spot):
			var painted := ArtLibrary.texture(ArtLibrary.scene_path(here, str(spot.id)))
			if painted != null:
				return painted
	return ArtLibrary.texture(ArtLibrary.fullscreen_location_path(here))

static func render(ui, layer: Control, screen: String) -> void:
	var room := new()
	room.kind = screen
	for element: String in ui.session.player.get("roots", []):
		room.colors.append(Color(str(ui.session.content.element_info(element).get("color", "#8fd0c4"))))
	room.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	room.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(room)

func _ready() -> void:
	_rng.seed = 11
	for index: int in MOTES:
		_motes.append({"angle": _rng.randf() * TAU, "far": _rng.randf_range(0.5, 1.0), "speed": _rng.randf_range(0.05, 0.13), "phase": _rng.randf(), "size": _rng.randf_range(2.0, 4.6)})
	_figure = TextureRect.new()
	_figure.name = "RoomFigure"
	_figure.texture = ArtLibrary.texture(ArtLibrary.ui_art({"retreat": "rite_meditation", "forge": "anvil"}.get(kind, "rite_furnace")))
	_figure.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_figure.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_figure.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_figure.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_figure.anchor_left = 0.185
	_figure.anchor_right = 0.185
	_figure.anchor_top = 0.9
	_figure.anchor_bottom = 0.9
	var side: float = {"retreat": 380.0, "forge": 400.0}.get(kind, 330.0)
	_figure.offset_left = -side / 2.0
	_figure.offset_right = side / 2.0
	_figure.offset_top = -side
	# Wider than high, the smith's corner sinks in its square to stand on the floor.
	_figure.offset_bottom = 58.0 if kind == "forge" else 0.0
	_figure.pivot_offset = Vector2(side / 2.0, side)
	add_child(_figure)

func _process(delta: float) -> void:
	_time += delta
	# A slow breath; the furnace only trembles.
	_figure.scale = Vector2(1.0, 1.0 + (0.008 if kind == "retreat" else 0.003) * sin(_time * (1.5 if kind == "retreat" else 9.0)))
	queue_redraw()

func _draw() -> void:
	var foot := Vector2(size.x * 0.185, size.y * 0.9)
	# A soft shadow on the floor, so that nothing floats.
	draw_set_transform(foot + Vector2(0, -26), 0.0, Vector2(1.0, 0.2))
	draw_circle(Vector2.ZERO, 165.0, Color(0.03, 0.05, 0.06, 0.38))
	draw_set_transform(Vector2.ZERO)
	var heart := foot + Vector2(0, -170)
	if kind == "retreat":
		for ring: int in 3:
			var breath := 0.5 + 0.5 * sin(_time * 1.5 - ring * 0.5)
			draw_arc(heart, 150.0 + ring * 30.0 + breath * 8.0, 0.0, TAU, 72, Color(tint, 0.2 - ring * 0.055), 2.0, true)
	for index: int in _motes.size():
		var mote := _motes[index]
		var hue: Color = colors[index % colors.size()] if not colors.is_empty() else tint
		var way := fposmod(float(mote.phase) + _time * float(mote.speed), 1.0)
		var at: Vector2
		if kind == "retreat":
			# Qi drawn in from around, turning as it comes.
			var angle := float(mote.angle) + way * 1.6
			at = heart + Vector2(cos(angle), sin(angle) * 0.8) * (250.0 * float(mote.far) * (1.0 - way) + 24.0)
		else:
			# Sparks and warm air rising from the furnace.
			hue = Color("#f0a35c") if index % 3 else Color("#f7dc8f")
			at = foot + Vector2(sin(float(mote.angle) + _time * 0.7) * 90.0 * float(mote.far), -80.0 - way * 330.0)
		draw_circle(at, float(mote.size), Color(hue, 0.75 * sin(way * PI)))
