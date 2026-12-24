extends Control
## Short staged moments over the whole screen, in the flat hand-drawn style of the duels: a retreat (the
## figure in meditation, qi gathering, the days and the xp going by), a breakthrough (qi gathering
## harder and faster, then a golden burst with the realm's name or a red crack of backlash), a brew
## (the furnace's fire, then the glow of what came out) and a forging (the hammer, then the piece). Presentation only: the rules have already run.
## Each play_* returns when the moment is over; a click hurries it. Headless runs (the tests) skip it.
signal done
## The hammer has come down (a forging).
signal struck
const ArtLibrary = preload("res://scripts/ui/art_library.gd")
const Calendar = preload("res://scripts/core/calendar.gd")
const DantianArt = preload("res://scripts/presentation/dantian_art.gd")
const HearthArt = preload("res://scripts/presentation/hearth_art.gd")
const UiSkin = preload("res://scripts/ui/ui_skin.gd")
const INK := Color("#e3e8dc")
const GOLD := Color("#d5b777")
const JADE := Color("#8fd0c4")
const CRIMSON := Color("#c9574e")
const MOTES := 46

## How high the terrace of a breakthrough stands, how high it lifts the one on it and how wide it is, as
## parts of the figure's side; the page after it (ceremony_scene.gd) keeps to them.
const TERRACE := 0.2
const LIFT := 0.15
const WIDE := 0.92

var kind := ""
var outcome := ""
var elapsed := 0.0
var length := 1.0
var hurry := false
var figure: Dictionary = {}
var furnace_texture: Texture2D
var anvil_texture: Texture2D
## What was made, its picture, and how many of it.
var thing: Texture2D
var amount := 1
var _blow := -1
var title := ""
var subtitle := ""
var days := [0, 0]
var xp := [0, 0, 1]
var tint := JADE
## The place's picture, dimmed behind a retreat or a study (set before the rite is added); and the colours
## of the spirit roots, which the gathering qi takes on.
var scene: Texture2D
var colors: Array[Color] = []
## How full the 丹田 was when the breakthrough was settled, 0..1.
var vessel := 0.55
var _motes: Array[Dictionary] = []
var _rng := RandomNumberGenerator.new()

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	z_index = 50
	var meditation := ArtLibrary.texture(ArtLibrary.ui_art("rite_meditation"))
	figure = {"texture": meditation, "region": Rect2(Vector2.ZERO, meditation.get_size())} if meditation != null else ArtLibrary.actor_frame("hero", "cast")
	furnace_texture = ArtLibrary.texture(ArtLibrary.ui_art("rite_furnace"))
	anvil_texture = ArtLibrary.texture(ArtLibrary.ui_art("anvil"))
	_rng.seed = 7
	for index: int in MOTES:
		_motes.append({"angle": _rng.randf() * TAU, "radius": _rng.randf_range(0.55, 1.25), "speed": _rng.randf_range(0.5, 1.2), "size": _rng.randf_range(2.0, 5.0), "hue": index})

static func skipped() -> bool:
	return DisplayServer.get_name() == "headless"

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		hurry = true
		accept_event()

## A key hurries it as a click does; the one that began it is past by the time it is under way.
func _input(event: InputEvent) -> void:
	if elapsed > 0.0 and event is InputEventKey and event.pressed and not event.echo:
		hurry = true

## A retreat: the figure meditates while the date and the xp run from their old to their new values.
func play_retreat(from_day: int, to_day: int, from_xp: int, to_xp: int, xp_goal: int) -> void:
	kind = "retreat"
	title = "闭 关 中"
	days = [from_day, to_day]
	xp = [from_xp, to_xp, maxi(1, xp_goal)]
	tint = JADE
	await _run(clampf((to_day - from_day) * 0.012, 2.6, 4.8))

## 领悟: the figure sits with a jade slip glowing over it, the words of `studied` rising from it into the
## dantian while the days go by.
func play_insight(from_day: int, to_day: int, studied: String) -> void:
	kind = "insight"
	title = "领 悟"
	subtitle = studied
	days = [from_day, to_day]
	tint = Color("#a8e6cf")
	await _run(clampf((to_day - from_day) * 0.03, 2.2, 3.8))

## A breakthrough: "success" with the realm reached and its grade, "failure", or "demon" (心魔 rises and
## the moment stops there for the choice).
## Its `tint` is set before it (the colour of the grade laid).
func play_breakthrough(result: String, realm_title: String = "", grade: String = "") -> void:
	kind = "breakthrough"
	outcome = result
	title = realm_title
	subtitle = grade
	await _run({"success": 4.6, "failure": 3.4}.get(result, 2.2))

