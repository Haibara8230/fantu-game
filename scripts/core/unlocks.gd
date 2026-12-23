extends RefCounted
## What opens to the player as the way goes on (data/unlocks.json): pages, spots and what may be done at
## them are kept out of sight until they mean something. Worked out from the state of the journey, never
## saved: what is not named in the data is always there. It governs what is shown; every rule of its own
## system still holds.

static func doors(s) -> Dictionary:
	return s.content.unlocks.get("doors", {})

static func is_open(s, id: String) -> bool:
	var door: Dictionary = doors(s).get(id, {})
	if door.is_empty():
		return true
	if door.has("held") and _held(s, str(door.held)):
		return true
	return s.Events.all_met(s, door.get("conditions", []))

static func spot_open(s, location_id: String, spot_id: String) -> bool:
	return is_open(s, "spot:%s.%s" % [location_id, spot_id])

## Every door open now, to compare before and after an action.
static func opened(s) -> Array[String]:
	var found: Array[String] = []
	if s.player.is_empty():
		return found
	for id: String in doors(s):
		if is_open(s, id):
			found.append(id)
	return found

## What has opened since `before` and is worth a word: [{"title", "text"}].
static func news(s, before: Array[String]) -> Array[Dictionary]:
	var told: Array[Dictionary] = []
	for id: String in opened(s):
		if not id in before and not str(doors(s)[id].text).is_empty():
			told.append({"title": str(doors(s)[id].title), "text": str(doors(s)[id].text)})
	return told

static func _held(s, what: String) -> bool:
	match what:
		"method":
			return not s.player.get("methods", []).is_empty() or s.player.get("learned", []).any(func(id: Variant) -> bool: return str(s.held_technique(str(id)).get("slot", "")) == "method")
		"quest":
			return not s.player.quests.is_empty()
		"talisman":
			return s.unread_letters() > 0 or s.chronicle.entries.any(func(entry: Dictionary) -> bool: return str(entry.id) == "letter")
		# A bottleneck, or the realm's end: something to break through.
		"gate":
			return s.at_bottleneck() or s.at_xp_cap()
		"brew":
			return not s.known_recipes().is_empty() or _carries(s, ["herb", "recipe"])
		"ore":
			return _carries(s, ["material"])
	return false

static func _carries(s, categories: Array) -> bool:
	return s.player.items.keys().any(func(id: String) -> bool: return int(s.player.items[id]) > 0 and str(s.content.item(id).get("category", "")) in categories)

## Checks the data; "" when it is sound.
static func problem(content, data: Variant) -> String:
	if not data is Dictionary or not data.get("doors") is Dictionary:
		return "放出配置格式错误。"
	for id: String in data.doors:
		var door: Variant = data.doors[id]
		if not door is Dictionary or not door.get("title") is String or not door.get("text") is String or not door.get("conditions") is Array:
			return "放出配置缺少字段：" + id
		if door.has("held") and not str(door.held) in ["method", "quest", "talisman", "gate", "brew", "ore"]:
			return "放出配置的 held 无效：" + id
		var why: String = content._validate_conditions(door.conditions)
		if not why.is_empty():
			return "放出配置 %s：%s" % [id, why]
		if id.begins_with("spot:"):
			var parts := id.trim_prefix("spot:").split(".")
			if parts.size() != 2 or not content.locations.has(parts[0]) or not content.locations[parts[0]].spots.any(func(spot: Dictionary) -> bool: return str(spot.id) == parts[1]):
				return "放出配置引用了未知场所：" + id
		elif not id.begins_with("tab:") and not id.begins_with("act:"):
			return "放出配置的名目无效：" + id
	return ""
