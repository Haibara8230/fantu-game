extends Control
## The desktop interface, built as screens after Mi Chang Sheng: the world (a place drawn as a scene,
## or the map) with the HUD's few always-visible things; full screens that take everything over (an
## event, a story moment, a duel, a breakthrough, the end of a life); and scrolls laid over the world —
## the character panel, the 任务 scroll, the retreat scroll and the trading table. This node picks the
## screen, arranges it, switches views and handles input, saving and loading, and the playback of
## duels, journeys and retreats. Each view is built by its own script from this node's state, using the
## widget helpers and handlers here: hud.gd, place_view.gd, people_view.gd, map_view.gd, bag_view.gd,
## arts_view.gd, status_view.gd, tasks_view.gd, system_view.gd, retreat_view.gd, trade_view.gd,
## battle_view.gd, event_view.gd, chronicle_view.gd and welcome_screen.gd.
const Session = preload("res://scripts/core/session.gd")
const SaveStore = preload("res://scripts/core/save_store.gd")
const Calendar = preload("res://scripts/core/calendar.gd")
const AudioDirector = preload("res://scripts/presentation/audio_director.gd")
const ArtLibrary = preload("res://scripts/ui/art_library.gd")
const Landscape = preload("res://scripts/ui/landscape.gd")
const Scenery = preload("res://scripts/ui/scenery.gd")
const UiSkin = preload("res://scripts/ui/ui_skin.gd")
const Hud = preload("res://scripts/ui/hud.gd")
const StatusView = preload("res://scripts/ui/status_view.gd")
const SectView = preload("res://scripts/ui/sect_view.gd")
const TianjiView = preload("res://scripts/ui/tianji_view.gd")
const GuishiView = preload("res://scripts/ui/guishi_view.gd")
const AlchemyView = preload("res://scripts/ui/alchemy_view.gd")
const EstateView = preload("res://scripts/ui/estate_view.gd")
const Rite = preload("res://scripts/presentation/rite.gd")
const TasksView = preload("res://scripts/ui/tasks_view.gd")
const SystemView = preload("res://scripts/ui/system_view.gd")
const WorldMap = preload("res://scripts/ui/world_map.gd")
const RetreatView = preload("res://scripts/ui/retreat_view.gd")
const RoamView = preload("res://scripts/ui/roam_view.gd")
const ConfessView = preload("res://scripts/ui/confess_view.gd")
const TradeView = preload("res://scripts/ui/trade_view.gd")
const RoomView = preload("res://scripts/ui/room_view.gd")
const PlaceView = preload("res://scripts/ui/place_view.gd")
const ExpeditionView = preload("res://scripts/ui/expedition_view.gd")
const YearsScroll = preload("res://scripts/ui/years_scroll.gd")
const PeopleView = preload("res://scripts/ui/people_view.gd")
const MapView = preload("res://scripts/ui/map_view.gd")
const BagView = preload("res://scripts/ui/bag_view.gd")
const ArtsView = preload("res://scripts/ui/arts_view.gd")
const DaoView = preload("res://scripts/ui/dao_view.gd")
const DebateView = preload("res://scripts/ui/debate_view.gd")
const BattleView = preload("res://scripts/ui/battle_view.gd")
const AuctionView = preload("res://scripts/ui/auction_view.gd")
const FormingView = preload("res://scripts/ui/forming_view.gd")
const NascentView = preload("res://scripts/ui/nascent_view.gd")
const FoundingView = preload("res://scripts/ui/founding_view.gd")
const FoundingScene = preload("res://scripts/ui/founding_scene.gd")
const CeremonyScene = preload("res://scripts/ui/ceremony_scene.gd")
const DantianArt = preload("res://scripts/presentation/dantian_art.gd")
const DeifyingView = preload("res://scripts/ui/deifying_view.gd")
const ForgeView = preload("res://scripts/ui/forge_view.gd")
const EventView = preload("res://scripts/ui/event_view.gd")
const WelcomeScreen = preload("res://scripts/ui/welcome_screen.gd")
const ChronicleView = preload("res://scripts/ui/chronicle_view.gd")
const Guide = preload("res://scripts/ui/guide.gd")
const Settings = preload("res://scripts/ui/settings.gd")
const GainsCard = preload("res://scripts/ui/gains_card.gd")
const RiseCard = preload("res://scripts/ui/rise_card.gd")
const GOLD := Color("#d5b777")
const INK := Color("#e3e8dc")
const MUTED := Color("#97aaa4")
# The scrolls laid over the world and their tabs: the view each tab shows, and its name.
const PANEL_TABS := [["status", "属性"], ["sect", "宗门"], ["arts", "神通"], ["methods", "功法"], ["dao", "悟道"], ["bag", "行囊"], ["people", "相识"], ["chronicle", "编年史"], ["system", "系统"]]
var dao_path := ""
var arts_slot := 0
var bag_selected := ""
## Whether the 相识 page shows those merely seen on the way.
var seen_open := false
const SCROLL_TABS := [["goals", "当前目标"], ["stories", "剧情"], ["quests", "委托"], ["letters", "传音"], ["upcoming", "约定"], ["messages", "消息"]]
const RETREAT_TABS := [["retreat", "修炼"], ["insight", "领悟"], ["breakthrough", "突破"], ["roam", "神游"]]
const TAB_GROUPS := {"panel": PANEL_TABS, "scroll": SCROLL_TABS, "retreat": RETREAT_TABS, "trade": [["trade", "交易"]], "alchemy": [["alchemy", "炼丹"]], "field": [["field", "灵田"]], "forge": [["forge", "炼器"]], "tianji": [["tianji", "天骄榜"]], "guishi": [["guishi", "鬼市"]], "estate": [["estate", "洞府"]]}
var session = Session.new()
var manual_store = SaveStore.new("user://saves/manual")
var auto_store = SaveStore.new("user://saves/auto")
## 劫前存档: written as a 死斗 begins (combat.gd), read from the 斗法陨落 ending.
var trial_store = SaveStore.new("user://saves/trial")
## 抉择前存档: written as a choice that would end the life comes up (events.gd `final`), read from the
## ending it leads to.
var choice_store = SaveStore.new("user://saves/choice")
var started := false
var autosave_error := ""
# The content of the current screen; every view builds into it.
var center: VBoxContainer
var view := "place"
# The world view ("place" or "map") that closing a panel returns to.
var world_view := "place"
# The screen's parts: the backdrop picture and its shade, the window holding `center` with the tab row
# above it (for the panel and the scroll).
var backdrop: TextureRect
# A place whose picture is not drawn yet shows a code-drawn landscape of its terrain instead.
var backdrop_sketch: Control
# What moves in the picture (scenery.gd), and whether it may.
var scenery: Control
var scenery_enabled := true
# Whether a duel may shake, flash and pulse, and a scene darken as it moves elsewhere.
var motion_enabled := true
var shade: ColorRect
var window: PanelContainer
var tab_row: HBoxContainer
## Below the scroll and never scrolled away: what the page comes to and the button that does it (at_foot).
var foot: VBoxContainer
var window_style: StyleBox
# A place's scene (place_view.gd): its title, the spots as paper tags and the people drawer.
var scene_layer: Control
# The state of the screens: the duel's record shown, the retreat's chosen length and its playback,
# the breakthrough just achieved, the open person's details, the people drawer, the filters of the
# 神通 / 功法 and 行囊 pages, and what is laid out on the trading table.
var battle_selection := ""
var battle_payment: Array = []
var battle_discarding := false
# What of 筑基 has been seen so far, and what is still flying (founding_scene.gd).
var founding_shown := {}
# How full the 丹田 was, 0..1, when the last breakthrough was settled (rite.gd).
var _vessel := 0.55
# 筑基, 结丹 and 结婴 (founding_view.gd, forming_view.gd, nascent_view.gd): the 秘术 or pearl picked and the qi chosen for it;
# nothing is spent until 确定.
var forming_selection := ""
var forming_payment: Array = []
var battle_more_open := false
var battle_dock
var battle_record_open := false
var battle_scout_open := false
var battle_secret_open := false
## The sect whose raid terms are shown before it begins (standing.gd), or "".
var raid_preview := ""
## 表白 (confess_view.gd): to whom, and the answer picked for each question (-1 none yet).
var confess_with := ""
var confess_answers: Array = [-1, -1, -1]
## The 死斗 last saved before (day and foe), so the 劫前 save is written once per fight.
var trial_saved_for := ""
## The life-ending choice last saved before (day and event), so the 抉择前 save is written once.
var choice_saved_for := ""
var retreat_days := 90
var retreat_playback: Dictionary = {}
var retreat_result := ""
var retreat_labels: Dictionary = {}
var ceremony: Dictionary = {}
# The breakthrough being prepared on the retreat scroll: {"pills", "treasure", "guard"} (retreat_view.gd).
var breakthrough_plan: Dictionary = {}
var profile_open := false
var drawer_open := true
# Whether 闭关 shows how its rate is made up (retreat_view.gd).
var retreat_reckoning := false
var people_filter := "all"
var tracked_goal := ""
var arts_filter := "all"
var bag_filter := "all"
var trade: Dictionary = {"sell": {}, "buy": []}
# The person whose gifts are listed on their page (people_view.gd), or "".
var gift_for: String = ""
# 论道 (debate_view.gd): with whom, and the card picked to merge (-1 for none).
var debate_with := ""
var debate_pick := -1
# The brew being set out on the alchemy page (alchemy.gd's plan): {"recipe", "main", "aux", "guide",
# "batch", "furnace", "fire", "aid"}.
var alchemy_plan: Dictionary = {}
# The HUD (hud.gd).
var hud_left: PanelContainer
var hud_right: PanelContainer
var hud_status: VBoxContainer
var hud_icons: Dictionary = {}
var place_label: Label
var goal_label: Label
var journey_box: HBoxContainer
var notice_tween: Tween
var selected_spot := ""
# The walk in the wild (expedition_view.gd): the node turned to, and where the figure was last drawn.
var trip_pick := ""
var trip_shown := ""
# How the door is kept in the next retreat (seclusion.gd), and the scroll told on coming out.
var retreat_door := "plain"
# The 序章 (prologue.gd): the dream being dreamt ("" none, "before", "duel", "after"), the pages of it
# still to be told, and the name given before it.
var dream := ""
var dream_pages: Array = []
var dream_name := ""
# The line of the pending event's scene being told (event_view.gd), and the event it belongs to.
var scene_step := 0
var scene_event := ""
var years_scroll: Control = null
# The person whose profile is open in the centre panel ("" when none).
var selected_npc := ""
# The room chosen on the old cave's map (cave_view.gd).
var cave_room := ""
# The forging being set out (forge_view.gd): {"material", "base", "element"}.
var forge_plan := {}
var shown_location := ""
var show_everyone_here := false
var welcome_roots: Array = []
# The talents chosen with them ({"talents", "flaws"}); the welcome's choice page by page (opening.gd),
# the page shown and the box the pages are drawn in (welcome_screen.gd).
var welcome_born: Dictionary = {"talents": [], "flaws": []}
var welcome_choice: Dictionary = {}
var welcome_page := 0
# The talent pages' filter (welcome_screen.gd): {"tier": "" | tier id | "flaw", "effect": "" | kind,
# "affordable": bool}.
var welcome_filter: Dictionary = {}
var welcome_body: VBoxContainer
# The local portrait pack (see ArtLibrary); tests point this elsewhere.
var portrait_root := ArtLibrary.LOCAL_PORTRAITS
# Pool portraits assigned to generated people, kept by people_view.gd for the current world and pool.
var _pool_assignments := {}
var _pool_key := ""
var map_target := ""
var map_route_mode := "fast"
# The region the map is turned to (map_view.gd); empty is the one the player is in.
var map_region := ""
# The 编年史 view's filter (a group in data/chronicle_groups.json, or "all") and page (0 = newest).
var chronicle_filter := "all"
var chronicle_page := 0
# The 天骄榜 scroll on show (tianji_view.gd); "" shows the one of the player's realm.
var tianji_scroll := ""
var world_map
var audio
var settings_dialog: AcceptDialog
# The settings dialog's controls, by name (settings.gd).
var settings_controls := {}
var journey_button: Button
var journal_text: RichTextLabel
var status_label: Label
# Which screen is up, and which one the notice was given on (hud.gd): a notice stays with its screen.
var screen_key := ""
var notice_key := ""
var clock_label: Label
var save_button: Button
var load_button: Button
var welcome_layer: ColorRect
var name_input: LineEdit
var new_game_dialog: ConfirmationDialog
var battle_stage
var presenting := false
var locked_buttons: Array[Dictionary] = []
var preview_mode := false
var preview_opponent := "qingyun"
# A story moment staged in the centre panel until dismissed: {"event", "title", "text"}.
var story: Dictionary = {}
# The words just exchanged with the open person: {"npc", "lines"}.
var dialogue: Dictionary = {}
# What the centre panel last showed, so that a new scene fades in.
var _scene_key := ""
# The teaching cards (guide.gd): whether cards are shown and whether this player has finished the
# introduction once, kept in the player's guide file at guide_path (tests point it elsewhere); the
# cards dismissed are the journey's own (player.taught). tip_page is the page of the card on screen.
var guide_path := Guide.DEFAULT_PATH
var guide_enabled := true
var intro_finished_once := false
var tip_page: Dictionary = {}
# The card on screen, if any, so it can be turned into a bubble beside its button (guide.gd).
var tip_card: Control = null
# The 获得 card on screen (gains_card.gd) and the gains it lists.
var gains_news: Array = []
var gains: Array[Dictionary] = []
var gains_card: Control = null
# A sub-stage reached (rise_card.gd): the card on screen; the life being watched, how far its chronicle has
# been looked through, what the player had and which doors stood open then; the doors already told of; and
# whether a retreat's scroll is still to be told first.
var rise_card: Control = null
var _rise_life := {}
var _rise_mark := 0
var _rise_from := {}
var _doors_from: Array[String] = []
var _doors_told: Array[String] = []
var _years_due := false
var guide_toggle: CheckBox
# The welcome screen's choice to skip the introduction (shown once it has been finished before).
var skip_intro: CheckBox
# How many 传音 were unread when the inbox was opened, to mark them as new there.
var letters_fresh := 0
# Preferences kept in the player's settings file (settings.gd); tests point settings_path elsewhere.
var settings_path := Settings.DEFAULT_PATH
var fullscreen := false
var window_size := Settings.DEFAULT_SIZE
var text_speed := Settings.DEFAULT_TEXT_SPEED
var duel_speed := Settings.DEFAULT_DUEL_SPEED
var autosave_enabled := true
# Whether the HUD shows the first current goal (goals.gd).
var goals_enabled := true
var keys: Dictionary = Settings.DEFAULT_KEYS.duplicate()
# The action waiting for a new key in the settings dialog ("" when none).
var binding_action := ""
# Texts that have typed themselves out in the current scene, by key.
var _typed := {}

