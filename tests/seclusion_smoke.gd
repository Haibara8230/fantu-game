extends SceneTree
## 闭关的门 (seclusion.gd): three ways to keep it, what each does to the xp, the callers and the
## appointments marked; what is told on coming out; and the painted scroll (years_scroll.gd).
const Session = preload("res://scripts/core/session.gd")
const Seclusion = preload("res://scripts/core/seclusion.gd")
const Store = preload("res://scripts/core/save_store.gd")
const YearsScroll = preload("res://scripts/ui/years_scroll.gd")
var checks := 0
var failures := 0

func check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		printerr("FAIL: " + message)

func _initialize() -> void:
	create_timer(60.0).timeout.connect(func() -> void: printerr("TIMEOUT: test did not finish (likely a script error)"); quit(1))
	_doors()
	_callers()
	_missing()
	await _scroll()
	print("SECLUSION: %d checks, %d failures" % [checks, failures])
	quit(0 if failures == 0 else 1)

func _game(friends: Array = []) -> Session:
	var game := Session.new()
	game.encounters_enabled = false
	game.new_game("闭关", 21, ["metal", "wood", "fire"])
	game.player.location = "sect"
	game.pending_event = {}
	for person_id: String in friends:
		game.mark_met(person_id)
		game.Events.person(game, person_id).relation = 30
	return game

func _doors() -> void:
	var xp := {}
	for door_id: String in ["plain", "shut", "ajar"]:
		var game := _game()
		var plan: Dictionary = game.retreat_preview(150, door_id)
		game.cultivate(150, door_id)
		xp[door_id] = int(game.player.xp)
		check(int(game.player.xp) == int(plan.xp), "%s brings what was foretold (%d, %d)" % [door_id, int(game.player.xp), int(plan.xp)])
	check(Seclusion.problem(_game().content).is_empty(), "the data passes its check")
	check(absf(float(xp.shut) / xp.plain - 1.1) < 0.02 and absf(float(xp.ajar) / xp.plain - 0.88) < 0.02, "死关 a tenth more, 虚掩 an eighth less (%s)" % str(xp))
	var usual := _game()
	usual.cultivate(150)
	check(int(usual.player.xp) == int(xp.plain), "a retreat with nothing said is the usual one")

func _callers() -> void:
	var friends := ["shen_mo", "xu_qinghe", "lu_chengzhou"]
	for door_id: String in ["plain", "shut", "ajar"]:
		var game := _game(friends)
		var before := {}
		for person_id: String in game.known_npcs():
			before[person_id] = game.favor(person_id)
		var mind := int(game.player.mind)
		game.cultivate(170, door_id)
		var came: Array = game.last_retreat.entries.filter(func(entry: Dictionary) -> bool: return entry.kind == "caller")
		check(came.size() >= 1 and came.all(func(entry: Dictionary) -> bool: return str(entry.text).contains(str(game.person(entry.person).name)) and int(entry.day) >= int(game.last_retreat.from) and int(entry.day) <= int(game.last_retreat.to)), "%s: someone came, on a day of it (%s)" % [door_id, str(came)])
		var moved := int(Seclusion.door(game.content, door_id).relation)
		for entry: Dictionary in came:
			var gone := game.favor(entry.person) - int(before[entry.person])
			check(gone == moved or (moved > 0 and gone > 0), "%s: their regard moves by it (%d)" % [door_id, gone])
		if door_id == "ajar":
			check(int(game.player.mind) > mind, "tea with a friend steadies the mind")
		var twin := _game(friends)
		twin.cultivate(170, door_id)
		check(JSON.stringify(twin.last_retreat) == JSON.stringify(game.last_retreat), "the same days tell the same")
		check(game.snapshot() is Dictionary and not game.snapshot().has("last_retreat"), "it is only told, not saved")
	var short := _game(friends)
	short.cultivate(30)
	check(not short.last_retreat.entries.any(func(entry: Dictionary) -> bool: return entry.kind == "caller"), "nobody comes within a month")

