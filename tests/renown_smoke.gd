extends SceneTree
## 名声 and the 凶人榜 (renown.gd): deeds raise or lower one 名声 for 天南, which drifts back toward
## nothing; its tiers make shops dearer for the ill-famed and commissions richer for the well-known.
## Below a mark a price is put on the player's head and hunters come on the road until the risk is worth
## more than the bounty. 威胁 makes a weaker person hand something over; 劫杀 is a 死斗 that takes all
## they carry. It survives a save.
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
	_value()
	_tiers()
	_bounty()
	_threaten()
	_rob()
	_saved()
	print("RENOWN: %d checks, %d failures" % [checks, failures])
	quit(0 if failures == 0 else 1)

func _game(seed_value: int = 41) -> Session:
	var game := Session.new()
	game.encounters_enabled = false
	game.new_game("名声", seed_value, ["metal", "wood", "fire"])
	return game

func _someone(game: Session) -> String:
	for person_id: String in game.present_npcs():
		if game.is_generated(person_id) and game.person(person_id).attitude != "hostile":
			game.mark_met(person_id)
			return person_id
	return ""

func _data() -> void:
	var game := _game()
	check(game.content.error_message.is_empty(), "the rules of 名声 pass their checks: " + game.content.error_message)
	check(game.content.events.has("bounty_hunter"), "a hunter's encounter on the road")
	var broken := Session.new()
	broken.content.renown_data.bounty.hunters = ["nobody"]
	check(not broken.Renown.valid_data(broken.content), "a hunter must be an enemy")

func _value() -> void:
	var game := _game()
	check(game.Renown.value(game) == 0 and str(game.Renown.tier(game).name) == "籍籍无名", "a new life is nobody in particular")
	game.Renown.deed(game, "rob")
	check(game.Renown.value(game) == -60, "a robbery tells against one")
	game.advance_days(90)
	check(game.Renown.value(game) == -57, "and is half forgotten in time, a point a month")
	game.Renown.change(game, -10000)
	check(game.Renown.value(game) == -500, "名声 has its bounds")
	var good := _game()
	good.Renown.deed(good, "commission")
	good.Renown.deed(good, "help")
	good.Renown.deed(good, "caught")
	check(good.Renown.value(good) == 15, "good deeds add up")
	Session.Events.apply(good, [{"renown": 5}])
	check(good.Renown.value(good) == 20, "an event's choice may tell of it")

func _tiers() -> void:
	var game := _game()
	game.player.location = "market"
	var price: int = int(game.shop_goods()[0].price)
	game.Renown.change(game, -200)
	# In the five cities the guards turn them away first (batch 7, standing.gd); paid off, the shop serves.
	check(game.shop_goods().is_empty(), "the ill-famed are turned away from 云溪's shops")
	game.player.stones = 5000
	game.bribe_guards()
	check(str(game.Renown.tier(game).name) == "恶名昭彰" and int(game.shop_goods()[0].price) > price, "the ill-famed pay more in shops")
	var known := _game()
	known.Renown.change(known, 200)
	check(known.Renown.reward_percent(known) == 20 and known.Renown.price_percent(known) == 0, "the well-known are paid more for commissions")

func _bounty() -> void:
	var game := _game()
	check(game.Renown.bounty(game) == 0 and not game.Renown.hunters_come(game), "no price on an ordinary head")
	game.Renown.change(game, -150)
	check(game.Renown.bounty(game) == 1000 and game.Renown.hunters_come(game), "below the mark, the 凶人榜 names a price")
	var route: Dictionary = game.content.routes[0]
	game.world_rng.seed = 1
	var came := false
	for attempt: int in 40:
		if game.Renown.ambush(game, route):
			came = true
			break
	check(came and str(game.pending_event.id) == "bounty_hunter", "and a hunter comes on the road")
	check(not game.Renown.ambush(game, route), "but not again within the month")
	game.pending_event = {}
	game.Renown.hunter_fight(game)
	check(bool(game.battle.get("deadly", false)) and bool(game.battle.get("hunter", false)), "a hunter's fight is a 死斗")
	var stones := int(game.player.stones)
	var reward := int(game.content.enemies[str(game.battle.enemy_id)].reward_stones)
	var said: String = game.Combat._win(game)
	game.pending_event = {}
	check(game.Renown.hunted(game) == 1 and int(game.player.stones) == stones + reward + 100 and game.Renown.hunters_come(game) and said.contains("赏格"), "one beaten leaves their purse; the bounty still draws others")
	game.Renown.hunter_beaten(game)
	check(not game.Renown.hunters_come(game), "two beaten, the risk is worth more than the price")
	game.Renown.change(game, -200)
	check(game.Renown.hunters_come(game), "a worse name raises the price again")
	var payer := _game()
	payer.Renown.change(payer, -200)
	payer.player.stones = 10000
	var pay: int = payer.Renown.pay(payer)
	payer.Renown.hunter_pay(payer)
	check(int(payer.player.stones) == 10000 - pay and payer.Renown.bounty(payer) > 0, "buying off a hunter leaves the bounty standing")

