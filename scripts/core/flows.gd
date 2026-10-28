extends RefCounted
## 七条基础流派 apart from 尘沙 (dust_flow.gd): 剑气, 叠焰, 寒霜, 毒缠, 神识 and 气海
## (docs/MCS_ROADMAP_20261028.md, batch 2; data/combat_flows.json `flows`). Their counters sit beside
## 尘/沙 in a duel's `resources` (the player's side) and `foe_resources` (the opponent's): a caster's own
## 剑气, 神念 and 气海 on its side, the 焰, 霜 and 毒 it puts on the other on the other's. An art's `flow`
## names one operation:
##   gain        its own counter grows by `amount`
##   inflict     the other side's grows by `amount`, times the orbs of `per_spent` paid, or times the
##               orbs of `per_hand` left in hand (which go); 霜 that fills freezes the bearer
##   consume     spends `need` up to `most` (0: all) of a counter, its own or the other's (`side`):
##               base + per × spent damage
##   shield_by / heal_by   base + per × the stacks, which stay
##   orbs_scale  damage × (1 + per × orbs left in hand), at most +most
##   spend_orbs  every orb left in hand goes: base + per × count damage
##   cap         its own 气海 grows: the hand keeps that many more orbs this duel (combat.gd hand_cap)
##   hex         spends `need` (one more against a higher realm) to put `status` on the other side;
##               `optional`: cast anyway without it
##   cancel      spends `need` (likewise) to void the other side's most threatening planned move
## A 心法's `flow_hooks` answer the holder's casts (`cast`, `first_cast`) and freezes (`freeze`).
## No scene, UI or random state: combat.gd applies what apply() returns.
const OPERATIONS := ["gain", "inflict", "consume", "shield_by", "heal_by", "orbs_scale", "spend_orbs", "cap", "hex", "cancel"]
const HOOK_EVENTS := ["cast", "first_cast", "freeze"]
const CAP := 1000000

static func data(content) -> Dictionary:
	return content.combat_flow_data.get("flows", {})

## A flow art's own numbers (its damage) grow with the realm as a tier's power would: flows have no tiers.
static func power(content, realm: int) -> float:
	var scale: Array = data(content).get("power", [1.0])
	return float(scale[clampi(realm, 0, scale.size() - 1)])

static func resources(content) -> Dictionary:
	return data(content).get("resources", {})

static func resource(content, id: String) -> Dictionary:
	return resources(content).get(id, {})

## A value by realm (an array) or a plain number.
static func amount(values: Variant, realm: int) -> int:
	if values is Array:
		return int(values[clampi(realm, 0, values.size() - 1)]) if not values.is_empty() else 0
	return int(values) if values is int or values is float else 0

static func counters(battle: Dictionary, enemy: bool) -> Dictionary:
	return battle.get("foe_resources" if enemy else "resources", {})

static func _store(battle: Dictionary, enemy: bool, values: Dictionary) -> void:
	battle["foe_resources" if enemy else "resources"] = values

## Stacks of a counter needed for an art: its `need`, one more when 神念 works on a higher realm.
static func need(art: Dictionary, realm: int, target_realm: int) -> int:
	var rule: Dictionary = art.get("flow", {})
	var wanted := int(rule.get("need", 0))
	if str(rule.get("op", "")) in ["hex", "cancel"] and wanted > 0 and target_realm > realm:
		wanted += 1
	return wanted

