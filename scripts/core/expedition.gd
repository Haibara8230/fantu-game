extends RefCounted
## 野外路图 (data/expeditions.json): a wild place walked node by node instead of clicked. Each step takes a
## day; what lies ahead is seen from the next node (farther with 神识 enough), so a foe is walked round,
## crept past or fought. Health carries over from fight to fight; only pills and the one spring mend it.
## What is found goes into a small pack and is the player's only once out of the valley: carried out
## beaten, half of it is lost. The deeper, the stronger the foes and the better the finds; one foe walks
## about and comes after whoever it has noticed.
## Operates on a Session. world.expeditions[id] is the valley of this season {"season", "nodes": {id:
## {"kind", "foe", "things", "stones", "meeting"}}, "done": [], "beaten": [], "known": [], "den_day",
## "best"}; world.trip the walk under way {"id", "at", "back", "visited", "slipped", "haul", "stones",
## "patrol", "fight", "days"}, absent when none is. Both optional in saves.
const Talents = preload("res://scripts/core/talents.gd")

static func data(content) -> Dictionary:
	return content.expedition_data

static func definition(s, id: String) -> Dictionary:
	var found: Variant = data(s.content).get(id)
	return found if found is Dictionary else {}

## What the place is called in passing: 谷, or its own `word`.
static func word(s, id: String) -> String:
	return str(definition(s, id).get("word", "谷"))

## The ids of the places that are walked.
static func ids(content) -> Array[String]:
	var found: Array[String] = []
	for key: String in data(content):
		if data(content)[key] is Dictionary and data(content)[key].has("nodes"):
			found.append(key)
	return found

## The expedition that starts from a spot of the player's place ("" none).
static func here(s, spot_id: String = "") -> String:
	for id: String in ids(s.content):
		var info := definition(s, id)
		if str(info.location) == str(s.player.get("location", "")) and (spot_id.is_empty() or str(info.spot) == spot_id):
			return id
	return ""

static func trip(s) -> Dictionary:
	return s.world.get("trip", {})

static func active(s) -> bool:
	return not trip(s).is_empty()

static func spec(s, id: String, node_id: String) -> Dictionary:
	for node: Dictionary in definition(s, id).get("nodes", []):
		if str(node.id) == node_id:
			return node
	return {}

## This season's valley, as saved ({} before the first walk).
static func valley(s, id: String) -> Dictionary:
	return s.world.get("expeditions", {}).get(id, {})

## What a node holds this season: {"kind", "foe", "things", "stones", "meeting"}.
static func node(s, node_id: String) -> Dictionary:
	return valley(s, str(trip(s).id)).nodes[node_id]

# --- Setting out ----------------------------------------------------------------------------------

static func begin_block(s, id: String) -> String:
	var blocked: String = s.blocked()
	if not blocked.is_empty():
		return blocked
	if here(s) != id:
		return "此地没有可走的野外。"
	if s.content.location_sealed(str(definition(s, id).location), s.world.flags):
		return "%s中封着，进不去。" % word(s, id)
	if int(s.player.hp) * 4 < int(s.player.max_hp):
		return "伤得太重，先养好再进去。"
	return ""

static func season(s) -> int:
	return int(s.world.day) / int(data(s.content).season_days)

static func begin(s, id: String) -> String:
	var reason := begin_block(s, id)
	if not reason.is_empty():
		return reason
	var info := definition(s, id)
	if valley(s, id).is_empty() or int(valley(s, id).season) != season(s):
		_grow(s, id)
	var walk := {"id": id, "at": str(info.entry), "back": "", "visited": [str(info.entry)], "slipped": [], "haul": {}, "stones": 0, "patrol": {}, "fight": "", "days": 0}
	if not "patrol" in valley(s, id).beaten:
		var from: Array[String] = []
		for place: Dictionary in info.nodes:
			if int(place.depth) == int(info.patrol["from"]) and not _held(s, id, str(place.id)):
				from.append(str(place.id))
		if not from.is_empty():
			walk.patrol = {"foe": str(_pick(s, info.patrol.foes)), "at": str(_pick(s, from))}
	s.world["trip"] = walk
	_look(s)
	return s.conclude(s.log_event("trip_begin", {"place": str(info.name)}))

