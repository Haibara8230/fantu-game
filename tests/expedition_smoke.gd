extends SceneTree
## 野外路图 (expedition.gd): the valley walked node by node — what is seen, foes fought, crept past or fled,
## the pack's limit and what is lost when beaten, the spring, meetings, the walking foe, the season; a save
## in the middle of it, malformed ones and older ones without it; and a careful walker's trips.
const Session = preload("res://scripts/core/session.gd")
const Expedition = preload("res://scripts/core/expedition.gd")
var checks := 0
var failures := 0

func check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		printerr("FAIL: " + message)

func _initialize() -> void:
	create_timer(90.0).timeout.connect(func() -> void: printerr("TIMEOUT: test did not finish (likely a script error)"); quit(1))
	_setting_out()
	_walking()
	_foes()
	_pack()
	_meetings()
	_remembered()
	_patrol()
	_saves()
	_trips()
	_ridge()
	await _screen()
	print("EXPEDITION: %d checks, %d failures" % [checks, failures])
	quit(0 if failures == 0 else 1)

func _game(stage: int = 0, seed_value: int = 11) -> Session:
	var game := Session.new()
	game.encounters_enabled = false
	game.new_game("行者", seed_value, ["metal", "wood", "fire"])
	game.player.stage = stage
	game.player.xp = int(game.content.realm(0).stages[stage].xp)
	game.player.mind = int(game.content.realm(0).stages[stage].mind)
	game.refresh_realm_stats()
	game.player.hp = game.player.max_hp
	game.player.location = "wild"
	game.pending_event = {}
	return game

## A walk begun with every node bare, to lay out what a check needs.
func _bare(stage: int = 0) -> Session:
	var game := _game(stage)
	Expedition.begin(game, "valley")
	for node_id: String in game.world.expeditions.valley.nodes:
		var held: Dictionary = game.world.expeditions.valley.nodes[node_id]
		held.foe = ""
		held.things = {}
		held.stones = 0
		if not held.kind in ["gate", "spring", "den"]:
			held.kind = "herb"
	game.world.trip.patrol = {}
	return game

func _put(game: Session, node_id: String, values: Dictionary) -> void:
	game.world.expeditions.valley.nodes[node_id].merge(values, true)

func _quiet(game: Session) -> void:
	game.pending_event = {}

func _setting_out() -> void:
	var game := _game()
	check(Expedition.problem(game.content).is_empty(), "the valley's data passes its check (%s)" % Expedition.problem(game.content))
	check(Expedition.here(game, "entrance") == "valley" and Expedition.here(game, "slope").is_empty(), "it starts at 谷口")
	game.player.location = "town"
	check(Expedition.here(game).is_empty() and Expedition.begin(game, "valley") == "此地没有可走的野外。", "and nowhere else")
	game.player.location = "wild"
	game.player.hp = 5
	check(Expedition.begin_block(game, "valley").contains("伤得太重"), "not half dead")
	game.player.hp = game.player.max_hp
	Expedition.begin(game, "valley")
	check(Expedition.active(game) and game.world.trip.at == "gate", "the walk is on")
	check(not game.blocked().is_empty() and game.blocked(true).is_empty() and game.act("hunt").contains("落霞谷"), "other business waits until one is out")
	check(Expedition.known(game, "maple") and Expedition.known(game, "terrace") and not Expedition.known(game, "arch"), "only the next nodes are seen")
	var nodes: Dictionary = game.world.expeditions.valley.nodes
	check(nodes.arch.foe == "chilian_snake" and not nodes.arch.things.is_empty() and nodes.pool.kind == "spring", "the den and the spring are always there")
	var again := _game()
	Expedition.begin(again, "valley")
	check(JSON.stringify(again.world.expeditions) == JSON.stringify(game.world.expeditions), "the same world grows the same valley")

