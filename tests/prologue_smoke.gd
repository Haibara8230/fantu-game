extends SceneTree
## 序章 (prologue.gd) and the three steps of a new journey (welcome_screen.gd): the ready-made lives, the
## dream and its duel, waking to an ordinary beginning, and nothing of the dream ever saved.
const Session = preload("res://scripts/core/session.gd")
const Opening = preload("res://scripts/core/opening.gd")
const Store = preload("res://scripts/core/save_store.gd")
var checks := 0
var failures := 0
var main: Control

func check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		printerr("FAIL: " + message)

func _initialize() -> void:
	create_timer(100.0).timeout.connect(func() -> void: printerr("TIMEOUT: test did not finish (likely a script error)"); quit(1))
	_lives()
	_dream()
	await _screen()
	print("PROLOGUE: %d checks, %d failures" % [checks, failures])
	quit(0 if failures == 0 else 1)

func _lives() -> void:
	var content = Session.new().content
	for life: Dictionary in Opening.data(content).lives:
		for count: int in range(1, 6):
			var choice := Opening.fresh(content)
			Opening.set_root_count(content, choice, count)
			for element: String in content.rules.spirit_roots.elements.slice(0, count):
				if not element in choice.roots:
					Opening.toggle_root(content, choice, element)
			Opening.take_life(content, choice, str(life.id))
			check(Opening.block(content, choice).is_empty() and Opening.life_of(content, choice) == life.id, "%s can be taken with %d roots" % [life.name, count])
			var born := Opening.born(content, choice)
			check(born.talents.size() == life.picks.size() and born.talents.all(func(id: String) -> bool: return content.Talents.fits(content, born.talents.filter(func(other: String) -> bool: return other != id), id)) if "Talents" in content else born.talents.size() == life.picks.size(), "%s brings all its talents" % life.name)

func _dream() -> void:
	var content = Session.new().content
	check(Session.Prologue.problem(content).is_empty(), "the dream's data passes its check")
	for won: bool in [true, false]:
		var game := Session.new()
		game.Prologue.enter(game)
		check(int(game.player.realm) == 3 and game.player.arts == content.prologue_data.arts and game.pending_event.is_empty(), "in the dream one is far stronger")
		game.Prologue.fight(game)
		check(game.battle.get("context", "") == "dream" and game.battle.enemy_id == "bridge_shade", "the shadow comes up the bridge")
		var other := Session.new()
		check(not other.restore(JSON.parse_string(JSON.stringify(game.snapshot()))), "a dream is no journey to be restored")
		var day := int(game.world.day)
		var stones := int(game.player.stones)
		if won:
			game.battle.hp = 1
			for turn: int in 12:
				if not game.battle.is_empty():
					game.Combat.plain_turn(game)
		else:
			game.flee()
		check(game.battle.is_empty() and game.dream_won == won and int(game.world.day) == day and int(game.player.stones) == stones, "it ends %s and costs or brings nothing" % ("won" if won else "let go"))

func _button(from: Node, text: String) -> Button:
	for button: Button in from.find_children("*", "Button", true, false):
		if button.text.contains(text) and not button.is_queued_for_deletion():
			return button
	return null

func _texts() -> String:
	return "\n".join(main.center.find_children("*", "Label", true, false).map(func(label: Label) -> String: return label.text))