## Grows the valley anew for the season: what each node holds. The den keeps its own, longer count.
static func _grow(s, id: String) -> void:
	var info := definition(s, id)
	var before := valley(s, id)
	var den_day := int(before.get("den_day", -1))
	var grown := {"season": season(s), "nodes": {}, "done": [], "beaten": [], "known": [], "den_day": den_day, "best": int(before.get("best", 0))}
	if not before.get("met", {}).is_empty():
		grown["met"] = before.met
	var meetings := _to_meet(info, before.get("met", {}))
	for place: Dictionary in info.nodes:
		var kind := str(place.get("kind", ""))
		if kind.is_empty():
			var weights: Dictionary = place.kinds.duplicate()
			if meetings.is_empty():
				weights.erase("meeting")
			kind = _weighted(s, weights)
		var held := {"kind": kind, "foe": "", "things": {}, "stones": 0, "meeting": ""}
		var depth := int(place.depth)
		match kind:
			"meeting":
				held.meeting = str(_pick(s, meetings))
				meetings.erase(held.meeting)
			"den":
				held.foe = str(_pick(s, info.foes[depth - 1]))
				_lay(s, held, _pick(s, info.loot.den))
			"foe", "herb", "cache":
				if kind == "foe":
					held.foe = str(_pick(s, info.foes[depth - 1]))
				_lay(s, held, _pick(s, info.loot[kind][depth - 1]))
		grown.nodes[str(place.id)] = held
		if kind == "den" and den_day >= 0 and int(s.world.day) - den_day < int(data(s.content).den_days):
			grown.beaten.append(str(place.id))
			grown.done.append(str(place.id))
			held.things = {}
			held.stones = 0
	if not s.world.has("expeditions"):
		s.world["expeditions"] = {}
	s.world.expeditions[id] = grown

## Who and what may still be met: not what was answered already (but `again` comes back, a trader), nor what
## follows on another meeting (`after`: its id, the answers it follows) before that was answered so.
static func _to_meet(info: Dictionary, met: Dictionary) -> Array:
	return info.meetings.keys().filter(func(meeting_id: String) -> bool:
		var one: Dictionary = info.meetings[meeting_id]
		if met.has(meeting_id) and not bool(one.get("again", false)):
			return false
		var after: Dictionary = one.get("after", {})
		return after.is_empty() or after.keys().any(func(first: String) -> bool: return str(met.get(first, "")) in after[first]))

## Lays a find of the data at a node: named amounts, 残页 of a school, a drawn 玉简, stones.
static func _lay(s, held: Dictionary, find: Dictionary) -> void:
	for key: String in find:
		var count: int = s.world_rng.randi_range(int(find[key][0]), int(find[key][1]))
		if key == "stones":
			held.stones = int(held.stones) + count
			continue
		if held.kind == "herb":
			count = Talents.scaled(count, s.talent_modifier("gather"), 1)
		for one: int in count:
			var item_id := _item(s, key)
			held.things[item_id] = int(held.things.get(item_id, 0)) + 1

## The item a find's key stands for: "page" a page of the player's own school (else any), "slip:N" a 玉简.
static func _item(s, key: String) -> String:
	if key.begins_with("slip:"):
		return "j:" + s.Arsenal.generate_technique(s.content, s.world_rng, int(key.trim_prefix("slip:")))
	if key != "page":
		return key
	var schools: Array = s.content.combat_flow_data.flows.schools.keys().filter(func(flow: String) -> bool: return s.content.items.has(s.Spoils.page(s, flow)))
	var own: String = s.Paths.path(s)
	return s.Spoils.page(s, own if own in schools and s.world_rng.randf() < 0.6 else str(_pick(s, schools)))

static func _pick(s, from: Array) -> Variant:
	return from[s.world_rng.randi_range(0, from.size() - 1)]

static func _weighted(s, weights: Dictionary) -> String:
	var total := 0
	for key: String in weights:
		total += int(weights[key])
	var roll: int = s.world_rng.randi_range(1, total)
	for key: String in weights:
		roll -= int(weights[key])
		if roll <= 0:
			return key
	return str(weights.keys()[0])

# --- Seeing ---------------------------------------------------------------------------------------

## Marks what is seen from where the player stands: the nodes one step on, two with 神识 enough.
static func _look(s) -> void:
	var known: Array = valley(s, str(trip(s).id)).known
	var edge: Array = [str(trip(s).at)]
	for step: int in 2 if s.sense() >= int(data(s.content).far_sense) else 1:
		var next: Array = []
		for node_id: String in edge:
			if not node_id in known:
				known.append(node_id)
			next.append_array(spec(s, str(trip(s).id), node_id).links)
		edge = next
	for node_id: String in edge:
		if not node_id in known:
			known.append(node_id)

static func known(s, node_id: String) -> bool:
	return node_id in valley(s, str(trip(s).id)).known

static func visited(s, node_id: String) -> bool:
	return node_id in trip(s).visited

static func done(s, node_id: String) -> bool:
	return node_id in valley(s, str(trip(s).id)).done

## Whether a foe still holds a node.
static func held(s, node_id: String) -> bool:
	return _held(s, str(trip(s).id), node_id)

static func _held(s, id: String, node_id: String) -> bool:
	return not str(valley(s, id).nodes[node_id].foe).is_empty() and not node_id in valley(s, id).beaten

## The patrol's node if the player can see it, else "".
static func patrol_at(s) -> String:
	var at := str(trip(s).patrol.get("at", ""))
	return at if not at.is_empty() and known(s, at) else ""

## A foe's sub-stages above the player's (below: negative).
static func gap(s, enemy_id: String) -> int:
	var enemy: Dictionary = s.content.enemies[enemy_id]
	var stage := int(enemy.get("stage", -1))
	return int(enemy.min_realm) * 4 + maxi(stage, 0) - int(s.player.realm) * 4 - int(s.player.stage)

