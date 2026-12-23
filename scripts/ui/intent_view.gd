extends Control
## The opponent's next turn over its head (docs/DUEL_REWORK_20261223.md): a badge for each thing it means
## to do, the figure beside it, and under it what answers it: 挡 (a shield), 破 (an art that breaks), 抢攻.
## Reads battle.intent only; hidden while a turn plays out.
const ArtLibrary = preload("res://scripts/ui/art_library.gd")
const UiSkin = preload("res://scripts/ui/ui_skin.gd")
# The badge of each kind (assets/art/ui/intent); a kind not listed just waits.
const BADGES := {"attack": "attack", "charge": "charge", "guard": "guard", "focus": "focus", "heal": "heal", "summon": "summon", "spirit": "spirit", "gather": "spirit", "broken": "broken", "stunned": "broken", "sealed": "broken", "frozen": "broken", "staggered": "staggered"}
const ANSWERS := {"guard": "破", "focus": "破", "heal": "破", "summon": "破", "spirit": "破", "charge": "破 / 备盾", "staggered": "全力出手"}
const ANSWER_COLORS := {"挡": Color("#a8dcff"), "破": Color("#ffd98a"), "抢攻": Color("#ffb39a"), "已挡住": Color("#a6f0b0"), "破 / 备盾": Color("#ffd98a"), "全力出手": Color("#e2c4ff")}
const WHY := {
	"挡": "单击：护罩整个挡下它，对手露出两点破绽。",
	"破": "正在准备：用「破气指」一类能破招的神通打断它，露出三点破绽。",
	"破 / 备盾": "正在蓄力，下一回合重击：这回合用能破招的神通打断它；否则下一回合备足护罩。",
	"抢攻": "连击：护罩只挡得住每下的一半，挡下也不露破绽；不如多打它几下。",
	"已挡住": "你的护罩足够挡下这一招。",
	"全力出手": "失衡：它这回合出不了手，受到的伤害更重。灵气全用来进攻。"}
var ui
var stage
var row := HBoxContainer.new()
var shown_at := 0.0

func configure(owner_ui, battle_stage) -> void:
	ui = owner_ui
	stage = battle_stage
	name = "IntentView"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 10)
	add_child(row)
	for entry: Dictionary in ui.session.battle.get("intent", []):
		row.add_child(_badge(entry))
	_place()

func _process(delta: float) -> void:
	shown_at += delta
	_place()

func _place() -> void:
	if not is_instance_valid(stage) or not is_instance_valid(stage.enemy):
		return
	visible = not stage.busy and not ui.presenting
	var factor: float = stage.size.x / 1280.0
	row.scale = Vector2.ONE * factor
	row.reset_size()
	var width := row.size.x * factor
	var bob := sin(shown_at * 2.2) * 2.0 * factor if stage.motion_enabled else 0.0
	var x := clampf(stage.enemy.position.x - width * 0.5, 8.0, maxf(8.0, stage.size.x - width - 8.0))
	# Never over the bars at the top, nor under the panel in the corner: beside that it moves left.
	row.position = Vector2(x, maxf(76.0 * factor, stage.enemy.position.y - stage.enemy.visual_height - (row.size.y + 10.0) * factor + bob))
	var corner: Control = stage.get_node_or_null("FoeCorner")
	if corner != null and Rect2(corner.position, corner.size).grow(6.0).intersects(Rect2(row.position, Vector2(width, row.size.y * factor))):
		row.position.x = maxf(8.0, corner.position.x - width - 14.0 * factor)

## What answers a planned move: "" when nothing need be done.
static func answer(session, entry: Dictionary) -> String:
	var kind := str(entry.get("kind", ""))
	if session.battle.get("context", "") == "tribulation":
		return "挡" if kind == "attack" else ""
	if kind != "attack":
		return str(ANSWERS.get(kind, ""))
	var hits := maxi(1, int(entry.get("hits", 1)))
	if hits == 1 and int(session.battle.get("shield", 0)) >= int(entry.get("max", 0)):
		return "已挡住"
	return "挡" if hits == 1 else "抢攻"

static func figure(entry: Dictionary) -> String:
	match str(entry.get("kind", "")):
		"attack", "charge":
			var low := int(entry.get("min", 0))
			var high := int(entry.get("max", 0))
			return ("%d" % low if low == high else "%d–%d" % [low, high]) + (" ×%d" % int(entry.hits) if int(entry.get("hits", 1)) > 1 else "")
		"heal":
			return "+%d" % int(entry.get("amount", 0))
		"guard":
			return "%d" % int(entry.get("amount", 0))
		"focus":
			return "+%d%%" % int(entry.get("amount", 0))
		"summon":
			return "每回合 %d" % int(entry.get("amount", 0))
	return ""

static func badge_of(entry: Dictionary) -> String:
	if bool(entry.get("landing", false)):
		return "landing"
	if str(entry.get("kind", "")) == "attack" and int(entry.get("hits", 1)) > 1:
		return "flurry"
	return str(BADGES.get(str(entry.get("kind", "")), "rest"))

func _words(text: String, size: int, color: Color) -> Label:
	var words := Label.new()
	words.text = text
	words.add_theme_font_override("font", UiSkin.title_font())
	words.add_theme_font_size_override("font_size", size)
	words.add_theme_color_override("font_color", color)
	words.add_theme_color_override("font_outline_color", Color("#1d1712"))
	words.add_theme_constant_override("outline_size", 6)
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return words

func _badge(entry: Dictionary) -> Control:
	var hint := answer(ui.session, entry)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 1)
	column.mouse_filter = Control.MOUSE_FILTER_PASS
	var kind := str(entry.get("kind", ""))
	column.tooltip_text = "对手下一回合：%s%s%s" % [str(entry.get("name", "")), "（蓄满的重击）" if bool(entry.get("landing", false)) else "", "\n" + str(WHY[hint]) if WHY.has(hint) else ""]
	var top := HBoxContainer.new()
	top.alignment = BoxContainer.ALIGNMENT_CENTER
	top.add_theme_constant_override("separation", 5)
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(top)
	var icon := ArtLibrary.icon_rect("intent/" + badge_of(entry), 46)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(icon)
	var number := figure(entry)
	if not number.is_empty():
		var heavy := bool(entry.get("landing", false)) or kind == "charge"
		var words := _words(number, 24 if kind in ["attack", "charge"] else 19, Color("#ffb08a") if heavy else Color("#fff1d2"))
		words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		words.size_flags_vertical = Control.SIZE_FILL
		top.add_child(words)
	var named := _words(str(entry.get("name", "")), 16, Color("#f0dfbd"))
	named.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(named)
	if not hint.is_empty():
		var hue: Color = ANSWER_COLORS.get(hint, Color.WHITE)
		var plate := PanelContainer.new()
		plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
		plate.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		var box := StyleBoxFlat.new()
		box.bg_color = Color(0.07, 0.09, 0.09, 0.82)
		box.border_color = Color(hue, 0.9)
		box.set_border_width_all(1)
		box.set_corner_radius_all(9)
		box.content_margin_left = 10
		box.content_margin_right = 10
		plate.add_theme_stylebox_override("panel", box)
		var tag := _words(hint, 15, hue)
		tag.name = "Answer"
		tag.add_theme_constant_override("outline_size", 0)
		plate.add_child(tag)
		column.add_child(plate)
	return column