## A brew: "fine", "done", "fail" or "burst".
func play_brew(result: String, pill_name: String, count: int = 1) -> void:
	kind = "brew"
	amount = count
	outcome = result
	title = pill_name
	tint = {"fine": GOLD, "done": JADE, "fail": Color("#8b8f88"), "burst": CRIMSON}.get(result, JADE)
	await _run(3.0)

## A forging: the piece `made`, its picture and the colour of its grade.
func play_forge(made: String, picture: Texture2D, color: Color) -> void:
	kind = "forge"
	title = made
	thing = picture
	tint = color
	await _run(3.4)

## Days going by where the player waits, rests or gathers: the light of the place turns, sun and moon cross it.
func play_passing(from_day: int, to_day: int) -> void:
	kind = "passing"
	days = [from_day, to_day]
	await _run(clampf(0.9 + (to_day - from_day) * 0.015, 1.0, 1.8))

func _run(seconds: float) -> void:
	length = seconds
	elapsed = 0.0
	if skipped():
		return
	while elapsed < length:
		await get_tree().process_frame
		elapsed += get_process_delta_time() * (4.0 if hurry else 1.0)
		queue_redraw()
	done.emit()

## Progress through the moment in [0, 1].
func _t() -> float:
	return clampf(elapsed / maxf(0.01, length), 0.0, 1.0)

func _draw() -> void:
	var t := _t()
	if kind == "breakthrough":
		# In the room throughout: the stage before it and the page after it are there too.
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.05, 0.06))
		_draw_scene(1.0, 0.5)
		_draw_breakthrough(t)
		return
	if kind == "passing":
		_draw_passing(t)
		return
	if kind in ["brew", "forge"]:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.05, 0.06))
		_draw_scene(1.0, 0.5)
		if kind == "brew":
			_draw_brew(t)
		else:
			_draw_forge(t)
		return
	var fade := minf(1.0, t * 6.0) * minf(1.0, (1.0 - t) * 8.0 + 0.2)
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.05, 0.06, 0.9 * fade))
	var heart := Vector2(size.x * 0.5, size.y * 0.52)
	match kind:
		"retreat":
			_draw_scene(fade)
			_draw_aura(heart, fade)
			_draw_streams(heart, fade)
			_draw_figure(heart, 0.62, fade, Vector2(0.0, sin(elapsed * 1.6) * size.y * 0.003))
			_draw_gathering(heart, t, fade, 1.0)
			_draw_retreat_text(t, fade)
		"insight":
			_draw_scene(fade)
			_draw_aura(heart, fade)
			_draw_figure(heart, 0.62, fade, Vector2(0.0, sin(elapsed * 1.6) * size.y * 0.003))
			_draw_slip(heart, t, fade)
			_draw_insight_text(t, fade)

## The hero's figure, centred on the dantian.
func _draw_figure(heart: Vector2, height_ratio: float, alpha: float, shake: Vector2 = Vector2.ZERO) -> void:
	if figure.is_empty():
		return
	var region: Rect2 = figure.region
	var height := size.y * height_ratio
	var width := height * region.size.x / region.size.y
	var rect := Rect2(heart + shake - Vector2(width * 0.5, height * 0.62), Vector2(width, height))
	draw_texture_rect_region(figure.texture, rect, region, Color(1, 1, 1, alpha))

## Motes of qi spiralling in toward the dantian, faster with `pace`, with a soft ring breathing there.
func _draw_gathering(heart: Vector2, t: float, alpha: float, pace: float) -> void:
	var reach := size.y * 0.48
	for mote: Dictionary in _motes:
		var phase := fposmod(float(mote.radius) - elapsed * 0.35 * float(mote.speed) * pace, 1.25)
		var angle := float(mote.angle) + elapsed * 0.9 * float(mote.speed) * pace
		var point := heart + Vector2(cos(angle), sin(angle) * 0.7) * reach * phase
		draw_circle(point, float(mote.size), Color(_mote_color(mote), alpha * clampf(phase * 1.4, 0.0, 0.85)))
	var breath := 0.5 + 0.5 * sin(elapsed * 3.0 * pace)
	draw_arc(heart, size.y * (0.05 + 0.02 * breath), 0.0, TAU, 48, Color(tint, alpha * 0.6), 3.0)
	draw_circle(heart, size.y * 0.018, Color(tint, alpha * (0.4 + 0.4 * breath)))

## A mote's colour: one of the spirit roots', or the moment's tint when there are none.
func _mote_color(mote: Dictionary) -> Color:
	return colors[int(mote.get("hue", 0)) % colors.size()] if not colors.is_empty() else tint

