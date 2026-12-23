extends Control
## 出关 as a painted scroll: the days behind the door from left to right as they went by —
## hills through the seasons they saw, a mark where something happened, and under them who came to the
## door, what was missed, how far the cultivation went and how much older one is. It unrolls, and closes on
## 收起画卷, Esc or a click outside. Presentation only: it tells session.last_retreat (seclusion.gd).
const ArtLibrary = preload("res://scripts/ui/art_library.gd")
const Calendar = preload("res://scripts/core/calendar.gd")
const PeopleView = preload("res://scripts/ui/people_view.gd")
const UiSkin = preload("res://scripts/ui/ui_skin.gd")
const PAPER := Color("#efe3c6")
const PAPER_DARK := Color("#d8c79f")
const INK := Color("#2d2a22")
const FAINT := Color("#756a52")
const SEAL := Color("#9b3b2c")
const CARDS := 6
## Sky, far hill, near hill and leaf of each season, spring first.
const SEASONS := [
	[Color("#dfe6cf"), Color("#a9bf9d"), Color("#6f9273"), Color("#e2a3a0")],
	[Color("#cfe2d2"), Color("#86b09a"), Color("#4d7f69"), Color("#3f7f5a")],
	[Color("#eed9b2"), Color("#c89f6b"), Color("#8e6646"), Color("#b8492f")],
	[Color("#e4e8e6"), Color("#b9c4c4"), Color("#8c9b9e"), Color("#f7f8f4")]]
const TONES := {"missed": SEAL, "caller": Color("#3f6d58"), "gain": Color("#a9782c"), "aged": Color("#5b5344"), "news": Color("#5a6f7f")}

var ui
var record: Dictionary = {}
var numbers: Dictionary = {}
var open := 0.0
var cards: Array = []
var body: Control
var button: Button
var figure: Texture2D
var closing := false

## Opens the scroll over the interface; `summary` {"xp": [from, to], "mind": [from, to]}.
static func show_for(target, told: Dictionary, summary: Dictionary) -> Control:
	var scroll := new()
	scroll.name = "YearsScroll"
	scroll.ui = target
	scroll.record = told
	scroll.numbers = summary
	target.add_child(scroll)
	return scroll

## Days in years and months: "1 年 7 个月"; under a month, in days.
static func span_text(days: int) -> String:
	var years := days / Calendar.DAYS_PER_YEAR
	var months := days % Calendar.DAYS_PER_YEAR / Calendar.DAYS_PER_MONTH
	if years == 0 and months == 0:
		return "%d 日" % days
	return " ".join(["%d 年" % years if years > 0 else "", "%d 个月" % months if months > 0 else ""].filter(func(part: String) -> bool: return not part.is_empty()))

## The entries shown, at most CARDS: what was missed and who came before the news of the world, in the
## order of their days.
static func chosen(entries: Array) -> Array:
	var order := ["missed", "caller", "aged", "gain", "news"]
	var picked := entries.duplicate()
	picked.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var first := order.find(str(a.kind))
		var second := order.find(str(b.kind))
		return first < second or (first == second and int(a.day) < int(b.day)))
	picked = picked.slice(0, CARDS)
	picked.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.day) < int(b.day))
	return picked

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	z_index = 40
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	figure = ArtLibrary.texture(ArtLibrary.ui_art("rite_meditation"))
	cards = chosen(record.entries)
	body = Control.new()
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(body)
	resized.connect(_lay)
	_lay()
	if DisplayServer.get_name() == "headless":
		open = 1.0
		return
	body.modulate.a = 0.0
	var tween := create_tween()
	tween.tween_method(func(value: float) -> void:
		open = value
		queue_redraw(), 0.0, 1.0, 1.1).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(body, "modulate:a", 1.0, 0.45).set_delay(0.75)

func _frame() -> Rect2:
	var width := size.x * 0.88
	var height := size.y * 0.8
	return Rect2((size.x - width) / 2.0, (size.y - height) / 2.0 - 8.0, width, height)

func _picture() -> Rect2:
	var frame := _frame()
	return Rect2(frame.position + Vector2(34, 70), Vector2(frame.size.x - 68, frame.size.y * 0.31))

func _across(day: float) -> float:
	var picture := _picture()
	var span := maxf(1.0, float(int(record.to) - int(record.from)))
	return picture.position.x + 30.0 + (day - float(record.from)) / span * (picture.size.x - 60.0)

