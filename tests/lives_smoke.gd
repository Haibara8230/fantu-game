extends SceneTree
## 第 3 批 (lives.gd, people.gd): what the player does for and to generated people reaches their lives.
## One act of help changes what someone later has and does; a request asks for what they truly lack; what
## is handed over goes into their bag and is used, and how it went comes back by 传音; a better 宝物
## sold to them is worn; 劫杀 takes what they really hold; their 近况 can be heard of; all of it survives
## a save, and a save from before these rules starts them on its own day.
const Session = preload("res://scripts/core/session.gd")
const Lives = preload("res://scripts/core/lives.gd")
const PILL := "foundation_pill"
var checks := 0
var failures := 0

func check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		printerr("FAIL: " + message)

func _initialize() -> void:
	create_timer(150.0).timeout.connect(func() -> void: printerr("TIMEOUT: test did not finish (likely a script error)"); quit(1))
	_help_changes_a_life()
	_requests()
	_gear()
	_robbery()
	_saves()
	print("LIVES: %d checks, %d failures" % [checks, failures])
	quit(0 if failures == 0 else 1)

func _game(seed_value: int = 61) -> Session:
	var game := Session.new()
	game.encounters_enabled = false
	game.retreat_limits = false
	game.new_game("人物", seed_value, ["metal", "wood", "fire"])
	game.player.longevity = {"test": 300}
	return game

## A generated person of the sect, met, near and at 炼气圆满 with plenty of silver: they lack only the
## 筑基丹.
func _ready_one(game: Session) -> String:
	var person_id := ""
	for candidate: String in game.present_npcs():
		if game.is_generated(candidate) and game.person(candidate).attitude != "hostile" and int(game.person(candidate).realm) == 0:
			person_id = candidate
			break
	game.mark_met(person_id)
	game.People.bring_near(game, person_id)
	var state: Dictionary = game.world.lives.people[person_id]
	var day := Lives.month_start(int(game.world.day))
	state.merge({"realm": 0, "xp": Lives.need_xp(game.content, 0), "stones": 500, "items": {}, "herbs": 0, "doing": "", "day": day, "since": day, "until": day, "hurt_until": -1, "gift": {}}, true)
	game._lives_next = -1
	game.People._settle(game, game.life_by_id(person_id), day)
	return person_id

func _help_changes_a_life() -> void:
	var helped := _game()
	var alone := _game()
	var first := _ready_one(helped)
	var second := _ready_one(alone)
	check(not first.is_empty() and first == second, "the same world has the same person ready for 筑基 (%s)" % first)
	check(str(helped.world.lives.people[first].need) == PILL and str(alone.world.lives.people[first].need) == PILL, "what they lack is the 筑基丹")
	check(not helped.People.doing_of(helped, first).is_empty(), "their 近况 can be heard of: %s" % helped.People.doing_of(helped, first))
	helped.People.give_to(helped, first, PILL, 1)
	check(int(helped.world.lives.people[first].items.get(PILL, 0)) == 1 and not helped.world.lives.people[first].gift.is_empty(), "the pill goes into their bag, to be used")
	for game: Session in [helped, alone]:
		game.wait(3600)
		game.wait(3600)
	var mine: Dictionary = helped.world.lives.people[first]
	var theirs: Dictionary = alone.world.lives.people[first]
	check(int(mine.realm) + int(mine.lessons) > int(theirs.realm) + int(theirs.lessons) or mine.steps != theirs.steps, "one gift changes what came of them (%d/%d against %d/%d)" % [int(mine.realm), int(mine.lessons), int(theirs.realm), int(theirs.lessons)])
	var told: Array = helped.world.letters.filter(func(letter: Dictionary) -> bool: return str(letter.npc) == first and str(letter.get("kind", "")) in ["bond:used_rose", "bond:used_failed"])
	check(told.size() == 1 and mine.gift.is_empty(), "how the pill went comes back by 传音, once")
	check(helped.journal_lines().any(func(line: String) -> bool: return line.contains("筑基丹")), "and its words name the pill")

