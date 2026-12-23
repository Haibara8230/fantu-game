extends SceneTree
## 应对 (tempo.gd, docs/DUEL_REWORK_20261223.md): every intent has its answer, the same art again in a turn
## does half, 破绽 fills into 失衡 for one turn, next turn's qi is foretold truthfully, all of it survives a
## save and an older save goes on without it; and the acceptance measure: one key alone loses, answering
## the foe wins.
const Session = preload("res://scripts/core/session.gd")
const Combat = preload("res://scripts/core/combat.gd")
const Tempo = preload("res://scripts/core/tempo.gd")
const ROOTS := [["metal", "wood", "fire"], ["water", "earth"], ["metal"], ["wood", "water", "fire", "earth"], ["fire", "earth", "metal"]]
var checks := 0
var failures := 0

func check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		printerr("FAIL: " + message)

func _initialize() -> void:
	create_timer(120.0).timeout.connect(func() -> void: printerr("TIMEOUT: test did not finish (likely a script error)"); quit(1))
	_breaking()
	_blocking()
	_flurry()
	_repeating()
	_staggering()
	_foretelling()
	_saving()
	_people()
	_measure()
	print("TEMPO: %d checks, %d failures" % [checks, failures])
	quit(0 if failures == 0 else 1)

func _duel(enemy_id: String, move_id: String = "") -> Session:
	var game := Session.new()
	game.encounters_enabled = false
	game.new_game("应对", 51, ["metal", "wood", "fire"])
	game.player.max_hp = 9000
	game.player.hp = 9000
	Combat.begin_battle(game, enemy_id, "event")
	if not move_id.is_empty():
		_move(game, move_id)
	return game

func _move(game: Session, move_id: String) -> void:
	var enemy: Dictionary = game.content.enemies[game.battle.enemy_id]
	game.battle.intent = [Combat._intent(game, enemy, Combat._move(enemy, move_id), false)]

func _give(game: Session, orbs: Array) -> void:
	game.battle.orbs = orbs.duplicate()

func _breaking() -> void:
	var game := _duel("wolf", "pounce")
	_give(game, ["metal", "wood"])
	var text: String = game.use_skill("qi_break")
	check(game.battle.intent[0].kind == "broken" and text.contains("伏身扑杀"), "破气指 breaks a blow being wound up and says so")
	check(int(game.battle.poise) == 4, "a break opens three and its blow one (%s)" % game.battle.get("poise"))
	var hp := int(game.player.hp)
	game.end_turn()
	check(int(game.player.hp) == hp and not game.battle.has("charged"), "the broken move does nothing, and no blow follows it")
	game = _duel("shan_xiao", "climb")
	game.end_turn()
	check(int(game.battle.foe_shield) > 0, "a guard left alone raises a shield")
	_move(game, "claw")
	_give(game, ["metal", "wood"])
	var before := int(game.battle.hp)
	game.use_skill("qi_break")
	check(int(game.battle.foe_shield) == 0 and int(game.battle.hp) < before, "破气指 shatters the shield before its blow lands")
	game = _duel("wolf", "bite")
	_give(game, ["metal", "wood"])
	game.use_skill("qi_break")
	check(int(game.battle.poise) == 1 and game.battle.intent[0].kind == "attack", "against a plain blow there is nothing to break")
	game = _duel("wolf", "pounce")
	game.end_turn()
	_give(game, ["metal", "wood"])
	game.use_skill("qi_break")
	check(bool(game.battle.intent[0].get("landing", false)), "a blow already coming down cannot be broken any more")

func _blocking() -> void:
	var game := _duel("wolf", "bite")
	game.battle.shield = 500
	game.end_turn()
	check(int(game.battle.get("poise", 0)) == 2, "a single blow stopped whole opens two")
	game = _duel("wolf", "bite")
	game.battle.shield = 1
	game.end_turn()
	check(int(game.battle.get("poise", 0)) == 0, "one stopped in part opens nothing")
	game = _duel("wolf", "bite")
	game.end_turn()
	check(int(game.battle.get("poise", 0)) == 0, "nor does one taken")

