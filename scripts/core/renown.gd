extends RefCounted
## 名声 and 凶人榜, after 觅长生's 声望 and 悬赏. Operates on a Session; the numbers live in
## data/renown.json. One 名声 for all 天南 (world.renown = {"value", "since", "hunted", "hunter_day"}),
## -`most`..`most`, drifting back toward nothing by `drift.step` every `drift.days`.
## - Deeds move it (`deeds`): commissions, helping people, outlaws taken or let go raise it; threats,
##   robbery and murder (威胁, 劫杀 a person), betraying one's sect, 销赃 and 雇凶 at the 鬼市 lower it.
## - Its tiers (`tiers`) make shops dearer (`price`, a percentage) for the ill-famed and commissions pay
##   more (`reward`) for the well-known.
## - Below `bounty.from` a price is put on the player's head (`per_point` stones a point below): the
##   凶人榜. While it is worth more than the risk (`risk` for each hunter already beaten), a road leg
##   may bring a hunter (`bounty_hunter` in data/events.json), once in `every_days`: a 死斗, paid off
##   for a share of the bounty, or slipped. A hunter beaten leaves their purse (`loot_share`).
## - 威胁: the stronger in standing usually makes a person hand over a good they carry (rapport.gd);
##   劫杀: a 死斗 with them, which won takes all they carry and their silver, and they are seen no more.
## No UI, filesystem or saves; draws only through the session's fortune and world stream.
const Events = preload("res://scripts/core/events.gd")

static func data(s) -> Dictionary:
	return s.content.renown_data

static func _state(s) -> Dictionary:
	var held: Variant = s.world.get("renown", {})
	return held if held is Dictionary else {}

## 名声 today: the value as of `since`, drifted back toward nothing.
static func value(s) -> int:
	var held := _state(s)
	var raw := int(held.get("value", 0))
	var steps := maxi(0, int(s.world.day) - int(held.get("since", s.world.day))) / int(data(s).drift.days) * int(data(s).drift.step)
	if raw > 0:
		return maxi(0, raw - steps)
	return mini(0, raw + steps)

## Moves 名声 by `amount` (a deed), within the bounds.
static func change(s, amount: int) -> void:
	if amount == 0:
		return
	var held := _state(s).duplicate()
	held["value"] = clampi(value(s) + amount, -int(data(s).most), int(data(s).most))
	held["since"] = int(s.world.day)
	s.world["renown"] = held

## A deed of `deeds` done.
static func deed(s, kind: String) -> void:
	change(s, int(data(s).deeds.get(kind, 0)))

static func tier(s) -> Dictionary:
	var found: Dictionary = data(s).tiers[0]
	for entry: Dictionary in data(s).tiers:
		if value(s) >= int(entry.least):
			found = entry
	return found

## Percent shops ask on top, for the ill-famed.
static func price_percent(s) -> int:
	return int(tier(s).get("price", 0))

## Percent commissions pay on top, for the well-known.
static func reward_percent(s) -> int:
	return int(tier(s).get("reward", 0))

# --- 凶人榜 -----------------------------------------------------------------------------------------

## The price on the player's head, 0 for none.
static func bounty(s) -> int:
	var rule: Dictionary = data(s).bounty
	return maxi(0, int(rule.from) - value(s)) * int(rule.per_point)

static func hunted(s) -> int:
	return int(_state(s).get("hunted", 0))

## What hunters have learned it costs: so much for each one beaten.
static func risk(s) -> int:
	return hunted(s) * int(data(s).bounty.risk)

## Whether hunters still come: the bounty worth more than the risk.
static func hunters_come(s) -> bool:
	return bounty(s) > risk(s)

## The hunter for the player's realm.
static func hunter_enemy(s) -> String:
	var hunters: Array = data(s).bounty.hunters
	return str(hunters[clampi(int(s.player.realm), 0, hunters.size() - 1)])

static func pay(s) -> int:
	return maxi(1, int(round(float(bounty(s)) * float(data(s).bounty.pay_share))))

