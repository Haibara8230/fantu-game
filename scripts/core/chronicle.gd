extends RefCounted
## Structured life record: entries keep an ID, arguments and a date; text is produced on display.
## Major entries are kept for the whole life, everyday entries only for the recent past.
const Calendar = preload("res://scripts/core/calendar.gd")
const RECENT_LIMIT := 100
const MAJOR_LIMIT := 5000
const NAMED_ARGS := {"location": "locations", "enemy": "enemies", "sect": "sects"}
var entries: Array[Dictionary] = []
# How many entries were ever added, trimmed or not; the interface compares it before and after an
# action to find that action's entries (the newest ones). Not saved.
var added := 0

## Which way the same thing was last told, looking back over the recent past only; -1 when it was not.
func last_way(id: String, enemy: String) -> int:
	for index: int in range(entries.size() - 1, maxi(-1, entries.size() - 1 - RECENT_LIMIT), -1):
		var entry: Dictionary = entries[index]
		if str(entry.id) == id and str(entry.args.get("enemy", "")) == enemy:
			return int(entry.args.get("way", -1))
	return -1

func clear() -> void:
	entries.clear()

## `at` is the place the player was when it happened, for the 「此地」 recall (empty when unknown).
func add(day: int, id: String, args: Dictionary = {}, major: bool = false, at: String = "") -> Dictionary:
	var entry := {"day": day, "id": id, "args": args.duplicate(true), "major": major}
	if not at.is_empty():
		entry.at = at
	entries.append(entry)
	added += 1
	_trim()
	return entry

func _trim() -> void:
	if entries.size() <= RECENT_LIMIT:
		return
	var minor_count := 0
	var major_count := 0
	for entry: Dictionary in entries:
		if entry.major:
			major_count += 1
		else:
			minor_count += 1
	if minor_count <= RECENT_LIMIT and major_count <= MAJOR_LIMIT:
		return
	# Nearly always one everyday line too many was just added: the oldest of them goes.
	if minor_count == RECENT_LIMIT + 1 and major_count <= MAJOR_LIMIT:
		for index: int in entries.size():
			if not entries[index].major:
				entries.remove_at(index)
				return
	var kept: Array[Dictionary] = []
	minor_count = 0
	major_count = 0
	# Walk newest first so each category keeps its most recent entries in one pass.
	for index: int in range(entries.size() - 1, -1, -1):
		var entry: Dictionary = entries[index]
		if bool(entry.major):
			major_count += 1
			if major_count <= MAJOR_LIMIT:
				kept.append(entry)
		else:
			minor_count += 1
			if minor_count <= RECENT_LIMIT:
				kept.append(entry)
	if kept.size() != entries.size():
		kept.reverse()
		entries = kept