func _ready() -> void:
	get_window().min_size = Settings.WINDOW_SIZES[0]
	_build_theme()
	audio = AudioDirector.new()
	add_child(audio)
	Settings.load_state(self)
	_build_layout()
	Settings.apply_window(self, true)
	Guide.load_state(self)
	if not session.content.error_message.is_empty():
		notice(session.content.error_message)
		return
	session.new_game()
	session.changed.connect(_on_changed)
	render()
	preview_mode = "--art-preview" in OS.get_cmdline_user_args() or "--sect-preview" in OS.get_cmdline_user_args() or "--battle-v6-preview" in OS.get_cmdline_user_args() or "--dust-flow-preview" in OS.get_cmdline_user_args() or "--forming-preview" in OS.get_cmdline_user_args() or "--nascent-preview" in OS.get_cmdline_user_args() or "--founding-preview" in OS.get_cmdline_user_args() or "--deifying-preview" in OS.get_cmdline_user_args()
	if preview_mode:
		manual_store = SaveStore.new("res://.tmp/art_preview/manual")
		auto_store = SaveStore.new("res://.tmp/art_preview/auto")
		trial_store = SaveStore.new("res://.tmp/art_preview/trial")
		choice_store = SaveStore.new("res://.tmp/art_preview/choice")
		settings_path = "res://.tmp/art_preview/settings.cfg"
		guide_path = "res://.tmp/art_preview/guide.cfg"
		audio.settings_path = settings_path
		guide_enabled = false
		started = true
		reset_preview()
	else:
		_show_welcome()

func _build_theme() -> void:
	var game_theme := Theme.new()
	var font := SystemFont.new()
	font.font_names = PackedStringArray(["Microsoft YaHei", "Noto Sans CJK SC", "SimHei"])
	game_theme.default_font = font
	game_theme.default_font_size = 17
	game_theme.set_color("font_color", "Label", INK)
	game_theme.set_color("default_color", "RichTextLabel", INK)
	game_theme.set_color("font_color", "Button", INK)
	game_theme.set_color("font_hover_color", "Button", Color("#ffffff"))
	game_theme.set_color("font_disabled_color", "Button", Color("#8d9f99"))
	game_theme.set_stylebox("normal", "Button", style(Color("#213b3f"), Color("#41615e"), 10))
	game_theme.set_stylebox("hover", "Button", style(Color("#305451"), GOLD, 10))
	game_theme.set_stylebox("pressed", "Button", style(Color("#152b2f"), GOLD, 10))
	game_theme.set_stylebox("disabled", "Button", style(Color("#1a2f33"), Color("#34504f"), 10))
	game_theme.set_stylebox("focus", "Button", style(Color(0, 0, 0, 0), GOLD, 10))
	game_theme.set_color("font_color", "LineEdit", INK)
	game_theme.set_stylebox("normal", "LineEdit", style(Color("#14282c"), Color("#41615e"), 10))
	game_theme.set_stylebox("focus", "LineEdit", style(Color("#14282c"), GOLD, 10))
	game_theme.set_stylebox("panel", "PopupMenu", style(Color("#152a30"), GOLD, 10))
	# A box to tick: a gilt frame, a seal's red under the tick. The engine's own is dark on dark here.
	for state: Array in [["unchecked", "box_empty", false], ["checked", "box_ticked", false], ["unchecked_disabled", "box_empty", true], ["checked_disabled", "box_ticked", true]]:
		game_theme.set_icon(state[0], "CheckBox", ArtLibrary.tick_box(state[1], state[2]))
	UiSkin.dress_windows(game_theme)
	theme = game_theme

# --- Widgets used by every view ---------------------------------------------------------------

func style(fill: Color, border: Color, padding: float) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = border
	box.set_border_width_all(1)
	box.set_corner_radius_all(5)
	box.content_margin_left = padding
	box.content_margin_right = padding
	box.content_margin_top = padding
	box.content_margin_bottom = padding
	return box

func label(text_value: String, font_size: int = 17, color: Color = INK) -> Label:
	var result := Label.new()
	result.text = text_value
	result.add_theme_font_size_override("font_size", font_size)
	result.add_theme_color_override("font_color", color)
	if font_size >= UiSkin.TITLE_SIZE:
		result.add_theme_font_override("font", UiSkin.title_font())
	return result

func paragraph(text_value: String, color: Color = MUTED) -> Label:
	var result := label(text_value, 16, color)
	result.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return result

func button(text_value: String, callback: Callable, tooltip: String = "") -> Button:
	var result := Button.new()
	result.text = text_value
	result.tooltip_text = tooltip
	result.custom_minimum_size.y = 42
	result.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	result.pressed.connect(func() -> void: audio.cue("click"))
	result.pressed.connect(callback)
	return result

## The one of a row of choices that is open now: there is nothing more to press, and it stands out in gold
## where a thing out of reach is grey.
func mark_chosen(choice: Button, chosen: bool) -> void:
	choice.disabled = chosen
	if chosen:
		choice.add_theme_color_override("font_disabled_color", GOLD)
		choice.add_theme_stylebox_override("disabled", style(Color("#152b2f"), GOLD, 10))

func panel() -> PanelContainer:
	var result := PanelContainer.new()
	result.add_theme_stylebox_override("panel", UiSkin.scroll_style(18))
	return result

## The page's deciding button, kept in sight under the scroll, with a line beside it saying what it comes to.
func at_foot(words: String, color: Color, act: Control) -> void:
	foot.add_child(HSeparator.new())
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	foot.add_child(row)
	var told: Label = paragraph(words, color)
	told.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	told.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(told)
	act.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(act)

func clear(container: Node) -> void:
	for child: Node in container.get_children():
		container.remove_child(child)
		child.queue_free()

func meter(parent: VBoxContainer, title: String, value: float, maximum: float, color: Color) -> void:
	parent.add_child(label("%s    %d / %d" % [title, value, maximum], 15, MUTED))
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.max_value = maximum
	bar.value = value
	bar.custom_minimum_size.y = 8
	bar.add_theme_stylebox_override("background", style(Color("#1d3539"), Color("#1d3539"), 0))
	bar.add_theme_stylebox_override("fill", style(color, color, 0))
	parent.add_child(bar)

## An illustration across the panel at `height`, cropped to fit; null while the art is missing.
func picture(path: String, height: float) -> TextureRect:
	var texture := ArtLibrary.texture(path)
	if texture == null:
		return null
	var image := TextureRect.new()
	image.texture = texture
	image.custom_minimum_size.y = height
	image.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	return image

## Lets story text type itself out at the chosen text speed, once per `key` in a scene, starting after
## `delay` seconds; returns when it will have finished.
func type_out(node: Label, key: String, delay: float = 0.0) -> float:
	var speed := Settings.characters_per_second(self)
	if speed <= 0 or _typed.has(key):
		return delay
	_typed[key] = true
	var seconds := node.text.length() / float(speed)
	node.visible_ratio = 0.0
	create_tween().bind_node(node).tween_property(node, "visible_ratio", 1.0, seconds).set_delay(delay)
	return delay + seconds

## How long an action takes, as text.
func duration(action: String) -> String:
	return Calendar.duration_text(session.content.action_days(action))

# --- Layout and rendering ----------------------------------------------------------------------

func _build_layout() -> void:
	backdrop = TextureRect.new()
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	backdrop.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(backdrop)
	backdrop_sketch = Landscape.new()
	backdrop_sketch.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop_sketch.visible = false
	add_child(backdrop_sketch)
	scenery = Scenery.new()
	scenery.backdrop = backdrop
	add_child(scenery)
	shade = ColorRect.new()
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.color = Color(0.02, 0.05, 0.06, 0.4)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)
	# The region's map fills the screen on the map screen, under the HUD and the route window.
	world_map = WorldMap.new()
	world_map.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	world_map.visible = false
	world_map.location_selected.connect(select_map_target)
	add_child(world_map)
	scene_layer = Control.new()
	scene_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scene_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(scene_layer)
	window = PanelContainer.new()
	window_style = UiSkin.scroll_style(18, 0.96)
	window.add_theme_stylebox_override("panel", window_style)
	add_child(window)
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 12)
	window.add_child(body)
	tab_row = HBoxContainer.new()
	tab_row.add_theme_constant_override("separation", 8)
	body.add_child(tab_row)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(scroll)
	center = VBoxContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.add_theme_constant_override("separation", 10)
	scroll.add_child(center)
	center.minimum_size_changed.connect(_fit_telling)
	scroll.resized.connect(_fit_telling)
	foot = VBoxContainer.new()
	foot.add_theme_constant_override("separation", 8)
	body.add_child(foot)
	Hud.build(self)
	new_game_dialog = ConfirmationDialog.new()
	new_game_dialog.title = "开启新旅程"
	new_game_dialog.dialog_text = "新旅程会替换自动存档。手动存档将保留，直到你再次手动保存。"
	new_game_dialog.ok_button_text = "开启新旅程"
	new_game_dialog.cancel_button_text = "返回"
	new_game_dialog.confirmed.connect(_show_welcome)
	add_child(new_game_dialog)
	Settings.build(self)
	notice("鼠标选择行动 · {save} 保存 · {load} 读取 · 斗法中按 {skills} 选招，{end_turn}确认或结束回合，Esc 取消".format(Settings.key_hints(self)))

## Which screen the state calls for: "full" while an ending, a breakthrough, a story moment, an event
## or a duel holds the player; the scroll a view belongs to ("panel", "scroll", "retreat", "trade");
## otherwise the world, "place" or "map".
func current_screen() -> String:
	if not session.ended.is_empty() or not ceremony.is_empty() or not story.is_empty() or not session.pending_event.is_empty() or not session.battle.is_empty() or not session.auction.is_empty() or session.stage() != null:
		return "full"
	var group := _tab_group(view)
	if session.Expedition.active(session):
		return "panel" if group == "panel" else "trip"
	if not group.is_empty():
		return group
	return "map" if view == "map" else "place"

## Whether 筑基 is on the screen, nothing told over it.
func laying_foundation() -> bool:
	return not session.founding.is_empty() and session.pending_event.is_empty() and story.is_empty() and ceremony.is_empty() and session.ended.is_empty() and session.battle.is_empty()

## The scroll whose tabs hold a view, else "".
func _tab_group(view_id: String) -> String:
	for group: String in TAB_GROUPS:
		for pair: Array in TAB_GROUPS[group]:
			if pair[0] == view_id:
				return group
	return ""