## The place's own picture behind the figure, dimmed, so the retreat is seen in the chamber.
func _draw_scene(alpha: float, dim: float = 0.62) -> void:
	if scene == null:
		return
	var picture := Vector2(scene.get_size())
	var zoom := maxf(size.x / picture.x, size.y / picture.y)
	var shown := picture * zoom
	draw_texture_rect(scene, Rect2((size - shown) * 0.5, shown), false, Color(1, 1, 1, alpha * (1.0 if kind in ["breakthrough", "brew", "forge"] else 0.85)))
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.05, 0.06, dim * alpha))

## A soft halo breathing behind the seated figure.
func _draw_aura(heart: Vector2, alpha: float) -> void:
	var breath := 0.5 + 0.5 * sin(elapsed * 1.6)
	for ring: int in 5:
		var radius := size.y * (0.12 + ring * 0.045 + breath * 0.012)
		draw_circle(heart - Vector2(0.0, size.y * 0.04), radius, Color(tint, alpha * 0.05 * (5 - ring) / 5.0))
	for ring: int in 2:
		var grow := fposmod(elapsed * 0.25 + ring * 0.5, 1.0)
		draw_arc(heart - Vector2(0.0, size.y * 0.04), size.y * (0.16 + grow * 0.22), 0.0, TAU, 72, Color(tint, alpha * 0.3 * (1.0 - grow)), 2.0)

## Ribbons of qi in the roots' colours drawn from the edges of the screen into the dantian.
func _draw_streams(heart: Vector2, alpha: float) -> void:
	var count := 5
	for stream: int in count:
		var color: Color = colors[stream % colors.size()] if not colors.is_empty() else tint
		var start := stream * TAU / count + elapsed * 0.12
		var points := PackedVector2Array()
		for step: int in 24:
			var along := step / 23.0
			var angle := start + along * 2.4
			var reach := size.y * 0.62 * (1.0 - along) + size.y * 0.02
			points.append(heart + Vector2(cos(angle), sin(angle) * 0.62) * reach)
		var flow := fposmod(elapsed * 0.45 + stream * 0.2, 1.0)
		for step: int in points.size() - 1:
			var along := step / float(points.size() - 1)
			var lit := clampf(1.0 - absf(along - flow) * 4.0, 0.0, 1.0)
			draw_line(points[step], points[step + 1], Color(color, alpha * (0.2 + 0.6 * lit) * minf(1.0, along * 1.6)), 2.5 + 3.5 * lit)

func _draw_retreat_text(t: float, alpha: float) -> void:
	var font := get_theme_default_font()
	var day := int(lerpf(float(days[0]), float(days[1]), t))
	var gained := int(lerpf(float(xp[0]), float(xp[1]), t))
	_centered(font, title, Vector2(size.x * 0.5, size.y * 0.12), 46, Color(GOLD, alpha))
	_centered(font, "已闭关 %s" % Calendar.duration_text(maxi(0, day - int(days[0]))) if day > int(days[0]) else "入定", Vector2(size.x * 0.5, size.y * 0.17), 22, Color(INK, alpha * 0.85))
	_centered(font, Calendar.date_text(day), Vector2(size.x * 0.5, size.y * 0.82), 24, Color(INK, alpha))
	var bar := Rect2(size.x * 0.32, size.y * 0.86, size.x * 0.36, 8.0)
	draw_rect(bar, Color(0.11, 0.21, 0.22, alpha))
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * clampf(float(gained) / float(xp[2]), 0.0, 1.0), bar.size.y)), Color(GOLD, alpha))
	_centered(font, "修为  %d    +%d" % [gained, gained - int(xp[0])], Vector2(size.x * 0.5, size.y * 0.92), 20, Color(INK, alpha))

