extends RefCounted
## Independent understanding, insight and node allocation. No UI, filesystem or random draws.
const LIMIT := 150000
const KINDS := ["element_guard", "combo_damage", "element_draw", "combo_gather", "element_master", "orb_cap", "opening_draw", "attack_heal", "orb_draw", "max_hp", "first_hit_cut", "damage_cut", "sense", "sword_guard", "sword_damage", "sword_shield", "sword_scale", "sword_shatter", "array_drive", "array_gather", "gather_scale", "toxin_cut", "brew_scale", "fire_control", "tolerance", "forge_speed", "sigil_vermilion", "sigil_tiger"]

static func catalogue(content) -> Dictionary:
	if not content.dao_nodes.is_empty():
		return content.dao_nodes
	var nodes: Dictionary = content.dao_data.get("nodes", {}).duplicate(true)
	for path: String in ["metal", "wood", "water", "fire", "earth"]:
		for key: String in content.dao_data.get("element_nodes", {}):
			var node: Dictionary = content.dao_data.element_nodes[key].duplicate(true)
			node.path = path
			if key != "chain":
				node.name += str(content.dao_data.paths[path])
			nodes[path + "_" + key] = node
	content.dao_nodes = nodes
	return nodes

static func paths_for(art: Dictionary) -> Array[String]:
	var paths: Array[String] = []
	var element := str(art.get("element", "none"))
	paths.append(element if element != "none" else "qi")
	var archetype := str(art.get("archetype", ""))
	if is_sword(art):
		paths.append("sword")
	elif archetype == "body":
		paths.append("body")
	elif archetype == "focus":
		paths.append("spirit")
	return paths

static func is_sword(art: Dictionary) -> bool:
	return str(art.get("vfx", "")).begins_with("sword")

static func initial(s) -> Dictionary:
	var xp := {}
	for id: String in s.player.get("learned", []):
		var art: Dictionary = s.content.technique(id)
		var amount := int(art.get("tier", 1)) * int(s.content.dao_data.learning.xp_per_tier)
		for path: String in paths_for(art):
			xp[path] = mini(LIMIT, int(xp.get(path, 0)) + amount)
	return {"xp": xp, "nodes": [], "thoughts": [], "debates": {}, "debate_xp": 0, "inspiration": int(s.content.dao_data.inspiration.start) * 1000, "lecture": -1}

static func state(s) -> Dictionary:
	return s.player.dao if s.player.has("dao") else initial(s)

static func ensure(s) -> Dictionary:
	if not s.player.has("dao"):
		s.player.dao = initial(s)
	return s.player.dao

static func level(content, xp: int) -> int:
	var count := 0
	for stage: Dictionary in content.dao_data.stages:
		if xp >= int(stage.xp):
			count += 1
	return count

static func stage_of(s, path: String) -> int:
	return level(s.content, int(state(s).xp.get(path, 0)))

static func earned(s) -> int:
	return earned_for(s.content, s.player, state(s))

static func earned_for(content, player: Dictionary, current: Dictionary) -> int:
	var total := 2
	for realm: int in mini(int(player.get("realm", 0)), content.realms.size()):
		total += (realm + 1) * content.realms[realm].stages.size()
	total += (int(player.get("realm", 0)) + 1) * int(player.get("stage", 0))
	total += int(current.get("debate_xp", 0)) / int(content.dao_data.debate.point_every)
	for path: String in content.dao_data.paths:
		if level(content, int(current.xp.get(path, 0))) >= 3:
			total += 1
	return total

static func points(s) -> int:
	var total := earned(s)
	var nodes := catalogue(s.content)
	for id: String in state(s).nodes:
		total -= int(nodes[id].cost)
	return total

## Understanding gained at once, or (`pending`) a 思绪 to be absorbed in seclusion, told as from `from`.
static func gain(s, path: String, amount: int, pending: bool = false, from: String = "") -> void:
	if not s.content.dao_data.paths.has(path) or amount <= 0:
		return
	if pending:
		think(s, path, amount, from)
		return
	var current := ensure(s)
	current.xp[path] = mini(LIMIT, int(current.xp.get(path, 0)) + amount)