## Sets out the screen: the backdrop, the window's place, the HUD and the tab row.
func _arrange(screen: String) -> void:
	window.visible = true
	_telling_top = 0.0
	var world := screen in ["place", "map"]
	Hud.set_shown(self, world, screen == "map")
	world_map.visible = screen == "map"
	# In a telling the people stand in it, behind the words.
	var laying := laying_foundation()
	scene_layer.visible = laying or (screen == "full" and not ceremony.is_empty() and session.ended.is_empty()) or screen in ["place", "map", "trip", "retreat", "alchemy", "forge"] or (screen == "full" and session.ended.is_empty() and ceremony.is_empty() and (not story.is_empty() or not session.pending_event.is_empty()))
	if not screen in ["place", "trip"]:
		_sketch_backdrop(false)
	var dueling: bool = screen == "full" and not session.battle.is_empty() and ceremony.is_empty() and story.is_empty() and session.pending_event.is_empty() and session.ended.is_empty()
	window.add_theme_stylebox_override("panel", StyleBoxEmpty.new() if dueling else window_style)
	Hud.place_notice(self, screen in ["full", "trip"], 150.0 if dueling else 12.0)
	if screen == "trip":
		# Clear of the walk's own scroll at the right.
		status_label.anchor_left = 0.2
		status_label.anchor_right = 0.69
	Hud.screen_changed(self, "%s:%s:%s" % [screen, str(dueling), str(not session.pending_event.is_empty())])
	match screen:
		"trip":
			# The walk is drawn over the place's own picture; its scroll stands in the scene layer.
			backdrop.texture = ArtLibrary.texture(ArtLibrary.fullscreen_location_path(str(session.player.location)))
			backdrop.visible = true
			_sketch_backdrop(backdrop.texture == null)
			shade.color.a = 0.12
			window.visible = false
		"place":
			# The place's picture fills the screen as its scene; the window on the right holds the spot
			# or the person the player turned to.
			backdrop.texture = ArtLibrary.texture(ArtLibrary.fullscreen_location_path(str(session.player.location)))
			backdrop.visible = true
			_sketch_backdrop(backdrop.texture == null)
			# The scene stays whole; a spot or a person opens as a scroll in the middle over a dimmed scene.
			if place_popup_open():
				shade.color.a = 0.45
				# Under the date at the top right, which gives up its goals for the while (hud.gd).
				_place_window(0.26, 0.985, 92.0 if session.player.journey.is_empty() else 128.0, -70.0)
			else:
				shade.color.a = 0.1
				window.visible = false
		"map":
			# The map is the screen; the route window sits where the region shown has no places.
			backdrop.visible = false
			shade.color.a = 0.0
			window.add_theme_stylebox_override("panel", style(Color(0.04, 0.09, 0.1, 0.94), Color("#41615e"), 14))
			var room: Rect2 = MapView.panel_rect(self)
			_place_window(0.0, 0.0, room.position.y, room.end.y)
			window.anchor_bottom = 0.0
			window.offset_left = room.position.x
			window.offset_right = room.end.x
		"full":
			backdrop.visible = false
			shade.color.a = 0.0
			var art := _telling_art()
			if dueling:
				# The duel's stage is the screen; its dock runs along the bottom.
				_place_window(0.0, 1.0, 0.0, 0.0)
			elif not ceremony.is_empty() and session.ended.is_empty():
				# What came of it, in the same room (ceremony_scene.gd).
				backdrop.texture = RoomView.picture(self, "retreat")
				backdrop.visible = backdrop.texture != null
				shade.color.a = 0.5
				_place_window(0.43, 1.0, 22.0, -26.0)
				window.offset_right = -20.0
			elif laying:
				# In the room of the retreat, the scroll beside the one sitting (founding_scene.gd).
				backdrop.texture = RoomView.picture(self, "retreat")
				backdrop.visible = backdrop.texture != null
				shade.color.a = 0.5
				_place_window(0.43, 1.0, 22.0, -26.0)
				window.offset_right = -20.0
			elif session.stage() != null and session.pending_event.is_empty() and story.is_empty() and ceremony.is_empty():
				# A breakthrough's stage over the darkened room of the retreat.
				backdrop.texture = ArtLibrary.texture(ArtLibrary.fullscreen_location_path(str(session.player.location)))
				backdrop.visible = true
				shade.color.a = 0.72
				_place_window(0.08, 0.92, 48.0, -80.0)
			elif not session.auction.is_empty() and session.pending_event.is_empty() and story.is_empty() and ceremony.is_empty():
				# The auction sits over the darkened market.
				backdrop.texture = ArtLibrary.texture(ArtLibrary.fullscreen_location_path(str(session.player.location)))
				backdrop.visible = true
				shade.color.a = 0.6
				_place_window(0.14, 0.86, 64.0, -96.0)
			elif not art.is_empty():
				# An event or a story moment with its illustration: the picture is the screen and the
				# words and choices sit in a box along the bottom, like a picture book.
				backdrop.texture = ArtLibrary.texture(art)
				backdrop.visible = true
				shade.color.a = 0.12
				_place_window(0.06, 0.94, 0.0, -20.0)
				window.anchor_top = 1.0
				window.offset_top = -300.0
				_telling_top = window.offset_top
			else:
				var text := str(story.get("text", session.Events.telling(session)))
				if ceremony.is_empty() and session.ended.is_empty():
					var choices: int = session.pending_definition().get("choices", []).size() if not session.pending_event.is_empty() else 1
					var height := clampf(170.0 + ceilf(float(text.length()) / 48.0) * 28.0 + choices * 64.0, 330.0, size.y - 120.0)
					# Line by line it needs no more than a scene with its own picture does; what it is about stands taller.
					if _telling_scene():
						height = 280.0
					# No illustration of its own: it is told over the place it happens in, never over black.
					var prop: Dictionary = EventView.thing(session) if story.is_empty() else {}
					backdrop.texture = ArtLibrary.texture(ArtLibrary.fullscreen_location_path(str(session.player.location)) if prop.is_empty() else ArtLibrary.prop_ground(prop))
					backdrop.visible = true
					_sketch_backdrop(backdrop.texture == null)
					shade.color.a = 0.25
					# Those who speak in a scene stand behind the scroll: as wide as they reach (event_view.gd).
					var margin := 0.06 if not scene_lines().is_empty() else 0.1
					_place_window(margin, 1.0 - margin, 0.0, -20.0)
					window.anchor_top = 1.0
					window.offset_top = -20.0 - height
					_telling_top = window.offset_top
				else:
					_place_window(0.0, 1.0, 14.0, -60.0, 14.0)
		"retreat", "alchemy", "forge":
			# Done in a room: its picture is the screen, the scroll keeps to the right (room_view.gd).
			backdrop.texture = RoomView.picture(self, screen)
			backdrop.visible = backdrop.texture != null
			shade.color.a = 0.18
			_place_window(0.36, 1.0, 22.0, -26.0)
			window.offset_right = -20.0
		"trade", "field", "tianji", "guishi", "estate":
			# Smaller scrolls over the place, which darkens behind them.
			_ground_here()
			shade.color.a = 0.6
			_place_window(0.0, 1.0, 40.0, -64.0, 96.0)
		_:
			# The panel and the task scroll lie over the world, which darkens behind them.
			_ground_here()
			shade.color.a = 0.72
			_place_window(0.0, 1.0, 22.0, -44.0, 40.0)
	scenery.enabled = scenery_enabled
	scenery.follow(ArtLibrary.scenery(), int(session.world.day))
	tab_row.visible = TAB_GROUPS.has(screen)
	clear(tab_row)
	if tab_row.visible:
		for pair: Array in TAB_GROUPS[screen]:
			var view_id: String = pair[0]
			# 神游 (roam_view.gd) is there from 化神 on.
			if view_id == "roam" and int(session.player.realm) < session.content.realms.size() - 1:
				continue
			# Pages come as the way opens them (unlocks.gd); one already open stays while it is read.
			if view_id != view and not session.Unlocks.is_open(session, "tab:" + view_id):
				continue
			var tab: Button = button(pair[1], func() -> void: set_view(view_id))
			mark_chosen(tab, view_id == view)
			tab_row.add_child(tab)
		var spacer := Control.new()
		spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tab_row.add_child(spacer)
		tab_row.add_child(button("关闭 Esc", close_overlay, "回到" + ("舆图" if world_view == "map" else "此地")))

## The place the player is in, behind a scroll — also when it was opened from the map, whose own picture is put
## away while a scroll is read.
func _ground_here() -> void:
	backdrop.texture = ArtLibrary.texture(ArtLibrary.fullscreen_location_path(str(session.player.location)))
	backdrop.visible = true
	_sketch_backdrop(backdrop.texture == null)

## The illustration of the event or story moment on screen, or "".
func _telling_art() -> String:
	if not session.ended.is_empty():
		return ArtLibrary.event_art("zhenshu_choice") if session.ended.get("kind", "") == "ascension" else ""
	if not ceremony.is_empty():
		return ""
	if not story.is_empty():
		var pictured := str(story.get("art", ArtLibrary.event_art(str(story.event))))
		for beat: Dictionary in scene_lines().slice(0, scene_step + 1):
			pictured = str(beat.get("art", pictured))
		return pictured
	if not session.pending_event.is_empty():
		var art := str(session.pending_definition().get("art", ArtLibrary.event_art(str(session.pending_event.id))))
		# A line of its scene may move it elsewhere (`art`): there it stays.
		for beat: Dictionary in session.Events.scene(session).slice(0, scene_step + 1):
			art = str(beat.get("art", art))
		return art
	return ""

## Shows the code-drawn landscape behind a place that has no picture yet (or hides it).
func _sketch_backdrop(shown: bool) -> void:
	backdrop_sketch.visible = shown
	if not shown:
		return
	var here := str(session.player.location)
	if backdrop_sketch.location_id != here or backdrop_sketch.art != null:
		backdrop_sketch.location_id = here
		backdrop_sketch.terrain = str(session.content.locations[here].terrain)
		backdrop_sketch.art = null
		backdrop_sketch.queue_redraw()

# Where the scroll of a telling begins, above the lower edge; 0 for every other screen.
var _telling_top := 0.0

## A telling's scroll grows upward until all its choices show: one below its edge could be missed.
func _fit_telling() -> void:
	if _telling_top == 0.0:
		return
	var room: float = center.get_parent().size.y - (_telling_top - window.offset_top)
	var top := clampf(_telling_top - ceilf(maxf(0.0, center.get_combined_minimum_size().y - room)), 120.0 - size.y, _telling_top)
	window.offset_top = lerpf(maxf(top, _unrolled_from), top, _unrolled)

# How far the scroll has unrolled (0 to 1) from where its upper edge was while the scene was played.
var _unrolled := 1.0
var _unrolled_from := 0.0

## The scene played, its choices need more of the scroll: it unrolls, rather than jump.
func _unroll(from: float) -> void:
	if not motion_enabled or _telling_top == 0.0 or not is_inside_tree():
		return
	_unrolled_from = from
	_unroll_to(0.0)
	create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT).tween_method(_unroll_to, 0.0, 1.0, 0.24)

func _unroll_to(part: float) -> void:
	_unrolled = part
	_fit_telling()

func _place_window(left: float, right: float, top: float, bottom: float, side: float = 0.0) -> void:
	window.anchor_left = left
	window.anchor_right = right
	window.anchor_top = 0.0
	window.anchor_bottom = 1.0
	window.offset_left = side
	window.offset_right = -side
	window.offset_top = top
	window.offset_bottom = bottom