## On a road leg: a hunter may come for the bounty. True when the encounter is pending.
static func ambush(s, route: Dictionary) -> bool:
	var rule: Dictionary = data(s).bounty
	if not hunters_come(s) or int(s.world.day) < int(_state(s).get("hunter_day", -100000)) + int(rule.every_days):
		return false
	if s.content.enemies.get(hunter_enemy(s), {}).is_empty() or s.world_rng.randf() >= float(rule.chance):
		return false
	var held := _state(s).duplicate()
	held["value"] = value(s)
	held["since"] = int(s.world.day)
	held["hunter_day"] = int(s.world.day)
	s.world["renown"] = held
	s.pending_event = {"id": "bounty_hunter", "day": int(s.world.day), "values": {"foe": str(rule.title), "bounty": str(bounty(s)), "pay": str(pay(s))}}
	return true

static func hunter_fight(s) -> void:
	s.Combat.begin_battle(s, hunter_enemy(s), "event")
	s.battle.hunter = true
	s.battle.title = str(data(s).bounty.title)
	s.battle.deadly = true

static func hunter_pay(s) -> void:
	s.player.stones = maxi(0, int(s.player.stones) - pay(s))

## A hunter beaten (combat.gd): one more who did not come back, and their purse.
static func hunter_beaten(s) -> String:
	var held := _state(s).duplicate()
	held["value"] = value(s)
	held["since"] = int(s.world.day)
	held["hunted"] = hunted(s) + 1
	s.world["renown"] = held
	var purse := int(round(float(bounty(s)) * float(data(s).bounty.loot_share)))
	s.player.stones = int(s.player.stones) + purse
	return s.log_event("hunter_beaten", {"stones": purse, "left": "，再来的人会掂量掂量" if not hunters_come(s) else ""})

# --- 威胁 and 劫杀 ------------------------------------------------------------------------------------

## Standing in sub-stages, for who is the stronger.
static func _standing(realm: int, stage: int) -> int:
	return realm * 4 + stage

## The odds a threat works: even standing, half; each sub-stage above or below, `step` more or less.
static func threaten_chance(s, person_id: String) -> float:
	var rule: Dictionary = data(s).threaten
	var theirs: Array = s.Bonds.standing(s, person_id)
	var gap := _standing(int(s.player.realm), int(s.player.stage)) - (_standing(int(theirs[0]), int(theirs[1])) if not theirs.is_empty() else 0)
	return clampf(0.5 + float(rule.step) * float(gap), float(rule.least), float(rule.most))

## Whether someone may be threatened or robbed: a generated person met, here, not of one's own.
static func target_block(s, person_id: String) -> String:
	if not s.is_generated(person_id) or not bool(s.world.people.get(person_id, {}).get("met", false)):
		return "此人你还不认得。"
	if person_id == str(s.world.get("companion", "")) or person_id in s.world.get("sworn", []) or person_id in s.world.get("disciples", []):
		return "对自己人下不了手。"
	return ""

static func threaten(s, person_id: String) -> String:
	var rule: Dictionary = data(s).threaten
	if s.fortune_roll("threaten") < threaten_chance(s, person_id):
		# Their dearest own thing first (people.gd), else the dearest of their wares.
		s.People.bring_near(s, person_id)
		var owned: Array = s.People.belongings(s, person_id)
		var goods: Array = s.Rapport.goods(s, person_id)
		goods.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.price) > int(b.price))
		var taken := ""
		if not owned.is_empty():
			taken = str(owned[0].item)
			s.add_item(taken, 1)
			s.People.take_from(s, person_id, owned[0])
		elif not goods.is_empty():
			taken = str(goods[0].item)
			s.add_item(taken, 1)
			var dealt: Dictionary = s.Rapport.deal(s, person_id)
			dealt.bought.append(str(goods[0].key))
			Events.person(s, person_id)["deal"] = dealt
		Events.apply(s, [{"relation": [person_id, int(rule.favor)]}])
		deed(s, "threaten")
		return s.conclude(s.log_event("threaten_done", {"npc": person_id, "item": taken if not taken.is_empty() else "", "got": ("交出了" + str(s.content.item(taken).name)) if not taken.is_empty() else "身上却没什么可交的"}))
	Events.apply(s, [{"relation": [person_id, int(rule.failed_favor)]}])
	deed(s, "threaten_failed")
	return s.conclude(s.log_event("threaten_failed", {"npc": person_id}))

## 劫杀: a 死斗 with the person (combat.gd context "rob").
static func rob(s, person_id: String) -> String:
	s.begin_spar(person_id)
	s.battle.context = "rob"
	s.battle.deadly = true
	s.battle.title = str(s.person(person_id).name)
	return s.finish(s.log_event("rob_start", {"npc": person_id}))

