extends RefCounted
## 产地、求购与跑商 (docs/MCS_ROADMAP_20261028.md, batch 5): where goods come from and what that does to
## their price, how much a place can pay out in a month, the notices of what people near the player
## truly lack, robbers drawn by goods carried, and what near people's own dealings do to the market.
## Rules only, on a Session; data/market.json holds the numbers (its `calibration` says how they fit).
##
## world.purses: {place: {"month", "spent"}} — stones a place paid out for goods this month; a new month
## starts it at nothing again. world.robbed: the day robbers last came (-1 never). world.npc_supply: the
## herbs near people sold lately (npc_sales). Notices are worked out
## from who is near each time they are read; nothing of them is saved.
const Calendar = preload("res://scripts/core/calendar.gd")
const Lives = preload("res://scripts/core/lives.gd")

static func data(s) -> Dictionary:
	return s.content.market_data

# --- 产地 ------------------------------------------------------------------------------------------

## The region an item comes from ("" for goods made anywhere).
static func origin(content, item_id: String) -> String:
	return str(content.item(item_id).get("origin", ""))

static func origin_name(content, item_id: String) -> String:
	return str(content.market_data.origins.get(origin(content, item_id), ""))

## Steps from a place to where an item comes from: 0 at home, more the farther; 0 for goods made anywhere.
static func steps(content, item_id: String, location_id: String) -> int:
	var from := origin(content, item_id)
	if from.is_empty():
		return 0
	var market: Dictionary = content.market_data
	var row: Dictionary = market.places.get(location_id, market.zones.get(content.region_of(location_id), {}))
	return clampi(int(row.get(from, 0)), 0, market.sell.size() - 1)

## What a place pays for an item against its usual price, by how far it has come.
static func sell_factor(content, item_id: String, location_id: String) -> float:
	return float(content.market_data.sell[steps(content, item_id, location_id)])

## What a shop asks for an item against its list price, by how far it has come.
static func buy_factor(content, item_id: String, location_id: String) -> float:
	return float(content.market_data.buy[steps(content, item_id, location_id)])

## The premium of a place's shortage (inventory.gd demand) on top of the origin's, together at most `most`.
static func combined(content, item_id: String, location_id: String, shortage: float) -> float:
	return minf(float(content.market_data.most), sell_factor(content, item_id, location_id) * shortage)

## Whether selling much of an item lowers its price for a while: herbs, and anything with an origin.
static func gluts(content, item_id: String) -> bool:
	return str(content.item(item_id).get("category", "")) in content.rules.market.categories or not origin(content, item_id).is_empty()

## The words for where an item comes from and what that does here, or "".
static func origin_text(s, item_id: String, buying: bool = false) -> String:
	var name := origin_name(s.content, item_id)
	if name.is_empty():
		return ""
	var factor := buy_factor(s.content, item_id, str(s.player.location)) if buying else sell_factor(s.content, item_id, str(s.player.location))
	if is_equal_approx(factor, 1.0):
		return "%s产，此地就是产地一带，%s照常价。" % [name, "卖价" if buying else "收价"]
	return "%s产，离此地远，%s为常价的 %d%%。" % [name, "卖价" if buying else "收价", int(round(factor * 100.0))]

# --- 坊市的钱 ---------------------------------------------------------------------------------------

## Whether what a place pays for this item comes out of its monthly purse.
static func from_purse(content, item_id: String) -> bool:
	return str(content.item(item_id).get("category", "")) in content.market_data.purse.categories

## A place's monthly purse for goods (-1 where nothing limits it).
static func purse(s, location_id: String = "") -> int:
	var at := location_id if not location_id.is_empty() else str(s.player.location)
	return int(data(s).purse.places.get(at, -1))

## What a place can still pay out for goods this month (-1 where nothing limits it).
static func purse_left(s, location_id: String = "") -> int:
	var at := location_id if not location_id.is_empty() else str(s.player.location)
	var most := purse(s, at)
	if most < 0:
		return -1
	var held: Dictionary = s.world.get("purses", {}).get(at, {})
	if held.is_empty() or int(held.month) != int(s.world.day) / Calendar.DAYS_PER_MONTH:
		return most
	return maxi(0, most - int(held.spent))

## Why a place will not pay `revenue` for this item now, or "".
static func purse_block(s, item_id: String, revenue: int) -> String:
	if not from_purse(s.content, item_id):
		return ""
	var left := purse_left(s)
	if left < 0 or revenue <= left:
		return ""
	return "这里本月收药材、材料与丹药的灵石只剩 %d，收不下这些（月初补足）。" % left

