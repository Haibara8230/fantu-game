extends RefCounted
## Presentation-only scroll frame. The old flat panel remains a safe missing-art fallback.
const ArtLibrary = preload("res://scripts/ui/art_library.gd")
## Titles, place names and nameplates are set in a brush-like face (霞鹜文楷, assets/fonts, OFL 1.1);
## running text keeps the plain one. A glyph it lacks, or the whole file missing, falls back to that.
const TITLE_FONT := "res://assets/fonts/LXGWWenKaiLite-Medium.ttf"
const TITLE_SIZE := 22
static var _title_font: Font

static func title_font() -> Font:
	if _title_font == null:
		var plain := SystemFont.new()
		plain.font_names = PackedStringArray(["Microsoft YaHei", "Noto Sans CJK SC", "SimHei"])
		_title_font = plain
		if ResourceLoader.exists(TITLE_FONT):
			var face := FontVariation.new()
			face.base_font = load(TITLE_FONT)
			face.fallbacks = [plain]
			_title_font = face
	return _title_font

## The windows that open over the game (设置, asking before a new journey, the credits), their tabs and
## sliders, in the scroll's dark green and gold in place of the engine's grey.
static func dress_windows(theme: Theme) -> void:
	var gold := Color("#d9b56a")
	var frame := StyleBoxFlat.new()
	frame.bg_color = Color("#123036")
	frame.border_color = Color("#b98a3e")
	frame.set_border_width_all(2)
	frame.set_corner_radius_all(8)
	frame.shadow_color = Color(0, 0, 0, 0.5)
	frame.shadow_size = 14
	# The frame goes round the title too, which stands above the window itself.
	frame.expand_margin_top = 46
	for side: int in [SIDE_LEFT, SIDE_RIGHT, SIDE_BOTTOM]:
		frame.set_expand_margin(side, 6)
	for state: String in ["embedded_border", "embedded_unfocused_border"]:
		theme.set_stylebox(state, "Window", frame)
	theme.set_constant("title_height", "Window", 42)
	theme.set_font("title_font", "Window", title_font())
	theme.set_font_size("title_font_size", "Window", TITLE_SIZE)
	theme.set_color("title_color", "Window", gold)
	theme.set_constant("close_h_offset", "Window", 32)
	theme.set_constant("close_v_offset", "Window", 32)
	var inside := StyleBoxFlat.new()
	inside.bg_color = Color("#123036")
	inside.set_content_margin_all(14)
	theme.set_stylebox("panel", "AcceptDialog", inside)
	var page := StyleBoxFlat.new()
	page.bg_color = Color("#0f272c")
	page.border_color = Color("#41615e")
	page.border_width_top = 1
	page.set_content_margin_all(14)
	theme.set_stylebox("panel", "TabContainer", page)
	for state: Array in [["tab_selected", "#0f272c", "#d9b56a"], ["tab_hovered", "#305451", "#41615e"], ["tab_unselected", "#1a383d", "#41615e"]]:
		var tab := StyleBoxFlat.new()
		tab.bg_color = Color(state[1])
		tab.border_color = Color(state[2])
		tab.border_width_top = 2
		tab.corner_radius_top_left = 5
		tab.corner_radius_top_right = 5
		tab.content_margin_left = 20
		tab.content_margin_right = 20
		tab.content_margin_top = 8
		tab.content_margin_bottom = 8
		theme.set_stylebox(state[0], "TabContainer", tab)
	theme.set_color("font_selected_color", "TabContainer", gold)
	# The bar at a page's side stands a little off from what it scrolls: drawn narrower than its room.
	var groove := StyleBoxFlat.new()
	groove.bg_color = Color("#0c2226")
	groove.set_corner_radius_all(4)
	groove.content_margin_left = 11
	groove.content_margin_right = 4
	groove.expand_margin_left = -7
	theme.set_stylebox("scroll", "VScrollBar", groove)
	theme.set_stylebox("scroll_focus", "VScrollBar", groove)
	for state: Array in [["grabber", "#4d6f6b"], ["grabber_highlight", "#7d9a86"], ["grabber_pressed", "#b98a3e"]]:
		var grabber := groove.duplicate() as StyleBoxFlat
		grabber.bg_color = Color(state[1])
		theme.set_stylebox(state[0], "VScrollBar", grabber)
	var track := StyleBoxFlat.new()
	track.bg_color = Color("#294a4c")
	track.set_corner_radius_all(4)
	track.content_margin_top = 4
	track.content_margin_bottom = 4
	theme.set_stylebox("slider", "HSlider", track)
	var filled := track.duplicate() as StyleBoxFlat
	filled.bg_color = Color("#b98a3e")
	theme.set_stylebox("grabber_area", "HSlider", filled)
	theme.set_stylebox("grabber_area_highlight", "HSlider", filled)

const PAPER_INK := Color("#33302a")
const PAPER_TITLE := Color("#6b3a1e")

## A slip of paper on the scroll; the one that is chosen has a gold edge.
static func paper(chosen: bool = false, padding: float = 12.0) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = Color("#efe2c0") if chosen else Color("#ddd0b1")
	box.border_color = Color("#d9a441") if chosen else Color("#a8966d")
	box.set_border_width_all(1)
	box.border_width_left = 5 if chosen else 1
	box.set_corner_radius_all(3)
	box.set_content_margin_all(padding)
	box.shadow_color = Color(0, 0, 0, 0.28)
	box.shadow_size = 3
	box.shadow_offset = Vector2(0, 2)
	return box

static func scroll_style(padding: float = 18.0, opacity: float = 1.0) -> StyleBox:
	var texture := ArtLibrary.texture("res://assets/art/ui/scroll_panel.png")
	var box: StyleBox
	if texture == null:
		var flat := StyleBoxFlat.new()
		flat.bg_color = Color(0.06, 0.12, 0.14, opacity)
		flat.border_color = Color("#41615e")
		flat.set_border_width_all(1)
		flat.set_corner_radius_all(5)
		box = flat
	else:
		var painted := StyleBoxTexture.new()
		painted.texture = texture
		painted.modulate_color = Color(1, 1, 1, opacity)
		# A 9-slice: the rollers, their caps and the gold rails keep their drawn size on any panel, and
		# only the paper between them stretches.
		for side: int in FRAME:
			painted.set_texture_margin(side, FRAME[side])
		box = painted
	# Text keeps clear of the rollers at the sides and of the rails above and below.
	for side: int in [SIDE_LEFT, SIDE_RIGHT]:
		box.set_content_margin(side, padding + (0.0 if texture == null else FRAME[side]))
	for side: int in [SIDE_TOP, SIDE_BOTTOM]:
		box.set_content_margin(side, padding * (1.0 if texture == null else 0.5) + (0.0 if texture == null else FRAME[side]))
	return box

## The scroll frame's edges in assets/art/ui/scroll_panel.png pixels (894x427): the rollers and the rails.
const FRAME := {SIDE_LEFT: 52.0, SIDE_TOP: 37.0, SIDE_RIGHT: 52.0, SIDE_BOTTOM: 44.0}