## A jade slip hanging over the figure, its words drifting down into the dantian.
func _draw_slip(heart: Vector2, t: float, alpha: float) -> void:
	var font := get_theme_default_font()
	# The slip floats over the folded hands; its words rise from it to the brow.
	var middle := heart + Vector2(0.0, size.y * (0.005 + 0.008 * sin(elapsed * 2.0)))
	var slip := Rect2(middle - Vector2(size.y * 0.075, size.y * 0.022), Vector2(size.y * 0.15, size.y * 0.044))
	draw_circle(slip.get_center(), size.y * 0.09, Color(tint, alpha * (0.2 + 0.1 * sin(elapsed * 3.0))))
	draw_rect(slip, Color("#5f9c86", alpha))
	draw_rect(slip.grow(-size.y * 0.005), Color("#9fd8bd", alpha))
	draw_rect(slip, Color("#1c2b29", alpha), false, 3.0)
	for line: int in 4:
		var x := slip.position.x + slip.size.x * (0.2 + line * 0.2)
		draw_line(Vector2(x, slip.position.y + slip.size.y * 0.2), Vector2(x, slip.end.y - slip.size.y * 0.2), Color("#2f5c4f", alpha * 0.8), 2.0)
	var crown := heart - Vector2(0.0, size.y * 0.42)
	var glyphs: PackedStringArray = subtitle.split("") if not subtitle.is_empty() else PackedStringArray(["道"])
	for index: int in 9:
		var rise := fposmod(elapsed * 0.4 + index / 9.0, 1.0)
		var side := -1.0 if index % 2 == 0 else 1.0
		var sway := side * size.y * (0.16 + 0.03 * sin(elapsed * 2.0 + index)) * sin(rise * PI)
		var point := slip.get_center().lerp(crown, rise) + Vector2(sway, 0.0)
		_centered(font, glyphs[index % glyphs.size()], point, int(lerpf(28.0, 16.0, rise)), Color(tint, alpha * sin(rise * PI) * minf(1.0, t * 4.0)))

func _draw_insight_text(t: float, alpha: float) -> void:
	var font := get_theme_default_font()
	var day := int(lerpf(float(days[0]), float(days[1]), t))
	_centered(font, title, Vector2(size.x * 0.5, size.y * 0.12), 46, Color(GOLD, alpha))
	_centered(font, "《%s》" % subtitle, Vector2(size.x * 0.5, size.y * 0.17), 26, Color(INK, alpha))
	_centered(font, Calendar.date_text(day), Vector2(size.x * 0.5, size.y * 0.86), 24, Color(INK, alpha))
	var bar := Rect2(size.x * 0.36, size.y * 0.89, size.x * 0.28, 6.0)
	draw_rect(bar, Color(0.11, 0.21, 0.22, alpha))
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * t, bar.size.y)), Color(tint, alpha))