## Records stones a place paid out for goods.
static func pay_out(s, item_id: String, revenue: int) -> void:
	if not from_purse(s.content, item_id) or purse(s) < 0 or revenue <= 0:
		return
	var at := str(s.player.location)
	if not s.world.has("purses"):
		s.world["purses"] = {}
	s.world.purses[at] = {"month": int(s.world.day) / Calendar.DAYS_PER_MONTH, "spent": purse(s, at) - purse_left(s, at) + revenue}

# --- 求购告示 ---------------------------------------------------------------------------------------

## Whether notices are posted on the board here.
static func notices_here(s) -> bool:
	return str(s.player.location) in data(s).notices.places and s.available_here("commissions")

## What people near the player and of this place truly lack, dearest offer first: [{"person", "item",
## "price", "usual", "until"}]. Each offers the usual price (usual_price) times a premium (drawn for the
## person, the thing and when they began to lack it), never more than they hold, and only while they
## can pay the usual price; the notice stands until what they are doing now ends.
static func notices(s, location_id: String = "") -> Array:
	var at := location_id if not location_id.is_empty() else str(s.player.location)
	var rule: Dictionary = data(s).notices
	var day := int(s.world.day)
	var result: Array = []
	for person_id: String in s.world.lives.get("near", {}):
		var life: Dictionary = s.People.life_by_id(s, person_id)
		if life.is_empty() or int(life.death) <= day:
			continue
		if str(life.get("home", "")) != at and s.People.npc_location(s, person_id) != at:
			continue
		s.People.doing_of(s, person_id)
		var state: Dictionary = s.People.life_state(s, person_id)
		if int(state.died) >= 0:
			continue
		var want := str(state.need)
		if want.is_empty() and int(state.hurt_until) > day:
			want = str(Lives.rules(s.content).near.heal_item)
		var usual := usual_price(s.content, want) if not want.is_empty() else 0
		# Handed it already (it waits for their next month to be used), or unable to pay the usual price.
		if usual <= 0 or int(state.items.get(want, 0)) > 0 or int(state.stones) < usual:
			continue
		var premium: float = lerpf(float(rule.premium[0]), float(rule.premium[1]), s.seeded_roll(["notice", person_id, want, int(state.since)]))
		var until := int(state.until) if not str(state.doing).is_empty() else Lives.month_start(day + 1)
		if until <= day:
			continue
		result.append({"person": person_id, "item": want, "price": mini(int(state.stones), int(round(float(usual) * premium))), "usual": usual, "until": until})
	result.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.price) > int(b.price) or (int(a.price) == int(b.price) and str(a.person) < str(b.person)))
	return result.slice(0, int(rule.most))

## What a thing is reckoned at when someone wants it: the least a shop anywhere asks for it, or what
## shops pay for it when none sells it (天材地宝).
static func usual_price(content, item_id: String) -> int:
	var least := 0
	for location_id: String in content.locations:
		for good: Dictionary in content.locations[location_id].get("shop", []):
			if str(good.item) == item_id and (least == 0 or int(good.price) < least):
				least = int(good.price)
	return maxi(least, int(content.item(item_id).get("price", 0)))

## The notice a person has up here, or {}.
static func notice_of(s, person_id: String) -> Dictionary:
	if not notices_here(s):
		return {}
	for notice: Dictionary in notices(s):
		if str(notice.person) == person_id:
			return notice
	return {}

## Why a notice cannot be answered now, or "".
static func notice_block(s, notice: Dictionary) -> String:
	var reason: String = s.blocked()
	if not reason.is_empty():
		return reason
	if notice.is_empty():
		return "这张告示已经撤下了。"
	if s.Inventory.family_count(s, str(notice.item)) < 1:
		return "行囊里没有%s。" % s.content.item(str(notice.item)).name
	return ""

## Hands what a notice asks to the board: the person pays from their own purse, the thing goes into
## their bag (people.gd give_to) and is used soon, and they think a little better of the player.
static func answer(s, person_id: String) -> String:
	var notice := notice_of(s, person_id)
	var reason := notice_block(s, notice)
	if not reason.is_empty():
		return reason
	var item_id := str(notice.item)
	var price := int(notice.price)
	s.Inventory.remove_family(s, item_id, 1)
	s.player.stones = int(s.player.stones) + price
	s.People.spend_of(s, person_id, price)
	s.People.give_to(s, person_id, item_id, 1)
	s.Events.apply(s, [{"relation": [person_id, int(data(s).notices.favor)]}])
	s.record_deed("trade")
	return s.conclude(s.log_event("notice_answered", {"npc": person_id, "item": item_id, "stones": price, "favor": int(data(s).notices.favor)}))