func format(entry: Dictionary, content) -> String:
	var template: String
	match str(entry.id):
		"event":
			template = _event_text(entry.args, content)
		"talk", "npc":
			template = _person_text(entry.id, entry.args, content)
		"story":
			template = story_text(entry.args, content)
		"letter":
			template = "{npc_name}传音：" + letter_text(entry.args, content)
		_:
			template = _another_way(entry, content)
	# Breakthroughs since grades also tell the foundation's grade, or the 金丹's.
	var forming_core: bool = entry.id == "breakthrough" and int(entry.args.get("realm", 1)) == 2
	var forming_nascent: bool = entry.id == "breakthrough" and int(entry.args.get("realm", 1)) == 3
	if entry.id == "travel" and bool(entry.args.get("fly", false)):
		template = str(content.chronicle.get("fly", template))
	# Something on the road came first (journey.gd).
	elif entry.id == "travel" and bool(entry.args.get("met", false)):
		template = str(content.chronicle.get("travel_via_met" if entry.args.has("via") else "travel_met", template))
	elif entry.id == "travel" and entry.args.has("via"):
		template = str(content.chronicle.get("travel_via", template))
	if entry.id == "breakthrough" and entry.args.has("grade"):
		template += str(content.chronicle.get("breakthrough_core_grade" if forming_core else ("breakthrough_nascent_grade" if forming_nascent else "breakthrough_grade"), ""))
	var values: Dictionary = entry.args.duplicate()
	for key: String in NAMED_ARGS:
		if values.has(key):
			var table: Dictionary = content.get(NAMED_ARGS[key])
			var definition: Variant = table.get(values[key])
			values[key + "_name"] = definition.name if definition is Dictionary else str(values[key])
	if values.has("realm"):
		values["realm_name"] = content.realm_title(int(values.realm), int(values.get("stage", 0)))
	# Techniques and items may be generated, so their names come from the content resolvers.
	for key: String in ["skill", "technique"]:
		if values.has(key):
			var t: Dictionary = content.technique(str(values[key]))
			values[key + "_name"] = t.name if not t.is_empty() else str(values[key])
			# One manual is copied at several tiers under one name: where it is come by, the tier is told.
			values[key + "_copy"] = "%s《%s》" % [t.tier_name, t.name] if not t.is_empty() else str(values[key])
	if values.has("npc"):
		var someone: Dictionary = content.person_named(str(values.npc))
		values["npc_name"] = someone.name if not someone.is_empty() else str(values.npc)
	if values.has("board") and content.commission_data.boards.has(values.board):
		values["board_name"] = content.commission_data.boards[values.board].name
	if values.has("item"):
		var named: Dictionary = content.item(str(values.item))
		values["item_name"] = named.name if not named.is_empty() else str(values.item)
		if str(named.get("category", "")) == "manual" and named.has("teaches"):
			values["item_name"] = str(content.technique(str(named.teaches)).tier_name) + str(named.name)
	if values.has("lore"):
		values["lore_text"] = "（失传的记载）"
		for lore: Dictionary in content.lore_data.get("rumors", []):
			if lore.id == str(values.lore):
				values["lore_text"] = lore.text
	if values.has("event") and content.events.has(str(values.event)):
		values["event_title"] = str(content.events[str(values.event)].title)
	if values.has("auction"):
		values["auction_name"] = str(content.auction_data.get("auctions", {}).get(str(values.auction), {}).get("name", values.auction))
	if values.has("cave") and content.cave_data.has(str(values.cave)):
		var cave: Dictionary = content.cave_data[str(values.cave)]
		values["cave_name"] = cave.name
		for room: Dictionary in cave.rooms:
			if room.id == str(values.get("room", "")):
				values["room_name"] = room.name
	if values.has("studied"):
		values["studied_text"] = studied_text(str(values.studied), content)
	if values.has("loot"):
		values["loot_text"] = loot_text(str(values.loot), content)
	if values.has("grade"):
		var grades: Array = content.rules.get("breakthrough", {}).get("grades", [])
		if forming_core:
			grades = content.rules.breakthrough.core.grades
		elif forming_nascent:
			grades = content.rules.breakthrough.nascent.grades
		var grade := int(values.grade)
		values["grade_name"] = str(grades[grade].name) if grade >= 0 and grade < grades.size() else str(values.grade)
	# A sect's business names the sect (`faction`, `old`); entries from before there were many sects
	# were 青云's.
	var sects: Dictionary = content.sect_data.get("sects", {})
	var faction: Dictionary = sects.get(str(values.get("faction", content.rules.lineage.home)), {})
	values["faction_name"] = str(faction.get("name", ""))
	values["join_text"] = str(faction.get("joined", ""))
	if values.has("old"):
		values["old_name"] = str(sects.get(str(values.old), {}).get("name", values.old))
	if values.has("rank"):
		var ranks: Array = faction.get("ranks", [])
		var rank := int(values.rank)
		values["rank_name"] = str(ranks[rank].name) if rank >= 0 and rank < ranks.size() else str(values.rank)
		values["rank_words"] = str(ranks[rank].get("words", "")) if rank >= 0 and rank < ranks.size() else ""
	if values.has("boon"):
		for boon: Dictionary in content.rules.get("breakthrough", {}).get("boons", []):
			if boon.id == values.boon:
				values["boon_name"] = boon.name
	if values.has("talent"):
		values["talent_name"] = str(content.Talents.definition(content, str(values.talent)).get("name", values.talent))
	if values.has("talents"):
		values["talents_text"] = content.Talents.names(content, str(values.talents).split(",", false))
	if values.has("days"):
		values["duration"] = Calendar.duration_text(int(values.days))
	if template.contains("{chenxia_date}"):
		var definition: Dictionary = content.events.chenxia_open
		var window: Dictionary = preload("res://scripts/core/events.gd").window_at(definition, int(entry.day))
		if window.is_empty():
			window = preload("res://scripts/core/events.gd").next_window(definition, int(entry.day))
		values["chenxia_date"] = Calendar.date_text(int(window.from)) if not window.is_empty() else "尚待观测"
	return template.format(values)