func _paper_label(text: String, font_size: int, color: Color) -> Label:
	var label: Label = ui.label(text, font_size, color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label

func _lay() -> void:
	for child: Node in body.get_children():
		body.remove_child(child)
		child.queue_free()
	var frame := _frame()
	var picture := _picture()
	var span := int(record.to) - int(record.from)
	var studied := str(record.get("studied", ""))
	var title := _paper_label(("闭关 %s" if studied.is_empty() else "闭门参悟 %s") % span_text(span), 30, INK)
	title.position = frame.position + Vector2(38, 18)
	body.add_child(title)
	var when := _paper_label("%s — %s  ·  %s" % [Calendar.date_text(int(record.from)), Calendar.date_text(int(record.to)), str(ui.session.content.seclusion_data.doors[str(record.door)].name) if studied.is_empty() else studied], 16, FAINT)
	when.position = frame.position + Vector2(38 + title.get_minimum_size().x + 22, 30)
	body.add_child(when)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	row.position = Vector2(picture.position.x, picture.end.y + 34)
	row.size = Vector2(picture.size.x, frame.end.y - picture.end.y - 108)
	body.add_child(row)
	if cards.is_empty():
		var quiet := _paper_label(str(ui.session.content.seclusion_data.quiet), 20, FAINT)
		quiet.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		quiet.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		quiet.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(quiet)
	for entry: Dictionary in cards:
		row.add_child(_card(entry))
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 34)
	foot.alignment = BoxContainer.ALIGNMENT_CENTER
	foot.position = Vector2(picture.position.x, frame.end.y - 68)
	foot.size = Vector2(picture.size.x, 46)
	body.add_child(foot)
	var ages: Array = record.ages
	if studied.is_empty() or int(numbers.xp[1]) != int(numbers.xp[0]):
		foot.add_child(_paper_label("修为  %d → %d" % numbers.xp, 20, INK))
	foot.add_child(_paper_label("心境  %d → %d" % numbers.mind if int(numbers.mind[1]) != int(numbers.mind[0]) else "心境  %d" % int(numbers.mind[1]), 20, INK))
	foot.add_child(_paper_label("%d 岁 → %d 岁" % ages if int(ages[1]) > int(ages[0]) else "%d 岁" % int(ages[1]), 20, SEAL if int(ages[1]) > int(ages[0]) else INK))
	button = ui.button("收起画卷", close, "Esc")
	button.custom_minimum_size = Vector2(150, 42)
	foot.add_child(button)
	queue_redraw()

## One thing told: its date, the face of whoever it is about, and the words.
func _card(entry: Dictionary) -> Control:
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.size_flags_stretch_ratio = 1.0
	column.custom_minimum_size.x = 150
	column.add_theme_constant_override("separation", 6)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tone: Color = TONES.get(str(entry.kind), INK)
	column.add_child(_paper_label(Calendar.short_text(int(entry.day)), 15, tone))
	if str(entry.kind) == "caller":
		var face: Control = PeopleView.portrait(ui, str(entry.person), ui.session.person(str(entry.person)), Vector2(54, 64))
		face.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		column.add_child(face)
	var words := _paper_label(str(entry.text), 16, INK)
	words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.size_flags_vertical = Control.SIZE_EXPAND_FILL
	words.clip_text = true
	column.add_child(words)
	return column

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.04, 0.05, 0.78 * minf(1.0, open * 2.0)))
	var full := _frame()
	var width := full.size.x * open
	var frame := Rect2(full.position.x + (full.size.x - width) / 2.0, full.position.y, width, full.size.y)
	# Brocade, then paper.
	draw_rect(frame.grow_individual(0, 14, 0, 14), Color("#1f4a4a"))
	draw_rect(frame.grow_individual(0, 5, 0, 5), Color("#b78c47"))
	draw_rect(frame, PAPER)
	if open > 0.6:
		_paint(clampf((open - 0.6) / 0.4, 0.0, 1.0))
	for side: float in [frame.position.x, frame.end.x]:
		var roller := Rect2(side - 15, frame.position.y - 34, 30, frame.size.y + 68)
		draw_rect(roller, Color("#2d2a22"))
		draw_rect(roller.grow_individual(-3, -14, -3, -14), Color("#7c5230"))
		draw_rect(Rect2(roller.position.x + 8, roller.position.y + 14, 5, roller.size.y - 28), Color("#a87443"))
		for end: float in [roller.position.y, roller.end.y - 14]:
			draw_rect(Rect2(roller.position.x - 4, end, 38, 14), Color("#c9a25a"))

## A colour of the season (`part` of SEASONS), passing into the next one's over its last weeks.
func _hue(day: float, part: int) -> Color:
	var place := fposmod(day, Calendar.DAYS_PER_YEAR) / (Calendar.DAYS_PER_YEAR / 4.0)
	var season := int(place)
	return Color(SEASONS[season][part]).lerp(Color(SEASONS[(season + 1) % 4][part]), smoothstep(0.55, 1.0, place - season))

func _season(day: int) -> int:
	return (Calendar.month(day) - 1) / 3

