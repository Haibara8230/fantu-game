extends SceneTree
## 情分 (rapport.gd): gifts of anything carried build 情分 by worth (half again for what someone likes)
## and favor by worth over what a point costs at their realm; 求传功法 spends 情分 by tier, as far as
## the favor goes; 探查 by 神识 sees through someone not yet acquainted, a failure costing favor; a
## generated acquaintance trades what they carry this period, buying yours as far as their purse goes.
## All of it survives a save.
const Session = preload("res://scripts/core/session.gd")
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
	_gifts()
	_teaching()
	_inspect()
	_trade()
	_saved()
	print("RAPPORT: %d checks, %d failures" % [checks, failures])
	quit(0 if failures == 0 else 1)

func _game(seed_value: int = 41) -> Session:
	var game := Session.new()
	game.encounters_enabled = false
	game.new_game("情分", seed_value, ["metal", "wood", "fire"])
	return game

## A generated person at the sect, met.
func _someone(game: Session) -> String:
	for person_id: String in game.present_npcs():
		if game.is_generated(person_id) and game.person(person_id).attitude != "hostile":
			game.mark_met(person_id)
			return person_id
	return ""

func _data() -> void:
	var game := _game()
	check(game.content.error_message.is_empty(), "the rules of 情分 pass their checks: " + game.content.error_message)
	var broken := Session.new()
	broken.content.bonds_data.rapport.unit = [5, 20]
	check(not broken.Rapport.valid_data(broken.content), "a favor price for every realm")
	broken.content.bonds_data.rapport.unit = [5, 20, 80, 300, 1000]
	broken.content.bonds_data.rapport.likes["豪爽"] = ["wine"]
	check(not broken.Rapport.valid_data(broken.content), "a liked kind of item must be one")

func _gifts() -> void:
	var game := _game()
	var friend := _someone(game)
	check(not friend.is_empty(), "someone to give to")
	var realm: int = game.Rapport.realm_of(game, friend)
	var unit := int(game.content.bonds_data.rapport.unit[realm])
	game.set_item_count("huichun_grass", 1)
	game.set_item_count("ore_xuantie", 1)
	check(game.Rapport.giftable(game).has("huichun_grass") and game.Rapport.giftable(game).has("ore_xuantie"), "anything carried may be given, not only herbs")
	game.set_item_count("azhi_token", 1)
	check(not game.Rapport.giftable(game).has("azhi_token"), "but not a keepsake")
	var cheap: int = game.Rapport.gift_favor(game, friend, "huichun_grass")
	check(cheap == int(game.person(friend).gift_favor), "a cheap gift still brings the person's own gift favor")
	var worth: int = game.Rapport.worth(game, "ore_xuantie")
	var liked: bool = game.Rapport.liked(game, friend, "ore_xuantie")
	var bond: int = game.Rapport.gift_bond(game, friend, "ore_xuantie")
	check(bond == (int(round(worth * 1.5)) if liked else worth), "情分 is the gift's worth, half again for what they like")
	var expected := mini(20, maxi(int(game.person(friend).gift_favor), int(round(float(bond) / float(unit)))))
	check(game.Rapport.gift_favor(game, friend, "ore_xuantie") == expected, "favor is the worth over the price of a point at their realm")
	var favor: int = game.favor(friend)
	var said: String = game.give_gift(friend, "ore_xuantie")
	check(game.item_count("ore_xuantie") == 0 and game.Rapport.bond(game, friend) == bond and game.favor(friend) == favor + expected, "the gift is given: " + said)
	check(said.contains("情分"), "and the chronicle says what it brought")
	check(game.give_gift(friend, "huichun_grass").contains("后再来"), "one gift a month")
	game.advance_days(30)
	check(game.give_gift(friend, "huichun_grass").contains("好感"), "and the next month another")
	# A gift's worth goes further with the lowly than with the great.
	var pricey := _game()
	var someone := _someone(pricey)
	pricey.set_item_count("lingzhi", 1)
	pricey.person(someone)
	var low: int = pricey.Rapport.gift_favor(pricey, someone, "lingzhi")
	check(int(pricey.content.bonds_data.rapport.unit[0]) < int(pricey.content.bonds_data.rapport.unit[4]) and low >= 1, "a point of favor costs more the higher the realm")
	pricey.set_item_count("taisu_dan", 1)
	check(pricey.Rapport.gift_favor(pricey, someone, "taisu_dan") <= int(pricey.content.bonds_data.rapport.most_favor), "and no gift brings more than the most")
	# The quick gift from the options takes a spare herb as before.
	var quick := _game()
	var acquaintance := _someone(quick)
	quick.set_item_count("huichun_grass", 1)
	quick.interact(acquaintance, "gift")
	check(quick.item_count("huichun_grass") == 0 and quick.Rapport.bond(quick, acquaintance) > 0, "the quick gift gives an herb and builds 情分 too")

