extends SceneTree
## 领域 (domain.gd): from 化神, the merged 道's domain unfolds once a duel for three qi and holds to its
## end; its strength follows the 道's stage. 五行 domains bring their qi and strengthen their arts, 剑
## the sword arts, 神 presses the opponent's qi and blows, 体 mends each turn, 气 heals, shields and widens the
## hand. Only the nine 道 with a domain may be merged with. An unfolded domain survives a save.
const Session = preload("res://scripts/core/session.gd")
const Combat = preload("res://scripts/core/combat.gd")
const Arsenal = preload("res://scripts/core/arsenal.gd")
var checks := 0
var failures := 0

func check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		printerr("FAIL: " + message)

func _initialize() -> void:
	create_timer(120.0).timeout.connect(func() -> void: printerr("TIMEOUT: test did not finish (likely a script error)"); quit(1))
	_data()
	_merging()
	_before()
	_element()
	_strength()
	_damage()
	_others()
	_saved()
	_plain()
	print("DOMAIN: %d checks, %d failures" % [checks, failures])
	quit(0 if failures == 0 else 1)

## A 化神 who merged with `path` (its insight `xp`), in a duel with a wolf; the hand set to `orbs`.
func _deity(path: String = "fire", xp: int = 8000, orbs: Array = ["metal", "wood", "fire", "water", "earth"], seed_value: int = 7) -> Session:
	var game := Session.new()
	game.encounters_enabled = false
	game.new_game("领域", seed_value, ["metal", "wood", "fire"])
	game.player.realm = 4
	game.player.stage = 0
	game.player["deity"] = {"dao": path, "temper": 0, "soul": 0}
	game.Dao.ensure(game).xp[path] = xp
	game.refresh_realm_stats()
	game.player.hp = game.player.max_hp
	game.Combat.begin_battle(game, "wolf", "event")
	if not game.battle.is_empty():
		game.battle.orbs = orbs.duplicate()
	return game

func _data() -> void:
	var game := Session.new()
	check(game.content.error_message.is_empty(), "the domain rules pass their checks: " + game.content.error_message)
	check(game.content.forming_data.deity.domain.paths.size() == 9, "nine 道 have a domain")
	var broken := Session.new()
	broken.content.forming_data.deity.domain.paths.fire["damage"] = -1
	check(not broken.Domain.valid_data(broken.content), "a domain that weakens is refused")
	broken.content.forming_data.deity.domain.paths.fire.erase("damage")
	broken.content.forming_data.deity.domain.paths.fire["fly"] = 1
	check(not broken.Domain.valid_data(broken.content), "an effect nobody knows is refused")
	broken.content.forming_data.deity.domain.paths.fire.erase("fly")
	broken.content.forming_data.deity.domain.strength = [0, 1]
	check(not broken.Domain.valid_data(broken.content), "a strength for every stage of the 道")

func _merging() -> void:
	var game := Session.new()
	game.encounters_enabled = false
	game.new_game("合道", 3, ["metal", "wood", "fire"])
	game.player.realm = 3
	game.player.stage = 3
	game.Dao.ensure(game).xp["alchemy"] = 150000
	check(game.Deifying.paths(game).is_empty(), "丹道 has no domain, so cannot be merged with even at 大道已成")
	check(game.Deifying.path_block(game, "alchemy").contains("有领域"), "the panel says which 道 have a domain")
	game.Dao.ensure(game).xp["sword"] = 149999
	check(game.Deifying.paths(game).is_empty(), "剑道 short of 大道已成 cannot be merged with (batch 6)")
	game.Dao.ensure(game).xp["sword"] = 150000
	check(game.Deifying.paths(game) == ["sword"], "剑道 at 大道已成 can be")
	check(game.Deifying.path_block(game, "alchemy").contains("没有领域"), "and 丹道 is turned away by name")
	check(game.Deifying.path_block(game, "sword").is_empty(), "剑道 is open")
	check(not game.Deifying.valid_deity(game.content, {"dao": "alchemy", "temper": 0, "soul": 0}), "a saved 化神 merged with 丹道 is refused")