# --- 劫道 ------------------------------------------------------------------------------------------

## What the goods robbers look for come to at their usual price: herbs, materials, pills and 天材地宝.
static func carried_value(s) -> int:
	var total := 0
	for item_id: String in s.player.get("items", {}):
		if str(s.content.item(item_id).get("category", "")) in data(s).robbery.categories:
			total += int(s.content.item(item_id).get("price", 0)) * int(s.player.items[item_id])
	return total

## Above how much of them the player's realm draws robbers.
static func threshold(s) -> int:
	var thresholds: Array = data(s).robbery.thresholds
	return int(thresholds[clampi(int(s.player.realm), 0, thresholds.size() - 1)])

## The chance robbers come on a leg of this road, for goods carried.
static func robbery_chance(s, route: Dictionary) -> float:
	var rule: Dictionary = data(s).robbery
	if int(route.get("danger", 0)) < 1:
		return 0.0
	var over := carried_value(s) - threshold(s)
	if over <= 0:
		return 0.0
	return minf(float(rule.most), float(rule.per) * float(over) / float(threshold(s)))

## On a road leg (journey.gd): robbers may come for the goods carried. True when the encounter is
## pending. Drawn from the world seed and the day, so the world's own stream is left as it was.
static func waylay(s, route: Dictionary) -> bool:
	var rule: Dictionary = data(s).robbery
	if int(s.world.day) < int(s.world.get("robbed", -1)) + int(rule.every_days) and int(s.world.get("robbed", -1)) >= 0:
		return false
	if s.seeded_roll(["robbers", int(s.world.day), str(s.player.location)]) >= robbery_chance(s, route):
		return false
	s.world["robbed"] = int(s.world.day)
	var foe: Dictionary = s.content.enemies[robber(s)]
	s.pending_event = {"id": str(rule.event), "day": int(s.world.day), "values": {"foe": str(foe.name), "ward": str(s.content.item(str(rule.ward)).name)}}
	return true

static func robber(s) -> String:
	var enemies: Array = data(s).robbery.enemies
	return str(enemies[clampi(int(s.player.realm), 0, enemies.size() - 1)])

## The robbers answered (effect `market`).
static func apply(s, what: String) -> void:
	match what:
		"rob_fight":
			s.begin_battle(robber(s), "event")
			s.battle.road_robbery = true
		"rob_pay":
			robbed(s)
		"rob_ward":
			s.remove_item(str(data(s).robbery.ward), 1)

## Robbed of `share` of the goods' worth, the dearest first; returns the words for it.
static func robbed(s) -> String:
	var rule: Dictionary = data(s).robbery
	var goal := int(ceil(float(carried_value(s)) * float(rule.share)))
	var goods: Array = []
	for item_id: String in s.player.get("items", {}):
		if str(s.content.item(item_id).get("category", "")) in rule.categories:
			goods.append(item_id)
	goods.sort_custom(func(a: String, b: String) -> bool: return int(s.content.item(a).price) > int(s.content.item(b).price) or (int(s.content.item(a).price) == int(s.content.item(b).price) and a < b))
	var taken := {}
	var worth := 0
	for item_id: String in goods:
		while worth < goal and s.item_count(item_id) > 0:
			s.remove_item(item_id, 1)
			taken[item_id] = int(taken.get(item_id, 0)) + 1
			worth += int(s.content.item(item_id).price)
	if taken.is_empty():
		return ""
	return s.log_event("road_robbed", {"loot": s.Inventory.loot_code(taken)})

# --- 近层人物的买卖 ----------------------------------------------------------------------------------

