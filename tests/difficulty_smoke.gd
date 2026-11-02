extends SceneTree
## 第 7 批之一 (difficulty.gd): a 难度 chosen apart from the 起点, fixed for the journey, touching duels
## only — how hard foes strike and how much they take (the 天劫's bolts are not more), qi each turn and at
## the opening; saved, and 普通 for journeys from before it.
const Session = preload("res://scripts/core/session.gd")
const Difficulty = preload("res://scripts/core/difficulty.gd")
const Opening = preload("res://scripts/core/opening.gd")
var checks := 0
var failures := 0

func check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		printerr("FAIL: " + message)

func _initialize() -> void:
	create_timer(120.0).timeout.connect(func() -> void: printerr("TIMEOUT: test did not finish (likely a script error)"); quit(1))
	_choosing()
	_duels()
	_saves()
	print("DIFFICULTY: %d checks, %d failures" % [checks, failures])
	quit(0 if failures == 0 else 1)

func _game(challenge: String = "", seed_value: int = 17) -> Session:
	var game := Session.new()
	game.encounters_enabled = false
	game.new_game("难度", seed_value, ["metal", "wood", "fire"], "plain", {}, challenge)
	return game

func _choosing() -> void:
	var game := _game()
	check(str(game.player.difficulty) == "normal" and Difficulty.levels(game.content).size() == 5, "five levels; a journey is 普通 unless chosen")
	check(str(_game("despair").player.difficulty) == "despair" and str(_game("nothing").player.difficulty) == "normal", "the one chosen is kept; an unknown one is 普通")
	var choice: Dictionary = Opening.fresh(game.content)
	check(str(choice.challenge) == "normal", "the opening starts at 普通")
	choice.challenge = "nothing"
	check(Opening.block(game.content, choice).contains("难度") or not Opening.block(game.content, choice).is_empty(), "an unknown 难度 cannot start a journey")
	check(Opening.points(game.content, {"difficulty": "xiushi"}) == Opening.points(game.content, {"difficulty": "xiushi", "challenge": "despair"}), "the 起点's points do not depend on the 难度")

func _duels() -> void:
	var base := int(_game().content.enemies.wolf.hp)
	for id: String in ["easy", "normal", "despair"]:
		var game := _game(id)
		game.begin_battle("wolf")
		check(int(game.battle.hp) == maxi(1, int(round(float(base) * Difficulty.foe_hp(game)))), "%s: a foe takes ×%s (%d)" % [id, str(Difficulty.foe_hp(game)), int(game.battle.hp)])
	var plain := _game()
	var hard := _game("despair")
	var soft := _game("easy")
	for game: Session in [plain, hard, soft]:
		game.begin_battle("wolf")
		game.player.hp = game.player.max_hp
	var hp := int(plain.player.hp)
	plain.Combat._hurt_player(plain, 30, 1.0, {})
	hard.Combat._hurt_player(hard, 30, 1.0, {})
	soft.Combat._hurt_player(soft, 30, 1.0, {})
	var taken := hp - int(plain.player.hp)
	check(hp - int(hard.player.hp) > taken and hp - int(soft.player.hp) < taken, "foes strike harder on 绝境, softer on 轻松 (%d / %d / %d)" % [hp - int(soft.player.hp), taken, hp - int(hard.player.hp)])
	check(soft.Combat.draw_count(soft) == plain.Combat.draw_count(plain) + 1, "轻松 draws one more qi a turn")
	check(hard.battle.orbs.size() < plain.battle.orbs.size() or hard.battle.orbs.size() == plain.battle.orbs.size() - 1, "绝境 opens with one fewer qi (%d / %d)" % [hard.battle.orbs.size(), plain.battle.orbs.size()])
	var bolts := _game("despair")
	bolts.Combat.begin_tribulation(bolts, "tribulation_ascend")
	check(int(bolts.battle.hp) == int(bolts.content.enemies.tribulation_ascend.hp), "the 天劫 brings no more bolts, only heavier ones")

func _saves() -> void:
	var game := _game("nightmare")
	var saved: Dictionary = JSON.parse_string(JSON.stringify(game.snapshot()))
	var copy := Session.new()
	check(copy.restore(saved) and str(copy.player.difficulty) == "nightmare", "the 难度 is saved")
	var broken: Dictionary = saved.duplicate(true)
	broken.player.difficulty = "impossible"
	check(not Session.new().restore(broken), "an unknown 难度 is refused")
	var old: Dictionary = saved.duplicate(true)
	old.player.erase("difficulty")
	var older := Session.new()
	check(older.restore(old) and str(Difficulty.current(older).id) == "normal", "a journey from before it is 普通")
