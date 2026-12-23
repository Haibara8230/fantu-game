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
	_tellings()
	_stays()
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
	Events.start(game, "road_letter")
	game.choose_event("carry")
	check(game.world.flags.get("road_letter", false), "the letter is carried along")
	game.pending_event = {}
	var copy := Session.new()
	check(copy.restore(JSON.parse_string(JSON.stringify(game.snapshot()))) and copy.world.flags.get("road_letter", false), "a save keeps it")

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

## What is met again and again is told in several ways, each whole, and stays the same while it stands open.
func _tellings() -> void:
	var game := _game()
	var ways: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/tellings.json"))
	for event_id: String in ways:
		if event_id.begins_with("_"):
			continue
		for kind: String in ways[event_id]:
			var heard := {}
			for day: int in 60:
				game.pending_event = {"id": event_id, "day": day, "values": {"enemy": "" if kind == "any" else kind, "foe": "某人", "board_name": "某处", "ward": "某符"}}
				var told: String = Events.telling(game)
				heard[told] = true
				if told.is_empty() or told.contains("{") or told != Events.telling(game):
					check(false, "%s (%s) is told whole: %s" % [event_id, kind, told.left(30)])
			var known: int = ways[event_id][kind].size() + (1 if kind == "any" else 0)
			check(heard.size() == known, "%s (%s) is told in %d ways (%d)" % [event_id, kind, known, heard.size()])
	game.pending_event = {}
	check(Events.telling(game).is_empty(), "nothing pending, nothing told")