func _threaten() -> void:
	var game := _game()
	var friend := _someone(game)
	var ids := func() -> Array: return game.npc_options(friend).map(func(option: Dictionary) -> String: return option.id)
	check("threaten" in ids.call() and "rob" in ids.call(), "a stranger met may be threatened or robbed")
	game.player.realm = 2
	check(game.Renown.threaten_chance(game, friend) > 0.5, "the stronger, the surer")
	game.player.realm = 0
	var favor: int = game.favor(friend)
	game.fortune = {"threaten": 0.0}
	var before: int = game.player.items.values().reduce(func(total: int, count: int) -> int: return total + count, 0)
	game.interact(friend, "threaten")
	var after: int = game.player.items.values().reduce(func(total: int, count: int) -> int: return total + count, 0)
	check(after == before + 1 and game.favor(friend) == favor - 40 and game.Renown.value(game) == -15, "a threat that works: something handed over, favor and 名声 lost")
	check(not game.npc_options(friend).filter(func(option: Dictionary) -> bool: return option.id == "threaten")[0].available, "and not again for a while")
	var bold := _game()
	var other := _someone(bold)
	bold.fortune = {"threaten": 0.99}
	bold.interact(other, "threaten")
	check(bold.Renown.value(bold) == -8 and bold.favor(other) == -20, "one that fails costs less, but still")
	var own := _game()
	var mate := _someone(own)
	own.world["sworn"] = [mate]
	check(not "threaten" in own.npc_options(mate).map(func(option: Dictionary) -> String: return option.id), "never one's own sworn sibling")

func _rob() -> void:
	var game := _game()
	var mark := _someone(game)
	game.interact(mark, "rob")
	check(str(game.battle.get("context", "")) == "rob" and bool(game.battle.get("deadly", false)), "a robbery is a 死斗 with them")
	var midway := Session.new()
	check(midway.restore(JSON.parse_string(JSON.stringify(game.snapshot()))) and str(midway.battle.context) == "rob", "and may be saved half-way")
	var goods: Array = game.Rapport.goods(game, mark)
	# What they really hold (people.gd): every stone of it goes to the robber.
	game.People.bring_near(game, mark)
	var purse: int = game.People.purse_of(game, mark)
	var stones := int(game.player.stones)
	var said: String = game.Combat._win(game)
	check(game.battle.is_empty() and said.contains("名声"), "the duel won ends the robbery: " + said)
	check(int(game.player.stones) == stones + purse and game.Renown.value(game) == -60, "won, their silver is taken and the name blackened")
	check(goods.all(func(good: Dictionary) -> bool: return game.item_count(str(good.item)) >= 1), "and all they carried")
	check(game.npc_location(mark).is_empty() and not mark in game.present_npcs(), "they are seen no more")

func _saved() -> void:
	var game := _game()
	game.Renown.change(game, -200)
	game.Renown.hunter_beaten(game)
	var copy := Session.new()
	check(copy.restore(JSON.parse_string(JSON.stringify(game.snapshot()))), "a journey with a name survives a save")
	check(copy.Renown.value(copy) == game.Renown.value(game) and copy.Renown.hunted(copy) == 1, "and keeps it")
	var bad: Dictionary = JSON.parse_string(JSON.stringify(game.snapshot()))
	bad.world.renown.value = 9999
	check(not Session.new().restore(bad), "a name past the bounds is refused")
	var old: Dictionary = JSON.parse_string(JSON.stringify(game.snapshot()))
	old.world.erase("renown")
	var older := Session.new()
	check(older.restore(old) and older.Renown.value(older) == 0, "a save from before 名声 restores as nobody")