## Rebuilds the screen from the session: the HUD, then the view the screen shows. An ending, a story
## moment, a pending event or a duel takes the whole screen; otherwise the chosen view is shown. A new
## scene fades in.
func render() -> void:
	if session.player.is_empty():
		return
	if session.player.location != shown_location:
		shown_location = session.player.location
		selected_npc = ""
		selected_spot = ""
		dialogue = {}
		show_everyone_here = false
	if view in ["place", "map"]:
		world_view = view
	var telling := "%s|%d" % [str(session.pending_event.get("id", "")), int(session.pending_event.get("day", 0))]
	if not story.is_empty():
		telling = "story|%s|%d" % [str(story.get("event", "")), int(story.get("mark", 0))]
	if telling != scene_event:
		scene_event = telling
		scene_step = 0
	var screen := current_screen()
	_arrange(screen)
	Hud.render(self)
	clear(scene_layer)
	if screen == "place":
		PlaceView.render_scene(self, scene_layer)
	elif screen == "trip":
		ExpeditionView.render(self, scene_layer)
	elif screen in RoomView.SCREENS:
		RoomView.render(self, scene_layer, screen)
	elif laying_foundation():
		FoundingScene.render(self, scene_layer)
	elif not ceremony.is_empty() and session.ended.is_empty():
		CeremonyScene.render(self, scene_layer)
	if session.founding.is_empty():
		founding_shown = {}
	if not session.Expedition.active(session):
		trip_shown = ""
	if session.battle.is_empty():
		battle_selection = ""
		battle_payment = []
		battle_discarding = false
	if session.stage() == null:
		forming_selection = ""
		forming_payment = []
	clear(center)
	clear(foot)
	center.alignment = BoxContainer.ALIGNMENT_BEGIN
	var scene := "%s|%s|%s|%s|%s|%s" % [view, session.player.location, session.pending_event.get("id", ""), story.get("event", ""), session.battle.is_empty(), selected_npc]
	var new_scene := scene != _scene_key
	if new_scene:
		_scene_key = scene
		_typed = {}
	if screen == "trip" or (screen == "place" and not place_popup_open()):
		# With no scroll open the card floats low in the middle, clear of the tags and the place's name.
		var holder := VBoxContainer.new()
		holder.anchor_left = 0.3
		holder.anchor_right = 0.74
		holder.anchor_top = 1.0
		holder.anchor_bottom = 1.0
		holder.offset_top = -96.0
		holder.offset_bottom = -96.0
		holder.grow_vertical = Control.GROW_DIRECTION_BEGIN
		scene_layer.add_child(holder)
		Guide.render(self, _guide_place(), holder)
	else:
		Guide.render(self, _guide_place())
	if not session.ended.is_empty():
		EventView.render_ending(self)
	elif not ceremony.is_empty():
		EventView.render_ceremony(self)
	elif not story.is_empty():
		EventView.render_story(self)
	elif not session.pending_event.is_empty():
		EventView.render_event(self)
	elif not session.battle.is_empty():
		BattleView.render(self)
	elif not session.founding.is_empty():
		FoundingView.render(self)
	elif not session.forming.is_empty():
		FormingView.render(self)
	elif not session.nascent.is_empty():
		NascentView.render(self)
	elif not session.deifying.is_empty():
		DeifyingView.render(self)
	elif not session.auction.is_empty():
		AuctionView.render(self)
	elif not session.lundao.is_empty():
		DebateView.render_game(self)
	elif screen != "trip":
		match view:
			"map":
				MapView.render(self)
			"bag":
				BagView.render(self)
			"arts":
				ArtsView.render_arts(self)
			"methods":
				ArtsView.render_methods(self)
			"dao":
				DaoView.render(self)
			"debate":
				DebateView.render_topics(self)
			"confess":
				ConfessView.render(self)
			"retreat":
				RetreatView.render_retreat(self)
			"insight":
				RetreatView.render_insight(self)
			"roam":
				RoamView.render(self)
			"breakthrough":
				RetreatView.render_breakthrough(self)
			"trade":
				TradeView.render(self)
			"people":
				PeopleView.render_list(self)
			"chronicle":
				ChronicleView.render(self)
			"status":
				StatusView.render(self)
			"sect":
				SectView.render(self)
			"alchemy":
				AlchemyView.render(self)
			"forge":
				ForgeView.render(self)
			"field":
				AlchemyView.render_field(self)
			"tianji":
				TianjiView.render(self)
			"guishi":
				GuishiView.render(self)
			"estate":
				EstateView.render(self)
			"goals":
				TasksView.render_goals(self)
			"quests":
				TasksView.render_quests(self)
			"upcoming":
				TasksView.render_upcoming(self)
			"stories":
				TasksView.render_stories(self)
			"letters":
				TasksView.render_letters(self)
			"messages":
				TasksView.render_messages(self)
			"system":
				SystemView.render(self)
			_:
				PlaceView.render(self)
	foot.visible = foot.get_child_count() > 0
	# The due card's button, once the view is built.
	Guide.highlight(self, _guide_place())
	_fit_story_scroll.call_deferred()
	if new_scene:
		for part: Control in [center, foot]:
			part.modulate.a = 0.0
			create_tween().tween_property(part, "modulate:a", 1.0, 0.25)
	_tell_rise()
	if gains_card == null or not is_instance_valid(gains_card):
		GainsCard.surface(self)
	_update_audio()

## Which part of the screen the centre panel shows, for the guide's tips ("" when no tip fits).
func _guide_place() -> String:
	if not started or not session.ended.is_empty() or not story.is_empty() or not dream.is_empty():
		return ""
	if not session.pending_event.is_empty():
		# While a scene is told there is nothing to choose yet.
		return "" if _telling_scene() else "event"
	if not session.battle.is_empty():
		return "battle"
	if not session.auction.is_empty():
		return "auction"
	if not session.lundao.is_empty():
		return "debate"
	if not session.founding.is_empty():
		return "founding"
	if not session.forming.is_empty():
		return "forming"
	if not session.nascent.is_empty():
		return "nascent"
	if not session.deifying.is_empty():
		return "deifying"
	if current_screen() == "trip":
		return "trip"
	if view == "place" and not selected_npc.is_empty():
		return ""
	return view

## Dismisses a teaching card for this journey; the journey is saved with it.
func dismiss_tip(tip_id: String) -> void:
	tip_page = {}
	session.mark_taught(tip_id)
	session.changed.emit()

## Turns the card on screen a page forward or back.
func turn_tip(step: int) -> void:
	tip_page.page = int(tip_page.get("page", 0)) + step
	audio.cue("page")
	render()

func set_guide_enabled(enabled: bool) -> void:
	guide_enabled = enabled
	Guide.save_state(self)
	render()

## Shows every card of this journey again, from the first.
func reset_guide() -> void:
	tip_page = {}
	if not session.player.is_empty():
		session.player.taught.clear()
	guide_enabled = true
	guide_toggle.set_pressed_no_signal(true)
	Guide.save_state(self)
	render()

# --- Navigation ------------------------------------------------------------------------------------

## An act of the walk in the wild: what it says shows as any other's, the node turned to is let go.
func trip_go(callback: Callable) -> void:
	if presenting:
		return
	trip_pick = ""
	run(callback)

func set_view(next_view: String) -> void:
	if presenting:
		return
	# On a walk in the wild there is no map to turn to.
	if next_view == "map" and session.Expedition.active(session):
		next_view = "place"
	view = next_view
	if next_view == "chronicle":
		chronicle_page = 0
	# Opening the inbox reads the 传音; the ones that were new keep their mark while it stays open.
	if next_view == "letters":
		letters_fresh = session.unread_letters()
		session.mark_letters_read()
	if next_view == "map" and map_target.is_empty():
		map_target = str(session.player.journey.get("to", ""))
	if next_view == "map":
		map_region = ""
	render()

func set_chronicle_filter(filter: String) -> void:
	chronicle_filter = filter
	chronicle_page = 0
	audio.cue("page")
	render()

func set_chronicle_page(page: int) -> void:
	chronicle_page = clampi(page, 0, ChronicleView.page_count(self) - 1)
	audio.cue("page")
	render()

## A HUD button: opens its view, or closes it when it is already open (the map goes back to the place).
func toggle_view(view_id: String) -> void:
	if view != view_id:
		set_view(view_id)
	elif view_id == "map":
		set_view("place")
	else:
		close_overlay()

## Closes the panel or the scroll, back to the place or the map it was opened from.
func close_overlay() -> void:
	if view == "trade":
		trade = {"sell": {}, "buy": []}
	set_view(world_view)

## The open person's details and their record (查看).
func toggle_profile() -> void:
	profile_open = not profile_open
	render()

## The people drawer at the left edge of a place's scene.
func toggle_drawer() -> void:
	drawer_open = not drawer_open
	render()

func toggle_battle_record() -> void:
	battle_record_open = not battle_record_open
	battle_scout_open = false
	battle_secret_open = false
	render()

## 禁忌秘术, in the record's place.
func toggle_battle_secret() -> void:
	battle_secret_open = not battle_secret_open
	battle_scout_open = false
	battle_record_open = battle_secret_open
	render()

## 探查: the opponent's make-up, in the record's place (combat.gd scout).
func toggle_battle_scout() -> void:
	battle_scout_open = not battle_scout_open
	battle_secret_open = false
	battle_record_open = battle_scout_open
	render()

func set_arts_filter(element: String) -> void:
	arts_filter = element
	render()

func set_bag_filter(category: String) -> void:
	bag_filter = category
	render()

# --- 品级 colors ------------------------------------------------------------------------------------

## The color of an item's or a technique's 品级 (白、绿、蓝、紫、橙、红).
func grade_color(entry: Dictionary) -> Color:
	return session.content.rarity_color(session.content.rarity_of(entry))

## The grade's badge (白绿蓝紫橙红, each more ornate), for a button's icon or beside a name.
func grade_icon(entry: Dictionary) -> Texture2D:
	return ArtLibrary.ui_icon("grades/grade_%d" % session.content.rarity_of(entry))

## Gives a button a small icon at `side` pixels.
func with_icon(target: Button, icon: Texture2D, side: int = 20) -> Button:
	target.icon = icon
	target.add_theme_constant_override("icon_max_width", side)
	return target

## Colors a button's text the same in every state.
func tint(target: Button, color: Color) -> Button:
	for state: String in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color"]:
		target.add_theme_color_override(state, color)
	target.add_theme_color_override("font_disabled_color", Color(color, 0.5))
	return target

# --- The alchemy page (alchemy_view.gd) -------------------------------------------------------------

func open_forge() -> void:
	forge_plan = {}
	set_view("forge")

func open_alchemy() -> void:
	alchemy_plan = {}
	set_view("alchemy")

func choose_recipe(recipe_id: String) -> void:
	var fire := str(alchemy_plan.get("fire", "gentle"))
	alchemy_plan = session.alchemy_plan(recipe_id)
	alchemy_plan.fire = fire
	render()

## Changes one part of the brew being set out: "fire", "aid" or "furnace".
func set_alchemy(key: String, value: String) -> void:
	alchemy_plan[key] = value
	render()

## Lights the furnace; afterwards the 药引 and the talisman are chosen afresh from what is left.
func brew_now() -> void:
	var plan := alchemy_plan.duplicate(true)
	var pill_name := str(session.content.item(str(session.alchemy_odds(plan).pill)).get("name", ""))
	var mark: int = session.chronicle.added
	run(func() -> String: return session.brew(plan), true, false)
	var count := mini(int(session.chronicle.added) - mark, session.chronicle.entries.size())
	for entry: Dictionary in session.chronicle.entries.slice(-count) if count > 0 else []:
		if str(entry.id) in ["alchemy_done", "alchemy_fine", "alchemy_fail", "alchemy_burst"]:
			var result := str(entry.id).trim_prefix("alchemy_")
			var made := int(str(entry.args.get("loot", "")).get_slice(":", str(entry.args.get("loot", "")).count(":"))) if entry.args.has("loot") else 0
			await _rite(func(rite) -> void:
				rite.scene = RoomView.picture(self, "alchemy")
				await rite.play_brew(result, pill_name, made))
			break
	# The same herbs are set out again, the 药引 fitted afresh to what is left.
	alchemy_plan = plan
	if not str(plan.get("recipe", "")).is_empty():
		session.Alchemy.fit_guide(session, alchemy_plan)
	if not str(plan.get("aid", "")).is_empty() and session.item_count(str(plan.aid)) <= 0:
		alchemy_plan.aid = ""
	if session.Alchemy.furnace(session, alchemy_plan).item != str(plan.get("furnace", "")):
		alchemy_plan.furnace = str(session.Alchemy.furnace(session).item)
	render()

## Forges what is set out (forge_view.gd): hammer and sparks, then the piece.
func forge_now() -> void:
	var plan := forge_plan.duplicate(true)
	var mark: int = session.chronicle.added
	run(func() -> String: return session.forge_item(plan), true, false)
	var count := mini(int(session.chronicle.added) - mark, session.chronicle.entries.size())
	for entry: Dictionary in session.chronicle.entries.slice(-count) if count > 0 else []:
		if str(entry.id) == "forged":
			var item: Dictionary = session.content.item(str(entry.args.item))
			await _rite(func(rite) -> void:
				rite.scene = RoomView.picture(self, "forge")
				rite.struck.connect(func() -> void: audio.cue("impact_sword"))
				await rite.play_forge(str(item.get("name", "")), ArtLibrary.item_icon(session.content, item), session.content.rarity_color(session.content.rarity_of(item))))
			break

# --- The trading table (trade_view.gd): goods are laid out, and only 确定 trades them. --------------

func open_trade() -> void:
	trade = {"sell": {}, "buy": []}
	set_view("trade")

## 表白 to someone (courtship.gd): their three questions on a page of their own.
func open_confess(person_id: String) -> void:
	var reason: String = session.Courtship.confess_block(session, person_id)
	if not reason.is_empty():
		notice(reason)
		return
	confess_with = person_id
	confess_answers = [-1, -1, -1]
	set_view("confess")

