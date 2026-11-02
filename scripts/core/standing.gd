extends RefCounted
## 声望余项 (docs/MCS_ROADMAP_20261028.md, batch 7, after 觅长生): what 名声 opens and closes beyond prices
## and bounties (renown.gd). Numbers in data/renown.json `guards`, `secrets`, `raid`.
## - 城卫: at `guards.below` or worse, the five cities let the player in but their shops, inns, boards and
##   auctions turn them away; the 鬼市, 散修盟's branch and its rooms and one's own estate still serve.
##   The guards may be paid to look away for `days`, at a price by how ill-famed.
## - 不传之秘: from `secrets.renown` (a sect's own disciples from `secrets.rank`), each sect once teaches
##   a 玉简 of its element at `secrets.tier`, for `secrets.days`.
## - 劫掠: below `raid.below`, a sect not one's own is stormed — its gate's guard, an elder, then the
##   mountain's array — for a 玉简 and stones, at a heavy price in 名声 and that sect's lasting enmity.
## world.standing: {"bribes": {city: until}, "secrets": [sect], "raided": {sect: day}, "raid": {"sect",
## "at"} while one is under way}. Operates on a Session.
const Calendar = preload("res://scripts/core/calendar.gd")
const Arsenal = preload("res://scripts/core/arsenal.gd")

static func data(s) -> Dictionary:
	return s.content.renown_data

static func state(s) -> Dictionary:
	if not s.world.has("standing"):
		s.world["standing"] = {"bribes": {}, "secrets": [], "raided": {}, "raid": {}}
	return s.world.standing

# --- 城卫 ------------------------------------------------------------------------------------------

## Whether the guards of the city here turn the player away (not bribed).
static func barred(s) -> bool:
	var rule: Dictionary = data(s).guards
	var here := str(s.player.location)
	if not here in rule.cities or s.Renown.value(s) > int(rule.below):
		return false
	return int(state(s).bribes.get(here, -1)) < int(s.world.day)

## Whether a spot still serves the player while barred: the 鬼市, 散修盟's branch and its rooms, one's
## estate.
static func spot_serves(s, spot: Dictionary) -> bool:
	# A sect raided keeps its gate shut but for the recruiting spot (where another raid may begin).
	var sect: String = s.Sect.here(s)
	if not sect.is_empty() and hostile(s, sect) and not "join_sect" in spot.get("actions", []):
		return false
	if not barred(s):
		return true
	var flag := str(spot.get("requires_flag", ""))
	if flag == "league_member" or flag.begins_with("estate_"):
		return true
	return spot.get("actions", []).any(func(action: String) -> bool: return action in data(s).guards.open_actions)

## What paying the guards costs now (by the tier of 名声).
static func bribe_price(s) -> int:
	return int(data(s).guards.price.get(s.Renown.tier(s).name, data(s).guards.price.values().max()))

static func bribe_block(s) -> String:
	var reason: String = s.blocked()
	if not reason.is_empty():
		return reason
	if not barred(s):
		return "城卫并没有拦你。"
	if int(s.player.stones) < bribe_price(s):
		return "灵石不足：打点要 %d 灵石。" % bribe_price(s)
	return ""

## Pays the guards here to look away for `guards.days`.
static func bribe(s) -> String:
	var reason := bribe_block(s)
	if not reason.is_empty():
		return reason
	var price := bribe_price(s)
	s.player.stones = int(s.player.stones) - price
	state(s).bribes[str(s.player.location)] = int(s.world.day) + int(data(s).guards.days)
	return s.conclude(s.log_event("guards_bribed", {"stones": price, "days": int(data(s).guards.days), "location": str(s.player.location)}))

# --- 不传之秘 --------------------------------------------------------------------------------------

static func secret_block(s, sect_id: String) -> String:
	var reason: String = s.blocked()
	if not reason.is_empty():
		return reason
	if s.Sect.here(s) != sect_id:
		return "须到%s山门。" % s.Sect.name_of(s, sect_id)
	if hostile(s, sect_id):
		return "%s恨你入骨，不会传你什么。" % s.Sect.name_of(s, sect_id)
	if sect_id in state(s).secrets:
		return "这一宗的不传之秘已经学过了。"
	var rule: Dictionary = data(s).secrets
	if s.Sect.own_id(s) == sect_id and s.Sect.member(s):
		if int(s.player.get("rank", 0)) < s.Sect.rank_index(s, str(rule.rank)):
			return "本宗的不传之秘只传%s。" % s.Sect.ranks(s)[s.Sect.rank_index(s, str(rule.rank))].name
	elif s.Renown.value(s) < int(rule.renown):
		return "名声到「名满天南」，各宗才肯把不传之秘相授。"
	return ""

