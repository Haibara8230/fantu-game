extends RefCounted
## 重点人物活起来 (docs/MCS_ROADMAP_20261028.md, batch 3): generated people cultivate by what they do,
## not by their age. Rules only — functions of the content, the world seed, a life (population.gd) and a
## state; people.gd keeps who is near and the saved states (world.lives).
##
## A life's 起点: those already living when the world began (or when a journey from before these rules
## was loaded: `origin`) stand where the old age-based rule puts them that day; newcomers start at 炼气
## with nothing.
##
## Far (nobody watching): a projection, worked out once from a starting state — when they will be ready,
## when they come by the 筑基丹 or a 天材地宝, each attempt and its outcome, and when they die. Each
## attempt is one draw, so a whole life costs a handful of them.
##
## Near (data `lives.near`): one action at a time, lasting whole months — 闭关 for seasons, a wound for
## months — its outcome settled when it ends. Who is near is decided again at each year's start; for one
## who then leaves, the action under way ends there, its outcome counted for the months it ran. The state holds the realm, xp, stones, a few real items, herbs, the failures learned
## from, what they are doing and until when, what they lack, and one memory; what the player handed them
## to use (`gift`: the item, and their realm and failures then, until it is used) and the 宝物 they wear
## that the player sold or gave them (`gear`: slot -> id, over the ones their realm brings).
##
## Every draw is seeded by the world seed, the person and the day, so long and short spans agree.
const Population = preload("res://scripts/core/population.gd")
const Talents = preload("res://scripts/core/talents.gd")
const Calendar = preload("res://scripts/core/calendar.gd")
const MONTH := 30
const YEAR := 360

static func rules(content) -> Dictionary:
	return content.population_data.lives

## The first day of the month after `day`'s (or `day` itself when it begins one).
static func month_start(day: int) -> int:
	return day if posmod(day, MONTH) == 0 else day - posmod(day, MONTH) + MONTH

# --- What a life brings ----------------------------------------------------------------

## Fixed traits of a life the rules use, kept on the life: 资质 grade, the share of the realm's years
## they get, the day of an accident ahead (or -1), and the lifespan their talents add.
static func traits(content, world_seed: int, life: Dictionary, shaped: bool) -> Dictionary:
	if life.has("_traits"):
		return life._traits
	var data := rules(content)
	var mods := Talents.sum(content, life.get("talents", []) + life.get("flaws", []))
	var grade := Talents.aptitude(content, Talents.score(content, Talents.speed_score(content, int(life.speed)), life.get("talents", []) + life.get("flaws", [])))
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([world_seed, life.id, "lives"])
	var share := rng.randf_range(float(content.population_data.life.lifespan_share[0]), float(content.population_data.life.lifespan_share[1]))
	var accident := -1
	if rng.randf() < float(content.population_data.life.accident_chance):
		accident = int(life.birth) + rng.randi_range(int(data.accident_age[0]), int(data.accident_age[1])) * YEAR + rng.randi_range(0, YEAR - 1)
	var result := {
		"grade": int(grade.index), "share": share, "accident": accident,
		"lifespan": int(mods.get("lifespan", 0)) if shaped else 0, "breakthrough": float(mods.get("breakthrough", 0)) / 100.0 if shaped else 0.0,
	}
	life["_traits"] = result
	return result

## The day a life ends of age at a realm. One already living at the origin keeps at least the years the
## old rule gave them.
static func natural_end(content, world_seed: int, life: Dictionary, realm: int, shaped: bool, origin: int) -> int:
	var held := traits(content, world_seed, life, shaped)
	var years := maxi(int(content.population_data.life.start_age[1]) + 10, int(content.realm(realm).lifespan_years) + int(held.lifespan))
	var end := int(life.birth) + int(round(float(years) * float(held.share) * YEAR))
	if int(life.appear) < origin:
		end = maxi(end, int(life.death_old))
	if int(held.accident) >= 0 and int(held.accident) > int(life.appear):
		end = mini(end, int(held.accident))
	return end