## 论道 with someone (debate.gd): the topics first.
func open_debate(opponent_id: String) -> void:
	var reason: String = session.Debate.block(session, opponent_id)
	if not reason.is_empty():
		notice(reason)
		return
	debate_with = opponent_id
	debate_pick = -1
	set_view("debate")

## The trading table with a person (rapport.gd): their goods by key, what they pay for yours.
func open_npc_trade(person_id: String) -> void:
	var reason: String = session.Rapport.trade_block(session, person_id)
	if not reason.is_empty():
		notice(reason)
		return
	trade = {"sell": {}, "buy": [], "npc": person_id}
	set_view("trade")

## Lays one more of an item on the table to sell, or takes one back (`count` -1).
func stage_sale(item_id: String, count: int = 1) -> void:
	var laid := int(trade.sell.get(item_id, 0)) + count
	if laid <= 0:
		trade.sell.erase(item_id)
	else:
		trade.sell[item_id] = mini(laid, session.item_count(item_id))
	render()

## Lays a good on the table to buy (a good of the rotating stock only once), or takes it back.
func stage_purchase(item_id: String, add: bool = true) -> void:
	if add:
		trade.buy.append(item_id)
	else:
		trade.buy.erase(item_id)
	render()

## Sells and buys what is on the table, in that order, as the shop's own actions.
func confirm_trade() -> void:
	var sales: Dictionary = trade.sell.duplicate()
	var purchases: Array = trade.buy.duplicate()
	var person_id := str(trade.get("npc", ""))
	trade = {"sell": {}, "buy": []}
	if not person_id.is_empty():
		trade.npc = person_id
		run(func() -> String:
			var said: Array[String] = []
			for item_id: String in sales:
				said.append(session.deal_sell(person_id, item_id, int(sales[item_id])))
			for key: String in purchases:
				said.append(session.deal_buy(person_id, key))
			return " ".join(said), false)
		return
	run(func() -> String:
		var messages: Array[String] = []
		for item_id: String in sales:
			messages.append(session.sell(item_id, int(sales[item_id])))
		for item_id: String in purchases:
			messages.append(session.buy(item_id))
		return " ".join(messages), false)

# --- Retreat and breakthrough (retreat_view.gd) ----------------------------------------------------

## A retreat of `days`: the rules run it at once; the scroll then plays the days and the xp going by,
## input locked meanwhile. An event that cuts it short takes the screen afterwards.
func start_retreat(days: int) -> void:
	if presenting or not settled():
		return
	var before := _cue_state()
	var mark: int = session.chronicle.added
	var from_day := int(session.world.day)
	var from_xp := int(session.player.xp)
	var from_stones := int(session.player.stones)
	var from_letters: int = session.unread_letters()
	var held := GainsCard.snapshot(session)
	var opened: Array[String] = session.Unlocks.opened(session)
	_years_due = true
	presenting = true
	var from_mind := int(session.player.mind)
	var message: String = session.cultivate(days, retreat_door)
	if int(session.world.day) > from_day:
		retreat_result = "上次出关 · %s\n实际闭关 %s，修为 %+d，灵石 %+d；心境 %d，心神收益 %d%%。新增未读传音 %d，详细消息见「任务 · 消息」。" % [session.time_name(), Calendar.duration_text(int(session.world.day) - from_day), int(session.player.xp) - from_xp, int(session.player.stones) - from_stones, int(session.player.mind), session.retreat_efficiency(), maxi(0, session.unread_letters() - from_letters)]
		retreat_result += "\n" + preload("res://scripts/ui/experience_text.gd").next_step(session)
	retreat_playback = {"from_day": from_day, "to_day": int(session.world.day), "from_xp": from_xp, "to_xp": int(session.player.xp)}
	render()
	_lock_buttons(self)
	# The figure meditates over the whole screen while the days and the xp go by.
	var to_day := int(session.world.day)
	var to_xp := int(session.player.xp)
	var goal: int = StatusView.xp_goal(session)
	await _rite(func(rite) -> void: await rite.play_retreat(from_day, to_day, from_xp, to_xp, goal))
	retreat_playback = {}
	presenting = false
	_unlock_buttons()
	_stage_story(mark)
	_cue_changes(before)
	render()
	notice(message + (" 自动存档失败：" + autosave_error if not autosave_error.is_empty() else ""))
	_tell_years(from_day, from_xp, from_mind, GainsCard.gains(session, held), opened)

## 领悟 on the retreat scroll (a 玉简, a layer, the lineage): the rules study it at once; the figure then
## sits with the slip glowing while the days go by, input locked meanwhile.
func start_insight(study: Callable, studied: String) -> void:
	if presenting or not settled():
		return
	var before := _cue_state()
	var mark: int = session.chronicle.added
	var from_day := int(session.world.day)
	var from_xp := int(session.player.xp)
	var held := GainsCard.snapshot(session)
	var opened: Array[String] = session.Unlocks.opened(session)
	_years_due = true
	presenting = true
	var from_mind := int(session.player.mind)
	var message: String = session.behind_door(study, studied)
	var to_day := int(session.world.day)
	if to_day > from_day:
		retreat_result = "上次领悟 · %s\n%s" % [session.time_name(), message]
		retreat_playback = {"from_day": from_day, "to_day": to_day, "from_xp": from_xp, "to_xp": int(session.player.xp)}
		render()
		_lock_buttons(self)
		await _rite(func(rite) -> void: await rite.play_insight(from_day, to_day, studied))
		retreat_playback = {}
	presenting = false
	_unlock_buttons()
	_stage_story(mark)
	_cue_changes(before)
	render()
	notice(message + (" 自动存档失败：" + autosave_error if not autosave_error.is_empty() else ""))
	_tell_years(from_day, from_xp, from_mind, GainsCard.gains(session, held), opened)

## A season or more behind the door is told as a painted scroll; what was gained shows once it is rolled up.
func _tell_years(from_day: int, from_xp: int, from_mind: int, gained: Array[Dictionary], opened: Array[String]) -> void:
	if session.last_retreat.is_empty() or not session.ended.is_empty() or int(session.world.day) - from_day < int(session.content.seclusion_data.least_days):
		_tell_after_years(gained, opened)
		return
	years_scroll = YearsScroll.show_for(self, session.last_retreat, {"xp": [from_xp, int(session.player.xp)], "mind": [from_mind, int(session.player.mind)]})
	years_scroll.tree_exiting.connect(func() -> void:
		if is_inside_tree():
			_tell_after_years.call_deferred(gained, opened))

func _tell_after_years(gained: Array[Dictionary], opened: Array[String]) -> void:
	_years_due = false
	_tell_rise()
	GainsCard.show(self, gained, _news(opened))

## What has opened since `opened` and was not told of yet.
func _news(opened: Array[String]) -> Array[Dictionary]:
	var known := opened.duplicate()
	known.append_array(_doors_told)
	var news: Array[Dictionary] = session.Unlocks.news(session, known) if session.battle.is_empty() else ([] as Array[Dictionary])
	if session.battle.is_empty():
		_doors_told.assign(session.Unlocks.opened(session))
	return news

## Tells a sub-stage reached since the last look, once nothing else holds the screen. Another life (a new
## game, a save read) starts the watch afresh.
func _tell_rise() -> void:
	if not is_same(session.player, _rise_life):
		_rise_life = session.player
		_doors_told = []
		RiseCard.close(self)
		GainsCard.close(self)
	elif session.chronicle.added > _rise_mark:
		if presenting or _years_due or not dream.is_empty() or not settled() or not story.is_empty() or not ceremony.is_empty() or session.stage() != null:
			return
		var count := mini(int(session.chronicle.added) - _rise_mark, session.chronicle.entries.size())
		if session.chronicle.entries.slice(-count).any(func(entry: Dictionary) -> bool: return entry.id == "stage_up"):
			RiseCard.show_for(self, _rise_from, _news(_doors_from))
	_rise_mark = session.chronicle.added
	_rise_from = RiseCard.measure(session)
	_doors_from = session.Unlocks.opened(session)

## Breaking through: the rules decide; the outcome — a realm reached with its grade, or a failure — is
## shown in its own screen until 确定. Should 心魔 come first, the event screen takes its choice and the
## outcome follows it (choose).
func start_breakthrough() -> void:
	if presenting or not settled():
		return
	var plan: Dictionary = RetreatView.plan_of(self)
	var mark: int = session.chronicle.added
	var before := _breakthrough_before()
	run(func() -> String: return session.breakthrough(plan), true, false)
	await _breakthrough_rite(mark)
	_breakthrough_outcome(mark, before)

## Plays the breakthrough among the entries added since `mark`: the gathering, then the realm reached,
## the failure, or 心魔 rising.
func _breakthrough_rite(mark: int) -> void:
	var count := mini(int(session.chronicle.added) - mark, session.chronicle.entries.size())
	for entry: Dictionary in session.chronicle.entries.slice(-count) if count > 0 else []:
		match str(entry.id):
			"breakthrough":
				var core: Dictionary = session.core_grade()
				var grade: Dictionary = session.foundation_grade()
				var realm_name: String = str(session.content.realm(int(session.player.realm)).name)
				var nascent: Dictionary = session.nascent_grade()
				var grade_name: String = ("元婴 · " + str(nascent.name)) if not nascent.is_empty() else (("金丹 · " + str(core.name)) if not core.is_empty() else ("根基 · " + str(grade.name) if not grade.is_empty() else ""))
				var laid := DantianArt.GOLD if int(session.player.realm) != 1 else DantianArt.grade_color(int(entry.args.get("grade", -1)))
				await _rite(func(rite) -> void: await _breaking(rite, laid).play_breakthrough("success", realm_name, grade_name))
				return
			"breakthrough_failed":
				await _rite(func(rite) -> void: await _breaking(rite).play_breakthrough("failure"))
				return
			"heart_demon":
				await _rite(func(rite) -> void: await _breaking(rite).play_breakthrough("demon"))
				return

## A breakthrough is seen in the room of the retreat, the 丹田 as full as the stage left it.
func _breaking(rite, laid: Color = DantianArt.GOLD):
	rite.scene = RoomView.picture(self, "retreat")
	rite.vessel = _vessel
	rite.tint = laid
	return rite

## A staged moment over the whole screen (presentation/rite.gd), input locked meanwhile.
func _rite(play: Callable) -> void:
	var was_presenting := presenting
	presenting = true
	if not was_presenting:
		_lock_buttons(self)
	var rite = Rite.new()
	# The retreat is seen in the place itself, and the qi takes the colours of the spirit roots.
	rite.scene = backdrop.texture if backdrop.visible else null
	for element: Variant in session.player.get("roots", []):
		rite.colors.append(Color(str(session.content.technique_data.elements.get(str(element), {}).get("color", "#8fd0c4"))))
	add_child(rite)
	await play.call(rite)
	rite.queue_free()
	presenting = was_presenting
	if not was_presenting:
		_unlock_buttons()

## The xp a failure would eat into: what the stage under way was begun with.
func _xp_staked() -> int:
	for stage: Dictionary in [session.founding, session.forming, session.nascent]:
		if int(stage.get("xp", 0)) > 0:
			return int(stage.xp)
	return int(session.player.xp)

func _breakthrough_before() -> Dictionary:
	return {"max_hp": int(session.player.max_hp), "max_qi": int(session.player.max_qi), "lifespan": session.lifespan(), "xp": _xp_staked(), "opened": session.Unlocks.opened(session)}

## Stages the outcome of a breakthrough among the entries added since `mark`, if there is one.
func _breakthrough_outcome(mark: int, before: Dictionary) -> void:
	if not session.ended.is_empty():
		return
	var count := mini(int(session.chronicle.added) - mark, session.chronicle.entries.size())
	for entry: Dictionary in session.chronicle.entries.slice(-count) if count > 0 else []:
		if entry.id == "breakthrough":
			breakthrough_plan = {}
			ceremony = {"realm": int(session.player.realm), "before": before, "grade": int(entry.args.get("grade", -1)), "news": _news(before.opened)}
		elif entry.id == "breakthrough_failed":
			breakthrough_plan = {}
			ceremony = {"failed": true, "before": before, "text": session.chronicle.format(entry, session.content)}
	if not ceremony.is_empty():
		story = {}
		render()

func close_ceremony() -> void:
	ceremony = {}
	set_view("place")

func select_spot(spot_id: String) -> void:
	selected_spot = spot_id
	audio.cue("page")
	render()

## Whether a spot or a person is open over the place's scene.
func place_popup_open() -> bool:
	if view != "place":
		return false
	if not selected_npc.is_empty():
		return true
	return session.content.locations[session.player.location].spots.any(func(spot: Dictionary) -> bool: return spot.id == selected_spot and session.spot_open(spot))

