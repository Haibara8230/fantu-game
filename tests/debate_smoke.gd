extends SceneTree
## 第 4 批 (debate.gd): 灵感 grows with the days and 悟性 and is spent on a debate; whom to debate on which
## 道 is chosen from what both know; the game of cards is played alone against the other's topics; the
## same person gives different results for a different topic and for more or less 灵感; the game under
## way is never saved.
const Session = preload("res://scripts/core/session.gd")
const Debate = preload("res://scripts/core/debate.gd")
var checks := 0
var failures := 0

func check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		printerr("FAIL: " + message)

func _initialize() -> void:
	create_timer(120.0).timeout.connect(func() -> void: printerr("TIMEOUT: test did not finish (likely a script error)"); quit(1))
	_inspiration()
	_who_knows()
	_choosing()
	_game_rules()
	_results_differ()
	_reckoning()
	_saves()
	_thoughts()
	_lectures()
	_elders()
	print("DEBATE: %d checks, %d failures" % [checks, failures])
	quit(0 if failures == 0 else 1)

func _game(seed_value: int = 71) -> Session:
	var game := Session.new()
	game.encounters_enabled = false
	game.retreat_limits = false
	game.new_game("论道", seed_value, ["metal", "wood", "fire"])
	game.player.longevity = {"test": 300}
	return game

## A generated person here, met and friendly enough, and the player at 略有小成 on every 道 they know.
func _friend(game: Session) -> String:
	var person_id := ""
	for candidate: String in game.present_npcs():
		if game.is_generated(candidate) and game.person(candidate).attitude != "hostile":
			person_id = candidate
			break
	game.mark_met(person_id)
	Session.Events.person(game, person_id).relation = 40
	for path: String in Debate.stages_of(game, person_id):
		game.Dao.ensure(game).xp[path] = 8000
	return person_id

func _inspiration() -> void:
	var game := _game()
	check(Debate.inspiration(game) == 20, "a journey begins with 20 灵感")
	var long := _game()
	var short := _game()
	long.wait(360)
	for month: int in 12:
		short.wait(30)
	check(Debate.inspiration(long) == 92 and Debate.held(long) == Debate.held(short), "a year brings 72 灵感, the same however the days are passed (%d, %d)" % [Debate.inspiration(long), Debate.inspiration(short)])
	long.wait(360)
	check(Debate.inspiration(long) == 100, "and it stops at 100")
	var quick := _game()
	quick.player.elixirs = {"gains": {"wit": 100}}
	quick.wait(150)
	check(Debate.inspiration(quick) == 20 + 60, "悟性 100 doubles it (%d)" % Debate.inspiration(quick))

func _who_knows() -> void:
	var game := _game()
	var gu := Debate.stages_of(game, "gu_changgeng")
	check(int(gu.get("sword", 0)) == 2 and int(gu.get("qi", 0)) == 1, "a handwritten sect person knows the sect's 道 above their realm, and 气: %s" % gu)
	check(Debate.stages_of(game, "boatman").is_empty(), "a mortal knows none")
	check(int(Debate.stages_of(game, "elder:qingyun").get("sword", 0)) == 4, "an elder is as the data says")
	var person_id := _friend(game)
	var stages := Debate.stages_of(game, person_id)
	check(not stages.is_empty() and stages.size() <= 4 and stages == Debate.stages_of(game, person_id), "a generated person knows a few 道, fixed by who they are: %s" % stages)

func _choosing() -> void:
	var game := _game()
	var person_id := _friend(game)
	var theirs := Debate.stages_of(game, person_id)
	var topics := Debate.topics(game, person_id)
	check(topics.size() == theirs.size(), "every 道 both know is offered")
	for topic: Dictionary in topics:
		check(int(topic.count) == clampi(3 + int(topic.mine) - int(topic.theirs), 1, 5) and int(topic.need) == int(topic.theirs), "topics follow 道境: %s" % topic)
	var path := str(topics[0].path)
	game.Dao.ensure(game).xp[path] = 30000
	var deeper: Dictionary = Debate.topics(game, person_id).filter(func(topic: Dictionary) -> bool: return str(topic.path) == path)[0]
	check(int(deeper.count) == mini(5, int(topics[0].count) + 1), "knowing a 道 better than them, more topics")
	check(Debate.block(game, person_id).is_empty(), "a friend here can be debated")
	Session.Events.person(game, person_id).relation = 10
	check(not Debate.block(game, person_id).is_empty(), "a stranger cannot")
	Session.Events.person(game, person_id).relation = 40
	game.Dao.ensure(game).inspiration = 19999
	check(Debate.block(game, person_id).contains("灵感"), "short of 20 灵感, no debate")
	check(game.npc_options(person_id).any(func(option: Dictionary) -> bool: return str(option.id) == "debate" and not option.available and str(option.reason).contains("灵感")), "and the option says why")
	check(not Debate.block(game, "elder:qingyun").is_empty(), "an elder is not seen by the unknown")