func _walking() -> void:
	var game := _bare()
	var day := int(game.world.day)
	check(Expedition.step(game, "arch") == "从这里过不去。", "no leaping over nodes")
	var text: String = Expedition.step(game, "maple")
	_quiet(game)
	check(int(game.world.day) == day + 1 and game.world.trip.at == "maple" and text.contains("红叶坡"), "a step takes a day (%s)" % text)
	check(Expedition.known(game, "vine"), "and shows what lies ahead")
	Expedition.step(game, "vine")
	_quiet(game)
	check(Expedition.way_out(game) == (["vine", "maple", "gate"] as Array[String]), "the way out goes back over it")
	day = int(game.world.day)
	text = Expedition.leave(game)
	check(not Expedition.active(game) and int(game.world.day) == day + 2 and text.contains("两手空空"), "two days out (%s)" % text)
	check(int(game.world.expeditions.valley.best) == 2, "how deep they have been is kept")

func _foes() -> void:
	var game := _bare()
	_put(game, "maple", {"kind": "foe", "foe": "wolf", "things": {"huichun_grass": 3}, "stones": 12})
	Expedition.step(game, "maple")
	check(not game.battle.is_empty() and game.battle.enemy_id == "wolf" and game.world.trip.fight == "maple", "stepping onto a held node is a duel")
	check(Expedition.take_all(game) != "" and game.world.trip.haul.is_empty(), "what it guards waits")
	game.battle.hp = 1
	game.player.hp = 50
	for turn: int in 6:
		if not game.battle.is_empty():
			game.plain_turn()
	_quiet(game)
	check(game.battle.is_empty() and "maple" in game.world.expeditions.valley.beaten and Expedition.active(game), "won, the walk goes on")
	check(int(game.player.hp) <= 50, "and nothing heals by itself (%d)" % int(game.player.hp))
	Expedition.take_all(game)
	check(int(game.world.trip.haul.huichun_grass) == 3 and int(game.world.trip.stones) == 12 and Expedition.done(game, "maple"), "then it is the player's")
	# Fled.
	game = _bare()
	_put(game, "maple", {"kind": "foe", "foe": "wolf"})
	Expedition.step(game, "maple")
	game.battle.player_status = {}
	for tries: int in 40:
		if not game.battle.is_empty():
			game.player.hp = game.player.max_hp
			game.flee()
	_quiet(game)
	check(game.world.trip.at == "gate" and Expedition.held(game, "maple") and str(game.world.trip.fight).is_empty(), "fled, one is back where they came from and the foe stays")
	# Beaten.
	game = _bare()
	game.world.trip.haul = {"huichun_grass": 4, "chiyan_flower": 2}
	game.world.trip.stones = 20
	_put(game, "maple", {"kind": "foe", "foe": "chiban_bao"})
	var stones := int(game.player.stones)
	Expedition.step(game, "maple")
	var text := ""
	for turn: int in 40:
		if not game.battle.is_empty():
			game.player.hp = 1
			text = game.end_turn()
	check(not Expedition.active(game) and text.contains("丢了"), "beaten, one is carried out (%s)" % text.left(120))
	check(game.item_count("huichun_grass") + game.item_count("chiyan_flower") >= 3 and int(game.player.stones) <= stones + 10, "with half of the pack")
	# Creeping past.
	game = _bare(1)
	_put(game, "maple", {"kind": "foe", "foe": "wolf", "things": {"huichun_grass": 3}})
	check(Expedition.slip_chance(game, "wolf") > Expedition.slip_chance(game, "chiban_bao"), "the weaker it is, the easier it is crept past")
	var crept := 0
	var noticed := 0
	for round: int in 40:
		game.world.trip.at = "gate"
		game.world.trip.slipped = []
		game.player.hp = game.player.max_hp
		Expedition.slip(game, "maple")
		_quiet(game)
		if game.battle.is_empty():
			crept += 1
			check(Expedition.foe_here(game).is_empty() and Expedition.take_block(game).contains("守着") and Expedition.step_block(game, "vine").is_empty(), "past it the way is open, its things are not")
		else:
			noticed += 1
			check(int(game.player.hp) < int(game.player.max_hp), "noticed, it strikes first")
			game.battle.clear()
			game.world.trip.fight = ""
	check(crept > 15 and noticed > 3, "sometimes it works, sometimes not (%d, %d)" % [crept, noticed])