## The hills of the days gone by, season after season, and the marks of what happened.
func _paint(shown: float) -> void:
	var picture := _picture()
	var from := int(record.from)
	var to := maxi(from + 1, int(record.to))
	var ink := Color(1, 1, 1, shown)
	var step := maxf(1.0, picture.size.x / 220.0)
	var ground := picture.end.y
	var x := picture.position.x
	var ridge := PackedVector2Array()
	var near := PackedVector2Array()
	while x < picture.end.x:
		var along := clampf((x - _across(from)) / maxf(1.0, _across(to) - _across(from)), 0.0, 1.0)
		var day := from + along * (to - from)
		var wide := minf(step + 0.6, picture.end.x - x)
		var far_top := ground - picture.size.y * (0.5 + 0.2 * sin(x * 0.0061 + 1.3) + 0.12 * sin(x * 0.0173 + from))
		var near_top := ground - picture.size.y * (0.24 + 0.1 * sin(x * 0.0092 + 4.0) + 0.05 * sin(x * 0.031))
		draw_rect(Rect2(x, picture.position.y, wide, picture.size.y), _hue(day, 0) * ink)
		draw_rect(Rect2(x, far_top, wide, ground - far_top), _hue(day, 1) * ink)
		draw_rect(Rect2(x, near_top, wide, ground - near_top), _hue(day, 2) * ink)
		ridge.append(Vector2(x, far_top))
		near.append(Vector2(x, near_top))
		x += step
	draw_polyline(ridge, Color(INK, 0.45 * shown), 2.0, true)
	draw_polyline(near, Color(INK, 0.8 * shown), 2.5, true)
	# A tree now and then, dressed for its season.
	var rng := RandomNumberGenerator.new()
	rng.seed = from
	for index: int in 9:
		var spot := near[clampi(int((index + rng.randf_range(0.2, 0.8)) / 9.0 * near.size()), 0, near.size() - 1)]
		var along := clampf((spot.x - _across(from)) / maxf(1.0, _across(to) - _across(from)), 0.0, 1.0)
		_tree(spot + Vector2(0, 6), rng.randf_range(38, 62), _season(from + int(along * (to - from))), rng, shown)
	draw_rect(picture, Color(INK, 0.9 * shown), false, 2.0)
	# Each new year's first day.
	var font := UiSkin.title_font()
	for year: int in range(from / Calendar.DAYS_PER_YEAR + 1, to / Calendar.DAYS_PER_YEAR + 1):
		var line := _across(year * Calendar.DAYS_PER_YEAR)
		draw_dashed_line(Vector2(line, picture.position.y + 4), Vector2(line, ground), Color(INK, 0.5 * shown), 1.5, 6.0)
		if to - from <= 12 * Calendar.DAYS_PER_YEAR:
			draw_string(font, Vector2(line + 6, picture.position.y + 22), "历元 %d 年" % (year + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(INK, 0.8 * shown))
	# The one behind the door, where the days end.
	if figure != null:
		var tall := picture.size.y * 0.62
		var wide := tall * figure.get_width() / float(figure.get_height())
		var seat := Vector2(picture.end.x - wide * 0.62, ground - tall * 0.46)
		draw_circle(seat, tall * 0.44, Color("#f6ecd0", 0.85 * shown))
		draw_arc(seat, tall * 0.44, 0, TAU, 60, Color(INK, 0.8 * shown), 2.0, true)
		draw_texture_rect(figure, Rect2(seat - Vector2(wide, tall) * 0.46, Vector2(wide, tall) * 0.92), false, Color(1, 1, 1, shown))
	# Marks, each tied to its card below.
	var slot := picture.size.x / maxf(1.0, cards.size())
	for index: int in cards.size():
		var tone: Color = TONES.get(str(cards[index].kind), INK)
		var mark := Vector2(clampf(_across(int(cards[index].day)), picture.position.x + 10, picture.end.x - 10), ground)
		var card := Vector2(picture.position.x + slot * index + 8, ground + 28)
		draw_line(mark, mark + Vector2(0, 11), Color(tone, shown), 2.0, true)
		draw_line(mark + Vector2(0, 11), Vector2(card.x, ground + 18), Color(tone, 0.7 * shown), 1.5, true)
		draw_line(Vector2(card.x, ground + 18), card, Color(tone, 0.7 * shown), 1.5, true)
		draw_circle(mark, 7.0, Color(PAPER, shown))
		draw_circle(mark, 5.0, Color(tone, shown))

func _tree(foot: Vector2, tall: float, season: int, rng: RandomNumberGenerator, shown: float) -> void:
	var crown := foot - Vector2(0, tall)
	draw_line(foot, crown + Vector2(0, tall * 0.25), Color(INK, shown), 3.5, true)
	draw_line(foot - Vector2(0, tall * 0.45), crown + Vector2(tall * 0.28, tall * 0.2), Color(INK, shown), 2.0, true)
	draw_line(foot - Vector2(0, tall * 0.35), crown + Vector2(-tall * 0.28, tall * 0.28), Color(INK, shown), 2.0, true)
	var leaf := Color(Color(SEASONS[season][3]), shown)
	var puffs: Array = []
	for index: int in 5:
		puffs.append([crown + Vector2(rng.randf_range(-0.34, 0.34) * tall, rng.randf_range(-0.02, 0.32) * tall), tall * rng.randf_range(0.12, 0.2) * (0.6 if season == 3 else 1.0)])
	for puff: Array in puffs:
		draw_circle(puff[0], float(puff[1]) + 1.8, Color(INK, shown))
	for puff: Array in puffs:
		draw_circle(puff[0], puff[1], leaf)

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and not _frame().grow(40).has_point(event.position):
		accept_event()
		close()

func close() -> void:
	if closing:
		return
	closing = true
	ui.years_scroll = null
	queue_free()