func _game_rules() -> void:
	var game := _game()
	var person_id := _friend(game)
	var path := str(Debate.topics(game, person_id)[0].path)
	var before := game.snapshot()
	check(Debate.begin(game, person_id, path).is_empty() and game.lundao.hand.size() == 3, "sitting down draws three cards")
	check(not game.blocked().is_empty() and game.snapshot() == before, "the debate holds everything else and changes nothing yet")
	var hand: Array = game.lundao.hand.duplicate()
	Debate.abandon(game)
	Debate.begin(game, person_id, path)
	check(game.lundao.hand == hand, "the cards are fixed by the day, not drawn anew by getting up")
	game.lundao.hand = [2, 2, 1]
	check(not Debate.merge(game, 0, 2).is_empty(), "two cards of different levels do not merge")
	check(Debate.merge(game, 0, 1).is_empty() and game.lundao.hand == [3, 1] and int(game.lundao.merge_xp) > 0, "two of a level make one higher, with 悟道值")
	game.lundao.need = 3
	check(not Debate.present(game, 1).is_empty() and Debate.present(game, 0).is_empty() and int(game.lundao.done) == 1, "only a card of the level asked makes a topic good")
	game.lundao.hand = [1, 1, 1, 1, 1, 1, 1, 1]
	Debate.next_round(game)
	check(game.lundao.hand.size() == 8 and int(game.lundao.round) == 2, "the hand holds eight; the lowest fall away")

## The acceptance: the same person, a different topic or a different 灵感, a different result.
func _results_differ() -> void:
	var results := {}
	for case: Array in [["first", 80], ["second", 80], ["first", 30]]:
		var game := _game()
		var person_id := _friend(game)
		var topics := Debate.topics(game, person_id)
		if topics.size() < 2:
			game.Dao.ensure(game).xp[str(topics[0].path)] = 30000
		topics = Debate.topics(game, person_id)
		var path := str(topics[0 if case[0] == "first" else topics.size() - 1].path)
		game.Dao.ensure(game).inspiration = int(case[1]) * 1000
		Debate.begin(game, person_id, path)
		var text := ""
		for move: int in 200:
			text = Debate.plain_move(game)
			if game.lundao.is_empty():
				break
		results["%s:%d" % case] = [path, game.Dao.pending(game), int(game.Dao.state(game).debate_xp)]
	check(results["first:80"] != results["second:80"], "another topic, another result: %s / %s" % [results["first:80"], results["second:80"]])
	check(results["first:80"] != results["first:30"] and int(results["first:80"][2]) > int(results["first:30"][2]), "more 灵感, more from it: %s / %s" % [results["first:80"], results["first:30"]])

func _reckoning() -> void:
	var game := _game()
	var person_id := _friend(game)
	game.People.bring_near(game, person_id)
	var xp_before := int(game.world.lives.people[person_id].xp)
	var topic: Dictionary = Debate.topics(game, person_id)[0]
	var day := int(game.world.day)
	Debate.begin(game, person_id, str(topic.path))
	var text := ""
	for move: int in 200:
		text = Debate.plain_move(game)
		if game.lundao.is_empty():
			break
	var done := int(game.chronicle.entries[-1].args.get("done", -1)) if not game.chronicle.entries.is_empty() else -1
	check(game.lundao.is_empty() and int(game.world.day) == day + 3 and text.contains("论道"), "the debate is reckoned after three days: %s" % text.left(120))
	check(Debate.inspiration(game) < 20, "the 灵感 is spent")
	check(game.Dao.pending_of(game, str(topic.path)) == done * int(topic.each) and done > 0, "each topic made good brings its insight (%d topics)" % done)
	check(int(game.world.lives.people[person_id].xp) > xp_before, "the friend grows from it too")
	check(not Debate.block(game, person_id).is_empty() and game.npc_options(person_id).any(func(option: Dictionary) -> bool: return str(option.id) == "debate" and not option.available), "and not again for a while")

func _saves() -> void:
	var game := _game()
	var person_id := _friend(game)
	game.wait(100)
	Debate.begin(game, person_id, str(Debate.topics(game, person_id)[0].path))
	var saved: Dictionary = JSON.parse_string(JSON.stringify(game.snapshot()))
	var copy := Session.new()
	check(copy.restore(saved) and copy.lundao.is_empty() and Debate.held(copy) == Debate.held(game), "a save in the middle of a debate comes back with the 灵感 and no debate begun")
	var broken: Dictionary = saved.duplicate(true)
	broken.player.dao.inspiration = 100001
	check(not Session.new().restore(broken), "too much 灵感 is refused")
	var old: Dictionary = saved.duplicate(true)
	old.player.dao.erase("inspiration")
	var older := Session.new()
	check(older.restore(old) and Debate.inspiration(older) == 20, "a save from before 灵感 starts at 20")