func _pack() -> void:
	var game := _bare()
	_put(game, "gate", {"things": {"huichun_grass": 9, "lingzhi": 2, "chiyan_flower": 3}})
	Expedition.take_all(game)
	check(Expedition.packed(game) == 10 and int(game.world.trip.haul.lingzhi) == 2 and int(game.world.trip.haul.chiyan_flower) == 3, "the pack holds ten, the dearest first (%s)" % str(game.world.trip.haul))
	check(Expedition.take(game, "huichun_grass").contains("满") and not Expedition.done(game, "gate"), "the rest stays")
	Expedition.drop(game, "huichun_grass")
	check(Expedition.packed(game) == 9 and int(game.world.expeditions.valley.nodes.gate.things.huichun_grass) == 5, "a thing dropped lies here")
	var bag := game.item_count("lingzhi")
	check(game.item_count("lingzhi") == 0, "nothing is the player's until they are out")
	Expedition.leave(game)
	check(game.item_count("lingzhi") == bag + 2, "out, it is")
	game = _bare()
	game.world.trip.at = "pool"
	game.world.trip.visited = ["gate", "maple", "vine", "pool"]
	game.player.hp = 10
	Expedition.bathe(game)
	check(int(game.player.hp) == 10 + int(round(game.player.max_hp * 0.45)) and Expedition.bathe(game).contains("吸尽"), "the spring mends once a season")
	game.add_item("liaoshang_pill", 1)
	var hp := int(game.player.hp)
	game.use_item("liaoshang_pill")
	check(int(game.player.hp) > hp, "pills can be taken on the way")

## Met once and remembered: what is new comes first, what follows on an answer comes only after it, a trader
## comes back; all of it kept in a save, and a save without it reads as nobody met.
func _remembered() -> void:
	var game := _bare()
	var info: Dictionary = game.content.expedition_data.valley
	var fresh: Array = Expedition._to_meet(info, {})
	check("hurt_picker" in fresh and "trader" in fresh and not "picker_paid" in fresh, "nothing follows on what has not happened")
	_put(game, "terrace", {"kind": "meeting", "meeting": "hurt_picker"})
	Expedition.step(game, "terrace")
	_quiet(game)
	game.add_item("liaoshang_pill", 1)
	Expedition.choose(game, "pill")
	_quiet(game)
	check(game.world.expeditions.valley.get("met", {}) == {"hurt_picker": "pill"}, "the picker and the pill are remembered")
	var later: Array = Expedition._to_meet(info, game.world.expeditions.valley.met)
	check("picker_paid" in later and not "picker_walks" in later and not "picker_gone" in later and not "hurt_picker" in later, "what comes next follows the answer given")
	check("trader" in Expedition._to_meet(info, {"trader": "pass"}), "a trader comes again")
	var copy := Session.new()
	check(copy.restore(JSON.parse_string(JSON.stringify(game.snapshot()))) and copy.world.expeditions.valley.met == {"hurt_picker": "pill"}, "a save keeps it")
	Expedition._grow(game, "valley")
	check(game.world.expeditions.valley.get("met", {}) == {"hurt_picker": "pill"}, "a new season does not forget")
	var old: Dictionary = JSON.parse_string(JSON.stringify(game.snapshot()))
	old.world.expeditions.valley.erase("met")
	check(copy.restore(old) and not copy.world.expeditions.valley.has("met"), "an older save has met nobody")
	old.world.expeditions.valley["met"] = {"hurt_picker": 3}
	check(not Session.new().restore(old), "a broken one is refused")
	var shy := _bare()
	_put(shy, "terrace", {"kind": "meeting", "meeting": "old_garden"})
	Expedition.step(shy, "terrace")
	_quiet(shy)
	Expedition.choose(shy, "leave")
	check(Expedition.meeting(shy).is_empty() and not shy.world.expeditions.valley.has("met"), "what was left alone may be met again")

