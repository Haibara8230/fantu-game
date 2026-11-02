extends SceneTree
## 第 7 批之三 (courtship.gd): a confession is three questions by the other's temper and a score of the
## answers, favor, realms, years, 名声 and wealth; refused, a year's wait and less favor. 双修秘术 give the
## bond more; 精元 gathered with the 道侣 in the estate turns into cultivation at the next retreat there,
## the 道侣 sharing it. All of it saved.
const Session = preload("res://scripts/core/session.gd")
const Courtship = preload("res://scripts/core/courtship.gd")
var checks := 0
var failures := 0

func check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		printerr("FAIL: " + message)

func _initialize() -> void:
	create_timer(120.0).timeout.connect(func() -> void: printerr("TIMEOUT: test did not finish (likely a script error)"); quit(1))
	_confessing()
	_arts()
	_essence()
	_saves()
	print("COMPANION: %d checks, %d failures" % [checks, failures])
	quit(0 if failures == 0 else 1)

func _game(seed_value: int = 29) -> Session:
	var game := Session.new()
	game.encounters_enabled = false
	game.retreat_limits = false
	game.new_game("道侣", seed_value, ["metal", "wood", "fire"])
	game.player.realm = 1
	game.player.longevity = {"test": 300}
	game.refresh_realm_stats()
	return game

## A generated person here, brought near, liked well enough to be asked.
func _beloved(game: Session, favor: int = 200) -> String:
	for candidate: String in game.living_people():
		if game.is_generated(candidate) and game.People.bring_near(game, candidate):
			game.player.location = game.People.npc_location(game, candidate)
			Session.Events.person(game, candidate).relation = favor
			game.mark_met(candidate)
			return candidate
	return ""

## The right answer to each of a person's questions.
func _right(game: Session, person_id: String) -> Array:
	var picked: Array = []
	for asked: Array in Courtship.questions(game, person_id):
		for index: int in asked[1].size():
			if bool(asked[1][index][1]):
				picked.append(index)
	return picked

func _confessing() -> void:
	var game := _game()
	var person := _beloved(game)
	var asked: Array = Courtship.questions(game, person)
	check(asked.size() == 3 and str(game.person(person).personality) != "", "three questions by their temper (%s)" % str(game.person(person).personality))
	check(asked[2] == Courtship.data(game).confess.side_questions[Courtship.side_of(game, person)], "the third by their side (%s)" % Courtship.side_of(game, person))
	# A near person from 筑基 on now and then carries a 双修秘术 (lives.gd).
	var carried := 0
	for index: int in 400:
		var state: Dictionary = game.People.Lives.taken_up(game.content, index, {"id": "g:%d:0" % index}, {"realm": 1, "xp": 0}, 0, [])
		carried += 1 if state.items.keys().any(func(id: String) -> bool: return id.begins_with("shuangxiu_")) else 0
	check(carried > 0 and carried < 60, "some near people carry a 双修秘术 (%d of 400)" % carried)
	var offered: Array = game.npc_options(person).filter(func(option: Dictionary) -> bool: return str(option.id) == "companion")
	check(offered.size() == 1 and str(offered[0].label).begins_with("表白") and bool(offered[0].available), "the 表白 is offered once favor allows")
	check(game.interact(person, "companion") == "", "it opens its own page, nothing done yet")
	game.player.stones = 10000
	var right := Courtship.score(game, person, _right(game, person))
	var wrong := Courtship.score(game, person, [-1, -1, -1])
	check(int(right.total) - int(wrong.total) == 45 and right.parts.size() == 6, "each right answer counts fifteen; six parts are told: %s" % str(right.parts))
	game.player.stones = 0
	var poorer := Courtship.score(game, person, _right(game, person))
	check(int(poorer.total) < int(right.total), "wealth counts")
	var favor := int(game.favor(person))
	var told: String = game.confess(person, [-1, -1, -1])
	check(str(game.world.companion).is_empty() and int(game.favor(person)) == favor - 20 and told.contains("摇了头"), "too little, they refuse and think less of the player: %s" % told)
	check(not Courtship.confess_block(game, person).is_empty() and not game.npc_options(person).any(func(option: Dictionary) -> bool: return str(option.id) == "companion" and bool(option.available)), "not again within a year")
	var since := int(game.world.day)
	var guard := 0
	while int(game.world.day) < since + 361 and guard < 40:
		guard += 1
		game.pending_event = {}
		game.wait(30)
	Session.Events.person(game, person).relation = 200
	game.player.stones = 10000
	game.player.location = game.People.npc_location(game, person)
	check(int(Courtship.score(game, person, _right(game, person)).total) >= int(Courtship.data(game).confess.need), "enough with the right answers and the favor grown")
	var again: String = game.confess(person, _right(game, person))
	check(str(game.world.companion) == person, "a year on, answered well, they become the 道侣: %s" % again.left(120))
	check(Courtship.confess_block(game, person).contains("一生"), "one in a life")