func _requests() -> void:
	var game := _game()
	game.content.rules.requests.chance = 1.0
	var person_id := _ready_one(game)
	var request: Dictionary = game.People.request_of(game, person_id)
	check(str(request.get("item", "")) == PILL and int(request.count) == 1, "a request asks for what they truly lack: %s" % request)
	check(int(request.stones) <= int(game.world.lives.people[person_id].stones), "the thanks come out of their own purse")
	game.add_item(PILL, 1)
	var stones_before := int(game.world.lives.people[person_id].stones)
	var where := game.People.npc_location(game, person_id)
	if not where.is_empty() and where != str(game.player.location):
		game.travel(where)
	var text := game.interact(person_id, "help")
	var state: Dictionary = game.world.lives.people[person_id]
	check(game.item_count(PILL) == 0 and (int(state.items.get(PILL, 0)) == 1 or int(state.lessons) > 0 or int(state.realm) > 0), "helping hands the pill over: %s" % text)
	check(int(state.stones) == stones_before - int(request.stones), "and they pay what they promised")

func _gear() -> void:
	var game := _game()
	var person_id := _ready_one(game)
	var equipment: Dictionary = game.person(person_id).loadout.equipment
	var slot := ""
	for key: String in equipment:
		slot = key
		if not str(equipment[key]).is_empty():
			break
	var worn := str(equipment[slot])
	var better := ""
	if worn.is_empty():
		var bases: Array = game.content.equipment_data.bases.keys().filter(func(key: String) -> bool: return str(game.content.equipment_data.bases[key].slot) == slot and not game.content.equipment_data.bases[key].has("named"))
		bases.sort()
		better = game.Arsenal.equipment_id(str(bases[0]), 2, "none", [], 0)
	else:
		var parts := worn.split(":")
		better = game.Arsenal.equipment_id(parts[1], mini(int(parts[2]) + 2, game.content.equipment_data.tiers.size()), parts[3], [] if parts[4].is_empty() else Array(parts[4].split("+")), int(parts[5]))
	game.People.give_to(game, person_id, better, 1)
	check(str(game.person(person_id).loadout.equipment[slot]) == better, "a better 宝物 is worn (%s over %s)" % [better, worn])
	var plain := game.Arsenal.equipment_id(better.split(":")[1], 1, "none", [], 0)
	game.People.give_to(game, person_id, plain, 1)
	check(str(game.person(person_id).loadout.equipment[slot]) == better, "a lesser one is not")

func _robbery() -> void:
	var game := _game()
	var person_id := _ready_one(game)
	game.People.give_to(game, person_id, "liaoshang_pill", 2)
	var held := int(game.world.lives.people[person_id].stones)
	var stones := int(game.player.stones)
	var pills := game.item_count("liaoshang_pill")
	game.Renown.rob_won(game, person_id)
	var state: Dictionary = game.world.lives.people[person_id]
	check(game.item_count("liaoshang_pill") == pills + 2 and int(game.player.stones) == stones + held, "劫杀 takes what they really held: their things and all %d stones" % held)
	check(state.items.is_empty() and int(state.stones) == 0, "and leaves them nothing")

func _saves() -> void:
	var game := _game()
	var person_id := _ready_one(game)
	game.People.give_to(game, person_id, PILL, 1)
	var copy := Session.new()
	check(copy.restore(JSON.parse_string(JSON.stringify(game.snapshot()))), "a journey with people living their lives survives a save")
	check(JSON.stringify(copy.world.lives) == JSON.stringify(game.world.lives), "and their states come back whole")
	copy.wait(720)
	game.wait(720)
	check(JSON.stringify(copy.world.lives) == JSON.stringify(game.world.lives), "and go on the same after it")
	for broken: Callable in [
		func(data: Dictionary) -> void: data.world.lives.people[person_id].realm = 9,
		func(data: Dictionary) -> void: data.world.lives.people[person_id].doing = "flying",
		func(data: Dictionary) -> void: data.world.lives.people[person_id].items = {"no_such_item": 1},
		func(data: Dictionary) -> void: data.world.lives.people[person_id].gear = {"weapon": "e:nothing"},
		func(data: Dictionary) -> void: data.world.lives.near.append("g:99999:0"),
	]:
		var bad: Dictionary = JSON.parse_string(JSON.stringify(game.snapshot()))
		if bad.world.lives.near is Dictionary:
			bad.world.lives.near = bad.world.lives.near.keys()
		broken.call(bad)
		check(not Session.new().restore(bad), "a broken life state is refused")
	var old: Dictionary = JSON.parse_string(JSON.stringify(game.snapshot()))
	old.world.erase("lives")
	var older := Session.new()
	check(older.restore(old) and int(older.world.lives.origin) == int(older.world.day) and older.world.lives.near.is_empty(), "a save from before these rules starts them on its own day")