func _meetings() -> void:
	var info: Dictionary = Expedition.definition(_game(), "valley")
	for meeting_id: String in info.meetings:
		for choice: Dictionary in info.meetings[meeting_id].choices:
			var game := _bare()
			_put(game, "terrace", {"kind": "meeting", "meeting": meeting_id})
			Expedition.step(game, "terrace")
			_quiet(game)
			check(Expedition.meeting(game).title == info.meetings[meeting_id].title, "%s is met" % meeting_id)
			for item_id: String in choice.get("needs", {}):
				check(not Expedition.choice_block(game, choice).is_empty(), "%s asks for something" % choice.id)
				game.add_item(item_id, int(choice.needs[item_id]))
			var text: String = Expedition.choose(game, str(choice.id))
			_quiet(game)
			check(text.contains(str(choice.said)) and (Expedition.meeting(game).is_empty()), "%s / %s is answered once" % [meeting_id, choice.id])
			check(choice.get("needs", {}).keys().all(func(item_id: String) -> bool: return game.item_count(item_id) == 0), "what it asks is given")
			check(bool(choice.get("foe", false)) == not game.battle.is_empty(), "a foe comes only where told")
			if choice.has("gain"):
				check(Expedition.packed(game) > 0, "and what it gives is in the pack")
			if bool(choice.get("reveal", false)):
				check(Expedition.known(game, "arch"), "the way to the den is told")

func _patrol() -> void:
	var game := _bare(2)
	game.world.trip.patrol = {"foe": "ying_lang", "at": "vine"}
	Expedition.step(game, "maple")
	check(not game.battle.is_empty() and game.world.trip.fight == "patrol", "the walking foe comes after whoever is near")
	game.battle.hp = 1
	for turn: int in 6:
		if not game.battle.is_empty():
			game.plain_turn()
	_quiet(game)
	check(game.world.trip.patrol.is_empty() and "patrol" in game.world.expeditions.valley.beaten, "beaten, it is gone for the season")
	game = _bare(2)
	game.world.trip.visited = ["gate", "maple", "vine"]
	game.world.trip.at = "vine"
	game.world.trip.patrol = {"foe": "ying_lang", "at": "maple"}
	var text: String = Expedition.leave(game)
	check(text.contains("堵在前头") and game.world.trip.at == "maple" and not game.battle.is_empty(), "standing on the way out, it has to be passed (%s)" % text.left(60))
	# The season, and the den's longer count.
	game = _bare()
	game.world.expeditions.valley.beaten = ["arch"]
	game.world.expeditions.valley.den_day = int(game.world.day)
	Expedition.leave(game)
	game.world.day = int(game.world.day) + 180
	_quiet(game)
	Expedition.begin(game, "valley")
	check(int(game.world.expeditions.valley.season) == 1 and "arch" in game.world.expeditions.valley.beaten and game.world.expeditions.valley.nodes.values().any(func(held: Dictionary) -> bool: return not held.things.is_empty()), "half a year on it has grown again, the den still empty")
	Expedition.leave(game)
	game.world.day = int(game.world.day) + 360
	_quiet(game)
	Expedition.begin(game, "valley")
	check(not "arch" in game.world.expeditions.valley.beaten, "a year on another has taken it")