static func strength(s, enemy_id: String) -> String:
	var above := gap(s, enemy_id)
	if above <= -2:
		return "远不如你"
	if above == -1:
		return "稍逊于你"
	if above == 0:
		return "与你相当"
	return "强于你" if above == 1 else "远强于你"

# --- Walking --------------------------------------------------------------------------------------

static func _busy(s) -> String:
	if not active(s):
		return "你不在野外。"
	return s.blocked(true)

static func step_block(s, node_id: String) -> String:
	var reason := _busy(s)
	if not reason.is_empty():
		return reason
	if not node_id in spec(s, str(trip(s).id), str(trip(s).at)).links:
		return "从这里过不去。"
	if not foe_here(s).is_empty():
		return "眼前这一关还没过。"
	return ""

## The foe standing in the player's way at their node: {"where", "enemy"}, or {}.
static func foe_here(s) -> Dictionary:
	var at := str(trip(s).at)
	if held(s, at) and not at in trip(s).slipped:
		return {"where": at, "enemy": str(node(s, at).foe)}
	if str(trip(s).patrol.get("at", "")) == at:
		return {"where": "patrol", "enemy": str(trip(s).patrol.foe)}
	return {}

## One step on: a day, then whatever stands there.
static func step(s, node_id: String) -> String:
	var reason := step_block(s, node_id)
	if not reason.is_empty():
		return reason
	return _arrive(s, node_id, false)

## The odds of creeping past the foe of a node one step on.
static func slip_chance(s, enemy_id: String) -> float:
	var rule: Dictionary = data(s.content).slip
	return clampf(float(rule.base) - float(rule.level) * gap(s, enemy_id), float(rule.least), float(rule.most))

## Creeps onto a held node: unnoticed, the way on is open but what the foe guards is not to be had;
## noticed, it strikes first and the duel is on.
static func slip(s, node_id: String) -> String:
	var reason := step_block(s, node_id)
	if not reason.is_empty():
		return reason
	if not held(s, node_id):
		return "那里没有要避开的东西。"
	return _arrive(s, node_id, true)

static func _arrive(s, node_id: String, creeping: bool) -> String:
	var walk := trip(s)
	walk.back = str(walk.at)
	walk.at = node_id
	walk.days = int(walk.days) + 1
	if not node_id in walk.visited:
		walk.visited.append(node_id)
	var texts: Array[String] = []
	var struck := false
	if creeping:
		var enemy := str(node(s, node_id).foe)
		if s.world_rng.randf() < slip_chance(s, enemy):
			walk.slipped.append(node_id)
			texts.append(s.log_event("trip_slip", {"enemy": enemy}))
		else:
			struck = true
			texts.append(s.log_event("trip_noticed", {"enemy": enemy}))
	_look(s)
	var passed: Dictionary = s.advance_days(1)
	if not _still(s):
		return s.conclude(" ".join(texts), passed)
	if struck:
		s.player.hp = maxi(1, int(s.player.hp) - int(round(float(s.player.max_hp) * float(data(s.content).slip.hurt))))
	if foe_here(s).is_empty():
		texts.append_array(_patrol(s))
	if texts.is_empty():
		texts.append(s.log_event("trip_step", {"spot": str(spec(s, str(walk.id), node_id).name)}))
	if s.battle.is_empty() and s.pending_event.is_empty() and s.stage() == null and not foe_here(s).is_empty():
		texts.append(_fight(s))
	return s.conclude(" ".join(texts), passed)

## Whether the walk is still on after days have passed (an event may have moved or ended the player).
static func _still(s) -> bool:
	return s.ended.is_empty() and active(s) and str(s.player.location) == str(definition(s, str(trip(s).id)).location)

## The walking foe takes its own step: toward the player when they are within two steps of it, else at
## random; it keeps out of held nodes, the entry and the den. Returns what is told when it finds them.
static func _patrol(s) -> Array[String]:
	var texts: Array[String] = []
	var walk := trip(s)
	if walk.patrol.is_empty():
		return texts
	var id := str(walk.id)
	var open: Array = spec(s, id, str(walk.patrol.at)).links.filter(func(next: String) -> bool:
		return next == str(walk.at) or (not _held(s, id, next) and not str(node(s, next).kind) in ["gate", "den"]))
	open = open.filter(func(next: String) -> bool: return str(node(s, next).kind) != "gate")
	if open.is_empty():
		return texts
	var target := str(_pick(s, open))
	if str(walk.at) in open:
		target = str(walk.at)
	else:
		for next: String in open:
			if str(walk.at) in spec(s, id, next).links:
				target = next
	walk.patrol.at = target
	if target == str(walk.at):
		texts.append(s.log_event("trip_found", {"enemy": str(walk.patrol.foe)}))
	return texts

# --- Fighting -------------------------------------------------------------------------------------

static func fight(s) -> String:
	var reason := _busy(s)
	if not reason.is_empty():
		return reason
	if foe_here(s).is_empty():
		return "这里没有对手。"
	return s.conclude(_fight(s))

static func _fight(s) -> String:
	var foe := foe_here(s)
	trip(s).fight = str(foe.where)
	s.record_deed("hunt")
	return s.Combat.begin_battle(s, str(foe.enemy), "event")