## Why an art's flow cannot be cast now, or "". `hand` is the caster's orbs before paying.
static func block(battle: Dictionary, content, art: Dictionary, realm: int, target_realm: int, enemy: bool) -> String:
	var rule: Dictionary = art.get("flow", {})
	if rule.is_empty():
		return ""
	var named := str(resource(content, str(rule.get("resource", ""))).get("name", ""))
	var own := counters(battle, enemy)
	var other := counters(battle, not enemy)
	match str(rule.op):
		"consume":
			var held: Dictionary = own if str(rule.get("side", "own")) == "own" else other
			if int(held.get(str(rule.resource), 0)) < int(rule.get("need", 0)):
				return "需要%s【%s】至少 %d 层。" % ["自身" if str(rule.get("side", "own")) == "own" else "对手身上", named, int(rule.need)]
		"hex", "cancel":
			if not bool(rule.get("optional", false)) and int(own.get(str(rule.resource), 0)) < need(art, realm, target_realm):
				return "需要【%s】至少 %d 层。" % [named, need(art, realm, target_realm)]
			if str(rule.op) == "cancel":
				if enemy:
					return "对手不用此法。"
				if threat(battle) < 0:
					return "对手没有亮出可镇住的招式。"
		"spend_orbs":
			var hand: Array = battle.get("foe_orbs" if enemy else "orbs", [])
			if hand.size() - _orbs_in(art.get("cost", {})) < int(rule.get("need", 1)):
				return "手中灵气不够倾尽：出手后至少要余 %d 颗。" % int(rule.get("need", 1))
		"cap":
			if int(own.get(str(rule.resource), 0)) >= int(resource(content, str(rule.resource)).get("most", 0)):
				return "【%s】已满。" % named
	return ""

static func _orbs_in(cost: Dictionary) -> int:
	var total := 0
	for key: String in cost:
		total += int(cost[key])
	return total

## The planned move of the other side most worth voiding (镇魂): its index in battle.intent, or -1.
static func threat(battle: Dictionary) -> int:
	var best := -1
	var most := 0
	var plan: Array = battle.get("intent", [])
	for index: int in plan.size():
		var entry: Dictionary = plan[index]
		var weight := int(entry.get("max", entry.get("amount", 0)))
		if not (entry.has("art") or entry.has("move") or str(entry.get("kind", "")) == "attack") or weight <= most:
			continue
		best = index
		most = weight
	return best

## Casts an art's flow: the counters change on the battle; what the duel must do besides (damage,
## shield, healing, a scale, statuses, a cancel, orbs discarded, a freeze) comes back.
## `spent` are the orbs it was paid with; the hand is the caster's orbs after paying.
static func apply(battle: Dictionary, content, art: Dictionary, realm: int, target_realm: int, enemy: bool, spent: Array) -> Dictionary:
	var rule: Dictionary = art.get("flow", {})
	if rule.is_empty():
		return {}
	var id := str(rule.get("resource", ""))
	var result := {"op": str(rule.op), "resource": id, "name": str(resource(content, id).get("name", art.get("name", ""))), "moved": 0, "discarded": []}
	var own := counters(battle, enemy).duplicate()
	var hand: Array = battle.get("foe_orbs" if enemy else "orbs", [])
	match str(rule.op):
		"gain":
			var before := int(own.get(id, 0))
			own[id] = mini(_most(content, id), before + amount(rule.amount, realm))
			result.moved = int(own[id]) - before
			_store(battle, enemy, own)
		"inflict":
			var count := amount(rule.amount, realm)
			if rule.has("per_spent"):
				count *= spent.count(str(rule.per_spent))
			if rule.has("per_hand"):
				var element := str(rule.per_hand)
				while element in hand:
					hand.erase(element)
					result.discarded.append(element)
				count *= result.discarded.size()
			var put := add(battle, content, not enemy, id, count)
			result.moved = int(put.added)
			result.froze = bool(put.froze)
		"consume":
			var theirs := str(rule.get("side", "own")) != "own"
			var held: Dictionary = counters(battle, not enemy if theirs else enemy).duplicate()
			var stacks := int(held.get(id, 0))
			var taken := stacks if int(rule.get("most", 0)) <= 0 else mini(stacks, int(rule.most))
			held[id] = stacks - taken
			_store(battle, not enemy if theirs else enemy, held)
			result.moved = taken
			result.damage = amount(rule.base, realm) + amount(rule.per, realm) * taken
		"shield_by", "heal_by":
			var theirs := str(rule.get("side", "own")) != "own"
			var stacks := int(counters(battle, not enemy if theirs else enemy).get(id, 0))
			result.moved = stacks
			result["shield" if str(rule.op) == "shield_by" else "heal"] = amount(rule.base, realm) + amount(rule.per, realm) * stacks
		"orbs_scale":
			result.scale = 1.0 + minf(float(rule.most), float(rule.per) * hand.size())
		"spend_orbs":
			result.discarded = hand.duplicate()
			hand.clear()
			result.moved = result.discarded.size()
			result.damage = amount(rule.base, realm) + amount(rule.per, realm) * int(result.moved)
		"cap":
			var before := int(own.get(id, 0))
			own[id] = mini(_most(content, id), before + int(rule.get("amount", 1)))
			result.moved = int(own[id]) - before
			_store(battle, enemy, own)
		"hex", "cancel":
			var wanted := need(art, realm, target_realm)
			if int(own.get(id, 0)) >= wanted:
				own[id] = int(own.get(id, 0)) - wanted
				_store(battle, enemy, own)
				result.moved = wanted
				if str(rule.op) == "hex":
					result.statuses = rule.status.duplicate(true)
				else:
					result.cancel = threat(battle)
	return result