## The one sitting comes to the middle of the room from where the stage had them (`_seat`), the 丹田 behind
## them straining; then it sets into the terrace under them, or cracks; and they go back to where the page
## after it shows them (ceremony_scene.gd).
func _draw_breakthrough(t: float) -> void:
	var font := UiSkin.title_font()
	var climax := 0.45 if outcome != "demon" else 1.1
	var middle := _seat(t)
	var side := middle.z
	var foot := Vector2(middle.x, middle.y)
	var unit := side / 372.0
	var glass := foot - Vector2(0, side * 0.9)
	var radius := 208.0 * unit
	var heart := foot - Vector2(0, side * 0.4)
	draw_set_transform(foot + Vector2(0, -20.0 * unit), 0.0, Vector2(1.0, 0.2))
	draw_circle(Vector2.ZERO, 180.0 * unit, Color(0.03, 0.05, 0.06, 0.45))
	draw_set_transform(Vector2.ZERO)
	var above := Vector2(size.x * 0.5, size.y * 0.115)
	if t < climax:
		var strain := t / climax
		var shake := Vector2(sin(elapsed * 61.0), cos(elapsed * 47.0)) * strain * size.y * 0.006
		var red := outcome == "demon"
		DantianArt.glass(self, glass + shake, radius, clampf(vessel + 0.05 * strain, 0.0, 1.0), elapsed * (1.0 + 2.0 * strain), Color("#d8cfa8").lerp(CRIMSON if red else Color.WHITE, strain * 0.7), CRIMSON if red else GOLD, strain)
		_draw_seated(foot + shake, side, Color.WHITE)
		_draw_gathering(heart, t, 1.0, 1.0 + strain * 3.0)
		for ring: int in 3:
			var near := fposmod(elapsed * 0.7 + ring / 3.0, 1.0)
			draw_arc(glass, radius * (1.7 - near * 0.7), 0.0, TAU, 96, Color(CRIMSON if red else tint, 0.6 * near * strain), 3.0 * unit, true)
		if red:
			draw_rect(Rect2(Vector2.ZERO, size), Color(CRIMSON, 0.18 * strain))
		_centered(font, "运 功 冲 关" if not red else "心 魔 丛 生", above, 44, Color(GOLD if not red else CRIMSON.lightened(0.25), minf(1.0, strain * 5.0)))
		return
	var after := (t - climax) / (1.0 - climax)
	if outcome == "success":
		var set_in := clampf(after / 0.35, 0.0, 1.0)
		var grown := 1.0 - pow(1.0 - clampf((after - 0.12) / 0.35, 0.0, 1.0), 3.0)
		var lift := side * LIFT * grown
		DantianArt.rays(self, heart, size.y * (0.3 + minf(1.0, after * 2.2) * 0.65), 16, after * 0.5, 0.055, Color(tint, 0.75 * minf(1.0, after * 6.0) * (1.0 - after * 0.55)))
		# The glass sinks and closes into what is laid under the one sitting.
		if set_in < 1.0:
			var way := ease(set_in, 2.2)
			DantianArt.glass(self, glass.lerp(foot - Vector2(0, 30.0 * unit), way), radius * (1.0 - way * 0.94), 1.0, elapsed * 3.0, GOLD, GOLD, 1.0)
		DantianArt.terrace(self, foot - Vector2(0, side * TERRACE), side * WIDE * grown, tint, elapsed)
		_draw_seated(foot - Vector2(0, lift), side, Color.WHITE)
		for mote: Dictionary in _motes:
			var rise := fposmod(after * float(mote.speed) * 1.3 + float(mote.radius), 1.0)
			draw_circle(foot + Vector2(cos(float(mote.angle)) * 210.0, -rise * 520.0) * unit, float(mote.size), Color(_mote_color(mote), sin(rise * PI) * minf(1.0, after * 4.0)))
		draw_rect(Rect2(Vector2.ZERO, size), Color(1.0, 0.96, 0.85, maxf(0.0, 0.75 - after * 3.2)))
		var told := minf(1.0, maxf(0.0, after - 0.2) * 5.0) * clampf((1.0 - after) * 8.0, 0.0, 1.0)
		_centered(font, title, above + Vector2(0, size.y * (0.035 - 0.012 * told)), int(lerpf(118.0, 88.0, told)), Color(GOLD, told))
		if not subtitle.is_empty():
			_centered(font, subtitle, Vector2(size.x * 0.5, size.y * 0.225), 34, Color(INK, told))
	else:
		var way := minf(1.0, after * 3.0)
		var jolt := Vector2(sin(elapsed * 80.0), cos(elapsed * 63.0)) * maxf(0.0, 1.0 - after * 1.6) * size.y * 0.012
		DantianArt.glass(self, glass + jolt, radius, maxf(0.06, vessel * (1.0 - ease(minf(1.0, after * 1.5), 0.6))), elapsed, Color("#d8cfa8").lerp(Color("#9b8f86"), way), CRIMSON, 1.0 - way, 1.0 - 0.2 * after)
		DantianArt.cracks(self, glass + jolt, radius, way, 1.0 - 0.25 * after)
		for mote: Dictionary in _motes:
			var angle := float(mote.angle)
			draw_circle(glass + Vector2(cos(angle), sin(angle)) * radius * (0.3 + after * 2.2 * float(mote.radius)) + Vector2(0, after * after * 240.0 * unit), float(mote.size) * 1.2, Color(DantianArt.LIQUID, 1.0 - after))
		_draw_seated(foot + jolt, side, Color.WHITE.lerp(Color(0.68, 0.7, 0.74), after))
		draw_rect(Rect2(Vector2.ZERO, size), Color(CRIMSON, maxf(0.0, 0.5 - after * 1.6)))
		_centered(font, "冲 关 失 败", above + Vector2(0, size.y * 0.02), 72, Color(CRIMSON.lightened(0.25), minf(1.0, after * 4.0) * clampf((1.0 - after) * 8.0, 0.0, 1.0)))

## Where the one sitting is at `t`: the middle of the foot and the side of the square, in pixels.
func _seat(t: float) -> Vector3:
	var beside := Vector3(size.x * 0.222, size.y * 0.9, size.y * 0.517)
	var middle := Vector3(size.x * 0.5, size.y * 0.93, size.y * 0.55)
	var come := smoothstep(0.0, 0.16, t)
	var back := smoothstep(0.86, 1.0, t) if outcome != "demon" else 0.0
	return beside.lerp(middle, come * (1.0 - back))

func _draw_seated(foot: Vector2, side: float, shade: Color) -> void:
	if figure.is_empty():
		return
	var region: Rect2 = figure.region
	var width := side * region.size.x / region.size.y
	draw_texture_rect_region(figure.texture, Rect2(foot - Vector2(width * 0.5, side), Vector2(width, side)), region, shade)