## A duel of the walk is over (combat.gd): won, the way is open; fled, the player is back where they
## came from and the foe stays.
static func fight_over(s, won: bool) -> String:
	if not active(s) or str(trip(s).fight).is_empty():
		return ""
	var walk := trip(s)
	var where := str(walk.fight)
	walk.fight = ""
	if not won:
		if not str(walk.back).is_empty():
			walk.at = str(walk.back)
		# It does not follow at once: the walker steps off to where the player is not.
		if where == "patrol" and str(walk.patrol.at) == str(walk.at):
			walk.patrol = {}
		return s.log_event("trip_back", {"spot": str(spec(s, str(walk.id), str(walk.at)).name)})
	var state := valley(s, str(walk.id))
	state.beaten.append(where)
	if where == "patrol":
		walk.patrol = {}
		return ""
	if str(node(s, where).kind) == "den":
		state.den_day = int(s.world.day)
		return s.log_event(str(definition(s, str(walk.id)).get("den_told", "trip_den")), {"place": str(definition(s, str(walk.id)).name)}, true)
	return ""

## Beaten in the valley: carried out, part of the pack left behind.
static func carried_out(s) -> String:
	if not active(s):
		return ""
	var walk := trip(s)
	var pieces: Array = []
	for item_id: String in walk.haul:
		for one: int in int(walk.haul[item_id]):
			pieces.append(item_id)
	var left := {}
	for one: int in ceili(pieces.size() * float(data(s.content).lost_share)):
		var gone: String = pieces.pop_at(s.world_rng.randi_range(0, pieces.size() - 1))
		left[gone] = int(left.get(gone, 0)) + 1
		walk.haul[gone] = int(walk.haul[gone]) - 1
		if int(walk.haul[gone]) <= 0:
			walk.haul.erase(gone)
	walk.stones = int(walk.stones) - ceili(int(walk.stones) * float(data(s.content).lost_share))
	_unpack(s)
	return s.log_event("trip_lost", {"loot": s.loot_code(left)}) if not left.is_empty() else s.log_event("trip_carried", {})

# --- What lies at a node --------------------------------------------------------------------------

## Pieces in the pack, and how many it holds.
static func packed(s) -> int:
	var total := 0
	for item_id: String in trip(s).haul:
		total += int(trip(s).haul[item_id])
	return total

static func room(s) -> int:
	return maxi(0, int(data(s.content).pack) - packed(s))

## Why the things here cannot be taken, or "".
static func take_block(s) -> String:
	var reason := _busy(s)
	if not reason.is_empty():
		return reason
	var at := str(trip(s).at)
	if held(s, at):
		return "%s守着，动不得。" % s.content.enemies[str(node(s, at).foe)].name
	if not foe_here(s).is_empty():
		return "眼前这一关还没过。"
	if node(s, at).things.is_empty() and int(node(s, at).stones) == 0:
		return "这里没有可拿的东西。"
	return ""

## Takes `count` of one thing lying here into the pack, as far as it holds; stones go along with it.
static func take(s, item_id: String, count: int = 1) -> String:
	var reason := take_block(s)
	if not reason.is_empty():
		return reason
	if int(node(s, str(trip(s).at)).things.get(item_id, 0)) < 1:
		return "这里没有这件东西。"
	if room(s) == 0:
		return "背囊满了，得先丢下些什么。"
	return _took(s, {item_id: mini(count, room(s))})

## Takes everything here, the dearest first, until the pack is full.
static func take_all(s) -> String:
	var reason := take_block(s)
	if not reason.is_empty():
		return reason
	var things: Dictionary = node(s, str(trip(s).at)).things
	var order: Array = things.keys()
	order.sort_custom(func(a: String, b: String) -> bool: return worth(s, a) > worth(s, b))
	var space := room(s)
	var picked := {}
	for item_id: String in order:
		var count := mini(space, int(things[item_id]))
		if count > 0:
			picked[item_id] = count
			space -= count
	if picked.is_empty() and int(node(s, str(trip(s).at)).stones) == 0:
		return "背囊满了，得先丢下些什么。"
	return _took(s, picked)

static func worth(s, item_id: String) -> int:
	return int(s.content.item(s.Gear.type_of(s, item_id)).get("price", 0))

static func _took(s, picked: Dictionary) -> String:
	var walk := trip(s)
	var held_here := node(s, str(walk.at))
	if held_here.kind == "herb" and not picked.is_empty():
		s.record_deed("gather")
	for item_id: String in picked:
		var count := mini(int(picked[item_id]), int(held_here.things.get(item_id, 0)))
		picked[item_id] = count
		walk.haul[item_id] = int(walk.haul.get(item_id, 0)) + count
		held_here.things[item_id] = int(held_here.things[item_id]) - count
		if int(held_here.things[item_id]) <= 0:
			held_here.things.erase(item_id)
	var stones := int(held_here.stones)
	walk.stones = int(walk.stones) + stones
	held_here.stones = 0
	if held_here.things.is_empty():
		_mark_done(s, str(walk.at))
	var text := ""
	if not picked.is_empty():
		text = s.log_event("trip_take_stones" if stones > 0 else "trip_take", {"loot": s.loot_code(picked), "stones": stones})
	else:
		text = s.log_event("trip_stones", {"stones": stones})
	return s.conclude(text)