## "technique:layer,technique:layer" as "御剑诀至第 4 层、聚气至第 3 层".
static func studied_text(code: String, content) -> String:
	var parts: Array[String] = []
	for piece: String in code.split(",", false):
		var pair := piece.rsplit(":", true, 1)
		var t: Dictionary = content.technique(pair[0])
		parts.append("%s至第 %d 层" % [str(t.get("name", pair[0])), int(pair[1]) if pair.size() > 1 else 1])
	return "、".join(parts)

## "id:count,id:count" as "回春草×2、赤炎花"; unknown ids keep their id so old records still read.
## Generated ids contain colons themselves ("j:t:…", "e:…"), so the count is after the last colon.
static func loot_text(code: String, content) -> String:
	var parts: Array[String] = []
	for piece: String in code.split(",", false):
		var pair := piece.rsplit(":", true, 1)
		var item: Dictionary = content.item(pair[0])
		var name: String = item.name if not item.is_empty() else pair[0]
		var count := int(pair[1]) if pair.size() > 1 else 1
		parts.append(name if count == 1 else "%s×%d" % [name, count])
	return "、".join(parts) if not parts.is_empty() else "一无所获"

## Talks and interactions point into data/npcs.json.
static func _person_text(kind: String, args: Dictionary, content) -> String:
	var person: Variant = content.person_named(str(args.get("npc", "")))
	if person.is_empty():
		return "（失传的记载）"
	if kind == "talk":
		if args.get("spoken") is String:
			return "{npc_name}：" + str(args.spoken)
		var lines: Array = person.get("talk", [])
		var index := int(args.get("line", 0))
		return "{npc_name}：" + str(lines[index]) if index >= 0 and index < lines.size() else "（失传的记载）"
	# What was done with them, now or in an earlier phase of their life.
	for part: Dictionary in [person] + person.get("phases", []):
		for interaction: Dictionary in part.get("interactions", []):
			if interaction.id == args.get("interaction", ""):
				return _told(interaction, args)
	return "（失传的记载）"

## Storyline records point into data/storylines.json: a step's opening or closing words, or the words
## when the storyline was overtaken ("closed", the step's own or the storyline's).
static func story_text(args: Dictionary, content) -> String:
	var story: Variant = content.storylines.get(args.get("story", ""))
	if not story is Dictionary:
		return "（失传的记载）"
	var part := str(args.get("part", "say"))
	for step: Dictionary in story.steps:
		if step.id == args.get("step", ""):
			if step.has(part):
				return str(step[part])
			break
	if part == "closed" and story.has("closed"):
		return str(story.closed)
	return "（失传的记载）"

## A 传音: a storyline step's words, or a friend's word on a milestone.
static func letter_text(args: Dictionary, content) -> String:
	if args.has("story"):
		return story_text({"story": args.story, "step": args.get("step", ""), "part": "say"}, content)
	var person: Dictionary = content.person_named(str(args.get("npc", "")))
	var kind := str(args.get("kind", ""))
	# Letters friends write on their own, in the words of their temper (data/bonds.json).
	if kind.begins_with("bond:"):
		# The people of the story have tempers of their own, not all with words here: they write kindly.
		var letters: Dictionary = content.bonds_data.get("letters", {}).get(kind.get_slice(":", 1), {})
		var words: Variant = letters.get(str(person.get("personality", "")), letters.get("温和"))
		if not words is String:
			return "（失传的记载）"
		var values: Dictionary = args.duplicate()
		if values.has("item"):
			values["item_name"] = str(content.item(str(values.item)).get("name", values.item))
		if values.has("place"):
			values["place_name"] = str(content.locations.get(str(values.place), {}).get("name", values.place))
		# What they are glad of ("bond:congrats:promotion"); letters of older saves do not say.
		var news: Dictionary = content.bonds_data.get("news", {})
		values["news"] = str(news.get(kind.get_slice(":", 2) if kind.count(":") > 1 else "", news.get("", "")))
		return words.format(values)
	return str(person.get("congrats", {}).get(kind, "（失传的记载）"))