static func _most(content, id: String) -> int:
	return mini(CAP, int(resource(content, id).get("most", CAP)))

## A side's own counter grows (a 心法's hook): at most its `most`. The stacks added.
static func gain(battle: Dictionary, content, enemy: bool, id: String, count: int) -> int:
	var held := counters(battle, enemy).duplicate()
	var before := int(held.get(id, 0))
	held[id] = mini(_most(content, id), before + maxi(0, count))
	_store(battle, enemy, held)
	return int(held[id]) - before

## Puts `count` of a counter on one side (`on_foe`: the opponent). 霜 that reaches `freeze_at` freezes
## the bearer and clears, and for `guard_turns` (霜御) takes no more. {"added", "froze"}.
static func add(battle: Dictionary, content, on_foe: bool, id: String, count: int) -> Dictionary:
	var held := counters(battle, on_foe).duplicate()
	var rule := resource(content, id)
	var result := {"added": 0, "froze": false}
	if count <= 0 or (rule.has("freeze_at") and int(held.get(id + "_guard", 0)) > 0):
		return result
	var before := int(held.get(id, 0))
	held[id] = mini(_most(content, id), before + count)
	result.added = int(held[id]) - before
	if rule.has("freeze_at") and int(held[id]) >= int(rule.freeze_at):
		held[id] = 0
		held[id + "_guard"] = int(rule.get("guard_turns", 0))
		result.froze = true
	_store(battle, on_foe, held)
	return result

## The bearer's counters that bite at the start of its turn: [{"resource", "name", "damage",
## "shield_first"}], `realm` the realm of the side that laid them. 毒 fades by its `decay` after
## biting; 霜御 counts down a turn.
static func ticks(battle: Dictionary, content, on_foe: bool, realm: int) -> Array:
	var held := counters(battle, on_foe).duplicate()
	var bites: Array = []
	for id: String in resources(content):
		var rule: Dictionary = resources(content)[id]
		var stacks := int(held.get(id, 0))
		if rule.has("freeze_at") and int(held.get(id + "_guard", 0)) > 0:
			held[id + "_guard"] = int(held[id + "_guard"]) - 1
		if stacks <= 0 or not rule.has("tick"):
			continue
		bites.append({"resource": id, "name": str(rule.name), "damage": stacks * amount(rule.tick, realm), "shield_first": bool(rule.get("shield_first", false))})
		held[id] = maxi(0, stacks - int(rule.get("decay", 0)))
	_store(battle, on_foe, held)
	return bites

## An art cast by the bearer that washes off what it bears: 焰 by water, 霜 by fire, 毒 by healing, each
## halved. The names of what was halved.
static func purge(battle: Dictionary, content, on_foe: bool, art: Dictionary) -> Array[String]:
	var held := counters(battle, on_foe).duplicate()
	var washed: Array[String] = []
	for id: String in resources(content):
		var by := str(resources(content)[id].get("purged_by", ""))
		if by.is_empty() or int(held.get(id, 0)) <= 0:
			continue
		if (by == "heal" and str(art.get("kind", "")) == "heal") or by == str(art.get("element", "")):
			held[id] = int(held[id]) / 2
			washed.append(str(resources(content)[id].name))
	_store(battle, on_foe, held)
	return washed