func _teaching() -> void:
	var game := _game()
	var friend := _someone(game)
	check(game.Rapport.teach_tier(game, friend) == 0, "a stranger teaches nothing")
	Session.Events.apply(game, [{"relation": [friend, 80]}])
	check(game.Rapport.teach_tier(game, friend) == 2, "a friend (友好) up to 黄阶")
	Session.Events.apply(game, [{"relation": [friend, 60]}])
	check(game.Rapport.teach_tier(game, friend) == 3, "信赖 up to 玄阶")
	Session.Events.apply(game, [{"relation": [friend, 60]}])
	check(game.Rapport.teach_tier(game, friend) == 5, "亲密 anything")
	check(game.Rapport.teach_cost(game, 2) < game.Rapport.teach_cost(game, 3), "a higher art costs more 情分")
	Session.Events.person(game, friend)["bond"] = 5
	game.Rapport.spend(game, friend, 9)
	check(game.Rapport.bond(game, friend) == 0, "情分 spent never goes below nothing")

func _inspect() -> void:
	var game := _game()
	var friend := _someone(game)
	var ids := func() -> Array: return game.npc_options(friend).map(func(option: Dictionary) -> String: return option.id)
	check(not game.Rapport.seen(game, friend) and "inspect" in ids.call(), "a new acquaintance's arts are hidden, and may be 探查'd")
	check(game.Rapport.inspect_chance(game, friend) >= 0.1 and game.Rapport.inspect_chance(game, friend) <= 0.95, "the odds stay within bounds")
	game.fortune = {"inspect": 0.99}
	var favor: int = game.favor(friend)
	game.interact(friend, "inspect")
	check(not game.Rapport.seen(game, friend) and game.favor(friend) == favor - 8, "a failed 探查 is noticed and costs favor")
	check(not game.npc_options(friend).filter(func(option: Dictionary) -> bool: return option.id == "inspect")[0].available, "and cannot be tried again at once")
	game.advance_days(30)
	game.fortune = {"inspect": 0.0}
	game.interact(friend, "inspect")
	check(game.Rapport.seen(game, friend) and game.talents_visible(friend) and not "inspect" in ids.call(), "one that works sees through them, talents and all")
	var other := _game(43)
	var someone := _someone(other)
	Session.Events.apply(other, [{"relation": [someone, 40]}])
	check(other.Rapport.seen(other, someone), "an acquaintance (相熟) is seen without trying")

