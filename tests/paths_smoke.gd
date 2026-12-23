extends SceneTree
## 择道 (paths.gd): the 流派 a journey's roots can feed, its arts at once and the third after three worthy
## wins; kept in a save, refused when malformed; an older save goes on without one. And 一招了结
## (combat.gd): the nameless and outgrown fall without a duel, unless the player would rather fight.
const Session = preload("res://scripts/core/session.gd")
const Paths = preload("res://scripts/core/paths.gd")
const Combat = preload("res://scripts/core/combat.gd")
var checks := 0
var failures := 0

func check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		printerr("FAIL: " + message)

func _initialize() -> void:
	create_timer(60.0).timeout.connect(func() -> void: printerr("TIMEOUT: test did not finish (likely a script error)"); quit(1))
	_offers()
	_third()
	_saves()
	_brushing()
	print("PATHS: %d checks, %d failures" % [checks, failures])
	quit(0 if failures == 0 else 1)

func _game(roots: Array) -> Session:
	var game := Session.new()
	game.encounters_enabled = false
	game.new_game("择道", 7, roots)
	return game

func _offers() -> void:
	var schools: Dictionary = Paths.data(_game(["metal"]).content).schools
	check(Paths.problem(_game(["metal"]).content).is_empty(), "the shipped 流派 pass their check")
	for roots: Array in [["metal"], ["wood"], ["water"], ["fire"], ["earth"], ["metal", "wood", "water", "fire", "earth"]]:
		var game := _game(roots)
		var offered: Array[String] = Paths.options(game)
		check(offered.size() >= 2 and offered.size() <= 4, "%s has two to four to choose from (%s)" % [roots, offered])
		check(offered.all(func(id: String) -> bool: return str(schools[id].get("root", "")) in roots + [""]), "none its roots cannot feed")
		for id: String in offered:
			var taker := _game(roots)
			var text: String = Paths.take(taker, id)
			check(text.contains(str(schools[id].name)) and schools[id].arts.all(func(art: String) -> bool: return art in taker.player.learned and art in taker.player.arts), "%s is taken up, both its arts ready" % id)
			check(Paths.take(taker, id).is_empty() and Paths.path(taker) == id, "and only once")
	var fire := _game(["fire"])
	check(Paths.take(fire, "frost").is_empty() and Paths.path(fire).is_empty(), "one the roots cannot feed is refused")

func _third() -> void:
	var game := _game(["metal"])
	check(Paths.wins_left(game) == 0 and Paths.after_win(game).is_empty(), "without a path no win counts")
	Paths.take(game, "sword_qi")
	var third := str(Paths.data(game.content).schools.sword_qi.third)
	check(Paths.wins_left(game) == 3 and not third in game.player.learned, "three wins to the third art")
	for left: int in [2, 1]:
		check(Paths.after_win(game).is_empty() and Paths.wins_left(game) == left, "%d to go" % left)
	var text: String = Paths.after_win(game)
	check(text.contains(str(game.content.technique(third).name)) and third in game.player.learned and Paths.wins_left(game) == 0, "the third win brings it, by its name (%s)" % text)
	# Through a real duel.
	game = _game(["fire"])
	Paths.take(game, "flame")
	Combat.begin_battle(game, "wolf", "event")
	game.battle.hp = 1
	for turn: int in 6:
		if not game.battle.is_empty():
			Combat.plain_turn(game)
	check(game.battle.is_empty() and int(game.player.path_wins) == 1, "a duel won against a worthy foe counts")

func _saves() -> void:
	var game := _game(["water"])
	Paths.take(game, "frost")
	Paths.after_win(game)
	var saved: Dictionary = JSON.parse_string(JSON.stringify(game.snapshot()))
	var copy := Session.new()
	check(copy.restore(saved) and Paths.path(copy) == "frost" and int(copy.player.path_wins) == 1, "a save keeps the path and its wins")
	var old: Dictionary = saved.duplicate(true)
	old.player.erase("path")
	old.player.erase("path_wins")
	copy = Session.new()
	check(copy.restore(old) and Paths.path(copy).is_empty() and Paths.wins_left(copy) == 0, "an older save goes on without one")
	for bad: Array in [["path", "nowhere"], ["path", 3], ["path_wins", -1], ["path_wins", 1.5], ["path_wins", "2"]]:
		var broken: Dictionary = saved.duplicate(true)
		broken.player[bad[0]] = bad[1]
		check(not Session.new().restore(broken), "%s = %s is refused" % bad)

func _brushing() -> void:
	var game := _game(["metal"])
	game.player.stage = 3
	game.player.xp = int(game.content.realm(0).stages[3].xp)
	game.refresh_realm_stats()
	Combat.begin_battle(game, "wolf", "event")
	check(Combat.trifling(game), "a wolf is a trifle at 圆满")
	var stones := int(game.player.stones)
	var text: String = game.conclude("", {})
	check(game.battle.is_empty() and int(game.player.stones) > stones and text.contains("山谷妖狼") and not game.content.retellings.falls.wolf.any(func(fall: String) -> bool: return text.contains(fall)), "so it falls without a duel, and pays (%s)" % text)
	game.brush_weak = false
	Combat.begin_battle(game, "wolf", "event")
	game.conclude("", {})
	check(not game.battle.is_empty(), "with the setting off it is fought")
	game.battle.clear()
	game.brush_weak = true
	for mark: Array in [["deadly", true], ["grudge", "x"], ["wanted", "x"]]:
		Combat.begin_battle(game, "wolf", "event")
		game.battle[mark[0]] = mark[1]
		check(not Combat.trifling(game), "never one that is %s" % mark[0])
		game.battle.clear()
	var young := _game(["metal"])
	Combat.begin_battle(young, "wolf", "event")
	check(not Combat.trifling(young), "nor an equal")