# --- 思绪: insight waiting to be absorbed, each lot until a day (batch 4) ------------------------------

## A lot of insight: {"path", "amount", "from", "until"} — gone at the start of `until` (-1: never, the
## insight of saves from before 思绪 expired). A lot lasts `thoughts.years` from the month's end it came
## in; lots of one path and source that end together are one.
static func think(s, path: String, amount: int, from: String) -> void:
	var day := int(s.world.day)
	var month := day if posmod(day, 30) == 0 else day - posmod(day, 30) + 30
	# Lasting 思绪 (`thoughts.lasting`, docs/PLAYABILITY_PLAN_20261110.md batch 3) never go.
	var until := -1 if lasting(s.content) else month + int(s.content.dao_data.thoughts.years) * 360
	var lots: Array = ensure(s).thoughts
	for lot: Dictionary in lots:
		if str(lot.path) == path and str(lot.from) == from and int(lot.until) == until:
			lot.amount = mini(LIMIT, int(lot.amount) + amount)
			return
	lots.append({"path": path, "amount": mini(LIMIT, amount), "from": from.left(24), "until": until})
	if lots.size() > int(s.content.dao_data.thoughts.most):
		lots.remove_at(_earliest(lots, ""))

## Whether insight waits for good: no lot goes, whatever day it carries.
static func lasting(content) -> bool:
	return bool(content.dao_data.get("thoughts", {}).get("lasting", false))

## The index of the lot of `path` ("" any) that goes first, -1 when none.
static func _earliest(lots: Array, path: String) -> int:
	var found := -1
	for index: int in lots.size():
		if not path.is_empty() and str(lots[index].path) != path:
			continue
		if found < 0 or _ends(lots[index]) < _ends(lots[found]):
			found = index
	return found

static func _ends(lot: Dictionary) -> int:
	return int(lot.until) if int(lot.until) >= 0 else 1 << 40

## Insight waiting by path: {path: amount}.
static func pending(s) -> Dictionary:
	var result := {}
	for lot: Dictionary in state(s).get("thoughts", []):
		result[lot.path] = mini(LIMIT, int(result.get(lot.path, 0)) + int(lot.amount))
	return result

static func pending_of(s, path: String) -> int:
	return int(pending(s).get(path, 0))

## The lot that goes first, {} when none goes.
static func next_lost(s) -> Dictionary:
	var lots: Array = state(s).get("thoughts", [])
	var index := _earliest(lots, "")
	return lots[index] if index >= 0 and int(lots[index].until) >= 0 and not lasting(s.content) else {}

## How much insight goes within `days` from today.
static func lost_within(s, days: int) -> int:
	var total := 0
	if lasting(s.content):
		return total
	for lot: Dictionary in state(s).get("thoughts", []):
		if int(lot.until) >= 0 and int(lot.until) <= int(s.world.day) + days:
			total += int(lot.amount)
	return total

## Lots whose day has come are gone; told once, a line a path. Nothing is interrupted.
static func expire(s) -> Array[String]:
	var texts: Array[String] = []
	if s.player.is_empty() or not s.player.has("dao") or lasting(s.content):
		return texts
	var day := int(s.world.day)
	var lost := {}
	var kept: Array = []
	for lot: Dictionary in s.player.dao.thoughts:
		if int(lot.until) >= 0 and int(lot.until) <= day:
			lost[lot.path] = int(lost.get(lot.path, 0)) + int(lot.amount)
		else:
			kept.append(lot)
	if lost.is_empty():
		return texts
	s.player.dao.thoughts = kept
	for path: String in lost:
		texts.append(s.log_event("thoughts_lost", {"dao_name": s.content.dao_data.paths[path], "amount": int(lost[path])}))
	return texts

# --- Absorbed in a retreat (batch 3) -----------------------------------------------------------------

## A retreat takes up waiting insight as it goes: `reflection.retreat_xp` for each day spent, of what
## waits when it ends (its own 主修 感悟 and the gate's lectures included), at no cost to the cultivation.
static func retreat_take(s, days: int) -> int:
	return mini(absorbable(s), days * int(s.content.dao_data.reflection.get("retreat_xp", 0)))