## A 化神's 天劫 (batch 6): the day it falls, some centuries after `reached` (the day 化神 was entered),
## and how it goes: {"day", "cause": "ascended" | "tribulation"}.
static func ascent(content, world_seed: int, life: Dictionary, reached: int) -> Dictionary:
	var rule: Dictionary = rules(content).ascent
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([world_seed, life.id, "ascent", reached])
	var day := reached + rng.randi_range(int(rule.years[0]), int(rule.years[1])) * YEAR
	return {"day": day, "cause": "ascended" if rng.randf() < float(rule.chance) else "tribulation"}

## The day the top realm (化神) was entered, by a state's steps ([[day, realm], ...]), or -1.
static func deity_day(content, steps: Array) -> int:
	for step: Array in steps:
		if int(step[1]) >= int(rules(content).cap_realm):
			return int(step[0])
	return -1

## The day a life at `realm` ends, its 天劫 counted for a 化神 (entered on `reached`), with its cause.
static func end_at(content, world_seed: int, life: Dictionary, realm: int, shaped: bool, origin: int, reached: int) -> Dictionary:
	var end := natural_end(content, world_seed, life, realm, shaped, origin)
	if realm >= int(rules(content).cap_realm) and reached >= 0:
		var falls := ascent(content, world_seed, life, reached)
		if int(falls.day) < end:
			return falls
	return {"day": end, "cause": "age"}

## Xp to the next realm, or a number never reached at the cap.
static func need_xp(content, realm: int) -> int:
	if realm >= int(rules(content).cap_realm) or realm + 1 >= content.realms.size():
		return 1 << 40
	return int(content.realm(realm).breakthrough.xp)

## Xp a year at full effort.
static func yearly(content, life: Dictionary, realm: int) -> float:
	return float(life.speed) * float(rules(content).pace[mini(realm, rules(content).pace.size() - 1)])

## Whether a life can try for the realm above at all: odds of nothing for its 资质 mean never (元婴 to
## 化神 asks a 道 at 大道已成, which only the best 资质 reach: batch 6).
static func can_rise(content, world_seed: int, life: Dictionary, realm: int, shaped: bool) -> bool:
	var data := rules(content)
	return realm < data.odds.size() and float(data.odds[realm][int(traits(content, world_seed, life, shaped).grade)]) > 0.0

## The odds of an attempt from `realm`.
static func odds(content, world_seed: int, life: Dictionary, realm: int, lessons: int, treasure: bool, shaped: bool) -> float:
	var data := rules(content)
	var held := traits(content, world_seed, life, shaped)
	var chance := float(data.odds[realm][int(held.grade)]) + float(data.lesson) * lessons + float(held.breakthrough)
	if treasure:
		chance += float(_treasure_bonus(content, realm + 1)) / 100.0 * float(data.treasure_scale)
	return clampf(chance, 0.01, 0.95)

## The 天材地宝 that helps a breakthrough to `target` (the cheapest of them), or "".
static func treasure_for(content, target: int) -> String:
	return content.breakthrough_treasure(target)

static func _treasure_bonus(content, target: int) -> int:
	var item_id := treasure_for(content, target)
	return 0 if item_id.is_empty() else int(content.items[item_id].breakthrough.get("bonus", 0))

## The pill a breakthrough from `realm` asks (筑基丹), or "".
static func pill_for(content, realm: int) -> String:
	return str(content.realm(realm).get("breakthrough", {}).get("pill", ""))

# --- Where a life starts -------------------------------------------------------------

