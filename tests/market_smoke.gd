extends SceneTree
## 第 5 批 (market.gd): goods have an origin that sets their price by how far they have come, with a
## place's shortage on top; selling much of them presses the price; a place pays out only so much a month;
## the board posts what people near the player truly lack, paid from their own purse; goods carried draw
## robbers; near people's own dealings move the market; buying in one city and selling in another earns
## something that soon runs out. And the batch's acceptance: a 丹修 can earn the next realm's price by
## brewing and selling; one who brews nothing can buy every key thing; the lowest pills are still sought
## at 金丹.
const Session = preload("res://scripts/core/session.gd")
const Market = preload("res://scripts/core/market.gd")
const Lives = preload("res://scripts/core/lives.gd")
const Talents = preload("res://scripts/core/talents.gd")
const MARKETS := ["market", "nanming", "beiyue", "canglan", "wanghai", "changqing_valley", "canglan_pavilion"]
var checks := 0
var failures := 0

func check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		printerr("FAIL: " + message)

func _initialize() -> void:
	create_timer(150.0).timeout.connect(func() -> void: printerr("TIMEOUT: test did not finish (likely a script error)"); quit(1))
	_origins()
	_prices()
	_glut()
	_purse()
	_notices()
	_robbers()
	_npc_dealings()
	_saves()
	_arbitrage()
	_alchemist()
	_bought_instead()
	_low_pills()
	_pills_worth_brewing()
	print("MARKET: %d checks, %d failures" % [checks, failures])
	quit(0 if failures == 0 else 1)

func _game(seed_value: int = 51) -> Session:
	var game := Session.new()
	game.encounters_enabled = false
	game.retreat_limits = false
	game.new_game("跑商", seed_value, ["metal", "wood", "fire"])
	game.player.longevity = {"test": 300}
	return game

## What one sells for at a place, without the player's talents.
func _sells(game: Session, location_id: String, item_id: String) -> int:
	game.player.location = location_id
	return game.sell_price(item_id)

func _origins() -> void:
	var game := _game()
	var missing: Array[String] = []
	for item_id: String in game.content.items:
		var item: Dictionary = game.content.items[item_id]
		if str(item.category) in ["herb", "material"] and int(item.price) > 1 and Market.origin(game.content, item_id).is_empty():
			missing.append(item_id)
	check(missing.is_empty(), "every herb and material has an origin: %s" % str(missing))
	check(Market.origin_name(game.content, "hai_lingbei") == "海外" and Market.origin(game.content, "yanshou_dan") == "tiannan" and Market.origin(game.content, "huiqi_pill").is_empty() and Market.origin(game.content, "xisui_dan").is_empty(), "海灵贝 comes from 海外, 延寿丹 from 天南, 回气丹 and the 属性丹 are made anywhere")
	check(Market.steps(game.content, "hai_lingbei", "wanghai") == 0 and Market.steps(game.content, "hai_lingbei", "canglan") == 1 and Market.steps(game.content, "hai_lingbei", "market") == 2, "海外 goods are at home in 望海, a step from the other 天南 cities, two from 云溪")
	var shelved: Array[String] = []
	for location_id: String in game.content.locations:
		for good: Dictionary in game.content.locations[location_id].get("shop", []):
			if str(game.content.item(str(good.item)).category) == "herb" and int(game.content.item(str(good.item)).tier) >= 4:
				shelved.append(str(good.item))
	check(shelved.is_empty(), "no shop shelves a fourth-grade herb: %s" % str(shelved))
	game.player.location = "wanghai"
	var rare: Array = game.Inventory.rotating_stock(game, "wanghai").filter(func(good: Dictionary) -> bool: return str(game.content.item(str(good.item)).get("category", "")) == "herb")
	check(rare.size() == 1 and Market.origin(game.content, str(rare[0].item)) == "haiwai" and int(game.content.item(str(rare[0].item)).tier) >= 3, "望海 has one rare 海外 herb a month among its stock: %s" % str(rare))