## How much waiting insight a retreat could take up: every lot of a 道 short of its last stage.
static func absorbable(s) -> int:
	if not s.player.has("dao"):
		return 0
	var total := 0
	var room := {}
	for lot: Dictionary in state(s).get("thoughts", []):
		var path := str(lot.path)
		if stage_of(s, path) >= 5:
			continue
		if not room.has(path):
			room[path] = LIMIT - int(state(s).xp.get(path, 0))
		var taken := mini(int(lot.amount), int(room[path]))
		room[path] = int(room[path]) - taken
		total += taken
	return total

## Takes up `amount` of the waiting insight, the lots that go first first. Returns the chronicle lines,
## a line a path.
static func absorb(s, amount: int) -> Array[String]:
	var texts: Array[String] = []
	var gained := {}
	var lots: Array = ensure(s).thoughts
	var order: Array = range(lots.size())
	order.sort_custom(func(a: int, b: int) -> bool: return _ends(lots[a]) < _ends(lots[b]) or (_ends(lots[a]) == _ends(lots[b]) and a < b))
	var left := amount
	for index: int in order:
		if left <= 0:
			break
		var lot: Dictionary = lots[index]
		var path := str(lot.path)
		if stage_of(s, path) >= 5:
			continue
		var taken := mini(mini(left, int(lot.amount)), LIMIT - int(state(s).xp.get(path, 0)) - int(gained.get(path, 0)))
		if taken <= 0:
			continue
		lot.amount = int(lot.amount) - taken
		gained[path] = int(gained.get(path, 0)) + taken
		left -= taken
	ensure(s).thoughts = lots.filter(func(lot: Dictionary) -> bool: return int(lot.amount) > 0)
	for path: String in gained:
		gain(s, path, int(gained[path]))
		texts.append(s.log_event("dao_absorb", {"dao_name": s.content.dao_data.paths[path], "amount": int(gained[path])}))
	return texts

static func after_learning(s, art: Dictionary, layer: bool = false) -> void:
	# Bootstrap before the new art is appended; old saves then receive their existing understanding once.
	ensure(s)
	var amount := int(s.content.dao_data.learning.layer_xp) if layer else int(art.tier) * int(s.content.dao_data.learning.xp_per_tier)
	for path: String in paths_for(art):
		gain(s, path, amount)

static func learning_block(s, art: Dictionary) -> String:
	var required := int(s.content.dao_data.learning.required_stage_by_tier[clampi(int(art.tier) - 1, 0, 4)])
	for path: String in paths_for(art):
		if stage_of(s, path) < required:
			return "需要%s道达到%s。" % [s.content.dao_data.paths[path], s.content.dao_data.stages[required - 1].name]
	return ""

static func pick_block(s, id: String) -> String:
	var nodes := catalogue(s.content)
	if not nodes.has(id):
		return "没有这项悟道。"
	if not s.blocked().is_empty():
		return s.blocked()
	if id in state(s).nodes:
		return "已领悟此项。"
	var node: Dictionary = nodes[id]
	if stage_of(s, str(node.path)) < int(node.stage):
		return "道境未达%s。" % s.content.dao_data.stages[int(node.stage) - 1].name
	if not prerequisite(nodes, state(s).nodes, node):
		return "需先领悟同一道的前层节点。"
	if points(s) < int(node.cost):
		return "悟道点不足。"
	return ""

static func pick(s, id: String) -> String:
	var reason := pick_block(s, id)
	if not reason.is_empty():
		return reason
	ensure(s).nodes.append(id)
	s.refresh_realm_stats()
	return s.finish(s.log_event("dao_pick", {"dao_name": catalogue(s.content)[id].name}))

static func forget(s, id: String) -> String:
	var nodes := catalogue(s.content)
	if not s.blocked().is_empty():
		return s.blocked()
	if not id in state(s).nodes or not nodes.has(id):
		return "尚未领悟。"
	if not bool(nodes[id].get("forget", true)):
		return "此项领悟不可遗忘。"
	var rest: Array = state(s).nodes.duplicate()
	rest.erase(id)
	for other: String in rest:
		if not prerequisite(nodes, rest, nodes[other]):
			return "先遗忘依赖它的后层节点。"
	ensure(s).nodes = rest
	s.refresh_realm_stats()
	return s.finish(s.log_event("dao_forget", {"dao_name": nodes[id].name}))