## The furnace over its fire: the fire climbs, the furnace trembles; then the lid gives and the pills rise in
## their light, or it smokes, or it bursts.
func _draw_brew(t: float) -> void:
	var font := UiSkin.title_font()
	var unit := size.y / 720.0
	var foot := Vector2(size.x * 0.5, size.y * 0.88)
	var side := size.y * 0.56
	var climax := 0.55
	var after := clampf((t - climax) / (1.0 - climax), 0.0, 1.0)
	var heat := clampf(t / climax, 0.0, 1.0)
	var burst := outcome == "burst" and after > 0.0
	draw_set_transform(foot + Vector2(0, -10.0 * unit), 0.0, Vector2(1.0, 0.2))
	draw_circle(Vector2.ZERO, side * 0.5, Color(0.03, 0.04, 0.05, 0.5))
	draw_set_transform(Vector2.ZERO)
	var ember := foot - Vector2(0, side * 0.1)
	for ring: int in 4:
		draw_circle(ember, side * (0.3 + ring * 0.13), Color(Color("#f08a3c"), 0.07 * (0.6 + 0.6 * heat) * (1.0 - after * 0.6)))
	# The tongues behind the furnace, the furnace, then the low ones before it.
	var fire := (0.6 + 0.7 * heat) * (1.0 - 0.55 * after * float(outcome != "burst"))
	for tongue: int in 6:
		HearthArt.tongue(self, foot + Vector2((tongue - 2.5) * side * 0.145, -side * 0.03), side * 0.17, side * (0.3 + 0.07 * ((tongue * 5) % 3)) * fire, elapsed, tongue)
	var shake := Vector2(sin(elapsed * 57.0), cos(elapsed * 43.0)) * side * 0.006 * heat * (1.0 - after)
	if burst:
		shake = Vector2(sin(elapsed * 71.0), cos(elapsed * 59.0)) * side * 0.03 * (1.0 - after)
	if furnace_texture != null:
		draw_texture_rect(furnace_texture, Rect2(foot + shake - Vector2(side * 0.5, side), Vector2(side, side)), false, Color.WHITE.lerp(Color(0.5, 0.46, 0.44), after if burst or outcome == "fail" else 0.0))
	for tongue: int in 7:
		HearthArt.tongue(self, foot + Vector2((tongue - 3.0) * side * 0.12, side * 0.02), side * 0.1, side * (0.12 + 0.05 * ((tongue * 3) % 4)) * fire, elapsed, tongue + 11.0)
	var mouth := foot - Vector2(0, side * 0.93)
	# Steam from the lid while it cooks.
	for curl: int in 5:
		var way := fposmod(elapsed * 0.5 + curl * 0.2, 1.0)
		HearthArt.puff(self, mouth + Vector2(sin(elapsed * 1.3 + curl * 2.0) * 26.0 * way, -way * 130.0) * unit, (34.0 + 46.0 * way) * unit, way, Color("#e8efe6", 0.5 * heat * (1.0 - after)))
	_centered(font, "开 炉 炼 丹", Vector2(size.x * 0.5, size.y * 0.115), 44, Color(GOLD, minf(1.0, t * 6.0) * (1.0 - minf(1.0, after * 4.0))))
	if after <= 0.0:
		return
	var told := minf(1.0, after * 4.0)
	match outcome:
		"fine", "done":
			var rise := 1.0 - pow(1.0 - minf(1.0, after * 1.8), 3.0)
			var height := mouth - Vector2(0, 74.0 * unit * rise)
			DantianArt.rays(self, height, 330.0 * unit * rise, 12, elapsed * 0.4, 0.08, Color(tint, 0.6))
			draw_circle(mouth, 150.0 * unit * maxf(0.0, 1.0 - after * 3.0), Color(1, 1, 0.92, maxf(0.0, 0.8 - after * 3.0)))
			for pill: int in clampi(amount, 1, 5):
				var spread := (pill - (clampi(amount, 1, 5) - 1) * 0.5) * 58.0 * unit * rise
				_pill(height + Vector2(spread, absf(spread) * 0.16 + 5.0 * unit * sin(elapsed * 3.0 + pill)), 21.0 * unit * rise)
			_centered(font, title + (" ×%d" % amount if amount > 1 else ""), Vector2(size.x * 0.5, size.y * 0.125), 52, Color(tint.lightened(0.2), told))
			if outcome == "fine":
				_centered(font, "上 品", Vector2(size.x * 0.5, size.y * 0.055), 24, Color(GOLD, told))
		"fail":
			for curl: int in 9:
				var way := clampf(after * 1.2 - curl * 0.05, 0.0, 1.0)
				HearthArt.puff(self, mouth + Vector2((curl - 4) * 22.0 * way, -way * (90.0 + 14.0 * (curl % 4)) + 20.0) * unit, (70.0 + 60.0 * way) * unit, way, Color("#6f726c", 0.95))
			_centered(font, "火候失当 · 化作药渣", Vector2(size.x * 0.5, size.y * 0.125), 40, Color(INK, told))
		"burst":
			draw_rect(Rect2(Vector2.ZERO, size), Color(Color("#ffd9a8"), maxf(0.0, 0.85 - after * 3.0)))
			for ring: int in 2:
				draw_arc(foot - Vector2(0, side * 0.5), (80.0 + 620.0 * after + ring * 60.0) * unit, 0.0, TAU, 72, Color(Color("#f0953c"), 0.7 * (1.0 - after)), (14.0 - ring * 6.0) * unit * (1.0 - after) + 1.0, true)
			HearthArt.sparks(self, foot - Vector2(0, side * 0.55), unit * 1.8, after * 0.95, 5, 46)
			for curl: int in 9:
				var way := clampf(after * 1.1 - curl * 0.03, 0.0, 1.0)
				HearthArt.puff(self, foot + Vector2((curl - 4) * 46.0, -side / unit * 0.5 - way * 150.0) * unit, (110.0 + 80.0 * way) * unit, way, Color("#3f3b3a", 0.95))
			_centered(font, "丹炉炸开", Vector2(size.x * 0.5, size.y * 0.125), 52, Color(CRIMSON.lightened(0.3), told))