static func _mark_done(s, node_id: String) -> void:
	if not done(s, node_id):
		valley(s, str(trip(s).id)).done.append(node_id)

## Leaves one thing of the pack where the player stands.
static func drop(s, item_id: String) -> String:
	var reason := _busy(s)
	if not reason.is_empty():
		return reason
	var walk := trip(s)
	if int(walk.haul.get(item_id, 0)) < 1:
		return "背囊里没有这件东西。"
	walk.haul[item_id] = int(walk.haul[item_id]) - 1
	if int(walk.haul[item_id]) <= 0:
		walk.haul.erase(item_id)
	var things: Dictionary = node(s, str(walk.at)).things
	things[item_id] = int(things.get(item_id, 0)) + 1
	valley(s, str(walk.id)).done.erase(str(walk.at))
	return s.conclude("把%s留在了原处。" % s.content.item(item_id).name)

static func spring_block(s) -> String:
	var reason := _busy(s)
	if not reason.is_empty():
		return reason
	if str(node(s, str(trip(s).at)).kind) != "spring":
		return "这里没有灵泉。"
	if done(s, str(trip(s).at)):
		return "泉里的灵气被你吸尽了，要等下一季。"
	return "" if foe_here(s).is_empty() else "眼前这一关还没过。"

## The spring mends once a season.
static func bathe(s) -> String:
	var reason := spring_block(s)
	if not reason.is_empty():
		return reason
	_mark_done(s, str(trip(s).at))
	var before := int(s.player.hp)
	s.player.hp = mini(int(s.player.max_hp), before + int(round(float(s.player.max_hp) * float(data(s.content).spring_heal))))
	s.player.qi = s.player.max_qi
	return s.conclude(s.log_event("trip_spring", {"hp": int(s.player.hp) - before}))

# --- People and things met -------------------------------------------------------------------------

## The meeting at the player's node still to be answered, or {}.
static func meeting(s) -> Dictionary:
	var at := str(trip(s).at)
	if str(node(s, at).kind) != "meeting" or done(s, at) or not foe_here(s).is_empty():
		return {}
	return definition(s, str(trip(s).id)).meetings[str(node(s, at).meeting)]

## Why a choice of the meeting cannot be made, or "". What it asks may come from the pack or the bag.
static func choice_block(s, choice: Dictionary) -> String:
	for item_id: String in choice.get("needs", {}):
		if int(trip(s).haul.get(item_id, 0)) + s.item_count(item_id) < int(choice.needs[item_id]):
			return "需要%s × %d。" % [s.content.item(item_id).name, int(choice.needs[item_id])]
	return ""

static func choose(s, choice_id: String) -> String:
	var reason := _busy(s)
	if not reason.is_empty():
		return reason
	for choice: Dictionary in meeting(s).get("choices", []):
		if str(choice.id) != choice_id:
			continue
		reason = choice_block(s, choice)
		return reason if not reason.is_empty() else _answer(s, choice)
	return "没有这样的选择。"

static func _answer(s, choice: Dictionary) -> String:
	var walk := trip(s)
	var at := str(walk.at)
	_mark_done(s, at)
	# Remembered over the seasons, for what comes of it (`_to_meet`).
	if not bool(choice.get("open", false)):
		var place := valley(s, str(walk.id))
		if not place.has("met"):
			place["met"] = {}
		place.met[str(node(s, at).meeting)] = str(choice.id)
	for item_id: String in choice.get("needs", {}):
		var from_pack := mini(int(choice.needs[item_id]), int(walk.haul.get(item_id, 0)))
		if from_pack > 0:
			walk.haul[item_id] = int(walk.haul[item_id]) - from_pack
			if int(walk.haul[item_id]) <= 0:
				walk.haul.erase(item_id)
		s.remove_item(item_id, int(choice.needs[item_id]) - from_pack)
	var texts: Array[String] = [str(choice.said)]
	if bool(choice.get("reveal", false)):
		for place: Dictionary in definition(s, str(walk.id)).nodes:
			if not known(s, str(place.id)):
				valley(s, str(walk.id)).known.append(str(place.id))
	texts.append_array(s.gain_xp(int(choice.get("xp", 0))) if int(choice.get("xp", 0)) > 0 else [] as Array[String])
	# What is given goes into the pack; what it cannot hold lies here.
	var given := {}
	for key: String in choice.get("gain", {}):
		for one: int in int(choice.gain[key]):
			var item_id := _item(s, key)
			given[item_id] = int(given.get(item_id, 0)) + 1
	for item_id: String in given:
		for one: int in int(given[item_id]):
			var into: Dictionary = walk.haul if room(s) > 0 else node(s, at).things
			into[item_id] = int(into.get(item_id, 0)) + 1
	if not given.is_empty():
		texts.append(s.log_event("trip_given", {"loot": s.loot_code(given)}))
	var passed: Dictionary = s.advance_days(int(choice.get("days", 0)))
	walk.days = int(walk.days) + int(choice.get("days", 0))
	if _still(s):
		if bool(choice.get("alert", false)) and not walk.patrol.is_empty():
			walk.patrol.at = at
			texts.append(s.log_event("trip_found", {"enemy": str(walk.patrol.foe)}))
		if bool(choice.get("foe", false)):
			node(s, at).foe = str(_pick(s, definition(s, str(walk.id)).foes[mini(int(spec(s, str(walk.id), at).depth), definition(s, str(walk.id)).foes.size() - 1)]))
		if s.battle.is_empty() and s.pending_event.is_empty() and s.stage() == null and not foe_here(s).is_empty():
			texts.append(_fight(s))
	return s.conclude(" ".join(texts), passed)

