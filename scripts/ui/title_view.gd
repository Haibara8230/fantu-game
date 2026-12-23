extends RefCounted
## The first thing seen: the mountains, moving (scenery.gd), the name written down the sky, and what can be
## done on paper slips under it. 新的旅程 opens the choosing (welcome_screen.gd) over the same mountains.
const ArtLibrary = preload("res://scripts/ui/art_library.gd")
const UiSkin = preload("res://scripts/ui/ui_skin.gd")
const PlaceView = preload("res://scripts/ui/place_view.gd")
const Scenery = preload("res://scripts/ui/scenery.gd")
const Calendar = preload("res://scripts/core/calendar.gd")
const INK := Color("#22303a")
const SLIP := Vector2(76, 196)

## The picture behind it all, in the third month, when petals fall.
static func backdrop(ui, layer: Control) -> TextureRect:
	var picture := TextureRect.new()
	picture.texture = ArtLibrary.texture(ArtLibrary.fullscreen_location_path("sect"))
	picture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(picture)
	var moving := Scenery.new()
	moving.backdrop = picture
	moving.enabled = ui.scenery_enabled
	layer.add_child(moving)
	moving.follow(ArtLibrary.scenery(), Calendar.to_day(1, 3, 3))
	return picture

static func build(ui, layer: Control) -> Control:
	var front := Control.new()
	front.name = "TitleFront"
	front.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	front.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(front)
	# 凡途, written from the top down, a seal by its foot.
	for index: int in 2:
		var letter := Label.new()
		letter.text = ["凡", "途"][index]
		letter.add_theme_font_override("font", UiSkin.title_font())
		letter.add_theme_font_size_override("font_size", 168)
		letter.add_theme_color_override("font_color", INK)
		letter.add_theme_color_override("font_outline_color", Color(1, 1, 1, 0.75))
		letter.add_theme_constant_override("outline_size", 14)
		_pin(letter, 0.815, 0.045 + index * 0.225, Vector2(220, 190))
		letter.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		letter.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		front.add_child(letter)
	var motto := Label.new()
	motto.text = "\n".join("一介凡身问道长生".split(""))
	motto.add_theme_font_override("font", UiSkin.title_font())
	motto.add_theme_font_size_override("font_size", 21)
	motto.add_theme_constant_override("line_spacing", 2)
	motto.add_theme_color_override("font_color", INK)
	motto.add_theme_color_override("font_outline_color", Color(1, 1, 1, 0.7))
	motto.add_theme_constant_override("outline_size", 7)
	_pin(motto, 0.722, 0.055, Vector2(40, 240))
	motto.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	front.add_child(motto)
	# What can be done.
	var saved: Dictionary = brief(ui)
	var slips: Array = [["继续旅程", ui.continue_saved, not saved.is_empty()], ["新的旅程", func() -> void: ui.WelcomeScreen.choose(ui), true], ["设置", ui._open_settings, true]]
	if ui.started:
		slips.push_front(["返回旅程", ui.close_welcome, true])
	else:
		slips.append(["离开", func() -> void: ui.get_tree().quit(), true])
	var row := HBoxContainer.new()
	row.name = "TitleSlips"
	row.add_theme_constant_override("separation", 26)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	_pin(row, 0.78, 0.565, Vector2(480, SLIP.y))
	front.add_child(row)
	for slip: Array in slips:
		row.add_child(_slip(ui, str(slip[0]), slip[1], bool(slip[2])))
	var note := Label.new()
	note.text = "%s · %s　%s" % [saved.name, saved.realm, saved.date] if not saved.is_empty() else "还没有走过的路。"
	note.add_theme_font_override("font", UiSkin.title_font())
	note.add_theme_font_size_override("font_size", 21)
	note.add_theme_color_override("font_color", INK)
	note.add_theme_color_override("font_outline_color", Color(1, 1, 1, 0.8))
	note.add_theme_constant_override("outline_size", 8)
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_pin(note, 0.78, 0.865, Vector2(520, 34))
	front.add_child(note)
	return front

## Puts a control with its top middle at a share of the screen.
static func _pin(node: Control, x: float, y: float, extent: Vector2) -> void:
	node.anchor_left = x
	node.anchor_right = x
	node.anchor_top = y
	node.anchor_bottom = y
	node.offset_left = -extent.x * 0.5
	node.offset_right = extent.x * 0.5
	node.offset_bottom = extent.y

static func _slip(ui, words: String, pressed: Callable, open: bool) -> Button:
	var slip := Button.new()
	slip.text = "\n".join(words.split(""))
	slip.name = "Slip_" + words
	slip.tooltip_text = words
	slip.disabled = not open
	slip.custom_minimum_size = SLIP
	slip.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for state: String in ["normal", "hover", "pressed", "focus", "disabled"]:
		slip.add_theme_stylebox_override(state, PlaceView._paper_tag(ui, state in ["hover", "focus"]))
	slip.add_theme_font_override("font", UiSkin.title_font())
	slip.add_theme_font_size_override("font_size", 30)
	for part: String in ["font_color", "font_pressed_color", "font_focus_color"]:
		slip.add_theme_color_override(part, Color("#2c261c"))
	slip.add_theme_color_override("font_hover_color", Color("#8a2c1c"))
	slip.add_theme_color_override("font_disabled_color", Color("#2c261c", 0.35))
	slip.pressed.connect(func() -> void: ui.audio.cue("click"))
	slip.pressed.connect(pressed)
	# It swings a little on its cord when touched.
	slip.mouse_entered.connect(func() -> void:
		if slip.disabled:
			return
		slip.pivot_offset = Vector2(slip.size.x * 0.5, 0.0)
		var swing := slip.create_tween()
		for angle: float in [0.05, -0.035, 0.018, 0.0]:
			swing.tween_property(slip, "rotation", angle, 0.13).set_trans(Tween.TRANS_SINE))
	return slip

## Whose journey 继续旅程 would take up, or {}.
static func brief(ui) -> Dictionary:
	var stores: Array = [ui.auto_store, ui.manual_store]
	if ui.manual_store.saved_at() > ui.auto_store.saved_at():
		stores.reverse()
	for store: Variant in stores:
		var found: Dictionary = store.brief()
		if not found.is_empty():
			return {"name": found.name, "realm": ui.session.content.realm_title(int(found.realm), int(found.stage)), "date": Calendar.date_text(int(found.day))}
	return {}