## The state a life starts from: at the origin by the old rule for those already living then, else at
## their arrival with nothing.
static func start(content, life: Dictionary, origin: int) -> Dictionary:
	if int(life.appear) < origin:
		var now: Dictionary = Population.standing(content, life, origin)
		var xp := mini(maxi(0, int(now.age) - int(content.population_data.life.start_age[0])) * int(life.speed), need_xp(content, 0) - 1)
		if int(now.realm) == 1:
			xp = maxi(0, int(now.age) - int(life.foundation_age)) * int(life.speed)
		return {"day": origin, "realm": int(now.realm), "xp": xp, "lessons": 0}
	return {"day": int(life.appear), "realm": 0, "xp": 0, "lessons": 0}

# --- Far: a projection -----------------------------------------------------------------

## A life worked out from a starting state {"day", "realm", "xp", "lessons"}: its segments (each a day
## from which the realm and xp hold, xp then growing at the far pace), its death and its cause.
static func project(content, world_seed: int, life: Dictionary, from: Dictionary, shaped: bool, origin: int) -> Dictionary:
	var data := rules(content)
	var day := int(from.day)
	var realm := int(from.realm)
	var xp := float(from.xp)
	var lessons := int(from.get("lessons", 0))
	# The day 化神 was entered, when starting from it (a state taken up near, people.gd).
	var reached := int(from.get("reached", day))
	var segments: Array = [{"day": day, "realm": realm, "xp": int(xp)}]
	var attempt := 0
	while true:
		var end := natural_end(content, world_seed, life, realm, shaped, origin)
		var need := need_xp(content, realm)
		var pace := yearly(content, life, realm) * float(data.far_pace)
		if need >= 1 << 40 or pace <= 0.0 or not can_rise(content, world_seed, life, realm, shaped):
			var closing := end_at(content, world_seed, life, realm, shaped, origin, reached)
			return {"segments": segments, "death": int(closing.day), "cause": str(closing.cause)}
		var rng := RandomNumberGenerator.new()
		rng.seed = hash([world_seed, life.id, "far", realm, attempt, day])
		attempt += 1
		var ready := day + int(ceil(maxf(0.0, float(need) - xp) / pace * YEAR))
		var pill := pill_for(content, realm)
		if not pill.is_empty():
			ready = maxi(ready, day + rng.randi_range(int(data.pill_years[0]), int(data.pill_years[1])) * YEAR)
		ready = month_start(ready)
		if ready >= end:
			return {"segments": segments, "death": end, "cause": "age"}
		var treasure := realm > 0 and rng.randf() < float(data.treasure_chance)
		if rng.randf() < odds(content, world_seed, life, realm, lessons, treasure, shaped):
			realm += 1
			xp = 0.0
			day = ready
			reached = ready
			segments.append({"day": day, "realm": realm, "xp": 0})
			continue
		lessons += 1
		if rng.randf() < float(data.fail_death[realm]):
			return {"segments": segments, "death": ready, "cause": "breakthrough"}
		day = ready + rng.randi_range(int(data.injury_months[0]), int(data.injury_months[1])) * MONTH
		xp = float(need) * float(data.fail_xp)
		segments.append({"day": day, "realm": realm, "xp": int(xp), "lessons": lessons})
	return {}

## Realm, xp and the failures learned from on `day` by a projection.
static func at(content, life: Dictionary, projection: Dictionary, day: int) -> Dictionary:
	var held: Dictionary = projection.segments[0]
	var lessons := 0
	for segment: Dictionary in projection.segments:
		if int(segment.day) > day:
			break
		held = segment
		lessons = int(segment.get("lessons", lessons))
	var grown := int(float(maxi(0, day - int(held.day))) / YEAR * yearly(content, life, int(held.realm)) * float(rules(content).far_pace))
	return {"realm": int(held.realm), "xp": mini(int(held.xp) + grown, maxi(0, need_xp(content, int(held.realm)) - 1)), "lessons": lessons}

## The breakthroughs of a projection up to `day`: [[day, realm], ...].
static func milestones(projection: Dictionary, day: int) -> Array:
	var result: Array = []
	var realm := int(projection.segments[0].realm)
	for segment: Dictionary in projection.segments:
		if int(segment.day) > day:
			break
		if int(segment.realm) > realm:
			result.append([int(segment.day), int(segment.realm)])
		realm = int(segment.realm)
	return result