## 思绪: each lot lasts three years from the month it came in, is told once when it goes, never stops a
## retreat, and the first to go is absorbed first.
func _thoughts() -> void:
	var game := _game()
	game.wait(10)
	game.Dao.gain(game, "wood", 500, true, "斗法")
	game.Dao.gain(game, "wood", 300, true, "斗法")
	var lots: Array = game.Dao.state(game).thoughts
	check(lots.size() == 1 and int(lots[0].amount) == 800 and int(lots[0].until) == 30 + 1080 and str(lots[0].from) == "斗法", "insight of one source in a month is one lot, lasting three years: %s" % str(lots))
	game.wait(400)
	game.Dao.gain(game, "wood", 200, true, "论道")
	check(game.Dao.pending_of(game, "wood") == 1000 and int(game.Dao.next_lost(game).amount) == 800, "the lot that goes first is told")
	game.player.stones = 5000
	game.Dao.reflect(game, "wood", 10)
	check(game.Dao.pending_of(game, "wood") == 700 and int(game.Dao.state(game).thoughts[0].amount) == 500, "reflecting takes from the first to go: %s" % str(game.Dao.state(game).thoughts))
	var long := _game()
	var short := _game()
	for g: Session in [long, short]:
		g.Dao.gain(g, "fire", 400, true, "闭关")
		g.Dao.gain(g, "fire", 100, true, "论道·某人")
	long.cultivate(1200)
	for step: int in 40:
		short.wait(30)
	check(long.Dao.pending(long).is_empty() and long.Dao.state(long).thoughts == short.Dao.state(short).thoughts, "three years on they are gone, however the days were passed")
	var told: Array = long.chronicle.entries.filter(func(entry: Dictionary) -> bool: return str(entry.id) == "thoughts_lost")
	check(told.size() == 1 and int(told[0].args.amount) == 500, "told once, a line a path")
	check(int(long.world.day) == 1200, "and the retreat went on to its end")
	var old: Dictionary = JSON.parse_string(JSON.stringify(game.snapshot()))
	old.player.dao.erase("thoughts")
	old.player.dao.pending = {"wood": 900, "fire": 0}
	var older := Session.new()
	check(older.restore(old) and older.Dao.state(older).thoughts.size() == 1 and int(older.Dao.state(older).thoughts[0].until) == -1 and older.Dao.next_lost(older).is_empty(), "a save's waiting insight becomes a lot that never goes")
	older.wait(3600)
	check(older.Dao.pending_of(older, "wood") == 900, "and stays")
	for broken: Callable in [
		func(data: Dictionary) -> void: data.player.dao.thoughts[0].path = "nothing",
		func(data: Dictionary) -> void: data.player.dao.thoughts[0].until = -5,
		func(data: Dictionary) -> void: data.player.dao.thoughts[0].erase("from"),
		func(data: Dictionary) -> void: data.player.dao.pending = {},
	]:
		var bad: Dictionary = JSON.parse_string(JSON.stringify(game.snapshot()))
		broken.call(bad)
		check(not Session.new().restore(bad), "a broken 思绪 is refused")

## 宗门讲法: a sect's own, at its gate, once a month; given at 小成 for contribution.
func _lectures() -> void:
	var game := _game()
	check(not game.Debate.lecture_block(game, false).is_empty() or game.Sect.member(game), "a wanderer hears none")
	game.player.affiliation = "qingyun"
	game.player.rank = 0
	game.player.location = str(game.Sect.info(game, "qingyun").place)
	var path := game.Debate.lecture_path(game)
	check(path == "sword" and game.Debate.lecture_block(game, false).is_empty(), "青云's disciples hear of the sword")
	var day := int(game.world.day)
	game.Debate.lecture(game, false)
	check(int(game.world.day) == day + 1 and game.Dao.pending_of(game, "sword") == 200, "a day's lecture, insight by rank")
	check(not game.Debate.lecture_block(game, false).is_empty(), "once a month")
	game.wait(30)
	check(not game.Debate.lecture_block(game, true).is_empty(), "to give it, the sword must be 小成")
	game.Dao.ensure(game).xp.sword = 8000
	var contribution := int(game.player.get("contribution", 0))
	game.Debate.lecture(game, true)
	check(int(game.player.contribution) == contribution + 30 and game.Dao.pending_of(game, "sword") == 350, "giving it brings contribution and a little insight")

## 拜访长老: the well-known, at a sect's gate, once a year.
func _elders() -> void:
	var game := _game()
	game.player.location = str(game.Sect.info(game, "qingyun").place)
	check(game.Debate.elders_here(game) == ["qingyun"], "青云's elder is found at its gate")
	var elder := game.Debate.ELDER + "qingyun"
	game.Dao.ensure(game).xp.sword = 8000
	check(game.Debate.block(game, elder).contains("名声"), "not by the unknown")
	game.Renown.change(game, 160)
	check(game.Debate.block(game, elder).is_empty(), "by the well-known: %s" % game.Debate.block(game, elder))
	var topic: Dictionary = game.Debate.topics(game, elder).filter(func(entry: Dictionary) -> bool: return str(entry.path) == "sword")[0]
	check(str(topic.path) == "sword" and int(topic.need) == 4 and int(topic.count) == 1, "the elder's sword asks much and gives much: %s" % topic)
	game.Debate.begin(game, elder, "sword")
	for move: int in 200:
		game.Debate.plain_move(game)
		if game.lundao.is_empty():
			break
	check(game.lundao.is_empty() and not game.Debate.block(game, elder).is_empty(), "and once a year")
	game.wait(360)
	check(not game.Debate.block(game, elder).contains("近期"), "a year on, again")
