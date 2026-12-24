extends Control
## A sub-stage reached (炼气中期 and the like), told over whatever is on the screen: the one who rose, sitting
## in the light of it, and beside them the stage's name, what it feels like, what it raised and what opened
## with it, until 知道了, Esc or a click outside. A realm has its own moment (rite.gd, ceremony_scene.gd).
## Presentation only: main.gd _tell_rise finds the entry and hands over what the player had before.
const ArtLibrary = preload("res://scripts/ui/art_library.gd")
const DantianArt = preload("res://scripts/presentation/dantian_art.gd")
const UiSkin = preload("res://scripts/ui/ui_skin.gd")
const SIDE := 360.0
const RAISED := [["气血上限", "max_hp"], ["灵力上限", "max_qi"], ["攻击加成", "attack"], ["神识", "sense"]]
var ui
var tint := Color("#8fd0c4")
var hues: Array[Color] = []
var _figure: TextureRect
var _scene: Texture2D
var _time := 0.0

## What a stage changes, to be compared before and after.
static func measure(session) -> Dictionary:
	if session.player.is_empty():
		return {}
	return {"max_hp": int(session.player.get("max_hp", 0)), "max_qi": int(session.player.get("max_qi", 0)), "attack": int(session.attack_bonus()), "sense": int(session.sense())}

## `before` is measure() as it stood; `news` what opened (unlocks.gd).
static func show_for(target, before: Dictionary, news: Array) -> Control:
	close(target)
	var card := new()
	card.name = "RiseCard"
	card.ui = target
	card._scene = ArtLibrary.texture(ArtLibrary.fullscreen_location_path(str(target.session.player.location)))
	var session = target.session
	for element: String in session.player.get("roots", []):
		card.hues.append(Color(str(session.content.element_info(element).get("color", "#8fd0c4"))))
	card.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	card.mouse_filter = Control.MOUSE_FILTER_STOP
	card.z_index = 45
	card._build(before, news)
	target.add_child(card)
	target.rise_card = card
	target.audio.cue("surge")
	return card

static func close(target) -> void:
	if target.rise_card != null and is_instance_valid(target.rise_card):
		target.rise_card.queue_free()
	target.rise_card = null

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and _time > 0.4:
		close(ui)

func _build(before: Dictionary, news: Array) -> void:
	var session = ui.session
	_figure = TextureRect.new()
	_figure.texture = ArtLibrary.texture(ArtLibrary.ui_art("rite_meditation"))
	_figure.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_figure.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_figure.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_figure.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_figure)
	var body := VBoxContainer.new()
	body.anchor_left = 0.5
	body.anchor_right = 0.88
	body.anchor_top = 0.5
	body.anchor_bottom = 0.5
	body.grow_vertical = Control.GROW_DIRECTION_BOTH
	body.add_theme_constant_override("separation", 12)
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(body)
	body.add_child(ui.label("修 为 精 进", 18, tint))
	var title: Label = ui.label(session.realm_name(), 60, ui.GOLD)
	title.add_theme_font_override("font", UiSkin.title_font())
	body.add_child(title)
	var words := str(session.stage_stats().get("text", ""))
	if not words.is_empty():
		var text: Label = ui.paragraph(words, ui.INK)
		text.add_theme_font_size_override("font_size", 18)
		body.add_child(text)
	body.add_child(HSeparator.new())
	var after := measure(session)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 44)
	grid.add_theme_constant_override("v_separation", 8)
	body.add_child(grid)
	for row: Array in RAISED:
		var more := int(after[row[1]]) - int(before.get(row[1], 0))
		if more <= 0:
			continue
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 10)
		line.add_child(ui.label(row[0], 18, ui.MUTED))
		line.add_child(ui.label("%d → %d" % [int(before.get(row[1], 0)), int(after[row[1]])], 18, ui.INK))
		line.add_child(ui.label("+%d" % more, 18, ui.GOLD))
		grid.add_child(line)
	# What opened with it, a line each.
	for piece: Dictionary in news:
		var opened := HBoxContainer.new()
		opened.add_theme_constant_override("separation", 14)
		body.add_child(opened)
		var called: Label = ui.label(str(piece.title), 19, ui.GOLD)
		called.add_theme_font_override("font", UiSkin.title_font())
		called.custom_minimum_size.x = 96
		opened.add_child(called)
		var told: Label = ui.paragraph(str(piece.text), ui.INK)
		told.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		opened.add_child(told)
	var done: Button = ui.button("知道了", func() -> void: close(ui), "Esc 或点击空白处也可收起")
	done.custom_minimum_size.x = 160
	done.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	body.add_child(done)
	body.modulate.a = 0.0
	body.ready.connect(func() -> void: body.create_tween().tween_property(body, "modulate:a", 1.0, 0.45).set_delay(0.25))