# --- Near: one action at a time -----------------------------------------------------------

## A near state taken up on `day` from where a projection (or an earlier state) left them.
static func taken_up(content, world_seed: int, life: Dictionary, standing: Dictionary, day: int, steps: Array) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([world_seed, life.id, "purse", day])
	var data := rules(content)
	var stones := rng.randi_range(int(data.stones[0]), int(data.stones[1])) * (int(standing.realm) + 1) * 3
	# Now and then one from 筑基 on carries a 双修秘术 (batch 7, courtship.gd): to be traded for or taken.
	var items := {}
	if int(standing.realm) >= 1 and rng.randf() < float(data.near.get("dual_art_chance", 0.0)):
		var slips: Array = content.bonds_data.companion.arts.values().map(func(art: Dictionary) -> String: return str(art.item))
		slips.sort()
		items[slips[rng.randi_range(0, slips.size() - 1)]] = 1
	return {
		"day": day, "realm": int(standing.realm), "xp": int(standing.xp), "lessons": int(standing.get("lessons", 0)),
		"stones": stones, "items": items, "herbs": 0,
		"doing": "", "since": day, "until": month_start(day), "hurt_until": -1, "need": "", "memory": "", "died": -1, "cause": "",
		"steps": steps.duplicate(true), "gift": {}, "gear": {},
	}

## What they lack for the next realm: the pill for 筑基, else the realm's 天材地宝 (wanted, not needed).
static func lacking(content, state: Dictionary) -> String:
	if int(state.xp) < need_xp(content, int(state.realm)):
		return ""
	var pill := pill_for(content, int(state.realm))
	if not pill.is_empty():
		return "" if int(state.items.get(pill, 0)) > 0 else pill
	var treasure := treasure_for(content, int(state.realm) + 1)
	return "" if treasure.is_empty() or int(state.items.get(treasure, 0)) > 0 else treasure

## What a thing costs among people: their own table (`near.prices`, the batch 3 calibration), else what
## shops pay for it.
static func price(content, item_id: String) -> int:
	var own: Dictionary = rules(content).near.get("prices", {})
	if own.has(item_id):
		return int(own[item_id])
	return int(content.items.get(item_id, {}).get("price", 0))

## What they keep in hand for what comes next: the price of the pill or 天材地宝 the next realm asks.
static func reserve(content, state: Dictionary) -> int:
	var pill := pill_for(content, int(state.realm))
	return price(content, pill if not pill.is_empty() else treasure_for(content, int(state.realm) + 1))