func _flurry() -> void:
	var game := _duel("wolf_pack", "swarm")
	game.battle.shield = 500
	var hp := int(game.player.hp)
	game.end_turn()
	var blows: Array = game.combat_events.filter(func(event: Dictionary) -> bool: return event.type == "attack" and event.get("actor", "") == "enemy" and event.has("absorbed"))
	check(blows.size() == 3 and blows.all(func(event: Dictionary) -> bool: return int(event.amount) >= int(event.absorbed)) and int(game.player.hp) < hp, "a shield stops at most half of each blow of a flurry")
	check(int(game.battle.get("poise", 0)) == 0, "and stopping a flurry opens nothing")

func _repeating() -> void:
	var game := _duel("wolf", "bite")
	_give(game, ["metal", "metal", "metal", "metal"])
	game.use_skill("qi_shield")
	var first := int(game.battle.shield)
	game.use_skill("qi_shield")
	check(first > 0 and absi(int(game.battle.shield) - first - int(round(first * 0.5))) <= 1, "the same shield again is worth half (%d, %d)" % [first, int(game.battle.shield)])
	check(Tempo.casts(game, "qi_shield") == 2 and Tempo.casts(game, "qi_strike") == 0, "casts are counted by art")
	_give(game, ["wood", "wood", "wood", "wood"])
	game.use_skill("qi_strike")
	check(int(game.battle.poise) == 1, "an attack opens one")
	game.use_skill("qi_strike")
	check(int(game.battle.poise) == 1, "the same one again opens nothing")
	game.end_turn()
	check(Tempo.casts(game, "qi_strike") == 0 and Tempo.share(game, "qi_strike") == 1.0, "a new turn starts the count over")

func _staggering() -> void:
	var game := _duel("wolf", "pounce")
	game.battle.hp = 115
	game.battle.poise = 5
	_give(game, ["metal", "metal"])
	game.use_skill("qi_strike")
	check(int(game.battle.poise) == 6 and not Tempo.staggered(game), "full 破绽 waits for the opponent's move to end")
	game.end_turn()
	check(Tempo.staggered(game) and game.battle.intent[0].kind == "staggered" and not game.battle.has("charged"), "then it is 失衡, and what it had wound up is lost")
	var even := _duel("wolf", "bite")
	for duel: Session in [game, even]:
		duel.battle.hp = 110
		_give(duel, ["metal", "metal"])
		duel.battle.last = ""
		duel.combat_rng.seed = 5
		duel.use_skill("qi_strike")
	var hard := 110 - int(game.battle.hp)
	var mild := 110 - int(even.battle.hp)
	check(absi(hard - int(round(mild * 1.6))) <= 1, "it takes six tenths more (%d against %d)" % [hard, mild])
	check(int(game.battle.poise) == 6, "nothing more opens while it is down")
	var hp := int(game.player.hp)
	game.end_turn()
	check(int(game.player.hp) == hp and not Tempo.staggered(game) and int(game.battle.poise) == 0, "it strikes nothing that turn, then stands firm again")
	check(game.battle.intent[0].has("move"), "and plans its next move")
	check(Tempo.most(game) == 6 and Tempo.most(_duel("shi_kui")) == 7, "a stone puppet takes more to unbalance")

func _foretelling() -> void:
	var game := _duel("wolf", "bite")
	for round_index: int in 4:
		var told: Array = game.battle.coming.duplicate()
		check(told.size() == 5 and Tempo.forecast(game).orbs == told, "five orbs are foretold")
		_give(game, [])
		game.battle.hp = 100
		_move(game, "bite")
		game.end_turn()
		check(game.battle.orbs == told, "and those five come")
	game.battle.player_status["slow"] = [1, 2]
	var foretold: Array = Tempo.forecast(game).orbs
	_give(game, [])
	_move(game, "bite")
	game.end_turn()
	check(foretold.size() == 4 and game.battle.orbs == foretold, "冰封 takes one away, and the forecast knew it")
	_give(game, ["metal", "metal"])
	game.use_skill("qi_gather")
	check(int(Tempo.forecast(game).more) == 2, "聚气 is told as two more")