func _process(delta: float) -> void:
	_time += delta
	var side := size.y * SIDE / 720.0
	var foot := Vector2(size.x * 0.28, size.y * 0.76 - size.y * 0.004 * sin(_time * 1.2))
	_figure.size = Vector2(side, side)
	_figure.position = foot - Vector2(side * 0.5, side)
	_figure.modulate.a = minf(1.0, _time * 3.0)
	queue_redraw()

func _draw() -> void:
	var unit := size.y / 720.0
	var shown := minf(1.0, _time * 3.0)
	# The place it came in, darkened; what was on the screen is put away for the while.
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.06, 0.07, shown))
	if _scene != null:
		var picture := Vector2(_scene.get_size())
		picture *= maxf(size.x / picture.x, size.y / picture.y)
		draw_texture_rect(_scene, Rect2((size - picture) * 0.5, picture), false, Color(0.3, 0.35, 0.37, shown))
		draw_rect(Rect2(size.x * 0.45, 0.0, size.x * 0.55, size.y), Color(0.02, 0.06, 0.07, 0.42 * shown))
		for step: int in 12:
			draw_rect(Rect2(size.x * (0.45 - 0.015 * (step + 1)), 0.0, size.x * 0.015, size.y), Color(0.02, 0.06, 0.07, 0.42 * shown * (1.0 - (step + 1) / 13.0)))
	var heart := Vector2(size.x * 0.28, size.y * 0.52)
	var burst := 1.0 - pow(1.0 - minf(1.0, _time * 0.9), 3.0)
	DantianArt.rays(self, heart, 420.0 * unit * burst, 14, _time * 0.08, 0.06, Color(tint, 0.34 * shown))
	for ring: int in 3:
		draw_arc(heart, (190.0 + ring * 30.0 + 5.0 * sin(_time * 1.5 - ring)) * unit * burst, 0.0, TAU, 96, Color(tint, (0.5 - ring * 0.14) * shown), (2.6 - ring * 0.5) * unit, true)
	# The wave that ran out as the gate gave way.
	var wave := fposmod(_time, 3.4) / 1.5
	if wave < 1.0:
		draw_arc(heart, (120.0 + 320.0 * wave) * unit, 0.0, TAU, 96, Color(tint.lightened(0.4), 0.55 * (1.0 - wave)), 4.0 * unit * (1.0 - wave) + 1.0, true)
	for index: int in 26:
		var way := fposmod(_time * (0.09 + 0.02 * (index % 4)) + index * 0.271, 1.0)
		var angle := index * 2.399 + way * 1.8
		var hue: Color = hues[index % hues.size()] if not hues.is_empty() else tint
		draw_circle(heart + Vector2(cos(angle), sin(angle) * 0.85) * (270.0 * (1.0 - way) + 26.0) * unit, (2.0 + index % 3) * unit, Color(hue, 0.8 * sin(way * PI) * shown))
	draw_set_transform(Vector2(heart.x, size.y * 0.735), 0.0, Vector2(1.0, 0.18))
	draw_circle(Vector2.ZERO, 200.0 * unit, Color(tint, 0.13 * shown))
	draw_set_transform(Vector2.ZERO)