func _pill(at: Vector2, radius: float) -> void:
	draw_circle(at, radius * 1.9, Color(tint, 0.22))
	draw_circle(at, radius, Color("#2b2320"))
	draw_circle(at, radius * 0.88, tint)
	draw_circle(at + Vector2(-0.12, -0.14) * radius, radius * 0.62, tint.lightened(0.28))
	draw_circle(at + Vector2(-0.3, -0.34) * radius, radius * 0.2, Color(1, 1, 1, 0.9))

## The smith's corner: the hammer comes down on the beat with sparks and a jolt; quenched, the piece rises.
const BEAT := 0.46
const STRUCK := Vector2(0.258, 0.345)

func _draw_forge(t: float) -> void:
	var font := UiSkin.title_font()
	var unit := size.y / 720.0
	var climax := 0.6
	var after := clampf((t - climax) / (1.0 - climax), 0.0, 1.0)
	var beat := fposmod(elapsed, BEAT)
	var blow := int(elapsed / BEAT)
	if after <= 0.0 and blow != _blow:
		_blow = blow
		struck.emit()
	var jolt := Vector2(sin(blow * 2.1), 1.0) * 7.0 * unit * maxf(0.0, 1.0 - beat * 7.0) * float(after <= 0.0)
	var wide := size.y * 0.86
	var high := wide * (float(anvil_texture.get_height()) / anvil_texture.get_width() if anvil_texture != null else 0.68)
	var corner := Vector2(size.x * 0.5 - wide * 0.5, size.y * 0.93 - high) + jolt
	draw_set_transform(Vector2(size.x * 0.5, size.y * 0.915), 0.0, Vector2(1.0, 0.14))
	draw_circle(Vector2.ZERO, wide * 0.52, Color(0.03, 0.04, 0.05, 0.5))
	draw_set_transform(Vector2.ZERO)
	if anvil_texture != null:
		draw_texture_rect(anvil_texture, Rect2(corner, Vector2(wide, high)), false)
	var at := corner + Vector2(wide * STRUCK.x, high * STRUCK.y)
	_centered(font, "开 炉 炼 器", Vector2(size.x * 0.5, size.y * 0.115), 44, Color(GOLD, minf(1.0, t * 6.0) * (1.0 - minf(1.0, after * 4.0))))
	if after <= 0.0:
		var flash := maxf(0.0, 1.0 - beat * 6.0)
		draw_circle(at, (26.0 + 60.0 * flash) * unit, Color(Color("#ffe5a4"), 0.7 * flash))
		HearthArt.sparks(self, at, unit * 1.25, beat, blow, 26)
		if blow > 0:
			HearthArt.sparks(self, at, unit * 1.25, beat + BEAT, blow - 1, 26)
		return
	# Quenched: steam, then the piece in its light.
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.05, 0.06, 0.45 * minf(1.0, after * 3.0)))
	for curl: int in 10:
		var way := clampf(after * 1.6 - curl * 0.04, 0.0, 1.0)
		HearthArt.puff(self, at + Vector2((curl - 4) * 40.0 * way, -way * (130.0 + 22.0 * (curl % 4))) * unit, (90.0 + 90.0 * way) * unit, way, Color("#dfe8e4", 0.8))
	var rise := 1.0 - pow(1.0 - minf(1.0, after * 2.0), 3.0)
	var height := at.lerp(Vector2(size.x * 0.5, size.y * 0.42), rise)
	DantianArt.rays(self, height, 360.0 * unit * rise, 14, elapsed * 0.35, 0.07, Color(tint, 0.65))
	if thing != null:
		var span := 150.0 * unit * rise
		draw_circle(height, span * 0.66, Color(tint, 0.2))
		draw_texture_rect(thing, Rect2(height - Vector2(span, span) * 0.5, Vector2(span, span)), false)
	_centered(font, title, Vector2(size.x * 0.5, size.y * 0.15), 50, Color(tint.lightened(0.15), minf(1.0, after * 3.5)))