## Learns a sect's 不传之秘: the days pass, its 玉简 is had.
static func learn_secret(s, sect_id: String) -> String:
	var reason := secret_block(s, sect_id)
	if not reason.is_empty():
		return reason
	var rule: Dictionary = data(s).secrets
	var passed: Dictionary = s.advance_days(int(rule.days))
	if not s.ended.is_empty():
		return s.conclude("", passed)
	var item := _slip(s, sect_id, int(rule.tier), "secret")
	s.add_item(item, 1)
	state(s).secrets.append(sect_id)
	return s.conclude(s.log_event("secret_taught", {"sect_name": s.Sect.name_of(s, sect_id), "item": item, "days": int(passed.elapsed)}, true), passed)

## A 玉简 of a sect's element at a tier, drawn for the world, the sect and why.
static func _slip(s, sect_id: String, tier: int, why: String) -> String:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([int(s.world.get("seed", 0)), why, sect_id])
	return "j:" + Arsenal.generate_technique(s.content, rng, tier, {"element": str(s.content.sect_data.sects[sect_id].element)})

# --- 劫掠宗门 ----------------------------------------------------------------------------------------

## Whether a sect hates the player for a raid.
static func hostile(s, sect_id: String) -> bool:
	return state(s).raided.has(sect_id)

static func raid_block(s, sect_id: String) -> String:
	var reason: String = s.blocked()
	if not reason.is_empty():
		return reason
	var rule: Dictionary = data(s).raid
	if s.Sect.here(s) != sect_id:
		return "须到%s山门。" % s.Sect.name_of(s, sect_id)
	if s.Sect.member(s) and s.Sect.own_id(s) == sect_id:
		return "不劫自家宗门。"
	if s.Renown.value(s) >= int(rule.below):
		return "名声还没坏到这一步，做不出杀上别家山门的事。"
	var last := int(state(s).raided.get(sect_id, -1))
	if last >= 0 and int(s.world.day) < last + int(rule.cooldown_years) * Calendar.DAYS_PER_YEAR:
		return "%s还在戒备，%d 年内再劫不得。" % [s.Sect.name_of(s, sect_id), (last + int(rule.cooldown_years) * Calendar.DAYS_PER_YEAR - int(s.world.day)) / Calendar.DAYS_PER_YEAR + 1]
	if s.Breakthrough.injured(s):
		return "伤还没好。"
	return ""

## Arriving at the gate of a sect the player raided (journey.gd): its disciples set on them at once (an
## ordinary fight with its gate's guard, by the player's realm). Returns the words, or "".
static func on_arrive(s) -> String:
	var sect: String = s.Sect.here(s)
	if sect.is_empty() or not hostile(s, sect) or not s.battle.is_empty() or not s.pending_event.is_empty():
		return ""
	var rule: Dictionary = data(s).raid
	s.Combat.begin_battle(s, str(rule.guard[clampi(int(s.player.realm), 0, rule.guard.size() - 1)]), "event")
	s.battle.title = "%s弟子" % s.Sect.name_of(s, sect)
	return s.log_event("raid_grudge", {"sect_name": s.Sect.name_of(s, sect)})

## What a raid on a sect would bring and cost, in words: [line] (shown before it begins).
static func raid_terms(s, sect_id: String) -> Array[String]:
	var rule: Dictionary = data(s).raid
	var realm := clampi(int(s.player.realm), 0, rule.guard.size() - 1)
	var tier := int(rule.tiers[1]) if int(s.player.realm) >= 2 else int(rule.tiers[0])
	return [
		"连打三场：%s、%s、守山大阵，中间不得退。" % [s.content.enemies[str(rule.guard[realm])].name, s.content.enemies[str(rule.elder[realm])].name],
		"胜：一门%s的%s玉简与 %d 灵石。" % [s.Sect.name_of(s, sect_id), str(s.content.technique_data.tiers[tier - 1].name), int(rule.stones[clampi(int(s.player.realm), 0, rule.stones.size() - 1)])],
		"代价：名声 %d；%s从此敌视你，不收你、山门不接待；%d 年内劫不得第二回。" % [int(rule.renown), s.Sect.name_of(s, sect_id), int(rule.cooldown_years)],
		"败：负伤 %d 日，名声 %d。" % [int(rule.injury_days), int(rule.lose_renown)],
	]

## Storms a sect's gate: the first of its three fights.
static func raid(s, sect_id: String) -> String:
	var reason := raid_block(s, sect_id)
	if not reason.is_empty():
		return reason
	state(s).raid = {"sect": sect_id, "at": 0}
	var text: String = s.log_event("raid_begun", {"sect_name": s.Sect.name_of(s, sect_id)}, true)
	return s.finish(text + " " + _fight(s))

static func _fight(s) -> String:
	var held: Dictionary = state(s).raid
	var rule: Dictionary = data(s).raid
	var realm := clampi(int(s.player.realm), 0, rule.guard.size() - 1)
	match int(held.at):
		0:
			s.Combat.begin_battle(s, str(rule.guard[realm]), "event")
		1:
			s.Combat.begin_battle(s, str(rule.elder[realm]), "event")
		_:
			s.Combat.begin_tribulation(s, str(rule.array))
			s.battle.title = "守山大阵"
	s.battle.raid = str(held.sect)
	if int(held.at) < 2:
		s.battle.context = "raid"
	return s.log_event("raid_fight", {"at": int(held.at) + 1})