func _prices() -> void:
	var game := _game()
	var base := int(game.content.item("chaoxin_shi").price)
	var percent: int = game.talent_modifier("sell")
	check(_sells(game, "wanghai", "chaoxin_shi") == Talents.scaled(base, percent, 1), "潮心石 sells at its usual price in 望海")
	check(_sells(game, "beiyue", "chaoxin_shi") == Talents.scaled(int(round(base * 1.25)), percent, 1), "a step away it fetches 125%")
	check(_sells(game, "market", "chaoxin_shi") == Talents.scaled(int(round(base * 1.5)), percent, 1), "two steps away 150%")
	var bei := int(game.content.item("hai_lingbei").price)
	check(_sells(game, "canglan", "hai_lingbei") == Talents.scaled(int(round(bei * 1.25 * 1.8)), percent, 1), "沧澜's shortage of 海灵贝 stacks on the origin's premium (×2.25)")
	var pill := int(game.content.item("liaoshang_pill").price)
	check(_sells(game, "nanming", "liaoshang_pill") == Talents.scaled(int(round(pill * 2.5)), percent, 1), "the two together stop at ×2.5 (南明's ×3 shortage of 疗伤丹)")
	game.player.location = "nanming"
	var listed := 0
	for good: Dictionary in game.content.locations.nanming.shop:
		if str(good.item) == "bingsui_hua":
			listed = int(good.price)
	var asked := 0
	for good: Dictionary in game.shop_goods():
		if str(good.item) == "bingsui_hua":
			asked = int(good.price)
	check(listed > 0 and asked == Talents.scaled(int(round(listed * 1.25)), game.talent_modifier("buy") + game.Renown.price_percent(game), 1), "南明 asks 125%% for 海外 冰髓花 (%d of %d)" % [asked, listed])
	check(Market.origin_text(game, "bingsui_hua", true).begins_with("海外产"), "the trading table says where it comes from: %s" % Market.origin_text(game, "bingsui_hua", true))

func _glut() -> void:
	var game := _game()
	game.player.location = "market"
	game.player.stones = 0
	game.add_item("ore_xuantie", 20)
	var first: int = game.sell_price("ore_xuantie")
	game.sell("ore_xuantie", 10)
	var later: int = game.sell_price("ore_xuantie")
	check(later < first, "selling much of a material from afar presses its price (%d → %d)" % [first, later])
	game.wait(60)
	check(game.sell_price("ore_xuantie") == first, "and it comes back in time")
	game.add_item("huiqi_pill", 20)
	var pill: int = game.sell_price("huiqi_pill")
	game.sell("huiqi_pill", 15)
	check(game.sell_price("huiqi_pill") == pill, "a pill made anywhere keeps its price")

func _purse() -> void:
	var game := _game()
	game.player.location = "changqing_valley"
	var most := Market.purse(game)
	check(most == 3000 and Market.purse_left(game) == most, "长青谷 pays out 3000 a month for goods")
	game.add_item("xisui_dan", 30)
	var price: int = game.sell_price("xisui_dan")
	var told: String = game.sell("xisui_dan", 30)
	check(game.item_count("xisui_dan") == 30 and told.contains("只剩"), "more than the month's purse is refused: %s" % told)
	var stones := int(game.player.stones)
	game.sell("xisui_dan", 5)
	check(Market.purse_left(game) == most - (int(game.player.stones) - stones), "what was paid comes off the purse (%d left)" % Market.purse_left(game))
	var all_told: String = game.act("sell")
	check(Market.purse_left(game) < price and game.item_count("xisui_dan") > 0 and all_told.contains("余下的没收"), "selling everything stops where the purse runs out: %s" % all_told)
	game.wait(30)
	check(Market.purse_left(game) == most, "a new month fills it again")
	game.player.location = "market"
	check(Market.purse_left(game) == 4000, "each place has its own")

## A generated person who stands today where a notice board is, brought near and lacking a 筑基丹.
func _wanting(game: Session) -> String:
	for person_id: String in game.living_people():
		if not game.is_generated(person_id):
			continue
		var place: String = game.People.npc_location(game, person_id)
		if not place in Market.data(game).notices.places:
			continue
		game.player.location = place
		if not game.People.bring_near(game, person_id):
			continue
		var state: Dictionary = game.People.life_state(game, person_id)
		state.realm = 0
		state.xp = Lives.need_xp(game.content, 0)
		state.items = {}
		state.need = "foundation_pill"
		state.stones = 1000
		state.doing = "trade"
		state.until = Lives.month_start(int(game.world.day)) + 90
		return person_id
	return ""

