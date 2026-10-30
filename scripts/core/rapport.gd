extends RefCounted
## 情分, after 觅长生: what gifts build up with someone, what it buys, and what one may see of and trade
## with them. Operates on a Session; the numbers live in data/bonds.json `rapport`.
## - 赠礼: anything carried may be given (not a 信物, nor what a delivery keeps). It adds its worth to
##   world.people[id].bond, half again for the kinds the person likes (by personality, `likes`; a
##   handwritten person names their own), and raises favor by that worth over what a point of favor
##   costs at the person's realm (`unit`), at least the person's `gift_favor` and at most `most_favor`.
##   One gift a month, as before.
## - 求传功法 (bonds.gd) spends 情分 by the art's tier (`teach_cost`); how far favor has gone decides the
##   highest tier taught (`teach_tiers`).
## - 探查: from 相熟 (`inspect.favor`) a person's arts, methods, 宝物 and talents are plain to see;
##   before that a 神识 check against theirs may see through them (world.people[id].inspected), and a
##   failed one costs favor.
## - 交易: from 相熟 a generated person trades. What they carry (`trade.count` goods drawn from what
##   their realm would hold) changes each period (`trade.period_days`), dearer than a shop; they buy
##   anything worth something at `trade.buy_rate` of its worth, with no more silver a period than their
##   realm's purse (`trade.purse`), nor than they hold (people.gd, near people). What they buy or are
##   given goes into their own bag, a better 宝物 onto them. world.people[id].deal = {"period", "bought":
##   [keys], "spent"}.
## No UI, filesystem or saves; random draws only from the world seed (the 探查 roll from the session's).
const Gear = preload("res://scripts/core/gear.gd")
const Events = preload("res://scripts/core/events.gd")

static func data(s) -> Dictionary:
	return s.content.bonds_data.rapport

## The 情分 built up with someone.
static func bond(s, person_id: String) -> int:
	return int(s.world.people.get(person_id, {}).get("bond", 0))

## The person's realm for what favor costs: a generated person's, a handwritten one's standing, else 0.
static func realm_of(s, person_id: String) -> int:
	var standing: Array = s.Bonds.standing(s, person_id)
	return clampi(int(standing[0]) if not standing.is_empty() else 0, 0, data(s).unit.size() - 1)

## The item kinds someone likes to be given.
static func likes(s, person_id: String) -> Array:
	var someone: Dictionary = s.person(person_id)
	if someone.has("likes"):
		return someone.likes
	return data(s).likes.get(str(someone.get("personality", "")), [])

## What one of an item is worth.
static func worth(s, item_id: String) -> int:
	var item: Dictionary = s.content.item(Gear.type_of(s, item_id))
	return int(item.get("price", item.get("value", 0)))

static func liked(s, person_id: String, item_id: String) -> bool:
	return str(s.content.item(Gear.type_of(s, item_id)).get("category", "")) in likes(s, person_id)

## The 情分 a gift adds.
static func gift_bond(s, person_id: String, item_id: String) -> int:
	return int(round(float(worth(s, item_id)) * (float(data(s).liked_scale) if liked(s, person_id, item_id) else 1.0)))

## The favor a gift brings.
static func gift_favor(s, person_id: String, item_id: String) -> int:
	var unit := float(data(s).unit[realm_of(s, person_id)])
	var by_worth := int(round(float(gift_bond(s, person_id, item_id)) / unit))
	return mini(int(data(s).most_favor), maxi(int(s.person(person_id).get("gift_favor", 0)), by_worth))

## What may be given: items carried beyond what deliveries keep, not 信物, worth something.
static func giftable(s) -> Array[String]:
	var keep: Dictionary = s.Inventory.reserved(s)
	var result: Array[String] = []
	for item_id: String in s.player.get("items", {}):
		var item: Dictionary = s.content.item(Gear.type_of(s, item_id))
		if item.is_empty() or str(item.get("category", "")) == "quest" or bool(item.get("bound", false)) or worth(s, item_id) <= 0:
			continue
		if s.item_count(item_id) > int(keep.get(item_id, 0)):
			result.append(item_id)
	result.sort_custom(func(a: String, b: String) -> bool: return worth(s, a) < worth(s, b) or (worth(s, a) == worth(s, b) and a < b))
	return result