## The outcome of the action ending at state.until, applied; the state is then as of that day. What they
## sold or bought at a market goes into `sales` (market.gd turns it into the market's own changes):
## {"herbs": count, "day"} for herbs sold, {"stock": stones, "day"} for a thing bought off the stock.
static func resolve(content, world_seed: int, life: Dictionary, state: Dictionary, shaped: bool, sales: Array = []) -> void:
	var data := rules(content)
	var actions: Dictionary = data.near.actions
	var day := int(state.until)
	var months := maxi(1, (day - int(state.since)) / MONTH)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([world_seed, life.id, "near", day])
	var pace := yearly(content, life, int(state.realm)) / 12.0
	var items: Dictionary = state.items
	var cap := maxi(0, need_xp(content, int(state.realm)))
	match str(state.doing):
		"retreat":
			state.xp = mini(cap, int(state.xp) + int(pace * months))
		"gather":
			state.herbs = int(state.herbs) + rng.randi_range(int(actions.gather.herbs[0]), int(actions.gather.herbs[1])) * months
			state.xp = mini(cap, int(state.xp) + int(pace * 0.3 * months))
		"trade":
			var want := str(state.need)
			# What they lack is seldom on a stall: they look until it turns up (see choose) or give up
			# for now; the herbs are sold either way.
			if not want.is_empty() and int(state.stones) >= price(content, want):
				if _search_months(content, world_seed, life, int(state.since)) <= months:
					state.stones = int(state.stones) - price(content, want)
					items[want] = int(items.get(want, 0)) + 1
			else:
				state.stones = int(state.stones) + int(state.herbs) * int(data.near.herb_price)
				if int(state.herbs) > 0:
					sales.append({"herbs": int(state.herbs), "day": day})
				state.herbs = 0
				# Lacking nothing, with stones to spare over what the next realm will ask, they buy one
				# thing off the market's stock (`near.stock`).
				var spend := int(data.near.stock.spend[mini(int(state.realm), data.near.stock.spend.size() - 1)])
				if want.is_empty() and int(state.stones) >= spend + reserve(content, state):
					state.stones = int(state.stones) - spend
					sales.append({"stock": spend, "day": day})
		"alchemy":
			var pill := pill_for(content, int(state.realm))
			if int(state.herbs) >= int(actions.alchemy.herbs) and not pill.is_empty():
				state.herbs = int(state.herbs) - int(actions.alchemy.herbs)
				if rng.randf() < float(actions.alchemy.chance):
					items[pill] = int(items.get(pill, 0)) + 1
		"commission":
			state.stones = int(state.stones) + rng.randi_range(int(actions.commission.stones[0]), int(actions.commission.stones[1])) * (int(state.realm) + 1) * months
		"discuss":
			state.xp = mini(cap, int(state.xp) + int(pace * float(actions.discuss.pace) * months))
		"mijing":
			var roll := rng.randf()
			if roll < float(actions.mijing.death):
				state.died = day
				state.cause = "mijing"
				state.memory = "陨于秘境"
			elif roll < float(actions.mijing.death) + float(actions.mijing.hurt):
				state.hurt_until = day + rng.randi_range(int(data.injury_months[0]), int(data.injury_months[1])) * MONTH
				state.memory = "秘境负伤"
			elif roll < float(actions.mijing.death) + float(actions.mijing.hurt) + float(actions.mijing.treasure):
				# 天材地宝 from 筑基 on, as the far rule has it; before that, herbs.
				var found := treasure_for(content, int(state.realm) + 1) if int(state.realm) > 0 else ""
				if not found.is_empty():
					items[found] = int(items.get(found, 0)) + 1
					state.memory = "秘境得宝"
				else:
					state.herbs = int(state.herbs) + rng.randi_range(int(actions.gather.herbs[0]), int(actions.gather.herbs[1])) * 2
			elif int(state.realm) >= 2 and roll < float(actions.mijing.death) + float(actions.mijing.hurt) + float(actions.mijing.treasure) + float(actions.mijing.rare):
				# From 金丹 on, now and then one of the fourth-grade herbs 属性丹 call for, carried home.
				var rare := rare_herbs(content)
				if not rare.is_empty():
					var herb: String = rare[rng.randi_range(0, rare.size() - 1)]
					items[herb] = int(items.get(herb, 0)) + 1
		"breakthrough":
			_attempt(content, world_seed, life, state, rng, shaped)
	state.day = day
	state.since = day
	state.doing = ""

## The fourth-grade herbs, cheapest first.
static func rare_herbs(content) -> Array[String]:
	var result: Array[String] = []
	for herb_id: String in content.herbs_by_value():
		if int(content.items[herb_id].get("tier", 0)) >= 4:
			result.append(herb_id)
	return result