## A template of data/chronicle.json, or the other way it was told that time (data/retellings.json): for a duel
## won, how the enemy fell and what it brought, leaving out what it did not. Older records have no such words.
static func _another_way(entry: Dictionary, content) -> String:
	var plain := str(content.chronicle.get(entry.id, "（失传的记载）"))
	var way := int(entry.args.get("way", 0))
	if str(entry.id) == "battle_victory":
		var falls: Array = content.retellings.falls.get(str(entry.args.get("enemy", "")), []) if way >= 0 and entry.args.has("way") else []
		var brought: Array[String] = []
		for part: Array in [["stones", "%d 灵石"], ["xp", "%d 修为"], ["herbs", "%d 株回春草"]]:
			if int(entry.args.get(part[0], 0)) > 0:
				brought.append(str(part[1]) % int(entry.args[part[0]]))
		var won := "斗法获胜，得 %s。" % "、".join(brought) if not brought.is_empty() else "斗法获胜。"
		return won if falls.is_empty() else str(falls[posmod(way, falls.size())]) + " " + won
	if not entry.args.has("way"):
		return plain
	var told: Array = [plain] + content.retellings.lines.get(str(entry.id), [])
	return str(told[posmod(way, told.size())])

## The words of a choice or an interaction as they were told that time (events.gd way).
static func _told(done: Dictionary, args: Dictionary) -> String:
	var told: Array = [done.chronicle] + done.get("ways", [])
	return told[clampi(int(args.get("way", 0)), 0, told.size() - 1)]

## Event records point into data/events.json: the event's own text, a choice, a reminder or an expiry.
static func _event_text(args: Dictionary, content) -> String:
	var definition: Variant = content.events.get(args.get("event", ""))
	if not definition is Dictionary:
		return "（失传的记载）"
	match str(args.get("part", "chronicle")):
		"choice":
			for choice: Dictionary in definition.get("choices", []):
				if choice.id == args.get("choice", ""):
					return _told(choice, args)
		"word":
			return str(definition.get("word", "（失传的记载）"))
		"remind":
			return definition.get("remind", {}).get("chronicle", "（失传的记载）")
		"expire":
			return definition.get("expire", {}).get("chronicle", "（失传的记载）")
		"chronicle":
			return definition.get("chronicle", "（失传的记载）")
	return "（失传的记载）"

func lines(content, limit: int = RECENT_LIMIT) -> Array[String]:
	var result: Array[String] = []
	for index: int in range(maxi(0, entries.size() - limit), entries.size()):
		result.append(_line(entries[index], content))
	return result

func _line(entry: Dictionary, content) -> String:
	return "【%s】%s" % [Calendar.short_text(int(entry.day)), format(entry, content)]

## The last `most` entries of the breakthrough's stage under way, from the one that opened it (one of
## `opened`); none when it is no longer on record.
func since(opened: Array, content, most: int) -> Array[String]:
	var result: Array[String] = []
	for index: int in range(entries.size() - 1, -1, -1):
		if result.size() < most:
			result.push_front(_line(entries[index], content))
		if str(entries[index].id) in opened:
			return result
	return []

func to_save() -> Array:
	return entries.duplicate(true)

## Returns a validated copy of saved entries, or null when the data is malformed.
static func parse(data: Variant, current_day: int) -> Variant:
	if not data is Array or data.size() > RECENT_LIMIT + MAJOR_LIMIT:
		return null
	var result: Array[Dictionary] = []
	for item: Variant in data:
		if not item is Dictionary or not item.get("id") is String or not item.get("args") is Dictionary or not item.get("major") is bool:
			return null
		var day: Variant = item.get("day")
		if not (day is int or day is float) or not is_finite(float(day)) or float(day) != floor(float(day)) or float(day) < 0 or int(day) > current_day:
			return null
		if item.id.length() > 64 or item.args.size() > 16:
			return null
		var args: Dictionary = {}
		for key: Variant in item.args:
			var value: Variant = item.args[key]
			if not key is String:
				return null
			if value is float:
				if not is_finite(value) or value != floor(value) or absf(value) > 1000000000.0:
					return null
				value = int(value)
			elif value is String:
				value = value.left(1000)
			elif not (value is int or value is bool):
				return null
			args[key] = value
		var entry := {"day": int(day), "id": item.id, "args": args, "major": item.major}
		# Where it happened (optional: entries before 2026-10-15 do not know).
		if item.has("at"):
			if not item.at is String or item.at.length() > 64:
				return null
			entry.at = item.at
		result.append(entry)
	return result
