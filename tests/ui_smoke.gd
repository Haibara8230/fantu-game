extends SceneTree
const SaveStore = preload("res://scripts/core/save_store.gd")
const Session = preload("res://scripts/core/session.gd")
const Goals = preload("res://scripts/ui/goals.gd")
const Calendar = preload("res://scripts/core/calendar.gd")
var main
var captures := 0
var checks := 0
var failures := 0

func _initialize() -> void:
	create_timer(60.0).timeout.connect(func() -> void: printerr("UI test timed out" ); quit(1))
	call_deferred("_run")

## A store that reads back what it wrote without checking it against freshly loaded content: the
## life-ending choice below lives only in this session's content.
class TrustingStore extends "res://scripts/core/save_store.gd":
	func _candidates() -> Array[Dictionary]:
		var found: Array[Dictionary] = []
		for slot: int in [0, 1]:
			var path := directory.path_join("journey_%d.json" % slot)
			if FileAccess.file_exists(path):
				var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
				if parsed is Dictionary:
					found.append(parsed)
		found.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.generation) > int(b.generation))
		return found

# Counted checks instead of assert(): a failed assert halts a headless run instead of failing it.
func check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		printerr("FAIL: " + message)

func _capture(filename: String) -> void:
	await process_frame
	await process_frame
	if not DisplayServer.get_name() == "headless":
		await RenderingServer.frame_post_draw
		var image := root.get_texture().get_image()
		image.save_png("res://builds/previews/" + filename + ".png")
		captures += 1

## Texts in the window and on the place's scene together (a card floats on the scene when no spot is open).
func _screen(type: String) -> String:
	return _texts(main.center, type) + "
" + _texts(main.scene_layer, type)

func _texts(node: Node, type: String) -> String:
	var found: Array = node.find_children("*", type, true, false)
	if node == main.center:
		found += main.foot.find_children("*", type, true, false)
	return "\n".join(found.map(func(control: Control) -> String: return control.text))

## When each current goal applies, on a session of its own (goals.gd reads the state, never changes it).
func _goals() -> void:
	check(Goals.goals().all(func(goal: Dictionary) -> bool: return Goals.known(goal.id) and goal.title is String and goal.text is String), "every goal in the data has a known situation, a title and a text")
	var game := Session.new()
	game.encounters_enabled = false
	game.new_game("目标", 7, ["metal", "wood", "fire"])
	var ids := func() -> Array: return Goals.current(game).map(func(goal: Dictionary) -> String: return goal.id)
	var filled := func() -> bool: return Goals.current(game).all(func(goal: Dictionary) -> bool: return not goal.text.contains("{"))
	check(ids.call() == ["tournament", "foundation_xp", "serpent"] and filled.call(), "a new life starts with 潜龙会 two months off, a nearby cultivation goal, then the distant serpent")
	game.world.flags.rushi_done = true
	game.player.xp = 2000
	check(ids.call()[0] == "bottleneck" and not "foundation_xp" in ids.call(), "a bottleneck comes first and hides the plain xp goal")
	game.player.xp = 8000
	game.player.stage = 3
	check("foundation_pill" in ids.call() and Goals.current(game)[ids.call().find("foundation_pill")].text.contains("280 灵石"), "enough xp: the pill is next, with its price")
	game.set_item_count("foundation_pill", 1)
	check("foundation_breach" in ids.call(), "with the pill: back to the chamber")
	var breach := func() -> String: return Goals.current(game)[ids.call().find("foundation_breach")].text
	check(breach.call().contains("回青云山静室"), "with the pill in hand: back to the sect's own chamber (%s)" % breach.call())
	var own: String = game.player.affiliation
	game.player.affiliation = "wanderer"
	check(breach.call().contains("客栈") and not breach.call().contains("青云山"), "a wanderer is sent to an inn instead (%s)" % breach.call())
	game.player.affiliation = own
	# Breaking through starts the new realm's xp from nothing.
	game.player.realm = 1
	game.player.stage = 0
	game.player.xp = 0
	game.set_item_count("foundation_pill", 0)
	game.refresh_realm_stats()
	check(not ids.call().any(func(id: String) -> bool: return id.begins_with("foundation")) and "cultivate" in ids.call(), "after foundation the next sub-stage is the goal")
	game.world.flags.serpent_rampage = true
	check(not "serpent" in ids.call() and "sealed" in ids.call() and filled.call(), "once the valley is sealed, the goal says when it opens")
	game.world.flags.serpent_rampage = false
	game.world.flags.serpent_slain = true
	game.world.flags.azhi_promised = true
	check("azhi_token" in ids.call() and Goals.current(game)[ids.call().find("azhi_token")].text.contains("说书先生"), "a promise is a goal, with a hint where to start")
	game.set_item_count("azhi_token", 1)
	check(ids.call()[0] == "azhi_return", "carrying the token: take it back")
	game.set_item_count("azhi_token", 0)
	game.world.flags.azhi_mourned = true
	game.world.day = Calendar.to_day(1, 8, 15)
	check("auction" in ids.call() and filled.call(), "two months ahead, the autumn auction is a goal")
	game.world.day = Calendar.to_day(1, 11, 1)
	check(not "auction" in ids.call() or Calendar.to_day(2, 10, 1) - int(game.world.day) <= 60, "and is forgotten once it has passed, until the next one draws near")
	# 潜龙会 is for 炼气 cultivators.
	game.player.realm = 0
	game.world.day = Calendar.to_day(5, 6, 1)
	var soon: Array[Dictionary] = Goals.current(game)
	check("tournament" in ids.call() and soon[ids.call().find("tournament")].text.contains("历元 6 年 3 月初一至十五"), "潜龙会 is mentioned within a year of it")
	game.player.realm = 1
	game.world.day = Calendar.to_day(6, 3, 16)
	check(not "tournament" in ids.call(), "and not again until the next one draws near")
	check(Goals.current(game).size() == ids.call().size(), "all current goals are available without a three-item cap")

## The guided start as a first-time player meets it: the mentor's words open it, the HUD's goal follows
## the step, the map holds the player to the step's place, the first retreat lasts the month asked for,
## and a 传音 later shows in the scroll and on the HUD.
func _guided() -> void:
	main.intro_finished_once = false
	main.welcome_choice = {}
	main._show_welcome()
	# Three steps by default (prologue_smoke.gd); 自定义 goes page by page: the points, roots, a talent on each.
	_welcome_button("自定义").pressed.emit()
	check(_welcome_button("修士 · 20 点") != null and _welcome_button("修士 · 20 点").button_pressed and _texts(main.welcome_layer, "Label").contains("天赋点 · 剩余 20 / 20"), "the welcome opens on the 起点, 修士's twenty points chosen")
	_welcome_button("天骄 · 40 点").pressed.emit()
	check(_texts(main.welcome_layer, "Label").contains("剩余 40 / 40"), "天骄 gives forty points")
	_welcome_button("下一页").pressed.emit()
	# 难度 (batch 7), apart from the 起点: duels only, 普通 unless chosen.
	check(_welcome_button("普通 · ") != null and _welcome_button("普通 · ").button_pressed and _welcome_button("绝境 · ") != null, "the next page is the 难度, 普通 chosen")
	_welcome_button("困难 · ").pressed.emit()
	check(str(main.welcome_choice.challenge) == "hard", "a 难度 is chosen")
	_welcome_button("普通 · ").pressed.emit()
	_welcome_button("下一页").pressed.emit()
	_welcome_button("天灵根（8").pressed.emit()
	_welcome_button("金").pressed.emit()
	check(main.welcome_roots == ["metal"] and _texts(main.welcome_layer, "Label").contains("剩余 32 / 40"), "a 金 天灵根 for eight points")
	_welcome_button("下一页").pressed.emit()
	_welcome_button("下一页").pressed.emit()
	check(_welcome_button("锐金之体") != null and _welcome_button("青木之体") == null, "on the body page only the roots' own element is offered")
	_welcome_button("锐金之体").pressed.emit()
	check(main.welcome_born.talents == ["body_metal"] and _texts(main.welcome_layer, "Label").contains("剩余 26 / 40"), "taken for its tier's price")
	# A long page is filtered by grade, by kind of effect, and by what the points still allow.
	_welcome_button("缺陷").pressed.emit()
	check(_welcome_button("体弱多病") != null and _welcome_button("铁骨") == null and _welcome_button("锐金之体") != null, "only the flaws, and what is taken stays in sight")
	_welcome_button("全部品级").pressed.emit()
	_welcome_button("寿元养伤").pressed.emit()
	check(_welcome_button("长寿相") != null and _welcome_button("铁骨") == null and _texts(main.welcome_layer, "Label").contains("显示 "), "by kind of effect, with the count shown")
	_welcome_button("全部效果").pressed.emit()
	check(_welcome_button("混沌灵体") != null, "a red talent is within 天骄's points")
	main.welcome_choice.difficulty = "fanren"
	main.WelcomeScreen.goto(main, main.welcome_page)
	var affordable: CheckBox = main.welcome_layer.find_children("*", "CheckBox", true, false).filter(func(box: CheckBox) -> bool: return box.text == "只看点数够的")[0]
	affordable.button_pressed = true
	check(_welcome_button("混沌灵体") == null and _welcome_button("体健") != null, "only what the points allow")
	affordable.button_pressed = false
	main.welcome_choice.difficulty = "tianjiao"
	main.WelcomeScreen.goto(main, main.welcome_page)
	_welcome_button("体弱多病").pressed.emit()
	check(main.welcome_born.talents.is_empty() and main.welcome_born.flaws == ["tiruo"] and _texts(main.welcome_layer, "Label").contains("剩余 35 / 40"), "one per page: a flaw instead gives three points back")
	main.welcome_choice.picks["origin"] = "tiejiang"
	_welcome_button("总览").pressed.emit()
	check(_texts(main.welcome_layer, "Label").contains("开局所带：灵石 30、") and _texts(main.welcome_layer, "Label").contains("青钢锭 ×1"), "the overview spells out what the 出身 brings")
	check(main.skip_intro == null, "no skipping before the opening was finished once")
	check(_texts(main.welcome_layer, "Label").contains("资质 · ") and not _welcome_button("踏入仙途").disabled, "the overview shows the aptitude and lets the journey begin")
	main.name_input.text = "新人"
	main.welcome_roots = ["metal", "wood", "fire"]
	main.welcome_born = {"talents": [], "flaws": []}
	main.begin()
	check(main.welcome_choice.is_empty(), "the next new journey is chosen afresh")
	check(main.session.player.location == "town" and main.current_screen() == "full" and main.session.pending_event.get("id", "") == "rushi_inn" and _texts(main.center, "Label").contains("玉扳指"), "a new journey opens at the 青石镇 inn, where 陆承舟 cannot pay his rent")
	main.choose("watch")
	check(_texts(main.center, "Label").contains("空剑匣") and _button("叠焰 · ") == null, "the old bookseller speaks first")
	main.scene_skip()
	check(main.session.pending_event.get("id", "") == "rushi_path" and _button("叠焰 · ") != null and _button("寒霜 · ") == null, "that night the old bookseller lays out the 流派 these roots can feed")
	main.choose("flame")
	check("flame_kindle" in main.session.player.arts and "flame_veil" in main.session.player.arts, "the one taken up gives its two arts at once")
	check(main.goal_label.text.begins_with("目标 · 入世") and main.goal_label.tooltip_text.contains("云溪"), "the HUD's goal is the way to 云溪")
	main.select_spot("inn")
	check(_button("闭关修炼") != null, "the inn lets a room to retreat in")
	main.set_view("retreat")
	check(_texts(main.center, "Label").contains("青石客栈：修炼收益") and _texts(main.center, "Label").contains("每月房钱"), "the retreat scroll names the room's rate and rent")
	main.set_view("map")
	main.select_map_target("ridge")
	check(not _button("启程前往松风岭").disabled, "nothing holds the road closed")
	main.set_view("place")
	main.session.world.letters.append({"npc": "xu_qinghe", "day": int(main.session.world.day), "read": false, "story": "errands", "step": "dew"})
	main.render()
	check(main.hud_icons.goals.text == "任务 · 传音 1", "an unread 传音 shows on the HUD")
	main.set_view("letters")
	check(_texts(main.center, "Label").contains("新 · 许清和") and _texts(main.center, "Label").contains("凝露草") and main.session.unread_letters() == 0, "the inbox shows it as new and reads it")
	main.session.world.invites.append({"id": "loan:0:xu_qinghe", "npc": "xu_qinghe", "kind": "loan", "made": 0, "deadline": 30, "amount": 20})
	main.render()
	check(_texts(main.center, "Label").contains("待 回 复") and _texts(main.center, "Label").contains("想借 20 灵石") and _button("借给他") != null and _button("婉拒") != null, "a friend's request waits for an answer at the top of the inbox")
	_button("婉拒").pressed.emit()
	check(main.session.open_invites().is_empty(), "and is answered there")
	main.set_view("stories")
	check(_texts(main.center, "Label").contains("入世 · 陆承舟") and _texts(main.center, "Label").contains("云溪"), "剧情 lists the opening with its step")
	main.close_overlay()
	# A scroll opened from the map lies over the place, not over nothing.
	main.set_view("map")
	main.set_view("status")
	check(main.backdrop.visible and (main.backdrop.texture != null or main.backdrop_sketch.visible) and not main.world_map.visible, "a page opened from the map has the place behind it")
	main.close_overlay()
	check(main.current_screen() == "map", "and closing it goes back to the map")
	main.set_view("place")
	check(main.theme.get_icon("checked", "CheckBox").get_width() == 22, "a box to tick is drawn for this game")