static func _attempt(content, world_seed: int, life: Dictionary, state: Dictionary, rng: RandomNumberGenerator, shaped: bool) -> void:
	var data := rules(content)
	var realm := int(state.realm)
	var items: Dictionary = state.items
	var pill := pill_for(content, realm)
	if not pill.is_empty():
		if int(items.get(pill, 0)) <= 0:
			return
		items[pill] = int(items[pill]) - 1
	var treasure := treasure_for(content, realm + 1)
	var with_treasure := not treasure.is_empty() and int(items.get(treasure, 0)) > 0
	if with_treasure:
		items[treasure] = int(items[treasure]) - 1
	for item_id: String in items.keys():
		if int(items[item_id]) <= 0:
			items.erase(item_id)
	if rng.randf() < odds(content, world_seed, life, realm, int(state.lessons), with_treasure, shaped):
		state.realm = realm + 1
		state.xp = 0
		state.steps.append([int(state.until), realm + 1])
		state.memory = "突破%s" % content.realm(realm + 1).name
		return
	state.lessons = int(state.lessons) + 1
	state.xp = int(float(state.xp) * float(data.fail_xp))
	state.hurt_until = int(state.until) + rng.randi_range(int(data.injury_months[0]), int(data.injury_months[1])) * MONTH
	state.memory = "冲关失利"
	if rng.randf() < float(data.fail_death[realm]):
		state.died = int(state.until)
		state.cause = "breakthrough"
		state.memory = "冲关身陨"

## Chooses what they do from state.day (from the next month's start, when taken up within one), and until
## when (whole months).
static func choose(content, world_seed: int, life: Dictionary, state: Dictionary, shaped: bool = true) -> void:
	var data := rules(content)
	var actions: Dictionary = data.near.actions
	# Taken up within a month, they begin with the next one.
	var day := month_start(int(state.day))
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([world_seed, life.id, "choose", day])
	state.need = lacking(content, state)
	var ready := int(state.xp) >= need_xp(content, int(state.realm)) and can_rise(content, world_seed, life, int(state.realm), shaped)
	var chosen := ""
	var months := 1
	if int(state.hurt_until) > day:
		chosen = "heal"
		var heal := str(data.near.heal_item)
		var left := (int(state.hurt_until) - day + MONTH - 1) / MONTH
		if int(state.items.get(heal, 0)) > 0:
			state.items[heal] = int(state.items[heal]) - 1
			if int(state.items[heal]) <= 0:
				state.items.erase(heal)
			left = (left + 1) / 2
		months = maxi(1, left)
	elif ready and (str(state.need).is_empty() or (pill_for(content, int(state.realm)).is_empty() and rng.randf() < float(data.near.impatience))):
		chosen = "breakthrough"
	else:
		chosen = _pick(content, state, ready, rng, float(data.near.noise))
		months = rng.randi_range(int(actions[chosen].months[0]), int(actions[chosen].months[1]))
		# Looking for what they lack, with the stones for it: one search, as long as it takes to find
		# (each month `found`), up to `search_months`.
		if chosen == "trade" and not str(state.need).is_empty() and int(state.stones) >= price(content, str(state.need)):
			months = mini(_search_months(content, world_seed, life, day), int(actions.trade.search_months))
		if chosen == "retreat":
			var monthly := yearly(content, life, int(state.realm)) / 12.0
			months = clampi(int(ceil(float(need_xp(content, int(state.realm)) - int(state.xp)) / maxf(1.0, monthly))), 1, months)
	state.doing = chosen
	state.since = day
	state.until = day + months * MONTH

## How many months a search begun on `day` takes to find what is lacking: each month `found`, drawn
## at once.
static func _search_months(content, world_seed: int, life: Dictionary, day: int) -> int:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([world_seed, life.id, "search", day])
	var found := float(rules(content).near.actions.trade.found)
	return 1 + int(floor(log(1.0 - rng.randf()) / log(1.0 - found)))

