extends SceneTree
## 路上见闻 (data/roads.json): every small thing met on the early roads can be met there, each of its open
## choices taken; most come once; and three of them are remembered later on.
const Session = preload("res://scripts/core/session.gd")
const Events = preload("res://scripts/core/events.gd")
var checks := 0
var failures := 0
var data: Dictionary

func check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		printerr("FAIL: " + message)

func _initialize() -> void:
	create_timer(100.0).timeout.connect(func() -> void: printerr("TIMEOUT: test did not finish (likely a script error)"); quit(1))
	data = JSON.parse_string(FileAccess.get_file_as_string("res://data/roads.json"))
	_choices()
	_once()
	_memory()
	_before_the_gate()
	_tellings()
	_stays()
	_homes()
	print("ROADS: %d checks, %d failures" % [checks, failures])
	quit(0 if failures == 0 else 1)

func _game() -> Session:
	var game := Session.new()
	game.encounters_enabled = false
	game.new_game("行路", 21, ["metal", "wood", "fire"], "free")
	game.pending_event = {}
	game.player.stones = 200
	return game

func _choices() -> void:
	for event_id: String in data.events:
		for choice: Dictionary in data.events[event_id].choices:
			var game := _game()
			game.player.stage = 2
			for herb: String in ["huichun_grass", "chiyan_flower"]:
				game.add_item(herb, 5)
			Events.start(game, event_id)
			check(game.pending_event.get("id", "") == event_id, event_id + " waits for an answer")
			var told := game.choose_event(choice.id)
			check(told.contains(str(choice.chronicle).left(6)) and game.pending_event.get("id", "") != event_id, "%s can be answered with %s" % [event_id, choice.id])
			var fights: bool = choice.get("effects", []).any(func(effect: Dictionary) -> bool: return effect.has("battle"))
			check(fights == not game.battle.is_empty(), "%s: %s fights only where it says so" % [event_id, choice.id])

func _met(game: Session, pair: Array, danger: int) -> Dictionary:
	# Everything the road offers over many legs, without a day passing.
	var seen := {}
	for index: int in 1200:
		Events.roll_encounter(game, {"between": pair, "danger": danger, "days": 1})
		if not game.pending_event.is_empty():
			var id := str(game.pending_event.id)
			seen[id] = int(seen.get(id, 0)) + 1
			game.pending_event = {}
	return seen

func _once() -> void:
	var game := _game()
	var seen := _met(game, ["sect", "town"], 0)
	check(seen.has("road_ox") and seen.has("road_kids") and not seen.has("road_voice"), "the road to town has its own small things")
	for id: String in seen:
		check(not data.events.has(id) or seen[id] == 1, id + " comes once")
	check(not seen.has("road_ox_again"), "the old man comes back only to one who helped")
	var later := _game()
	later.player.realm = 2
	for id: String in _met(later, ["ridge", "wild"], 2):
		check(not data.events.has(id), "a 金丹 traveller no longer meets " + id)

func _memory() -> void:
	var game := _game()
	Events.start(game, "road_ox")
	game.choose_event("push")
	check(_met(game, ["sect", "town"], 0).has("road_ox_again"), "the old man remembers who pushed his cart")
	game = _game()
	Events.start(game, "road_rain")
	game.choose_event("share")
	var seen := _met(game, ["ridge", "wild"], 2)
	check(seen.has("road_torn_ear") and not seen.has("road_rain"), "the wolf from the rain is met again")
	game = _game()
	game.player.location = "sect"
	Events.start(game, "road_letter")
	game.choose_event("carry")
	check(game.world.flags.get("road_letter", false), "the letter is carried along")
	game.pending_event = {}
	var copy := Session.new()
	check(copy.restore(JSON.parse_string(JSON.stringify(game.snapshot()))) and copy.world.flags.get("road_letter", false), "a save keeps it")
	# Passing through 青石镇 with it, one stops and hands it over, and then goes on.
	copy.player.location = "sect"
	copy.player.journey = {}
	copy.encounters_enabled = true
	for step: int in 12:
		if str(copy.pending_event.get("id", "")) == "letter_given":
			break
		if not copy.pending_event.is_empty() or not copy.battle.is_empty():
			copy.pending_event = {}
			copy.battle = {}
		if copy.player.journey.is_empty():
			copy.travel("ferry" if copy.player.location == "sect" else "sect")
		else:
			copy.continue_journey()
	check(str(copy.pending_event.get("id", "")) == "letter_given" and copy.player.location == "town" and not copy.player.journey.is_empty(), "the letter stops its bearer on the way through (%s at %s)" % [copy.pending_event.get("id", ""), copy.player.location])
	copy.choose_event("wait")
	copy.pending_event = {}
	check(not copy.player.journey.is_empty(), "and the way goes on")