## A fight of the raid over (combat.gd): won, the next comes, and the last takes the spoils and pays the
## price; lost, the raid ends hurt.
static func raid_over(s, won: bool) -> String:
	var held: Dictionary = state(s).raid
	var sect_id := str(held.get("sect", ""))
	var rule: Dictionary = data(s).raid
	if not won:
		state(s).raid = {}
		s.player["injury_until"] = int(s.world.day) + int(rule.injury_days)
		s.player.hp = maxi(1, int(s.player.hp))
		s.Renown.change(s, int(rule.lose_renown))
		return s.finish(s.log_event("raid_lost", {"sect_name": s.Sect.name_of(s, sect_id), "days": int(rule.injury_days)}, true))
	held.at = int(held.at) + 1
	if int(held.at) < 3:
		s.player.hp = maxi(int(s.player.hp), int(s.player.max_hp) / 3)
		return _fight(s)
	state(s).raid = {}
	var tier := int(rule.tiers[1]) if int(s.player.realm) >= 2 else int(rule.tiers[0])
	var item := _slip(s, sect_id, tier, "raid:%d" % int(s.world.day))
	var stones := int(rule.stones[clampi(int(s.player.realm), 0, rule.stones.size() - 1)])
	s.add_item(item, 1)
	s.player.stones = int(s.player.stones) + stones
	state(s).raided[sect_id] = int(s.world.day)
	s.Renown.change(s, int(rule.renown))
	return s.finish(s.log_event("raid_won", {"sect_name": s.Sect.name_of(s, sect_id), "item": item, "stones": stones}, true))

# --- Saves and data ---------------------------------------------------------------------------------

## world.standing from a save, checked and made whole, or null when malformed.
static func valid_state(content, saved: Variant, day: int) -> Variant:
	if not saved is Dictionary:
		return null
	var bribes: Variant = saved.get("bribes", {})
	var secrets: Variant = saved.get("secrets", [])
	var raided: Variant = saved.get("raided", {})
	var raid: Variant = saved.get("raid", {})
	if not bribes is Dictionary or not secrets is Array or not raided is Dictionary or not raid is Dictionary:
		return null
	var result := {"bribes": {}, "secrets": [], "raided": {}, "raid": {}}
	for city: Variant in bribes:
		if not city is String or not _whole(bribes[city]):
			return null
		result.bribes[city] = int(bribes[city])
	for sect: Variant in secrets:
		if not sect is String or not content.sect_data.sects.has(sect):
			return null
		result.secrets.append(sect)
	for sect: Variant in raided:
		if not sect is String or not content.sect_data.sects.has(sect) or not _whole(raided[sect]) or int(raided[sect]) < 0 or int(raided[sect]) > day:
			return null
		result.raided[sect] = int(raided[sect])
	if not raid.is_empty():
		if not content.sect_data.sects.has(str(raid.get("sect", ""))) or not _whole(raid.get("at")) or int(raid.at) < 0 or int(raid.at) > 2:
			return null
		result.raid = {"sect": str(raid.sect), "at": int(raid.at)}
	return result

static func valid_data(content) -> bool:
	var d: Dictionary = content.renown_data
	var guards: Variant = d.get("guards")
	if not guards is Dictionary or not guards.get("cities") is Array or guards.cities.any(func(city: Variant) -> bool: return not content.locations.has(city)) or not _whole(guards.get("below")) or not _whole(guards.get("days")) or int(guards.days) < 1 or not guards.get("price") is Dictionary or guards.price.is_empty() or not guards.get("open_actions") is Array:
		return false
	var secrets: Variant = d.get("secrets")
	if not secrets is Dictionary or not _whole(secrets.get("renown")) or not secrets.get("rank") is String or not _whole(secrets.get("days")) or not _whole(secrets.get("tier")) or int(secrets.tier) < 1 or int(secrets.tier) > content.technique_data.tiers.size():
		return false
	var raid: Variant = d.get("raid")
	if not raid is Dictionary or not _whole(raid.get("below")) or not raid.get("guard") is Array or not raid.get("elder") is Array or raid.guard.is_empty() or raid.elder.is_empty():
		return false
	for enemy: Variant in raid.guard + raid.elder + [raid.get("array", "")]:
		if not content.enemies.has(str(enemy)):
			return false
	return raid.get("tiers") is Array and raid.tiers.size() == 2 and raid.get("stones") is Array and not raid.stones.is_empty() and _whole(raid.get("renown")) and _whole(raid.get("lose_renown")) and _whole(raid.get("injury_days")) and _whole(raid.get("cooldown_years"))

static func _whole(value: Variant) -> bool:
	return (value is int) or (value is float and is_equal_approx(value, round(value)))