## Waits out a journey played on the map: whether the traveller's mark showed, and how many dates passed.
func _watch_walk() -> Dictionary:
	var marked := false
	var dates := {}
	while main.presenting:
		if main.world_map.traveller is Vector2:
			marked = true
		dates[main.clock_label.text] = true
		await process_frame
	await process_frame
	return {"marked": marked, "dates": dates.size()}

## A button in the window, or on the place's scene (the people drawer, the way out).
func _button(text_part: String) -> Button:
	for button: Button in main.center.find_children("*", "Button", true, false) + main.foot.find_children("*", "Button", true, false) + main.scene_layer.find_children("*", "Button", true, false):
		# The faces in the people drawer go by who they are.
		if button.has_meta("person") and " · " in text_part and button.tooltip_text.begins_with(text_part + "\n"):
			return button
		if (text_part.begins_with("[") and button.name == "ArtSlot" + text_part.get_slice("]", 0).trim_prefix("[")) or button.text.contains("回合结束" if text_part == "结束回合" else text_part):
			return button
	return null

## The qi orb chip of an element in the duel's dock: its orb icon and "×count"; the element is named in
## its tooltip.
func _orb_chip(element_name: String, count: int) -> Button:
	for button: Button in main.center.find_children("*", "Button", true, false):
		if button.name.begins_with("QiPool_") and button.tooltip_text.begins_with("%s灵气 %d 颗" % [element_name, count]):
			return button
	return null

func _welcome_button(text_part: String) -> Button:
	for button: Button in main.welcome_layer.find_children("*", "Button", true, false):
		if (text_part.begins_with("[") and button.name == "ArtSlot" + text_part.get_slice("]", 0).trim_prefix("[")) or button.text.contains("回合结束" if text_part == "结束回合" else text_part):
			return button
	return null

## A spot's paper tag on the place's scene (its text runs top to bottom; the tooltip names it).
func _tag(spot_name: String) -> Button:
	for button: Button in main.scene_layer.find_children("*", "Button", true, false):
		if button.tooltip_text == spot_name:
			return button
	return null

## Whether an illustration shows: filling the screen behind an event or story, or in the window.
func _has_art(file_name: String) -> bool:
	var images: Array = main.center.find_children("*", "TextureRect", true, false) + [main.backdrop]
	return images.any(func(image: TextureRect) -> bool: return image.visible and image.texture != null and image.texture.resource_path.ends_with(file_name + ".png"))