## Closes the spot or the person open over the scene.
func close_spot() -> void:
	selected_spot = ""
	selected_npc = ""
	dialogue = {}
	audio.cue("page")
	render()

func open_person(person_id: String) -> void:
	if presenting:
		return
	if person_id != str(dialogue.get("npc", "")):
		dialogue = {}
	if person_id != selected_npc:
		profile_open = false
	selected_npc = person_id
	view = "place"
	audio.cue("page")
	render()

func close_person() -> void:
	selected_npc = ""
	dialogue = {}
	render()

## On to the scene's next line, or past them all to its choice.
func scene_on() -> void:
	var was := _telling_art()
	var top := window.offset_top
	scene_step += 1
	audio.cue("page")
	render()
	if not _telling_scene():
		_unroll(top)
	# Moved elsewhere by a line of the scene: the new picture comes up out of the dark.
	if motion_enabled and _telling_art() != was:
		backdrop.modulate = Color(0.06, 0.08, 0.12)
		create_tween().tween_property(backdrop, "modulate", Color.WHITE, 0.7)

func scene_skip() -> void:
	var top := window.offset_top
	scene_step = scene_lines().size()
	render()
	_unroll(top)

## The lines played out before what is on the scroll is told to its end: those of a moment that needed no choice
## (_stage_story), else the pending event's.
func scene_lines() -> Array:
	return story.get("beats", []) if not story.is_empty() else session.Events.scene(session)

func _telling_scene() -> bool:
	return ceremony.is_empty() and session.ended.is_empty() and scene_step < scene_lines().size()

func close_story() -> void:
	# Several moments of one long absence are told one after another.
	var waiting: Array = story.get("next", [])
	story = {}
	if not waiting.is_empty():
		story = waiting[0]
		story.next = waiting.slice(1)
	audio.cue("page")
	if not dream.is_empty():
		_dream_on()
		return
	render()

## Turns the map to another region's page.
func set_map_region(region_id: String) -> void:
	map_region = region_id
	audio.cue("page")
	render()

func select_map_target(location_id: String) -> void:
	map_target = location_id
	audio.cue("page")
	render()

## The map with a place already chosen on it (a goal's 去那里).
func map_to(location_id: String) -> void:
	map_target = location_id
	set_view("map")
	map_region = str(session.content.region_of(location_id))
	render()

func depart(location_id: String) -> void:
	await _travel(func() -> String: return session.travel(location_id, map_route_mode))

## Resumes a journey cut short on the road, walking the rest on the map.
func continue_journey() -> void:
	await _travel(session.continue_journey)

## A journey: the rules walk it at once; the map then plays it back leg by leg with the date moving,
## input locked meanwhile. Arriving enters the place; an encounter or an event on the way takes the
## screen, and afterwards the map is back with the journey to continue.
func _travel(action: Callable) -> void:
	if presenting or not settled():
		return
	view = "map"
	render()
	var before := _cue_state()
	var mark: int = session.chronicle.added
	var start: String = session.player.location
	var day := int(session.world.day)
	var held := GainsCard.snapshot(session)
	var opened: Array[String] = session.Unlocks.opened(session)
	presenting = true
	_lock_buttons(self)
	audio.cue("depart")
	var message: String = action.call()
	# The legs walked, in order, from the chronicle's travel entries the journey added.
	var legs: Array[Dictionary] = []
	var count := mini(int(session.chronicle.added) - mark, session.chronicle.entries.size())
	var walked: Array[Dictionary] = []
	if count > 0:
		walked = session.chronicle.entries.slice(-count)
	for entry: Dictionary in walked:
		if entry.id == "travel":
			legs.append({"to": str(entry.args.location), "from_day": day, "day": int(entry.day), "days": int(entry.day) - day, "fly": bool(entry.args.get("fly", false))})
			day = int(entry.day)
	if not legs.is_empty():
		await world_map.walk(start, legs, func(index: int, progress: float) -> void:
			clock_label.text = Calendar.date_text(int(lerpf(int(legs[index].from_day), int(legs[index].day), progress))))
	presenting = false
	_unlock_buttons()
	if session.player.journey.is_empty() and settled() and session.player.location != start:
		view = "place"
	_stage_story(mark)
	_cue_changes(before)
	render()
	notice(message + (" 自动存档失败：" + autosave_error if not autosave_error.is_empty() else ""))
	GainsCard.show(self, GainsCard.gains(session, held), _news(opened))

## True when nothing (a duel, an event or the end of a life) holds the player in place.
func settled() -> bool:
	return session.battle.is_empty() and session.pending_event.is_empty() and session.ended.is_empty()

func _update_audio() -> void:
	if not session.ended.is_empty():
		audio.play_music("ending")
	elif not session.battle.is_empty():
		audio.play_music("battle")
	elif not session.pending_event.is_empty() or session.stage() != null:
		audio.play_music("event")
	elif view == "map":
		audio.play_music("map")
	else:
		audio.play_music(session.player.location)
	# At a furnace one hears the furnace; behind the door of a retreat the place is a long way off.
	var screen := current_screen()
	if screen in ["alchemy", "forge"]:
		audio.play_ambience("furnace")
	else:
		audio.play_ambience(session.player.location, -12.0 if screen == "retreat" else 0.0)

func _open_settings() -> void:
	Settings.open(self)

## Puts the bound keys into the labels that name them.
func refresh_key_labels() -> void:
	if is_instance_valid(save_button):
		save_button.text = "保存 " + Settings.key_name(self, "save")
	if is_instance_valid(load_button):
		load_button.text = "读取 " + Settings.key_name(self, "load")
	if started and not presenting:
		render()

# --- Actions -----------------------------------------------------------------------------------------

func choose(choice_id: String) -> void:
	var mark: int = session.chronicle.added
	var before := _breakthrough_before()
	run(func() -> String: return session.choose_event(choice_id), true, str(session.pending_event.get("id", "")) != "heart_demon")
	await _breakthrough_rite(mark)
	_breakthrough_outcome(mark, before)

# --- 筑基, 结丹 and 结婴 (founding_view.gd, forming_view.gd, nascent_view.gd) ------------------------
# The stage under way answers for itself (session.stage(): founding.gd, forming.gd, nascent.gd or
# deifying.gd).

## Picks a 秘术 or the pearl; picked again, the next way of paying for it.
func forming_select(art_id: String) -> void:
	var stage: Variant = session.stage()
	if presenting or stage == null or not stage.block(session, art_id).is_empty():
		return
	var cycle := forming_selection == art_id
	forming_payment = stage.plan(session, art_id, cycle, forming_payment)
	forming_selection = art_id
	audio.cue("page")
	render()

## A qi clicked in the 丹田: into the payment when something is picked, else let go.
func forming_orb(element: String) -> void:
	var stage: Variant = session.stage()
	if presenting or stage == null:
		return
	if forming_selection.is_empty():
		forming_run(func() -> String: return stage.discard(session, element))
		return
	var needed: int = session.Combat._orbs_in(stage.cost_of(session, forming_selection))
	if stage.state(session).orbs.count(element) <= forming_payment.count(element):
		return
	if forming_payment.size() >= needed:
		notice("先点击已配的灵气退回，再配入新的灵气。")
		return
	forming_payment.append(element)
	render()

func forming_unreserve(element: String) -> void:
	if presenting or not element in forming_payment:
		return
	forming_payment.erase(element)
	render()

func forming_cancel() -> void:
	forming_selection = ""
	forming_payment = []
	render()

func forming_confirm() -> void:
	var stage: Variant = session.stage()
	if presenting or stage == null or forming_selection.is_empty():
		return
	var art_id := forming_selection
	var payment := forming_payment.duplicate()
	forming_run(func() -> String: return stage.cast(session, art_id, payment))

func forming_end() -> void:
	var stage: Variant = session.stage()
	if stage != null:
		forming_run(func() -> String: return stage.end_round(session))

func forming_auto() -> void:
	var stage: Variant = session.stage()
	if stage != null:
		forming_run(func() -> String: return stage.auto(session))

## 结婴: lets qi go until `keep` are left, as a 念 asks.
func forming_release(keep: int) -> void:
	if not session.nascent.is_empty():
		forming_run(func() -> String: return session.Nascent.release_to(session, keep))

## Runs a step of the stage; when the stage closes, its outcome is staged as a breakthrough's is (a
## failure, or the 天劫's duel that follows).
func forming_run(action: Callable) -> void:
	if presenting or session.stage() == null:
		return
	var mark: int = session.chronicle.added
	var before := _breakthrough_before()
	_vessel = clampf(float(session.founding.liquid) / 175.0, 0.0, 1.0) if not session.founding.is_empty() else 0.55
	forming_selection = ""
	forming_payment = []
	run(action, false)
	if session.stage() == null:
		await _breakthrough_rite(mark)
		_breakthrough_outcome(mark, before)
	render()

func skill(skill_id: String) -> void:
	if presenting or session.battle.is_empty() or battle_discarding:
		return
	var art: Dictionary = session.held_technique(skill_id)
	if art.is_empty() or skill_id not in session.active_skills() or not session.Combat.affordable(session.battle.orbs, art.cost):
		return
	var payment: Array = session.Combat.payment_plan(session, skill_id, battle_selection == skill_id, battle_payment)
	battle_selection = skill_id
	battle_payment = payment
	presenting = true
	await battle_dock.set_payment(skill_id, payment)
	presenting = false
	battle_dock.refresh()

func cancel_battle_selection() -> void:
	if presenting:
		return
	battle_selection = ""
	battle_payment = []
	battle_discarding = false
	presenting = true
	if is_instance_valid(battle_dock):
		await battle_dock.set_payment("", [])
	presenting = false
	if is_instance_valid(battle_dock):
		battle_dock.refresh()

func confirm_battle_selection() -> void:
	if presenting or session.battle.is_empty():
		return
	if not battle_selection.is_empty():
		if not session.Combat.payment_valid(session.battle.orbs, session.held_technique(battle_selection).cost, battle_payment):
			notice("配气不符，请调整后确认。")
			return
		await battle_action("confirm")
	else:
		await battle_action("end_turn")

func battle_unreserve(element: String) -> void:
	if presenting or battle_selection.is_empty() or not element in battle_payment:
		return
	battle_payment.erase(element)
	presenting = true
	await battle_dock.set_payment(battle_selection, battle_payment)
	presenting = false
	battle_dock.refresh()

func battle_orb(element: String, batch: bool = false) -> void:
	if presenting or session.battle.is_empty():
		return
	if not battle_selection.is_empty():
		if session.battle.orbs.count(element) <= battle_payment.count(element):
			return
		var required: int = session.Combat._orbs_in(session.held_technique(battle_selection).cost)
		if battle_payment.size() >= required:
			notice("先点击中央灵气退回，再配入新的灵气。")
			return
		battle_payment.append(element)
		presenting = true
		await battle_dock.set_payment(battle_selection, battle_payment)
		presenting = false
		battle_dock.refresh()
	elif battle_discarding:
		var count: int = mini(session.battle.orbs.count(element), session.Combat.over_cap(session)) if batch else mini(1, session.Combat.over_cap(session))
		for index: int in count:
			await battle_action("discard:" + element)

func toggle_battle_more() -> void:
	if presenting:
		return
	battle_more_open = not battle_more_open
	render()