func _notices() -> void:
	var game := _game()
	game.wait(1)
	var person_id := _wanting(game)
	check(not person_id.is_empty() and Market.notices_here(game), "someone lacking a 筑基丹 stands where a board is")
	var notice := Market.notice_of(game, person_id)
	var usual := Market.usual_price(game.content, "foundation_pill")
	check(usual == 280, "a 筑基丹 is reckoned at what shops ask, not what they pay (%d)" % usual)
	check(not notice.is_empty() and str(notice.item) == "foundation_pill" and int(notice.price) >= int(round(usual * 1.3)) and int(notice.price) <= int(round(usual * 1.8)), "their notice offers 1.3–1.8 times the usual price: %s" % str(notice))
	check(int(notice.until) == int(game.People.life_state(game, person_id).until), "it stands until their search ends")
	check(not Market.notice_block(game, notice).is_empty(), "without the pill it cannot be answered")
	game.player.stones = 0
	game.add_item("foundation_pill", 1)
	var favor := int(game.People.favor(game, person_id))
	var told: String = game.answer_notice(person_id)
	var state: Dictionary = game.People.life_state(game, person_id)
	check(int(game.player.stones) == int(notice.price) and int(state.stones) == 1000 - int(notice.price), "they pay from their own purse: %s" % told)
	check(int(state.items.get("foundation_pill", 0)) == 1 and not state.gift.is_empty() and int(game.People.favor(game, person_id)) == favor + 5, "the pill goes into their bag, to be used, and they think better of the player")
	check(Market.notice_of(game, person_id).is_empty(), "and the notice comes down")
	var poor := _game(52)
	poor.wait(1)
	var broke := _wanting(poor)
	poor.People.life_state(poor, broke).stones = 100
	check(Market.notice_of(poor, broke).is_empty(), "one who cannot pay the usual price posts nothing")
	var many := _game(53)
	many.wait(1)
	check(Market.notices(many).size() <= int(Market.data(many).notices.most), "a board holds at most six")

func _robbers() -> void:
	var game := _game()
	var road := {"between": ["nanming", "chifeng"], "days": 3, "danger": 1}
	check(Market.robbery_chance(game, road) == 0.0, "nothing carried, nothing drawn")
	game.add_item("chaoxin_shi", 10)
	check(Market.carried_value(game) == 3000 and is_equal_approx(Market.robbery_chance(game, road), 0.05 * 2400.0 / 600.0), "goods past the realm's threshold draw robbers, more the more (%.3f)" % Market.robbery_chance(game, road))
	check(Market.robbery_chance(game, {"between": ["a", "b"], "danger": 0}) == 0.0, "never on a safe road")
	game.add_item("chaoxin_shi", 100)
	check(is_equal_approx(Market.robbery_chance(game, road), 0.25), "at most a quarter")
	var met := false
	for day: int in 400:
		game.world.day = day
		if Market.waylay(game, road):
			met = true
			break
	check(met and str(game.pending_event.get("id", "")) == "road_robbers", "on such a road they come in time")
	var came := int(game.world.robbed)
	game.pending_event = {}
	game.world.day = came + 5
	var again := false
	for tries: int in 20:
		again = again or Market.waylay(game, road)
	check(not again, "not again within a month")
	var value := Market.carried_value(game)
	game.pending_event = {"id": "road_robbers", "day": int(game.world.day), "values": {"foe": "x", "ward": "y"}}
	game.choose_event("pay")
	check(Market.carried_value(game) <= int(value * 0.7) and Market.carried_value(game) > int(value * 0.6), "handing over takes three tenths of the goods' worth (%d of %d)" % [Market.carried_value(game), value])
	game.add_item("dundi_fu", 1)
	var before := Market.carried_value(game)
	game.pending_event = {"id": "road_robbers", "day": int(game.world.day), "values": {"foe": "x", "ward": "y"}}
	game.choose_event("ward")
	check(game.item_count("dundi_fu") == 0 and Market.carried_value(game) == before, "a 遁地符 slips away with everything")
	game.pending_event = {"id": "road_robbers", "day": int(game.world.day), "values": {"foe": "x", "ward": "y"}}
	game.choose_event("fight")
	check(not game.battle.is_empty() and bool(game.battle.get("road_robbery", false)), "fighting them is a duel marked as a robbery")