## A blow the bearer took: counters it breaks (剑气 at a blow over `broken_by` of the bearer's health)
## are halved. The stacks lost.
static func on_blow(battle: Dictionary, content, on_foe: bool, damage: int, max_hp: int) -> int:
	var held := counters(battle, on_foe).duplicate()
	var lost := 0
	for id: String in resources(content):
		var share := float(resources(content)[id].get("broken_by", 0.0))
		if share <= 0.0 or int(held.get(id, 0)) <= 0 or float(damage) < float(max_hp) * share:
			continue
		var stacks := int(held[id])
		held[id] = stacks / 2
		lost += stacks - int(held[id])
	_store(battle, on_foe, held)
	return lost

## The hooks of a holder's 心法 that answer `event` for `art` (cast, first_cast) or a freeze.
static func hooks(content, methods: Array, event: String, art: Dictionary = {}, combo: bool = false) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for method_id: Variant in methods:
		for hook: Dictionary in content.technique(str(method_id)).get("flow_hooks", []):
			if str(hook.on) != event:
				continue
			if hook.has("element") and str(hook.element) != str(art.get("element", "")):
				continue
			if bool(hook.get("combo", false)) and not combo:
				continue
			found.append(hook)
	return found

## Whether an art's `flow` is well formed: "" or what is wrong.
static func invalid(content, rule: Variant, realms: int) -> String:
	if not rule is Dictionary or not rule.get("op") in OPERATIONS:
		return "流派操作无效"
	var named: Dictionary = resources(content)
	if not rule.op in ["orbs_scale", "spend_orbs"] and not named.has(str(rule.get("resource", ""))):
		return "流派资源无效"
	var by_realm: Array = {"gain": ["amount"], "inflict": ["amount"], "consume": ["base", "per"], "shield_by": ["base", "per"], "heal_by": ["base", "per"], "spend_orbs": ["base", "per"]}.get(str(rule.op), [])
	for key: String in by_realm:
		var values: Variant = rule.get(key)
		if not values is Array or values.size() != realms or values.any(func(value: Variant) -> bool: return not (value is int or value is float) or float(value) < 0 or float(value) > CAP or float(value) != floor(float(value))):
			return "流派数值须按境界给出：" + key
	for key: String in ["need", "most", "amount"]:
		if rule.has(key) and not key in by_realm and not (key == "most" and rule.op == "orbs_scale") and (not (rule[key] is int or rule[key] is float) or float(rule[key]) < 0 or float(rule[key]) != floor(float(rule[key]))):
			return "流派数值无效：" + key
	if rule.has("side") and not rule.side in ["own", "other"]:
		return "流派资源归属无效"
	if rule.op == "orbs_scale" and (not (rule.get("per") is float or rule.get("per") is int) or not (rule.get("most") is float or rule.get("most") is int) or float(rule.per) <= 0.0 or float(rule.most) <= 0.0):
		return "气贯倍率无效"
	if rule.op == "hex" and (not rule.get("status") is Dictionary or rule.status.is_empty()):
		return "流派状态无效"
	for key: String in ["per_spent", "per_hand"]:
		if rule.has(key) and not content.technique_data.elements.has(str(rule[key])):
			return "流派灵气属性无效：" + key
	return ""

## Whether a 心法's hook is well formed: "" or what is wrong.
static func invalid_hook(content, hook: Variant, realms: int) -> String:
	if not hook is Dictionary or not hook.get("on") in HOOK_EVENTS:
		return "流派心法触发无效"
	if hook.has("element") and not content.technique_data.elements.has(str(hook.element)):
		return "流派心法属性无效"
	for key: String in ["gain", "inflict"]:
		if hook.has(key) and (not hook[key] is Dictionary or hook[key].keys().any(func(id: Variant) -> bool: return not resources(content).has(id) or not (hook[key][id] is int or hook[key][id] is float))):
			return "流派心法资源无效：" + key
	if hook.has("shield") and (not hook.shield is Array or hook.shield.size() != realms):
		return "流派心法护盾须按境界给出"
	if hook.has("absorb") and (not (hook.absorb is int or hook.absorb is float) or not hook.has("if_status")):
		return "流派心法吸气无效"
	if not (hook.has("gain") or hook.has("inflict") or hook.has("shield") or hook.has("absorb")):
		return "流派心法没有效果"
	return ""