static func value(s, kind: String, path: String = "") -> float:
	return value_for(s.content, state(s), kind, path)

## Sparse paths may skip empty columns, but never an existing preceding stage.
static func prerequisite(nodes: Dictionary, picked: Array, node: Dictionary) -> bool:
	var previous := 0
	for other: Dictionary in nodes.values():
		if other.path == node.path and int(other.stage) < int(node.stage):
			previous = maxi(previous, int(other.stage))
	return previous == 0 or picked.any(func(id: Variant) -> bool: return nodes.has(id) and nodes[id].path == node.path and int(nodes[id].stage) == previous)

static func value_for(content, current: Dictionary, kind: String, path: String = "") -> float:
	var total := 0.0
	var nodes := catalogue(content)
	for id: String in current.get("nodes", []):
		var node: Dictionary = nodes[id]
		if node.kind == kind and (path.is_empty() or node.path == path):
			total += float(node.value)
	return total

static func reflect(s, path: String, days: int = 30) -> String:
	if not s.content.dao_data.paths.has(path) or days < 1 or days > 360:
		return "感悟选择无效。"
	if not s.blocked().is_empty():
		return s.blocked()
	var reason: String = s.Layers.seclusion_block(s, days)
	if not reason.is_empty():
		return reason
	var amount := mini(pending_of(s, path), days * int(s.content.dao_data.reflection.xp_per_day))
	amount = mini(amount, LIMIT - int(state(s).xp.get(path, 0)))
	if amount <= 0 or stage_of(s, path) >= 5:
		return "此道暂无可吸收的感悟。"
	# Taken up as the door shuts, the lots that go first first, so none goes while it is reflected on
	# (the days always pass in full unless the life ends).
	var lots: Array = ensure(s).thoughts
	var left := amount
	while left > 0:
		var index := _earliest(lots, path)
		var taken := mini(left, int(lots[index].amount))
		lots[index].amount = int(lots[index].amount) - taken
		left -= taken
		if int(lots[index].amount) <= 0:
			lots.remove_at(index)
	var passed: Dictionary = s.advance_days(days)
	s.Cultivation.pay_rent(s, int(passed.elapsed))
	if not s.ended.is_empty():
		return s.conclude("", passed)
	gain(s, path, amount)
	return s.conclude(s.log_event("dao_reflect", {"dao_name": s.content.dao_data.paths[path], "amount": amount}) + s.mended(int(passed.elapsed)), passed)

static func valid_data(content) -> bool:
	var data: Dictionary = content.dao_data
	if not data.get("stages") is Array or data.stages.size() != 5 or not data.get("paths") is Dictionary or data.paths.size() != 12 or not data.get("nodes") is Dictionary or not data.get("element_nodes") is Dictionary:
		return false
	var previous := 0
	for stage: Variant in data.stages:
		if not stage is Dictionary or not stage.get("name") is String or not _whole(stage.get("xp"), LIMIT) or int(stage.xp) <= previous:
			return false
		previous = int(stage.xp)
	for key: String in ["learning", "reflection", "debate", "thoughts"]:
		if not data.get(key) is Dictionary:
			return false
	if not _whole(data.thoughts.get("years"), 100) or int(data.thoughts.years) < 1 or not _whole(data.thoughts.get("most"), 10000) or int(data.thoughts.most) < 1:
		return false
	for key: String in ["xp_per_day"]:
		if not data.reflection.has(key):
			return false
	if not data.thoughts.get("lasting", false) is bool:
		return false
	for key: String in ["days", "point_every", "favor", "cooldown"]:
		if not _whole(data.debate.get(key), LIMIT) or int(data.debate[key]) <= 0:
			return false
	for key: String in ["xp_per_tier", "layer_xp"]:
		if not _whole(data.learning.get(key), LIMIT) or int(data.learning[key]) <= 0:
			return false
	var requirements: Variant = data.learning.get("required_stage_by_tier")
	if not requirements is Array or requirements.size() != 5 or requirements.any(func(x: Variant) -> bool: return not _whole(x, 5)):
		return false
	for group: Dictionary in [data.reflection]:
		if group.values().any(func(x: Variant) -> bool: return not _whole(x, LIMIT) or int(x) <= 0):
			return false
	content.dao_nodes.clear()
	for rule: Variant in data.nodes.values():
		if not rule is Dictionary or not data.paths.has(rule.get("path", "")):
			return false
	for rule: Variant in data.nodes.values() + data.element_nodes.values():
		if not rule is Dictionary or not rule.get("name") is String or not rule.get("text") is String or not rule.get("kind") in KINDS or not _whole(rule.get("stage"), 5) or int(rule.stage) < 1 or not _whole(rule.get("cost"), 20) or int(rule.cost) < 1 or not rule.get("forget", true) is bool:
			return false
		var value: Variant = rule.get("value")
		if not (value is int or value is float) or not is_finite(float(value)) or float(value) <= 0 or float(value) > 10000:
			return false
		if rule.has("path") and not data.paths.has(rule.path):
			return false
	return true