## Why this gift cannot be given now, or "" (the gift option's own checks: here, the month's wait).
static func gift_block(s, person_id: String, item_id: String) -> String:
	var option: Dictionary = {}
	for entry: Dictionary in s.npc_options(person_id):
		if str(entry.id) == "gift":
			option = entry
	if option.is_empty():
		return "此人不收礼。"
	if not bool(option.available) and not str(option.reason).begins_with("没有可赠"):
		return str(option.reason)
	if not item_id in giftable(s):
		return "行囊里没有可赠的此物（交付预留的会留着）。"
	return ""

## Gives one of an item: the 情分 and the favor it brings, the month's wait begun.
static func give(s, person_id: String, item_id: String) -> String:
	var reason := gift_block(s, person_id, item_id)
	if not reason.is_empty():
		return reason
	s.mark_met(person_id)
	Events.person(s, person_id).last["gift"] = int(s.world.day)
	return grant(s, person_id, item_id)

## The gift itself, once its checks are past and the month's wait begun (people.gd's quick herb gift
## comes here too).
static func grant(s, person_id: String, item_id: String) -> String:
	var favor := gift_favor(s, person_id, item_id)
	var added := gift_bond(s, person_id, item_id)
	var item_type: String = Gear.type_of(s, item_id)
	var progress: Dictionary = Events.person(s, person_id)
	s.remove_item(item_id, 1)
	progress["bond"] = bond(s, person_id) + added
	Events.apply(s, [{"relation": [person_id, favor]}])
	s.People.give_to(s, person_id, item_type, 1)
	return s.conclude(s.log_event("gift_item", {"npc": person_id, "item": item_type, "favor": favor, "bond": added, "liked": "（正合其意）" if liked(s, person_id, item_id) else ""}))

## Spends 情分 (求传功法).
static func spend(s, person_id: String, amount: int) -> void:
	Events.person(s, person_id)["bond"] = maxi(0, bond(s, person_id) - amount)

# --- 求传功法 ---------------------------------------------------------------------------------------

## The highest tier someone would teach at this favor (0 for none).
static func teach_tier(s, person_id: String) -> int:
	var tier := 0
	for step: Array in data(s).teach_tiers:
		if s.favor(person_id) >= int(step[0]):
			tier = int(step[1])
	return tier

## The 情分 an art of this tier costs to be taught.
static func teach_cost(s, tier: int) -> int:
	var costs: Array = data(s).teach_cost
	return int(costs[clampi(tier, 0, costs.size() - 1)])

# --- 探查 -------------------------------------------------------------------------------------------

## Whether the player sees through someone: acquainted enough, or a 探查 that worked.
static func seen(s, person_id: String) -> bool:
	return s.favor(person_id) >= int(data(s).inspect.favor) or bool(s.world.people.get(person_id, {}).get("inspected", false))

## The odds a 探查 sees through someone: even 神识, half; each tenth more or less of theirs, a twentieth.
static func inspect_chance(s, person_id: String) -> float:
	var rule: Dictionary = data(s).inspect
	var theirs := maxi(1, int(s.person_sense(person_id)))
	return clampf(0.5 + 0.5 * float(int(s.sense()) - theirs) / float(theirs), float(rule.least), float(rule.most))

static func inspect(s, person_id: String) -> String:
	var rule: Dictionary = data(s).inspect
	if s.fortune_roll("inspect") < inspect_chance(s, person_id):
		Events.person(s, person_id)["inspected"] = true
		return s.conclude(s.log_event("inspect_done", {"npc": person_id}))
	Events.apply(s, [{"relation": [person_id, int(rule.fail_favor)]}])
	return s.conclude(s.log_event("inspect_failed", {"npc": person_id, "favor": -int(rule.fail_favor)}))

# --- 交易 -------------------------------------------------------------------------------------------

static func period(s) -> int:
	return int(s.world.day) / int(data(s).trade.period_days)

## This period's dealings with someone: {"period", "bought", "spent"}, fresh when the period turned.
static func deal(s, person_id: String) -> Dictionary:
	var saved: Variant = s.world.people.get(person_id, {}).get("deal", {})
	if saved is Dictionary and int(saved.get("period", -1)) == period(s):
		return saved
	return {"period": period(s), "bought": [], "spent": 0}

## The price discount favor brings: so much a stage past 相熟.
static func _favor_share(s, person_id: String) -> float:
	var stages := 0
	for stage: Array in s.content.FAVOR_STAGES:
		if s.favor(person_id) >= int(stage[0]):
			stages += 1
	return float(data(s).trade.favor_step) * float(maxi(0, stages - 2))