const NIGHT := Color(0.04, 0.08, 0.19, 0.72)
const DUSK := Color(0.85, 0.42, 0.2, 0.2)

func _draw_passing(t: float) -> void:
	var alpha := minf(1.0, t * 9.0) * minf(1.0, (1.0 - t) * 7.0)
	if scene != null:
		var picture := Vector2(scene.get_size())
		picture *= maxf(size.x / picture.x, size.y / picture.y)
		draw_texture_rect(scene, Rect2((size - picture) * 0.5, picture), false, Color(1, 1, 1, alpha))
	var unit := size.y / 720.0
	# As many suns as days, up to three: more would only flicker.
	var turns := clampi(int(days[1]) - int(days[0]), 1, 3)
	var phase := fposmod(smoothstep(0.0, 1.0, t) * turns, 1.0)
	var light := cos(phase * TAU) * 0.5 + 0.5
	draw_rect(Rect2(Vector2.ZERO, size), Color(NIGHT, NIGHT.a * (1.0 - light) * alpha))
	draw_rect(Rect2(Vector2.ZERO, size), Color(DUSK, DUSK.a * (1.0 - absf(light * 2.0 - 1.0)) * alpha))
	var night := 1.0 - light
	for star: int in 40:
		var at := Vector2(fposmod(star * 0.618034, 1.0) * size.x, fposmod(star * 0.371, 1.0) * size.y * 0.42)
		draw_circle(at, (1.0 + star % 3 * 0.6) * unit, Color(1, 1, 0.92, alpha * maxf(0.0, night - 0.45) * (1.2 + 0.4 * sin(elapsed * 7.0 + star))))
	# The sun is highest at noon (phase 0), the moon at midnight.
	for body: int in 2:
		var way := fposmod(phase + (0.5 if body == 0 else 0.0), 1.0)
		var up := sin(way * PI) if way > 0.0 else 0.0
		var at := Vector2(size.x * (0.12 + 0.76 * way), size.y * (0.52 - 0.4 * up))
		var shown := clampf((up - 0.35) * 3.0, 0.0, 1.0) * alpha
		if body == 0:
			draw_circle(at, 62.0 * unit, Color(1.0, 0.86, 0.5, 0.2 * shown))
			draw_circle(at, 36.0 * unit, Color(0.45, 0.2, 0.1, shown))
			draw_circle(at, 33.5 * unit, Color(1.0, 0.83, 0.45, shown))
		else:
			draw_circle(at, 54.0 * unit, Color(0.85, 0.92, 1.0, 0.16 * shown))
			draw_circle(at, 30.0 * unit, Color(0.12, 0.16, 0.26, shown))
			draw_circle(at, 27.5 * unit, Color(0.95, 0.95, 0.86, shown))
			draw_circle(at + Vector2(-8, -6) * unit, 5.0 * unit, Color(0.84, 0.84, 0.76, shown))
			draw_circle(at + Vector2(9, 5) * unit, 3.5 * unit, Color(0.84, 0.84, 0.76, shown))
	var font := UiSkin.title_font()
	var day := int(lerpf(float(days[0]), float(days[1]), t))
	var under := Color(0.02, 0.05, 0.06, 0.7 * alpha)
	draw_polygon(PackedVector2Array([Vector2(0, size.y * 0.72), Vector2(size.x, size.y * 0.72), size, Vector2(0, size.y)]), PackedColorArray([Color(under, 0.0), Color(under, 0.0), under, under]))
	_centered(font, Calendar.date_text(day), Vector2(size.x * 0.5, size.y * 0.885), 38, Color(GOLD, alpha))
	_centered(font, "过了 %s" % Calendar.duration_text(maxi(1, day - int(days[0]))), Vector2(size.x * 0.5, size.y * 0.94), 22, Color(INK, alpha))

func _centered(font: Font, text: String, at: Vector2, font_size: int, color: Color) -> void:
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	draw_string_outline(font, at - Vector2(width * 0.5, 0.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 6, Color(0.03, 0.06, 0.07, color.a * 0.85))
	draw_string(font, at - Vector2(width * 0.5, 0.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