# --- Out ------------------------------------------------------------------------------------------

## The way back over nodes already walked: node ids from the player's to the entry.
static func way_out(s) -> Array[String]:
	var walk := trip(s)
	var entry := str(definition(s, str(walk.id)).entry)
	var from := {str(walk.at): ""}
	var queue: Array = [str(walk.at)]
	while not queue.is_empty():
		var at: String = queue.pop_front()
		if at == entry:
			break
		for next: String in spec(s, str(walk.id), at).links:
			if not from.has(next) and next in walk.visited and (not held(s, next) or next in walk.slipped):
				from[next] = at
				queue.append(next)
	var way: Array[String] = []
	if not from.has(entry):
		return way
	var at := entry
	while not at.is_empty():
		way.push_front(at)
		at = str(from[at])
	return way

static func leave_block(s) -> String:
	var reason := _busy(s)
	if not reason.is_empty():
		return reason
	if not foe_here(s).is_empty():
		return "眼前这一关还没过。"
	return ""

## Walks out the way they came, a day a node; the walking foe on that way has to be passed first.
static func leave(s) -> String:
	var reason := leave_block(s)
	if not reason.is_empty():
		return reason
	var walk := trip(s)
	var way := way_out(s)
	for index: int in way.size():
		if index > 0 and str(walk.patrol.get("at", "")) == way[index]:
			walk.back = way[index - 1]
			walk.at = way[index]
			walk.days = int(walk.days) + index
			var passed: Dictionary = s.advance_days(index)
			var text: String = s.log_event("trip_barred", {"enemy": str(walk.patrol.foe)})
			if _still(s) and s.battle.is_empty() and s.pending_event.is_empty() and s.stage() == null:
				text += " " + _fight(s)
			return s.conclude(text, passed)
	var walked := maxi(0, way.size() - 1)
	return _finish(s, s.advance_days(walked), int(walk.days) + walked)

static func _finish(s, passed: Dictionary, days: int) -> String:
	if not active(s):
		return s.conclude("", passed)
	var walk := trip(s)
	var place := str(definition(s, str(walk.id)).name)
	var haul: Dictionary = walk.haul.duplicate()
	var stones := int(walk.stones)
	_unpack(s)
	var told := ("trip_out" if stones > 0 else "trip_out_goods") if not haul.is_empty() else ("trip_out_empty" if stones > 0 else "trip_out_none")
	return s.conclude(s.log_event(told, {"place": place, "days": days, "loot": s.loot_code(haul), "stones": stones}), passed)

## The pack's things become the player's and the walk ends.
static func _unpack(s) -> void:
	var walk := trip(s)
	var state := valley(s, str(walk.id))
	for node_id: String in walk.visited:
		state.best = maxi(int(state.best), int(spec(s, str(walk.id), node_id).depth))
	for item_id: String in walk.haul:
		s.add_item(item_id, int(walk.haul[item_id]))
	s.player.stones = int(s.player.stones) + int(walk.stones)
	s.world.erase("trip")

## Something else took the player away from the valley: what they carry stays theirs.
static func settle(s) -> void:
	if active(s) and str(s.player.location) != str(definition(s, str(trip(s).id)).location):
		_unpack(s)

# --- A plain policy (tools, tests) ----------------------------------------------------------------

## One decision of a careful walker: takes what lies here, mends when hurt, goes on toward what it can
## beat, and walks out when hurt, laden or done — or out long enough: a walking foe that bars now one path, now
## the other would keep it turning back and forth for ever.
static func plain_step(s) -> String:
	if not foe_here(s).is_empty():
		return fight(s)
	if not meeting(s).is_empty():
		for choice: Dictionary in meeting(s).choices:
			if choice_block(s, choice).is_empty() and not choice.has("foe"):
				return choose(s, str(choice.id))
	if room(s) > 0 and take_block(s).is_empty():
		return take_all(s)
	if int(s.player.hp) * 10 < int(s.player.max_hp) * 7 and spring_block(s).is_empty():
		return bathe(s)
	if int(s.player.hp) * 2 < int(s.player.max_hp) or room(s) <= 1 or int(trip(s).days) > valley(s, str(trip(s).id)).nodes.size() * 2:
		return leave(s)
	var next := _toward(s)
	return step(s, next) if not next.is_empty() else leave(s)