## What the road brings is told before the arrival, not after it.
func _before_the_gate() -> void:
	var game := _game()
	game.encounters_enabled = true
	var met := 0
	for step: int in 60:
		var here := str(game.player.location)
		var told: String = game.travel("market" if here == "ferry" else "ferry")
		var road: bool = not game.pending_event.is_empty() and str(game.content.events[game.pending_event.id].get("trigger", "")) == "route"
		var last: Dictionary = game.chronicle.entries.filter(func(entry: Dictionary) -> bool: return entry.id == "travel").back()
		if road:
			met += 1
			check(bool(last.args.get("met", false)) and told.contains("已经在望") and not told.ends_with("抵达%s。" % game.content.locations[game.player.location].name), "still on the road: " + told.right(40))
		elif game.pending_event.is_empty() and game.battle.is_empty():
			check(not last.args.has("met") and told.contains("抵达"), "nothing in the way: " + told.left(40))
		game.pending_event = {}
		game.battle = {}
		game.player.journey = {}
		if met >= 3:
			break
	check(met >= 3, "the road brought something (%d)" % met)
	check(Session.new().restore(JSON.parse_string(JSON.stringify(game.snapshot()))), "and it can be saved")

## 住下时的事: a long stay gathering may bring one small thing of that place, each once, and what the
## player left there is found again only after some months; a short round brings nothing.
func _stays() -> void:
	var game := _game()
	game.player.location = "ridge"
	Events.roll_stay(game, 30)
	check(game.pending_event.is_empty(), "nothing with encounters off")
	game.encounters_enabled = true
	Events.roll_stay(game, 5)
	check(game.pending_event.is_empty(), "nothing on a short round")
	for place: String in ["ridge", "wild"]:
		game.player.location = place
		var seen := {}
		for stay: int in 80:
			Events.roll_stay(game, 30)
			if not game.pending_event.is_empty():
				var id := str(game.pending_event.id)
				seen[id] = int(seen.get(id, 0)) + 1
				game.choose_event({"stay_board": "pot", "stay_notes": "borrow"}.get(id, str(data.events[id].choices[-1].id)))
		check(seen.size() == 3 and seen.values().max() == 1 and seen.keys().all(func(id: String) -> bool: return data.events[id].location == place), "%s has its three, each once (%s)" % [place, seen.keys()])
	game.player.location = "ridge"
	game.world.day = int(game.world.day) + 200
	var again := {}
	for stay: int in 40:
		Events.roll_stay(game, 30)
		if not game.pending_event.is_empty():
			again[game.pending_event.id] = true
			game.choose_event("hang")
	check(again.keys() == ["stay_board_pot"], "the board has been answered since (%s)" % [again.keys()])
	# The whole way: a month's gathering on the slope ends with it, and it survives a save.
	var month := _game()
	month.encounters_enabled = true
	month.content.rules.stay_event.chance = 1.0
	month.player.location = "ridge"
	month.gather_long()
	check(str(month.pending_event.get("id", "")).begins_with("stay_"), "a month on the slope brings one (%s)" % month.pending_event.get("id", ""))
	check(Session.new().restore(JSON.parse_string(JSON.stringify(month.snapshot()))), "and it can be saved open")