func _trade() -> void:
	var game := _game()
	var friend := _someone(game)
	check(not game.Rapport.trade_block(game, friend).is_empty() and not game.npc_options(friend).any(func(option: Dictionary) -> bool: return option.id == "trade"), "a stranger does not trade")
	Session.Events.apply(game, [{"relation": [friend, 40]}])
	check(game.Rapport.trade_block(game, friend).is_empty() and game.npc_options(friend).any(func(option: Dictionary) -> bool: return option.id == "trade"), "an acquaintance (相熟) does")
	var goods: Array = game.Rapport.goods(game, friend)
	var rule: Dictionary = game.content.bonds_data.rapport.trade
	check(goods.size() >= int(rule.count[0]) and goods.size() <= int(rule.count[1]), "they carry a few goods")
	var twin := _game()
	var same := _someone(twin)
	Session.Events.apply(twin, [{"relation": [same, 40]}])
	check(twin.Rapport.goods(twin, same) == goods, "the same world, the same goods")
	var good: Dictionary = goods[0]
	check(int(good.price) > int(game.content.item(str(good.item)).price), "dearer than its worth")
	game.player.stones = 100000
	var before: int = game.item_count(str(good.item))
	game.deal_buy(friend, str(good.key))
	check(game.item_count(str(good.item)) == before + 1 and game.Rapport.goods(game, friend).size() == goods.size() - 1, "a good bought is gone from their stock")
	check(not game.deal_buy(friend, str(good.key)).is_empty() and game.item_count(str(good.item)) == before + 1, "and cannot be bought twice")
	game.set_item_count("lingzhi", 3)
	var offer: int = game.Rapport.offer(game, friend, "lingzhi")
	check(offer > 0 and offer < int(game.content.item("lingzhi").price), "they buy for less than the worth")
	var stones := int(game.player.stones)
	var purse: int = game.Rapport.purse_left(game, friend)
	game.deal_sell(friend, "lingzhi", 1)
	check(int(game.player.stones) == stones + offer and game.Rapport.purse_left(game, friend) == purse - offer, "a sale is paid out of their purse")
	game.set_item_count("taisu_dan", 50)
	check(game.deal_sell(friend, "taisu_dan", 50).contains("手头只剩"), "no more than the purse holds")
	game.advance_days(int(rule.period_days))
	check(game.Rapport.purse_left(game, friend) > purse - offer and game.Rapport.goods(game, friend) != goods, "the next period brings new goods and a full purse")
	game.set_item_count("azhi_token", 1)
	check(game.Rapport.offer(game, friend, "azhi_token") == 0, "a keepsake is not for sale")

func _saved() -> void:
	var game := _game()
	var friend := _someone(game)
	Session.Events.apply(game, [{"relation": [friend, 40]}])
	game.set_item_count("ore_xuantie", 1)
	game.give_gift(friend, "ore_xuantie")
	game.fortune = {"inspect": 0.0}
	Session.Events.person(game, friend)["inspected"] = true
	game.player.stones = 100000
	game.deal_buy(friend, str(game.Rapport.goods(game, friend)[0].key))
	var copy := Session.new()
	check(copy.restore(JSON.parse_string(JSON.stringify(game.snapshot()))), "a journey with 情分 and dealings survives a save")
	check(copy.Rapport.bond(copy, friend) == game.Rapport.bond(game, friend) and copy.Rapport.seen(copy, friend) and copy.Rapport.goods(copy, friend) == game.Rapport.goods(game, friend), "and keeps them")
	var bad: Dictionary = JSON.parse_string(JSON.stringify(game.snapshot()))
	bad.world.people[friend].bond = -3
	check(not Session.new().restore(bad), "negative 情分 is refused")
	bad = JSON.parse_string(JSON.stringify(game.snapshot()))
	bad.world.people[friend].deal = {"period": 99999, "bought": [], "spent": 0}
	check(not Session.new().restore(bad), "dealings from a period yet to come are refused")
	var old: Dictionary = JSON.parse_string(JSON.stringify(game.snapshot()))
	old.world.people[friend].erase("bond")
	old.world.people[friend].erase("deal")
	old.world.people[friend].erase("inspected")
	var older := Session.new()
	check(older.restore(old) and older.Rapport.bond(older, friend) == 0, "a save from before 情分 restores with none")