## The first step toward the nearest place not walked yet whose foe, if any, is no more than an equal.
static func _toward(s) -> String:
	var walk := trip(s)
	var first := {str(walk.at): ""}
	var queue: Array = [str(walk.at)]
	while not queue.is_empty():
		var at: String = queue.pop_front()
		for next: String in spec(s, str(walk.id), at).links:
			if first.has(next) or str(walk.patrol.get("at", "")) == next and gap(s, str(walk.patrol.foe)) > 0:
				continue
			if held(s, next) and not next in walk.slipped and gap(s, str(node(s, next).foe)) > 0:
				continue
			first[next] = next if at == str(walk.at) else str(first[at])
			if not next in walk.visited and not (done(s, next) and str(node(s, next).kind) != "gate"):
				return str(first[next])
			queue.append(next)
	return ""

# --- Saves and data -------------------------------------------------------------------------------

static func _whole(value: Variant, least: int = 0) -> bool:
	return (value is int or value is float) and float(value) == floorf(float(value)) and float(value) >= least and float(value) < 1.0e9

static func _things(s, saved: Variant) -> Variant:
	if not saved is Dictionary:
		return null
	var result := {}
	for item_id: Variant in saved:
		if not item_id is String or not _whole(saved[item_id], 1) or s.content.item(item_id).is_empty():
			return null
		result[item_id] = int(saved[item_id])
	return result

static func _names(saved: Variant, allowed: Array) -> bool:
	return saved is Array and saved.all(func(name: Variant) -> bool: return name is String and name in allowed)

## world.expeditions from a save, normalized, or null when malformed. A place no longer in the data, or
## whose nodes have changed, is dropped and grows anew.
static func valid_valleys(s, saved: Variant) -> Variant:
	if not saved is Dictionary:
		return null
	var result := {}
	for id: Variant in saved:
		if not id is String or not saved[id] is Dictionary:
			return null
		if not id in ids(s.content):
			continue
		var info := definition(s, id)
		var one: Dictionary = saved[id]
		var names: Array = info.nodes.map(func(place: Dictionary) -> String: return str(place.id))
		if not one.get("nodes") is Dictionary or not _whole(one.get("season")) or not _whole(one.get("den_day"), -1) or not _whole(one.get("best")):
			return null
		if one.nodes.size() != names.size() or not names.all(func(name: String) -> bool: return one.nodes.has(name)):
			continue
		if not _names(one.get("done"), names) or not _names(one.get("known"), names) or not _names(one.get("beaten"), names + ["patrol"]):
			return null
		var nodes := {}
		for name: String in names:
			var place: Variant = one.nodes[name]
			if not place is Dictionary or not str(place.get("kind", "")) in ["gate", "herb", "foe", "cache", "meeting", "spring", "den"] or not place.get("foe") is String or not place.get("meeting") is String or not _whole(place.get("stones")):
				return null
			if (not place.foe.is_empty() and not s.content.enemies.has(place.foe)) or (place.kind == "meeting" and not info.meetings.has(place.meeting)):
				return null
			var things: Variant = _things(s, place.get("things"))
			if things == null:
				return null
			nodes[name] = {"kind": str(place.kind), "foe": str(place.foe), "things": things, "stones": int(place.stones), "meeting": str(place.meeting)}
		result[id] = {"season": int(one.season), "nodes": nodes, "done": one.done.duplicate(), "beaten": one.beaten.duplicate(), "known": one.known.duplicate(), "den_day": int(one.den_day), "best": int(one.best)}
		# Optional: whom and what one met here, and how it was answered.
		var met: Variant = one.get("met", {})
		if not met is Dictionary or met.keys().any(func(key: Variant) -> bool: return not key is String or not met[key] is String):
			return null
		var kept := {}
		for meeting_id: String in met:
			if info.meetings.has(meeting_id):
				kept[meeting_id] = met[meeting_id]
		if not kept.is_empty():
			result[id]["met"] = kept
	return result

## world.trip from a save beside its (already checked) valleys, normalized; {} for none, null when malformed.
static func valid_trip(s, saved: Variant, valleys: Dictionary, location: String) -> Variant:
	if not saved is Dictionary:
		return null
	if saved.is_empty():
		return {}
	var id: Variant = saved.get("id")
	if not id is String or not valleys.has(id) or str(definition(s, id).location) != location:
		return null
	var names: Array = valleys[id].nodes.keys()
	if not saved.get("at") in names or not saved.get("back") in names + [""] or not saved.get("fight") in names + ["", "patrol"]:
		return null
	if not _names(saved.get("visited"), names) or not str(definition(s, id).entry) in saved.visited or not _names(saved.get("slipped"), names) or not _whole(saved.get("stones")) or not _whole(saved.get("days")):
		return null
	var patrol: Variant = saved.get("patrol")
	if not patrol is Dictionary or (not patrol.is_empty() and (not patrol.get("at") in names or not patrol.get("foe") is String or not s.content.enemies.has(patrol.foe))):
		return null
	var haul: Variant = _things(s, saved.get("haul"))
	if haul == null or (saved.fight == "patrol" and patrol.is_empty()):
		return null
	return {"id": id, "at": str(saved.at), "back": str(saved.back), "visited": saved.visited.duplicate(), "slipped": saved.slipped.duplicate(), "haul": haul, "stones": int(saved.stones), "patrol": patrol.duplicate(), "fight": str(saved.fight), "days": int(saved.days)}