func _screen() -> void:
	root.size = Vector2i(1920, 1080)
	main = load("res://scenes/main.tscn").instantiate()
	var path := "res://.godot/prologue_test_%d" % Time.get_ticks_usec()
	main.manual_store = Store.new(path + "/manual")
	main.auto_store = Store.new(path + "/auto")
	main.settings_path = path + "/settings.cfg"
	main.guide_path = path + "/guide.cfg"
	root.add_child(main)
	await process_frame
	main.guide_enabled = false
	main.autosave_enabled = true
	# The title first (title_view.gd): nothing to go on with yet; 新的旅程 opens the choosing, 返回 and Esc close it.
	var front: Control = main.welcome_layer.get_node("TitleFront")
	var choosing: Control = main.welcome_layer.get_node("Choosing")
	var slips: Node = front.get_node("TitleSlips")
	check(front.visible and not choosing.visible and slips.get_node("Slip_继续旅程").disabled and slips.has_node("Slip_离开"), "the title stands alone, with no journey to go on with")
	slips.get_node("Slip_新的旅程").pressed.emit()
	check(choosing.visible and not front.visible, "a new journey opens the choosing")
	var escape := InputEventKey.new()
	escape.keycode = KEY_ESCAPE
	escape.pressed = true
	main._unhandled_key_input(escape)
	check(front.visible and not choosing.visible, "Esc goes back to the title")
	slips.get_node("Slip_新的旅程").pressed.emit()
	check(_button(main.welcome_layer, "一 · 灵根") != null and _button(main.welcome_layer, "出身") == null and _button(main.welcome_layer, "修士 · 20 点") == null, "a new journey is three steps, no pages of talents")
	for element: String in ["金", "木", "火"]:
		_button(main.welcome_layer, element).pressed.emit()
	_button(main.welcome_layer, "二 · 来历").pressed.emit()
	_button(main.welcome_layer, "镖局少年").pressed.emit()
	check("biaoju" in main.welcome_born.talents and _button(main.welcome_layer, "镖局少年").button_pressed, "a life is taken whole")
	_button(main.welcome_layer, "自定义").pressed.emit()
	check(_button(main.welcome_layer, "修士 · 20 点") != null and "biaoju" in main.welcome_born.talents, "自定义 opens the pages, keeping what was chosen")
	_button(main.welcome_layer, "回到三步").pressed.emit()
	_button(main.welcome_layer, "三 · 道号").pressed.emit()
	main.name_input.text = "守桥人"
	check(main.skip_intro == null and not _button(main.welcome_layer, "踏入仙途").disabled, "a first journey dreams")
	_button(main.welcome_layer, "踏入仙途").pressed.emit()
	await process_frame
	check(main.dream == "before" and main.current_screen() == "full" and _texts().contains("你站在一座桥上"), "the dream opens on the bridge")
	main.close_story()
	check(_texts().contains("抱灯的孩子"), "the child with the lamp")
	main._save_manual()
	check(not main.auto_store.has_save() and not main.manual_store.has_save(), "nothing is saved in a dream")
	main.close_story()
	main.close_story()
	check(main.dream == "duel" and main.session.battle.get("context", "") == "dream", "then the duel")
	check(_button(main, "从梦里醒来") != null or not main.battle_more_open, "one can wake out of it")
	main.presenting = false
	await main.battle_action("flee")
	check(main.dream == "after" and _texts().contains("门里那盏灯"), "the gate closes")
	main.close_story()
	check(main.dream.is_empty() and _texts().contains("旧货摊上花三文钱") and main.session.player.name == "守桥人", "waking at the inn, under the name given")
	check(int(main.session.player.realm) == 0 and "biaoju" in main.session.player.talents and main.session.player.roots == ["metal", "wood", "fire"] and not "sword_qi_all" in main.session.player.learned, "with one's own few arts, roots and life")
	main.close_story()
	check(main.session.pending_event.get("id", "") == "rushi_inn", "and the quarrel downstairs is 陆承舟's")
	check(main.auto_store.has_save(), "the journey itself is saved")
	main._show_welcome()
	check(main.welcome_layer.get_node("Choosing").visible and main.welcome_layer.get_node("TitleFront/TitleSlips").has_node("Slip_返回旅程"), "asked for within a journey, the choosing opens at once")
	var saved: Dictionary = load("res://scripts/ui/title_view.gd").brief(main)
	check(saved.get("name", "") == "守桥人" and saved.get("realm", "") == "炼气初期" and str(saved.get("date", "")).contains("历元"), "the title tells whose journey is saved (%s)" % [saved])
	for life: Dictionary in main.session.content.opening_data.lives:
		check(ResourceLoader.exists("res://assets/art/lives/%s.png" % life.id), str(life.name) + " has its picture")
	for element: String in ["金", "木", "火"]:
		_button(main.welcome_layer, element).pressed.emit()
	main.name_input.text = "再来"
	main.embark()
	main.wake()
	check(main.session.player.name == "再来" and main.dream.is_empty() and int(main.session.player.realm) == 0, "the dream can be passed over")
	main.queue_free()
	await process_frame