func _saves() -> void:
	var game := _game(1)
	Expedition.begin(game, "valley")
	game.world.trip.haul = {"huichun_grass": 2}
	var saved: Dictionary = JSON.parse_string(JSON.stringify(game.snapshot()))
	var copy := Session.new()
	check(copy.restore(saved) and JSON.stringify(copy.world.trip) == JSON.stringify(game.world.trip) and JSON.stringify(copy.world.expeditions) == JSON.stringify(game.world.expeditions), "a save in the middle of the walk goes on from there")
	var old: Dictionary = saved.duplicate(true)
	old.world.erase("trip")
	old.world.erase("expeditions")
	copy = Session.new()
	check(copy.restore(old) and not Expedition.active(copy) and copy.blocked().is_empty(), "an older save goes on without one")
	for bad: Array in [["at", "nowhere"], ["back", 3], ["haul", {"nothing": 1}], ["haul", {"huichun_grass": -1}], ["patrol", {"at": "gate"}], ["fight", "x"], ["days", 1.5], ["visited", []], ["id", "moon"]]:
		var broken: Dictionary = saved.duplicate(true)
		broken.world.trip[bad[0]] = bad[1]
		check(not Session.new().restore(broken), "trip %s = %s is refused" % bad)
	for bad: Array in [["season", -1], ["den_day", "x"], ["beaten", ["nobody"]], ["nodes", 4]]:
		var broken: Dictionary = saved.duplicate(true)
		broken.world.expeditions.valley[bad[0]] = bad[1]
		check(not Session.new().restore(broken), "valley %s = %s is refused" % bad)

## A careful walker's trips at each sub-stage: they come out alive mostly, with more the higher they stand.
## The second place, 松风岭: its own words, every node within reach, the keeper of the ruin at the end.
func _ridge() -> void:
	var game := _game(2)
	game.player.location = "ridge"
	check(Expedition.here(game, "pines") == "pinewood" and Expedition.begin_block(game, "pinewood").is_empty(), "the ridge is walked from its pines")
	Expedition.begin(game, "pinewood")
	check(Expedition.active(game) and Expedition.word(game, "pinewood") == "岭" and Expedition.word(game, "valley") == "谷", "each place has its own word")
	var reached: Array = ["gate"]
	for node_id: String in reached:
		for link: String in Expedition.spec(game, "pinewood", node_id).links:
			if not link in reached:
				reached.append(link)
	check(reached.size() == game.content.expedition_data.pinewood.nodes.size(), "every node can be walked to (%d)" % reached.size())
	check(str(game.world.expeditions.pinewood.nodes.ruin.foe) == "shouguan_kui", "the keeper sweeps the ruin")
	var copy := Session.new()
	check(copy.restore(JSON.parse_string(JSON.stringify(game.snapshot()))) and Expedition.active(copy) and copy.world.trip.id == "pinewood", "a save keeps the walk")
	game.world.trip.at = "ruin"
	game.world.trip.fight = "ruin"
	var told := game.log_event(str(Expedition.definition(game, "pinewood").den_told), {"place": "松风岭"}, true)
	check(told.contains("扫帚") and not told.contains("{"), "the keeper's rest is told")

func _trips() -> void:
	var takings: Array[int] = []
	for stage: int in 4:
		var worth := 0
		var lost := 0
		var days := 0
		var fights := 0
		for round: int in 6:
			var game := _game(stage, 100 + round)
			game.Paths.take(game, game.Paths.options(game)[0])
			var before := int(game.player.stones)
			var bag: Dictionary = game.player.items.duplicate()
			var day := int(game.world.day)
			Expedition.begin(game, "valley")
			for guard: int in 120:
				_quiet(game)
				if not game.battle.is_empty():
					if int(game.battle.turn) == 1:
						fights += 1
					game.plain_turn()
				elif Expedition.active(game):
					Expedition.plain_step(game)
				else:
					break
			check(not Expedition.active(game), "the walk ends")
			if game.player.location != "wild":
				lost += 1
			worth += int(game.player.stones) - before
			for item_id: String in game.player.items:
				worth += (int(game.player.items[item_id]) - int(bag.get(item_id, 0))) * Expedition.worth(game, item_id)
			days += int(game.world.day) - day
		takings.append(worth / 6)
		print("trips at %d: worth %d, beaten %d of 6, %d days, %.1f fights each" % [stage, worth / 6, lost, days / 6, fights / 6.0])
		check(lost <= 2, "a careful walker mostly comes home (%d of 6 beaten at %d)" % [lost, stage])
	# However much is left to see, a careful walker who has been out very long turns back.
	var late := _game(3, 107)
	Expedition.begin(late, "valley")
	_quiet(late)
	Expedition.trip(late).days = 400
	Expedition.plain_step(late)
	check(not Expedition.active(late), "out long enough, home it is")
	check(takings[3] > takings[0], "and the stronger, the more they bring (%s)" % str(takings))