func _before() -> void:
	var game := _deity()
	game.player.realm = 3
	check(game.Domain.path_of(game).is_empty() and not game.Combat.domain_block(game).is_empty(), "before 化神 there is no domain")
	game.player.realm = 4
	game.player.deity = {}
	check(game.Domain.path_of(game).is_empty(), "nor without the 化神 record")

func _element() -> void:
	var game := _deity("fire", 8000)
	check(game.Domain.path_of(game) == "fire" and game.Domain.name_of(game) == "火之领域", "the merged 道's domain")
	check(is_equal_approx(game.Domain.strength(game), 0.6), "at 略有小成 it answers at six tenths")
	check(game.Combat.domain_block(game).is_empty(), "it can be unfolded")
	var turn_was := int(game.battle.turn)
	var text: String = game.Combat.open_domain(game)
	check(text.contains("火之领域"), "the record names it: " + text)
	check(game.Domain.active(game) and str(game.battle.domain) == "fire", "it holds")
	check(int(game.battle.turn) == turn_was, "it takes no turn")
	check(game.battle.orbs.size() == 4 and game.battle.orbs.count("fire") >= 2, "three qi go, two fire qi come: %s" % str(game.battle.orbs))
	check(game.combat_events.any(func(event: Dictionary) -> bool: return event.type == "spirit" and event.name == "火之领域"), "the stage shows it unfold")
	check(not game.Combat.domain_block(game).is_empty() and game.Combat.open_domain(game).contains("已经展开"), "once a duel")
	check(game.Combat._dao_draw(game).count("fire") == 1, "each turn a fire qi more")
	var poor := _deity("fire", 8000, ["fire", "fire"])
	check(poor.Combat.domain_block(poor).contains("灵气不足"), "two qi are not enough")

func _strength() -> void:
	var game := _deity("fire", 150000)
	check(is_equal_approx(game.Domain.strength(game), 1.0), "大道已成 answers in full")
	check(int(game.Domain.amount(game, "orbs")) == 4 and int(game.Domain.amount(game, "turn_orbs")) == 2 and is_equal_approx(game.Domain.amount(game, "damage"), 0.2), "four qi at once, two each turn, a fifth more harm")
	check(game.Domain.describe(game).contains("火属性神通伤害 +20%"), "its words follow: " + game.Domain.describe(game))
	var shallow := _deity("fire", 8000)
	check(shallow.Domain.describe(shallow).contains("+12%"), "shallower, weaker: " + shallow.Domain.describe(shallow))

func _damage() -> void:
	var fire_art := Arsenal.technique_id("bolt", "fire", 2, [], 0)
	var metal_art := Arsenal.technique_id("bolt", "metal", 2, [], 0)
	var dealt := []
	for unfold: bool in [false, true]:
		var game := _deity("fire", 150000, ["fire", "fire", "fire", "fire", "fire"])
		game.player.arts = [fire_art, metal_art]
		if unfold:
			game.Combat.open_domain(game)
		game.battle.orbs = ["fire", "fire", "fire", "fire", "fire", "fire"]
		game.battle.hp = 100000
		game.use_skill(fire_art)
		var hits: Array = game.combat_events.filter(func(event: Dictionary) -> bool: return event.type == "attack" and event.get("actor", "") == "player")
		dealt.append(int(hits[0].amount) if not hits.is_empty() else 0)
	check(dealt[0] > 0 and dealt[1] > dealt[0] and dealt[1] <= int(ceil(dealt[0] * 1.2)) + 1, "inside the 火之领域 a fire art strikes a fifth harder: %s" % str(dealt))
	var game := _deity("fire", 150000)
	game.Combat.open_domain(game)
	check(is_equal_approx(game.Domain.damage_share(game, game.content.technique(fire_art)), 0.2) and game.Domain.damage_share(game, game.content.technique(metal_art)) == 0.0, "only its own element")