func _npc_dealings() -> void:
	var game := _game()
	game.wait(1)
	var person_id := _wanting(game)
	var life: Dictionary = game.People.life_by_id(game, person_id)
	var day := int(game.world.day)
	Market.npc_sales(game, life, [{"herbs": 40, "day": day}])
	var pressed := 0
	for herb: String in game.content.herbs_by_value():
		if game.Inventory.glut(game, herb) > 0.0:
			pressed += 1
			check(int(game.content.item(herb).tier) == 1, "the herbs they sold are a first-grade herb")
	check(pressed == 1, "herbs a near person sells press one herb's price")
	game.player.location = "wanghai"
	var stock: Array = game.Inventory.rotating_stock(game, "wanghai")
	var far := {"id": "g:test", "home": "wanghai"}
	Market.npc_sales(game, far, [{"stock": 100000, "day": day}])
	check(game.Inventory.rotating_stock(game, "wanghai").size() == stock.size() - 1, "a purchase takes one thing off their home market's stock")
	Market.npc_sales(game, far, [{"stock": 100000, "day": day - 400}])
	check(game.Inventory.rotating_stock(game, "wanghai").size() == stock.size() - 1, "a purchase from a stock gone by takes nothing now")
	# The rule itself: selling herbs is told; with stones to spare and nothing lacking, one thing is bought.
	var state := {"day": 0, "realm": 0, "xp": 0, "lessons": 0, "stones": 2000, "items": {}, "herbs": 12, "doing": "trade", "since": 0, "until": 90, "hurt_until": -1, "need": "", "memory": "", "died": -1, "cause": "", "steps": [], "gift": {}, "gear": {}}
	var sales: Array = []
	Lives.resolve(game.content, 1, life, state, true, sales)
	var spend := int(Lives.rules(game.content).near.stock.spend[0])
	check(sales.size() == 2 and int(sales[0].herbs) == 12 and int(sales[1].stock) == spend and int(state.stones) == 2000 + 12 * int(Lives.rules(game.content).near.herb_price) - spend, "a near person's market trip sells herbs and buys a thing with stones to spare: %s" % str(sales))
	var lean := state.duplicate(true)
	lean.stones = spend + Lives.reserve(game.content, lean) - 1
	lean.doing = "trade"
	lean.until = 180
	var lean_sales: Array = []
	Lives.resolve(game.content, 1, life, lean, true, lean_sales)
	check(lean_sales.is_empty(), "keeping what the next realm will ask, they buy nothing")

func _saves() -> void:
	var game := _game()
	game.player.location = "market"
	game.add_item("ore_xuantie", 3)
	game.sell("ore_xuantie", 3)
	game.world.robbed = 0
	var saved: Dictionary = JSON.parse_string(JSON.stringify(game.snapshot()))
	var copy := Session.new()
	check(copy.restore(saved) and Market.purse_left(copy) == Market.purse_left(game) and int(copy.world.robbed) == 0, "what a place paid out and the day robbers came are kept")
	var broken: Dictionary = saved.duplicate(true)
	broken.world.purses.market.spent = -5
	check(not Session.new().restore(broken), "a purse paid out below nothing is refused")
	var later: Dictionary = saved.duplicate(true)
	later.world.robbed = int(saved.world.day) + 10
	check(not Session.new().restore(later), "robbers on a day still to come are refused")
	var old: Dictionary = saved.duplicate(true)
	old.world.erase("purses")
	old.world.erase("robbed")
	var older := Session.new()
	check(older.restore(old) and Market.purse_left(older, "market") == 4000 and int(older.world.robbed) == -1, "a save from before these rules starts with full purses")

## Buying where something is cheap and selling where it is dear earns something, but never both much and
## much against the stones laid out, and each trip less: for every pair of markets and every good on the first's shelves,
## a few trips back to back, the road's fees paid both ways.
func _arbitrage() -> void:
	var game := _game()
	var worst := {"rate": -1.0}
	var rich: Array[String] = []
	var growing: Array[String] = []
	var lasting: Array[String] = []
	# One trader sent back to the first day for every good: a journey of its own each time took over a minute.
	var trader := _game()
	var first_day: Dictionary = trader.snapshot()
	for from: String in MARKETS:
		game.player.location = from
		var goods: Array = game.content.locations[from].get("shop", [])
		for to: String in MARKETS:
			if to == from:
				continue
			var path: Array[String] = game.content.find_path(from, to, {}, 4, "cheap")
			var fee := 0
			for index: int in range(1, path.size()):
				fee += int(game.content.route_between(path[index - 1], path[index]).get("fee", 0))
			for good: Dictionary in goods:
				var item_id := str(good.item)
				if not str(game.content.item(item_id).category) in ["herb", "material", "pill"]:
					continue
				if not trader.restore(first_day):
					check(false, "the trader starts over")
					return
				var profits: Array[int] = []
				for trip: int in 4:
					var done := _trip(trader, from, to, item_id)
					var profit := int(done.gain) - fee * 2
					profits.append(profit)
					var rate := float(profit) / float(maxi(1, int(done.outlay)))
					if profit > 200 and rate > 0.15:
						rich.append("%s %s→%s: %d (%d%%)" % [item_id, from, to, profit, int(rate * 100.0)])
					if profit > 0 and rate > float(worst.rate):
						worst = {"rate": snappedf(rate, 0.01), "profit": profit, "from": from, "to": to, "item": item_id, "trip": trip}
					if trip > 0 and profit > profits[trip - 1] and profit > 0:
						growing.append("%s %s→%s" % [item_id, from, to])
				if profits[3] > 0:
					lasting.append("%s %s→%s %s" % [item_id, from, to, str(profits)])
	check(rich.is_empty(), "no trip earns both much (over 200) and more than 15%% of what was laid out: %s" % str(rich))
	check(growing.is_empty(), "back to back, each trip earns no more than the last: %s" % str(growing))
	check(lasting.is_empty(), "by the fourth trip in a row nothing is left to earn: %s" % str(lasting))
	print("MARKET: best trade %s" % str(worst))