## A robbery won: all they carried and their silver, and they are seen no more.
static func rob_won(s, person_id: String) -> String:
	var loot := {}
	for good: Dictionary in s.Rapport.goods(s, person_id):
		s.add_item(str(good.item), 1)
		loot[str(good.item)] = int(loot.get(str(good.item), 0)) + 1
	# Everything of their own as well: their things, the 宝物 they wear, every stone (people.gd).
	s.People.bring_near(s, person_id)
	for owned: Dictionary in s.People.belongings(s, person_id):
		for index: int in int(owned.count):
			s.add_item(str(owned.item), 1)
			s.People.take_from(s, person_id, owned)
		loot[str(owned.item)] = int(loot.get(str(owned.item), 0)) + int(owned.count)
	var held: int = s.People.purse_of(s, person_id)
	var stones: int = s.Rapport.purse_left(s, person_id) if held < 0 else held
	s.People.spend_of(s, person_id, stones)
	# They fall by the player's hand (people.gd): mourned already, and what their death leaves follows.
	var after: Array[String] = s.People.slay(s, person_id)
	s.player.stones = int(s.player.stones) + stones
	var progress: Dictionary = Events.person(s, person_id)
	progress["absent_until"] = int(s.world.day) + int(data(s).rob.gone_days)
	Events.apply(s, [{"relation": [person_id, int(data(s).rob.favor)]}])
	deed(s, "rob")
	s.People.obituaries_changed(s)
	return " ".join([s.log_event("rob_done", {"npc": person_id, "stones": stones, "loot": s.loot_code(loot) if not loot.is_empty() else ""})] + after)

# --- Data and saves ---------------------------------------------------------------------------

static func valid_data(content) -> bool:
	var d: Dictionary = content.renown_data
	if not content._whole(d.get("most")) or int(d.most) < 1 or not d.get("drift") is Dictionary or not content._whole(d.drift.get("days")) or int(d.drift.days) < 1 or not content._whole(d.drift.get("step")):
		return false
	if not d.get("tiers") is Array or d.tiers.is_empty():
		return false
	var last := -1000000
	for entry: Variant in d.tiers:
		if not entry is Dictionary or not entry.get("name") is String or not content._signed(entry.get("least")) or int(entry.least) <= last:
			return false
		last = int(entry.least)
	if int(d.tiers[0].least) > -int(d.most):
		return false
	if not d.get("deeds") is Dictionary or d.deeds.values().any(func(amount: Variant) -> bool: return not content._signed(amount)):
		return false
	var b: Variant = d.get("bounty")
	if not b is Dictionary or not content._signed(b.get("from")) or int(b.from) > 0 or not content._whole(b.get("per_point")) or not content._whole(b.get("risk")) or not content._whole(b.get("every_days")) or not b.get("title") is String:
		return false
	if not b.get("hunters") is Array or b.hunters.is_empty() or b.hunters.any(func(enemy_id: Variant) -> bool: return not content.enemies.has(str(enemy_id))):
		return false
	for key: String in ["chance", "pay_share", "loot_share"]:
		if not (b.get(key) is float or b.get(key) is int) or float(b[key]) < 0.0 or float(b[key]) > 1.0:
			return false
	var t: Variant = d.get("threaten")
	if not t is Dictionary or not content._signed(t.get("favor")) or not content._signed(t.get("failed_favor")) or not content._whole(t.get("cooldown_days")):
		return false
	return d.get("rob") is Dictionary and content._signed(d.rob.get("favor")) and content._whole(d.rob.get("gone_days"))

## A saved world.renown, normalized, or null when malformed. Optional: {} for none.
static func valid_state(content, saved: Variant, day: int) -> Variant:
	if not saved is Dictionary:
		return null
	if saved.is_empty():
		return {}
	var held := {}
	for key: String in ["value", "since", "hunted", "hunter_day"]:
		if not saved.has(key):
			continue
		if not content._signed(saved[key]):
			return null
		held[key] = int(saved[key])
	if absi(int(held.get("value", 0))) > int(content.renown_data.most) or int(held.get("since", 0)) > day or int(held.get("since", 0)) < 0 or int(held.get("hunted", 0)) < 0 or int(held.get("hunter_day", 0)) > day:
		return null
	return held