static func _find_problem(content, find: Variant) -> bool:
	if not find is Dictionary or find.is_empty():
		return true
	for key: String in find:
		if not (key in ["stones", "page"] or key.begins_with("slip:") or content.items.has(key)):
			return true
		if not find[key] is Array or find[key].size() != 2 or not _whole(find[key][0], 1) or not _whole(find[key][1], int(find[key][0])):
			return true
	return false

## Whether the data hangs together: "" or what is wrong.
static func problem(content) -> String:
	var all := data(content)
	for key: String in ["season_days", "den_days", "pack", "far_sense"]:
		if not _whole(all.get(key), 1):
			return key
	for key: String in ["lost_share", "spring_heal"]:
		if not (all.get(key) is float or all.get(key) is int) or float(all[key]) <= 0.0 or float(all[key]) > 1.0:
			return key
	if not all.get("slip") is Dictionary or ["base", "level", "least", "most", "hurt"].any(func(key: String) -> bool: return not (all.slip.get(key) is float or all.slip.get(key) is int)):
		return "slip"
	for id: String in ids(content):
		var info: Dictionary = all[id]
		if not info.get("name") is String or not content.locations.has(info.get("location", "")) or not content.locations[info.location].spots.any(func(spot: Dictionary) -> bool: return spot.id == info.get("spot")):
			return id + " 的名称或地点"
		var places := {}
		for place: Dictionary in info.nodes:
			places[place.get("id", "")] = place
		if not places.has(info.get("entry")) or not info.get("meetings") is Dictionary or not info.get("loot") is Dictionary or not info.get("foes") is Array:
			return id + " 的入口、偶遇、对手或所得"
		for foes: Variant in info.foes + [info.get("patrol", {}).get("foes")]:
			if not foes is Array or foes.is_empty() or not foes.all(func(foe: Variant) -> bool: return content.enemies.has(foe)):
				return id + " 的对手"
		for kind: String in ["herb", "foe", "cache"]:
			if not info.loot.get(kind) is Array or info.loot[kind].any(func(finds: Variant) -> bool: return not finds is Array or finds.is_empty() or finds.any(func(find: Variant) -> bool: return _find_problem(content, find))):
				return "%s 的所得 %s" % [id, kind]
		if not info.loot.get("den") is Array or info.loot.den.is_empty() or info.loot.den.any(func(find: Variant) -> bool: return _find_problem(content, find)):
			return id + " 的首领所得"
		for node_id: String in places:
			var place: Dictionary = places[node_id]
			var kinds: Array = [place.kind] if place.has("kind") else place.get("kinds", {}).keys()
			if not place.get("name") is String or not place.get("text") is String or not place.get("at") is Array or place.at.size() != 2 or not _whole(place.get("depth")) or kinds.is_empty() or not place.get("links") is Array or place.links.is_empty():
				return "%s 的节点 %s" % [id, node_id]
			if place.links.any(func(link: Variant) -> bool: return not places.has(link) or not node_id in places[link].links):
				return "%s 的节点 %s：路须两头相通" % [id, node_id]
			for kind: String in kinds:
				if not kind in ["gate", "herb", "foe", "cache", "meeting", "spring", "den"] or (kind in ["herb", "foe", "cache"] and (int(place.depth) < 1 or int(place.depth) > info.loot[kind].size())) or (kind in ["foe", "den"] and int(place.depth) > info.foes.size()):
					return "%s 的节点 %s：%s" % [id, node_id, kind]
		for meeting_id: String in info.meetings:
			var met: Dictionary = info.meetings[meeting_id]
			if not met.get("title") is String or not met.get("text") is String or not met.get("choices") is Array or not met.choices.any(func(choice: Dictionary) -> bool: return not choice.has("needs") and not choice.has("foe")):
				return "%s 的偶遇 %s" % [id, meeting_id]
			for first: String in met.get("after", {}):
				if not info.meetings.has(first) or not met.after[first] is Array or met.after[first].is_empty() or met.after[first].any(func(answer: Variant) -> bool: return not info.meetings[first].choices.any(func(choice: Dictionary) -> bool: return choice.id == answer and not choice.has("open"))):
					return "%s 的偶遇 %s 接在 %s 之后" % [id, meeting_id, first]
			for choice: Dictionary in met.choices:
				if not choice.get("id") is String or not choice.get("label") is String or not choice.get("said") is String or not _whole(choice.get("days", 0)) or not _whole(choice.get("xp", 0)):
					return "%s 的偶遇 %s" % [id, meeting_id]
				for item_id: String in choice.get("needs", {}).keys() + choice.get("gain", {}).keys():
					if not (content.items.has(item_id) or (choice.get("gain", {}).has(item_id) and (item_id == "page" or item_id.begins_with("slip:")))):
						return "%s 的偶遇 %s：%s" % [id, meeting_id, item_id]
	return ""
