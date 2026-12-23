extends RefCounted
## 闭关的门 (data/seclusion.json): before a retreat the player settles how the door is kept — 寻常, 闭死关
## (more xp, nobody let in, no appointment calls them out) or 虚掩 (less xp, callers received) — and what
## came of it is told afterwards: who came, what was missed, who grew older. Nothing breaks a retreat off
## for it. Callers and their words follow from the world seed and the day the retreat began, so they never
## shift another draw. Operates on a Session; `record` (session.last_retreat) is only for telling, not saved.
const Events = preload("res://scripts/core/events.gd")

static func data(content) -> Dictionary:
	return content.seclusion_data

static func door(content, door_id: String) -> Dictionary:
	return data(content).doors.get(door_id, data(content).doors.plain)

## The xp of a retreat behind a door, in percent of the usual.
static func percent(content, door_id: String) -> int:
	return 100 + int(door(content, door_id).percent)

## Before the retreat: what has to be known to tell of it afterwards. 闭死关 lets go of the appointments
## marked for the days to come.
static func before(s, days: int, door_id: String) -> Dictionary:
	var until := int(s.world.day) + days
	if not bool(door(s.content, door_id).wakes):
		s.player["wake"] = s.player.get("wake", []).filter(func(wake: Dictionary) -> bool: return int(wake.day) > until)
	return {"from": int(s.world.day), "age": s.age(), "stage": [int(s.player.realm), int(s.player.stage)], "upcoming": s.upcoming(), "mark": int(s.chronicle.added), "door": door_id}

## After it: the callers and their gifts settle, and the whole is put together for the scroll:
## {"from", "to", "door", "ages": [before, after], "entries": [{"day", "kind", "person", "text"}]}, and "studied" when it was a study (session.gd behind_door).
static func after(s, held: Dictionary) -> Dictionary:
	var from := int(held.from)
	var to := int(s.world.day)
	var record := {"from": from, "to": to, "door": str(held.door), "ages": [int(held.age), s.age()], "entries": []}
	var entries: Array = record.entries
	# The chronicle's own great moments of these days: stages reached, news from the world.
	var count := mini(int(s.chronicle.added) - int(held.mark), s.chronicle.entries.size())
	for entry: Dictionary in s.chronicle.entries.slice(-count) if count > 0 else []:
		if str(entry.id) in ["stage_up", "layer_up", "comprehend", "comprehend_round", "learn", "study_lineage"]:
			entries.append({"day": int(entry.day), "kind": "gain", "person": "", "text": s.chronicle.format(entry, s.content)})
		elif bool(entry.get("major", false)) or str(entry.id).begins_with("rumor_"):
			entries.append({"day": int(entry.day), "kind": "news", "person": "", "text": s.chronicle.format(entry, s.content)})
	for occasion: Dictionary in held.upcoming:
		if int(occasion.from) > from and int(occasion.to) < to:
			entries.append({"day": int(occasion.from), "kind": "missed", "person": "", "text": str(data(s.content).missed).format({"title": occasion.title})})
	entries.append_array(_callers(s, record))
	entries.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.day) < int(b.day))
	return record

static func _callers(s, record: Dictionary) -> Array:
	var told: Array = []
	var rules := data(s.content)
	var span := int(record.to) - int(record.from)
	if span < int(rules.least_days):
		return told
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([int(s.world.seed), int(record.from), "door"])
	var friends: Array[String] = s.known_npcs().filter(func(person_id: String) -> bool:
		return s.favor(person_id) > 0 and not s.npc_location(person_id).is_empty())
	friends.sort_custom(func(a: String, b: String) -> bool: return s.favor(a) > s.favor(b) or (s.favor(a) == s.favor(b) and a < b))
	friends = friends.slice(0, 8)
	var way := door(s.content, str(record.door))
	var said := {}
	for index: int in mini(int(rules.most), maxi(1, span / int(rules.every_days))):
		if friends.is_empty():
			break
		var person_id: String = friends.pop_at(mini(rng.randi_range(0, friends.size() - 1), rng.randi_range(0, friends.size() - 1)))
		var lines: Array = rules.own.get(person_id, {}).get(str(record.door), rules.lines[str(record.door)]).filter(func(line: String) -> bool: return not said.has(line))
		if lines.is_empty():
			lines = rules.lines[str(record.door)]
		var line: String = lines[rng.randi_range(0, lines.size() - 1)]
		said[line] = true
		var text := line.format({"name": str(s.person(person_id).name)})
		if int(way.relation) != 0:
			Events.apply(s, [{"relation": [person_id, int(way.relation)]}])
		if int(way.mind) > 0:
			s.gain_mind(int(way.mind))
		if rng.randf() < float(way.gift):
			var gift: String = rules.gifts[rng.randi_range(0, rules.gifts.size() - 1)]
			s.add_item(gift, 1)
			text += s.log_event("door_gift", {"npc": person_id, "item": gift})
		told.append({"day": int(record.from) + int(span * (index + rng.randf_range(0.2, 0.9)) / float(maxi(1, mini(int(rules.most), maxi(1, span / int(rules.every_days)))))), "kind": "caller", "person": person_id, "text": text})
	# Those closest to the player, older by the years that went by.
	var years: int = int(record.to) / s.Calendar.DAYS_PER_YEAR - int(record.from) / s.Calendar.DAYS_PER_YEAR
	if years >= 1 and not told.is_empty():
		var one: Dictionary = told[0]
		told.append({"day": int(record.to), "kind": "aged", "person": str(one.person), "text": str(rules.aged[rng.randi_range(0, rules.aged.size() - 1)]).format({"name": str(s.person(str(one.person)).name), "years": years})})
	return told

## Whether the data hangs together: "" or what is wrong.
static func problem(content) -> String:
	var rules := data(content)
	for key: String in ["least_days", "every_days", "most"]:
		if not (rules.get(key) is float or rules.get(key) is int) or float(rules[key]) < 1.0:
			return key
	if not rules.get("doors") is Dictionary or not rules.get("lines") is Dictionary or not rules.get("own") is Dictionary or not rules.get("missed") is String or not rules.get("aged") is Array or rules.aged.is_empty():
		return "doors"
	for door_id: String in ["plain", "shut", "ajar"]:
		var way: Variant = rules.doors.get(door_id)
		if not way is Dictionary or not way.get("name") is String or not way.get("text") is String or not way.get("wakes") is bool:
			return door_id
		for key: String in ["percent", "relation", "mind", "gift"]:
			if not (way.get(key) is float or way.get(key) is int):
				return "%s.%s" % [door_id, key]
		if float(way.percent) <= -100.0 or not rules.lines.get(door_id) is Array or rules.lines[door_id].is_empty():
			return door_id
	if not rules.get("gifts") is Array or rules.gifts.is_empty() or not rules.gifts.all(func(item_id: Variant) -> bool: return content.items.has(item_id)):
		return "gifts"
	for person_id: String in rules.own:
		if not content.people.has(person_id) or rules.own[person_id].keys().any(func(door_id: String) -> bool: return not rules.doors.has(door_id) or rules.own[person_id][door_id].is_empty()):
			return "own." + person_id
	return ""