static func _whole(value: Variant, cap: int) -> bool:
	return (value is int or value is float) and is_finite(float(value)) and float(value) == floor(float(value)) and float(value) >= 0 and float(value) <= cap

static func valid_state(content, player: Dictionary, day: int) -> bool:
	if not player.has("dao"):
		return true
	var current: Variant = player.dao
	if not current is Dictionary or current.keys().any(func(key: Variant) -> bool: return not key in ["xp", "nodes", "pending", "thoughts", "debates", "debate_xp", "inspiration", "lecture"]) or not _whole(current.get("debate_xp"), 1000000):
		return false
	# 灵感 in thousandths of a point (debate.gd); saves from before it have none.
	if current.has("inspiration") and not _whole(current.inspiration, int(content.dao_data.inspiration.most) * 1000):
		return false
	# 思绪 (thoughts), or a save's `pending` from before them, which restoring turns into lots.
	if current.has("thoughts") == current.has("pending"):
		return false
	if current.has("lecture") and not (_whole(current.lecture, day) or int(current.lecture) == -1):
		return false
	if current.has("thoughts"):
		var lots: Variant = current.thoughts
		if not lots is Array or lots.size() > int(content.dao_data.thoughts.most):
			return false
		for lot: Variant in lots:
			if not lot is Dictionary or lot.size() != 4 or not content.dao_data.paths.has(lot.get("path")) or not _whole(lot.get("amount"), LIMIT) or int(lot.amount) < 1 or not lot.get("from") is String or str(lot.from).length() > 24:
				return false
			var until: Variant = lot.get("until")
			if not (until is int or until is float) or float(until) != floor(float(until)) or float(until) < -1 or float(until) > float(day) + 360.0 * float(content.dao_data.thoughts.years) + 30.0:
				return false
	for key: String in ["xp", "pending"]:
		if key == "pending" and not current.has("pending"):
			continue
		var values: Variant = current.get(key)
		if not values is Dictionary or values.keys().any(func(path: Variant) -> bool: return not content.dao_data.paths.has(path) or not _whole(values[path], LIMIT)):
			return false
	var debates: Variant = current.get("debates")
	if not debates is Dictionary or debates.size() > 2000 or debates.keys().any(func(id: Variant) -> bool: return not id is String or not _whole(debates[id], day)):
		return false
	var nodes := catalogue(content)
	var picked: Variant = current.get("nodes")
	if not picked is Array or picked.size() > nodes.size():
		return false
	var spent := 0
	for id: Variant in picked:
		if not id is String or not nodes.has(id) or picked.count(id) != 1:
			return false
		var node: Dictionary = nodes[id]
		if level(content, int(current.xp.get(node.path, 0))) < int(node.stage):
			return false
		if not prerequisite(nodes, picked, node):
			return false
		spent += int(node.cost)
	return spent <= earned_for(content, player, current)