## The action with the best score, each score its base (data) plus a draw of `noise`: 闭关 unless ready;
## what they lack sends them gathering (the pill's herbs), to the market when they can pay, to 炼丹 with
## the herbs in hand, to work for stones when they cannot, and to the 秘境 for a 天材地宝; herbs in hand
## draw them to sell. The order of the draws is fixed: 闭关, 采药, 坊市, 炼丹, 委托, 论道, 秘境.
static func _pick(content, state: Dictionary, ready: bool, rng: RandomNumberGenerator, noise: float) -> String:
	var actions: Dictionary = rules(content).near.actions
	var want := str(state.need)
	var pill := pill_for(content, int(state.realm))
	var wants_pill := not want.is_empty() and want == pill
	var can_pay := not want.is_empty() and int(state.stones) >= price(content, want)
	var herbs := int(state.herbs)
	var scores := [
		0.1 if ready else float(actions.retreat.score),
		float(actions.gather.score) + (0.4 if wants_pill else 0.0),
		1.2 if can_pay else float(actions.trade.score) + 0.05 * float(herbs),
		0.9 if wants_pill and herbs >= int(actions.alchemy.herbs) else float(actions.alchemy.score),
		0.7 if not want.is_empty() and not can_pay else float(actions.commission.score),
		float(actions.discuss.score),
		0.6 if not want.is_empty() and not wants_pill else float(actions.mijing.score),
	]
	var best := -1.0
	var chosen := 0
	for index: int in scores.size():
		var score: float = scores[index] + rng.randf() * noise
		if score > best:
			best = score
			chosen = index
	return ["retreat", "gather", "trade", "alchemy", "commission", "discuss", "mijing"][chosen]

## Settles a near state through `to_day`: each action ending by then resolved and the next chosen, except
## at a year's start not yet decided (who is near), where it waits. Stops at death.
static func settle(content, world_seed: int, life: Dictionary, state: Dictionary, to_day: int, decided_year: int, shaped: bool, origin: int, sales: Array = []) -> void:
	var end := int(end_at(content, world_seed, life, int(state.realm), shaped, origin, deity_day(content, state.steps)).day)
	while int(state.died) < 0:
		if not str(state.doing).is_empty():
			if int(state.until) > to_day or int(state.until) >= end:
				return
			var realm := int(state.realm)
			resolve(content, world_seed, life, state, shaped, sales)
			if int(state.realm) != realm:
				end = int(end_at(content, world_seed, life, int(state.realm), shaped, origin, deity_day(content, state.steps)).day)
			continue
		if int(state.day) > to_day or int(state.day) >= end:
			return
		if Calendar.year(int(state.day)) > decided_year:
			return
		choose(content, world_seed, life, state, shaped)

## Ends the action under way on `day` (a month's start), its outcome counted for the months it ran: for
## one who stops being near, so a projection can go on from there.
static func cut(content, world_seed: int, life: Dictionary, state: Dictionary, day: int, shaped: bool, sales: Array = []) -> void:
	if str(state.doing).is_empty() or int(state.until) <= day:
		return
	state.until = maxi(day, int(state.since) + MONTH)
	resolve(content, world_seed, life, state, shaped, sales)

## The day a near state ends: its recorded death, else age (or an accident) at its realm.
static func near_death(content, world_seed: int, life: Dictionary, state: Dictionary, shaped: bool, origin: int) -> int:
	if int(state.died) >= 0:
		return int(state.died)
	return int(end_at(content, world_seed, life, int(state.realm), shaped, origin, deity_day(content, state.steps)).day)

## How a near state ends when nothing has killed it yet: of age, or in a 化神's 天劫.
static func near_cause(content, world_seed: int, life: Dictionary, state: Dictionary, shaped: bool, origin: int) -> String:
	return str(end_at(content, world_seed, life, int(state.realm), shaped, origin, deity_day(content, state.steps)).cause)

# --- Saves ---------------------------------------------------------------------------

