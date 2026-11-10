extends RefCounted
## 功法残页 (docs/PLAYABILITY_PLAN_20261110.md, batch 1; rules.fragments {"need", "chance", "prefix"}):
## a human foe fights by one of the 流派 (its own `flow`, else the school of its element by
## combat_flows.json `flows.npc.by_element`), and beating one may leave a page of that school
## (the item `prefix` + flow). `need` pages of one school join at once into a 玉简 of it: the first of
## the school's arts the player neither knows nor carries, then its 心法, else its first art again.
## 巢穴首领 (batch 2): an enemy with a `lair` {"days", "first": {"tier", "stones"}} holds a den at a spot
## (its `battle:` action). Beaten, the den stands empty for `days` (world.lairs {enemy: day beaten}) until
## another takes it; the first win of a journey also leaves `first`: stones and a 玉简 of that tier.
## Operates on a Session; drawn on the world stream.

static func rule(s) -> Dictionary:
	return s.content.rules.get("fragments", {})

## The school an enemy's pages belong to, or "" (a beast, or a human whose element has no school).
static func school(content, enemy: Dictionary) -> String:
	if not bool(enemy.get("human", false)):
		return ""
	var flows: Dictionary = content.combat_flow_data.get("flows", {})
	var flow := str(enemy.get("flow", flows.get("npc", {}).get("by_element", {}).get(str(enemy.get("element", "")), "")))
	return flow if flows.get("schools", {}).has(flow) else ""

static func page(s, flow: String) -> String:
	return str(rule(s).get("prefix", "")) + flow

## What beating `enemy` leaves of its school: the texts to add to the outcome.
static func after_win(s, enemy: Dictionary) -> Array[String]:
	var texts: Array[String] = []
	var flow := school(s.content, enemy)
	if rule(s).is_empty() or flow.is_empty() or not s.content.items.has(page(s, flow)):
		return texts
	if s.world_rng.randf() >= float(rule(s).chance):
		return texts
	s.add_item(page(s, flow), 1)
	texts.append(s.log_event("fragment_found", {"item": page(s, flow), "count": s.item_count(page(s, flow)), "need": int(rule(s).need)}))
	if s.item_count(page(s, flow)) >= int(rule(s).need):
		s.remove_item(page(s, flow), int(rule(s).need))
		var slip := "j:" + next_art(s, flow)
		s.add_item(slip, 1)
		texts.append(s.log_event("fragment_whole", {"item": slip}))
	return texts

## The art of a school its pages make up next.
static func next_art(s, flow: String) -> String:
	var info: Dictionary = s.content.combat_flow_data.flows.schools[flow]
	var wanted: Array = info.arts.duplicate()
	wanted.append(info.method)
	for id: Variant in wanted:
		if not str(id) in s.player.learned and s.item_count("j:" + str(id)) == 0:
			return str(id)
	return str(info.arts[0])

## Days until a den beaten earlier is held again; 0 when its holder can be faced.
static func lair_wait(s, enemy_id: String) -> int:
	var lair: Dictionary = s.content.enemies.get(enemy_id, {}).get("lair", {})
	var beaten: Dictionary = s.world.get("lairs", {})
	if lair.is_empty() or not beaten.has(enemy_id):
		return 0
	return maxi(0, int(beaten[enemy_id]) + int(lair.days) - int(s.world.day))

## Why a den's holder cannot be faced now, or "".
static func lair_block(s, enemy_id: String) -> String:
	var wait := lair_wait(s, enemy_id)
	if wait <= 0:
		return ""
	return "%s的巢穴还空着，约 %s后才会有新的占了它。" % [s.content.enemies[enemy_id].name, s.Calendar.duration_text(wait)]

## A den's holder beaten: the den empties, and the first time its hoard is taken. Returns the texts.
static func lair_won(s, enemy_id: String) -> Array[String]:
	var texts: Array[String] = []
	var lair: Dictionary = s.content.enemies[enemy_id].get("lair", {})
	if lair.is_empty():
		return texts
	var beaten: Dictionary = s.world.get("lairs", {})
	var first: bool = not beaten.has(enemy_id)
	beaten[enemy_id] = int(s.world.day)
	s.world["lairs"] = beaten
	if first:
		var gift: Dictionary = lair.get("first", {})
		var slip: String = "j:" + s.Arsenal.generate_technique(s.content, s.world_rng, int(gift.tier))
		s.add_item(slip, 1)
		s.player.stones = int(s.player.stones) + int(gift.get("stones", 0))
		texts.append(s.log_event("lair_first", {"enemy": enemy_id, "item": slip, "stones": int(gift.get("stones", 0))}, true))
	else:
		texts.append(s.log_event("lair_again", {"enemy": enemy_id}))
	return texts

## world.lairs from a save, normalized, or null when malformed.
static func valid_lairs(content, saved: Variant, day: int) -> Variant:
	if not saved is Dictionary:
		return null
	var result := {}
	for enemy_id: Variant in saved:
		var beaten: Variant = saved[enemy_id]
		if not enemy_id is String or not content.enemies.get(enemy_id, {}).has("lair") or not (beaten is int or beaten is float) or float(beaten) != floor(float(beaten)) or float(beaten) < 0.0 or float(beaten) > float(day):
			return null
		result[enemy_id] = int(beaten)
	return result
