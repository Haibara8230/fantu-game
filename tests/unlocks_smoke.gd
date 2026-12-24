extends SceneTree
## 随修行放出 (unlocks.gd, data/unlocks.json): a fresh journey shows few pages and tags, each comes when it
## begins to matter and is spoken of once, and nothing needed is ever out of reach.
const Session = preload("res://scripts/core/session.gd")
const Store = preload("res://scripts/core/save_store.gd")
var checks := 0
var failures := 0

func check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		printerr("FAIL: " + message)

func _initialize() -> void:
	create_timer(100.0).timeout.connect(func() -> void: printerr("TIMEOUT: test did not finish (likely a script error)"); quit(1))
	_rules()
	await _screen()
	print("UNLOCKS: %d checks, %d failures" % [checks, failures])
	quit(0 if failures == 0 else 1)

func _rules() -> void:
	var game := Session.new()
	game.encounters_enabled = false
	game.new_game("初来", 21, ["metal", "wood", "fire"], "rushi")
	var U := game.Unlocks
	var early := U.opened(game)
	check(early.size() <= 2, "the opening shows almost none of them (%s)" % str(early))
	check(U.is_open(game, "tab:status") and U.spot_open(game, "market", "pharmacy") and U.is_open(game, "act:cultivate"), "what the data does not name is always there")
	game.new_game("散修", 21, ["metal", "wood", "fire"], "free")
	check(U.spot_open(game, "market", "lamp") and U.spot_open(game, "ridge", "baicao_gate") and not U.is_open(game, "tab:sect"), "a wanderer past the opening finds the places for wanderers")
	var before := U.opened(game)
	game.player.affiliation = "qingyun"
	check(U.is_open(game, "tab:sect") and not U.spot_open(game, "ridge", "baicao_gate"), "a disciple finds the sect's page, not the little gates")
	check(U.news(game, before).map(func(piece: Dictionary) -> String: return piece.title) == ["宗门"], "and is told of it")
	check(U.news(game, U.opened(game)).is_empty(), "once")
	check(not U.is_open(game, "act:breakthrough") and not U.is_open(game, "act:alchemy") and not U.is_open(game, "act:forge"), "no furnace, forge or barrier yet")
	game.add_item("huichun_grass", 1)
	check(U.is_open(game, "act:alchemy"), "herbs in hand: the furnace")
	var counts: Array[int] = []
	for stage: int in 4:
		game.player.stage = stage
		counts.append(U.opened(game).size())
	check(counts[0] < counts[1] and counts[1] < counts[2] and counts[2] < counts[3], "each stage of 炼气 opens more (%s)" % str(counts))
	game.player.realm = 1
	game.player.stage = 0
	for id: String in U.doors(game):
		check(U.is_open(game, id), "%s is open from 筑基 on" % id)
	var poor := Session.new()
	poor.new_game("卡住", 21, ["metal"], "free")
	poor.player.xp = poor.xp_limit()
	check(U.is_open(poor, "act:breakthrough") == (poor.at_bottleneck() or poor.at_xp_cap()), "a barrier in the way opens the breakthrough")
	# Broken data is refused.
	for broken: Variant in [{}, {"doors": {"x:y": {"title": "", "text": "", "conditions": []}}}, {"doors": {"spot:market.nowhere": {"title": "", "text": "", "conditions": []}}}, {"doors": {"tab:dao": {"title": "", "text": "", "conditions": [{"nonsense": 1}]}}}, {"doors": {"tab:dao": {"title": "", "text": "", "held": "x", "conditions": []}}}]:
		check(not U.problem(game.content, broken).is_empty(), "refused: " + str(broken))

func _screen() -> void:
	root.size = Vector2i(1920, 1080)
	var main: Control = load("res://scenes/main.tscn").instantiate()
	var path := "res://.godot/unlocks_test_%d" % Time.get_ticks_usec()
	main.manual_store = Store.new(path + "/manual")
	main.auto_store = Store.new(path + "/auto")
	main.settings_path = path + "/settings.cfg"
	main.guide_path = path + "/guide.cfg"
	root.add_child(main)
	await process_frame
	main.guide_enabled = false
	main.welcome_roots = ["metal", "wood", "fire"]
	main.welcome_born = {"talents": [], "flaws": []}
	main.begin()
	main.choose("watch")
	main.story = {}
	main.session.pending_event = {}
	main.set_view("status")
	var tabs := func() -> Array: return main.tab_row.get_children().filter(func(node: Node) -> bool: return node is Button and not node.is_queued_for_deletion()).map(func(node: Button) -> String: return node.text)
	check(not "宗门" in tabs.call() and not "悟道" in tabs.call() and "行囊" in tabs.call(), "the panel begins with few pages (%s)" % str(tabs.call()))
	main.set_view("dao")
	check("悟道" in tabs.call(), "a page opened all the same keeps its tab")
	main.close_overlay()
	main.run(func() -> String:
		main.session.player.stage = 1
		return "")
	check(main.gains_card != null and main.gains_card.find_children("*", "Label", true, false).any(func(label: Label) -> bool: return label.text.contains("悟道")), "what opened is told on the card")
	main.GainsCard.close(main)
	main.run(func() -> String: return "")
	check(main.gains_card == null, "and only once")
	# A sub-stage reached is told on a card of its own, with what it raised and what opened with it.
	check(main.rise_card == null, "a stage set by hand is no rise")
	main.run(func() -> String:
		main.session.player.xp = 2400
		main.session.player.insight = 1000
		return " ".join(main.session.Cultivation.settle_stage(main.session)))
	var risen: String = "\n".join(main.rise_card.find_children("*", "Label", true, false).map(func(label: Label) -> String: return label.text)) if main.rise_card != null else ""
	check(risen.contains("炼气后期") and risen.contains("气血上限") and risen.contains("90 → 110") and risen.contains("掌心有风") and risen.contains("废码头"), "炼气后期 is told, with what it raised and opened (%s)" % risen)
	check(main.gains_card == null, "what opened is not told twice")
	var out := InputEventKey.new()
	out.keycode = KEY_ESCAPE
	out.pressed = true
	main._unhandled_key_input(out) if main.has_method("_unhandled_key_input") else main._input(out)
	check(main.rise_card == null, "Esc closes it")
	main.render()
	check(main.rise_card == null, "and it is told once")
	main.queue_free()
	await process_frame