## world.lives from a save, checked and made whole, or null when anything in it is wrong. A save without
## it (a journey from before these rules) starts them on its own day.
static func valid_world(content, saved: Variant, day: int) -> Variant:
	if saved == null:
		return {"origin": day, "year": -1, "near": {}, "people": {}}
	if not saved is Dictionary or not _whole(saved.get("origin")) or not _whole(saved.get("year")) or int(saved.year) < -1 or not saved.get("people") is Dictionary:
		return null
	var near: Variant = saved.get("near")
	if near is Dictionary:
		near = near.keys()
	if not near is Array:
		return null
	var people := {}
	for person_id: Variant in saved.people:
		var state: Variant = _valid_state(content, person_id, saved.people[person_id])
		if state == null:
			return null
		people[person_id] = state
	var kept := {}
	for person_id: Variant in near:
		if not person_id is String or not people.has(person_id):
			return null
		kept[person_id] = true
	return {"origin": int(saved.origin), "year": int(saved.year), "near": kept, "people": people}

static func _valid_state(content, person_id: Variant, state: Variant) -> Variant:
	if not person_id is String or not _generated_id(content, person_id) or not state is Dictionary:
		return null
	for key: String in ["day", "since", "until", "hurt_until", "died"]:
		if not _whole(state.get(key)):
			return null
	for key: String in ["realm", "xp", "lessons", "stones", "herbs"]:
		if not _whole(state.get(key)) or int(state[key]) < 0:
			return null
	if int(state.realm) > int(rules(content).cap_realm) or int(state.died) < -1:
		return null
	var doing: Variant = state.get("doing")
	if not doing is String or (not doing.is_empty() and not rules(content).near.actions.has(doing)):
		return null
	for key: String in ["need", "memory", "cause"]:
		if not state.get(key) is String:
			return null
	if not str(state.need).is_empty() and content.item(str(state.need)).is_empty():
		return null
	var items: Variant = state.get("items")
	if not items is Dictionary:
		return null
	var held := {}
	for item_id: Variant in items:
		if not item_id is String or content.item(item_id).is_empty() or not _whole(items[item_id]) or int(items[item_id]) <= 0:
			return null
		held[item_id] = int(items[item_id])
	var steps: Variant = state.get("steps")
	if not steps is Array:
		return null
	var kept_steps: Array = []
	for step: Variant in steps:
		if not step is Array or step.size() != 2 or not _whole(step[0]) or not _whole(step[1]) or int(step[1]) < 1 or int(step[1]) > int(rules(content).cap_realm):
			return null
		kept_steps.append([int(step[0]), int(step[1])])
	# What the player handed them to use, and the 宝物 they wear (optional: states from before these).
	var gift: Variant = state.get("gift", {})
	if not gift is Dictionary or (not gift.is_empty() and (content.item(str(gift.get("item", ""))).is_empty() or not _whole(gift.get("realm")) or not _whole(gift.get("lessons")))):
		return null
	var gear: Variant = state.get("gear", {})
	if not gear is Dictionary:
		return null
	var worn := {}
	for slot: Variant in gear:
		var piece: Dictionary = content.equipment(str(gear[slot])) if gear[slot] is String else {}
		if not slot is String or piece.is_empty() or str(piece.get("slot", "")) != slot:
			return null
		worn[slot] = str(gear[slot])
	var result := {"items": held, "steps": kept_steps, "doing": str(doing), "need": str(state.need), "memory": str(state.memory), "cause": str(state.cause), "gear": worn,
		"gift": {} if gift.is_empty() else {"item": str(gift.item), "realm": int(gift.realm), "lessons": int(gift.lessons)}}
	for key: String in ["day", "since", "until", "hurt_until", "died", "realm", "xp", "lessons", "stones", "herbs"]:
		result[key] = int(state[key])
	return result

static func _generated_id(content, person_id: String) -> bool:
	var parts := person_id.split(":")
	return parts.size() == 3 and parts[0] == "g" and parts[1].is_valid_int() and parts[2].is_valid_int() and int(parts[1]) >= 0 and int(parts[2]) >= 0 and int(parts[1]) < int(content.population_data.world_total)

static func _whole(value: Variant) -> bool:
	return (value is int) or (value is float and is_equal_approx(value, round(value)))