## What someone carries to trade this period: [{"item", "price", "key"}], those bought left out. Drawn
## from the world seed, the person and the period among what their realm would hold.
static func goods(s, person_id: String) -> Array:
	var rule: Dictionary = data(s).trade
	var realm: int = realm_of(s, person_id)
	var pool: Array[String] = []
	for item_id: String in s.content.items:
		var item: Dictionary = s.content.items[item_id]
		if not str(item.get("category", "")) in rule.categories or int(item.get("price", 0)) <= 0 or item.has("fine_of") or item.has("breakthrough"):
			continue
		if s.content.rarity_of(item) <= realm + 1 and int(item.get("elixir", {}).get("min_realm", 0)) <= realm and int(item.get("tier", 1)) <= realm + 1:
			pool.append(item_id)
	pool.sort()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([int(s.world.get("seed", 0)), "deal", person_id, period(s)])
	var count := rng.randi_range(int(rule.count[0]), int(rule.count[1]))
	var result: Array = []
	var bought: Array = deal(s, person_id).bought
	var markup := maxf(1.0, float(rule.markup) - _favor_share(s, person_id))
	for index: int in mini(count, pool.size()):
		var item_id: String = pool.pop_at(rng.randi_range(0, pool.size() - 1))
		var key := "%s:%d" % [item_id, index]
		if not key in bought:
			result.append({"item": item_id, "price": maxi(1, int(round(float(s.content.item(item_id).price) * markup))), "key": key})
	return result

## What someone pays for one of an item, or 0 for what they will not take.
static func offer(s, person_id: String, item_id: String) -> int:
	var item: Dictionary = s.content.item(Gear.type_of(s, item_id))
	if item.is_empty() or str(item.get("category", "")) == "quest" or bool(item.get("stolen", false)) or bool(item.get("bound", false)):
		return 0
	return maxi(0, int(round(float(worth(s, item_id)) * (float(data(s).trade.buy_rate) + _favor_share(s, person_id)))))

## Silver someone has left to pay out this period.
static func purse_left(s, person_id: String) -> int:
	var purses: Array = data(s).trade.purse
	var left := maxi(0, int(purses[clampi(realm_of(s, person_id), 0, purses.size() - 1)]) - int(deal(s, person_id).spent))
	var held: int = s.People.purse_of(s, person_id)
	return left if held < 0 else mini(left, held)

## Whether someone trades with the player: a generated person met, 相熟, here.
static func trade_block(s, person_id: String) -> String:
	var reason: String = s.blocked()
	if not reason.is_empty():
		return reason
	if not s.is_generated(person_id) or str(s.person(person_id).get("attitude", "")) == "hostile":
		return "此人不与你做买卖。"
	if s.npc_location(person_id) != str(s.player.get("location", "")):
		return "此人不在这里。"
	if s.favor(person_id) < int(data(s).trade.favor):
		return "交情还浅，此人不肯拿出随身之物。"
	return ""

static func _save_deal(s, person_id: String, dealt: Dictionary) -> void:
	Events.person(s, person_id)["deal"] = dealt

## Buys one of someone's goods by its key.
static func buy(s, person_id: String, key: String) -> String:
	var reason := trade_block(s, person_id)
	if not reason.is_empty():
		return reason
	for good: Dictionary in goods(s, person_id):
		if str(good.key) != key:
			continue
		if int(s.player.stones) < int(good.price):
			return "灵石不足：%s要 %d 灵石。" % [s.content.item(good.item).name, int(good.price)]
		s.player.stones = int(s.player.stones) - int(good.price)
		s.add_item(str(good.item), 1)
		var dealt := deal(s, person_id)
		dealt.bought.append(key)
		_save_deal(s, person_id, dealt)
		s.mark_met(person_id)
		s.record_deed("trade")
		return s.conclude(s.log_event("deal_buy", {"npc": person_id, "item": str(good.item), "price": int(good.price)}))
	return "此人已没有这件东西。"

## Sells `count` of an item to someone, as far as their purse goes.
static func sell(s, person_id: String, item_id: String, count: int = 1) -> String:
	var reason := trade_block(s, person_id)
	if not reason.is_empty():
		return reason
	var price := offer(s, person_id, item_id)
	if price <= 0:
		return "此人不收这件东西。"
	if count < 1 or s.item_count(item_id) < count:
		return "行囊里没有那么多。"
	if price * count > purse_left(s, person_id):
		return "此人这阵子手头只剩 %d 灵石。" % purse_left(s, person_id)
	var item_type: String = Gear.type_of(s, item_id)
	s.remove_item(item_id, count)
	s.player.stones = int(s.player.stones) + price * count
	var dealt := deal(s, person_id)
	dealt.spent = int(dealt.spent) + price * count
	_save_deal(s, person_id, dealt)
	s.People.give_to(s, person_id, item_type, count)
	s.People.spend_of(s, person_id, price * count)
	s.mark_met(person_id)
	s.record_deed("trade")
	return s.conclude(s.log_event("deal_sell", {"npc": person_id, "item": item_type, "count": count, "revenue": price * count}))