## What near people's own dealings, settled just now (lives.gd `sales`), do to the market. Each counts
## from its own day, so it comes out the same whenever it is settled (a long span or month by month):
## herbs sold press the price of a first-grade herb of their home's region, a lot of their own in
## world.npc_supply ({herb: [[day, weight], ...]}) easing as the player's glut does; a purchase takes one
## thing they could pay for, drawn for them and the day, off the stock their home's market had that day.
static func npc_sales(s, life: Dictionary, sales: Array) -> void:
	var home := str(life.get("home", ""))
	for sale: Dictionary in sales:
		if sale.has("herbs"):
			var herb := _local_herb(s, home, str(life.id), int(sale.day))
			var weight := float(int(sale.herbs)) * float(data(s).npc_flood)
			if herb.is_empty() or _left(s, weight, int(sale.day)) <= 0.0:
				continue
			if not s.world.has("npc_supply"):
				s.world["npc_supply"] = {}
			if not s.world.npc_supply.has(herb):
				s.world.npc_supply[herb] = []
			s.world.npc_supply[herb].append([int(sale.day), snappedf(weight, 0.01)])
		elif sale.has("stock"):
			var location: Dictionary = s.content.locations.get(home, {})
			if not location.has("stock"):
				continue
			var affordable: Array = s.Inventory.stock_goods(s, home, int(sale.day) / int(location.stock.restock_days)).filter(func(good: Dictionary) -> bool: return int(good.price) <= int(sale.stock))
			if not affordable.is_empty():
				var good: Dictionary = affordable[int(s.seeded_roll(["npc_stock", str(life.id), int(sale.day)]) * affordable.size()) % affordable.size()]
				s.world.stock_sold[str(good.key)] = true

## What is left today of a glut of `weight` laid on `day`.
static func _left(s, weight: float, day: int) -> float:
	return weight - float(int(s.world.day) - day) * float(s.content.rules.market.recover_per_day)

## How much near people's herb sales still weigh on an herb's price.
static func npc_glut(s, item_id: String) -> float:
	var total := 0.0
	for lot: Array in s.world.get("npc_supply", {}).get(item_id, []):
		total += maxf(0.0, _left(s, float(lot[1]), int(lot[0])))
	return total

## After time passes (people.gd lives_catch_up): lots that weigh nothing any more and the sold marks of
## stock gone by are dropped, so what is kept depends only on the day.
static func tidy(s) -> void:
	var supply: Dictionary = s.world.get("npc_supply", {})
	for herb: String in supply.keys():
		var kept: Array = supply[herb].filter(func(lot: Array) -> bool: return _left(s, float(lot[1]), int(lot[0])) > 0.0)
		if kept.is_empty():
			supply.erase(herb)
		else:
			supply[herb] = kept
	var day := int(s.world.day)
	for key: String in s.world.get("stock_sold", {}).keys():
		var parts := key.split(":")
		var location: Dictionary = s.content.locations.get(parts[0], {})
		if parts.size() == 3 and location.has("stock") and parts[1].is_valid_int() and int(parts[1]) < day / int(location.stock.restock_days):
			s.world.stock_sold.erase(key)

## A first-grade herb of a place's region, drawn for the person and the day.
static func _local_herb(s, location_id: String, person_id: String, day: int) -> String:
	var zone: String = s.content.region_of(location_id)
	var herbs: Array[String] = []
	for item_id: String in s.content.herbs_by_value():
		if int(s.content.item(item_id).get("tier", 0)) == 1 and origin(s.content, item_id) == zone:
			herbs.append(item_id)
	if herbs.is_empty():
		return ""
	return herbs[int(s.seeded_roll(["npc_herbs", person_id, day]) * herbs.size()) % herbs.size()]

# --- Saves and data ---------------------------------------------------------------------------------

## world.purses from a save, checked, or null when malformed; places no longer paying out are dropped.
static func valid_purses(content, saved: Variant, day: int) -> Variant:
	if not saved is Dictionary:
		return null
	var result := {}
	for place: Variant in saved:
		var held: Variant = saved[place]
		if not place is String or not held is Dictionary or not _whole(held.get("month")) or int(held.month) < 0 or int(held.month) > day / Calendar.DAYS_PER_MONTH or not _whole(held.get("spent")) or int(held.spent) < 0:
			return null
		if content.market_data.purse.places.has(place):
			result[place] = {"month": int(held.month), "spent": int(held.spent)}
	return result