func _others() -> void:
	var sword_art: Dictionary = Session.new().content.technique(Arsenal.technique_id("bolt", "metal", 2, [], 0))
	var sword := _deity("sword", 8000)
	sword.Combat.open_domain(sword)
	check(is_equal_approx(sword.Domain.damage_share(sword, sword_art), 0.3), "剑之领域: sword arts three tenths harder at 略有小成")
	var qi := _deity("qi", 8000)
	qi.player.hp = 10
	var cap_was: int = qi.Combat.hand_cap(qi)
	var draw_was: int = qi.Combat.draw_count(qi)
	qi.Combat.open_domain(qi)
	check(int(qi.player.hp) == 10 + int(round(qi.player.max_hp * 0.6)), "气之领域 heals six tenths")
	check(int(qi.battle.shield) == int(round(qi.player.max_hp * 0.09)), "and shields")
	check(qi.Combat.hand_cap(qi) == cap_was + 2 and qi.Combat.draw_count(qi) == draw_was + 2, "the hand holds two more, two more come each turn")
	var body := _deity("body", 150000)
	body.Combat.open_domain(body)
	body.player.hp = int(body.player.max_hp / 2)
	body.Combat.end_turn(body)
	check(body.battle.is_empty() or body.combat_events.any(func(event: Dictionary) -> bool: return event.type == "heal" and event.get("style", "") == "domain"), "体之领域 mends each turn")
	var spirit := _deity("spirit", 8000)
	spirit.Combat.open_domain(spirit)
	check(spirit.Domain.held_count(spirit, "foe_short") == 1 and spirit.Domain.describe(spirit).contains("少吸 1 颗"), "神之领域 presses the opponent's qi")
	check(is_equal_approx(spirit.Domain.held(spirit, "press"), 0.15) and spirit.Domain.describe(spirit).contains("轻 15%"), "and its blows")
	var pressed := []
	for unfold: bool in [false, true]:
		var target := _deity("spirit", 150000)
		if unfold:
			target.Combat.open_domain(target)
		target.player.hp = target.player.max_hp
		target.battle.shield = 0
		target.Combat._hurt_player(target, 100, 1.0, {})
		pressed.append(int(target.player.max_hp) - int(target.player.hp))
	check(pressed[1] < pressed[0] and pressed[1] >= int(pressed[0] * 0.7), "a blow lands lighter inside it: %s" % str(pressed))
	var closed := _deity("spirit", 8000)
	check(closed.Domain.held_count(closed, "foe_short") == 0 and closed.Combat.hand_cap(closed) == int(closed.content.rules.duel.hand_least) + int(closed.orb_bonus("orb_cap")) + int(closed.Dao.value(closed, "orb_cap")), "folded, it does nothing")

func _saved() -> void:
	var game := _deity("fire", 8000)
	game.Combat.open_domain(game)
	var copy := Session.new()
	check(copy.restore(JSON.parse_string(JSON.stringify(game.snapshot()))), "a duel with the domain unfolded survives a save")
	check(copy.Domain.active(copy) and str(copy.battle.domain) == "fire", "and it still holds")
	var forged: Dictionary = JSON.parse_string(JSON.stringify(game.snapshot()))
	forged.battle.domain = "metal"
	check(not Session.new().restore(forged), "a domain not of the merged 道 is refused")
	var early: Dictionary = JSON.parse_string(JSON.stringify(game.snapshot()))
	early.player.realm = 3
	early.player.erase("deity")
	check(not Session.new().restore(early), "a domain before 化神 is refused")

func _plain() -> void:
	var game := _deity("fire", 8000)
	game.Combat.plain_turn(game)
	check(game.battle.is_empty() or game.Domain.active(game), "the plain policy unfolds the domain first")
	var quick := _deity("qi", 30000)
	quick.player.arts = [Arsenal.technique_id("bolt", "fire", 2, [], 0)]
	quick.Combat.quick(quick)
	check(quick.battle.is_empty() and int(quick.player.hp) > 0, "a 化神 with a domain fells a wolf")