func _missing() -> void:
	var game := _game()
	var held := Seclusion.before(game, 200, "plain")
	held.upcoming = [{"event": "x", "title": "潜龙会", "from": 40, "to": 60}, {"event": "y", "title": "秋拍", "from": 190, "to": 230}]
	game.world.day = 200
	var told := Seclusion.after(game, held)
	var missed: Array = told.entries.filter(func(entry: Dictionary) -> bool: return entry.kind == "missed")
	check(missed.size() == 1 and str(missed[0].text).contains("潜龙会"), "what came and went is missed, what still lasts is not")
	game.player["wake"] = [{"event": "qianlong", "day": 210}, {"event": "later", "day": 900}]
	Seclusion.before(game, 100, "ajar")
	check(game.player.wake.size() == 2, "a door ajar keeps the appointments marked")
	Seclusion.before(game, 100, "shut")
	check(game.player.wake.size() == 1 and int(game.player.wake[0].day) == 900, "死关 lets go of those within it")
	var many: Array = []
	for index: int in 9:
		many.append({"day": index, "kind": "news", "person": "", "text": ""})
	many.append({"day": 5, "kind": "missed", "person": "", "text": ""})
	var shown := YearsScroll.chosen(many)
	check(shown.size() == 6 and shown.any(func(entry: Dictionary) -> bool: return entry.kind == "missed") and range(1, 6).all(func(index: int) -> bool: return int(shown[index - 1].day) <= int(shown[index].day)), "the scroll holds six, what was missed among them, by their days")

func _scroll() -> void:
	root.size = Vector2i(1920, 1080)
	var main: Control = load("res://scenes/main.tscn").instantiate()
	var path := "res://.godot/years_test_%d" % Time.get_ticks_usec()
	main.manual_store = Store.new(path + "/manual")
	main.auto_store = Store.new(path + "/auto")
	main.settings_path = path + "/settings.cfg"
	main.guide_path = path + "/guide.cfg"
	root.add_child(main)
	await process_frame
	main.guide_enabled = false
	main.close_welcome()
	main.started = true
	var game = main.session
	game.encounters_enabled = false
	game.new_game("闭关", 21, ["metal", "wood", "fire"])
	game.world.flags.rushi_done = true
	game.player.location = "sect"
	game.pending_event = {}
	main.story = {}
	main.set_view("retreat")
	var find := func(text: String) -> Button:
		for button: Button in main.center.find_children("*", "Button", true, false):
			if not button.is_queued_for_deletion() and button.text.contains(text):
				return button
		return null
	check(find.call("寻常闭关") != null and find.call("闭死关 +10%") != null and find.call("虚掩柴门 -12%") != null, "the three doors are offered")
	find.call("闭死关").pressed.emit()
	check(main.retreat_door == "shut" and find.call("闭死关").button_pressed, "one is chosen")
	await main.start_retreat(150)
	await process_frame
	check(is_instance_valid(main.years_scroll) and main.years_scroll.record.door == "shut", "coming out, the days are told as a scroll")
	var texts: String = "\n".join(main.years_scroll.find_children("*", "Label", true, false).map(func(label: Label) -> String: return label.text))
	check(texts.contains("闭关 5 个月") and texts.contains("修为  0 →"), "with how long it was and what it brought (%s)" % texts.left(120))
	main.years_scroll.button.pressed.emit()
	await process_frame
	await process_frame
	check(main.years_scroll == null and main.get_node_or_null("YearsScroll") == null, "it is rolled up again")
	await main.start_retreat(20)
	check(main.years_scroll == null, "a few days are not worth a scroll")
	# A long study is told the same way: who came by, and what was understood.
	var span: int = game.Layers.round_plan(game).days
	check(span >= int(game.content.seclusion_data.least_days), "going through every art takes a season (%d days)" % span)
	await main.start_insight(game.comprehend_round, "诸般功法")
	await process_frame
	check(is_instance_valid(main.years_scroll) and str(main.years_scroll.record.studied) == "诸般功法", "a long study is told as a scroll too")
	if is_instance_valid(main.years_scroll):
		var told: String = "\n".join(main.years_scroll.find_children("*", "Label", true, false).map(func(label: Label) -> String: return label.text))
		check(told.contains("闭门参悟") and told.contains("诸般功法") and main.years_scroll.record.entries.any(func(entry: Dictionary) -> bool: return entry.kind == "gain"), "with its own title and what came of it")
		main.years_scroll.button.pressed.emit()
		await process_frame
	main.queue_free()
	await process_frame