# --- Data and saves ---------------------------------------------------------------------------

static func valid_data(content) -> bool:
	var d: Variant = content.bonds_data.get("rapport")
	if not d is Dictionary:
		return false
	if not d.get("unit") is Array or d.unit.size() != content.realms.size() or d.unit.any(func(cost: Variant) -> bool: return not content._whole(cost) or int(cost) < 1):
		return false
	if not content._whole(d.get("most_favor")) or int(d.most_favor) < 1 or not (d.get("liked_scale") is float or d.get("liked_scale") is int) or float(d.liked_scale) < 1.0:
		return false
	if not d.get("likes") is Dictionary or d.likes.values().any(func(kinds: Variant) -> bool: return not kinds is Array or kinds.any(func(kind: Variant) -> bool: return not content.ITEM_CATEGORIES.has(kind))):
		return false
	if not d.get("teach_tiers") is Array or d.teach_tiers.is_empty() or d.teach_tiers.any(func(step: Variant) -> bool: return not step is Array or step.size() != 2 or not content._whole(step[0]) or not content._whole(step[1])):
		return false
	if not d.get("teach_cost") is Array or d.teach_cost.any(func(cost: Variant) -> bool: return not content._whole(cost)):
		return false
	var inspect: Variant = d.get("inspect")
	if not inspect is Dictionary or not content._whole(inspect.get("favor")) or not content._signed(inspect.get("fail_favor")) or int(inspect.fail_favor) > 0 or not content._whole(inspect.get("cooldown_days")):
		return false
	for key: String in ["least", "most"]:
		if not (inspect.get(key) is float or inspect.get(key) is int) or float(inspect[key]) < 0.0 or float(inspect[key]) > 1.0:
			return false
	var trade: Variant = d.get("trade")
	if not trade is Dictionary or not content._whole(trade.get("favor")) or not content._whole(trade.get("period_days")) or int(trade.period_days) < 1:
		return false
	if not trade.get("count") is Array or trade.count.size() != 2 or not content._whole(trade.count[0]) or int(trade.count[0]) > int(trade.count[1]):
		return false
	if not trade.get("purse") is Array or trade.purse.size() != content.realms.size() or trade.purse.any(func(silver: Variant) -> bool: return not content._whole(silver)):
		return false
	if not trade.get("categories") is Array or trade.categories.any(func(kind: Variant) -> bool: return not content.ITEM_CATEGORIES.has(kind)):
		return false
	for key: String in ["markup", "buy_rate", "favor_step"]:
		if not (trade.get(key) is float or trade.get(key) is int) or float(trade[key]) < 0.0:
			return false
	return true

## A saved person's 情分, 探查 and dealings, normalized into `into`; false when malformed. Optional:
## saves before them have none.
static func restore_person(saved: Dictionary, into: Dictionary, current_period: int) -> bool:
	var bond_value: Variant = saved.get("bond", 0)
	if not (bond_value is int or bond_value is float) or float(bond_value) < 0.0 or float(bond_value) != floor(float(bond_value)) or float(bond_value) > 100000000.0:
		return false
	if int(bond_value) > 0:
		into["bond"] = int(bond_value)
	var inspected: Variant = saved.get("inspected", false)
	if not inspected is bool:
		return false
	if inspected:
		into["inspected"] = true
	var dealt: Variant = saved.get("deal", {})
	if not dealt is Dictionary:
		return false
	if not dealt.is_empty():
		var at: Variant = dealt.get("period")
		var spent: Variant = dealt.get("spent")
		if not (at is int or at is float) or float(at) != floor(float(at)) or int(at) < 0 or int(at) > current_period or not (spent is int or spent is float) or float(spent) < 0.0 or float(spent) != floor(float(spent)) or not dealt.get("bought") is Array or dealt.bought.any(func(key: Variant) -> bool: return not key is String):
			return false
		if int(at) == current_period:
			into["deal"] = {"period": int(at), "bought": dealt.bought.duplicate(), "spent": int(spent)}
	return true