## 住处的小事: out of the quiet room after weeks, something small of the place one lives in — the gate's for
## its disciples, the inn's for the rest; each once, days apart, and what was begun is met again later.
func _homes() -> void:
	var content = _game().content
	for home: Array in [["sect", "qingyun", 13, ""], ["market", "", 6, ""], ["market", "", 5, "yunxi_abode"]]:
		var game := _game()
		game.player.location = home[0]
		game.player.affiliation = home[1]
		# At the inn, or in the hut by the stream let for a year: what happens there differs.
		if not str(home[3]).is_empty():
			game.world.flags[home[3]] = true
		game.player.stage = 1
		game.player.stones = 50
		Events.roll_home(game, 60)
		check(game.pending_event.is_empty(), "nothing with encounters off")
		game.encounters_enabled = true
		Events.roll_home(game, 5)
		check(game.pending_event.is_empty(), "nothing after a few days")
		var seen: Array[String] = []
		var last := -1000
		var near := 1000
		for stay: int in 400:
			game.world.day = int(game.world.day) + 10
			Events.roll_home(game, 30)
			if game.pending_event.is_empty():
				continue
			var id := str(game.pending_event.id)
			if not id.begins_with("home_"):
				# The place has business of its own.
				game.pending_event = {}
				continue
			near = mini(near, int(game.world.day) - last)
			last = int(game.world.day)
			check(id not in seen and content.events[id].location == home[0], "%s, once and at home" % id)
			seen.append(id)
			if seen.size() == 1:
				check(Session.new().restore(JSON.parse_string(JSON.stringify(game.snapshot()))), "it can be saved open (%s)" % id)
			check(not game.choose_event("fish" if id == "home_cat" else str(content.events[id].choices[-1].id)).is_empty() and str(game.pending_event.get("id", "")) != id, id + " is answered")
			game.pending_event = {}
		# One of the two replies to the letter home never comes: it follows what was written.
		check(seen.size() == home[2], "%s has its own (%d: %s)" % [home[0], seen.size(), seen])
		check(near >= int(content.rules.home_event.gap), "never two close together (%d days)" % near)
	check(content.events.keys().filter(func(id: String) -> bool: return content.events[id] is Dictionary and content.events[id].get("trigger", "") == "home").size() == 22, "all of them are there")

## What is met again and again is told in several ways, each whole, and stays the same while it stands open.
func _tellings() -> void:
	var game := _game()
	# The first night market is a scene and ends in its own words; the later ones take turns.
	game.pending_event = {"id": "night_market", "day": 1}
	check(not Events.scene(game).is_empty() and Events.telling(game) == str(game.content.events.night_market.text), "a scene ends in its own words")
	game.choose_event("stroll")
	check(game.has_flag("night_seen"), "seen once")
	var ways: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/tellings.json"))
	for event_id: String in ways:
		if event_id.begins_with("_"):
			continue
		for kind: String in ways[event_id]:
			var heard := {}
			for day: int in ways[event_id][kind].size() + 1:
				game.pending_event = {"id": event_id, "day": day, "values": {"enemy": "" if kind == "any" else kind, "foe": "某人", "board_name": "某处", "ward": "某符", "words": "某话", "bounty": "300", "pay": "40"}}
				var told: String = Events.telling(game)
				heard[told] = true
				if told.is_empty() or told.contains("{") or told != Events.telling(game):
					check(false, "%s (%s) is told whole: %s" % [event_id, kind, told.left(30)])
				Events.tell(game, event_id + ":" + ("" if kind == "any" else kind))
			var known: int = ways[event_id][kind].size() + (1 if kind == "any" else 0)
			check(heard.size() == known, "%s (%s) is told in %d ways (%d)" % [event_id, kind, known, heard.size()])
	game.pending_event = {}
	check(Events.telling(game).is_empty(), "nothing pending, nothing told")