## world.npc_supply from a save, checked, or null when malformed; herbs no longer known are dropped.
static func valid_supply(content, saved: Variant, day: int) -> Variant:
	if not saved is Dictionary:
		return null
	var result := {}
	for herb: Variant in saved:
		var lots: Variant = saved[herb]
		if not herb is String or not lots is Array or lots.size() > 2000:
			return null
		var kept: Array = []
		for lot: Variant in lots:
			if not lot is Array or lot.size() != 2 or not _whole(lot[0]) or int(lot[0]) < 0 or int(lot[0]) > day or not _number(lot[1], 0.0, 100000.0):
				return null
			kept.append([int(lot[0]), snappedf(float(lot[1]), 0.01)])
		if content.items.has(herb):
			result[herb] = kept
	return result

## Whether data/market.json and the origins on items hold together.
static func valid_data(content) -> bool:
	var market: Dictionary = content.market_data
	var origins: Variant = market.get("origins")
	if not origins is Dictionary or origins.is_empty() or origins.values().any(func(name: Variant) -> bool: return not name is String):
		return false
	for key: String in ["sell", "buy"]:
		var factors: Variant = market.get(key)
		if not factors is Array or factors.size() < 1 or factors.any(func(x: Variant) -> bool: return not _number(x, 1.0, 5.0)):
			return false
	if market.sell.size() != market.buy.size() or not _number(market.get("most"), 1.0, 10.0):
		return false
	for table: String in ["zones", "places"]:
		if not market.get(table) is Dictionary:
			return false
		for key: Variant in market[table]:
			var row: Variant = market[table][key]
			if not row is Dictionary or (table == "places" and not content.locations.has(key)):
				return false
			for from: Variant in origins:
				if not _whole(row.get(from)) or int(row[from]) < 0 or int(row[from]) >= market.sell.size():
					return false
	for item_id: String in content.items:
		var from: Variant = content.items[item_id].get("origin", "")
		if not from is String or (not from.is_empty() and not origins.has(from)):
			return false
	var purse_rule: Variant = market.get("purse")
	if not purse_rule is Dictionary or not purse_rule.get("categories") is Array or not purse_rule.get("places") is Dictionary:
		return false
	if purse_rule.categories.any(func(category: Variant) -> bool: return not content.ITEM_CATEGORIES.has(category)):
		return false
	for place: Variant in purse_rule.places:
		if not content.locations.has(place) or not _whole(purse_rule.places[place]) or int(purse_rule.places[place]) < 1:
			return false
	var rule: Variant = market.get("notices")
	if not rule is Dictionary or not rule.get("places") is Array or rule.places.any(func(place: Variant) -> bool: return not content.locations.has(place)):
		return false
	if not _whole(rule.get("most")) or int(rule.most) < 1 or not _whole(rule.get("favor")) or not rule.get("premium") is Array or rule.premium.size() != 2 or not _number(rule.premium[0], 1.0, 5.0) or not _number(rule.premium[1], float(rule.premium[0]), 5.0):
		return false
	var robbery: Variant = market.get("robbery")
	if not robbery is Dictionary or not robbery.get("thresholds") is Array or robbery.thresholds.is_empty() or robbery.thresholds.any(func(x: Variant) -> bool: return not _whole(x) or int(x) < 1):
		return false
	if not robbery.get("categories") is Array or robbery.categories.any(func(category: Variant) -> bool: return not content.ITEM_CATEGORIES.has(category)):
		return false
	if not _number(robbery.get("per"), 0.0, 1.0) or not _number(robbery.get("most"), 0.0, 1.0) or not _number(robbery.get("share"), 0.0, 1.0) or not _whole(robbery.get("every_days")) or int(robbery.every_days) < 1:
		return false
	if content.item(str(robbery.get("ward", ""))).is_empty() or not content.events.has(str(robbery.get("event", ""))) or not robbery.get("enemies") is Array or robbery.enemies.is_empty() or robbery.enemies.any(func(enemy: Variant) -> bool: return not content.enemies.has(enemy)):
		return false
	if not _number(market.get("npc_flood"), 0.0, 10.0):
		return false
	# The fourth-grade herbs 属性丹 call for are never on a shop's shelf (batch 5): 秘境, auctions, people
	# and the rotating stock of where they grow.
	for location_id: String in content.locations:
		for good: Dictionary in content.locations[location_id].get("shop", []):
			if str(content.item(str(good.item)).get("category", "")) == "herb" and int(content.item(str(good.item)).get("tier", 0)) >= 4:
				return false
	return true

static func _whole(value: Variant) -> bool:
	return (value is int) or (value is float and is_equal_approx(value, round(value)))

static func _number(value: Variant, least: float, most: float) -> bool:
	return (value is int or value is float) and float(value) >= least and float(value) <= most