func _saving() -> void:
	var game := _duel("wolf", "bite")
	_give(game, ["metal", "metal"])
	game.use_skill("qi_strike")
	game.refresh_realm_stats()
	var saved: Dictionary = JSON.parse_string(JSON.stringify(game.snapshot()))
	var copy := Session.new()
	check(copy.restore(saved.duplicate(true)) and copy.battle == game.battle, "破绽, casts and the foretold qi survive a save")
	for key: String in ["poise", "coming", "turn_casts", "last_move"]:
		saved.battle.erase(key)
	saved.player.learned.erase("qi_break")
	saved.player.arts.erase("qi_break")
	check(copy.restore(saved.duplicate(true)) and "qi_break" in copy.player.learned and "qi_break" in copy.player.arts, "an older save goes on, and learns 破气指")
	copy.end_turn()
	check(copy.battle.orbs.size() >= 5 and copy.battle.coming.size() == 5, "its next turn deals and foretells as usual")
	for bad: Array in [["poise", -1], ["poise", "3"], ["staggered", 1], ["coming", ["void"]], ["coming", 3], ["turn_casts", {"nothing": 1}], ["turn_casts", {"qi_strike": 0}], ["last_move", "none"]]:
		var broken := saved.duplicate(true)
		broken.battle[bad[0]] = bad[1]
		check(not Session.new().restore(broken), "a broken battle.%s is refused" % bad[0])

## Generated cultivators plan arts: a shield or a 印 of theirs can be broken too.
func _people() -> void:
	var game := _duel("cultivator")
	game.battle.foe = {"name": "试", "hp": 90, "damage_min": 1, "damage_max": 2, "realm": 0, "arts": ["qi_shield"], "methods": [], "bonus": 0, "power": 1.0, "element": "metal"}
	game.battle.intent = [{"art": "qi_shield", "kind": "guard", "name": "灵力护罩", "amount": 20}]
	game.battle.foe_orbs = ["metal", "metal"]
	_give(game, ["metal", "wood"])
	game.use_skill("qi_break")
	check(game.battle.intent[0].kind == "broken", "a cultivator's planned shield is broken as well")
	var storm := _duel("wolf")
	storm.battle.context = "tribulation"
	Tempo.add(storm, 3, "attack")
	check(Tempo.most(storm) == 0 and int(storm.battle.get("poise", 0)) == 0, "天劫 shows no 破绽")

## The acceptance measure of the rework, on a few foes of each sub-stage; tools/duel_styles.gd has the rest.
func _measure() -> void:
	for spec: Array in [["wolf", 0], ["rogue", 1], ["guzhong_jie", 2], ["luodan_san", 3]]:
		var one := _wins(str(spec[0]), int(spec[1]), true)
		var well := _wins(str(spec[0]), int(spec[1]), false)
		check(one <= 8, "%s: one key alone wins at most two in five (%d of 20)" % [spec[0], one])
		check(well >= 18, "%s: answering it wins nine in ten (%d of 20)" % [spec[0], well])

func _wins(enemy_id: String, stage: int, one_key: bool) -> int:
	var wins := 0
	for index: int in 20:
		var game := Session.new() if index < ROOTS.size() else _games[index % ROOTS.size()] as Session
		if index < ROOTS.size():
			game.encounters_enabled = false
			game.new_game("试", 1000 + index, ROOTS[index], "plain")
			game.player.stage = stage
			if stage > 0:
				game.player.layers = {}
			game.player["deity"] = {"spells": {"sense": 99}}
			game.refresh_realm_stats()
			_games[index] = game
		game.player.hp = game.player.max_hp
		game.combat_rng.seed = 9000 + index * 13
		Combat.begin_battle(game, enemy_id, "phantom")
		for turn: int in 40:
			if game.battle.is_empty():
				break
			if one_key:
				for step: int in 5:
					if not game.battle.is_empty() and Combat.affordable(game.battle.orbs, game.held_technique("qi_strike").cost):
						game.use_skill("qi_strike")
				if not game.battle.is_empty():
					game.end_turn()
			else:
				game.plain_turn()
		wins += 1 if game.battle.is_empty() and int(game.player.hp) > 1 else 0
		game.battle.clear()
	return wins

var _games := {}