func _arts() -> void:
	var game := _game()
	var person := _beloved(game)
	game.player.stones = 10000
	game.confess(person, _right(game, person))
	check(is_equal_approx(Courtship.estate_rate(game), 0.05), "a living 道侣 adds a little to an estate retreat")
	game.add_item("shuangxiu_yinyang", 2)
	game.use_item("shuangxiu_yinyang")
	check(Courtship.knows(game, "yinyang") and is_equal_approx(Courtship.estate_rate(game), 0.15) and not game.use_block("shuangxiu_yinyang").is_empty(), "阴阳合欢诀 adds a tenth more, read once")
	game.add_item("shuangxiu_tongxin", 1)
	game.use_item("shuangxiu_tongxin")
	var parts: Array = game.Breakthrough.odds(game, game.Breakthrough.default_plan(game)).parts
	check(parts.any(func(part: Array) -> bool: return str(part[0]) == "同心诀" and int(part[1]) == 5), "同心诀 adds five to a breakthrough while the 道侣 lives")
	var lone := _game(30)
	lone.add_item("shuangxiu_tongxin", 1)
	lone.use_item("shuangxiu_tongxin")
	check(Courtship.breakthrough_bonus(lone) == 0 and Courtship.estate_rate(lone) == 0.0, "without a 道侣 the arts do nothing")

func _essence() -> void:
	var game := _game()
	var person := _beloved(game)
	game.player.stones = 100000
	game.confess(person, _right(game, person))
	game.player.location = "nanming"
	game.world.flags["tiannan_known"] = true
	game.Estate.acquire(game)
	check(game.Estate.here(game), "an estate of one's own")
	game.player.mind = 100000
	game.cultivate(30)
	var per: int = int(Courtship.data(game).jingyuan.per_day[1])
	check(int(game.player.jingyuan) == 30 * per, "a month with the 道侣 in the estate gathers 精元 by the realm (%d)" % int(game.player.jingyuan))
	var held := int(game.player.jingyuan)
	var xp := int(game.player.xp)
	var told: String = game.cultivate(30)
	check(held > 0 and told.contains("精元化开") and told.contains("也一样") and int(game.player.xp) > xp, "the next retreat there turns it into cultivation, the 道侣 sharing it: %s" % told.left(160))
	check(int(game.player.jingyuan) == 30 * per, "and gathers anew")
	game.player.location = "town"
	var before := int(game.player.jingyuan)
	game.cultivate(30)
	check(int(game.player.jingyuan) == before, "away from the estate nothing is gathered")

func _saves() -> void:
	var game := _game()
	game.add_item("shuangxiu_taihe", 1)
	game.use_item("shuangxiu_taihe")
	game.player.jingyuan = 120
	var saved: Dictionary = JSON.parse_string(JSON.stringify(game.snapshot()))
	var copy := Session.new()
	check(copy.restore(saved) and Courtship.knows(copy, "taihe") and int(copy.player.jingyuan) == 120, "双修秘术 and 精元 are saved")
	var broken: Dictionary = saved.duplicate(true)
	broken.player.dual_arts = ["nothing"]
	check(not Session.new().restore(broken), "an unknown art is refused")
	var negative: Dictionary = saved.duplicate(true)
	negative.player.jingyuan = -3
	check(not Session.new().restore(negative), "精元 below nothing is refused")