## The walk on screen: the way in at 谷口, a node turned to and walked to, foes and their odds, the pack,
## and other pages closed to it but the character's.
func _screen() -> void:
	const Store = preload("res://scripts/core/save_store.gd")
	root.size = Vector2i(1920, 1080)
	var main: Control = load("res://scenes/main.tscn").instantiate()
	var path := "res://.godot/trip_test_%d" % Time.get_ticks_usec()
	main.manual_store = Store.new(path + "/manual")
	main.auto_store = Store.new(path + "/auto")
	main.settings_path = path + "/settings.cfg"
	main.guide_path = path + "/guide.cfg"
	root.add_child(main)
	await process_frame
	main.guide_enabled = false
	main.session.encounters_enabled = false
	main.intro_finished_once = true
	main.close_welcome()
	main._show_welcome()
	for button: Button in main.welcome_layer.find_children("*", "Button", true, false):
		if button.text == "三 · 道号":
			button.pressed.emit()
			break
	main.name_input.text = "行者"
	main.skip_intro.button_pressed = true
	main.begin()
	var game = main.session
	game.pending_event = {}
	main.story = {}
	game.player.location = "wild"
	main.set_view("place")
	main.select_spot("entrance")
	var find := func(text: String) -> Button:
		for button: Button in main.center.find_children("*", "Button", true, false) + main.scene_layer.find_children("*", "Button", true, false):
			if not button.is_queued_for_deletion() and (button.text.contains(text) or str(button.name) == text):
				return button
		return null
	check(find.call("深入落霞谷") != null, "谷口 offers the way in")
	find.call("深入落霞谷").pressed.emit()
	await process_frame
	check(main.current_screen() == "trip" and find.call("出谷") != null and find.call("TripNode_maple") != null and find.call("TripNode_arch") == null, "the walk has a screen of its own, the next nodes to click")
	for node_id: String in ["maple", "terrace"]:
		game.world.expeditions.valley.nodes[node_id].merge({"kind": "foe", "foe": "wolf", "things": {"huichun_grass": 2}, "stones": 5, "meeting": ""}, true)
	game.world.trip.patrol = {}
	find.call("TripNode_maple").pressed.emit()
	await process_frame
	check(main.trip_pick == "maple" and find.call("过去迎战") != null and find.call("敛息绕过") != null, "a held node is fought for or crept past")
	game.world.expeditions.valley.beaten.append("maple")
	main.render()
	await process_frame
	find.call("走过去").pressed.emit()
	game.pending_event = {}
	main.story = {}
	main.render()
	await process_frame
	check(game.world.trip.at == "maple" and find.call("全部收下") != null, "arrived, what lies there can be taken")
	find.call("全部收下").pressed.emit()
	await process_frame
	check(int(game.world.trip.haul.huichun_grass) == 2 and find.call("×2") != null, "it shows in the pack")
	main.set_view("bag")
	check(main.current_screen() == "panel", "the 行囊 can be looked into")
	main.set_view("map")
	check(main.current_screen() == "trip", "the map waits")
	find.call("出谷").pressed.emit()
	await process_frame
	check(main.current_screen() in ["place", "full"] and game.item_count("huichun_grass") == 2, "out again")
	main.queue_free()
	await process_frame