## A duel turn: the input stays locked while the stage plays the turn's events.
func battle_action(action: String) -> void:
	if presenting or session.battle.is_empty():
		return
	# Asked a second time, the most plentiful are let go without choosing.
	var let_go: bool = battle_discarding
	if action == "end_turn" and session.Combat.over_cap(session) > 0 and not let_go:
		if not battle_selection.is_empty():
			await cancel_battle_selection()
		battle_discarding = true
		battle_dock.refresh()
		notice("灵气只能留 %d 颗：点选要散去的，或再按一次{end_turn}，散去最富余的。".format(Settings.key_hints(self)) % session.Combat.hand_cap(session))
		return
	if action.begins_with("discard:") and (not battle_discarding or session.Combat.over_cap(session) <= 0):
		return
	if action != "confirm" and not battle_selection.is_empty():
		await cancel_battle_selection()
	presenting = true
	_lock_buttons(self)
	var held := GainsCard.snapshot(session)
	var opened: Array[String] = session.Unlocks.opened(session)
	var message: String
	# The player chooses what qi to let go (散去) before the turn ends; quick duels let it go themselves.
	if action == "confirm":
		message = session.use_skill(battle_selection, battle_payment)
	elif action == "end_turn":
		message = session.end_turn(let_go)
	elif action == "quick":
		message = session.quick_duel()
	elif action.begins_with("discard:"):
		message = session.discard_orb(action.trim_prefix("discard:"))
	elif action.begins_with("pill:"):
		message = session.take_duel_pill(action.trim_prefix("pill:"))
	elif action.begins_with("aid:"):
		message = session.call_aid(action.trim_prefix("aid:"))
	elif action == "flee":
		message = session.flee()
	elif action == "release":
		message = session.Combat.release(session)
	elif action == "array":
		message = session.Combat.lay_array(session)
	elif action == "drive_array":
		message = session.Combat.drive_array(session)
	elif action == "domain":
		message = session.Combat.open_domain(session)
	elif action.begins_with("secret:"):
		message = session.Combat.use_secret(session, action.trim_prefix("secret:"))
	elif action.begins_with("spell:"):
		message = session.cast_spell(action.trim_prefix("spell:"))
	elif action.begins_with("target:"):
		message = session.set_target(int(action.trim_prefix("target:")))
	else:
		message = session.use_skill(action)
	var events: Array[Dictionary] = session.combat_events.duplicate(true)
	if action == "quick":
		# Quick resolution skips intermediate turns; only the final outcome belongs to this screen.
		events = events.filter(func(event: Dictionary) -> bool: return event.type == "end")
	if is_instance_valid(battle_stage) and not events.is_empty():
		await battle_stage.play(events)
	for event: Dictionary in events:
		if event.get("type") == "end" and event.get("result") in ["win", "lose"]:
			audio.cue("victory" if event.result == "win" else "defeat")
	battle_selection = ""
	battle_payment = []
	if action == "end_turn" or session.battle.is_empty():
		battle_discarding = false
	presenting = false
	_unlock_buttons()
	render()
	notice(message + (" 自动存档失败：" + autosave_error if not autosave_error.is_empty() else ""))
	if dream == "duel" and session.battle.is_empty():
		dream = "after"
		_dream_page(session.Prologue.data(session.content)["won" if session.dream_won else "lost"], true)
		return
	# Show the spoils after the authoritative duel ends.
	if session.battle.is_empty():
		GainsCard.show(self, GainsCard.gains(session, held), _news(opened))

func _unlock_buttons() -> void:
	for entry: Dictionary in locked_buttons:
		if is_instance_valid(entry.button):
			entry.button.disabled = entry.disabled
	locked_buttons.clear()

func _lock_buttons(node: Node) -> void:
	for child: Node in node.get_children():
		if child is Button:
			locked_buttons.append({"button": child, "disabled": child.disabled})
			child.disabled = true
		_lock_buttons(child)

## Runs a session action (ignored while a duel turn is playing) and shows its text.
## `announce` shows what the action brought in the 获得 card; trades and sales, chosen item by item,
## leave it out.
## Days that go by with it are seen going by (`passing`), unless a moment of its own is staged for it.
func run(callback: Callable, announce: bool = true, passing: bool = true) -> void:
	if presenting:
		return
	var from_day := int(session.world.get("day", 0))
	var stood := str(session.player.get("location", ""))
	var before := _cue_state()
	var held := GainsCard.snapshot(session)
	var opened: Array[String] = session.Unlocks.opened(session)
	var mark: int = session.chronicle.added
	var message: String = callback.call()
	_stage_story(mark)
	_cue_changes(before)
	notice(message + (" 自动存档失败：" + autosave_error if not autosave_error.is_empty() else ""))
	_tell_rise()
	if announce:
		GainsCard.show(self, GainsCard.gains(session, held), _news(opened))
	var gone := int(session.world.get("day", 0)) - from_day
	if announce and passing and gone >= PASSING_LEAST and gone <= 400 and current_screen() in ["place", "full"] and session.ended.is_empty() and session.stage() == null and stood == str(session.player.get("location", "")):
		_pass_days(from_day, from_day + gone)

const PASSING_LEAST := 3

## Waiting, resting, gathering: the days are seen to go by over whatever came of them.
func _pass_days(from_day: int, to_day: int) -> void:
	await _rite(func(rite) -> void:
		rite.scene = ArtLibrary.texture(ArtLibrary.fullscreen_location_path(str(session.player.location)))
		await rite.play_passing(from_day, to_day))

## Picks out of an action's new chronicle entries what the centre panel should stage: an illustrated
## moment that needed no choice (the serpent breaking out), a storyline's words or a 传音 (told in a
## screen of their own until 继续), or the words just exchanged with the open person. Only
## presentation; the session knows nothing of it.
func _stage_story(mark: int) -> void:
	var count := mini(int(session.chronicle.added) - mark, session.chronicle.entries.size())
	if count <= 0:
		return
	var lines: Array[String] = []
	var told: Array[String] = []
	var told_title := ""
	var told_speaker := ""
	var staged := false
	var moments: Array[Dictionary] = []
	for entry: Dictionary in session.chronicle.entries.slice(-count):
		var args: Dictionary = entry.args
		if entry.id == "event" and args.get("part", "") == "chronicle":
			var definition: Dictionary = session.content.events.get(str(args.event), {})
			if definition.has("scene"):
				var beats: Array = definition.scene.filter(func(beat: Dictionary) -> bool: return session.Events.all_met(session, beat.get("conditions", [])))
				moments.append({"event": str(args.event), "title": str(definition.get("title", "")), "text": str(definition.text), "said": session.chronicle.format(entry, session.content), "beats": beats, "mark": mark + moments.size()})
			elif not staged and not ArtLibrary.event_art(str(args.event)).is_empty() and not definition.has("choices"):
				story = {"event": str(args.event), "title": str(definition.get("title", "")), "text": session.chronicle.format(entry, session.content), "mark": mark}
				staged = true
		elif entry.id == "event" and args.get("part", "") == "word":
			if told_title.is_empty():
				told_title = "口信"
			told.append(session.chronicle.format(entry, session.content))
		elif entry.id in ["story", "letter"]:
			if told_title.is_empty():
				told_title = "传音" if entry.id == "letter" and not args.has("story") else str(session.content.storylines.get(str(args.get("story", "")), {}).get("title", "传音"))
			if told_speaker.is_empty():
				var definition: Dictionary = session.content.storylines.get(str(args.get("story", "")), {})
				var step: Dictionary = {}
				for candidate: Dictionary in definition.get("steps", []):
					if str(candidate.id) == str(args.get("step", "")):
						step = candidate
				told_speaker = str(args.get("npc", step.get("speaker", definition.get("giver", ""))))
			told.append(session.chronicle.format(entry, session.content))
		elif entry.id in ["talk", "gift", "npc", "help"] and not selected_npc.is_empty() and str(args.get("npc", "")) == selected_npc:
			lines.append(session.chronicle.format(entry, session.content))
	if not lines.is_empty():
		dialogue = {"npc": selected_npc, "lines": lines, "mark": mark}
	if not told.is_empty():
		if staged:
			story.text = str(story.text) + "\n\n" + "\n\n".join(told)
		else:
			story = {"event": "", "title": told_title, "text": "\n\n".join(told), "mark": mark, "speaker": told_speaker}
			staged = true
	# Played out line by line first, and then the rest.
	if not moments.is_empty():
		if staged:
			moments.append(story)
		story = moments[0]
		story.next = moments.slice(1)
		staged = true
	if staged or not lines.is_empty():
		render()

## A small snapshot of what the player would hear change.
func _cue_state() -> Dictionary:
	return {"location": session.player.get("location", ""), "pending": session.pending_event.duplicate(), "realm": int(session.player.get("realm", 0)), "ended": not session.ended.is_empty(), "battle": not session.battle.is_empty(),
		"stones": int(session.player.get("stones", 0)), "held": _held(), "layers": _layers_known()}

## How much there is in the bag, and how many layers of how many arts are known: what a small sound goes with.
func _held() -> int:
	var count := 0
	for item_id: String in session.player.get("items", {}):
		count += int(session.player.items[item_id])
	return count

func _layers_known() -> int:
	var count := 0
	for technique_id: String in session.player.get("layers", {}):
		count += int(session.player.layers[technique_id].get("layer", 0))
	return count

func _cue_changes(before: Dictionary) -> void:
	var after := _cue_state()
	if after.ended and not before.ended:
		audio.cue("ending")
	elif after.realm > before.realm:
		audio.cue("breakthrough")
	elif not after.pending.is_empty() and after.pending != before.pending:
		audio.cue("event")
	elif after.battle and not before.battle:
		audio.cue("prepare")
		# A quicker opponent has already struck (遁速): its opening plays on the stage once it is up.
		_play_opening.call_deferred()
	elif after.location != before.location:
		audio.cue("arrive")
	elif not before.pending.is_empty() and after.pending.is_empty():
		audio.cue("choice")
	# The small things of a day, under everything above.
	elif after.layers > before.layers:
		audio.cue("learn")
	elif after.stones != before.stones:
		audio.cue("stones")
	elif after.held > before.held:
		audio.cue("gather")

## The opening of a duel the opponent led, played on the stage with input locked.
func _play_opening() -> void:
	var events: Array[Dictionary] = session.combat_events.duplicate(true)
	if presenting or events.is_empty() or not is_instance_valid(battle_stage):
		return
	presenting = true
	_lock_buttons(self)
	if is_instance_valid(battle_dock):
		# The snapshot already contains the opening hand; replay starts from before its draws.
		var reverse_events := events.duplicate()
		reverse_events.reverse()
		for event: Dictionary in reverse_events:
			if not event.get("type") in ["draw", "spend", "discard"]:
				continue
			if event.get("actor", "player") == "player":
				for element: String in event.orbs:
					if event.type == "draw":
						battle_dock.held.erase(element)
					else:
						battle_dock.held.append(element)
			else:
				battle_stage.enemy_qi += event.orbs.size() * (-1 if event.type == "draw" else 1)
		battle_dock.refresh()
	await battle_stage.play(events)
	presenting = false
	_unlock_buttons()
	render()

func notice(message: String) -> void:
	# What the scroll below is telling, now or on a later page, is not told up here as well.
	for told: String in "\n\n".join(([story] + story.get("next", [])).map(func(moment: Dictionary) -> String: return str(moment.get("text", "")) + "\n\n" + str(moment.get("said", "")))).split("\n\n", false):
		if told.length() > 12:
			message = message.replace(told, "")
	while message.contains("  "):
		message = message.replace("  ", " ")
	Hud.notice(self, preload("res://scripts/ui/experience_text.gd").notice(session, message))

func _on_changed() -> void:
	# Finishing the 入世 opening once lets later journeys skip it.
	if started and not intro_finished_once and session.story_state(str(session.content.rules.opening.story)) == "done":
		intro_finished_once = true
		Guide.save_state(self)
	if not presenting:
		render()
	# A 死斗 just begun: its 劫前 save, once.
	if started and bool(session.battle.get("deadly", false)):
		var key := "%d:%s:%s" % [int(session.world.day), str(session.battle.enemy_id), str(session.battle.get("title", ""))]
		if key != trial_saved_for and int(session.battle.get("turn", 1)) == 1:
			trial_saved_for = key
			if not trial_store.save_game(session):
				notice(trial_store.last_error)
	# A choice that would end the life: its 抉择前 save, once, before it is made.
	if started and session.Events.final_pending(session):
		var choice_key := "%d:%s" % [int(session.world.day), str(session.pending_event.id)]
		if choice_key != choice_saved_for:
			choice_saved_for = choice_key
			if not choice_store.save_game(session):
				notice(choice_store.last_error)
	if started and autosave_enabled and dream.is_empty():
		autosave_error = "" if auto_store.save_game(session) else auto_store.last_error
	else:
		autosave_error = ""

# --- Saving, loading and new journeys ------------------------------------------------------------

func _save_manual() -> void:
	if not started or presenting:
		return
	if not dream.is_empty():
		notice("梦里存不了档。醒来再说。")
		return
	if manual_store.save_game(session, true):
		if is_instance_valid(load_button):
			load_button.disabled = false
		notice("手动存档已保存。可以按 %s 回到这个时刻。" % Settings.key_name(self, "load"))
	else:
		notice(manual_store.last_error)

func _load_manual() -> void:
	if not started or presenting:
		return
	battle_selection = ""
	battle_payment = []
	battle_discarding = false
	story = {}
	dialogue = {}
	if manual_store.load_game(session):
		dream = ""
		dream_pages = []
		retreat_result = ""
		tracked_goal = ""
		notice("已读取手动存档。")
	else:
		notice(manual_store.last_error)

## Back to the start of the 死斗 that ended the life.
func load_trial() -> void:
	if not started or presenting:
		return
	battle_selection = ""
	battle_payment = []
	battle_discarding = false
	story = {}
	dialogue = {}
	if trial_store.load_game(session):
		retreat_result = ""
		tracked_goal = ""
		notice("已读取劫前存档：回到这场死斗开打之时。")
	else:
		notice(trial_store.last_error)

