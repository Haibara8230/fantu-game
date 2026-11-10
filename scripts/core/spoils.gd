extends RefCounted
## 功法残页 (docs/PLAYABILITY_PLAN_20261110.md, batch 1; rules.fragments {"need", "chance", "prefix"}):
## a human foe fights by one of the 流派 (its own `flow`, else the school of its element by
## combat_flows.json `flows.npc.by_element`), and beating one may leave a page of that school
## (the item `prefix` + flow). `need` pages of one school join at once into a 玉简 of it: the first of
## the school's arts the player neither knows nor carries, then its 心法, else its first art again.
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