## The best a trip can earn with one good: bought at `from` one by one while the next still sells at `to`
## for more than it cost, then sold there. Returns {"gain", "outlay"} in stones.
func _trip(game: Session, from: String, to: String, item_id: String) -> Dictionary:
	game.player.location = from
	var cost := 0
	for good: Dictionary in game.shop_goods():
		if str(good.item) == item_id:
			cost = int(good.price)
	if cost <= 0:
		return {"gain": 0, "outlay": 0}
	game.player.location = to
	var bought := 0
	var gain := 0
	game.player.stones = 1 << 20
	while bought < 200:
		var price: int = game.Inventory.sale_value(game, item_id, bought + 1) - game.Inventory.sale_value(game, item_id, bought)
		if price <= cost or not Market.purse_block(game, item_id, game.Inventory.sale_value(game, item_id, bought + 1)).is_empty():
			break
		bought += 1
		gain += price - cost
	if bought > 0:
		game.add_item(item_id, bought)
		game.sell(item_id, bought)
	return {"gain": gain, "outlay": cost * bought}

## A 丹修 readies the next realm by brewing and selling. An inner disciple at 筑基 with a 上品 field (its
## 1100 stones and 350 contribution paid earlier, not counted here) who knows 益寿丹: buys
## seed herbs and 药引 once at 长青谷 (out of the stones counted), grows 慧灵果 and 长生叶 in the field,
## which retreats at the sect tend, brews at the sect's free furnace and sells at 云溪 — and within two
## years has earned the price of the 天材地宝 a 金丹 breakthrough wants. Before that, a 炼气 alchemist
## brews the 筑基丹 for less than a shop asks.
func _alchemist() -> void:
	var game := _game(61)
	game.player.longevity = {"test": 300}
	game.player.realm = 1
	game.player.stage = 1
	game.player.rank = game.Sect.rank_index(game, "inner")
	game.player.mind = 100000
	game.player.field.grade = 2
	game.Alchemy.learn(game, "yishou_dan")
	game.player.stones = 1000
	var start := int(game.player.stones)
	game.player.location = "changqing_valley"
	for herb: String in ["huiling_guo", "huiling_guo", "changsheng_ye", "changsheng_ye"]:
		game.buy(herb)
	for index: int in 24:
		game.buy("qingxin_cao")
	game.player.location = "sect"
	game.plant(0, "huiling_guo")
	game.plant(1, "huiling_guo")
	game.plant(2, "changsheng_ye")
	game.plant(3, "changsheng_ye")
	var goal := Market.usual_price(game.content, Lives.treasure_for(game.content, 2))
	var brews := 0
	var guard := 0
	while int(game.world.day) < 720 and int(game.player.stones) - start < goal and guard < 200:
		guard += 1
		game.player.xp = 0
		game.player.hp = int(game.player.max_hp)
		game.cultivate(90)
		var plan: Dictionary = game.Alchemy.default_plan(game, "yishou_dan")
		while game.Alchemy.block(game, plan).is_empty():
			game.Alchemy.brew(game, plan)
			brews += 1
			plan = game.Alchemy.default_plan(game, "yishou_dan")
		if game.item_count("yishou_dan") + game.item_count("yishou_dan_fine") >= 4:
			game.travel("market")
			game.act("sell")
			game.travel("sect")
	print("MARKET: 丹修 on a 上品 field earned %d by day %d in %d brews" % [int(game.player.stones) - start, int(game.world.day), brews])
	check(int(game.player.stones) - start >= goal, "a 筑基 丹修 earns a 金丹 天材地宝's price (%d) by growing, brewing and selling within two years (%d by day %d, %d brews)" % [goal, int(game.player.stones) - start, int(game.world.day), brews])
	var cost := 0
	var foundation: Dictionary = game.Alchemy.recipe(game, "foundation")
	for herb: String in foundation.standard.main:
		cost += Market.usual_price(game.content, herb) * int(foundation.standard.main[herb])
	for slot: Dictionary in foundation.standard.aux:
		for herb: String in slot:
			cost += Market.usual_price(game.content, herb) * int(slot[herb])
	check(cost < Market.usual_price(game.content, "foundation_pill"), "a 炼气 alchemist brews the 筑基丹 for less than a shop asks (%d of %d)" % [cost, Market.usual_price(game.content, "foundation_pill")])

