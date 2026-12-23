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