func _run() -> void:
	root.size = Vector2i(1920, 1080)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://builds/previews"))
	main = load("res://scenes/main.tscn").instantiate()
	var test_path := "res://.godot/ui_saves_%d" % Time.get_ticks_usec()
	main.manual_store = SaveStore.new(test_path + "/manual")
	main.auto_store = SaveStore.new(test_path + "/auto")
	main.trial_store = SaveStore.new(test_path + "/trial")
	main.choice_store = SaveStore.new(test_path + "/choice")
	# Isolate preferences before _ready builds the welcome from the guide state.
	main.guide_path = test_path + "/guide.cfg"
	main.settings_path = test_path + "/settings.cfg"
	root.add_child(main)
	main.session.encounters_enabled = false
	main.audio.settings_path = test_path + "/settings.cfg"
	main.refresh_key_labels()
	# The welcome screen was built from the player's own guide file; build it again from the test's.
	main.close_welcome()
	main._show_welcome()
	await _capture("welcome")
	main.name_input.text = "青禾"
	# Sensed roots and talents are random; an ordinary three-element root and no talents keep the
	# numbers below fixed.
	main.welcome_roots = ["metal", "wood", "fire"]
	main.welcome_born = {"talents": [], "flaws": []}
	check(main.skip_intro == null, "a first-time player cannot skip the introduction")
	# Someone who has finished it once may skip it; the rest of this test plays such a journey, the
	# guided start has its own checks at the end.
	main.intro_finished_once = true
	main.close_welcome()
	main._show_welcome()
	_welcome_button("三 · 道号").pressed.emit()
	main.name_input.text = "青禾"
	main.welcome_roots = ["metal", "wood", "fire"]
	main.welcome_born = {"talents": [], "flaws": []}
	check(main.skip_intro != null, "once finished, a new journey may skip it")
	main.skip_intro.button_pressed = true
	main.begin()
	check(main.session.story_state("rushi") == "done" and main.session.has_flag("rushi_done") and main.session.player.location == "town" and main.session.affiliation().is_empty(), "skipping the opening leaves a wanderer free at the 青石镇 inn")
	# 择道 (paths.gd): only the 流派 these roots can feed are offered, and one may decline them all.
	main.story = {}
	main.render()
	main.scene_skip()
	check(main.session.pending_event.get("id", "") == "rushi_path" and _button("剑气 · ") != null and _button("毒缠 · ") != null and _button("寒霜 · ") == null and _button("谢过老汉") != null, "but first asked which 流派 to take up")
	main.session.pending_event = {}
	main.story = {}
	# The rest plays a disciple of 青云: to the sect and its recruiting terrace.
	main.run(func() -> String: return main.session.travel("sect"))
	while not main.session.pending_event.is_empty():
		main.choose(str(main.session.pending_definition().choices.filter(func(choice: Dictionary) -> bool: return main.session.choice_available(choice))[0].id))
	main.story = {}
	main.run(main.session.join_sect)
	check(main.session.affiliation() == "qingyun" and main.session.story_state("lineage") == "active", "joining 青云 lets the sect's storylines follow")
	check(main.current_screen() == "full" and _texts(main.center, "Label").contains("顾长庚长老"), "the next storyline's words are told in a screen of their own")
	main.close_story()
	await _capture("sect")
	# Teaching cards: one at a time where it applies, some with pages; dismissed cards stay dismissed in
	# this journey.
	var tips: Array = main.Guide.tips()
	check(not tips.is_empty() and tips.all(func(tip: Dictionary) -> bool: return main.Guide.known(tip.id) and tip.title is String and tip.pages is Array and not tip.pages.is_empty() and not tip.where.is_empty()), "every card in the data has a known situation, a title and pages")
	check(not main.Guide.applies(main, "retreat") and not _screen("Label").contains("教学 · 闭关修炼"), "the retreat card waits until the chamber is entered")
	main.select_spot("chamber")
	check(main.Guide.applies(main, "retreat"), "the chamber opens the retreat teaching")
	check(_screen("Label").contains("教学 · 闭关修炼  1 / 2") and _button("下一页") != null and _button("知道了") == null, "a new journey first sees the retreat card, page one of two")
	_button("下一页").pressed.emit()
	check(_screen("Label").contains("一次闭关有上限") and _button("上一页") != null and _button("知道了") != null, "the last page explains the limits and can be dismissed")
	_button("知道了").pressed.emit()
	check("retreat" in main.session.player.taught and _screen("Label").contains("教学 · 此地人物"), "dismissing it brings the next card that applies here")
	var dismissed := 0
	while (_button("知道了") != null or _button("下一页") != null) and dismissed < 20:
		dismissed += 1
		(_button("知道了") if _button("知道了") != null else _button("下一页")).pressed.emit()
	var taught: Array = main.session.player.taught
	check(not _screen("Label").contains("教学 ·") and not "battle" in taught and "lineage" in taught and "stories" in taught, "cards for situations not met yet wait their turn")
	var copy = main.Session.new()
	check(copy.restore(JSON.parse_string(JSON.stringify(main.session.snapshot()))) and "people" in copy.player.taught, "dismissed cards are kept with the journey")
	main.set_guide_enabled(false)
	main.session.player.taught.erase("retreat")
	main.render()
	check(not _screen("Label").contains("教学 ·"), "the cards can be switched off")
	main.reset_guide()
	check(main.guide_enabled and main.session.player.taught.is_empty() and _screen("Label").contains("教学 · 闭关修炼"), "and every card of the journey can be shown again")
	main.set_guide_enabled(false)
	main.close_spot()
	# A place is a scene: its name on top, its spots as paper tags, the people in a drawer at the left.
	check(main.scene_layer.visible and _tag("静室") != null and _tag("演武坪") != null and _tag("传功堂") != null, "the sect's spots hang on its scene as paper tags")
	await process_frame
	var tags: Array = main.scene_layer.find_children("*", "Button", true, false).filter(func(button: Button) -> bool: return not button.tooltip_text.is_empty() and button.text.contains("
"))
	check(tags.all(func(tag: Button) -> bool: return not tag.get_global_rect().intersects(main.hud_left.get_global_rect()) and not tag.get_global_rect().intersects(main.hud_right.get_global_rect()) and main.get_global_rect().encloses(tag.get_global_rect())), "the tags keep clear of the HUD and stay on screen")
	check(not main.window.visible and not main.place_popup_open(), "with no spot open nothing covers the scene")
	check(_texts(main.scene_layer, "Label").contains("青云山") and _texts(main.scene_layer, "Label").contains("此地人物"), "the scene shows the place's name and the people drawer")
	_tag("传功堂").pressed.emit()
	check(_screen("Label").contains("本门传承") and _button("闭关修炼") == null, "a tag opens its spot, with only that spot's actions")
	check(_button("领取《") != null and _button("参悟") == null, "the hall hands out slips; studying is done in the chamber")
	_tag("执事堂").pressed.emit()
	check(_button("接下：") != null, "the 执事堂 board lists commissions")
	main.toggle_drawer()
	check(not _texts(main.scene_layer, "Label").contains("此地人物 ·") and _button("▶") != null, "the drawer folds to its tab")
	main.toggle_drawer()
	var disciple: String = main.session.present_npcs().filter(func(person_id: String) -> bool: return person_id.begins_with("g:"))[0]
	main.open_person(disciple)
	check(_screen("Label").contains(main.session.person(disciple).name) and _button("切磋") != null and _button("离开") != null and not _screen("Label").contains("神通 ·"), "facing a disciple: their portrait and name, what can be done, details kept back")
	_button("查看").pressed.emit()
	check(_screen("Label").contains("看不透") and not _screen("Label").contains("神通 ·") and _button("收起") != null and _button("探查") != null, "查看 keeps a stranger's arts hidden, to be 探查'd")
	main.session.Events.apply(main.session, [{"relation": [disciple, 40]}])
	main.render()
	check(_screen("Label").contains("神通 ·") and _screen("Label").contains("情分 · 0"), "an acquaintance's arts are plain, and the 情分 is shown")
	main.session.set_item_count("ore_xuantie", 1)
	_button("赠礼").pressed.emit()
	check(_screen("Label").contains("一月一次") and _button("玄铁") != null, "赠礼 lists what may be given, with what it brings")
	_button("玄铁").pressed.emit()
	check(main.session.item_count("ore_xuantie") == 0 and main.session.Rapport.bond(main.session, disciple) > 0 and main.gift_for == "", "giving one closes the list")
	_button("与之交易").pressed.emit()
	check(main.view == "trade" and _screen("Label").contains("随身之物"), "与之交易 opens the table with what they carry")
	main.close_overlay()
	main.close_person()
	main.set_view("arts")
	await _capture("arts")
	var arts_text := _screen("Label") + _texts(main.center, "Button")
	check(arts_text.contains("主动神通  6 / 10") and arts_text.contains("[1]") and arts_text.contains("御剑诀"), "the 神通 page: slots with their keys, the arts learned")
	main.set_view("methods")
	check(_screen("Label").contains("心法  0 / 2"), "the 功法 page: the 心法 slots")
	main.set_arts_filter("fire")
	check(not (_texts(main.center, "Button")).contains("吐纳"), "the learned arts filter by element")
	main.set_arts_filter("all")
	main.set_view("place")
	_tag("静室").pressed.emit()
	check(main.status_label.get_global_rect().end.y <= main.get_global_rect().end.y + 1, "status line inside the window")
	# The world screen: only the HUD's corners stay on screen besides the window.
	check(main.current_screen() == "place" and main.hud_left.visible and main.hud_right.visible and main.window.get_global_rect().position.x >= main.hud_left.get_global_rect().end.x, "the world screen keeps the window clear of the HUD")
	check(main.clock_label.text == main.Calendar.date_text(int(main.session.world.day)) and main.place_label.text == "青云山", "the HUD shows the date and the place")
	check(main.journal_text.text == "\n".join(main.session.journal_lines().slice(-2)) and main.journal_text.text.contains("【1年1月"), "the latest records show at the corner")
	var hud := _texts(main.hud_status, "Label")
	check(hud.contains("青禾") and hud.contains("气血") and hud.contains("修为  0 / 600"), "the HUD shows who you are and how you stand")
	check(_button("闭关修炼") != null and _button("突破境界") == null and _button("停留  ·  1 日") != null, "the chamber offers retreat and waiting; no barrier yet, no breakthrough")
	# Joining the sect opened its page (unlocks.gd): the card that says so is put away.
	main.GainsCard.close(main)
	main.hud_icons.status.pressed.emit()
	check(main.current_screen() == "panel" and not main.hud_left.visible and main.tab_row.visible, "人物 opens the character panel over the world")
	var status := _screen("Label")
	check(status.contains("16 岁 · 寿元 120 · 尽于历元 105 年"), "age and lifespan shown")
	check(status.contains("0 / 0 · 闭关收益 100%") and status.contains("平和 · 闭关收益 100%") and status.contains("6 个月") and status.contains("历练") and status.contains("0 / 100"), "a fresh mind and no insight yet")
	check(status.contains("攻击加成") and status.contains("减伤") and status.contains("丹毒") and status.contains("资质") and status.contains("兵刃") and main.center.find_children("*", "TextureRect", true, false).size() > 0, "the character page shows the figure, the attributes in groups and the loadout")
	main.hud_icons.status.pressed.emit()
	check(main.view == "place" and main.hud_left.visible, "the same button closes the panel")
	check(main.place_popup_open() and not main.goal_label.visible, "the goals fold away under an open scroll")
	main.close_spot()
	check(main.goal_label.visible and main.goal_label.text.begins_with("目标 · " + str(Goals.current(main.session)[0].title)) and main.goal_label.text.contains("除去妖蟒"), "the HUD names the first goal")
	main.hud_icons.goals.pressed.emit()
	var goals_text := _screen("Label")
	check(main.current_screen() == "scroll" and goals_text.contains("除去妖蟒") and goals_text.contains("历元 12 年 3 月初一") and goals_text.contains("还有 11 年") and goals_text.contains("修为 0 / 8000"), "任务 opens the scroll: the serpent's deadline and breaking through")
	var close_key := InputEventKey.new()
	close_key.keycode = KEY_ESCAPE
	close_key.pressed = true
	main._unhandled_key_input(close_key)
	check(main.view == "place" and main.current_screen() == "place", "Esc closes the scroll")
	main.Settings.set_goals(main, false)
	check(not main.goal_label.visible, "the HUD's goal can be switched off")
	main.Settings.set_goals(main, true)
	_goals()
	_tag("静室").pressed.emit()
	# The retreat scroll: the monthly rate and where it comes from, the deadlines, a length to pick.
	_button("闭关修炼").pressed.emit()
	var scroll := _screen("Label")
	check(main.current_screen() == "retreat" and scroll.contains("每月修为") and scroll.contains("灵根 ·") and scroll.contains("近 期 大 事") and not scroll.contains("除去妖蟒 · 还有") and scroll.contains("远期约定"), "闭关修炼 names current constraints and keeps distant deadlines in the task calendar")
	check(scroll.contains("此番至多 6 个月") and scroll.contains("此阶段无心境门槛") and scroll.contains("当前修为  0 / 8000"), "the scroll names the longest retreat allowed and the mind")
	var length: HSlider = main.center.find_children("*", "HSlider", true, false)[0]
	check(int(length.max_value) == 18, "炼气初期 retreats run in ten-day steps up to half a year")
	main.session.player.xp = 1900
	length.value = 1
	length.value = 18
	check(_screen("Label").contains("6 个月") and _screen("Label").contains("触及瓶颈"), "a long retreat previews stopping at the bottleneck")
	main.close_overlay()
	main.session.player.xp = 2000
	main.set_view("retreat")
	check(_screen("Label").contains("修为卡在瓶颈") and _button("开始闭关") == null, "a bottleneck closes the retreat")
	main.set_view("status")
	var marked: Array = main.tab_row.get_children().filter(func(tab: Node) -> bool: return tab is Button and tab.disabled and tab.get_theme_color("font_disabled_color") == main.GOLD)
	check(marked.size() == 1 and marked[0].text == "属性", "the page open now stands out in gold among the tabs")
	check(_screen("Label").contains("瓶颈"), "and shows on the character page")
	main.close_overlay()
	main.session.player.xp = 0
	main.set_view("retreat")
	length = main.center.find_children("*", "HSlider", true, false)[0]
	length.value = 3
	var retreat_from := int(main.session.world.day)
	_button("开始闭关").pressed.emit()
	await process_frame
	# The rite that plays the retreat back is skipped in headless runs.
	check(int(main.session.world.day) == retreat_from + 30 and main.Rite.skipped(), "the rules run the retreat at once; its rite is only presentation")
	while main.presenting:
		await process_frame
	check(main.session.player.xp > 0 and not _screen("Label").contains("闭 关 中") and _screen("Label").contains("每月修为"), "and comes back to the scroll")
	# 领悟: the slips in the 行囊, the lineage and the layers, all studied here in the chamber.
	main.set_view("insight")
	check(main.current_screen() == "retreat" and _screen("Label").contains("研读玉简") and _screen("Label").contains("参悟功法") and _button("参悟 ·") != null, "the 领悟 page lists the slips and the layers of what is learned")
	main.session.add_item("j:t:breath:wood:1::0", 1)
	# 悟性 200 reads the 凡阶 slip in a third of its days (elixirs.gd), keeping the rest of this
	# journey's calendar where its later checks expect it.
	main.session.player["elixirs"] = {"taken": {}, "gains": {"wit": 200}}
	main.render()
	var study_from := int(main.session.world.day)
	_button("领悟 ·").pressed.emit()
	await process_frame
	while main.presenting:
		await process_frame
	main.session.player["elixirs"] = {}
	check("t:breath:wood:1::0" in main.session.player.learned and int(main.session.world.day) > study_from and _screen("Label").contains("上次领悟"), "a slip is studied on the 领悟 page and takes its days")
	# Whatever an action brings is shown in the 获得 card until it is taken.
	check(main.gains_card != null and _texts(main.gains_card, "Label").contains("获  得") and _texts(main.gains_card, "Label").contains("习得心法"), "the 获得 card shows what was learned")
	main.GainsCard.close(main)
	main.run(func() -> String:
		main.session.add_item("huichun_grass", 3)
		main.session.player.stones = int(main.session.player.stones) + 12
		return "")
	var shown := _texts(main.gains_card, "Label") if main.gains_card != null else ""
	check(shown.contains("回春草") and shown.contains("×3") and shown.contains("灵石") and shown.contains("×12"), "items and stones gained show with their counts")
	main.run(func() -> String:
		main.session.add_item("huichun_grass", 2)
		return "")
	check(_texts(main.gains_card, "Label").contains("×5"), "gains while the card is open add up in it")
	main.run(func() -> String: return main.session.sell("huichun_grass", 1), false)
	main.GainsCard.close(main)
	# What came with a story is shown once the story is read.
	main.run(func() -> String:
		main.session.add_item("huichun_grass", 1)
		main.story = {"event": "", "title": "口信", "text": "有人托你带一句话。", "mark": 0}
		return "")
	check(main.gains_card == null, "a gain waits while a story is told")
	main.close_story()
	check(main.gains_card != null and _texts(main.gains_card, "Label").contains("回春草"), "and is shown after it")
	main.GainsCard.close(main)
	main.run(func() -> String: return main.session.sell("huichun_grass", 1), false)
	check(main.gains_card == null, "a sale is not announced")
	main.close_overlay()
	main.session.player.xp = 0
	main.render()
	main._save_manual()
	var travel_from := int(main.session.world.day)
	main.run(func() -> String: return main.session.travel("wild"))
	await _capture("wild")
	check(main.clock_label.text == main.Calendar.date_text(travel_from + 7), "travel advances the calendar by route days")
	check(main.audio.music_key == "wild" and main.audio.ambience_key == "wild", "music and ambience follow the location")
	# The dock below reads 御剑诀, 离火术 and 回春诀 in its first three slots.
	for art: String in ["sword", "fire", "wood"]:
		if not art in main.session.player.learned:
			main.session.player.learned.append(art)
	main.session.player.arts = ["sword", "fire", "wood"]
	main.set_guide_enabled(true)
	main.run(func() -> String: return main.session.start_battle("wolf"))
	await process_frame
	while main.presenting:
		await process_frame
	check(_screen("Label").contains("教学 · 斗法 · 看招应对  1 / 4") and _screen("Label").contains("破气指") and _button("[1] ") != null, "the first duel explains the controls with the bound keys")
	check(_button("结束回合") != null and _button("结束回合").has_theme_stylebox_override("normal") and _button("守御") == null, "and points at the button it speaks of")
	for frame: int in 3:
		await process_frame
	var bubble: Rect2 = main.tip_card.get_global_rect() if main.tip_card != null else Rect2()
	var aimed: Rect2 = _button("结束回合").get_global_rect()
	var beside := bubble.end.y <= aimed.position.y + 1.0 or bubble.position.y >= aimed.end.y - 1.0
	check(main.tip_card != null and main.tip_card.top_level and beside and bubble.position.y - aimed.end.y < 40.0 and aimed.position.y - bubble.end.y < 40.0, "the card sits as a bubble just beside that button, not over it (%s by %s)" % [bubble, aimed])
	check(main.get_viewport_rect().encloses(bubble), "and stays on screen (%s in %s)" % [bubble, main.get_viewport_rect()])
	main.set_guide_enabled(false)
	check(main.current_screen() == "full" and not main.hud_left.visible and main.window.get_global_rect().size.is_equal_approx(main.get_global_rect().size) and main.battle_dock.turn_label.text.contains("第 1 回合") and _button("守御") == null and _button("更多") != null, "the duel takes the whole screen, with its dock along the bottom")
	main.toggle_battle_more()
	check(_button("速战") != null, "the dock offers to finish the duel quickly")
	_button("记录").pressed.emit()
	check(main.battle_record_open and _texts(main.center, "Label").contains("展开斗法"), "记录 shows the duel's latest entries")
	check(_button("结束回合") != null and main.center.find_child("IntentView", true, false) != null and _button("[2] ").tooltip_text.contains("火"), "the dock shows 结束回合, the arts' orb costs, and the stage the opponent's intent")
	main.toggle_battle_record()
	main.session.battle.orbs = ["fire", "fire", "wood", "wood"]
	main.render()
	check(_orb_chip("木", 2) != null and _orb_chip("木", 2).disabled and _button("[2] ") != null and not _button("[2] ").disabled, "the hand shows each element's orbs; an affordable art is ready")
	await main.battle_action("discard:wood")
	check(main.session.battle.orbs.count("wood") == 2, "outside discard phase pool clicks cannot accidentally discard qi")
	main.session.battle.orbs = ["fire", "fire", "wood", "wood", "fire"]
	main.render()
	await main.battle_action("end_turn")
	check(int(main.session.battle.turn) == 1 and main.battle_discarding and main.battle_dock.turn_label.text.contains("还需散去 1 颗"), "over the cap the turn does not end until the player lets an orb go")
	await main.battle_action("discard:fire")
	check(main.session.battle.orbs.size() == 4 and not main.battle_dock.confirm.disabled, "within the cap it can end")
	await main.cancel_battle_selection()
	# 地利 in the foe's corner, and 神识探查 in the record's place (batch eight).
	check(_texts(main.center, "Label").contains("地利 · 山谷"), "the valley's favour for wood is shown")
	_button("探查").pressed.emit()
	var scouted: String = "神识压过对手" if main.session.Combat.scout(main.session).seen else "神识不及对手"
	check(main.battle_scout_open and _texts(main.center, "Label").contains(scouted) and _button("探查") != null, "探查 shows what 神识 makes of the wolf (%s)" % scouted)
	_button("探查").pressed.emit()
	check(not main.battle_scout_open and not main.battle_record_open, "and folds away")
	# 祭出 the worn 兵刃 and 符箓 from the dock (batch five), without taking the turn.
	var sword: String = main.session.Arsenal.equipment_id("sword", 2, "fire", [], 0)
	main.session.add_item(sword, 1)
	main.session.player.equipment.weapon = sword
	main.session.set_item_count("lei_fu", 1)
	main.render()
	check(_button("祭出 · 飞剑") != null and not _button("祭出 · 飞剑").disabled and _button("掌心雷符") != null and _button("掌心雷符").tooltip_text.contains("符箓"), "the dock offers to release the sword and the talisman")
	check(_button("撤离").tooltip_text.contains("能脱身"), "撤离 states the odds of getting away")
	var foe_hp := int(main.session.battle.hp)
	main.session.battle.hp = 500
	var turn := int(main.session.battle.turn)
	await main.battle_action("release")
	check(int(main.session.battle.get("hp", 0)) < 500 and _button("祭出 · 飞剑") != null and _button("祭出 · 飞剑").disabled, "releasing strikes once, then the button rests")
	if not main.session.battle.is_empty():
		await main.battle_action("pill:lei_fu")
		check(main.session.battle.is_empty() or (int(main.session.battle.turn) == turn and int(main.session.battle.talismans) == 1), "a talisman is used without ending the turn")
	# 领域 (domain.gd): from 化神, once a duel, without taking the turn.
	if not main.session.battle.is_empty():
		var realm_before := int(main.session.player.realm)
		main.session.player.realm = 4
		main.session.player["deity"] = {"dao": "fire", "temper": 0, "soul": 0}
		main.session.Dao.ensure(main.session).xp["fire"] = maxi(8000, int(main.session.Dao.state(main.session).xp.get("fire", 0)))
		main.session.battle.orbs = ["wood", "wood", "water"]
		main.render()
		check(_button("展开领域 · 火之领域") != null and not _button("展开领域 · 火之领域").disabled and _button("展开领域 · 火之领域").tooltip_text.contains("火属性神通伤害"), "a 化神 is offered the 火之领域 with its effects")
		var domain_turn := int(main.session.battle.turn)
		await main.battle_action("domain")
		check(main.session.Domain.active(main.session) and int(main.session.battle.turn) == domain_turn and _button("领域已开 · 火之领域") != null and _button("领域已开 · 火之领域").disabled, "unfolding it takes no turn, then the button rests")
		main.session.battle.erase("domain")
		main.session.player.erase("deity")
		main.session.player.realm = realm_before
	main.session.player.equipment.weapon = ""
	if not main.session.battle.is_empty():
		main.session.battle.hp = foe_hp
		main.session.battle.orbs = ["fire", "fire", "fire"]
	main.render()
	await main.skill("fire")
	check(main.session.battle.orbs == ["fire", "fire", "fire"], "selecting a spell reserves qi without spending")
	await main.confirm_battle_selection()
	check(main.session.battle.orbs == ["fire"] and _button("[2] ").disabled, "a cast spends its orbs and disables what the hand no longer covers")
	await _capture("battle")
	root.size = Vector2i(1280, 720)
	await _capture("battle_small")
	check(main.status_label.get_global_rect().end.y <= main.get_global_rect().end.y + 1, "status line inside the small window")
	# 16:9 only: a 1280×720 window, 1080p and 2K all lay out the same 1280×720 canvas, scaled.
	var canvases: Array[Vector2] = []
	for screen: Vector2i in [Vector2i(1280, 720), Vector2i(1920, 1080), Vector2i(2560, 1440)]:
		root.size = screen
		await process_frame
		canvases.append(main.get_global_rect().size)
	check(canvases.all(func(canvas: Vector2) -> bool: return canvas.is_equal_approx(Vector2(1280, 720))), "the window, 1080p and 2K share one 1280×720 layout")
	root.size = Vector2i(1920, 1080)
	main._show_welcome()
	main.continue_saved()
	check(main.started and main.session.battle.get("enemy_id", "") == "wolf", "continue restores the battle")
	main._load_manual()
	check(main.session.player.location == "sect" and main.session.battle.is_empty(), "manual load restores the sect")
	# People where the player stops: listed and opened on demand, never forced.
	main.run(func() -> String: return main.session.travel("market"))
	# The first stop at 云溪 after the opening is 萧凌云's (萧家麒麟子, rival.gd): his scene, then the street.
	check(str(main.session.pending_event.get("id", "")) == "xiao_street", "萧凌云 stops the player in 云溪's street")
	main.session.choose_event("dust")
	# Meeting 沈墨 is played out, then whatever else came with the days.
	while not main.story.is_empty():
		main.close_story()
	main.render()
	check(main.session.pending_event.is_empty() and _button("沈墨 · 云溪药铺掌柜") != null, "people here listed without forcing anything")
	main.set_view("people")
	check(_texts(main.center, "Button").contains("沈墨 · 云溪坊市"), "the 相识 tab lists acquaintances with their whereabouts")
	main.close_overlay()
	var local_root := test_path + "/local_portraits"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(local_root))
	var face := Image.create(16, 20, false, Image.FORMAT_RGB8)
	face.save_png(local_root.path_join("shen_mo.png"))
	main.portrait_root = local_root
	main.session.set_item_count("huichun_grass", 5)
	_button("沈墨 · 云溪药铺掌柜").pressed.emit()
	var portraits: Array = main.center.find_children("*", "TextureRect", true, false)
	check(not portraits.is_empty() and portraits[0].texture.get_width() == 16, "a local image replaces the portrait")
	await _capture("person")
	var card := _texts(main.center, "Label")
	check(card.contains("精明和气") and card.contains("炼气后期") and card.contains("好感 · 初识"), "profile shows who they are and how they feel")
	check(_button("代他收五株回春草") != null and _button("交谈") != null and _button("赠礼") != null, "interactions offered")
	_button("代他收五株回春草").pressed.emit()
	await process_frame
	check(main.session.favor("shen_mo") == 10 and _button("代他收五株回春草").disabled, "interaction applied; the repeat waits for its cooldown")
	check(_texts(main.center, "Label").contains("你交给沈墨五株回春草"), "what just happened shows in a dialogue box on the card")
	_button("交谈").pressed.emit()
	await process_frame
	_button("查看").pressed.emit()
	var said := _texts(main.center, "Label")
	var first_line: String = main.session.content.people.shen_mo.talk[0]
	check(said.contains(first_line) and not said.contains("沈墨：" + first_line), "a talk line is shown under the speaker's name, once")
	var met: Dictionary = main.session.world.people.shen_mo
	check(said.contains("往 来") and said.contains("初识 · " + main.Calendar.date_text(int(met.met_day)) + " · 云溪坊市") and said.contains("交谈 1 次") and said.contains("上回代他收五株回春草"), "the card records when and where you met and what passed between you")
	check(said.contains("近 来") and said.contains("你交给沈墨五株回春草"), "and the latest chronicle entries about them, apart from what was just said")
	_button("离开").pressed.emit()
	check(main.selected_npc.is_empty() and _button("闭关修炼") == null, "back to the market scenes")
	# 编年史: the whole record by kind, newest first, a page at a time.
	main.set_view("chronicle")
	var record := _texts(main.center, "Label")
	check(record.contains("编 年 史  ·  %d 条" % main.session.chronicle.entries.size()) and record.contains("历元 1 年") and record.contains("从此踏上仙途"), "the chronicle view lists the whole record under years")
	var kinds: Array = main.session.content.chronicle.keys() + ["event", "talk", "npc", "story", "letter"]
	check(kinds.all(func(kind: String) -> bool: return main.ChronicleView.groups().any(func(group: Dictionary) -> bool: return kind in group.get("entries", []) )), "every kind of entry has a filter")
	_button("大事").pressed.emit()
	var majors: Array = main.ChronicleView.shown(main)
	check(_button("大事").disabled and not majors.is_empty() and majors.size() < main.session.chronicle.entries.size() and majors.all(func(entry: Dictionary) -> bool: return entry.major), "大事 shows only the entries kept for life")
	_button("人物").pressed.emit()
	check(_texts(main.center, "Label").contains("沈墨") and not _texts(main.center, "Label").contains("你拜入青云山"), "人物 shows dealings with people")
	_button("全部").pressed.emit()
	if main.ChronicleView.page_count(main) > 1:
		_button("较早").pressed.emit()
		check(_texts(main.center, "Label").contains("第 2 / ") and not _button("较近").disabled, "older entries are a page further")
	else:
		check(_button("较早").disabled, "a short record fits on one page")
	main.close_overlay()
	check(main.view == "place", "back from the chronicle")
	# The trading table: goods are laid out, and only 确定 trades them.
	main.select_spot("street")
	_button("交易").pressed.emit()
	check(main.current_screen() == "trade" and _button("筑基丹\n280 灵石") != null and _button("回气丹\n") != null, "交易 lays out the shop's goods")
	var pill_price := 0
	for good: Dictionary in main.session.shop_goods():
		if str(good.item) == "liaoshang_pill":
			pill_price = int(good.price)
	main.session.player.stones = pill_price + 20
	main.session.set_item_count("huichun_grass", 2)
	_button("疗伤丹\n").pressed.emit()
	_button("回春草 ×2\n售").pressed.emit()
	var table := _texts(main.center, "Label")
	check(main.trade.buy == ["liaoshang_pill"] and int(main.trade.sell.get("huichun_grass", 0)) == 1 and main.session.item_count("liaoshang_pill") == 0, "goods are laid on the table, nothing traded yet")
	check(table.contains("灵石  %+d" % (main.session.sell_price("huichun_grass") - pill_price)), "with what it comes to")
	_button("确定").pressed.emit()
	check(main.session.item_count("liaoshang_pill") == 1 and main.session.item_count("huichun_grass") == 1 and main.trade.buy.is_empty(), "确定 sells and buys what is on the table")
	main.close_overlay()
	main.set_view("bag")
	var pill_cell: Button = main.center.find_child("BagCell_liaoshang_pill", true, false)
	check(pill_cell != null, "the inventory grid exposes its pill cell")
	if pill_cell != null:
		pill_cell.pressed.emit()
	await _capture("bag")
	check(_texts(main.center, "Label").contains("疗伤丹 ×1") and _button("服用") != null, "the 行囊 lists items with a use button")
	main.set_bag_filter("pill")
	check(not _texts(main.center, "Label").contains("回春草"), "and filters them by kind")
	main.set_bag_filter("all")
	main.set_view("place")
	# The region map: hidden places stay hidden; picking a node previews the route; departing travels it.
	main.set_view("map")
	await _capture("map")
	check(main.world_map != null and not "ruin" in main.world_map.visible_ids(), "map drawn without undiscovered places")
	check("沈墨" in main.world_map.people_at.get("market", []), "known people marked on the map")
	main.world_map.location_selected.emit("ridge")
	var route_text := _texts(main.center, "Label")
	check(route_text.contains("云溪坊市 → 白鹭渡 → 青石镇 → 松风岭") and route_text.contains("共 8 日"), "shortest route previewed with days")
	check(main.current_screen() == "map" and main.world_map.visible and main.window.get_global_rect().size.y < root.size.y * 0.35 and not main.window.get_global_rect().intersects(main.hud_right.get_global_rect()), "the map fills the screen, the route in a small window")
	# Every place of either region can be seen and pressed: no card, tab or window lies over it.
	var flags_were: Dictionary = main.session.world.flags.duplicate()
	for location: Dictionary in main.session.content.locations.values():
		if location.has("hidden_until"):
			main.session.world.flags[str(location.hidden_until)] = true
	for region_id: String in main.session.content.regions:
		main.set_map_region(region_id)
		await process_frame
		await process_frame
		var cards: Array = [main.hud_left, main.hud_right, main.window] + main.scene_layer.get_children()
		check(main.world_map.region == region_id and main.world_map.visible_ids().size() >= 9, "%s is known whole (%s)" % [region_id, main.world_map.visible_ids()])
		for location_id: String in main.world_map.visible_ids():
			var place: Rect2 = main.world_map.place_rect(location_id)
			check(Rect2(0, 0, 1280, 720).encloses(place), "%s is on the screen (%s)" % [location_id, place])
			for cover: Control in cards:
				check(not cover.get_global_rect().intersects(place), "%s is not covered (%s, %s by %s)" % [location_id, place, cover.get_global_rect(), cover.get_class()])
	main.session.world.flags = flags_were
	main.set_map_region("")
	_button("启程前往松风岭").pressed.emit()
	await process_frame
	check(main.presenting and main.world_map.visible and main.session.player.location == "ridge", "the rules walk the route at once; the map plays it back")
	var walk := await _watch_walk()
	check(walk.marked and walk.dates > 2, "the traveller walks the legs while the date moves")
	check(main.world_map.figure.get("texture") is Texture2D and main.world_map.figure.region.size.x > 0.0, "the traveller is the hero's figure, not a mark")
	check(main.session.player.location == "ridge" and main.view == "place" and main.world_map.traveller == null and not main.world_map.visible, "arriving enters the place")
	# The same walk again on a map of its own, then with a key pressed on the way: it is over far sooner.
	var spent: Array[int] = []
	for hurried: bool in [false, true]:
		var from := Time.get_ticks_msec()
		if hurried:
			create_timer(0.1).timeout.connect(func() -> void:
				var key := InputEventKey.new()
				key.keycode = KEY_SPACE
				key.pressed = true
				main.world_map._input(key))
		await main.world_map.walk("market", [{"to": "ridge", "days": 12}] as Array[Dictionary], func(_index: int, _progress: float) -> void: pass)
		spent.append(Time.get_ticks_msec() - from)
	check(spent[1] < spent[0] * 0.6 and main.world_map.traveller == null, "a key hurries the road (%s ms)" % [spent])
	check(main.audio.last_cue == "arrive" and main.audio.music_key == "ridge", "arrival cue and local music")
	# The small things of a day are heard too: stones paid, a herb gathered, an art understood.
	for told: Array in [["stones", func() -> void: main.session.player.stones = int(main.session.player.stones) + 1], ["gather", func() -> void: main.session.add_item("ninglu_grass", 1)], ["learn", func() -> void: main.session.player.layers["sword"] = {"layer": 9, "practice": 0}]]:
		var heard_before: Dictionary = main._cue_state()
		var kept_layers: Dictionary = main.session.player.get("layers", {}).duplicate(true)
		(told[1] as Callable).call()
		main._cue_changes(heard_before)
		check(main.audio.last_cue == str(told[0]), "%s is heard" % told[0])
		main.session.player.layers = kept_layers
	main.session.player.stones = int(main.session.player.stones) - 1
	main.session.set_item_count("ninglu_grass", main.session.item_count("ninglu_grass") - 1)
	# A journey cut short (by an encounter or an event) is continued from the HUD, walked on the map.
	main.session.player.journey = {"to": "ferry"}
	main.render()
	check(main.journey_button != null and not main.journey_button.disabled, "an unfinished journey offers 继续赶路")
	main.journey_button.pressed.emit()
	await process_frame
	check(main.current_screen() == "map", "continuing goes back to the map")
	walk = await _watch_walk()
	check(walk.marked and main.session.player.location == "ferry" and main.view == "place" and main.session.player.journey.is_empty(), "and walks the rest of the way")
	# Story moments: a person met in a scene of their own, a choice event and a moment without a choice.
	var art: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/art.json"))
	check(art.event_art.keys().all(func(id: String) -> bool: return main.session.content.events.has(id)) and art.person_art.keys().all(func(id: String) -> bool: return main.session.content.people.has(id)), "story art points at real events and people")
	check((art.event_art.values() + art.person_art.values()).all(func(path: String) -> bool: return ResourceLoader.exists(path)), "and every story illustration exists")
	main.run(func() -> String: return main.session.travel("town"))
	check(main.center.modulate.a < 1.0, "a new place fades in")
	await create_timer(0.4).timeout
	check(is_equal_approx(main.center.modulate.a, 1.0), "and settles fully visible")
	# A friend's 传音 sometimes arrives on the way and waits as a story moment (an old timing-dependent
	# difference between runs, docs/MCS_ROADMAP_20261028.md batch 5 part 2): read it first.
	while not main.story.is_empty():
		main.close_story()
	if "storyteller" in main.session.present_npcs():
		main.open_person("storyteller")
		check(_button("离开") != null and _texts(main.center, "Label").contains(main.session.person("storyteller").name), "the storyteller profile keeps its name and exit beside interaction choices")
		main.close_person()
	# The first of them is a scene; what comes every three years after is told at once.
	main.session.world.flags.erase("night_seen")
	main.session.pending_event = {"id": "night_market", "day": int(main.session.world.day)}
	main.render()
	check(_button("随意逛逛") == null and _button("继续") != null, "the first night market is played out")
	main.session.pending_event = {}
	main.render()
	main.session.world.flags["night_seen"] = true
	main.session.pending_event = {"id": "night_market", "day": int(main.session.world.day)}
	main.render()
	check(_has_art("yunxi_night_market") and _button("随意逛逛") != null and main.window.get_global_rect().position.y > 360, "an event fills the screen with its illustration, its words and choices in a box along the bottom")
	# However many choices there are, all of them show without scrolling.
	main.session.pending_event = {"id": "wr_share", "day": int(main.session.world.day)}
	main.scene_step = 0
	main.render()
	main.scene_skip()
	await create_timer(0.4).timeout
	check(main.center.size.y <= main.center.get_parent().size.y + 1.0 and main.window.offset_top < main._telling_top, "a scene's box grows until every choice shows")
	main.session.pending_event = {}
	main.render()
	var rampage_day: int = main.Calendar.to_day(12, 3, 1)
	main.run(func() -> String:
		main.session.advance_days(rampage_day - int(main.session.world.day))
		return "")
	check(main.story.get("event", "") == "serpent_rampage" and _has_art("serpent_rampage") and _texts(main.center, "Label").contains("妖蟒之乱"), "the serpent breaking out is staged with its illustration")
	var typing := func() -> bool: return main.center.find_children("*", "Label", true, false).any(func(text: Label) -> bool: return text.visible_ratio < 1.0)
	check(typing.call(), "the story text types itself out")
	main.render()
	check(not typing.call(), "and is not typed again when the same scene is redrawn")
	main.Settings.set_text_speed(main, "instant")
	main._typed = {}
	main.render()
	check(not typing.call(), "instant text speed shows it at once")
	main.Settings.set_text_speed(main, "fast")
	_button("继续").pressed.emit()
	check(main.story.is_empty() and main.current_screen() == "place" and _texts(main.scene_layer, "Label").contains("青石镇"), "继续 returns to the place")
	# The panel's 系统 tab: saving, loading, a new journey and the settings.
	main.set_view("system")
	check(main.save_button.text == "保存 F5" and _button("新旅程") != null and _button("设置") != null, "the 系统 tab holds saving, loading, a new journey and the settings")
	var sheet: Control = main.find_child("LifeSheet", true, false)
	check(sheet != null and _texts(sheet, "Label").contains(str(main.session.player.name)) and _texts(sheet, "Label").contains("此生大事") and main.SystemView.tally(main.session).size() == 8, "and this life on a sheet of paper")
	_button("设置").pressed.emit()
	check(main.settings_dialog.visible, "the settings open from the 系统 tab")
	main.settings_dialog.hide()
	# Audio settings persist outside the save files.
	main._open_settings()
	var music_slider: HSlider = main.settings_dialog.find_child("Music", true, false)
	music_slider.value = 0.3
	main.settings_dialog.hide()
	check(is_equal_approx(float(main.audio.volumes.Music), 0.3) and FileAccess.file_exists(test_path + "/settings.cfg"), "volume change applied and saved")
	var tabs: TabContainer = main.settings_dialog.find_children("*", "TabContainer", true, false)[0]
	check(tabs.get_tab_count() == 4 and tabs.get_tab_title(2) == "按键" and main.settings_controls.speeds.selected == 1, "the settings dialog has sound, screen, key and game pages")
	# No page pushes the window, with its 完成, past the screen.
	main._open_settings()
	for page: int in 4:
		tabs.current_tab = page
		await process_frame
		await process_frame
		var window: AcceptDialog = main.settings_dialog
		check(window.position.y >= 0 and window.position.y + window.size.y <= 720 and window.position.x >= 0, "the settings page %d fits the screen (%s, %s)" % [page, window.position, window.size])
	tabs.current_tab = 0
	main.settings_dialog.hide()
	# The other preferences share the settings file with the volumes.
	main.Settings.set_text_speed(main, "slow")
	main.Settings.set_duel_speed(main, "faster")
	main.Settings.set_duel_speed(main, "nonsense")
	main.audio.set_volume("SFX", 0.5)
	var config := ConfigFile.new()
	config.load(test_path + "/settings.cfg")
	check(is_equal_approx(float(config.get_value("audio", "Music", 0.0)), 0.3) and config.get_value("text", "speed", "") == "slow", "volumes and the other settings keep each other in the settings file")
	main.Settings.begin_binding(main, "save")
	var key := InputEventKey.new()
	key.keycode = KEY_F6
	key.pressed = true
	main.settings_dialog.window_input.emit(key)
	check(main.keys.save == KEY_F6 and main.binding_action.is_empty() and main.save_button.text == "保存 F6", "a key is rebound by pressing it in the dialog")
	main.Settings.bind_key(main, "release", KEY_1)
	check(main.keys.release == KEY_1 and main.keys.skill_1 == KEY_D, "taking another action's key swaps the two")
	check(not main.Settings.bind_key(main, "load", KEY_ESCAPE), "the dialog's own keys cannot be bound")
	main.Settings.begin_binding(main, "load")
	var escape := InputEventKey.new()
	escape.keycode = KEY_ESCAPE
	escape.pressed = true
	main.settings_dialog.window_input.emit(escape)
	check(main.keys.load == KEY_F9 and main.binding_action.is_empty(), "Esc cancels a binding")
	main.Settings.load_state(main)
	check(main.keys.save == KEY_F6 and main.keys.release == KEY_1 and main.text_speed == "slow" and main.duel_speed == "faster", "settings are read back from the file")
	var press := InputEventKey.new()
	press.keycode = KEY_F6
	press.pressed = true
	main._unhandled_key_input(press)
	check(main.status_label.text.begins_with("手动存档已保存"), "the rebound key saves")
	main.Settings.reset_keys(main)
	check(main.keys == main.Settings.DEFAULT_KEYS and main.save_button.text == "保存 F5", "default keys restored")
	config.load(test_path + "/settings.cfg")
	config.set_value("controls", "keys", {"save": KEY_F2, "load": KEY_F2})
	config.set_value("display", "fullscreen", 1)
	config.set_value("saves", "autosave", "no")
	config.save(test_path + "/settings.cfg")
	main.Settings.load_state(main)
	check(main.keys == main.Settings.DEFAULT_KEYS and not main.fullscreen and main.autosave_enabled, "malformed settings fall back to the defaults")
	# A file from before 结束回合: 守御 was on Space, which now ends the turn; other keys are kept.
	config.set_value("controls", "keys", {"save": KEY_F6, "load": KEY_F9, "skill_1": KEY_1, "skill_2": KEY_2, "skill_3": KEY_3, "skill_4": KEY_4, "guard": KEY_SPACE})
	config.save(test_path + "/settings.cfg")
	main.Settings.load_state(main)
	check(main.keys.save == KEY_F6 and main.keys.end_turn == KEY_SPACE and not main.keys.has("guard"), "an older key file gives Space to 结束回合 and keeps its other keys")
	config.set_value("controls", "keys", {"save": KEY_F5, "load": KEY_F9, "skill_1": KEY_1, "skill_2": KEY_2, "skill_3": KEY_3, "skill_4": KEY_4, "guard": KEY_Q})
	config.save(test_path + "/settings.cfg")
	main.Settings.load_state(main)
	check(not main.keys.has("guard") and main.keys.end_turn == KEY_SPACE, "retired 守御 bindings are ignored")
	main.Settings.reset_keys(main)
	main.close_overlay()
	# Movement in a duel can be turned off, and stays off.
	main.Settings.set_motion(main, false)
	main.motion_enabled = true
	main.Settings.load_state(main)
	check(not main.motion_enabled, "no shaking is remembered")
	main.Settings.set_motion(main, true)
	# With auto-save off only manual saves are written, and 继续旅程 reads the newer save.
	main.Settings.set_autosave(main, false)
	var generation: int = main.auto_store.generation
	main.select_spot(str(main.session.content.locations[main.session.player.location].spots[0].id))
	_button("停留  ·  1 日").pressed.emit()
	check(main.auto_store.generation == generation and main.autosave_error.is_empty(), "with auto-save off, actions leave the auto save alone")
	main._ask_new_game()
	check(main.new_game_dialog.dialog_text.contains("自动存档已关闭"), "a new journey warns that nothing is saved automatically")
	main.new_game_dialog.hide()
	# Saves are told apart by their file times, which count whole seconds.
	await create_timer(1.1).timeout
	main._save_manual()
	var saved_day: int = int(main.session.world.day)
	main._show_welcome()
	main.continue_saved()
	check(main.started and int(main.session.world.day) == saved_day and main.manual_store.saved_at() > main.auto_store.saved_at(), "continue reads the newer manual save")
	main.Settings.set_autosave(main, true)
	main.Settings.set_text_speed(main, "fast")
	# The sect's page: standing, promotion, stipend, exchange and donations, handled at the 执事堂.
	main.run(func() -> String: return main.session.travel("sect"))
	# 许清和's first scene may be waiting at the window; it is answered before the page is opened.
	if str(main.session.pending_event.get("id", "")) == "xu_dew":
		main.run(func() -> String: return main.session.choose_event("name"))
	check(main.session.pending_event.is_empty(), "nothing else waits at the gate")
	main.set_view("sect")
	var sect_text := _texts(main.center, "Label")
	check(sect_text.contains("青云剑宗 · 外门弟子") and sect_text.contains("晋升外门精英") and sect_text.contains("宗门兑换") and _button("申请晋升") != null and _button("申请晋升").disabled and _button("回气丹\n8 贡献") != null, "the 宗门 page shows the standing, the next rank and the exchange")
	main.session.player.contribution = 20
	main.render()
	_button("回气丹\n8 贡献").pressed.emit()
	check(main.session.item_count("huiqi_pill") >= 1 and int(main.session.player.contribution) == 12, "and exchanges there")
	# Alchemy at the 静室: the page sets out a brew and its odds before the furnace is lit.
	main.set_view("place")
	main.select_spot("chamber")
	check(_button("开炉炼丹") != null, "the 静室 offers alchemy")
	_button("开炉炼丹").pressed.emit()
	check(main.view == "alchemy" and _texts(main.center, "Label").contains("还不会任何丹方"), "without a recipe the page says where to find one")
	main.session.set_item_count("recipe_liaoshang", 1)
	main.set_view("bag")
	var recipe_cell: Button = main.center.find_child("BagCell_recipe_liaoshang", true, false)
	check(recipe_cell != null, "recipe is selectable in the inventory grid")
	if recipe_cell != null:
		recipe_cell.pressed.emit()
	check(_button("研读") != null, "a 丹方 in the 行囊 is read, not swallowed")
	if _button("研读") != null:
		_button("研读").pressed.emit()
	main.session.set_item_count("huichun_grass", 4)
	main.open_alchemy()
	var brew_text := _texts(main.center, "Label")
	check(brew_text.contains("主药") and brew_text.contains("活血 1") and brew_text.contains("寒热相济") and brew_text.contains("成丹把握 70%") and brew_text.contains("成丹 1 枚"), "the page shows the four slots, what they give and the odds")
	main.alchemy_plan.guide = {"herb": "", "count": 0}
	main.render()
	check(_texts(main.center, "Label").contains("寒热不平") and _button("开炉").disabled, "leaving out the 药引 would make 废丹, so the furnace stays cold")
	_button("配药引").pressed.emit()
	check(str(main.alchemy_plan.guide.herb) == "huichun_grass" and not _button("开炉").disabled, "配药引 puts a fitting herb back")
	main.session.fortune = {"alchemy": 0.0, "alchemy_fine": 0.99}
	var pills_before: int = main.session.item_count("liaoshang_pill")
	_button("开炉").pressed.emit()
	check(main.view == "alchemy" and main.session.item_count("liaoshang_pill") == pills_before + 1 and main.session.item_count("huichun_grass") == 0, "lighting the furnace brews and stays on the page")
	await _capture("alchemy")
	main.session.fortune = {}
	# The brew took days: word may have come meanwhile.
	main.story = {}
	# 自家洞府 at 南明城: bought on its page, then rooms to open.
	var home_from: String = main.session.player.location
	var home_realm := int(main.session.player.realm)
	main.session.world.flags["tiannan_known"] = true
	main.session.player.location = "nanming"
	main.session.player.realm = 1
	main.session.player.stones = int(main.session.player.stones) + 5000
	main.set_view("estate")
	check(_button("买下赤岩洞府") != null and not _button("买下赤岩洞府").disabled, "the estate page offers the city's estate")
	_button("买下赤岩洞府").pressed.emit()
	# Having an estate is a 大事: its card comes first.
	if _button("继续") != null:
		_button("继续").pressed.emit()
	check(main.session.Estate.owned(main.session) and _button("开丹房") != null and _button("修成二阶灵眼") != null and _screen("Label").contains("闭关收益"), "once bought, its rooms and grades are there to improve")
	main.session.player.estate = {}
	main.session.Estate.sync(main.session)
	main.session.player.location = home_from
	main.session.player.realm = home_realm
	main.set_view("place")
	# The 灵田 at the 洞府, once an inner disciple.
	main.session.player.rank = main.session.Sect.rank_index(main.session, "inner")
	main.session.set_item_count("huichun_grass", 1)
	main.set_view("place")
	main.select_spot("abode")
	check(_button("照料灵田") != null, "an inner disciple's 洞府 has a field")
	_button("照料灵田").pressed.emit()
	check(main.view == "field" and _texts(main.center, "Label").contains("洞府灵田 · 下品灵田") and _button("种回春草") != null, "the field page shows the plots and what can be planted")
	_button("种回春草").pressed.emit()
	check(_texts(main.center, "Label").contains("回春草 · 还需"), "a planted herb shows when it ripens")
	await _capture("field")
	main.session.player.rank = 0
	main.session.player.field = {"grade": 0, "plots": []}
	main.set_view("place")
	# 消息 keeps what was said lately; 品级 colors follow 白绿蓝紫橙红.
	main.set_view("messages")
	check(_texts(main.center, "Label").contains("近来消息") and _texts(main.center, "Label").contains("灵田"), "the 消息 tab keeps the latest records")
	check(main.session.content.rarity_of(main.session.content.item("foundation_pill")) == 2 and main.grade_color(main.session.content.item("qiannian_shiru")) == Color("#e59d52") and main.session.content.rarity_of(main.session.content.technique("t:bolt:metal:1::15")) == 0, "items and techniques are graded by color")
	main.set_view("place")
	# An auction takes the screen: the lot, the price and who holds it, the bidders, and the raises.
	main.run(func() -> String: return main.session.travel("market"))
	# 云溪's own occasions may meet the arrival: watch them first.
	while not main.session.pending_event.is_empty():
		main.choose("watch" if main.session.pending_definition().choices.any(func(choice: Dictionary) -> bool: return choice.id == "watch") else str(main.session.pending_definition().choices.filter(func(choice: Dictionary) -> bool: return main.session.choice_available(choice))[0].id))
	main.story = {}
	main.session.player.stones = 500
	main.session.Auctions.open(main.session, "night_market")
	main.render()
	check(main.current_screen() == "full" and _texts(main.center, "Label").contains("云溪夜市拍卖摊") and _texts(main.center, "Label").contains("第 1 / 3 件") and _button("出价") != null and _button("放弃此件") != null, "an auction takes the screen with the lot and the raises")
	check(main.session.auction.bidders.all(func(person_id: String) -> bool: return _texts(main.center, "Label").contains(main.session.person(person_id).name)), "the bidders sit around the room")
	main.set_guide_enabled(true)
	check(_texts(main.center, "Label").contains("教学 · 拍卖"), "the first auction explains the bidding")
	main.set_guide_enabled(false)
	await _capture("auction")
	var guard := 0
	while not main.session.auction.is_empty() and guard < 100:
		guard += 1
		if _button("放弃此件").disabled:
			break
		_button("放弃此件").pressed.emit()
	check(main.session.auction.is_empty() and main.current_screen() == "place", "letting every lot go ends it and returns to the place")
	# Breaking through: the rules decide, and a realm reached has its own screen until 确定.
	main.run(func() -> String: return main.session.travel("sect"))
	main.session.player.stage = 3
	main.session.player.xp = 8000
	main.session.set_item_count("foundation_pill", 1)
	main.session.refresh_realm_stats()
	main.set_view("breakthrough")
	var plan_text := _texts(main.center, "Label")
	check(plan_text.contains("✓  修为  8000 / 8000") and plan_text.contains("服筑基丹 1 枚") and plan_text.contains("真元  ") and plan_text.contains("亲手筑基") and plan_text.contains("资质 · ") and not _button("开始突破").disabled, "the 突破 tab lays out the plan and its odds")
	check(plan_text.contains("若失败") and plan_text.contains("性命无碍"), "and what failing would cost")
	main.session.set_item_count("foundation_pill", 2)
	main.render()
	var odds_one: String = _texts(main.center, "Label")
	_button("+").pressed.emit()
	check(_texts(main.center, "Label").contains("服筑基丹 2 枚") and _texts(main.center, "Label").contains("筑基丹 ×2 +40") and _texts(main.center, "Label") != odds_one, "a second pill raises the odds by less than the first")
	_button("−").pressed.emit()
	# What the scroll is telling is left out of the line at the top.
	var was_told: Dictionary = main.story
	main.story = {"event": "", "title": "口信", "text": "许清和翻出一本簿子，念了一遍给你听。\n\n你都记下了，一个字也没漏掉吧？", "mark": 0}
	main.notice("在青云山停留 10 日。 许清和翻出一本簿子，念了一遍给你听。 修为 +70。")
	check(main.status_label.text.contains("停留 10 日。 修为 +70") and not main.status_label.text.contains("簿子"), "a story told below is not repeated above: " + main.status_label.text)
	main.story = was_told
	# 筑基 (founding.gd, founding_view.gd): the odds become the 真元 of a stage that presses qi into 灵液.
	main.session.fortune = {"demon": 0.99}
	_button("开始突破").pressed.emit()
	while not main.story.is_empty():
		main.close_story()
	var laying := _texts(main.center, "Label")
	check(main.current_screen() == "full" and not main.session.founding.is_empty() and laying.contains("筑基 · 第 1 / 9 回合") and laying.contains("真元 ") and laying.contains("灵液 0 / 100") and _button("回合结束") != null, "the stage takes the screen: the round, the 真元, the 灵液 and the 丹田")
	check(not laying.contains("接下委托") and laying.contains("闭关期满"), "the record tells the stage alone")
	await _capture("founding")
	main.session.founding.orbs = ["metal", "metal", "wood"]
	main.render()
	# Set by hand, the qi came and went without a 秘术: that is not to be counted.
	main.founding_shown.flights = []
	main.founding_shown.floats = []
	_button("凝液").pressed.emit()
	check(main.forming_selection == "ningye" and main.forming_payment == ["metal", "metal"] and not _button("确定").disabled, "picking 凝液 chooses two of a kind")
	_button("确定").pressed.emit()
	check(int(main.session.founding.liquid) == 9 and main.session.founding.orbs == ["wood"] and _texts(main.center, "Label").contains("灵液 9 / 100"), "confirmed, the qi becomes 灵液")
	var glass: Control = main.scene_layer.get_node_or_null("FoundingScene")
	check(glass != null and main.founding_shown.flights.filter(func(flight: Dictionary) -> bool: return flight.way == "spent").size() == 2 and main.founding_shown.floats.any(func(words: Dictionary) -> bool: return words.text == "灵液 +9"), "the two qi are seen flying in")
	var level := float(main.founding_shown.level)
	for tick: int in 12:
		glass._process(0.12)
	check(level < 1.0 and is_equal_approx(float(main.founding_shown.level), 9.0) and main.founding_shown.flights.is_empty(), "then the 灵液 rises to where it stands")
	main.forming_orb("wood")
	check(main.founding_shown.flights.any(func(flight: Dictionary) -> bool: return flight.way == "off"), "qi let go drifts away")
	main.session.founding.orbs = ["wood"]
	main.guide_enabled = true
	var known_tips: Array = main.session.player.get("taught", []).duplicate()
	main.session.player.taught = main.Guide.tips().map(func(tip: Dictionary) -> String: return str(tip.id)).filter(func(id: String) -> bool: return id != "founding")
	main.render()
	check(main.tip_card != null and _screen("Label").contains("凝液用两颗同属（灵液 +9）") and not _screen("Label").contains("{"), "the card tells the stage's own numbers")
	main.session.player.taught = known_tips
	main.guide_enabled = false
	# A failed attempt: the 灵液 short at the last round; the pill is spent, xp falls back, and the
	# outcome has its own screen.
	main.session.founding.round = 9
	main.session.founding.orbs = []
	main.render()
	_button("收功筑基").pressed.emit()
	check(main.current_screen() == "full" and _texts(main.center, "Label").contains("冲 关 失 败") and int(main.session.player.xp) == 7840 and main.session.injured() and main.session.player.realm == 0, "a failed breakthrough is shown on its own screen")
	_button("确定").pressed.emit()
	# 心魔 first, then success.
	main.session.player.xp = 8000
	main.session.player.mind = 10
	main.session.fortune = {"demon": 0.0}
	main.set_view("breakthrough")
	check(_texts(main.center, "Label").contains("前车之鉴") and _texts(main.center, "Label").contains("心魔"), "a lesson learned and the threat of 心魔 show in the odds")
	_button("开始突破").pressed.emit()
	check(main.current_screen() == "full" and main.session.pending_event.get("id", "") == "heart_demon" and _button("继续") != null, "心魔 has something to say first")
	main.scene_skip()
	check(_button("紧守灵台") != null, "心魔 comes as a choice")
	_button("紧守灵台").pressed.emit()
	while not main.story.is_empty():
		main.close_story()
	check(not main.session.founding.is_empty(), "past 心魔, the stage opens")
	main.session.founding.round = 9
	main.session.founding.liquid = 125
	main.session.founding.orbs = []
	main.render()
	_button("收功筑基").pressed.emit()
	check(main.current_screen() == "full" and _texts(main.center, "Label").contains("筑基") and _texts(main.center, "Label").contains("寿元 120 → 220 年") and _texts(main.center, "Label").contains("根基 · "), "a realm reached is shown on its own screen, with its grade")
	_button("确定").pressed.emit()
	check(main.ceremony.is_empty() and main.view == "place" and main.session.player.realm == 1, "确定 returns to the place")
	# 结丹 (forming.gd, forming_view.gd): the odds become the 道基 of a stage played with qi.
	var xp_was := int(main.session.player.xp)
	main.session.player.stage = 3
	main.session.player.xp = 30000
	main.session.player.mind = 200
	main.session.refresh_realm_stats()
	main.session.fortune = {"demon": 0.99, "grade": 0.99}
	main.set_view("breakthrough")
	check(_texts(main.center, "Label").contains("道基  ") and _texts(main.center, "Label").contains("亲手结丹"), "the 突破 tab for 金丹 tells of the stage and its 道基")
	_button("开始突破").pressed.emit()
	# Words that came during the retreat's months are read first.
	while not main.story.is_empty():
		main.close_story()
	var stage_text := _texts(main.center, "Label")
	check(main.current_screen() == "full" and not main.session.forming.is_empty() and stage_text.contains("结丹 · 第 1 / 9 回合") and stage_text.contains("道基 ") and _button("回合结束") != null and _button("顺其自然") != null, "the stage takes the screen: the round, the 道基, the core and the 丹田")
	await _capture("forming")
	main.session.forming.orbs = ["metal", "wood", "fire"]
	main.render()
	_button("调息").pressed.emit()
	check(main.forming_selection == "tiaoxi" and main.forming_payment.size() == 2 and _button("确定") != null and not _button("确定").disabled, "picking 调息 chooses its qi, ready to confirm")
	var steady_before := int(main.session.forming.stability)
	main.session.forming.stability = int(main.session.forming.most) - 10
	_button("确定").pressed.emit()
	check(main.forming_selection.is_empty() and main.session.forming.orbs.size() == 1 and int(main.session.forming.stability) > int(main.session.forming.most) - 10, "confirmed, the qi is spent and the 道基 shored up (%d)" % steady_before)
	_button("顺其自然").pressed.emit()
	check(main.session.forming.is_empty() and (str(main.session.battle.get("context", "")) == "tribulation" or main.ceremony.get("failed", false)), "played out, the core waits on its 天劫, or the attempt failed")
	main.session.battle.clear()
	main.session.player.erase("tribulation")
	main.session.player.erase("core_kind")
	main.session.player.xp = xp_was
	main.session.player.stage = 0
	main.session.player["injury_until"] = 0
	main.ceremony = {}
	main.session.refresh_realm_stats()
	main.set_view("place")
	# 结婴 (nascent.gd, nascent_view.gd): the odds become the 意志; the core is shattered, then 心魔.
	var infant_realm_was := int(main.session.player.realm)
	var infant_lessons_was := int(main.session.player.get("lessons", 0))
	main.session.player.realm = 2
	main.session.player.stage = 3
	main.session.player.core_grade = 4
	main.session.player["core_kind"] = {"id": "pure", "elements": ["fire"]}
	main.session.player.xp = 80000
	main.session.player.mind = 210
	main.session.refresh_realm_stats()
	main.session.player.hp = main.session.player.max_hp
	main.set_view("breakthrough")
	check(_texts(main.center, "Label").contains("意志  ") and _texts(main.center, "Label").contains("亲手结婴") and not _texts(main.center, "Label").contains("心魔丛生"), "the 突破 tab for 元婴 tells of the stage and its 意志, no 心魔 before it")
	_button("开始突破").pressed.emit()
	while not main.story.is_empty():
		main.close_story()
	var infant_text := _texts(main.center, "Label")
	check(main.current_screen() == "full" and not main.session.nascent.is_empty() and infant_text.contains("结婴 · 第 1 / 9 回合") and infant_text.contains("意志 ") and infant_text.contains("金丹丹坚") and _button("回合结束") != null, "the stage takes the screen: the round, the 意志, the core and the 丹田")
	await _capture("nascent")
	main.session.nascent.orbs = ["fire", "fire", "fire"]
	main.session.nascent.core = 1
	main.render()
	_button("碎丹诀").pressed.emit()
	check(main.forming_selection == "suidan" and main.forming_payment.size() == 3 and not _button("确定").disabled, "picking 碎丹诀 chooses its qi")
	_button("确定").pressed.emit()
	infant_text = _texts(main.center, "Label")
	check(main.session.Nascent.shattered(main.session) and infant_text.contains("心魔魔势") and infant_text.contains(str(main.session.Nascent.thought(main.session).name)), "the core shattered, the 心魔 and its 念 show (%s)" % str(main.session.nascent.thought))
	await _capture("nascent_demon")
	_button("顺其自然").pressed.emit()
	check(main.session.nascent.is_empty() and (str(main.session.battle.get("context", "")) == "tribulation" or main.ceremony.get("failed", false)), "played out, the 元婴 waits on its 天劫, or the attempt failed")
	main.session.battle.clear()
	main.session.player.erase("tribulation")
	main.session.player.erase("core_kind")
	main.session.player.realm = infant_realm_was
	main.session.player.core_grade = 0
	main.session.player.xp = xp_was
	main.session.player.stage = 0
	main.session.player["injury_until"] = 0
	main.session.player["lessons"] = infant_lessons_was
	main.ceremony = {}
	main.session.refresh_realm_stats()
	main.session.player.hp = main.session.player.max_hp
	main.set_view("place")
	# 化神 (deifying.gd, deifying_view.gd): a 道 merged with; 仙性 raced against 凡性.
	main.session.player.realm = 3
	main.session.player.stage = 3
	main.session.player.xp = 200000
	main.session.player.mind = 420
	main.session.refresh_realm_stats()
	main.session.player.hp = main.session.player.max_hp
	main.set_view("breakthrough")
	check(_texts(main.center, "Label").contains("合道") and _button("开始突破").disabled, "the 突破 tab for 化神 asks a 道 far enough along")
	main.session.Dao.ensure(main.session).xp["fire"] = 150000
	main.render()
	var merge_text := _texts(main.center, "Label")
	check(merge_text.contains("开局仙性  ") and merge_text.contains("亲手化神") and _button("火道 · 大道已成") != null and not _button("开始突破").disabled, "with one, it offers the 道 and tells the opening 仙性")
	_button("开始突破").pressed.emit()
	while not main.story.is_empty():
		main.close_story()
	var deity_text := _texts(main.center, "Label")
	check(main.current_screen() == "full" and not main.session.deifying.is_empty() and deity_text.contains("化神 · 第 1 回合 · 以火道合道") and deity_text.contains("仙性 ") and deity_text.contains("淬体 0") and _button("感应法") != null, "the stage takes the screen: the round, the 道, the race and the 丹田")
	await _capture("deifying")
	main.session.deifying.orbs = ["metal", "wood", "earth"]
	main.render()
	var immortal_before := int(main.session.deifying.immortal)
	_button("感应法").pressed.emit()
	_button("确定").pressed.emit()
	check(int(main.session.deifying.immortal) == immortal_before + 7, "感应法 confirmed raises the 仙性")
	_button("顺其自然").pressed.emit()
	check(main.session.deifying.is_empty() and (str(main.session.battle.get("context", "")) == "tribulation" or main.ceremony.get("failed", false)), "played out, the 化神 waits on its 天劫, or the attempt failed")
	main.session.battle.clear()
	main.session.player.erase("tribulation")
	main.session.player.erase("deity")
	main.session.Dao.ensure(main.session).xp.erase("fire")
	main.session.player.realm = infant_realm_was
	main.session.player.xp = xp_was
	main.session.player.stage = 0
	main.session.player["injury_until"] = 0
	main.session.player["lessons"] = infant_lessons_was
	main.ceremony = {}
	main.session.refresh_realm_stats()
	main.session.player.hp = main.session.player.max_hp
	main.set_view("place")
	# 客卿 at a sect's gate (guest.gd): offered there, open to a 青云 disciple too (the sects do not clash).
	main.session.world.flags["tiannan_known"] = true
	main.session.world.flags["guest_invite_chixiao"] = true
	main.session.player.location = "chixiao_gate"
	main.set_view("place")
	main.select_spot("pavilion")
	var guest_button: Button = _button("应邀做赤霄门客卿")
	check(guest_button != null and not guest_button.disabled and guest_button.tooltip_text.contains("客卿"), "赤霄's 迎客亭 offers the guest's place, open to a 青云 disciple")
	# 天南散修盟 (league.gd): 云溪's lamp is closed to a disciple; a wanderer's page shows the membership.
	main.session.player.location = "market"
	main.set_view("place")
	main.select_spot("lamp")
	var lamp: Button = _button("加入天南散修盟")
	check(lamp != null and lamp.disabled and lamp.tooltip_text.contains("宗门"), "云溪's 青灯茶舍 offers the alliance, closed to a disciple")
	var sect_was: String = main.session.affiliation()
	main.session.player.affiliation = ""
	main.session.league_join()
	check(main.session.pending_event.get("id", "") == "league_lamp", "云溪's lamp takes the newcomer in with a scene")
	main.session.choose_event("none")
	# Another occasion due here may follow at once; it is not what is tried.
	main.session.pending_event = {}
	main.set_view("sect")
	check(_texts(main.center, "Label").contains("天南散修盟 · 云溪分舵入盟 · 声望 0"), "a member's 散修 page shows the branch and the standing")
	main.session.league_leave()
	main.session.player.affiliation = sect_was
	# 天骄榜 (tianji.gd): 云溪's 榜亭 opens the scrolls; a 筑基 sees the last five within reach.
	main.set_view("place")
	main.select_spot("tianji_board")
	var board_button: Button = _button("观天骄榜")
	check(board_button != null and not board_button.disabled, "云溪's 榜亭 shows the 天骄榜")
	var board_realm_was := int(main.session.player.realm)
	main.session.player.realm = 1
	main.set_view("tianji")
	var board_texts: String = _texts(main.center, "Label")
	check(board_texts.contains("天骄榜") and board_texts.contains("第 30") and board_texts.contains("榜上还没有你的名字"), "the 筑基卷 lists thirty names, the player not among them")
	var sends: Array = main.center.find_children("*", "Button", true, false).filter(func(button: Button) -> bool: return button.text == "递战帖")
	check(sends.size() == 5, "five names within reach of an unranked 筑基")
	main.session.Tianji.place(main.session, "zhuji", 12)
	main.set_view("tianji")
	check(_texts(main.center, "Label").contains("你在天骄榜·筑基卷第 12"), "the player's seat on the scroll")
	main.session.world.tianji.zhuji.order.erase("player")
	main.session.world.tianji.zhuji.order.append("f99")
	main.session.player.realm = board_realm_was
	main.set_view("place")
	# 护送 at 青石镇's 镇口木栅 (series.gd), fought as a pack with a target to pick (群敌).
	main.session.player.location = "town"
	var stage_was := int(main.session.player.stage)
	main.session.player.stage = maxi(stage_was, 2)
	# 筑基后期 brings 顾长庚's word on the 金丹 (结丹之备); let it come before the escort is taken.
	main.session.Storylines.update(main.session)
	main.set_view("place")
	main.select_spot("palisade")
	check(_button("接下 · 护送商队") != null and not _button("接下 · 护送商队").disabled and _button("接下 · 护送商队").tooltip_text.contains("云溪坊市"), "the 镇口 offers the caravan escort and says where it goes")
	_button("接下 · 护送商队").pressed.emit()
	check(not main.session.battle.is_empty() and str(main.session.battle.get("series", "")) == "escort_qingshi", "taking it starts the first ambush")
	# A second robber joins (the later ambush is a pack).
	main.session.Combat.add_pack(main.session, ["zhui_bing"])
	main.render()
	var rogue_name: String = main.session.content.enemies.rogue.name
	check(not main.session.battle.is_empty() and _button("◆ " + rogue_name) != null and _texts(main.center, "Label").contains("另有 1 个围攻"), "the ambush is a pack: the lead is aimed at, the other's blows are in the intent")
	await main.battle_action("target:1")
	check(int(main.session.battle.target) == 1 and _button("◆ ") != null and _button("◆ ").disabled, "picking the other one turns the arts on it")
	while not main.session.battle.is_empty():
		main.session.player.hp = main.session.player.max_hp
		await main.battle_action("flee")
	check(not main.session.player.has("series"), "fleeing gives the escort up")
	main.session.player.stage = stage_was
	# A grudge on the road (feuds.gd): the ambush speaks in the avenger's name and states its price.
	main.session.Feuds._add(main.session, {"name": "「独眼」韩青", "enemy": "rogue", "cause": "comrade", "region": "qingyun"})
	main.session.pending_event = {"id": "grudge_ambush", "day": int(main.session.world.day), "values": {"grudge": str(main.session.world.grudges.back().id), "foe": "「独眼」韩青", "words": str(main.session.content.feuds.causes.comrade), "pay": str(main.session.Feuds.pay(main.session))}}
	main.render()
	main.scene_step = main.session.Events.scene(main.session).size()
	main.render()
	main.scene_step = 0
	main.motion_enabled = true
	main.render()
	var spoken: float = main.window.offset_top
	main.scene_skip()
	check(is_equal_approx(main.window.offset_top, spoken), "the choices unroll from where the scene was told")
	await create_timer(0.5).timeout
	var unrolled: float = main.window.offset_top
	main.render()
	check(unrolled < spoken - 40.0 and is_equal_approx(main.window.offset_top, unrolled), "and come to rest at their full height")
	check(_texts(main.center, "Label").contains("「独眼」韩青把那碗满的往你这边推了推") and _button("交出 %d 灵石" % main.session.Feuds.pay(main.session)) != null, "the ambush names the avenger and the price of peace")
	main.choose("slip")
	check(main.session.pending_event.is_empty() and main.session.journal_lines().any(func(line: String) -> bool: return line.contains("「独眼」韩青追到坡边")), "the choice is told in their name")
	main.session.world.grudges.clear()
	# 收尾抉择 after a road outlaw: let go, search, or press for the hoard.
	main.session.pending_event = {"id": "victory_terms", "day": int(main.session.world.day), "values": {"enemy": "rogue", "foe": str(main.session.content.enemies.rogue.name)}}
	main.render()
	check(_texts(main.center, "Label").contains(main.session.Events.telling(main.session).get_slice("\n", 0)) and _button("放他走") != null and _button("搜身") != null and _button("逼问") != null, "a beaten outlaw awaits the verdict: let go, search, or press")
	main.choose("release")
	check(main.session.pending_event.is_empty(), "the verdict is given")
	# 天劫 (B7): no fleeing, the bolts counted, the dispersal stated.
	main.session.player["tribulation"] = {"grade": 1, "days": 0, "xp": 0}
	main.session.Combat.begin_tribulation(main.session, "tribulation_core")
	main.render()
	check(_button("撤离") != null and _button("撤离").disabled and _texts(main.center, "Label").contains("第 1 道天雷") and _texts(main.center, "Label").contains("余 3 道天雷"), "the 天劫 cannot be fled and counts its bolts")
	main.session.battle.clear()
	main.session.player.erase("tribulation")
	main.render()
	# A 死斗 (combat.gd): its 劫前 save as it begins, the 禁忌秘术 at hand, and the fall.
	var realm_was := int(main.session.player.realm)
	main.session.player.realm = maxi(realm_was, 1)
	main.session.refresh_realm_stats()
	main.run(func() -> String:
		main.session.Events.apply(main.session, [{"battle": "xuesha_tu"}, {"deadly": true}])
		main.session.changed.emit()
		return "")
	check(main.trial_store.has_save() and _texts(main.center, "Label").contains("死斗：落败即身死"), "a 死斗 says so and leaves a 劫前 save as it begins")
	_button("禁忌秘术").pressed.emit()
	check(main.battle_secret_open and _button("燃血术") != null and _button("祭丹术") != null and _button("祭丹术").disabled, "the 秘术 are at hand, each with its price")
	main.toggle_battle_secret()
	main.run(func() -> String:
		main.session.player.hp = 0
		return main.session.Combat._lose(main.session))
	check(str(main.session.ended.get("kind", "")) == "fallen" and _texts(main.center, "Label").contains("斗 法 陨 落") and _button("读取劫前存档") != null, "lost, the life ends; the 劫前 save is offered")
	_button("读取劫前存档").pressed.emit()
	check(main.session.ended.is_empty() and not main.session.battle.is_empty() and bool(main.session.battle.get("deadly", false)), "and reading it returns to the fight's start")
	main.session.battle.clear()
	# A choice that would end the life (events.gd `final`): marked, saved before, and read back from the end.
	main.session.content.events["test_final"] = {"title": "终局", "trigger": "manual", "text": "此去再无回头路。", "choices": [
		{"id": "stay", "label": "留下", "chronicle": "你留了下来。"},
		{"id": "go", "label": "随他而去", "final": true, "effects": [{"end_life": "从此人间再无此人。"}], "chronicle": "你随他去了。"}]}
	var real_choice_store = main.choice_store
	main.choice_store = TrustingStore.new(real_choice_store.directory)
	main.story = {}
	main.session.pending_event = {"id": "test_final", "day": int(main.session.world.day)}
	main.session.changed.emit()
	main.render()
	check(main.choice_store.has_save() and _button("随他而去（此选将结束这一生）") != null and _button("留下") != null, "a life-ending choice says so and leaves a 抉择前 save before it is made")
	_button("随他而去").pressed.emit()
	check(str(main.session.ended.get("kind", "")) == "story" and _texts(main.center, "Label").contains("此 生 已 了") and _texts(main.center, "Label").contains("人间再无此人") and _button("读取抉择前存档") != null, "made, the life ends with its words; the 抉择前 save is offered")
	_button("读取抉择前存档").pressed.emit()
	check(main.session.ended.is_empty() and main.session.pending_event.get("id", "") == "test_final", "and reading it returns to the choice")
	main.session.pending_event = {}
	main.session.content.events.erase("test_final")
	main.choice_store = real_choice_store
	main.session.player.realm = realm_was
	main.session.refresh_realm_stats()
	main.render()
	main.session.player.location = "sect"
	main.set_view("place")
	# The end of a life.
	main.session.player.birth_day = int(main.session.world.day) + 30 - main.session.lifespan() * 360
	# The sect may have something to say between two retreats, and waits for the answer.
	for _sitting in 6:
		if main.session.at_brink():
			break
		if not main.session.pending_event.is_empty():
			var open_choices: Array = main.session.pending_definition().choices.filter(func(choice: Dictionary) -> bool: return main.session.Events.all_met(main.session, choice.get("conditions", [])))
			main.run(func() -> String: return main.session.choose_event(str(open_choices[0].id)))
		else:
			main.run(func() -> String: return main.session.cultivate(360))
	await _capture("ending")
	check(main.session.at_brink() and _texts(main.center, "Label").contains("大 限 将 至") and _button("逆天续命") != null, "the end first offers to defy fate")
	_button("就此坐化").pressed.emit()
	check(not main.session.ended.is_empty() and _texts(main.center, "Label").contains("此 生 已 尽"), "ending screen shown")
	main._load_manual()
	check(main.session.ended.is_empty(), "loading a save returns from the ending")
	main._ask_new_game()
	await process_frame
	main.new_game_dialog.hide()
	_guided()
	print("UI: %d checks, %d failures; %d captures" % [checks, failures, captures])
	main.queue_free()
	# Give the audio server a moment to release stopped playbacks before quitting.
	await create_timer(0.2).timeout
	quit(0 if failures == 0 else 1)