## Back to just before the choice that ended the life.
func load_choice() -> void:
	if not started or presenting:
		return
	story = {}
	dialogue = {}
	if choice_store.load_game(session):
		retreat_result = ""
		tracked_goal = ""
		notice("已读取抉择前存档：回到这个抉择之前。")
	else:
		notice(choice_store.last_error)

func _ask_new_game() -> void:
	if presenting:
		return
	new_game_dialog.dialog_text = "新旅程会替换自动存档。手动存档将保留，直到你再次手动保存。" if autosave_enabled else "自动存档已关闭：新旅程只在你手动保存后才会留下存档，手动存档在此之前保留。"
	new_game_dialog.popup_centered(Vector2i(520, 180))

func _show_welcome() -> void:
	if presenting:
		return
	if is_instance_valid(welcome_layer):
		return
	WelcomeScreen.build(self)

func close_welcome() -> void:
	remove_child(welcome_layer)
	welcome_layer.queue_free()
	welcome_layer = null

## Off from the start screen: the 序章's dream first, unless the opening is skipped.
func embark() -> void:
	if presenting:
		return
	if is_instance_valid(skip_intro) and skip_intro.button_pressed:
		begin()
		return
	dream_name = name_input.text
	close_welcome()
	# Marked before anything changes: a dream must never reach the auto-save (_on_changed).
	dream = "before"
	started = true
	dialogue = {}
	tip_page = {}
	view = "place"
	session.Prologue.enter(session)
	dream_pages = session.Prologue.data(session.content).before.duplicate()
	_dream_on()

## The dream's next moment: a page, the duel on the bridge, how it ended, then waking.
func _dream_on() -> void:
	if not dream_pages.is_empty():
		_dream_page(dream_pages.pop_front(), true)
		return
	if dream == "before":
		dream = "duel"
		session.Prologue.fight(session)
		render()
		_play_opening.call_deferred()
		notice(str(session.Prologue.data(session.content).hint))
	else:
		wake()

func _dream_page(page: Dictionary, asleep: bool) -> void:
	story = {"event": "", "title": page.title, "text": page.text, "art": page.art, "mark": page.hash(), "dream": asleep}
	render()

## Awake at the inn: the journey itself, opening on the last page of the dream.
func wake() -> void:
	var page: Dictionary = session.Prologue.data(session.content).wake
	story = {}
	begin()
	_dream_page(page, false)

func begin() -> void:
	retreat_result = ""
	tracked_goal = ""
	people_filter = "all"
	# Out of the dream there is no start screen any more: its name was kept.
	var character_name := dream_name
	if is_instance_valid(welcome_layer):
		character_name = name_input.text
		close_welcome()
	dream = ""
	dream_pages = []
	started = true
	story = {}
	dialogue = {}
	tip_page = {}
	var skipped := is_instance_valid(skip_intro) and skip_intro.button_pressed
	var mark: int = session.chronicle.added
	session.new_game(character_name, -1, welcome_roots, "free" if skipped else "rushi", welcome_born, str(welcome_choice.get("challenge", "")))
	# 择道 (paths.gd) comes in the opening; a journey that skips it is asked at once.
	if skipped:
		session.Events.start(session, "rushi_path")
		session.changed.emit()
	# The next new journey is chosen afresh.
	welcome_choice = {}
	welcome_filter = {}
	_stage_story(mark)
	notice("入世已略过：你是青石镇客栈里的一个散修，去哪里、做什么都由你定；右上角的「任务」写着眼下可做的事。" if skipped else "你在青石镇客栈落了脚，听说云溪城就要开仙师集会。右上角的「目标」写着眼下可做的事。")

func continue_saved() -> void:
	# Suppress auto-save while deciding which existing save to restore.
	started = false
	dream = ""
	dream_pages = []
	story = {}
	dialogue = {}
	# The newer of the two saves: with auto-save switched off, the manual save can be the later one.
	var stores: Array = [auto_store, manual_store]
	if manual_store.saved_at() > auto_store.saved_at():
		stores.reverse()
	if stores[0].load_game(session) or stores[1].load_game(session):
		retreat_result = ""
		tracked_goal = ""
		started = true
		close_welcome()
		render()
		notice("已继续上次旅程。")
	else:
		notice("存档读取失败，请开启新旅程。")

func _unhandled_key_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	# Esc in the choosing goes back to the title.
	if is_instance_valid(welcome_layer) and event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE and not started and not settings_dialog.visible:
		WelcomeScreen.show_title(self)
		return
	if presenting or is_instance_valid(welcome_layer) or new_game_dialog.visible or settings_dialog.visible:
		return
	if not session.battle.is_empty():
		if event.keycode == KEY_ESCAPE:
			if not battle_selection.is_empty() or battle_discarding:
				cancel_battle_selection()
			elif battle_record_open:
				battle_record_open = false
				battle_scout_open = false
				battle_secret_open = false
				render()
			elif battle_more_open:
				battle_more_open = false
				render()
			else:
				battle_action("end_turn")
			get_viewport().set_input_as_handled()
			return
	if is_instance_valid(years_scroll):
		if event.keycode == KEY_ESCAPE:
			years_scroll.close()
		get_viewport().set_input_as_handled()
		return
	if _telling_scene() and event.keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER, KEY_ESCAPE]:
		if event.keycode == KEY_ESCAPE:
			scene_skip()
		else:
			scene_on()
		get_viewport().set_input_as_handled()
		return
	if event.keycode in [KEY_ESCAPE, KEY_ENTER, KEY_KP_ENTER, KEY_SPACE] and rise_card != null and is_instance_valid(rise_card):
		RiseCard.close(self)
		get_viewport().set_input_as_handled()
		return
	if event.keycode == KEY_ESCAPE and gains_card != null and is_instance_valid(gains_card):
		GainsCard.close(self)
		get_viewport().set_input_as_handled()
		return
	if event.keycode == KEY_ESCAPE and not _tab_group(view).is_empty():
		close_overlay()
		get_viewport().set_input_as_handled()
		return
	if event.keycode == KEY_ESCAPE and current_screen() == "place" and place_popup_open():
		close_spot()
		get_viewport().set_input_as_handled()
		return
	var action := Settings.action_for_key(self, event.keycode)
	match action:
		"save":
			_save_manual()
		"load":
			_load_manual()
		"skill_1", "skill_2", "skill_3", "skill_4", "skill_5", "skill_6", "skill_7", "skill_8", "skill_9", "skill_10":
			if not session.battle.is_empty():
				var ids := session.active_skills()
				var index := int(action.trim_prefix("skill_")) - 1
				if index < ids.size():
					skill(ids[index])
		"end_turn":
			if not session.battle.is_empty():
				confirm_battle_selection()
		"release":
			if not session.battle.is_empty():
				battle_action("release")
		_:
			return
	get_viewport().set_input_as_handled()

## The sect preview (preview_sects.cmd): a fresh duel with the chosen lineages, separate from any journey.
func reset_preview(sect_id: String = "qingyun", opponent_id: String = "qingyun") -> void:
	if presenting:
		return
	preview_opponent = opponent_id
	story = {}
	dialogue = {}
	# The 化神 preview (preview_deifying.cmd): a 元婴圆满 whose 火道 is 道之真境, the stage just begun.
	if "--deifying-preview" in OS.get_cmdline_user_args():
		ceremony = {}
		session.new_game("青禾", -1, ["fire", "wood", "metal"])
		session.player.realm = 3
		session.player.stage = 3
		session.player.core_grade = 4
		session.player.core_kind = {"id": "pure", "elements": ["fire"]}
		session.player.xp = int(session.next_breakthrough().get("xp", 200000))
		session.player.mind = 420
		session.Dao.ensure(session).xp["fire"] = 70000
		session.refresh_realm_stats()
		session.player.hp = session.player.max_hp
		session.player.stones = 5000
		session.fortune = {"demon": 0.99}
		session.breakthrough(session.breakthrough_plan())
		session.fortune = {}
		render()
		notice("化神试演：用感应法推高仙性，守心诀压住凡性，有余力再淬体、塑魂；不选时点灵气即散去；「顺其自然」交给寻常路数走完。使用独立试演存档。")
		return
	# The 筑基 preview (preview_founding.cmd): a 炼气圆满 with a 筑基丹 at the sect's 静室, the stage
	# just begun.
	if "--founding-preview" in OS.get_cmdline_user_args():
		ceremony = {}
		session.new_game("青禾", -1, ["fire", "wood", "metal"])
		session.player.stage = 3
		session.player.xp = int(session.next_breakthrough().get("xp", 8000))
		session.player.mind = 40
		session.refresh_realm_stats()
		session.player.hp = session.player.max_hp
		session.player.stones = 2000
		session.set_item_count("foundation_pill", 2)
		session.fortune = {"demon": 0.99}
		session.breakthrough(session.breakthrough_plan())
		session.fortune = {}
		render()
		notice("筑基试演：点秘术配气后确定，把灵气压成灵液；不选时点灵气即散去；「顺其自然」交给寻常路数走完。使用独立试演存档。")
		return
	# The 结丹 preview (preview_forming.cmd): a 筑基圆满 at the sect's 静室, the stage just begun.
	if "--forming-preview" in OS.get_cmdline_user_args():
		ceremony = {}
		session.new_game("青禾", -1, ["fire", "wood", "metal"])
		session.player.realm = 1
		session.player.stage = 3
		session.player.xp = int(session.next_breakthrough().get("xp", 30000))
		session.player.mind = 200
		session.refresh_realm_stats()
		session.player.hp = session.player.max_hp
		session.player.stones = 5000
		session.world.flags["ningdan_known"] = true
		session.fortune = {"demon": 0.99}
		session.breakthrough(session.breakthrough_plan())
		session.fortune = {}
		render()
		notice("结丹试演：点秘术或「凝珠」配气后确定；不选时点灵气即散去；「顺其自然」交给寻常路数走完。使用独立试演存档。")
		return
	# The 结婴 preview (preview_nascent.cmd): a 金丹圆满 with a 五品 fire core, the stage just begun.
	if "--nascent-preview" in OS.get_cmdline_user_args():
		ceremony = {}
		session.new_game("青禾", -1, ["fire", "wood", "metal"])
		session.player.realm = 2
		session.player.stage = 3
		session.player.core_grade = 4
		session.player.core_kind = {"id": "pure", "elements": ["fire"]}
		session.player.xp = int(session.next_breakthrough().get("xp", 80000))
		session.player.mind = 215
		session.refresh_realm_stats()
		session.player.hp = session.player.max_hp
		session.player.stones = 5000
		session.world.flags["ningying_known"] = true
		session.breakthrough(session.breakthrough_plan())
		render()
		notice("结婴试演：先用碎丹诀、卸灵术碎丹，再照心魔诸念应对；不选时点灵气即散去；「顺其自然」交给寻常路数走完。使用独立试演存档。")
		return
	session.new_game("青禾")
	session.Loadout.take_lineage(session, sect_id)
	session.player.hp = maxi(1, int(session.player.max_hp) - 20)
	session.start_battle("disciple", opponent_id)
	if "--dust-flow-preview" in OS.get_cmdline_user_args():
		session.player.roots = ["earth", "fire"]
		var arts: Array = session.content.combat_flow_data.preview_loadout.duplicate()
		for art: String in arts:
			if not art in session.player.learned:
				session.player.learned.append(art)
		session.player.arts = arts
		var methods: Array = session.content.combat_flow_data.preview_methods.duplicate()
		for id: String in methods:
			if not id in session.player.learned:
				session.player.learned.append(id)
		session.player.methods = methods
		session.battle.orbs = ["earth", "earth", "earth", "earth", "earth", "earth", "earth", "fire", "fire"]
		session.battle.hp = int(session.content.enemies.disciple.hp)
		session.combat_events.clear()
		render()
	notice("斗法试演 · {skills} 选招，{end_turn}确认或结束回合，Esc 取消；使用独立试演存档。".format(Settings.key_hints(self)))

## Fit a short telling after labels have wrapped, including the scroll frame's real padding.
func _fit_story_scroll() -> void:
	if current_screen() != "full" or not ceremony.is_empty() or not session.ended.is_empty() or not session.battle.is_empty() or not session.auction.is_empty() or session.stage() != null:
		return
	# Before an illustration it leaves the picture the upper part of the screen.
	var most := size.y - 100.0 if _telling_art().is_empty() else size.y * 0.6
	var height := clampf(center.get_combined_minimum_size().y + window_style.get_minimum_size().y + 12.0, 260.0, most)
	# It stands on the bottom edge (_arrange) and grows upward to what it holds.
	window.offset_top = -20.0 - height
	window.offset_bottom = -20.0