## Every key thing the realms people reach ask can be had for stones: the 筑基丹 in shops, the 天材地宝
## for 金丹 and 元婴 at an auction or a shop (化神's comes only by 机缘, as decided before).
func _bought_instead() -> void:
	var game := _game()
	var sold := {}
	for location_id: String in game.content.locations:
		for good: Dictionary in game.content.locations[location_id].get("shop", []):
			sold[str(good.item)] = true
	for auction_id: String in game.content.auction_data.auctions:
		for lot: Dictionary in game.content.auction_data.auctions[auction_id].pool:
			if lot.has("item"):
				sold[str(lot.item)] = true
	var missing: Array[String] = []
	for realm: int in range(0, int(Lives.rules(game.content).cap_realm)):
		var pill := Lives.pill_for(game.content, realm)
		if not pill.is_empty() and not sold.has(pill):
			missing.append(pill)
		var treasure := Lives.treasure_for(game.content, realm + 1)
		# 化神's (the top realm's) comes only by 机缘.
		if realm > 0 and realm + 1 < game.content.realms.size() - 1 and not treasure.is_empty() and not sold.has(treasure):
			missing.append(treasure)
	check(missing.is_empty(), "one who brews nothing can buy every breakthrough's key thing: %s" % str(missing))

## At 金丹 the lowest pills are still asked for: acquaintances' requests, and 南明's and 望海's want of
## 疗伤丹.
func _low_pills() -> void:
	var game := _game()
	game.player.realm = 2
	var asked := {}
	for person_id: String in game.living_people().slice(0, 60):
		if not game.is_generated(person_id):
			continue
		game.mark_met(person_id)
		for period: int in 8:
			game.world.day = period * int(game.content.rules.requests.period_days)
			var request: Dictionary = game.People.request_of(game, person_id)
			if not request.is_empty():
				asked[str(request.item)] = true
	check(asked.has("huiqi_pill") or asked.has("liaoshang_pill"), "a 金丹 cultivator's acquaintances still ask for 回气丹 or 疗伤丹: %s" % str(asked.keys()))
	game.world.day = 0
	var base := int(game.content.item("liaoshang_pill").price)
	check(_sells(game, "nanming", "liaoshang_pill") > base * 2 and _sells(game, "wanghai", "liaoshang_pill") > base, "and 南明 and 望海 pay well for 疗伤丹")

## Every recipe's pill now sells for more than its standard herbs do (the common pills and 筑基丹 were
## raised, 2026-11-02): brewing is worth more than selling the herbs.
func _pills_worth_brewing() -> void:
	var game := _game()
	var poor: Array[String] = []
	for recipe_id: String in game.content.alchemy_data.recipes:
		var recipe: Dictionary = game.content.alchemy_data.recipes[recipe_id]
		var herbs := 0
		for herb: String in recipe.standard.main:
			herbs += int(game.content.item(herb).price) * int(recipe.standard.main[herb])
		for slot: Dictionary in recipe.standard.aux:
			for herb: String in slot:
				herbs += int(game.content.item(herb).price) * int(slot[herb])
		if int(game.content.item(str(recipe.pill)).price) <= herbs:
			poor.append("%s (%d ≤ %d)" % [recipe_id, int(game.content.item(str(recipe.pill)).price), herbs])
	check(poor.is_empty(), "every recipe's pill sells for more than its herbs: %s" % str(poor))
